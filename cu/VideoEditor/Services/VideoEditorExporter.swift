//
//  VideoEditorExporter.swift
//  cu
//
//  Video trimming, zoom effects, and export functionality
//

import AVFoundation
import Foundation

@MainActor
public enum VideoEditorExporter {

  // MARK: - Export Methods

  public static func exportTrimmed(
    state: VideoEditorState,
    to outputURL: URL,
    progress: @escaping (Float) -> Void
  ) async throws {
    guard state.videoURL != nil else {
      throw ExportError.exportFailed
    }

    let hasCameraEffects = state.zoomSegments.contains { $0.isEnabled }
    let hasBackground = !state.backgroundStyle.isNone
    let hasCameraTransform = !state.cameraTransform.isIdentity
    let hasCustomAudio = state.exportSettings.audioMode == .custom
    let hasSpeed = state.hasSpeedSegments
    let hasCornerRadius = state.backgroundCornerRadius > 0
    let hasBorder = state.borderStyle != .none

    if hasCameraEffects || hasBackground || hasCustomAudio || hasSpeed || hasCameraTransform || hasCornerRadius || hasBorder {
      try await exportWithZooms(state: state, to: outputURL, progress: progress)
      return
    }

    if state.exportSettings.audioMode == .mute {
      try await exportVideoOnly(state: state, to: outputURL, progress: progress)
      return
    }

    try await exportStandard(state: state, to: outputURL, progress: progress)
  }

  private static func exportStandard(
    state: VideoEditorState,
    to outputURL: URL,
    progress: @escaping (Float) -> Void
  ) async throws {
    guard let asset = state.asset else { throw ExportError.exportFailed }
    let timeRange = CMTimeRange(start: state.trimStart, end: state.trimEnd)

    guard let exportSession = AVAssetExportSession(
      asset: asset,
      presetName: state.exportSettings.quality.exportPreset
    ) else {
      throw ExportError.sessionCreationFailed
    }

    try? FileManager.default.removeItem(at: outputURL)

    exportSession.outputURL = outputURL
    exportSession.outputFileType = outputFileType(for: state.fileExtension)
    exportSession.timeRange = timeRange

    if let audioMix = try await makeAudioMix(
      for: asset,
      settings: state.exportSettings,
      roles: state.audioTrackRoles,
      logPrefix: "[Export]"
    ) {
      exportSession.audioMix = audioMix
    }

    if state.exportSettings.dimensionPreset != .original {
      let targetSize = state.exportSettings.exportSize(from: state.naturalSize)

      if let videoTrack = try await asset.loadTracks(withMediaType: .video).first {
        let sourceFrameDuration = try await sourceFrameDuration(for: videoTrack)
        let videoComposition = AVMutableVideoComposition()
        videoComposition.renderSize = targetSize
        videoComposition.frameDuration = sourceFrameDuration

        let instruction = AVMutableVideoCompositionInstruction()
        instruction.timeRange = timeRange

        let layerInstruction = AVMutableVideoCompositionLayerInstruction(assetTrack: videoTrack)
        let fittedRect = state.exportSettings.videoContentRect(from: state.naturalSize)
        let scaleTransform = CGAffineTransform(
          scaleX: fittedRect.width / state.naturalSize.width,
          y: fittedRect.height / state.naturalSize.height
        )
        let centerTransform = CGAffineTransform(
          translationX: fittedRect.origin.x,
          y: fittedRect.origin.y
        )

        let preferredTransform = try await videoTrack.load(.preferredTransform)
        layerInstruction.setTransform(preferredTransform.concatenating(scaleTransform).concatenating(centerTransform), at: .zero)

        instruction.layerInstructions = [layerInstruction]
        videoComposition.instructions = [instruction]

        exportSession.videoComposition = videoComposition
      }
    }

    let progressTask = Task { @MainActor in
      while !Task.isCancelled && exportSession.status == .exporting {
        progress(exportSession.progress)
        try? await Task.sleep(nanoseconds: 100_000_000)
      }
    }

    await exportSession.export()
    progressTask.cancel()

    guard exportSession.status == .completed else {
      throw exportSession.error ?? ExportError.exportFailed
    }
  }

  private static func exportWithZooms(
    state: VideoEditorState,
    to outputURL: URL,
    progress: @escaping (Float) -> Void
  ) async throws {
    guard let asset = state.asset else { throw ExportError.exportFailed }

    let trimStartSeconds = CMTimeGetSeconds(state.trimStart)
    let trimEndSeconds = CMTimeGetSeconds(state.trimEnd)
    let timeRange = CMTimeRange(start: state.trimStart, end: state.trimEnd)

    let speedMap: SpeedTimeMap? = state.hasSpeedSegments ? state.speedTimeMap : nil

    let adjustedZooms = state.zoomSegments.map { segment -> ZoomSegment in
      var adjusted = segment
      adjusted.startTime = segment.startTime - trimStartSeconds
      if let map = speedMap {
        let trimRelStart = max(0, min(adjusted.startTime, map.originalDuration))
        let trimRelEnd = max(0, min(adjusted.startTime + adjusted.duration, map.originalDuration))
        let scaledStart = map.toScaled(trimRelStart)
        adjusted.startTime = scaledStart
        adjusted.duration = max(0, map.toScaled(trimRelEnd) - scaledStart)
      }
      return adjusted
    }.filter { $0.startTime + $0.duration > 0 && $0.startTime < CMTimeGetSeconds(state.effectiveOutputDuration) }

    let adjustedAutoFocusPaths = Dictionary(
      uniqueKeysWithValues: adjustedZooms
        .filter { $0.isAutoMode }
        .map { segment -> (UUID, [AutoFocusCameraSample]) in
          var path = VideoEditorAutoFocusEngine.trimmedPath(
            state.autoFocusPath(for: segment),
            trimStart: trimStartSeconds,
            trimEnd: trimEndSeconds
          )
          if let map = speedMap {
            path = VideoEditorAutoFocusEngine.scaledPath(path, map: map)
          }
          return (segment.id, path)
        }
    )

    let composition = AVMutableComposition()

    guard let sourceVideoTrack = try await asset.loadTracks(withMediaType: .video).first else {
      throw ExportError.exportFailed
    }
    let sourceFrameDuration = try await sourceFrameDuration(for: sourceVideoTrack)

    guard let compositionVideoTrack = composition.addMutableTrack(
      withMediaType: .video,
      preferredTrackID: kCMPersistentTrackID_Invalid
    ) else {
      throw ExportError.exportFailed
    }

    try compositionVideoTrack.insertTimeRange(timeRange, of: sourceVideoTrack, at: .zero)

    let transform = try await sourceVideoTrack.load(.preferredTransform)
    compositionVideoTrack.preferredTransform = transform

    if let speedMap = speedMap {
      applySpeedScaling(to: compositionVideoTrack, map: speedMap)
    }

    let audioMix = try await addAudioTracks(
      to: composition,
      from: asset,
      timeRange: timeRange,
      settings: state.exportSettings,
      roles: state.audioTrackRoles,
      speedMap: speedMap
    )

    let baseRenderSize: CGSize = state.exportSettings.dimensionPreset != .original
      ? state.exportSettings.exportSize(from: state.naturalSize)
      : state.naturalSize

    let zoomCompositor = ZoomCompositor(
      zooms: adjustedZooms,
      autoFocusPaths: adjustedAutoFocusPaths,
      renderSize: baseRenderSize,
      frameDuration: sourceFrameDuration,
      transitionDuration: state.zoomTransitionDuration,
      backgroundStyle: state.backgroundStyle,
      cameraTransform: state.cameraTransform,
      borderStyle: state.borderStyle,
      borderWidth: state.borderWidth,
      borderColor: state.borderColor,
      cornerRadius: state.backgroundCornerRadius
    )

    let actualCompositionDuration = composition.duration
    let compositionTimeRange = CMTimeRange(start: .zero, duration: actualCompositionDuration)

    let videoComposition = try await zoomCompositor.createVideoComposition(
      for: composition,
      timeRange: compositionTimeRange
    )
    videoComposition.renderSize = baseRenderSize

    guard let exportSession = AVAssetExportSession(
      asset: composition,
      presetName: state.exportSettings.quality.exportPreset
    ) else {
      throw ExportError.sessionCreationFailed
    }

    try? FileManager.default.removeItem(at: outputURL)
    exportSession.outputURL = outputURL
    exportSession.outputFileType = outputFileType(for: state.fileExtension)
    exportSession.videoComposition = videoComposition
    if let audioMix = audioMix {
      exportSession.audioMix = audioMix
    }

    let progressTask = Task { @MainActor in
      while !Task.isCancelled && exportSession.status == .exporting {
        progress(exportSession.progress)
        try? await Task.sleep(nanoseconds: 500_000_000)
      }
    }

    await exportSession.export()
    progressTask.cancel()

    guard exportSession.status == .completed else {
      throw exportSession.error ?? ExportError.exportFailed
    }
  }

  private static func exportVideoOnly(
    state: VideoEditorState,
    to outputURL: URL,
    progress: @escaping (Float) -> Void
  ) async throws {
    guard let asset = state.asset else { throw ExportError.exportFailed }
    let timeRange = CMTimeRange(start: state.trimStart, end: state.trimEnd)
    let composition = AVMutableComposition()

    guard let videoTrack = try await asset.loadTracks(withMediaType: .video).first else {
      throw ExportError.exportFailed
    }
    let sourceFrameDuration = try await sourceFrameDuration(for: videoTrack)

    guard let compositionVideoTrack = composition.addMutableTrack(
      withMediaType: .video,
      preferredTrackID: kCMPersistentTrackID_Invalid
    ) else {
      throw ExportError.exportFailed
    }

    try compositionVideoTrack.insertTimeRange(timeRange, of: videoTrack, at: .zero)

    let transform = try await videoTrack.load(.preferredTransform)
    compositionVideoTrack.preferredTransform = transform

    var videoComposition: AVMutableVideoComposition?
    if state.exportSettings.dimensionPreset != .original {
      let targetSize = state.exportSettings.exportSize(from: state.naturalSize)

      let composition = AVMutableVideoComposition()
      composition.renderSize = targetSize
      composition.frameDuration = sourceFrameDuration

      let instruction = AVMutableVideoCompositionInstruction()
      instruction.timeRange = CMTimeRange(start: .zero, duration: compositionVideoTrack.timeRange.duration)

      let layerInstruction = AVMutableVideoCompositionLayerInstruction(assetTrack: compositionVideoTrack)
      let fittedRect = state.exportSettings.videoContentRect(from: state.naturalSize)
      let scaleTransform = CGAffineTransform(
        scaleX: fittedRect.width / state.naturalSize.width,
        y: fittedRect.height / state.naturalSize.height
      )
      let centerTransform = CGAffineTransform(
        translationX: fittedRect.origin.x,
        y: fittedRect.origin.y
      )

      layerInstruction.setTransform(transform.concatenating(scaleTransform).concatenating(centerTransform), at: .zero)

      instruction.layerInstructions = [layerInstruction]
      composition.instructions = [instruction]

      videoComposition = composition
    }

    guard let exportSession = AVAssetExportSession(
      asset: composition,
      presetName: state.exportSettings.quality.exportPreset
    ) else {
      throw ExportError.sessionCreationFailed
    }

    try? FileManager.default.removeItem(at: outputURL)
    exportSession.outputURL = outputURL
    exportSession.outputFileType = outputFileType(for: state.fileExtension)
    if let videoComposition = videoComposition {
      exportSession.videoComposition = videoComposition
    }

    let progressTask = Task { @MainActor in
      while !Task.isCancelled && exportSession.status == .exporting {
        progress(exportSession.progress)
        try? await Task.sleep(nanoseconds: 100_000_000)
      }
    }

    await exportSession.export()
    progressTask.cancel()

    guard exportSession.status == .completed else {
      throw exportSession.error ?? ExportError.exportFailed
    }
  }

  public static func saveAsCopy(state: VideoEditorState, progress: @escaping (Float) -> Void) async throws -> URL {
    guard let sourceURL = state.videoURL else { throw ExportError.exportFailed }
    let copyURL = generateCopyURL(from: sourceURL)
    try await exportTrimmed(state: state, to: copyURL, progress: progress)
    return copyURL
  }

  // MARK: - Helper Methods

  private static func addAudioTracks(
    to composition: AVMutableComposition,
    from asset: AVAsset,
    timeRange: CMTimeRange,
    settings: ExportSettings,
    roles: [VideoEditorAudioTrackRole],
    speedMap: SpeedTimeMap?
  ) async throws -> AVMutableAudioMix? {
    guard settings.shouldIncludeAudio else { return nil }

    let sourceAudioTracks = try await asset.loadTracks(withMediaType: .audio)
    guard !sourceAudioTracks.isEmpty else { return nil }

    var compositionAudioTracks: [AVMutableCompositionTrack] = []
    for sourceAudioTrack in sourceAudioTracks {
      guard let compositionAudioTrack = composition.addMutableTrack(
        withMediaType: .audio,
        preferredTrackID: kCMPersistentTrackID_Invalid
      ) else {
        throw ExportError.exportFailed
      }

      try compositionAudioTrack.insertTimeRange(timeRange, of: sourceAudioTrack, at: .zero)
      compositionAudioTracks.append(compositionAudioTrack)
    }

    if let speedMap = speedMap {
      for track in compositionAudioTracks {
        applySpeedScaling(to: track, map: speedMap)
      }
    }

    let baseMix = makeAudioMix(
      for: compositionAudioTracks,
      settings: settings,
      roles: roles
    )
    return applyPitchPreservation(
      to: baseMix,
      tracks: compositionAudioTracks,
      speedMap: speedMap
    )
  }

  private static func applySpeedScaling(
    to track: AVMutableCompositionTrack,
    map: SpeedTimeMap
  ) {
    for span in map.spans.reversed() where span.rate != 1.0 {
      let range = CMTimeRange(
        start: CMTime(seconds: span.origStart, preferredTimescale: 600),
        duration: CMTime(seconds: span.origDuration, preferredTimescale: 600)
      )
      let newDuration = CMTime(seconds: span.scaledDuration, preferredTimescale: 600)
      track.scaleTimeRange(range, toDuration: newDuration)
    }
  }

  private static func applyPitchPreservation(
    to baseMix: AVMutableAudioMix?,
    tracks: [AVMutableCompositionTrack],
    speedMap: SpeedTimeMap?
  ) -> AVMutableAudioMix? {
    guard let speedMap = speedMap, !speedMap.isIdentity else { return baseMix }

    let mix = baseMix ?? AVMutableAudioMix()
    let existing = (mix.inputParameters as? [AVMutableAudioMixInputParameters]) ?? []
    let existingByTrack = Dictionary(
      existing.map { ($0.trackID, $0) },
      uniquingKeysWith: { first, _ in first }
    )

    mix.inputParameters = tracks.map { track in
      let params = existingByTrack[track.trackID] ?? AVMutableAudioMixInputParameters(track: track)
      params.audioTimePitchAlgorithm = .spectral
      return params
    }
    return mix
  }

  private static func makeAudioMix(
    for asset: AVAsset,
    settings: ExportSettings,
    roles: [VideoEditorAudioTrackRole],
    logPrefix: String = "[Export]"
  ) async throws -> AVMutableAudioMix? {
    guard settings.audioMode == .custom else { return nil }

    let audioTracks = try await asset.loadTracks(withMediaType: .audio)
    guard !audioTracks.isEmpty else { return nil }

    return makeAudioMix(
      for: audioTracks,
      settings: settings,
      roles: roles
    )
  }

  private static func makeAudioMix(
    for audioTracks: [AVAssetTrack],
    settings: ExportSettings,
    roles: [VideoEditorAudioTrackRole]
  ) -> AVMutableAudioMix? {
    guard settings.audioMode == .custom else { return nil }

    let resolvedRoles: [VideoEditorAudioTrackRole] = roles.count == audioTracks.count
      ? roles
      : VideoEditorAudioTrackRole.roles(forAudioTrackCount: audioTracks.count)

    return VideoEditorAudioMixFactory.makeAudioMix(
      for: audioTracks,
      settings: settings,
      roles: resolvedRoles
    )
  }

  public static func generateCopyFilename(from originalURL: URL) -> String {
    let baseName = originalURL.deletingPathExtension().lastPathComponent
    let ext = originalURL.pathExtension
    return "\(baseName)_trimmed.\(ext)"
  }

  public static func generateCopyURL(from originalURL: URL) -> URL {
    let directory = originalURL.deletingLastPathComponent()
    let baseName = originalURL.deletingPathExtension().lastPathComponent
    let ext = originalURL.pathExtension
    var copyURL = directory.appendingPathComponent("\(baseName)_trimmed.\(ext)")

    var counter = 1
    while FileManager.default.fileExists(atPath: copyURL.path) {
      copyURL = directory.appendingPathComponent("\(baseName)_trimmed_\(counter).\(ext)")
      counter += 1
    }

    return copyURL
  }

  private static func outputFileType(for extension: String) -> AVFileType {
    switch `extension`.lowercased() {
    case "mp4": return .mp4
    case "mov": return .mov
    default: return .mp4
    }
  }

  private static func sourceFrameDuration(for videoTrack: AVAssetTrack) async throws -> CMTime {
    let nominalFrameRate = try await videoTrack.load(.nominalFrameRate)
    if nominalFrameRate > 0 {
      return CMTime(seconds: 1.0 / Double(nominalFrameRate), preferredTimescale: 60_000)
    }

    let minFrameDuration = try await videoTrack.load(.minFrameDuration)
    if minFrameDuration.isValid && minFrameDuration.seconds > 0 {
      return minFrameDuration
    }

    return CMTime(value: 1, timescale: 30)
  }

  public enum ExportError: Error, LocalizedError {
    case sessionCreationFailed
    case exportFailed

    public var errorDescription: String? {
      switch self {
      case .sessionCreationFailed: return L10n.VideoExport.sessionCreationFailed
      case .exportFailed: return L10n.VideoExport.exportFailed
      }
    }
  }
}

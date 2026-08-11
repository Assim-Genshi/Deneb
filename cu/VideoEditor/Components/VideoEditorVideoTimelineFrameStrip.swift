//
//  VideoTimelineFrameStrip.swift
//  cu
//
//  Horizontal strip of video frame thumbnails
//

import SwiftUI

public struct VideoTimelineFrameStrip: View {
  let thumbnails: [NSImage]
  let isLoading: Bool
  let height: CGFloat

  public init(thumbnails: [NSImage], isLoading: Bool, height: CGFloat = 54) {
    self.thumbnails = thumbnails
    self.isLoading = isLoading
    self.height = height
  }

  public var body: some View {
    GeometryReader { geometry in
      if isLoading && thumbnails.isEmpty {
        HStack(spacing: 8) {
          Spacer()
          ProgressView()
            .scaleEffect(0.7)
          Text("Extracting frames...")
            .font(.system(size: 11, weight: .medium))
            .foregroundStyle(.secondaryContent)
          Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black.opacity(0.25))
      } else if thumbnails.isEmpty {
        Rectangle()
          .fill(Color.black.opacity(0.3))
      } else {
        HStack(spacing: 0) {
          ForEach(0..<thumbnails.count, id: \.self) { index in
            Image(nsImage: thumbnails[index])
              .resizable()
              .aspectRatio(contentMode: .fill)
              .frame(width: max(geometry.size.width / CGFloat(thumbnails.count), 1))
              .clipped()
          }
        }
      }
    }
    .frame(height: height)
    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
  }
}

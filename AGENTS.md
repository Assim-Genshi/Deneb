# Agent Guidelines & Project Rules for cu

This codebase contains custom guidelines and rules that all AI agents working on **cu** must follow strictly.

---

## 🚫 Critical Directives

### 1. Never Execute Build Commands
- **DO NOT** run build commands (such as `xcodebuild`, `swift build`, etc.).
- The user will build the application in Xcode and provide direct build and runtime feedback. Always make the requested code changes cleanly and wait for user feedback.

### 2. Preserve User UI Modifications
- **NEVER** overwrite, revert, or modify UI changes, layout tweaks, or styling decisions made manually by the user.
- Build upon existing user UI work without altering their aesthetic choices unless explicitly directed.

---

## 📐 Code Organization & Architecture

### 3. Modular Component & Style File Structure
- Keep all code strictly organized into dedicated files and component folders:
  - Place individual reusable UI components in their own standalone files (e.g. `Toolbar/Components/`, `VideoEditor/Components/`, `Preferences/Components/`).
  - Store layout constants, design tokens, button styles, and spacing rules in dedicated module style files (e.g. [`RecordingToolbarStyles.swift`](file:///Users/assimgenshi/Documents/2.coding%20project/cu/cu/Toolbar/Components/RecordingToolbarStyles.swift), [`VideoEditorStyles.swift`](file:///Users/assimgenshi/Documents/2.coding%20project/cu/cu/VideoEditor/Components/VideoEditorStyles.swift)).
  - Avoid inline styling macros or monolithic view files.

### 4. Use Centralized Dynamic Accent Color System
- Always utilize the dynamic accent color system managed by [`AccentColorManager.swift`](file:///Users/assimgenshi/Documents/2.coding%20project/cu/cu/Preferences/AccentColorManager.swift).
- Use `cuAccentColor()`, `Color.cuAccent`, or `AccentColorManager.shared.currentColor` instead of hardcoded accent colors to support dynamic user theme selection across all UI views.

### 5. Always Use `.continuous` Corner Radius
- Whenever creating rounded rectangles or clipping shapes, always specify continuous corner curvature:
  ```swift
  RoundedRectangle(cornerRadius: 10, style: .continuous)
  ```
- Avoid using legacy `.cornerRadius(...)` modifiers or non-continuous corner styles.

---

## 🎨 UI & Animation Guidelines

### 6. Interactive Button Styles & Animations
- Use spring physics for natural tactile feedback (`ToolbarConstants.springAnimation` or `.spring(response: 0.25, dampingFraction: 0.7)`).
- Use `ToolbarScaleButtonStyle` for hover (`1.04`) and press (`0.94`) scale effects.
- **Active State Rule**: When a button or tab is currently active (`isSelected == true`), disable scale and hover animations (`ToolbarScaleButtonStyle(isEnabled: !isSelected)`).
- **Hover Rule**: Hover states on inactive buttons should modify only icon/text foreground opacity (e.g. `0.6` $\rightarrow$ `1.0`), keeping the background transparent (`Color.clear`).

### 7. macOS Version Compatibility & SF Symbols
- When animating SF Symbol transitions, provide a macOS 14 fallback:
  ```swift
  if #available(macOS 15.0, *) {
    self.contentTransition(.symbolEffect(.replace.magic(fallback: .downUp.wholeSymbol), options: .nonRepeating))
  } else if #available(macOS 14.0, *) {
    self.contentTransition(.symbolEffect(.replace, options: .nonRepeating))
  }
  ```

### 8. Floating Window & Mouse Event Handling
- When building floating accessory panels (`NSPanel`), use `FirstMouseHostingView` to override `acceptsFirstMouse(for event:)` on `NSHostingView` so that first clicks register immediately without window activation delays.

//
//  PreferencesSettingRow.swift
//  cu
//
//  Reusable preferences setting row styled like Snapzy Preferences
//

import SwiftUI

struct PreferencesSettingRow<Content: View>: View {
    let icon: String
    let title: String
    let description: String?
    @ViewBuilder let content: () -> Content

    init(
        icon: String,
        title: String,
        description: String? = nil,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.icon = icon
        self.title = title
        self.description = description
        self.content = content
    }

    var body: some View {
        HStack(spacing: 14) {
            // Icon container
            ZStack {
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(Color.content.opacity(0.06))
                    .frame(width: 28, height: 28)

                Image(systemName: icon)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(cuAccentColor())
            }

            // Labels
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.content)

                if let description {
                    Text(description)
                        .font(.system(size: 11))
                        .foregroundColor(.secondaryContent)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            Spacer(minLength: 12)

            // Custom content (Toggles, Pickers, Swatches)
            content()
        }
        .padding(.vertical, 4)
    }
}

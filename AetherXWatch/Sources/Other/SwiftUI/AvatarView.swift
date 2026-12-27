//
// Copyright 2026 Calin Ilie.
//
// SPDX-License-Identifier: AGPL-3.0-only.
// Please see LICENSE files in the repository root for full details.
//

import SwiftUI

/// Initials in a coloured circle, replaced by the profile picture once it loads.
struct AvatarView: View {
    let name: String
    let mxcURL: URL?
    let size: CGFloat

    @Environment(\.avatarImageLoader) private var avatarImageLoader
    /// Kept with its URL, so a changed or removed picture never shows the old one.
    @State private var loaded: (url: URL, image: UIImage)?

    var body: some View {
        ZStack {
            Circle().fill(Color.compound.bgAccentRest)
            Text(initials).font(.system(size: size * 0.45, weight: .semibold)).foregroundStyle(Color.compound.textOnSolidPrimary)
            if let image {
                Image(uiImage: image).resizable().scaledToFill()
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .accessibilityHidden(true)
        .task(id: mxcURL) { await loadImage() }
    }

    private var initials: String {
        let letters = name.split(separator: " ").prefix(2).compactMap { $0.first(where: \.isLetter) }
        return letters.isEmpty ? "#" : String(letters).uppercased()
    }

    private var image: UIImage? {
        guard let mxcURL else { return nil }
        return loaded?.url == mxcURL ? loaded?.image : avatarImageLoader?.cachedImage(for: mxcURL)
    }

    private func loadImage() async {
        guard let mxcURL, loaded?.url != mxcURL,
              let image = await avatarImageLoader?.image(for: mxcURL), !Task.isCancelled else { return }
        loaded = (mxcURL, image)
    }
}

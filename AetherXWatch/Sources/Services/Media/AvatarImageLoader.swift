//
// Copyright 2026 Calin Ilie.
//
// SPDX-License-Identifier: AGPL-3.0-only.
// Please see LICENSE files in the repository root for full details.
//

import SwiftUI

protocol AvatarImageLoaderProtocol: AnyObject {
    /// The picture if it's already in memory, so a recycled row doesn't flash its initials.
    func cachedImage(for url: URL) -> UIImage?
    /// `nil` when the picture couldn't be loaded; failures aren't cached, so asking again retries.
    func image(for url: URL) async -> UIImage?
}

/// Loads profile pictures at one size for every avatar, so a person's picture is fetched and decoded once
/// however many rows and messages show it.
final class AvatarImageLoader: AvatarImageLoaderProtocol {
    typealias LoadData = (URL) async -> Data?

    /// Sharp up to 48 pt on the watch's 2x screens, and a size homeservers usually have ready.
    static let pixelSize = 96
    private static let cacheLimit = 100

    private let loadData: LoadData
    private let cache = NSCache<NSURL, UIImage>()
    /// Requests for a picture that is already loading wait for that load instead of starting another.
    private var inFlight: [URL: Task<UIImage?, Never>] = [:]

    init(loadData: @escaping LoadData) {
        self.loadData = loadData
        cache.countLimit = Self.cacheLimit
    }

    convenience init(clientProxy: ClientProxyProtocol) {
        self.init { url in
            guard let source = MediaSourceProxy(url: url.absoluteString) else { return nil }
            return await clientProxy.loadThumbnail(for: source, width: Self.pixelSize, height: Self.pixelSize)
        }
    }

    func cachedImage(for url: URL) -> UIImage? {
        cache.object(forKey: url as NSURL)
    }

    func image(for url: URL) async -> UIImage? {
        if let image = cachedImage(for: url) {
            return image
        }
        if let task = inFlight[url] {
            return await task.value
        }

        // Its own task: a row scrolling away mustn't cancel the load for the others waiting on it.
        let task = Task { [loadData] () -> UIImage? in
            guard let data = await loadData(url) else { return nil }
            let maxPixelSize = CGFloat(Self.pixelSize)
            return await Task.detached { UIImage.downsampled(from: data, maxPixelSize: maxPixelSize) }.value
        }
        inFlight[url] = task
        let image = await task.value
        inFlight[url] = nil
        if let image {
            cache.setObject(image, forKey: url as NSURL)
        }
        return image
    }
}

extension EnvironmentValues {
    /// `nil` shows initials, e.g. in previews.
    @Entry var avatarImageLoader: AvatarImageLoaderProtocol?
}

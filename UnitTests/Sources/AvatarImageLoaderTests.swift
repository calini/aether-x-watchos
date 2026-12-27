//
// Copyright 2026 Calin Ilie.
//
// SPDX-License-Identifier: AGPL-3.0-only.
// Please see LICENSE files in the repository root for full details.
//

@testable import AetherXWatch
import SwiftUI
import Testing

struct AvatarImageLoaderTests {
    private let url = URL(string: "mxc://example.org/bob")!

    @Test
    func aLoadedPictureIsCached() async throws {
        let requests = Recorder<URL>()
        let data = try #require(Self.makeImageData())
        let loader = AvatarImageLoader { requests.values.append($0); return data }

        #expect(loader.cachedImage(for: url) == nil)
        let image = try #require(await loader.image(for: url))

        #expect(loader.cachedImage(for: url) === image)
        #expect(await loader.image(for: url) === image)
        #expect(requests.values == [url])
        #expect(max(image.size.width, image.size.height) <= CGFloat(AvatarImageLoader.pixelSize))
    }

    @Test
    func concurrentRequestsShareALoadThatOutlivesACancelledRow() async throws {
        let requests = Recorder<URL>()
        let gate = AsyncGate()
        let data = try #require(Self.makeImageData())
        let loader = AvatarImageLoader { requests.values.append($0); await gate.wait(); return data }

        let first = Task { await loader.image(for: url) }
        try await waitUntil { requests.values.count == 1 }
        let second = Task { await loader.image(for: url) }
        first.cancel()
        await gate.open()

        #expect(await second.value != nil)
        #expect(requests.values == [url])
    }

    @Test
    func failuresAreRetried() async {
        let requests = Recorder<URL>()
        let loader = AvatarImageLoader { requests.values.append($0); return requests.values.count == 1 ? nil : Data([0x00]) }

        #expect(await loader.image(for: url) == nil)
        #expect(await loader.image(for: url) == nil) // Not an image.
        #expect(requests.values.count == 2)
        #expect(loader.cachedImage(for: url) == nil)
    }

    @Test
    func asksTheClientForOneSharedSize() async throws {
        let clientProxy = ClientProxyMock()
        clientProxy.loadThumbnailForWidthHeightReturnValue = Self.makeImageData()
        let loader = AvatarImageLoader(clientProxy: clientProxy)

        #expect(await loader.image(for: url) != nil)

        let arguments = try #require(clientProxy.loadThumbnailForWidthHeightReceivedArguments)
        #expect(arguments.source.url == url.absoluteString)
        #expect(arguments.width == AvatarImageLoader.pixelSize)
        #expect(arguments.height == AvatarImageLoader.pixelSize)
    }

    private static func makeImageData() -> Data? {
        let renderer = ImageRenderer(content: Color.blue.frame(width: 300, height: 200))
        renderer.scale = 1
        return renderer.uiImage?.pngData()
    }
}

//
// Copyright 2026 Calin Ilie.
//
// SPDX-License-Identifier: AGPL-3.0-only.
// Please see LICENSE files in the repository root for full details.
//

import Combine
@testable import AetherXWatch
import Foundation
import Testing

@Suite
struct SettingsScreenViewModelTests {
    @Test
    func showsIdentityAndVerification() async throws {
        let setup = Setup()
        setup.verification.send(.unverified)
        let viewModel = SettingsScreenViewModel(clientProxy: setup.clientProxy)

        try await waitUntil { viewModel.context.viewState.displayName == "Me" }
        try await waitUntil { viewModel.context.viewState.avatarURL == URL(string: "mxc://example.org/me") }
        #expect(viewModel.context.viewState.userID == "@me:example.org")
        #expect(viewModel.context.viewState.verification == .unverified)
    }

    @Test
    func signOutNeedsConfirmation() {
        let viewModel = SettingsScreenViewModel(clientProxy: Setup().clientProxy)
        var signedOut = false
        let cancellable = viewModel.actionsPublisher.sink { if case .signOut = $0 { signedOut = true } }

        viewModel.context.send(viewAction: .signOut)
        #expect(viewModel.context.viewState.bindings.isConfirmingSignOut)
        #expect(!signedOut)

        viewModel.context.send(viewAction: .confirmSignOut)
        #expect(signedOut)
        cancellable.cancel()
    }

    @Test
    func unverifiedSessionsCanVerify() async throws {
        let setup = Setup()
        setup.verification.send(.unverified)
        let viewModel = SettingsScreenViewModel(clientProxy: setup.clientProxy)
        var requested = false
        let cancellable = viewModel.actionsPublisher.sink { if case .verifySession = $0 { requested = true } }

        try await waitUntil { viewModel.context.viewState.canVerify }
        viewModel.context.send(viewAction: .verifySession)

        #expect(requested)
        setup.verification.send(.verified)
        try await waitUntil { !viewModel.context.viewState.canVerify }
        cancellable.cancel()
    }

    @Test
    func checksAudioSupport() async throws {
        let gate = AsyncGate()
        let viewModel = SettingsScreenViewModel(clientProxy: Setup().clientProxy) {
            await gate.wait()
            return true
        }

        viewModel.context.send(viewAction: .checkAudioSupport)
        #expect(viewModel.context.viewState.audioSupport == .checking)

        await gate.open()
        try await waitUntil { viewModel.context.viewState.audioSupport == .supported }
    }

    @Test
    func reportsMissingAudioSupport() async throws {
        let viewModel = SettingsScreenViewModel(clientProxy: Setup().clientProxy) { false }

        viewModel.context.send(viewAction: .checkAudioSupport)
        try await waitUntil { viewModel.context.viewState.audioSupport == .unsupported }
    }
}

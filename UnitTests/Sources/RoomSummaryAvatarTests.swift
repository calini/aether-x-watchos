//
// Copyright 2026 Calin Ilie.
//
// SPDX-License-Identifier: AGPL-3.0-only.
// Please see LICENSE files in the repository root for full details.
//

@testable import AetherXWatch
import Foundation
import MatrixRustSDK
import Testing

struct RoomSummaryAvatarTests {
    private let room = "mxc://example.org/room"
    private let bob = "mxc://example.org/bob"

    @Test
    func theRoomsOwnPictureWins() {
        #expect(RoomSummary.avatarURL(roomAvatarURL: room, isDirect: true, heroes: [hero(bob)]) == URL(string: room))
        #expect(RoomSummary.avatarURL(roomAvatarURL: room, isDirect: false, heroes: []) == URL(string: room))
    }

    @Test
    func directMessagesFallBackToTheOtherPerson() {
        #expect(RoomSummary.avatarURL(roomAvatarURL: nil, isDirect: true, heroes: [hero(bob)]) == URL(string: bob))
        // A removed room picture can come through as an empty string.
        #expect(RoomSummary.avatarURL(roomAvatarURL: "", isDirect: true, heroes: [hero(bob)]) == URL(string: bob))
    }

    @Test
    func groupsNeverShowOneMembersPicture() {
        #expect(RoomSummary.avatarURL(roomAvatarURL: nil, isDirect: false, heroes: [hero(bob)]) == nil)
        #expect(RoomSummary.avatarURL(roomAvatarURL: nil, isDirect: true, heroes: [hero(bob), hero(nil)]) == nil)
    }

    @Test
    func noPictureAnywhereShowsInitials() {
        #expect(RoomSummary.avatarURL(roomAvatarURL: nil, isDirect: true, heroes: []) == nil)
        #expect(RoomSummary.avatarURL(roomAvatarURL: nil, isDirect: true, heroes: [hero(nil)]) == nil)
    }

    private func hero(_ avatarURL: String?) -> RoomHero {
        RoomHero(userId: "@bob:example.org", displayName: "Bob", avatarUrl: avatarURL, status: nil, call: nil)
    }
}

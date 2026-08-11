import XCTest
@testable import ApplePie

final class ModelDefaultsTests: XCTestCase {
    func testUserProfileDefaultsToEditableEmojiIdentity() {
        let profile = UserProfile(displayName: "Pola")

        XCTAssertEqual(profile.avatarEmoji, "🐢")
        XCTAssertEqual(profile.backgroundColorHex, "#FFD43B")
        XCTAssertEqual(profile.earnedEmojiIDs, [])
    }

    func testFriendCardStoresQRIdentity() {
        let card = FriendCard(ownerProfileID: UUID(), friendProfileID: UUID())

        XCTAssertEqual(card.avatarEmoji, "🐢")
        XCTAssertEqual(card.backgroundColorHex, "#FFD43B")
    }

    func testUserProfileRetainsItsSuppliedID() {
        let id = UUID()

        XCTAssertEqual(UserProfile(id: id, displayName: "Alex").id, id)
    }

    func testFriendCardDefaultsToActiveRelationship() {
        let card = FriendCard(ownerProfileID: UUID(), friendProfileID: UUID())

        XCTAssertEqual(card.relationshipStatus, "active")
        XCTAssertFalse(card.isFavorite)
    }

    func testPlaceDefaultsToUnfavourited() {
        let place = Place(name: "Seoul Forest")

        XCTAssertFalse(place.isFavorite)
        XCTAssertNil(place.imageURL)
    }

    func testVisitRecordKeepsFeatureReferenceIDsAndDefaults() {
        let profileID = UUID()
        let friendCardID = UUID()
        let placeID = UUID()
        let record = VisitRecord(
            profileID: profileID,
            friendCardID: friendCardID,
            placeID: placeID
        )

        XCTAssertEqual(record.profileID, profileID)
        XCTAssertEqual(record.friendCardID, friendCardID)
        XCTAssertEqual(record.placeID, placeID)
        XCTAssertEqual(record.status, "planned")
        XCTAssertNil(record.rating)
    }
}

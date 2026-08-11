import XCTest
@testable import ApplePie

final class QRExchangeTests: XCTestCase {
    private func makePayload(
        color: String = "#FFD43B",
        avatarEmoji: String = "🐢",
        rewardIDs: [String] = ["naeyeonsan-12-falls"]
    ) -> QRCardPayload {
        QRCardPayload(
            schemaVersion: 1,
            profileID: UUID(uuidString: "11111111-1111-1111-1111-111111111111")!,
            nickname: "Pola",
            introduction: "대전에서 온 폴라입니다.",
            avatarEmoji: avatarEmoji,
            backgroundColorHex: color,
            earnedEmojiIDs: rewardIDs,
            updatedAt: Date(timeIntervalSince1970: 0)
        )
    }

    func testPayloadRoundTrip() throws {
        let payload = makePayload()

        XCTAssertEqual(try QRCardCodec.decode(QRCardCodec.encode(payload)), payload)
    }

    func testRejectsForeignPrefix() {
        XCTAssertThrowsError(try QRCardCodec.decode("https://example.com"))
    }

    func testRejectsInvalidColor() {
        XCTAssertThrowsError(try QRCardCodec.validate(makePayload(color: "red")))
    }

    func testRejectsUnknownRewardIdentifier() {
        XCTAssertThrowsError(try QRCardCodec.validate(makePayload(rewardIDs: ["unknown-reward"])))
    }

    func testRejectsUnsupportedAvatarEmoji() {
        XCTAssertThrowsError(try QRCardCodec.validate(makePayload(avatarEmoji: "😀")))
    }

    func testExchangeViewModelRequiresExplicitSave() throws {
        let payload = makePayload()
        var savedPayloads: [QRCardPayload] = []
        let viewModel = QRExchangeViewModel(localPayload: payload) { scanned in
            savedPayloads.append(scanned)
        }

        viewModel.handleScanResult(.success(payload))

        XCTAssertEqual(viewModel.pendingScannedPayload, payload)
        XCTAssertEqual(savedPayloads, [])
        XCTAssertFalse(viewModel.didSaveFriend)
    }

    func testExchangeViewModelMarksSuccessOnlyAfterSaveReturns() throws {
        let payload = makePayload()
        var savedPayloads: [QRCardPayload] = []
        let viewModel = QRExchangeViewModel(localPayload: payload) { scanned in
            savedPayloads.append(scanned)
        }

        viewModel.handleScanResult(.success(payload))
        try viewModel.confirmSave()

        XCTAssertEqual(savedPayloads, [payload])
        XCTAssertNil(viewModel.pendingScannedPayload)
        XCTAssertTrue(viewModel.didSaveFriend)
    }
}

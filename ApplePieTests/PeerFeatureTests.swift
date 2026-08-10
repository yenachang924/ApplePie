import XCTest
@testable import ApplePie

final class PeerFeatureTests: XCTestCase {
    func testFrameRoundTripPreservesEverySharedCardField() throws {
        let card = PeerCardPayload(
            nickname: "마루",
            introduction: "한강 산책을 좋아해요.",
            hair: "short-bob",
            headband: "red-ribbon",
            cardColorHex: "#FF5A5F",
            emoji: "🍎"
        )

        var buffer = try PeerMessageFrame.encode(.profile(card))

        XCTAssertEqual(try PeerMessageFrame.decodeAvailable(from: &buffer), [.profile(card)])
        XCTAssertTrue(buffer.isEmpty)
    }

    func testFrameDecoderRejectsADeclaredPayloadBeyondTheSafetyLimit() {
        var frame = Data([0x00, 0x10, 0x00, 0x01])

        XCTAssertThrowsError(try PeerMessageFrame.decodeAvailable(from: &frame)) { error in
            XCTAssertEqual(error as? PeerMessageFrameError, .payloadTooLarge)
        }
    }

    func testAcceptingAnIncomingRequestLeadsToASaveRequestAfterPayloadReceipt() {
        let card = PeerCardPayload(
            nickname: "도토리",
            introduction: "전시 보러 가요.",
            hair: "curly",
            headband: "none",
            cardColorHex: "#4A90E2",
            emoji: "🎨"
        )
        var state = PeerExchangeState()

        state.receiveIncomingRequest(card)
        XCTAssertEqual(state.phase, .awaitingIncomingAcceptance)

        state.acceptIncomingRequest()
        XCTAssertEqual(state.phase, .awaitingPayload)

        state.receiveIncomingProfile(card)
        XCTAssertEqual(state.phase, .requestingSave(card))
        XCTAssertEqual(state.pendingSaveCard, card)
    }

    func testRecipientWaitsForCompletionAfterSendingSaveRequest() {
        let card = PeerCardPayload(
            nickname: "하늘",
            introduction: "사진 찍기를 좋아해요.",
            hair: "long",
            headband: "blue",
            cardColorHex: "#6C5CE7",
            emoji: "📷"
        )
        var state = PeerExchangeState()

        state.receiveIncomingRequest(card)
        state.acceptIncomingRequest()
        state.receiveIncomingProfile(card)
        state.sentSaveRequest()

        XCTAssertEqual(state.phase, .awaitingCompletion)
        XCTAssertEqual(state.pendingSaveCard, card)

        state.complete()

        XCTAssertEqual(state.phase, .completed)
        XCTAssertNil(state.pendingSaveCard)
    }
}

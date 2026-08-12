import XCTest
@testable import ApplePie

final class QRExchangeTests: XCTestCase {
    private let referenceDate = Date(timeIntervalSince1970: 1_783_468_800) // 2026-08-11 00:00:00 UTC

    private func makePayload(
        color: String = "#FFD43B",
        avatarEmoji: String = "🐢",
        rewardIDs: [String] = ["naeyeonsan-12-falls"],
        featuredRewardEmojiID: String? = "naeyeonsan-12-falls",
        schemaVersion: Int = 1,
        updatedAt: Date = Date(timeIntervalSince1970: 1_783_468_800)
    ) -> QRCardPayload {
        QRCardPayload(
            schemaVersion: schemaVersion,
            profileID: UUID(uuidString: "11111111-1111-1111-1111-111111111111")!,
            nickname: "Pola",
            introduction: "대전에서 온 폴라입니다.",
            avatarEmoji: avatarEmoji,
            backgroundColorHex: color,
            earnedEmojiIDs: rewardIDs,
            featuredRewardEmojiID: featuredRewardEmojiID,
            updatedAt: updatedAt
        )
    }

    func testPayloadRoundTrip() throws {
        let payload = makePayload()

        XCTAssertEqual(
            try QRCardCodec.decode(QRCardCodec.encode(payload), referenceDate: referenceDate),
            payload
        )
    }

    @MainActor
    func testInlineQRStateReplacesGeneratedPayloadWhenProfileChanges() {
        let initial = makePayload()
        var updated = initial
        updated.nickname = "Haru"
        updated.updatedAt = initial.updatedAt.addingTimeInterval(1)
        let state = ProfileInlineQRState(payload: initial)

        state.updatePayload(updated)

        XCTAssertEqual(state.payload, updated)
        XCTAssertEqual(state.viewModel.localPayload, updated)
    }

    func testRejectsForeignPrefix() {
        XCTAssertThrowsError(try QRCardCodec.decode("https://example.com", referenceDate: referenceDate))
    }

    func testRejectsInvalidColor() {
        XCTAssertThrowsError(try QRCardCodec.validate(makePayload(color: "red"), referenceDate: referenceDate))
    }

    func testRejectsUnknownRewardIdentifier() {
        XCTAssertThrowsError(try QRCardCodec.validate(makePayload(rewardIDs: ["unknown-reward"]), referenceDate: referenceDate))
    }

    func testAcademyRewardRoundTripsThroughQR() throws {
        let payload = makePayload(
            rewardIDs: ["academy-postech-cbl"],
            featuredRewardEmojiID: "academy-postech-cbl"
        )

        XCTAssertEqual(
            try QRCardCodec.decode(QRCardCodec.encode(payload), referenceDate: referenceDate),
            payload
        )
    }

    func testRejectsUnsupportedAvatarEmoji() {
        XCTAssertThrowsError(try QRCardCodec.validate(makePayload(avatarEmoji: "😀"), referenceDate: referenceDate))
    }

    func testEveryCuratedAnimalAndPlantAvatarRoundTripsThroughQR() throws {
        let curatedAvatars = ["🐢", "🐶", "🐱", "🐰", "🦊", "🐼", "🐻", "🐸", "🐳", "🐝", "🦋", "🌿", "🌱", "🌵", "🌸", "🌷", "🍀", "🍎", "🌊", "⭐️"]

        for avatar in curatedAvatars {
            let payload = makePayload(avatarEmoji: avatar)

            XCTAssertEqual(
                try QRCardCodec.decode(QRCardCodec.encode(payload), referenceDate: referenceDate),
                payload,
                "\(avatar) should remain usable in a QR profile card"
            )
        }
    }

    func testRejectsDuplicateRewardIdentifier() {
        XCTAssertThrowsError(
            try QRCardCodec.validate(
                makePayload(rewardIDs: ["naeyeonsan-12-falls", "naeyeonsan-12-falls"]),
                referenceDate: referenceDate
            )
        )
    }

    func testRejectsFeaturedRewardOutsideEarnedList() {
        XCTAssertThrowsError(
            try QRCardCodec.validate(
                makePayload(
                    rewardIDs: ["naeyeonsan-12-falls"],
                    featuredRewardEmojiID: "jukdo-market"
                ),
                referenceDate: referenceDate
            )
        )
    }

    func testRejectsUnsupportedSchemaVersion() {
        XCTAssertThrowsError(
            try QRCardCodec.validate(
                makePayload(schemaVersion: 2),
                referenceDate: referenceDate
            )
        )
    }

    func testRejectsCanonicalBase64URLPaddingCharacter() throws {
        let encoded = try QRCardCodec.encode(makePayload())

        XCTAssertThrowsError(
            try QRCardCodec.decode(encoded + "=", referenceDate: referenceDate)
        )
    }

    func testRejectsCanonicalBase64URLStandardAlphabetCharacter() {
        XCTAssertThrowsError(
            try QRCardCodec.decode("\(QRCardCodec.prefix)+", referenceDate: referenceDate)
        )
    }

    func testRepresentativeLongPayloadStillEncodesWithinByteLimit() throws {
        let payload = QRCardPayload(
            schemaVersion: QRCardCodec.supportedSchemaVersion,
            profileID: UUID(uuidString: "11111111-1111-1111-1111-111111111111")!,
            nickname: String(repeating: "폴", count: ProfilePresets.editorNameLimit),
            introduction: String(repeating: "가", count: ProfilePresets.editorIntroductionLimit),
            avatarEmoji: ProfilePresets.avatarEmojis.last!,
            backgroundColorHex: "#FFFFFF",
            earnedEmojiIDs: PohangPlaceCatalog.places.map(\.rewardEmojiID),
            featuredRewardEmojiID: PohangPlaceCatalog.places.map(\.rewardEmojiID).first,
            updatedAt: referenceDate
        )

        let encoded = try QRCardCodec.encode(payload)

        XCTAssertLessThanOrEqual(encoded.lengthOfBytes(using: .utf8), QRCardCodec.maxEncodedBytes)
    }

    func testByteHeavyUnicodePayloadIsRejectedWhenEncodedPayloadExceedsLimit() {
        let payload = QRCardPayload(
            schemaVersion: QRCardCodec.supportedSchemaVersion,
            profileID: UUID(uuidString: "11111111-1111-1111-1111-111111111111")!,
            nickname: String(repeating: "가", count: ProfilePresets.editorNameLimit),
            introduction: String(repeating: "👨‍👩‍👧‍👦", count: ProfilePresets.editorIntroductionLimit),
            avatarEmoji: ProfilePresets.avatarEmojis.first!,
            backgroundColorHex: "#FFFFFF",
            earnedEmojiIDs: PohangPlaceCatalog.places.map(\.rewardEmojiID),
            featuredRewardEmojiID: PohangPlaceCatalog.places.map(\.rewardEmojiID).first,
            updatedAt: referenceDate
        )

        XCTAssertThrowsError(try QRCardCodec.encode(payload)) { error in
            XCTAssertEqual(error as? QRCardCodecError, .encodedPayloadTooLarge)
        }
    }

    func testRejects2049BytePayload() {
        let oversizedString = String(repeating: "a", count: QRCardCodec.maxEncodedBytes + 1)

        XCTAssertThrowsError(try QRCardCodec.decode(oversizedString, referenceDate: referenceDate)) { error in
            XCTAssertEqual(error as? QRCardCodecError, .encodedPayloadTooLarge)
        }
    }

    func testLegacyPayloadWithoutFeaturedRewardDecodesAsNil() throws {
        let legacy = """
        {"avatarEmoji":"🐢","backgroundColorHex":"#FFD43B","earnedEmojiIDs":["naeyeonsan-12-falls"],"introduction":"대전에서 온 폴라입니다.","nickname":"Pola","profileID":"11111111-1111-1111-1111-111111111111","schemaVersion":1,"updatedAt":1783468800000}
        """
        let encoded = QRCardCodec.prefix + Data(legacy.utf8)
            .base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")

        let payload = try QRCardCodec.decode(encoded, referenceDate: referenceDate)

        XCTAssertNil(payload.featuredRewardEmojiID)
    }

    func testRejectsUpdatedAtTooFarInFuture() {
        let futureDate = referenceDate.addingTimeInterval(QRCardValidationPolicy.maxFutureDrift + 1)

        XCTAssertThrowsError(
            try QRCardCodec.validate(
                makePayload(updatedAt: futureDate),
                referenceDate: referenceDate
            )
        )
    }

    func testRejectsUpdatedAtBeforeSupportedLowerBound() {
        let tooOldDate = QRCardValidationPolicy.minimumUpdatedAt.addingTimeInterval(-1)

        XCTAssertThrowsError(
            try QRCardCodec.validate(
                makePayload(updatedAt: tooOldDate),
                referenceDate: referenceDate
            )
        )
    }

    func testMergeProtectionRejectsOlderIncomingPayload() throws {
        let incoming = makePayload(updatedAt: Date(timeIntervalSince1970: 1_783_468_700))
        let existingDate = Date(timeIntervalSince1970: 1_783_468_750)

        XCTAssertFalse(
            try QRCardCodec.shouldAcceptIncomingUpdate(
                incoming,
                replacingExistingUpdatedAt: existingDate,
                referenceDate: referenceDate
            )
        )
    }

    func testMergeProtectionAcceptsNewerIncomingPayload() throws {
        let incoming = makePayload(updatedAt: Date(timeIntervalSince1970: 1_783_468_900))
        let existingDate = Date(timeIntervalSince1970: 1_783_468_750)

        XCTAssertTrue(
            try QRCardCodec.shouldAcceptIncomingUpdate(
                incoming,
                replacingExistingUpdatedAt: existingDate,
                referenceDate: referenceDate
            )
        )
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

    func testScannerOnlyViewModelRetainsExplicitSaveContract() throws {
        let payload = makePayload()
        var savedPayloads: [QRCardPayload] = []
        let viewModel = QRExchangeViewModel(onSaveFriendCard: { scanned in
            savedPayloads.append(scanned)
        })

        viewModel.handleScanResult(.success(payload))
        XCTAssertEqual(savedPayloads, [])

        try viewModel.confirmSave()

        XCTAssertEqual(savedPayloads, [payload])
        XCTAssertTrue(viewModel.didSaveFriend)
    }

    func testExchangeViewModelShowsStaleMessageWhenSaveRejectsOlderPayload() {
        let payload = makePayload()
        let viewModel = QRExchangeViewModel(localPayload: payload) { _ in
            throw QRExchangeSaveError.stalePayload
        }

        viewModel.handleScanResult(.success(payload))
        viewModel.confirmSave()

        XCTAssertEqual(viewModel.pendingScannedPayload, payload)
        XCTAssertFalse(viewModel.didSaveFriend)
        XCTAssertNil(viewModel.successMessage)
        XCTAssertEqual(viewModel.scanErrorMessage, QRExchangeSaveError.stalePayload.localizedDescription)
    }

    func testExchangeViewModelShowsGenericFailureMessageWhenSaveThrowsUnexpectedError() {
        enum SaveError: Error {
            case failed
        }

        let payload = makePayload()
        let viewModel = QRExchangeViewModel(localPayload: payload) { _ in
            throw SaveError.failed
        }

        viewModel.handleScanResult(.success(payload))
        viewModel.confirmSave()

        XCTAssertEqual(viewModel.pendingScannedPayload, payload)
        XCTAssertFalse(viewModel.didSaveFriend)
        XCTAssertNil(viewModel.successMessage)
        XCTAssertNotNil(viewModel.scanErrorMessage)
    }

    func testExchangeViewModelCancelScannerReturnsToMyQRAndResetsScannerState() {
        let viewModel = QRExchangeViewModel(localPayload: makePayload()) { _ in }
        viewModel.mode = .scanFriendQR
        viewModel.handleScannerScreenState(.scannerUnavailable)

        viewModel.cancelScanner()

        XCTAssertEqual(viewModel.mode, .myQR)
        XCTAssertEqual(viewModel.scannerScreenState, .checking)
    }

    func testExchangeViewModelTracksScannerUnavailableState() {
        let viewModel = QRExchangeViewModel(localPayload: makePayload()) { _ in }

        viewModel.handleScannerScreenState(.scannerUnavailable)

        XCTAssertEqual(viewModel.scannerScreenState, .scannerUnavailable)
    }

    func testExchangeViewModelShowsCheckingBeforeQRGenerationCompletesSuccessfully() {
        let viewModel = QRExchangeViewModel(localPayload: makePayload()) { _ in }

        XCTAssertEqual(viewModel.qrGenerationVisualState, .checking)

        viewModel.generateQRCode()

        XCTAssertEqual(viewModel.qrGenerationVisualState, .success)
    }

    func testGeneratedQRShareIsUnavailableBeforeQRGeneration() {
        let viewModel = QRExchangeViewModel(localPayload: makePayload()) { _ in }

        XCTAssertNil(viewModel.shareItem)
    }

    func testGeneratedQRShareIncludesTheRenderedQRAndProfileName() {
        let viewModel = QRExchangeViewModel(localPayload: makePayload()) { _ in }

        viewModel.generateQRCode()

        XCTAssertNotNil(viewModel.shareItem?.image)
        XCTAssertEqual(viewModel.shareItem?.text, "ApplePie 카드: Pola")
    }

    func testExchangeViewModelShowsErrorVisualStateWhenQRGenerationFails() {
        enum GenerationError: Error {
            case failed
        }

        let viewModel = QRExchangeViewModel(
            localPayload: makePayload(),
            onSaveFriendCard: { _ in },
            makeQRImage: { _ in throw GenerationError.failed }
        )

        XCTAssertEqual(viewModel.qrGenerationVisualState, .checking)

        viewModel.generateQRCode()

        XCTAssertEqual(viewModel.qrGenerationVisualState, .error)
        XCTAssertNotNil(viewModel.qrGenerationErrorMessage)
    }

    func testExchangeViewModelChangesScannerVisualStateFromCheckingToSuccessOrError() {
        let viewModel = QRExchangeViewModel(localPayload: makePayload()) { _ in }

        XCTAssertEqual(viewModel.scannerVisualState, .checking)

        viewModel.handleScanResult(.success(makePayload()))
        XCTAssertEqual(viewModel.scannerVisualState, .success)

        viewModel.handleScanResult(.failure(.invalidPayload("유효하지 않은 QR이에요.")))
        XCTAssertEqual(viewModel.scannerVisualState, .error)
    }

    func testQRVisualStatesExposeDistinctAccessibilityLabels() {
        XCTAssertEqual(QRExchangeVisualState.checking.accessibilityLabel, "진행 중")
        XCTAssertEqual(QRExchangeVisualState.success.accessibilityLabel, "완료")
        XCTAssertEqual(QRExchangeVisualState.error.accessibilityLabel, "문제 발생")
    }

    func testScannerStateForPermissionDeniedShowsSettingsAndCancel() {
        let state = QRScannerScreenState.denied

        XCTAssertTrue(state.showsOpenSettingsAction)
        XCTAssertTrue(state.showsCancelAction)
    }

    func testScannerStateForUnsupportedDeviceDoesNotShowSettings() {
        let state = QRScannerScreenState.unsupportedDevice

        XCTAssertFalse(state.showsOpenSettingsAction)
        XCTAssertTrue(state.showsCancelAction)
    }

    func testScannerStateForUnavailableDeviceDoesNotShowSettings() {
        let state = QRScannerScreenState.scannerUnavailable

        XCTAssertFalse(state.showsOpenSettingsAction)
        XCTAssertTrue(state.showsCancelAction)
    }

    func testScannerScreenTransitionPolicyUsesMotionOnlyWhenPermitted() {
        XCTAssertEqual(QRScannerScreenTransitionPolicy.transition(reduceMotion: false), .scaleAndOpacity)
        XCTAssertEqual(QRScannerScreenTransitionPolicy.transition(reduceMotion: true), .opacity)
        XCTAssertFalse(QRScannerScreenTransitionPolicy.usesAnimation(reduceMotion: true))
    }

    func testScannerResultTransitionPolicyUsesMotionOnlyWhenPermitted() {
        XCTAssertEqual(QRScannerResultTransitionPolicy.transition(reduceMotion: false), .moveAndOpacity)
        XCTAssertEqual(QRScannerResultTransitionPolicy.transition(reduceMotion: true), .opacity)
        XCTAssertFalse(QRScannerResultTransitionPolicy.usesAnimation(reduceMotion: true))
    }

    func testQuietZoneUsesFourModulesBeforeScaling() throws {
        let plan = try QRCodeImageGenerator.makeLayoutPlan(baseExtent: CGRect(x: 0, y: 0, width: 31, height: 31), dimension: 280)

        XCTAssertEqual(plan.moduleCount, 31)
        XCTAssertEqual(plan.quietZoneModules, 4)
        XCTAssertEqual(plan.paddedModuleCount, 39)
        XCTAssertGreaterThanOrEqual(plan.scale, 1)
    }
}

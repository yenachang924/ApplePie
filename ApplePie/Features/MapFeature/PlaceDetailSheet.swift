import SwiftUI

enum PlaceDetailSheetAnimationPolicy {
    enum ContentTransition: Equatable {
        case opacity
        case moveAndOpacity
    }

    static func contentTransition(reduceMotion: Bool) -> ContentTransition {
        reduceMotion ? .opacity : .moveAndOpacity
    }

    static func usesAnimation(reduceMotion: Bool) -> Bool {
        !reduceMotion
    }
}

enum PlaceVisitStatusAnimationPolicy {
    enum SymbolTransition: Equatable {
        case opacity
        case symbolReplace
    }

    static func symbolTransition(reduceMotion: Bool) -> SymbolTransition {
        reduceMotion ? .opacity : .symbolReplace
    }

    static func usesAnimation(reduceMotion: Bool) -> Bool {
        !reduceMotion
    }
}

enum PlaceDetailSheetPresentation {
    enum Detent: Equatable {
        case large
    }

    enum Surface: Equatable {
        case systemSheetGlass
    }

    enum ContentElement: Equatable {
        case title
        case category
        case reward
        case visitGuidance
        case description
        case status
        case action
    }

    enum TextAlignment: Equatable {
        case leading
    }

    enum CloseControlPlacement: Equatable {
        case overlayTopTrailing
    }

    enum VerticalContentAlignment: Equatable {
        case center
    }

    static let initialDetent: Detent = .large
    static let supportedDetents: [Detent] = [.large]
    static let surface: Surface = .systemSheetGlass
    static let allowsBackgroundInteraction = false
    static let contentOrder: [ContentElement] = [
        .title, .category, .reward, .visitGuidance, .description, .status, .action
    ]
    static let visitGuidance = "장소를 방문하여 포항 이모지를 획득해보세요!"
    static let descriptionAlignment: TextAlignment = .leading
    static let closeControlPlacement: CloseControlPlacement = .overlayTopTrailing
    static let verticalContentAlignment: VerticalContentAlignment = .center
    static let verticalChromeClearance: CGFloat = 72

    static var supportedPresentationDetents: Set<PresentationDetent> {
        Set(supportedDetents.map(\.presentationDetent))
    }

    static func presentationDetent(for detent: Detent) -> PresentationDetent {
        switch detent {
        case .large: .large
        }
    }

    static func textAlignment(for alignment: TextAlignment) -> Alignment {
        switch alignment {
        case .leading: .leading
        }
    }

    static func alignment(for alignment: VerticalContentAlignment) -> Alignment {
        switch alignment {
        case .center: .center
        }
    }

    static func contentMinimumHeight(for viewportHeight: CGFloat) -> CGFloat {
        max(0, viewportHeight)
    }
}

private extension PlaceDetailSheetPresentation.Detent {
    var presentationDetent: PresentationDetent {
        PlaceDetailSheetPresentation.presentationDetent(for: self)
    }
}

struct PlaceDetailSheet: View {
    let place: PohangPlaceCatalog.PlaceDefinition
    let visitActionState: PlaceVisitActionState
    let requestLocation: () -> Void
    let recordVisit: () throws -> Void
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var selectedDetent = PlaceDetailSheetPresentation.initialDetent.presentationDetent

    var body: some View {
        GeometryReader { geometry in
            ScrollView(showsIndicators: false) {
                ZStack(alignment: .topTrailing) {
                    expandedDetails
                        .padding(.vertical, PlaceDetailSheetPresentation.verticalChromeClearance)
                        .frame(
                            minHeight: PlaceDetailSheetPresentation.contentMinimumHeight(
                                for: geometry.size.height
                            ),
                            alignment: PlaceDetailSheetPresentation.alignment(
                                for: PlaceDetailSheetPresentation.verticalContentAlignment
                            )
                        )
                        .transition(detailTransition)

                    closeButton
                        .padding(.top, AppDesignTokens.Spacing.standard)
                }
                .padding(.horizontal, AppDesignTokens.Spacing.standard)
                .frame(
                    minHeight: PlaceDetailSheetPresentation.contentMinimumHeight(
                        for: geometry.size.height
                    )
                )
            }
        }
        .usingSystemSheetSurface()
        .presentationDetents(
            PlaceDetailSheetPresentation.supportedPresentationDetents,
            selection: $selectedDetent
        )
        .presentationBackgroundInteraction(.disabled)
        .presentationDragIndicator(.visible)
        .animation(
            PlaceDetailSheetAnimationPolicy.usesAnimation(reduceMotion: reduceMotion)
                ? .snappy(duration: AppDesignTokens.Animation.standardDuration)
                : nil,
            value: selectedDetent
        )
        .onAppear {
            selectedDetent = PlaceDetailSheetPresentation.initialDetent.presentationDetent
        }
    }

    private var detailTransition: AnyTransition {
        switch PlaceDetailSheetAnimationPolicy.contentTransition(reduceMotion: reduceMotion) {
        case .opacity:
            .opacity
        case .moveAndOpacity:
            .move(edge: .bottom).combined(with: .opacity)
        }
    }

    private var expandedDetails: some View {
        VStack(spacing: AppDesignTokens.Spacing.standard) {
            VStack(spacing: AppDesignTokens.Spacing.compact) {
                Text(place.name)
                    .font(.title.weight(.bold))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 48)
                Text(place.category.uppercased())
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
            }

            RewardVisual(place: place, size: 184)
                .frame(maxWidth: .infinity)

            Text(PlaceDetailSheetPresentation.visitGuidance)
                .font(.callout.weight(.semibold))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .accessibilityLabel(PlaceDetailSheetPresentation.visitGuidance)

            VStack(spacing: AppDesignTokens.Spacing.compact) {
                Text(place.description)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.leading)
                    .frame(
                        maxWidth: .infinity,
                        alignment: PlaceDetailSheetPresentation.textAlignment(
                            for: PlaceDetailSheetPresentation.descriptionAlignment
                        )
                    )
            }

            PlaceVisitStatusCapsule(state: visitActionState)

            Button {
                do {
                    try recordVisit()
                } catch {
                    // The model exposes the persistence failure as a retryable action state.
                }
            } label: {
                Label(visitActionState.actionTitle, systemImage: visitActionState.symbolName)
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: 52)
            }
                .foregroundStyle(.white)
                .background(visitActionState.tint, in: Capsule())
                .frame(maxWidth: .infinity)
                .buttonStyle(PressFeedbackButtonStyle())
                .disabled(!visitActionState.isRecordEnabled)
                .accessibilityLabel(visitActionState.accessibilityLabel)

            if visitActionState.showsLocationRetry {
                Button(action: requestLocation) {
                    Label(visitActionState.locationRetryTitle, systemImage: "location.fill")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: 44)
                }
                .foregroundStyle(.blue)
                .background(.thinMaterial, in: Capsule())
                .buttonStyle(PressFeedbackButtonStyle())
                .accessibilityLabel(visitActionState.locationRetryTitle)
            }
        }
    }

    private var closeButton: some View {
        Button(action: dismiss.callAsFunction) {
            Image(systemName: "xmark")
                .font(.headline)
                .frame(width: 44, height: 44)
                .background(.thinMaterial, in: Circle())
        }
        .buttonStyle(PressFeedbackButtonStyle())
        .accessibilityLabel("장소 정보 닫기")
    }
}

private extension View {
    @ViewBuilder
    func usingSystemSheetSurface() -> some View {
        switch PlaceDetailSheetPresentation.surface {
        case .systemSheetGlass:
            self
        }
    }
}

enum PlaceVisitActionState: Equatable {
    case idle
    case checking
    case outside
    case eligible
    case saving
    case saved
    case locationInaccurate
    case locationUnavailable
    case permissionDenied
    case locationFailed
    case saveError
    case rewardSaveError

    static func resolve(locationState: MapLocationState, proximity: ProximityEvaluation) -> Self {
        switch locationState {
        case .requestingPermission:
            .checking
        case .denied:
            .permissionDenied
        case .unavailable:
            .locationUnavailable
        case .failed:
            .locationFailed
        case .authorized:
            switch proximity {
            case .eligible: .eligible
            case .outsideRadius: .outside
            case .locationInaccurate: .locationInaccurate
            case .locationUnavailable: .idle
            }
        case .idle:
            .idle
        }
    }

    var actionTitle: String {
        switch self {
        case .idle: "GPS 위치를 확인해 주세요"
        case .checking: "GPS 위치 확인 중"
        case .outside: "100m 안으로 이동해 주세요"
        case .eligible: "방문 인증하고 보상 받기"
        case .saving: "방문 기록 저장 중"
        case .saved: "방문이 저장됐어요"
        case .locationInaccurate: "GPS 정확도를 다시 확인해 주세요"
        case .locationUnavailable: "현재 위치를 다시 확인해 주세요"
        case .permissionDenied: "위치 권한 설정을 열어 주세요"
        case .locationFailed: "GPS 위치를 다시 확인해 주세요"
        case .saveError: "방문 기록을 다시 시도해 주세요"
        case .rewardSaveError: "보상 저장 다시 시도"
        }
    }

    var statusText: String {
        switch self {
        case .idle: "GPS를 켜고 현재 위치를 확인해 주세요"
        case .checking: "현재 위치를 확인하고 있어요"
        case .outside: "장소 반경 100m 안에서 인증할 수 있어요"
        case .eligible: "방문 인증이 가능해요"
        case .saving: "방문 기록을 안전하게 저장하고 있어요"
        case .saved: "방문 기록이 저장됐어요"
        case .locationInaccurate: "GPS 정확도가 낮아요. 현재 위치를 다시 확인해 주세요"
        case .locationUnavailable: "현재 위치를 가져올 수 없어요"
        case .permissionDenied: "위치 권한을 허용한 뒤 방문을 인증할 수 있어요"
        case .locationFailed: "GPS 확인에 실패했어요. 다시 시도해 주세요"
        case .saveError: "저장하지 못했어요. 다시 시도해 주세요"
        case .rewardSaveError: "보상 저장에 실패했어요. 방문을 다시 기록하지 않고 재시도할 수 있어요"
        }
    }

    var symbolName: String {
        switch self {
        case .idle: "location.fill"
        case .checking: "location.magnifyingglass"
        case .outside: "figure.walk"
        case .eligible, .saved: "checkmark.circle.fill"
        case .saving: "arrow.triangle.2.circlepath"
        case .locationInaccurate, .locationUnavailable, .permissionDenied: "location.slash.fill"
        case .locationFailed, .saveError, .rewardSaveError: "exclamationmark.triangle.fill"
        }
    }

    var tint: Color {
        switch self {
        case .eligible, .saved: .green
        case .outside: .orange
        case .locationInaccurate, .locationUnavailable, .permissionDenied, .locationFailed, .saveError, .rewardSaveError: .red
        case .idle, .checking, .saving: .blue
        }
    }

    var isRecordEnabled: Bool {
        self == .eligible || self == .saveError || self == .rewardSaveError
    }

    var showsLocationRetry: Bool {
        switch self {
        case .idle, .locationInaccurate, .locationUnavailable, .permissionDenied, .locationFailed:
            true
        case .checking, .outside, .eligible, .saving, .saved, .saveError, .rewardSaveError:
            false
        }
    }

    var locationRetryTitle: String {
        self == .permissionDenied ? "위치 권한 설정 열기" : "현재 위치 다시 확인"
    }

    var accessibilityLabel: String { "\(actionTitle). \(statusText)" }
}

private struct PlaceVisitStatusCapsule: View {
    let state: PlaceVisitActionState
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 8) {
            if state == .checking || state == .saving {
                ProgressView()
                    .controlSize(.small)
                    .tint(state.tint)
            } else {
                statusSymbol
            }
            Text(state.statusText)
                .contentTransition(.opacity)
        }
        .font(.footnote.weight(.semibold))
        .foregroundStyle(state.tint)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(.ultraThinMaterial, in: Capsule())
        .accessibilityElement(children: .combine)
        .animation(
            PlaceVisitStatusAnimationPolicy.usesAnimation(reduceMotion: reduceMotion)
                ? .easeInOut(duration: AppDesignTokens.Animation.quickDuration)
                : nil,
            value: state
        )
    }

    @ViewBuilder
    private var statusSymbol: some View {
        switch PlaceVisitStatusAnimationPolicy.symbolTransition(reduceMotion: reduceMotion) {
        case .opacity:
            Image(systemName: state.symbolName)
                .contentTransition(.opacity)
        case .symbolReplace:
            Image(systemName: state.symbolName)
                .contentTransition(.symbolEffect(.replace))
        }
    }
}

import SwiftUI

enum PlaceDetailSheetLayout {
    static let usesEdgeToEdgeGlassSurface = true
}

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
    enum Detent {
        case compact
        case expanded
    }

    static let compactHeight: CGFloat = 320
    static let compactDetent = PresentationDetent.fraction(0.4)
    static let expandedDetent = PresentationDetent.large
    static let initialDetent = compactDetent

    static func detent(for detent: Detent) -> PresentationDetent {
        switch detent {
        case .compact: compactDetent
        case .expanded: expandedDetent
        }
    }
}

struct PlaceDetailSheet: View {
    let place: PohangPlaceCatalog.PlaceDefinition
    let visitActionState: PlaceVisitActionState
    let requestLocation: () -> Void
    let recordVisit: () throws -> Void
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var selectedDetent = PlaceDetailSheetPresentation.initialDetent

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: AppDesignTokens.Spacing.standard) {
                HStack(spacing: AppDesignTokens.Spacing.standard) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(place.name)
                            .font(.title3.weight(.bold))
                            .lineLimit(1)
                        Text(place.category)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 0)
                    Button(action: dismiss.callAsFunction) {
                        Image(systemName: "xmark")
                            .font(.headline)
                            .frame(width: 40, height: 40)
                            .background(.thinMaterial, in: Circle())
                    }
                    .buttonStyle(PressFeedbackButtonStyle())
                    .accessibilityLabel("장소 정보 닫기")
                }

                Group {
                    if isExpanded {
                        expandedDetails
                            .transition(detailTransition)
                    } else {
                        compactSummary
                            .transition(detailTransition)
                    }
                }
            }
            .padding(AppDesignTokens.Spacing.standard)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .placeGlassSurface()
        .presentationDetents(
            [PlaceDetailSheetPresentation.compactDetent, PlaceDetailSheetPresentation.expandedDetent],
            selection: $selectedDetent
        )
        .presentationBackgroundInteraction(.enabled(upThrough: PlaceDetailSheetPresentation.compactDetent))
        .presentationBackground(.clear)
        .presentationDragIndicator(.visible)
        .animation(
            PlaceDetailSheetAnimationPolicy.usesAnimation(reduceMotion: reduceMotion)
                ? .snappy(duration: AppDesignTokens.Animation.standardDuration)
                : nil,
            value: isExpanded
        )
        .onAppear {
            selectedDetent = PlaceDetailSheetPresentation.initialDetent
        }
    }

    private var isExpanded: Bool {
        selectedDetent == PlaceDetailSheetPresentation.expandedDetent
    }

    private var detailTransition: AnyTransition {
        switch PlaceDetailSheetAnimationPolicy.contentTransition(reduceMotion: reduceMotion) {
        case .opacity:
            .opacity
        case .moveAndOpacity:
            .move(edge: .bottom).combined(with: .opacity)
        }
    }

    private var compactSummary: some View {
        VStack(alignment: .leading, spacing: AppDesignTokens.Spacing.compact) {
            Text(place.description)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineLimit(2)
            Label("위로 밀어 방문 정보를 확인하세요", systemImage: "chevron.up")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.blue)
        }
    }

    private var expandedDetails: some View {
        VStack(alignment: .leading, spacing: AppDesignTokens.Spacing.standard) {
            RewardVisual(place: place, size: 184)
                .frame(maxWidth: .infinity)

            VStack(alignment: .leading, spacing: AppDesignTokens.Spacing.compact) {
                Text(place.category.uppercased())
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
                Text(place.name)
                    .font(.title2.weight(.bold))
                Text(place.description).font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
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
}

private extension View {
    @ViewBuilder
    func placeGlassSurface() -> some View {
        if #available(iOS 26.0, *) {
            self
                .background(.white.opacity(0.18), in: Rectangle())
                .glassEffect(in: Rectangle())
        } else {
            self.background(.ultraThinMaterial)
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

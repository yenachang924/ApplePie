import Foundation
import Observation
import SwiftUI

@Observable
final class ProfileFeatureModel {
    private let repository: any UserProfileRepository
    private(set) var profile: UserProfile?

    init(repository: any UserProfileRepository) {
        self.repository = repository
    }

    func load(id: UUID) throws {
        profile = try repository.fetch(id: id)
    }
}

// MARK: - Local profile presentation data

/// Feature-owned presentation data. Persistence integration intentionally stays outside this feature.
struct LocalProfileDraft: Equatable {
    var name: String
    var introduction: String
    var avatar: ProfileAvatar

    static let preview = LocalProfileDraft(
        name: "애플 파이",
        introduction: "지도 위에서 좋아하는 순간을 모으고 있어요.",
        avatar: ProfileAvatar(hair: .shortBob, headband: .coral, cardColor: .peach, emoji: "🍎")
    )

    var peerCardPayload: PeerCardPayload {
        PeerCardPayload(
            nickname: name,
            introduction: introduction,
            hair: avatar.hair.peerValue,
            headband: avatar.headband.peerValue,
            cardColorHex: avatar.cardColor.hexValue,
            emoji: avatar.emoji
        )
    }
}

struct ProfileAvatar: Equatable {
    var hair: ProfileHair
    var headband: ProfileHeadband
    var cardColor: ProfileCardColor
    var emoji: String
}

enum ProfileHair: String, CaseIterable, Identifiable {
    case shortBob = "단발"
    case curly = "컬"
    case long = "롱"

    var id: Self { self }

    var peerValue: String {
        switch self {
        case .shortBob: "short-bob"
        case .curly: "curly"
        case .long: "long"
        }
    }
}

enum ProfileHeadband: String, CaseIterable, Identifiable {
    case coral = "코랄"
    case sky = "스카이"
    case grape = "그레이프"

    var id: Self { self }

    var color: Color {
        switch self {
        case .coral: .orange
        case .sky: .cyan
        case .grape: .purple
        }
    }

    var peerValue: String {
        switch self {
        case .coral: "coral"
        case .sky: "sky"
        case .grape: "grape"
        }
    }
}

enum ProfileCardColor: String, CaseIterable, Identifiable {
    case peach = "피치"
    case lemon = "레몬"
    case mint = "민트"
    case lavender = "라벤더"

    var id: Self { self }

    var color: Color {
        switch self {
        case .peach: Color(red: 1.0, green: 0.74, blue: 0.62)
        case .lemon: Color(red: 0.98, green: 0.88, blue: 0.42)
        case .mint: Color(red: 0.50, green: 0.85, blue: 0.71)
        case .lavender: Color(red: 0.70, green: 0.63, blue: 0.95)
        }
    }

    var hexValue: String {
        switch self {
        case .peach: "#FFBD9E"
        case .lemon: "#F9E06B"
        case .mint: "#80D9B5"
        case .lavender: "#B3A1F2"
        }
    }
}

enum ProfileSheetPresentation {
    // TODO(Learner): Tune this compact sheet height with the map's bottom controls.
    static let compactHeight: CGFloat = 148
    // TODO(Learner): Tune this expanded sheet height after card content is finalized.
    static let expandedHeight: CGFloat = 520
}

private struct LocalProfileCard: Identifiable {
    let id = UUID()
    let title: String
    let subtitle: String
    let symbol: String
    let tint: Color

    static let samples = [
        LocalProfileCard(title: "이번 주의 산책", subtitle: "성수동 · 4곳 저장", symbol: "figure.walk", tint: .orange),
        LocalProfileCard(title: "친구와 가고 싶은 곳", subtitle: "3개의 새로운 카드", symbol: "heart.fill", tint: .pink),
        LocalProfileCard(title: "나의 지도 기록", subtitle: "12곳 방문 완료", symbol: "map.fill", tint: .teal)
    ]
}

// MARK: - Sheet entry point

/// Place this around the map content at the integration layer. It opens in the compact detent.
struct ProfileSheetHost<Background: View>: View {
    private let background: Background
    @State private var isPresented = true

    init(@ViewBuilder background: () -> Background) {
        self.background = background()
    }

    var body: some View {
        background
            .sheet(isPresented: $isPresented) {
                ProfileSheetView()
            }
    }
}

struct ProfileSheetView: View {
    @State private var draft = LocalProfileDraft.preview
    @State private var isEditing = false
    @State private var selectedDetent: PresentationDetent = .height(ProfileSheetPresentation.compactHeight)
    let onStartExchange: (LocalProfileDraft) -> Void

    init(onStartExchange: @escaping (LocalProfileDraft) -> Void = { _ in }) {
        self.onStartExchange = onStartExchange
    }

    var body: some View {
        VStack(spacing: 16) {
            compactHeader

            if selectedDetent == .height(ProfileSheetPresentation.expandedHeight) {
                profileCards
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
            }
        }
        // TODO(Learner): Adjust horizontal and bottom padding after map controls are positioned.
        .padding(.horizontal, 20)
        .padding(.bottom, 12)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .presentationDetents(
            [.height(ProfileSheetPresentation.compactHeight), .height(ProfileSheetPresentation.expandedHeight)],
            selection: $selectedDetent
        )
        .presentationBackgroundInteraction(.enabled(upThrough: .height(ProfileSheetPresentation.compactHeight)))
        .presentationDragIndicator(.visible)
        .sheet(isPresented: $isEditing) {
            ProfileEditorView(draft: $draft)
        }
    }

    private var compactHeader: some View {
        HStack(spacing: 14) {
            ComposedAvatarView(avatar: draft.avatar, size: 68)

            VStack(alignment: .leading, spacing: 4) {
                Text(draft.name)
                    .font(.headline)
                Text(draft.introduction)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 0)

            ProfileEditButton { isEditing = true }
        }
    }

    private var profileCards: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("내 카드")
                .font(.title3.weight(.bold))

            ForEach(LocalProfileCard.samples) { card in
                HStack(spacing: 14) {
                    Image(systemName: card.symbol)
                        .font(.title3)
                        .foregroundStyle(card.tint)
                        .frame(width: 38, height: 38)
                        .background(card.tint.opacity(0.14), in: Circle())
                    VStack(alignment: .leading, spacing: 3) {
                        Text(card.title).font(.headline)
                        Text(card.subtitle).font(.subheadline).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Image(systemName: "chevron.right").foregroundStyle(.tertiary)
                }
                .padding(14)
                    .profileGlassCard()
            }

            Button {
                onStartExchange(draft)
            } label: {
                Label("친구와 카드 교환", systemImage: "person.2.wave.2.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
        }
    }
}

private struct ProfileEditButton: View {
    let action: () -> Void

    var body: some View {
        if #available(iOS 26.0, *) {
            Button("편집", systemImage: "slider.horizontal.3", action: action)
                .labelStyle(.iconOnly)
                .buttonStyle(.glassProminent)
                .accessibilityLabel("프로필 편집")
        } else {
            Button("편집", systemImage: "slider.horizontal.3", action: action)
                .labelStyle(.iconOnly)
                .buttonStyle(.borderedProminent)
                .accessibilityLabel("프로필 편집")
        }
    }
}

private struct ProfileEditorView: View {
    @Binding var draft: LocalProfileDraft
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack {
                        Spacer()
                        ComposedAvatarView(avatar: draft.avatar, size: 132)
                        Spacer()
                    }
                    .listRowBackground(Color.clear)
                }

                Section("프로필") {
                    TextField("닉네임", text: $draft.name)
                    TextField("한 줄 소개", text: $draft.introduction, axis: .vertical)
                        .lineLimit(2...3)
                }

                Section("아바타") {
                    Picker("머리", selection: $draft.avatar.hair) {
                        ForEach(ProfileHair.allCases) { Text($0.rawValue).tag($0) }
                    }
                    Picker("머리띠", selection: $draft.avatar.headband) {
                        ForEach(ProfileHeadband.allCases) { Text($0.rawValue).tag($0) }
                    }
                    Picker("카드 색상", selection: $draft.avatar.cardColor) {
                        ForEach(ProfileCardColor.allCases) { Text($0.rawValue).tag($0) }
                    }
                    Picker("이모티콘", selection: $draft.avatar.emoji) {
                        ForEach(["🍎", "🌷", "🗺️", "✨"], id: \.self) { Text($0).tag($0) }
                    }
                }
            }
            .navigationTitle("프로필 꾸미기")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("완료") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }
}

private struct ComposedAvatarView: View {
    let avatar: ProfileAvatar
    let size: CGFloat

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.30, style: .continuous)
                .fill(avatar.cardColor.color.gradient)

            Circle()
                .fill(Color(red: 1.0, green: 0.84, blue: 0.70))
                .frame(width: size * 0.56, height: size * 0.56)
                .offset(y: size * 0.08)

            hairLayer

            Capsule()
                .fill(avatar.headband.color)
                .frame(width: size * 0.58, height: size * 0.09)
                .offset(y: -size * 0.11)

            Text(avatar.emoji)
                .font(.system(size: size * 0.24))
                .offset(x: size * 0.26, y: size * 0.27)
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: size * 0.30, style: .continuous))
        .accessibilityLabel("\(avatar.hair.rawValue) 머리와 \(avatar.headband.rawValue) 머리띠 아바타")
    }

    @ViewBuilder private var hairLayer: some View {
        Group {
            switch avatar.hair {
            case .shortBob:
                RoundedRectangle(cornerRadius: size * 0.18, style: .continuous)
            case .curly:
                Capsule()
            case .long:
                UnevenRoundedRectangle(topLeadingRadius: size * 0.22, bottomLeadingRadius: size * 0.10, bottomTrailingRadius: size * 0.10, topTrailingRadius: size * 0.22)
            }
        }
        .foregroundStyle(Color.brown.opacity(0.82))
        .frame(width: size * 0.67, height: size * 0.42)
        .offset(y: -size * 0.10)
    }
}

private extension View {
    @ViewBuilder
    func profileGlassCard() -> some View {
        if #available(iOS 26.0, *) {
            self.glassEffect()
        } else {
            self.background(.thinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
    }
}

import SwiftUI

struct PeerExchangeView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var feature: PeerFeatureModel

    private let localCard: PeerCardPayload

    init(
        localCard: PeerCardPayload,
        friendCardRepository: any FriendCardRepository,
        ownerProfileID: UUID
    ) {
        self.localCard = localCard
        _feature = State(
            initialValue: PeerFeatureModel(saveRequest: { payload in
                let card = FriendCard(
                    ownerProfileID: ownerProfileID,
                    friendProfileID: UUID(),
                    nickname: payload.nickname,
                    memo: payload.introduction
                )
                try? friendCardRepository.save(card)
            })
        )
    }

    var body: some View {
        NavigationStack {
            List {
                Section("내 카드") {
                    Label(localCard.nickname, systemImage: "person.crop.square")
                    Text(localCard.introduction)
                        .foregroundStyle(.secondary)
                }

                Section("주변 ApplePie 사용자") {
                    if feature.nearbyPeers.isEmpty {
                        ContentUnavailableView(
                            "주변 사용자를 찾는 중",
                            systemImage: "dot.radiowaves.left.and.right"
                        )
                    } else {
                        ForEach(feature.nearbyPeers) { peer in
                            Button(peer.nickname) {
                                feature.select(peer)
                            }
                        }
                    }
                }

                Section("교환 상태") {
                    Text(statusText)
                        .foregroundStyle(statusColor)

                    if case .awaitingIncomingAcceptance = feature.exchangeState.phase {
                        Button("요청 수락") {
                            feature.acceptIncomingRequest()
                        }
                    }
                }
            }
            .navigationTitle("친구 카드 교환")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("닫기") { dismiss() }
                }
            }
        }
        .task {
            feature.beginExchange(with: localCard)
        }
        .onDisappear {
            feature.endExchange()
        }
    }

    private var statusText: String {
        switch feature.exchangeState.phase {
        case .idle: "교환을 준비하고 있어요."
        case .discovering: "주변 사용자를 찾고 있어요."
        case .connecting: "교환 요청을 연결하고 있어요."
        case .awaitingAcceptance: "상대방의 수락을 기다리고 있어요."
        case .awaitingIncomingAcceptance: "상대방이 카드 교환을 요청했어요."
        case .awaitingPayload, .sendingPayload: "카드를 안전하게 전송하고 있어요."
        case .awaitingSaveRequest, .requestingSave, .awaitingCompletion: "카드 저장을 확인하고 있어요."
        case .completed: "카드 교환이 완료됐어요."
        case .failed(let message): message
        }
    }

    private var statusColor: Color {
        switch feature.exchangeState.phase {
        case .completed: .green
        case .failed: .red
        default: .secondary
        }
    }
}

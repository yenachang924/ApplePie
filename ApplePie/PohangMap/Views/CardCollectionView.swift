//
//  CardCollectionView.swift
//  화면2 — 카드 모음집. 내 프로필 + 모은 카드 목록 + 검색.
//

import SwiftUI

struct CardCollectionView: View {

    let profile: UserProfile?
    let cards: [ProfileCard]
    let onClose: () -> Void
    let onEditProfile: () -> Void

    // 검색어는 이 화면만의 임시 상태다. 껐다 켜도 남을 이유가 없으므로
    // SwiftData가 아니라 @State — ADR-002의 정적/영속 구분과 같은 논리다.
    @State private var searchText = ""

    /// 검색어로 거른 카드 목록.
    ///
    /// 검색은 "카드 배열에서 조건에 맞는 것만 남긴다"는 뜻이고
    /// 그게 정확히 filter다. 이름 또는 인사말에 검색어가 들어 있으면 통과.
    private var filteredCards: [ProfileCard] {
        guard !searchText.isEmpty else { return cards }
        return cards.filter { card in
            card.name.localizedStandardContains(searchText)
                || card.greeting.localizedStandardContains(searchText)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                // 상단: 내 프로필 + 편집 버튼
                if let profile {
                    Section {
                        ProfileRow(
                            name: profile.name,
                            role: profile.role,
                            greeting: profile.greeting,
                            symbolName: AvatarCategory.glasses.options[
                                min(profile.glassesIndex,
                                    AvatarCategory.glasses.options.count - 1)
                            ],
                            trailing: AnyView(
                                Button("편집", action: onEditProfile)
                                    .font(.subheadline)
                            )
                        )
                    }
                }

                // 카드 목록
                Section("카드 목록") {
                    ForEach(filteredCards) { card in
                        ProfileRow(
                            name: card.name,
                            role: card.role,
                            greeting: card.greeting,
                            symbolName: card.symbolName
                        )
                    }

                    if filteredCards.isEmpty {
                        Text("검색 결과가 없습니다")
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .listStyle(.insetGrouped)
            .searchable(text: $searchText, prompt: "Search")
            .navigationTitle("카드 모음집")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(action: onClose) {
                        Image(systemName: "xmark")
                    }
                }
            }
        }
    }
}

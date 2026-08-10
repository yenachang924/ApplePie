//
//  ProfileEditView.swift
//  화면3 — 프로필(아바타) 편집.
//
//  ⚖️ Trade-off #3의 결정 지점이 여기 있다:
//  이 화면은 UserProfile(@Model class)을 직접 받아서 "직접 바인딩"으로 수정한다.
//  [결정] 직접 수정 / [대안] 로컬 복사본 편집 후 완료 시 커밋
//  [이유] SwiftData 모델은 참조 타입이라 복사본을 만드는 것 자체가 번거롭고,
//         이 화면엔 "취소" 버튼이 없어서 되돌리기 요구가 없다.
//  [감수한 단점] 편집 도중의 모든 변경이 즉시 저장된다. 나중에 "취소" 기능이
//         생기면 이 구조를 로컬 복사본 방식으로 바꿔야 한다.
//

import SwiftUI

struct ProfileEditView: View {

    // @Model 객체는 @Bindable로 감싸야 $profile.name 같은 바인딩을 꺼낼 수 있다.
    @Bindable var profile: UserProfile

    let onClose: () -> Void
    let onDone: () -> Void

    // 지금 어떤 카테고리 탭을 보고 있는지 — 화면 안에서만 쓰는 임시 상태.
    @State private var selectedCategory: AvatarCategory = .glasses

    var body: some View {
        VStack(spacing: 20) {

            SheetHeader(title: "프로필 편집",
                        onClose: onClose,
                        trailingSymbol: "arrow.up",
                        onTrailing: onDone)

            // 상단: 아바타 미리보기 + 이름/인사말 편집
            HStack(alignment: .top, spacing: 16) {
                Image(systemName: currentOptions[safeIndex(selectionIndex)])
                    .font(.system(size: 44))
                    .foregroundStyle(AvatarPalette.color(at: profile.glassesColorIndex))
                    .frame(width: 96, height: 96)
                    .background(Color(.systemGray6), in: RoundedRectangle(cornerRadius: 16))

                VStack(alignment: .leading, spacing: 6) {
                    TextField("이름", text: $profile.name)
                        .font(.headline)
                    Text(profile.role)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    Text("인사말")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                        .padding(.top, 6)
                    TextField("인사말", text: $profile.greeting, axis: .vertical)
                        .font(.subheadline)
                        .lineLimit(2...3)
                }
            }
            .padding(.horizontal)

            // 카테고리 탭 (귀 / 수염 / 안경 / 헤드웨어)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 24) {
                    ForEach(AvatarCategory.allCases) { category in
                        Button {
                            selectedCategory = category
                        } label: {
                            Text(category.title)
                                .font(.subheadline.weight(
                                    selectedCategory == category ? .semibold : .regular))
                                .foregroundStyle(
                                    selectedCategory == category ? Color.accentColor : .secondary)
                        }
                    }
                }
                .padding(.horizontal)
            }

            // 안경 카테고리에만 있는 부위 선택 (안경테/렌즈)
            if selectedCategory == .glasses {
                Picker("부위", selection: $profile.glassesPart) {
                    Text("안경테").tag(0)
                    Text("렌즈").tag(1)
                }
                .pickerStyle(.segmented)
                .frame(width: 200)
            }

            // 색상 스와치
            HStack(spacing: 14) {
                ForEach(AvatarPalette.colors.indices, id: \.self) { index in
                    Circle()
                        .fill(AvatarPalette.colors[index])
                        .frame(width: 34, height: 34)
                        .overlay {
                            if profile.glassesColorIndex == index {
                                Circle().stroke(Color.primary, lineWidth: 2)
                            }
                        }
                        .onTapGesture {
                            profile.glassesColorIndex = index
                        }
                }
            }

            // 옵션 그리드 (3열)
            ScrollView {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12),
                                         count: 3),
                          spacing: 12) {
                    ForEach(currentOptions.indices, id: \.self) { index in
                        Button {
                            setSelectionIndex(index)
                        } label: {
                            Image(systemName: currentOptions[index])
                                .font(.system(size: 30))
                                .foregroundStyle(.primary)
                                .frame(maxWidth: .infinity, minHeight: 88)
                                .background(Color(.systemBackground),
                                            in: RoundedRectangle(cornerRadius: 14))
                                .overlay {
                                    RoundedRectangle(cornerRadius: 14)
                                        .stroke(selectionIndex == index
                                                ? Color.primary
                                                : Color(.systemGray4),
                                                lineWidth: selectionIndex == index ? 2 : 1)
                                }
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal)
            }
        }
        .padding(.top, 12)
        .background(Color(.systemGroupedBackground))
    }

    // MARK: - 카테고리 ↔ 저장 프로퍼티 연결

    private var currentOptions: [String] { selectedCategory.options }

    /// 지금 보고 있는 카테고리에서 선택된 인덱스를 읽는다.
    ///
    /// UserProfile이 카테고리별 개별 프로퍼티(earsIndex, beardIndex...)로 저장하기 때문에
    /// "지금 카테고리의 값"을 골라주는 스위치가 필요하다.
    private var selectionIndex: Int {
        switch selectedCategory {
        case .ears: return profile.earsIndex
        case .beard: return profile.beardIndex
        case .glasses: return profile.glassesIndex
        case .headwear: return profile.headwearIndex
        }
    }

    private func setSelectionIndex(_ index: Int) {
        switch selectedCategory {
        case .ears: profile.earsIndex = index
        case .beard: profile.beardIndex = index
        case .glasses: profile.glassesIndex = index
        case .headwear: profile.headwearIndex = index
        }
    }

    /// 저장된 인덱스가 옵션 개수보다 클 때 크래시하지 않도록 방어한다.
    /// (옵션 목록을 줄인 뒤 예전 데이터로 실행하는 경우)
    private func safeIndex(_ index: Int) -> Int {
        min(max(index, 0), currentOptions.count - 1)
    }
}

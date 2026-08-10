//
//  MyProfileSheet.swift
//  화면1 위에 떠 있는 "나의 프로필" 바텀시트.
//

import SwiftUI

struct MyProfileSheet: View {

    /// 아직 시드가 안 끝났을 수 있으므로 Optional로 받는다.
    let profile: UserProfile?

    /// 닫기 / 카드 모음집 열기 동작을 부모(MapScreen)에게 넘긴다.
    ///
    /// 왜 이렇게 하나: 이 뷰가 직접 시트 상태를 바꾸면
    /// "누가 화면 전환을 결정하는가"가 여러 곳으로 흩어진다.
    /// 결정은 MapScreen 한 곳에 모으고, 이 뷰는 "눌렸다"는 사실만 알린다.
    let onClose: () -> Void
    let onOpenCards: () -> Void

    var body: some View {
        VStack(spacing: 16) {

            SheetHeader(title: "나의 프로필",
                        onClose: onClose,
                        trailingSymbol: "arrow.up",
                        onTrailing: onOpenCards)

            if let profile {
                ProfileRow(
                    name: profile.name,
                    role: profile.role,
                    greeting: profile.greeting,
                    symbolName: AvatarCategory.glasses.options[
                        min(profile.glassesIndex, AvatarCategory.glasses.options.count - 1)
                    ]
                )
                .padding(.horizontal)
            } else {
                ProgressView()
            }

            Spacer(minLength: 0)
        }
        .padding(.top, 12)
    }
}

/// 시트 상단의 X · 제목 · 파란 원형 버튼 — 목업 4개 화면에 공통으로 나온다.
/// 공통 부분을 뷰로 뽑으면 여백/폰트를 한 곳에서만 고치면 된다.
struct SheetHeader: View {

    let title: String
    let onClose: () -> Void

    var trailingSymbol: String? = nil
    var onTrailing: (() -> Void)? = nil

    var body: some View {
        HStack {
            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.primary)
                    .frame(width: 32, height: 32)
                    .background(Color(.systemGray5), in: Circle())
            }

            Spacer()

            Text(title)
                .font(.headline)

            Spacer()

            if let trailingSymbol, let onTrailing {
                Button(action: onTrailing) {
                    Image(systemName: trailingSymbol)
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 32, height: 32)
                        .background(Color.accentColor, in: Circle())
                }
            } else {
                // 좌우 균형을 맞추기 위한 자리 채우기.
                // 없으면 제목이 중앙에서 왼쪽으로 밀린다.
                Color.clear.frame(width: 32, height: 32)
            }
        }
        .padding(.horizontal)
    }
}

/// 아바타 + 이름/소속 + 인사말 한 줄. 카드 목록에서도 재사용한다.
struct ProfileRow: View {

    let name: String
    let role: String
    let greeting: String
    let symbolName: String

    var trailing: AnyView? = nil

    var body: some View {
        HStack(alignment: .top, spacing: 12) {

            Image(systemName: symbolName)
                .font(.system(size: 26))
                .foregroundStyle(.primary)
                .frame(width: 56, height: 56)
                .background(Color(.systemGray6), in: RoundedRectangle(cornerRadius: 12))

            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    Text(name).font(.headline)
                    Spacer()
                    if let trailing { trailing }
                }
                Text(role)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text(greeting)
                    .font(.subheadline)
                    .padding(.top, 4)
            }
        }
    }
}

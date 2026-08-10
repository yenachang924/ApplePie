//
//  AvatarCatalog.swift
//  아바타 편집 화면(화면3)이 보여줄 선택지 목록.
//
//  이것도 정적 콘텐츠다 — 고를 수 있는 옵션의 종류는 개발자가 정하고, 사용자는 "무엇을 골랐는지"만 바꾼다.
//  그래서 카탈로그는 struct/enum, 선택 결과는 SwiftData(UserProfile)에 저장된다.
//

import SwiftUI

/// 아바타 편집 카테고리 — 목업 상단의 가로 탭(귀 / 수염 / 안경 / 헤드웨어).
///
/// enum으로 만든 이유: 카테고리는 개수가 고정이고, 오타가 나면 컴파일러가 잡아주기 때문.
/// 문자열로 "안경"이라고 쓰고 다니면 "안경 " 같은 오타를 아무도 못 잡는다.
enum AvatarCategory: String, CaseIterable, Identifiable {
    case ears
    case beard
    case glasses
    case headwear

    var id: String { rawValue }

    /// 화면에 보여줄 한글 이름. rawValue를 한글로 두지 않은 이유는
    /// rawValue가 저장·비교에 쓰이는 값이라 표시 문자열과 분리하는 게 안전하기 때문.
    var title: String {
        switch self {
        case .ears: return "귀"
        case .beard: return "수염"
        case .glasses: return "안경"
        case .headwear: return "헤드웨어"
        }
    }

    /// 이 카테고리에서 고를 수 있는 옵션들 (SF Symbols 이름).
    /// 실제 아바타 파츠 이미지가 준비되면 Asset 이름으로 교체한다.
    var options: [String] {
        switch self {
        case .ears:
            return ["ear", "ear.badge.checkmark", "ear.fill",
                    "ear.trianglebadge.exclamationmark", "ear.and.waveform", "ear.badge.waveform"]
        case .beard:
            return ["mustache", "mustache.fill", "moustache",
                    "face.smiling", "face.smiling.inverse", "face.dashed"]
        case .glasses:
            return ["eyeglasses", "sunglasses", "sunglasses.fill",
                    "eye", "eye.fill", "eye.circle"]
        case .headwear:
            return ["crown", "crown.fill", "graduationcap",
                    "graduationcap.fill", "party.popper", "party.popper.fill"]
        }
    }
}

/// 색상 팔레트 — 목업의 동그란 색 스와치 6개.
enum AvatarPalette {
    static let colors: [Color] = [
        Color(red: 0.90, green: 0.89, blue: 0.87),   // 밝은 회색
        Color(red: 0.33, green: 0.33, blue: 0.33),   // 진회색
        Color(red: 0.91, green: 0.78, blue: 0.60),   // 베이지
        Color(red: 0.65, green: 0.42, blue: 0.24),   // 갈색
        Color(red: 0.85, green: 0.24, blue: 0.16),   // 빨강
        Color(red: 0.96, green: 0.58, blue: 0.11)    // 주황
    ]

    /// 인덱스가 배열 범위를 벗어나도 앱이 죽지 않게 하는 안전 접근자.
    ///
    /// 왜 필요한가: glassesColorIndex는 SwiftData에 저장된 값이다.
    /// 나중에 팔레트에서 색을 줄이면, 저장된 인덱스가 범위를 벗어나 크래시한다.
    /// 저장된 데이터는 코드보다 오래 산다 — 이게 영속화를 선택하면 따라오는 책임이다.
    static func color(at index: Int) -> Color {
        guard colors.indices.contains(index) else { return colors[0] }
        return colors[index]
    }
}

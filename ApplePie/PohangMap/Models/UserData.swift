//
//  UserData.swift
//  사용자 상태 — 앱을 껐다 켜도 남아야 하는 데이터.
//
//  ADR-002에 따라 SwiftData로 간다.
//  SwiftData는 서버가 아니라 기기 디스크에 로컬 DB를 만든다 → 완전 오프라인에서 동작한다.
//
//  ⚠️ @Model은 class에만 붙는다. struct에 붙이면 컴파일 에러.
//     이유: SwiftData가 객체의 변경을 추적하려면 "같은 객체"라는 정체성이 필요한데,
//     값 타입(struct)은 복사될 때마다 새 값이라 추적할 대상이 없다.
//     → 이게 ADR-002에서 "감수한 단점 1"로 적어둔 그 지점이다.
//

import Foundation
import SwiftData

/// 내 프로필. 앱 전체에 딱 하나만 존재한다.
@Model
final class UserProfile {

    var name: String
    var role: String
    var greeting: String

    /// 아바타 파츠 선택 상태.
    /// 카테고리별로 "몇 번째 옵션을 골랐는가"를 Int로 저장한다.
    /// (배열이나 딕셔너리 대신 개별 프로퍼티로 둔 이유: SwiftData에서 다루기 가장 단순하고,
    ///  카테고리가 4개로 고정이라 확장성을 포기해도 손해가 없다.)
    var earsIndex: Int
    var beardIndex: Int
    var glassesIndex: Int
    var headwearIndex: Int

    /// 안경 색상 팔레트에서 고른 색의 인덱스.
    var glassesColorIndex: Int

    /// 안경 편집 시 "안경테"(0) / "렌즈"(1) 중 무엇을 편집 중인지.
    var glassesPart: Int

    init(
        name: String = "폴라",
        role: String = "테크",
        greeting: String = "안녕하세요!\n대전에서 온 폴라입니다.",
        earsIndex: Int = 0,
        beardIndex: Int = 0,
        glassesIndex: Int = 0,
        headwearIndex: Int = 0,
        glassesColorIndex: Int = 1,
        glassesPart: Int = 0
    ) {
        self.name = name
        self.role = role
        self.greeting = greeting
        self.earsIndex = earsIndex
        self.beardIndex = beardIndex
        self.glassesIndex = glassesIndex
        self.headwearIndex = headwearIndex
        self.glassesColorIndex = glassesColorIndex
        self.glassesPart = glassesPart
    }
}

/// 내가 모은 다른 사람의 카드.
@Model
final class ProfileCard {

    var name: String
    var role: String
    var greeting: String

    /// 아바타 대표 이미지. 지금은 SF Symbol 이름으로 대체한다.
    var symbolName: String

    /// 언제 모았는지. 목록 정렬 기준으로 쓴다.
    var collectedAt: Date

    init(name: String, role: String, greeting: String, symbolName: String, collectedAt: Date = .now) {
        self.name = name
        self.role = role
        self.greeting = greeting
        self.symbolName = symbolName
        self.collectedAt = collectedAt
    }
}

/// 장소 방문 인증 기록.
///
/// 👉 여기가 ADR-003(고정 문자열 id)이 실제로 필요한 이유다.
///    placeID는 정적 콘텐츠인 Place.id를 가리킨다.
///    만약 Place.id가 UUID()로 매번 새로 생겼다면,
///    이 기록은 존재하지 않는 장소를 가리키는 유령이 된다.
@Model
final class VisitRecord {

    /// Place.id (예: "homigot")
    var placeID: String
    var visitedAt: Date

    init(placeID: String, visitedAt: Date = .now) {
        self.placeID = placeID
        self.visitedAt = visitedAt
    }
}

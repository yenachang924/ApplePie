//
//  SampleData.swift
//  개발자가 직접 넣는 정적 콘텐츠 실제 값.
//
//  지금은 Swift 코드로 하드코딩한다. JSON + Codable로 빼는 건
//  "장소가 많아져서 코드가 관리 불가능해졌을 때" 하면 된다.
//  필요해지기 전에 추상화하지 않는다.
//

import Foundation

enum SampleData {

    static let places: [Place] = [
        Place(
            id: "homigot",
            name: "호미곶 해맞이광장",
            summary: "한반도에서 가장 먼저 해가 뜨는 곳,\n상생의 손과 시계탑이 아름다운 해안 광장입니다.",
            imageName: "homigot",
            mapX: 0.78,
            mapY: 0.46,
            collectible: Collectible(
                id: "homigot-headpiece",
                name: "해맞이 머리장식",
                condition: "GPS 방문 인증 시 획득",
                symbolName: "sun.horizon.fill"
            ),
            restaurants: [
                Restaurant(id: "daebo-hoetjip", name: "대보횟집",
                           category: "회·해산물", distanceMeters: 250,
                           usageBadge: "이용 비용 높음"),
                Restaurant(id: "haemaji-kalguksu", name: "해맞이 칼국수",
                           category: "한식", distanceMeters: 400,
                           usageBadge: "관광액 방문 없음")
            ]
        ),

        Place(
            id: "guryongpo",
            name: "구룡포 근대문화역사거리",
            summary: "일제강점기 가옥이 남아 있는 거리로,\n포항의 근현대사를 걸으며 볼 수 있는 곳입니다.",
            imageName: "guryongpo",
            mapX: 0.72,
            mapY: 0.62,
            collectible: Collectible(
                id: "guryongpo-lantern",
                name: "구룡포 등불",
                condition: "GPS 방문 인증 시 획득",
                symbolName: "lantern.fill"
            ),
            restaurants: [
                Restaurant(id: "guryongpo-mulhoe", name: "구룡포 물회집",
                           category: "회·해산물", distanceMeters: 180,
                           usageBadge: nil)
            ]
        ),

        Place(
            id: "yeongildae",
            name: "영일대 해수욕장",
            summary: "포항 시내와 가장 가까운 해변으로,\n밤이면 해상누각과 야경이 함께 보입니다.",
            imageName: "yeongildae",
            mapX: 0.55,
            mapY: 0.33,
            collectible: Collectible(
                id: "yeongildae-shell",
                name: "영일대 조개",
                condition: "GPS 방문 인증 시 획득",
                symbolName: "water.waves"
            ),
            restaurants: [
                Restaurant(id: "yeongildae-guksu", name: "영일대 국수",
                           category: "한식", distanceMeters: 320,
                           usageBadge: nil)
            ]
        ),

        Place(
            id: "naeyeonsan",
            name: "내연산 12폭포",
            summary: "12개의 폭포가 이어지는 계곡 트레일로,\n여름에 특히 사람이 몰리는 자연 명소입니다.",
            imageName: "naeyeonsan",
            mapX: 0.34,
            mapY: 0.24,
            collectible: Collectible(
                id: "naeyeonsan-leaf",
                name: "내연산 나뭇잎",
                condition: "GPS 방문 인증 시 획득",
                symbolName: "leaf.fill"
            ),
            restaurants: [
                Restaurant(id: "naeyeonsan-sanchae", name: "내연산 산채정식",
                           category: "한식", distanceMeters: 500,
                           usageBadge: "이용 비용 높음")
            ]
        ),

        Place(
            id: "posco",
            name: "포스코 역사관",
            summary: "포항제철소의 시작과 성장을 기록한 공간으로,\n포항이라는 도시의 정체성을 볼 수 있습니다.",
            imageName: "posco",
            mapX: 0.60,
            mapY: 0.55,
            collectible: Collectible(
                id: "posco-badge",
                name: "제철소 뱃지",
                condition: "GPS 방문 인증 시 획득",
                symbolName: "building.2.fill"
            ),
            restaurants: []
        )
    ]

    /// id로 장소를 찾는다. VisitRecord.placeID → Place 로 되돌릴 때 쓴다.
    static func place(id: String) -> Place? {
        places.first { $0.id == id }
    }

    /// 첫 실행 시 카드 모음집에 미리 들어있을 샘플 카드들.
    /// 실제 앱이라면 이건 사용자가 직접 모으는 데이터지만,
    /// 프로토타입 단계에서 빈 화면만 보면 UI 검증이 안 되므로 시드로 넣는다.
    static func seedCards() -> [ProfileCard] {
        [
            ProfileCard(name: "브라이튼", role: "도메인",
                        greeting: "반가워요. 수원사람 브라이튼입니다.",
                        symbolName: "person.crop.circle.fill"),
            ProfileCard(name: "세이지", role: "디자인",
                        greeting: "디자이너 세이지입니다!",
                        symbolName: "paintbrush.fill"),
            ProfileCard(name: "사라", role: "도메인",
                        greeting: "안녕하세요. 사라입니다.",
                        symbolName: "crown.fill"),
            ProfileCard(name: "재성", role: "테크 멘토",
                        greeting: "만나서 반갑습니다!! 재성입니다!",
                        symbolName: "hammer.fill")
        ]
    }
}

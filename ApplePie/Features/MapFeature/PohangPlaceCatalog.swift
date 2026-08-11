import CoreGraphics
import Foundation

/// Learner-editable demo places for the offline Pohang map.
enum PohangPlaceCatalog {
    struct PlaceDefinition: Identifiable, Sendable {
        let id: UUID
        let districtID: String
        let name: String
        let category: String
        let description: String
        let coordinate: MapCoordinate
        let normalizedPoint: CGPoint
        let rewardAssetName: String
        let rewardEmojiID: String
        let verificationRadiusMeters: Double
    }

    static let places: [PlaceDefinition] = [
        PlaceDefinition(
            id: UUID(uuidString: "11111111-1111-1111-1111-111111111111")!,
            districtID: "district-06",
            name: "내연산 12폭포",
            category: "자연 탐방",
            description: "맑은 계곡을 따라 열두 폭포의 풍경을 만나는 포항 북구의 산책 코스예요.",
            coordinate: MapCoordinate(latitude: 36.3131, longitude: 129.2786),
            normalizedPoint: CGPoint(x: 0.31, y: 0.27),
            rewardAssetName: "reward-naeyeonsan-waterfall",
            rewardEmojiID: "naeyeonsan-12-falls",
            verificationRadiusMeters: 100
        ),
        PlaceDefinition(
            id: UUID(uuidString: "22222222-2222-2222-2222-222222222222")!,
            districtID: "district-15",
            name: "호미곶 해맞이광장",
            category: "해안 명소",
            description: "바다 위로 떠오르는 아침빛과 상생의 손 조형물을 가까이에서 만나는 광장이에요.",
            coordinate: MapCoordinate(latitude: 36.0762, longitude: 129.5683),
            normalizedPoint: CGPoint(x: 0.86, y: 0.64),
            rewardAssetName: "reward-homigot-sunrise",
            rewardEmojiID: "homigot-sunrise",
            verificationRadiusMeters: 100
        ),
        PlaceDefinition(
            id: UUID(uuidString: "33333333-3333-3333-3333-333333333333")!,
            districtID: "district-12",
            name: "영일대 해수욕장",
            category: "해변 산책",
            description: "영일대 누각과 포항의 야경을 함께 즐길 수 있는 대표적인 바닷가 산책길이에요.",
            coordinate: MapCoordinate(latitude: 36.0678, longitude: 129.3904),
            normalizedPoint: CGPoint(x: 0.55, y: 0.58),
            rewardAssetName: "reward-yeongildae-beach",
            rewardEmojiID: "yeongildae-beach",
            verificationRadiusMeters: 100
        ),
        PlaceDefinition(
            id: UUID(uuidString: "44444444-4444-4444-4444-444444444444")!,
            districtID: "district-13",
            name: "죽도시장",
            category: "전통 시장",
            description: "싱싱한 해산물과 포항의 일상을 한자리에서 만나는 활기찬 전통 시장이에요.",
            coordinate: MapCoordinate(latitude: 36.0368, longitude: 129.3659),
            normalizedPoint: CGPoint(x: 0.47, y: 0.67),
            rewardAssetName: "reward-jukdo-market",
            rewardEmojiID: "jukdo-market",
            verificationRadiusMeters: 100
        ),
        PlaceDefinition(
            id: UUID(uuidString: "55555555-5555-5555-5555-555555555555")!,
            districtID: "district-20",
            name: "포항운하",
            category: "도심 수변",
            description: "도심과 바다를 잇는 물길을 따라 천천히 걷기 좋은 포항의 수변 산책 장소예요.",
            coordinate: MapCoordinate(latitude: 36.0296, longitude: 129.3676),
            normalizedPoint: CGPoint(x: 0.49, y: 0.73),
            rewardAssetName: "reward-pohang-canal",
            rewardEmojiID: "pohang-canal",
            verificationRadiusMeters: 100
        )
    ]
}

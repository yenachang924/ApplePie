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
        /// A local SF Symbol used when this reward intentionally has no image asset.
        let rewardFallbackSymbolName: String?
        let rewardEmojiID: String
        let verificationRadiusMeters: Double
    }

    static let places: [PlaceDefinition] = [
        // Sources checked 2026-08-13:
        // Pohang Tourism official address + OSM node 4658712289.
        PlaceDefinition(
            id: UUID(uuidString: "11111111-1111-1111-1111-111111111111")!,
            districtID: "district-06",
            name: "내연산 12폭포",
            category: "자연 경관",
            description: "12개의 폭포가 이어지는 계곡 트레일로, 여름에 특히 사람이 몰리는 자연 명소입니다.",
            coordinate: MapCoordinate(latitude: 36.25277, longitude: 129.31153),
            normalizedPoint: CGPoint(x: 0.31, y: 0.27),
            rewardAssetName: "reward-naeyeonsan-waterfall",
            rewardFallbackSymbolName: nil,
            rewardEmojiID: "naeyeonsan-12-falls",
            verificationRadiusMeters: 100
        ),
        // National Specialized Street Standard Data (data.go.kr, Pohang City).
        PlaceDefinition(
            id: UUID(uuidString: "22222222-2222-2222-2222-222222222222")!,
            districtID: "district-19",
            name: "구룡포 일본인 가옥거리",
            category: "역사 및 문화",
            description: "근대 역사와 추억이 고스란히 남아 있는 거리로, 아기자기한 카페와 드라마 촬영지로 인기가 높은 명소입니다.",
            coordinate: MapCoordinate(latitude: 35.99593285, longitude: 129.5654046),
            normalizedPoint: CGPoint(x: 0.86, y: 0.71),
            rewardAssetName: "reward-jukdo-market",
            rewardFallbackSymbolName: nil,
            rewardEmojiID: "guryongpo-japanese-house-street",
            verificationRadiusMeters: 100
        ),
        // Korea Meteorological Administration station 808, WGS84.
        PlaceDefinition(
            id: UUID(uuidString: "33333333-3333-3333-3333-333333333333")!,
            districtID: "district-15",
            name: "호미곶",
            category: "자연 경관",
            description: "한반도 최동단에 위치해 새해 일출 명소로 유명하며, 바다 위에 솟아 있는 상생의 손이 상징인 곳입니다.",
            coordinate: MapCoordinate(latitude: 36.07597, longitude: 129.56673),
            normalizedPoint: CGPoint(x: 0.94, y: 0.60),
            rewardAssetName: "reward-homigot-sunrise",
            rewardFallbackSymbolName: nil,
            rewardEmojiID: "homigot-sunrise",
            verificationRadiusMeters: 100
        ),
        // Pohang Tourism official address + OSM/Mapcarta beach geometry.
        PlaceDefinition(
            id: UUID(uuidString: "44444444-4444-4444-4444-444444444444")!,
            districtID: "district-12",
            name: "영일대해수욕장",
            category: "휴양 및 레저",
            description: "포항 도심 속에 자리한 아름다운 해수욕장으로, 바다 위에 세워진 전통 누각인 영일대와 야경이 아름다운 명소입니다.",
            coordinate: MapCoordinate(latitude: 36.05653, longitude: 129.37919),
            normalizedPoint: CGPoint(x: 0.55, y: 0.58),
            rewardAssetName: "reward-yeongildae-beach",
            rewardFallbackSymbolName: nil,
            rewardEmojiID: "yeongildae-beach",
            verificationRadiusMeters: 100
        ),
        // POSCO History Museum OSM node 368871458; GPS center rounded by the source.
        PlaceDefinition(
            id: UUID(uuidString: "55555555-5555-5555-5555-555555555555")!,
            districtID: "district-20",
            name: "포스코역사관",
            category: "문화 및 역사",
            description: "세계적인 철강 기업 포항제철소의 역사와 대한민국 경제 발전의 발자취를 한눈에 볼 수 있는 전시관입니다.",
            coordinate: MapCoordinate(latitude: 35.9970982345, longitude: 129.3870006057),
            normalizedPoint: CGPoint(x: 0.56, y: 0.76),
            rewardAssetName: "reward-pohang-canal",
            rewardFallbackSymbolName: nil,
            rewardEmojiID: "posco-history-museum",
            verificationRadiusMeters: 100
        ),
        // POSTECH official C5 contact page, WGS84 coordinates.
        PlaceDefinition(
            id: UUID(uuidString: "66666666-6666-6666-6666-666666666666")!,
            districtID: "district-11",
            name: "Apple Developer Academy @ POSTECH",
            category: "배움과 창작",
            description: "Challenge Based Learning으로 실제 문제를 발견하고 앱으로 해결하는 곳. 이 앱의 시작점이 된 장소입니다.",
            coordinate: MapCoordinate(latitude: 36.01435, longitude: 129.32575),
            // Display-only placement inside district-11 on the designed map asset.
            normalizedPoint: CGPoint(x: 0.50, y: 0.68),
            // Intentionally absent: the academy reward uses the neutral SF Symbol below.
            rewardAssetName: "reward-academy-token",
            rewardFallbackSymbolName: "apple.logo",
            rewardEmojiID: "academy-postech-cbl",
            verificationRadiusMeters: 100
        )
    ]
}

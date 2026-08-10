//
//  StaticContent.swift
//  정적 콘텐츠 — 개발자(나)가 미리 넣는 데이터. 사용자가 바꾸지 못한다.
//
//  ADR-002에 따라 이쪽은 SwiftData가 아니라 순수 struct로 간다.
//  이유: 바뀌지 않는 데이터를 DB에 넣으면 비용만 있고 이득이 없다.
//

import Foundation

/// 장소 근처의 맛집.
///
/// 별도 struct로 뺀 이유: 맛집 하나가 이름·카테고리·거리·뱃지라는
/// 4개의 속성을 가진 독립적인 개념이기 때문. 문자열 배열로 뭉개면
/// "거리순 정렬" 같은 걸 하는 순간 문자열을 다시 파싱해야 한다.
struct Restaurant: Identifiable, Hashable {

    /// ADR-003: UUID()가 아니라 고정 문자열.
    /// UUID()를 쓰면 앱을 켤 때마다 새 값이 생겨서,
    /// 저장해 둔 기록이 가리키는 대상이 사라진다.
    let id: String

    let name: String

    /// "회·해산물", "한식" 등
    let category: String

    /// 거리는 Int(미터)로 저장한다. "250m"이라는 문자열로 저장하지 않는다.
    /// 이유: 데이터는 "값"을 갖고, "어떻게 보일지"는 View의 책임이다.
    /// 문자열로 저장하면 거리순 정렬도, 단위 변경도, 다국어 대응도 전부 막힌다.
    let distanceMeters: Int

    /// "이용 비용 높음", "관광액 방문 없음" 같은 뱃지. 없을 수도 있어서 Optional.
    let usageBadge: String?

    /// 화면에 보여줄 문자열은 이렇게 데이터가 아니라 계산 프로퍼티로 만든다.
    var distanceText: String {
        "\(distanceMeters)m"
    }
}

/// 장소에서 획득할 수 있는 수집품(뱃지).
struct Collectible: Identifiable, Hashable {
    let id: String
    let name: String

    /// 획득 조건 설명. 예: "GPS 방문 인증 시 획득"
    let condition: String

    /// SF Symbols 이름. 실제 아트가 준비되면 Asset 이름으로 바꾼다.
    let symbolName: String
}

/// 포항의 여가 장소.
struct Place: Identifiable, Hashable {
    let id: String
    let name: String

    /// 화면4 상단의 설명 문구.
    let summary: String

    /// Asset Catalog의 이미지 이름. 에셋이 아직 없으면 View가 대체 화면을 그린다.
    let imageName: String

    /// ADR-001의 결과물.
    /// MapKit을 포기했으므로 위경도가 아니라 그림 지도 위의 비율(0.0 ~ 1.0)로 위치를 잡는다.
    /// mapX = 0.5 는 "지도 가로의 정중앙"이라는 뜻. 화면 크기가 달라져도 비율은 유지된다.
    let mapX: Double
    let mapY: Double

    let collectible: Collectible
    let restaurants: [Restaurant]
}

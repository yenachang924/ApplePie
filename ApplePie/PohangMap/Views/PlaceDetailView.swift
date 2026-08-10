//
//  PlaceDetailView.swift
//  화면4 — 여가 장소 상세설명 + 방문 인증(수집품 획득).
//
//  GPS 인증은 지금 mock이다 (Trade-off #4):
//  [결정] 버튼 탭 = 인증 성공으로 처리 / [대안] CoreLocation 실구현
//  [이유] 화면 흐름 검증이 먼저다. GPS는 위성 기반이라 오프라인에서도 되므로
//         나중에 CLLocationManager로 갈아끼우면 된다. 갈아끼울 지점은 verifyVisit() 하나다.
//  [감수한 단점] 실기기 테스트 전까지 "인증"은 연출일 뿐이다.
//

import SwiftUI
import SwiftData

struct PlaceDetailView: View {

    let place: Place
    let onClose: () -> Void

    @Environment(\.modelContext) private var modelContext

    // 이 장소의 방문 기록이 있는지 확인하기 위해 전체 기록을 가져온다.
    @Query private var visits: [VisitRecord]

    /// 이 장소를 이미 인증했는가.
    private var isVisited: Bool {
        visits.contains { $0.placeID == place.id }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {

                    PlaceImage(imageName: place.imageName)

                    // 장소 이름 + 설명
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 6) {
                            Image(systemName: "location.fill")
                                .foregroundStyle(Color.accentColor)
                            Text(place.name)
                                .font(.title3.bold())
                        }
                        Text(place.summary)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.horizontal)

                    // 수집품 획득 카드
                    Button {
                        verifyVisit()
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: place.collectible.symbolName)
                                .font(.system(size: 22))
                                .foregroundStyle(.orange)
                                .frame(width: 44, height: 44)
                                .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 10))

                            VStack(alignment: .leading, spacing: 2) {
                                Text(place.collectible.name)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.primary)
                                Text(isVisited ? "획득 완료!" : place.collectible.condition)
                                    .font(.caption)
                                    .foregroundStyle(isVisited ? Color.accentColor : .secondary)
                            }

                            Spacer()

                            Image(systemName: isVisited ? "checkmark.circle.fill" : "chevron.right")
                                .foregroundStyle(isVisited ? Color.accentColor : .secondary)
                        }
                        .padding(12)
                        .background(Color(.systemGray6), in: RoundedRectangle(cornerRadius: 14))
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal)

                    // 인기 맛집
                    if !place.restaurants.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("인기 맛집")
                                        .font(.headline)
                                    Text("(관광데이터맵 카드 소비 기반)")
                                        .font(.caption2)
                                        .foregroundStyle(.tertiary)
                                }
                                Spacer()
                                Button("전체보기") {}
                                    .font(.caption)
                            }

                            ForEach(place.restaurants) { restaurant in
                                RestaurantRow(restaurant: restaurant)
                            }
                        }
                        .padding(.horizontal)
                    }
                }
                .padding(.vertical)
            }
            .navigationTitle("여가 장소 상세설명")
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

    /// 방문 인증. 지금은 탭 = 성공. CoreLocation을 붙일 때 이 함수 안만 바꾼다.
    private func verifyVisit() {
        guard !isVisited else { return }
        modelContext.insert(VisitRecord(placeID: place.id))
    }
}

// MARK: - 부품 뷰

/// 상단 장소 사진. 에셋이 없으면 대체 뷰를 그린다 (MapBackground와 같은 패턴).
private struct PlaceImage: View {
    let imageName: String

    var body: some View {
        Group {
            if UIImage(named: imageName) != nil {
                Image(imageName)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } else {
                ZStack {
                    LinearGradient(colors: [.blue.opacity(0.3), .cyan.opacity(0.5)],
                                   startPoint: .top, endPoint: .bottom)
                    Image(systemName: "photo")
                        .font(.largeTitle)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .frame(height: 200)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .padding(.horizontal)
    }
}

private struct RestaurantRow: View {
    let restaurant: Restaurant

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "fork.knife")
                .foregroundStyle(.secondary)
                .frame(width: 48, height: 48)
                .background(Color(.systemGray6), in: RoundedRectangle(cornerRadius: 10))

            VStack(alignment: .leading, spacing: 2) {
                Text(restaurant.name)
                    .font(.subheadline.weight(.semibold))
                // distanceText는 Restaurant의 계산 프로퍼티 —
                // "250" + "m" 조립은 데이터의 일이지 여기(View)서 할 일이 아니다.
                Text("\(restaurant.category)  |  \(restaurant.distanceText)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            if let badge = restaurant.usageBadge {
                Text(badge)
                    .font(.caption2)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color(.systemGray5), in: Capsule())
                    .foregroundStyle(.secondary)
            }
        }
    }
}

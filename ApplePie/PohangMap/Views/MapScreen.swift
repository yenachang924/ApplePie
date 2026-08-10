//
//  MapScreen.swift
//  화면1 — 포항시 지도. 앱의 루트 화면이다.
//
//  ADR-001에 따라 MapKit이 아니라 그림 지도 위에 핀을 비율 좌표로 얹는다.
//

import SwiftUI
import SwiftData

/// 지금 어떤 시트가 떠 있는가.
///
/// 왜 enum인가: 한 뷰에 .sheet를 여러 개 붙이면 SwiftUI가 마지막 것만 인식하는 문제가 있다.
/// "떠 있는 시트는 항상 최대 하나"라는 사실을 타입으로 표현하면 그 버그 자체가 생길 수 없다.
enum MapSheet: Identifiable {
    case myProfile
    case cards
    case profileEdit
    case placeDetail(placeID: String)

    var id: String {
        switch self {
        case .myProfile: return "myProfile"
        case .cards: return "cards"
        case .profileEdit: return "profileEdit"
        case .placeDetail(let placeID): return "place-\(placeID)"
        }
    }
}

struct MapScreen: View {

    // SwiftData 저장소에 접근하는 통로. 삽입/삭제할 때 쓴다.
    @Environment(\.modelContext) private var modelContext

    // 저장된 UserProfile을 전부 가져온다. 설계상 0개 또는 1개다.
    @Query private var profiles: [UserProfile]

    // 저장된 카드. 최근에 모은 것이 위로 오도록 정렬한다.
    @Query(sort: \ProfileCard.collectedAt, order: .reverse) private var cards: [ProfileCard]

    // 앱을 켜면 목업처럼 "나의 프로필" 시트가 먼저 떠 있다.
    @State private var activeSheet: MapSheet? = .myProfile

    /// 프로필은 하나뿐이므로 첫 번째를 꺼내 쓴다.
    private var profile: UserProfile? { profiles.first }

    var body: some View {
        NavigationStack {
            GeometryReader { geometry in
                ZStack(alignment: .topLeading) {

                    MapBackground()

                    // 핀 배치.
                    // place.mapX는 0.0~1.0 비율이므로 실제 픽셀 위치는 (비율 × 화면 크기)다.
                    // 이렇게 하면 기기 화면 크기가 달라져도 핀이 같은 지점을 가리킨다.
                    ForEach(SampleData.places) { place in
                        MapPin()
                            .position(
                                x: geometry.size.width * place.mapX,
                                y: geometry.size.height * place.mapY
                            )
                            .onTapGesture {
                                activeSheet = .placeDetail(placeID: place.id)
                            }
                    }
                }
            }
            .ignoresSafeArea(edges: .bottom)
            .navigationTitle("포항시 지도")
            .navigationBarTitleDisplayMode(.large)
        }
        // 앱 첫 실행이면 프로필과 샘플 카드를 만들어 넣는다.
        .task {
            seedIfNeeded()
        }
        .sheet(item: $activeSheet) { sheet in
            sheetContent(for: sheet)
        }
    }

    /// 시트 종류에 따라 어떤 화면을 띄울지 고른다.
    @ViewBuilder
    private func sheetContent(for sheet: MapSheet) -> some View {
        switch sheet {
        case .myProfile:
            MyProfileSheet(
                profile: profile,
                onClose: { activeSheet = nil },
                onOpenCards: { activeSheet = .cards }
            )
            // 목업의 낮은 카드 높이. .medium을 추가로 넣으면 사용자가 끌어올릴 수 있다.
            .presentationDetents([.height(220), .medium])
            .presentationDragIndicator(.visible)
            // 시트가 떠 있어도 뒤의 지도를 만질 수 있게 한다.
            .presentationBackgroundInteraction(.enabled(upThrough: .height(220)))

        case .cards:
            CardCollectionView(
                profile: profile,
                cards: cards,
                onClose: { activeSheet = nil },
                onEditProfile: { activeSheet = .profileEdit }
            )
            .presentationDetents([.large])

        case .profileEdit:
            if let profile {
                ProfileEditView(
                    profile: profile,
                    onClose: { activeSheet = nil },
                    onDone: { activeSheet = .cards }
                )
                .presentationDetents([.large])
            }

        case .placeDetail(let placeID):
            if let place = SampleData.place(id: placeID) {
                PlaceDetailView(
                    place: place,
                    onClose: { activeSheet = nil }
                )
                .presentationDetents([.large])
            }
        }
    }

    /// 첫 실행 시드.
    ///
    /// profiles가 비어 있을 때만 만든다 — 이 조건이 없으면 앱을 켤 때마다
    // 프로필과 카드가 중복 생성되어 목록이 계속 불어난다.
    private func seedIfNeeded() {
        guard profiles.isEmpty else { return }

        modelContext.insert(UserProfile())
        for card in SampleData.seedCards() {
            modelContext.insert(card)
        }
    }
}

// MARK: - 지도 배경

/// 지도 그림.
///
/// 에셋(`PohangMap`)이 프로젝트에 있으면 그것을 쓰고,
/// 없으면 앱이 죽지 않도록 대체 배경을 그린다.
/// 디자인 에셋이 나오기 전에도 화면 흐름을 검증할 수 있게 하려는 장치다.
struct MapBackground: View {
    var body: some View {
        if UIImage(named: "PohangMap") != nil {
            Image("PohangMap")
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            PlaceholderMap()
        }
    }
}

/// 에셋이 없을 때 쓰는 임시 지도.
private struct PlaceholderMap: View {
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(red: 0.93, green: 0.95, blue: 0.99),
                         Color(red: 0.84, green: 0.92, blue: 0.97)],
                startPoint: .top,
                endPoint: .bottom
            )

            // 지도처럼 보이게 하는 대충의 덩어리들. 실제 에셋이 오면 통째로 지운다.
            Ellipse()
                .fill(Color(red: 0.40, green: 0.78, blue: 0.86).opacity(0.55))
                .frame(width: 300, height: 380)
                .offset(x: -20, y: -40)

            Ellipse()
                .fill(Color(red: 0.29, green: 0.66, blue: 0.82).opacity(0.55))
                .frame(width: 220, height: 260)
                .offset(x: 70, y: 120)

            Text("지도 에셋 준비 중\n(Assets에 \"PohangMap\" 추가)")
                .font(.caption)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .offset(y: 260)
        }
        .ignoresSafeArea()
    }
}

// MARK: - 핀

struct MapPin: View {
    var body: some View {
        Image(systemName: "mappin")
            .font(.system(size: 28, weight: .semibold))
            .foregroundStyle(.red)
            .shadow(radius: 2, y: 1)
            // 아이콘보다 넓은 투명 영역을 줘서 손가락으로 누르기 쉽게 만든다.
            // Apple HIG의 최소 터치 영역 권장치가 44pt다.
            .frame(width: 44, height: 44)
            .contentShape(Rectangle())
    }
}

#Preview {
    MapScreen()
        .modelContainer(for: [UserProfile.self, ProfileCard.self, VisitRecord.self],
                        inMemory: true)
}

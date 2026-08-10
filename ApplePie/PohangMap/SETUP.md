# PohangMap — Xcode에 넣는 법

이 저장소에는 `.xcodeproj`가 없다 (Xcode 프로젝트 파일은 로컬에서 만든다).

## 1. 프로젝트 생성
1. Xcode → File → New → Project → **iOS · App**
2. Product Name: `PohangMap` / Interface: **SwiftUI** / Language: Swift / Storage: **None**
3. 프로젝트 설정 → General → **Minimum Deployments: iOS 17.0**

## 2. 파일 넣기
1. Xcode가 자동 생성한 `ContentView.swift`와 `PohangMapApp.swift`를 **삭제** (Move to Trash)
2. 이 저장소의 `PohangMap/` 안에 있는 폴더·파일 전부를 Xcode 프로젝트 네비게이터로 드래그
   - "Copy items if needed" 체크
   - 구조: `Models/` (3개), `Views/` (5개), `Data/` (1개), `PohangMapApp.swift`

## 3. 실행
- ⌘R → 시뮬레이터(iPhone 15 이상)
- 지도 에셋이 아직 없으므로 임시 배경이 뜬다. Assets에 `PohangMap` 이름으로 지도 이미지를 추가하면 자동으로 교체된다.

## ⚠️ 알려진 마찰
- `@Model` 클래스(UserProfile / ProfileCard / VisitRecord)의 프로퍼티를 바꾸고 재실행하면 **크래시한다** (스키마 불일치). → 시뮬레이터에서 앱 삭제 후 재실행.

## 파일 지도
| 파일 | 역할 | 화면 |
|---|---|---|
| `Models/StaticContent.swift` | Place·Restaurant·Collectible (struct, 정적) | — |
| `Models/UserData.swift` | UserProfile·ProfileCard·VisitRecord (@Model, 영속) | — |
| `Models/AvatarCatalog.swift` | 아바타 카테고리·옵션·색상 팔레트 | 화면3 |
| `Data/SampleData.swift` | 장소 5곳 + 시드 카드 4장 | — |
| `PohangMapApp.swift` | 진입점 + modelContainer | — |
| `Views/MapScreen.swift` | 지도 + 핀 + 시트 라우팅 | 화면1 |
| `Views/MyProfileSheet.swift` | 나의 프로필 바텀시트 + 공용 부품 | 화면1 |
| `Views/CardCollectionView.swift` | 카드 목록 + 검색 | 화면2 |
| `Views/ProfileEditView.swift` | 아바타 편집 | 화면3 |
| `Views/PlaceDetailView.swift` | 장소 상세 + 방문 인증(mock) | 화면4 |

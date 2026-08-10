# Observable SwiftData Foundation Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build an iOS 17+ SwiftUI foundation with `@Observable` feature state, SwiftData models, and protocol-abstracted local persistence.

**Architecture:** An XcodeGen project creates an iOS app target and an XCTest target. Domain models live independently of persistence; four repository protocols define access. SwiftData repository implementations use `ModelContext`, while features receive protocols via initializer injection and expose UI state through `@Observable` classes.

**Tech Stack:** Swift 6, SwiftUI, Observation, SwiftData, XCTest, XcodeGen, Xcode 26.6.

## Global Constraints

- Work only on the existing `main` branch; create no worktree or additional branch.
- Support iOS 17.0 and later.
- Use SwiftData as the first local persistence implementation.
- Keep SwiftData symbols out of repository protocols.
- Put `.worktrees/` in `.gitignore` and prove it is ignored with `git check-ignore -q .worktrees`.
- Produce one initial Git commit only after fresh build and test commands succeed.

---

## File Structure

- `Project.yml`: XcodeGen description for the `ApplePie` iOS app and `ApplePieTests` XCTest target.
- `ApplePie/App`: app entry point and a minimal root view.
- `ApplePie/Models`: four extensible SwiftData model types.
- `ApplePie/Persistence/Protocols`: one access protocol per model.
- `ApplePie/Persistence/SwiftData`: one `ModelContext`-backed implementation per protocol.
- `ApplePie/Features`: small `@Observable` state types that consume protocol abstractions.
- `ApplePieTests`: in-memory SwiftData repository and feature-injection tests.

### Task 1: Project scaffolding and repository hygiene

**Files:**
- Create: `Project.yml`
- Create: `ApplePie/App/ApplePieApp.swift`
- Create: `ApplePie/App/RootView.swift`
- Create: `ApplePieTests/ApplePieTests.swift`
- Modify: `.gitignore`

**Interfaces:**
- Produces the `ApplePie` app module and `ApplePieTests` test module.
- Produces a `@main struct ApplePieApp: App` with a `WindowGroup` containing `RootView`.

- [ ] **Step 1: Add a failing launch test**

```swift
import XCTest
@testable import ApplePie

final class ApplePieTests: XCTestCase {
    func testRootViewCanBeCreated() {
        _ = RootView()
    }
}
```

- [ ] **Step 2: Generate and run the test target to verify the missing app module**

Run: `xcodegen generate && xcodebuild test -project ApplePie.xcodeproj -scheme ApplePie -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:ApplePieTests/ApplePieTests/testRootViewCanBeCreated`

Expected: compilation fails because `ApplePie` and `RootView` have not yet been created.

- [ ] **Step 3: Add the minimal project and root view**

```swift
import SwiftUI

@main
struct ApplePieApp: App {
    var body: some Scene {
        WindowGroup { RootView() }
    }
}

struct RootView: View {
    var body: some View { Text("ApplePie") }
}
```

Configure `Project.yml` with `deploymentTarget: "17.0"`, an iOS application target named `ApplePie`, and an `ApplePieTests` unit-test target depending on it. Add `.worktrees/` to `.gitignore`.

- [ ] **Step 4: Re-run the focused test and verify the ignore rule**

Run: `xcodegen generate && xcodebuild test -project ApplePie.xcodeproj -scheme ApplePie -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:ApplePieTests/ApplePieTests/testRootViewCanBeCreated && git check-ignore -q .worktrees`

Expected: test passes and `git check-ignore` exits 0.

### Task 2: Extensible SwiftData models

**Files:**
- Create: `ApplePie/Models/UserProfile.swift`
- Create: `ApplePie/Models/FriendCard.swift`
- Create: `ApplePie/Models/Place.swift`
- Create: `ApplePie/Models/VisitRecord.swift`
- Create: `ApplePieTests/ModelDefaultsTests.swift`

**Interfaces:**
- Produces `@Model final class UserProfile`, `FriendCard`, `Place`, and `VisitRecord`.
- Every model exposes `id: UUID`, `createdAt: Date`, and `updatedAt: Date` plus all prepared fields in the design document.

- [ ] **Step 1: Write model-default tests**

```swift
func testVisitRecordKeepsFeatureReferenceIDsAndDefaults() {
    let record = VisitRecord(profileID: UUID(), friendCardID: UUID(), placeID: UUID())
    XCTAssertEqual(record.status, "planned")
    XCTAssertNil(record.rating)
}

func testUserProfileRetainsItsSuppliedID() {
    let id = UUID()
    XCTAssertEqual(UserProfile(id: id, displayName: "Alex").id, id)
}

func testFriendCardDefaultsToActiveRelationship() {
    let card = FriendCard(ownerProfileID: UUID(), friendProfileID: UUID())
    XCTAssertEqual(card.relationshipStatus, "active")
    XCTAssertFalse(card.isFavorite)
}

func testPlaceDefaultsToUnfavourited() {
    let place = Place(name: "Seoul Forest")
    XCTAssertFalse(place.isFavorite)
    XCTAssertNil(place.imageURL)
}
```

- [ ] **Step 2: Run model tests to verify the missing model API**

Run: `xcodebuild test -project ApplePie.xcodeproj -scheme ApplePie -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:ApplePieTests/ModelDefaultsTests`

Expected: compilation fails because the four model types are not defined.

- [ ] **Step 3: Implement the four minimal `@Model` types**

```swift
@Model final class UserProfile {
    var id: UUID; var createdAt: Date; var updatedAt: Date
    var displayName: String; var handle: String; var bio: String
    var avatarURL: String?; var isCurrentUser: Bool
    init(id: UUID = UUID(), displayName: String, handle: String = "", bio: String = "", avatarURL: String? = nil, isCurrentUser: Bool = false, createdAt: Date = .now, updatedAt: Date = .now) {
        self.id = id; self.displayName = displayName; self.handle = handle; self.bio = bio; self.avatarURL = avatarURL; self.isCurrentUser = isCurrentUser; self.createdAt = createdAt; self.updatedAt = updatedAt
    }
}

@Model final class FriendCard {
    var id: UUID; var createdAt: Date; var updatedAt: Date
    var ownerProfileID: UUID; var friendProfileID: UUID; var nickname: String
    var memo: String; var imageURL: String?; var relationshipStatus: String
    var isFavorite: Bool; var sortOrder: Int
    init(id: UUID = UUID(), ownerProfileID: UUID, friendProfileID: UUID, nickname: String = "", memo: String = "", imageURL: String? = nil, relationshipStatus: String = "active", isFavorite: Bool = false, sortOrder: Int = 0, createdAt: Date = .now, updatedAt: Date = .now) {
        self.id = id; self.ownerProfileID = ownerProfileID; self.friendProfileID = friendProfileID; self.nickname = nickname; self.memo = memo; self.imageURL = imageURL; self.relationshipStatus = relationshipStatus; self.isFavorite = isFavorite; self.sortOrder = sortOrder; self.createdAt = createdAt; self.updatedAt = updatedAt
    }
}

@Model final class Place {
    var id: UUID; var createdAt: Date; var updatedAt: Date
    var name: String; var address: String; var category: String
    var latitude: Double?; var longitude: Double?; var externalPlaceID: String?
    var note: String; var imageURL: String?; var isFavorite: Bool
    init(id: UUID = UUID(), name: String, address: String = "", category: String = "", latitude: Double? = nil, longitude: Double? = nil, externalPlaceID: String? = nil, note: String = "", imageURL: String? = nil, isFavorite: Bool = false, createdAt: Date = .now, updatedAt: Date = .now) {
        self.id = id; self.name = name; self.address = address; self.category = category; self.latitude = latitude; self.longitude = longitude; self.externalPlaceID = externalPlaceID; self.note = note; self.imageURL = imageURL; self.isFavorite = isFavorite; self.createdAt = createdAt; self.updatedAt = updatedAt
    }
}

@Model final class VisitRecord {
    var id: UUID; var createdAt: Date; var updatedAt: Date
    var profileID: UUID; var friendCardID: UUID?; var placeID: UUID
    var visitedAt: Date; var status: String; var rating: Int?
    var note: String; var imageURL: String?
    init(id: UUID = UUID(), profileID: UUID, friendCardID: UUID? = nil, placeID: UUID, visitedAt: Date = .now, status: String = "planned", rating: Int? = nil, note: String = "", imageURL: String? = nil, createdAt: Date = .now, updatedAt: Date = .now) {
        self.id = id; self.profileID = profileID; self.friendCardID = friendCardID; self.placeID = placeID; self.visitedAt = visitedAt; self.status = status; self.rating = rating; self.note = note; self.imageURL = imageURL; self.createdAt = createdAt; self.updatedAt = updatedAt
    }
}
```

Each state field is a plain `String` and each image reference is an optional URL string, leaving feature-specific enums and media handling unconstrained.

- [ ] **Step 4: Run model tests**

Run: `xcodebuild test -project ApplePie.xcodeproj -scheme ApplePie -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:ApplePieTests/ModelDefaultsTests`

Expected: all model-default tests pass.

### Task 3: Repository protocol boundary and SwiftData implementations

**Files:**
- Create: `ApplePie/Persistence/Protocols/UserProfileRepository.swift`
- Create: `ApplePie/Persistence/Protocols/FriendCardRepository.swift`
- Create: `ApplePie/Persistence/Protocols/PlaceRepository.swift`
- Create: `ApplePie/Persistence/Protocols/VisitRecordRepository.swift`
- Create: `ApplePie/Persistence/SwiftData/SwiftDataUserProfileRepository.swift`
- Create: `ApplePie/Persistence/SwiftData/SwiftDataFriendCardRepository.swift`
- Create: `ApplePie/Persistence/SwiftData/SwiftDataPlaceRepository.swift`
- Create: `ApplePie/Persistence/SwiftData/SwiftDataVisitRecordRepository.swift`
- Create: `ApplePieTests/SwiftDataRepositoryTests.swift`

**Interfaces:**
- Each protocol declares `func fetch(id: UUID) throws -> Model?`, `func fetchAll() throws -> [Model]`, `func save(_ model: Model) throws`, and `func delete(_ model: Model) throws`.
- Each concrete repository is initialized as `init(modelContext: ModelContext)` and conforms to its corresponding protocol.

- [ ] **Step 1: Write an in-memory persistence round-trip test**

```swift
func testPlaceRepositoryPersistsAndFetchesPlace() throws {
    let repository = SwiftDataPlaceRepository(modelContext: try makeInMemoryContext())
    let place = Place(name: "Seoul Forest")
    try repository.save(place)
    XCTAssertEqual(try repository.fetch(id: place.id)?.name, "Seoul Forest")
}

func testUserProfileRepositoryPersistsAndFetchesProfile() throws {
    let repository = SwiftDataUserProfileRepository(modelContext: try makeInMemoryContext())
    let profile = UserProfile(displayName: "Alex")
    try repository.save(profile)
    XCTAssertEqual(try repository.fetch(id: profile.id)?.displayName, "Alex")
}

func testFriendCardRepositoryPersistsAndFetchesCard() throws {
    let repository = SwiftDataFriendCardRepository(modelContext: try makeInMemoryContext())
    let card = FriendCard(ownerProfileID: UUID(), friendProfileID: UUID())
    try repository.save(card)
    XCTAssertEqual(try repository.fetch(id: card.id)?.id, card.id)
}

func testVisitRecordRepositoryPersistsAndFetchesRecord() throws {
    let repository = SwiftDataVisitRecordRepository(modelContext: try makeInMemoryContext())
    let record = VisitRecord(profileID: UUID(), placeID: UUID())
    try repository.save(record)
    XCTAssertEqual(try repository.fetch(id: record.id)?.placeID, record.placeID)
}
```

- [ ] **Step 2: Run repository tests to verify the missing boundary**

Run: `xcodebuild test -project ApplePie.xcodeproj -scheme ApplePie -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:ApplePieTests/SwiftDataRepositoryTests`

Expected: compilation fails because repository protocols and implementations are absent.

- [ ] **Step 3: Implement protocol and SwiftData layers**

```swift
protocol UserProfileRepository { func fetch(id: UUID) throws -> UserProfile?; func fetchAll() throws -> [UserProfile]; func save(_ profile: UserProfile) throws; func delete(_ profile: UserProfile) throws }
protocol FriendCardRepository { func fetch(id: UUID) throws -> FriendCard?; func fetchAll() throws -> [FriendCard]; func save(_ card: FriendCard) throws; func delete(_ card: FriendCard) throws }
protocol PlaceRepository { func fetch(id: UUID) throws -> Place?; func fetchAll() throws -> [Place]; func save(_ place: Place) throws; func delete(_ place: Place) throws }
protocol VisitRecordRepository { func fetch(id: UUID) throws -> VisitRecord?; func fetchAll() throws -> [VisitRecord]; func save(_ record: VisitRecord) throws; func delete(_ record: VisitRecord) throws }

final class SwiftDataPlaceRepository: PlaceRepository {
    private let modelContext: ModelContext
    init(modelContext: ModelContext) { self.modelContext = modelContext }
    func save(_ place: Place) throws { modelContext.insert(place); try modelContext.save() }
    func fetch(id: UUID) throws -> Place? { try modelContext.fetch(FetchDescriptor<Place>()).first { $0.id == id } }
    func fetchAll() throws -> [Place] { try modelContext.fetch(FetchDescriptor<Place>()) }
    func delete(_ place: Place) throws { modelContext.delete(place); try modelContext.save() }
}
```

Implement `SwiftDataUserProfileRepository`, `SwiftDataFriendCardRepository`, and `SwiftDataVisitRecordRepository` with the same four concrete operations, substituting their protocol and model names. In the tests, create the in-memory container with `ModelConfiguration(isStoredInMemoryOnly: true)` and `ModelContainer(for: UserProfile.self, FriendCard.self, Place.self, VisitRecord.self, configurations: configuration)`.

- [ ] **Step 4: Run all repository tests**

Run: `xcodebuild test -project ApplePie.xcodeproj -scheme ApplePie -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:ApplePieTests/SwiftDataRepositoryTests`

Expected: all four round-trip tests pass.

### Task 4: `@Observable` feature state and application integration

**Files:**
- Modify: `ApplePie/App/ApplePieApp.swift`
- Create: `ApplePie/Features/Profile/ProfileFeatureModel.swift`
- Create: `ApplePie/Features/Places/PlacesFeatureModel.swift`
- Create: `ApplePieTests/FeatureModelTests.swift`

**Interfaces:**
- `@Observable final class ProfileFeatureModel` accepts `any UserProfileRepository`.
- `@Observable final class PlacesFeatureModel` accepts `any PlaceRepository`.
- The app creates its SwiftData `ModelContainer` with all four model classes.

- [ ] **Step 1: Write a feature dependency-injection test**

```swift
func testPlacesFeatureLoadsPlacesThroughRepositoryProtocol() throws {
    let feature = PlacesFeatureModel(repository: PlaceRepositoryStub(places: [Place(name: "Gyeongbokgung")]))
    try feature.load()
    XCTAssertEqual(feature.places.map(\.name), ["Gyeongbokgung"])
}
```

The stub conforms to `PlaceRepository` and has no SwiftData dependency.

- [ ] **Step 2: Run feature tests to verify the missing observable state**

Run: `xcodebuild test -project ApplePie.xcodeproj -scheme ApplePie -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:ApplePieTests/FeatureModelTests`

Expected: compilation fails because feature state types are absent.

- [ ] **Step 3: Implement feature state and model container setup**

```swift
@Observable
final class PlacesFeatureModel {
    private let repository: any PlaceRepository
    private(set) var places: [Place] = []
    init(repository: any PlaceRepository) { self.repository = repository }
    func load() throws { places = try repository.fetchAll() }
}
```

Create the model container in `ApplePieApp` using all four model types, pass it to `.modelContainer(_:)`, and leave `RootView` product-neutral.

- [ ] **Step 4: Run feature and full test suites**

Run: `xcodebuild test -project ApplePie.xcodeproj -scheme ApplePie -destination 'platform=iOS Simulator,name=iPhone 17 Pro'`

Expected: all XCTest cases pass.

### Task 5: Full verification and the single initial commit

**Files:**
- Modify: `docs/superpowers/specs/2026-08-10-observable-swiftdata-foundation-design.md`
- Modify: `docs/superpowers/plans/2026-08-10-observable-swiftdata-foundation.md`

- [ ] **Step 1: Check the resulting source layout and tracked change scope**

Run: `git status --short && rg --files ApplePie ApplePieTests`

Expected: only the foundation project, documentation, and `.gitignore` are changed.

- [ ] **Step 2: Run fresh build, test, and ignore verification**

Run: `xcodegen generate && xcodebuild build -project ApplePie.xcodeproj -scheme ApplePie -destination 'generic/platform=iOS Simulator' && xcodebuild test -project ApplePie.xcodeproj -scheme ApplePie -destination 'platform=iOS Simulator,name=iPhone 17 Pro' && git check-ignore -q .worktrees`

Expected: every command exits 0.

- [ ] **Step 3: Commit all requested foundation work once**

```bash
git add .gitignore Project.yml ApplePie ApplePieTests docs
git commit -m "feat: establish observable SwiftData foundation"
```

- [ ] **Step 4: Record the exact handoff evidence**

Run: `git rev-parse HEAD && git status --short --branch`

Expected: output contains the new commit SHA and a clean `main` worktree.

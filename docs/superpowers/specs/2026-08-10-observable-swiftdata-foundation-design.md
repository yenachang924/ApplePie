# Observable SwiftData Foundation Design

## Goal

Create an iOS 17+ SwiftUI foundation that lets independent features access
local SwiftData persistence through protocols while owning their UI state with
`@Observable` types.

## Scope

The repository is currently empty. This change initializes the smallest
buildable Xcode project and adds no product UI beyond a launchable root view.

## Architecture

The app target creates a SwiftData `ModelContainer` at launch and uses it to
construct concrete store implementations. Feature state types depend only on
store protocols, so a feature can use a test double or a different persistence
implementation without modifying domain models.

Feature folders contain `@Observable` state/view-model skeletons. They do not
write to SwiftData directly and do not require a model change when a feature is
implemented later.

## Domain Models

All four entities are SwiftData `@Model` reference types with stable UUIDs and
timestamps.

| Model | Prepared fields |
| --- | --- |
| `UserProfile` | `id`, `createdAt`, `updatedAt`, `displayName`, `handle`, `bio`, `avatarURL`, `isCurrentUser` |
| `FriendCard` | `id`, `createdAt`, `updatedAt`, `ownerProfileID`, `friendProfileID`, `nickname`, `memo`, `imageURL`, `relationshipStatus`, `isFavorite`, `sortOrder` |
| `Place` | `id`, `createdAt`, `updatedAt`, `name`, `address`, `category`, `latitude`, `longitude`, `externalPlaceID`, `note`, `imageURL`, `isFavorite` |
| `VisitRecord` | `id`, `createdAt`, `updatedAt`, `profileID`, `friendCardID`, `placeID`, `visitedAt`, `status`, `rating`, `note`, `imageURL` |

Entity references are stored as UUID fields rather than SwiftData object
relationships in this foundation. This keeps each model independently usable
by feature agents and avoids mandatory inverse-relationship changes while the
features are still undefined.

## Persistence Boundary

Each aggregate has a protocol that exposes focused async CRUD operations:
lookup by ID, list, save, and delete. SwiftData implementations receive a
`ModelContext`; the protocol surface has no SwiftData types. Store tests use an
in-memory `ModelContainer`.

## Testing and Verification

XCTest covers round-trip persistence for all four SwiftData stores and a
feature-state test double verifies that feature state depends on protocols.
The final verification runs `xcodebuild build` and `xcodebuild test` for an
iOS Simulator destination.

## Git Constraints

Work remains on `main`. `.worktrees/` is added to `.gitignore` and verified
with `git check-ignore`. All foundation files, this design, and the ignore rule
are committed together as one initial commit after successful build and test.

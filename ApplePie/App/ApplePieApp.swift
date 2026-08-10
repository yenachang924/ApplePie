import SwiftUI
import SwiftData

@main
struct ApplePieApp: App {
    private let modelContainer: ModelContainer

    init() {
        do {
            modelContainer = try ModelContainer(
                for: UserProfile.self,
                FriendCard.self,
                MapVisitEntry.self,
                Place.self,
                VisitRecord.self
            )
        } catch {
            fatalError("Unable to create the SwiftData model container: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .modelContainer(modelContainer)
    }
}

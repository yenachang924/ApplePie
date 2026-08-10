import SwiftUI
import SwiftData

struct RootView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var isProfilePresented = true
    @State private var isPeerExchangePresented = false
    @State private var shouldPresentPeerExchange = false
    @State private var peerCard = LocalProfileDraft.preview.peerCardPayload
    @State private var currentProfileID = UUID()

    var body: some View {
        PohangMapView(repository: SwiftDataMapVisitRepository(modelContext: modelContext))
            .sheet(isPresented: $isProfilePresented, onDismiss: presentQueuedPeerExchange) {
                ProfileSheetView { draft in
                    peerCard = draft.peerCardPayload
                    shouldPresentPeerExchange = true
                    isProfilePresented = false
                }
            }
            .sheet(isPresented: $isPeerExchangePresented) {
                PeerExchangeView(
                    localCard: peerCard,
                    friendCardRepository: SwiftDataFriendCardRepository(modelContext: modelContext),
                    ownerProfileID: currentProfileID
                )
            }
            .task {
                loadCurrentProfile()
            }
    }

    private func loadCurrentProfile() {
        let repository = SwiftDataUserProfileRepository(modelContext: modelContext)
        do {
            if let profile = try repository.fetchAll().first(where: \.isCurrentUser) {
                currentProfileID = profile.id
            } else {
                let profile = UserProfile(displayName: LocalProfileDraft.preview.name, isCurrentUser: true)
                try repository.save(profile)
                currentProfileID = profile.id
            }
        } catch {
            // The exchange view still works for this session; persistence reports its own save failure.
        }
    }

    private func presentQueuedPeerExchange() {
        guard shouldPresentPeerExchange else { return }
        shouldPresentPeerExchange = false
        isPeerExchangePresented = true
    }
}

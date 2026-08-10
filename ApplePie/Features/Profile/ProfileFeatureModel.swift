import Foundation
import Observation

@Observable
final class ProfileFeatureModel {
    private let repository: any UserProfileRepository
    private(set) var profile: UserProfile?

    init(repository: any UserProfileRepository) {
        self.repository = repository
    }

    func load(id: UUID) throws {
        profile = try repository.fetch(id: id)
    }
}

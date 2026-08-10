import Observation

@Observable
final class PlacesFeatureModel {
    private let repository: any PlaceRepository
    private(set) var places: [Place] = []

    init(repository: any PlaceRepository) {
        self.repository = repository
    }

    func load() throws {
        places = try repository.fetchAll()
    }
}

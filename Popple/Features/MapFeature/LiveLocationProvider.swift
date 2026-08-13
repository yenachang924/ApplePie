import CoreLocation
import Foundation

/// iOS 17+ Core Location adapter. It only requests When In Use permission.
@MainActor
final class LiveLocationProvider {
    var onStateChange: ((MapLocationState) -> Void)?

    private let manager = CLLocationManager()
    private var updatesTask: Task<Void, Never>?

    deinit {
        updatesTask?.cancel()
    }

    func requestWhenInUseAndStart() {
        onStateChange?(.requestingPermission)
        if manager.authorizationStatus == .notDetermined {
            manager.requestWhenInUseAuthorization()
        }
        startLiveUpdates()
    }

    private func startLiveUpdates() {
        updatesTask?.cancel()
        updatesTask = Task { [weak self] in
            do {
                for try await update in CLLocationUpdate.liveUpdates() {
                    guard let self else { return }

                    if manager.authorizationStatus == .denied || manager.authorizationStatus == .restricted {
                        self.onStateChange?(.denied)
                        return
                    }
                    if #available(iOS 18.0, *), update.locationUnavailable {
                        self.onStateChange?(.unavailable)
                        continue
                    }
                    if let location = update.location {
                        self.onStateChange?(
                            .authorized(
                                MapLocationSample(
                                    coordinate: MapCoordinate(
                                        latitude: location.coordinate.latitude,
                                        longitude: location.coordinate.longitude
                                    ),
                                    horizontalAccuracyMeters: location.horizontalAccuracy
                                )
                            )
                        )
                    }
                }
            } catch {
                self?.onStateChange?(.failed)
            }
        }
    }
}

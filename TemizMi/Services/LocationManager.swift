import Combine
import CoreLocation
import Foundation

/// Konum izni ve son bilinen konum.
@MainActor
final class LocationManager: NSObject, ObservableObject {
    @Published private(set) var status: CLAuthorizationStatus
    @Published private(set) var coordinate: Coordinate?

    private let manager: CLLocationManager
    private var permissionWaiters: [CheckedContinuation<Void, Never>] = []

    override init() {
        let manager = CLLocationManager()
        self.manager = manager
        status = manager.authorizationStatus
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyNearestTenMeters
        manager.distanceFilter = 15
        if isAuthorized { manager.startUpdatingLocation() }
    }

    var isAuthorized: Bool {
        status == .authorizedWhenInUse || status == .authorizedAlways
    }

    var canAskPermission: Bool { status == .notDetermined }

    /// Sistem izin penceresini açar ve kullanıcı cevap verene kadar bekler.
    func requestPermission() async {
        guard status == .notDetermined else { return }
        await withCheckedContinuation { continuation in
            permissionWaiters.append(continuation)
            manager.requestWhenInUseAuthorization()
        }
    }

    private func authorizationChanged(_ newStatus: CLAuthorizationStatus) {
        status = newStatus
        if isAuthorized { manager.startUpdatingLocation() }
        if newStatus != .notDetermined {
            let waiters = permissionWaiters
            permissionWaiters.removeAll()
            waiters.forEach { $0.resume() }
        }
    }
}

extension LocationManager: CLLocationManagerDelegate {
    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let newStatus = manager.authorizationStatus
        Task { @MainActor in self.authorizationChanged(newStatus) }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let last = locations.last else { return }
        let c = Coordinate(latitude: last.coordinate.latitude, longitude: last.coordinate.longitude)
        Task { @MainActor in self.coordinate = c }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {}
}

extension Coordinate {
    var cl: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}

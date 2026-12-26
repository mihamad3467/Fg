import Foundation
import CoreLocation

@MainActor
final class LocationService: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published var coordinate: CLLocationCoordinate2D = CLLocationCoordinate2D(latitude: 21.4225, longitude: 39.8262)
    @Published var cityNameAr: String = "مكة المكرمة"
    @Published var cityNameEn: String = "Makkah"
    @Published var authorizationStatus: CLAuthorizationStatus = .notDetermined
    @Published var isUsingRealLocation: Bool = false

    private let manager = CLLocationManager()
    private let geocoder = CLGeocoder()
    var onLocationUpdated: ((CLLocationCoordinate2D) -> Void)?

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
        authorizationStatus = manager.authorizationStatus
    }

    func requestPermissionAndLocate() {
        switch manager.authorizationStatus {
        case .notDetermined:
            manager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse, .authorizedAlways:
            manager.requestLocation()
        default:
            break
        }
    }

    func localizedCity(isArabic: Bool) -> String {
        isArabic ? cityNameAr : cityNameEn
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        Task { @MainActor in
            self.authorizationStatus = manager.authorizationStatus
            if manager.authorizationStatus == .authorizedWhenInUse || manager.authorizationStatus == .authorizedAlways {
                manager.requestLocation()
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let loc = locations.last else { return }
        Task { @MainActor in
            self.coordinate = loc.coordinate
            self.isUsingRealLocation = true
            self.reverseGeocode(loc)
            self.onLocationUpdated?(loc.coordinate)
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        // Keep last valid or default coordinate without crashing
    }

    private func reverseGeocode(_ location: CLLocation) {
        geocoder.reverseGeocodeLocation(location, preferredLocale: Locale(identifier: "ar")) { [weak self] marks, _ in
            guard let self, let city = marks?.first?.locality ?? marks?.first?.administrativeArea else { return }
            Task { @MainActor in self.cityNameAr = city }
        }
        geocoder.reverseGeocodeLocation(location, preferredLocale: Locale(identifier: "en")) { [weak self] marks, _ in
            guard let self, let city = marks?.first?.locality ?? marks?.first?.administrativeArea else { return }
            Task { @MainActor in self.cityNameEn = city }
        }
    }
}

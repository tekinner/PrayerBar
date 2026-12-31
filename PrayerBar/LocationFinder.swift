import CoreLocation
import PrayerCore

enum LocationError: Error {
    case notFound, denied, unavailable

    func message(in language: Language) -> String {
        switch self {
        case .notFound:
            language.text("Yer bulunamadı. Şehir ve ülke adını birlikte deneyin.",
                          "No match found. Try the city and country together.")
        case .denied:
            language.text("Konum izni kapalı. Sistem Ayarları > Gizlilik ve Güvenlik > Konum Servisleri'nden açın veya şehrinizi arayın.",
                          "Location access is off. Turn it on in System Settings > Privacy & Security > Location Services, or search for your city.")
        case .unavailable:
            language.text("Konuma ulaşılamadı. İnternet bağlantınızı kontrol edip yeniden deneyin.",
                          "Couldn't get the location. Check your internet connection and try again.")
        }
    }
}

/// Finds places by name or from the Mac's position, using Apple's location services.
@MainActor
final class LocationFinder: NSObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    private let geocoder = CLGeocoder()
    private var pending: CheckedContinuation<CLLocation, Error>?

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
    }

    func search(_ text: String, language: Language) async throws -> [Location] {
        do {
            let placemarks = try await geocoder.geocodeAddressString(text, in: nil, preferredLocale: language.locale)
            let locations = placemarks.compactMap(Self.location)
            if locations.isEmpty { throw LocationError.notFound }
            return locations
        } catch {
            throw Self.friendly(error)
        }
    }

    func current(language: Language) async throws -> Location {
        guard pending == nil else { throw LocationError.unavailable }
        do {
            let position = try await withCheckedThrowingContinuation { continuation in
                pending = continuation
                requestPosition()
            }
            let placemarks = try await geocoder.reverseGeocodeLocation(position, preferredLocale: language.locale)
            guard let location = placemarks.compactMap(Self.location).first else { throw LocationError.unavailable }
            return location
        } catch {
            throw Self.friendly(error)
        }
    }

    private func requestPosition() {
        guard pending != nil else { return }
        switch manager.authorizationStatus {
        case .notDetermined: manager.requestWhenInUseAuthorization()
        case .denied, .restricted: finish(.failure(LocationError.denied))
        default: manager.requestLocation()
        }
    }

    private func finish(_ result: Result<CLLocation, Error>) {
        pending?.resume(with: result)
        pending = nil
    }

    private static func location(_ placemark: CLPlacemark) -> Location? {
        guard let coordinate = placemark.location?.coordinate, let timeZone = placemark.timeZone else { return nil }
        let place = placemark.locality ?? placemark.administrativeArea ?? placemark.name
        // The region tells apart cities that share a name, such as Portland in Oregon and in Maine.
        var parts: [String] = []
        for part in [place, placemark.administrativeArea, placemark.country].compactMap({ $0 })
        where !parts.contains(part) {
            parts.append(part)
        }
        return Location(name: parts.joined(separator: ", "), latitude: coordinate.latitude,
                        longitude: coordinate.longitude, timeZone: timeZone, countryCode: placemark.isoCountryCode)
    }

    private static func friendly(_ error: Error) -> LocationError {
        if let error = error as? LocationError { return error }
        switch (error as? CLError)?.code {
        case .geocodeFoundNoResult, .geocodeFoundPartialResult: return .notFound
        case .denied: return .denied
        default: return .unavailable
        }
    }

    // MARK: - CLLocationManagerDelegate

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        Task { @MainActor in
            // Also called at launch and while the permission prompt is still open.
            if self.manager.authorizationStatus != .notDetermined { requestPosition() }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        Task { @MainActor in finish(.success(location)) }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in finish(.failure(error)) }
    }
}

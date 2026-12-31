import Adhan
import Foundation

/// Calculates prayer times with no network or account. The default method follows Diyanet's published timetable.
/// How the constants were found, and how close the results are: docs/Calculation.md.
public struct PrayerCalculator: Sendable {
    public let location: Location
    public let method: PrayerMethod
    private let calendar: Calendar

    public init(location: Location, method: PrayerMethod = .diyanet) {
        self.location = location
        self.method = method
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = location.timeZone
        self.calendar = calendar
    }

    /// Times for the location's calendar day containing `date`. Nil near the poles, when the sun doesn't rise or set.
    public func day(containing date: Date) -> PrayerDay? {
        var parameters = method.parameters
        if method == .diyanet {
            parameters.ishaAngle = ishaAngle
            // The high-latitude limit is applied below, so keep Adhan's own as loose as possible.
            parameters.highLatitudeRule = .middleOfTheNight
        } else if method == .ummAlQura, isRamadan(date) {
            // Isha is 120 minutes after Maghrib in Ramadan instead of 90.
            parameters.adjustments.isha = 30
        }

        guard let times = PrayerTimes(
            coordinates: Coordinates(latitude: location.latitude, longitude: location.longitude),
            date: calendar.dateComponents([.year, .month, .day], from: date),
            calculationParameters: parameters
        ) else { return nil }

        var fajr = times.fajr
        var isha = times.isha
        var isEstimated = false
        if method == .diyanet, let limit = nightLimit {
            // Diyanet's sunrise and Maghrib include a 7 minute margin; the night runs between the real ones.
            let margin: TimeInterval = 7 * 60
            let sunrise = times.sunrise + margin
            let sunset = times.maghrib - margin
            let night = 24 * 3600 - sunset.timeIntervalSince(sunrise)
            let earliestFajr = roundedToMinute(sunrise - limit.fajr * night)
            let latestIsha = roundedToMinute(sunset + limit.isha * night)
            isEstimated = fajr < earliestFajr || isha > latestIsha
            fajr = max(fajr, earliestFajr)
            isha = min(isha, latestIsha)
        }

        return PrayerDay(events: [
            PrayerEvent(prayer: .fajr, date: fajr),
            PrayerEvent(prayer: .sunrise, date: times.sunrise),
            PrayerEvent(prayer: .dhuhr, date: times.dhuhr),
            PrayerEvent(prayer: .asr, date: times.asr),
            PrayerEvent(prayer: .maghrib, date: times.maghrib),
            PrayerEvent(prayer: .isha, date: isha),
        ], isEstimated: isEstimated)
    }

    /// The next prayer after `now`. Starts from yesterday because Isha can fall after midnight.
    public func next(after now: Date) -> PrayerEvent? {
        events(from: now, days: -1...1).first { $0.prayer.isPrayer && $0.date > now }
    }

    /// One reminder `minutes` before each prayer's time ends, for the coming `days`.
    /// Leaves out any that would come before the prayer's own time has started.
    public func reminders(minutesBefore minutes: Int, after now: Date, days: Int = 7) -> [Reminder] {
        let events = events(from: now, days: -1...(days + 1))
        let limit = now + Double(days) * 24 * 3600
        return zip(events, events.dropFirst()).compactMap { event, following in
            // A longer gap means days without times near the poles.
            guard event.prayer.isPrayer, following.date.timeIntervalSince(event.date) < 24 * 3600 else { return nil }
            let date = following.date - Double(minutes) * 60
            guard date >= event.date, date > now, date <= limit else { return nil }
            return Reminder(prayer: event.prayer, date: date, end: following.date, minutes: minutes)
        }
    }

    private func events(from now: Date, days: ClosedRange<Int>) -> [PrayerEvent] {
        days
            .compactMap { calendar.date(byAdding: .day, value: $0, to: now).flatMap(day(containing:)) }
            .flatMap(\.events)
            .sorted { $0.date < $1.date }
    }

    private func isRamadan(_ date: Date) -> Bool {
        var hijri = Calendar(identifier: .islamicUmmAlQura)
        hijri.timeZone = location.timeZone
        return hijri.component(.month, from: date) == 9
    }

    // MARK: - Diyanet's regional rules

    /// Countries reaching north of 45° where the published timetable uses 16° for Isha throughout.
    private static let earlyIshaCountries: Set = [
        "BA", "CA", "FR", "HR", "IT", "KZ", "MD", "MN", "RO", "RS", "RU", "UA", "US",
    ]

    private var ishaAngle: Double {
        let isEarly = location.latitude > 45 || Self.earlyIshaCountries.contains(location.countryCode ?? "")
        return isEarly ? 16 : 17
    }

    /// The largest share of the night that Fajr and Isha may take up, or nil where twilight is always used.
    /// Diyanet doesn't publish this rule. These shares are fitted to its timetable.
    private var nightLimit: (fajr: Double, isha: Double)? {
        guard location.latitude >= 44.3 else { return nil }
        // The limit tightens going north, then levels off at about 49°.
        let progress = min(max((location.latitude - 45) / 4, 0), 1)
        return (fajr: 0.257 - 0.045 * progress, isha: 0.227 - 0.036 * progress)
    }

    private func roundedToMinute(_ date: Date) -> Date {
        Date(timeIntervalSince1970: (date.timeIntervalSince1970 / 60).rounded() * 60)
    }
}

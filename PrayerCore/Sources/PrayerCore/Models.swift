import Foundation

/// The place prayer times are calculated for.
public struct Location: Codable, Hashable, Sendable {
    public let name: String
    public let latitude: Double
    public let longitude: Double
    public let timeZone: TimeZone
    /// ISO 3166 code, such as "TR".
    public let countryCode: String?

    public init(name: String, latitude: Double, longitude: Double, timeZone: TimeZone, countryCode: String?) {
        self.name = name
        self.latitude = latitude
        self.longitude = longitude
        self.timeZone = timeZone
        self.countryCode = countryCode
    }
}

public enum Prayer: String, CaseIterable, Sendable {
    case fajr, sunrise, dhuhr, asr, maghrib, isha

    /// Sunrise is listed for reference, but it isn't a prayer to count down to.
    public var isPrayer: Bool { self != .sunrise }
}

public struct PrayerEvent: Equatable, Identifiable, Sendable {
    public let prayer: Prayer
    public let date: Date
    public var id: Prayer { prayer }
}

/// How close the next prayer is, shown as a color in the menu bar.
public enum Urgency: Equatable, Sendable {
    case normal, soon, imminent

    /// Counts minutes as the countdown does, rounded up, so the color and the text change together.
    public init(from now: Date, to date: Date) {
        switch (date.timeIntervalSince(now) / 60).rounded(.up) {
        case ...15: self = .imminent
        case ...45: self = .soon
        default: self = .normal
        }
    }
}

public struct PrayerDay: Equatable, Sendable {
    public let events: [PrayerEvent]
    /// True when Fajr or Isha comes from the approximate high-latitude rule.
    public let isEstimated: Bool
}

/// A notification before a prayer's time ends. Each time ends when the next one starts, so Fajr ends at sunrise.
public struct Reminder: Equatable, Sendable {
    public let prayer: Prayer
    public let date: Date
    public let end: Date
    public let minutes: Int
}

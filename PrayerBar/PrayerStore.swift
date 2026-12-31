import AppKit
import Observation
import PrayerCore

enum TitleStyle: String, CaseIterable, Identifiable {
    case time, countdown

    var id: Self { self }

    func label(in language: Language) -> String {
        switch self {
        case .time: language.text("Saat (İkindi 15:01)", "Time (Asr 3:01 PM)")
        case .countdown: language.text("Kalan süre (İkindi 1 sa 12 dk)", "Countdown (Asr in 1h 12m)")
        }
    }
}

/// Owns the app's state: the clock, the chosen location and the user's settings.
@MainActor
@Observable
final class PrayerStore {
    private(set) var now = Date()
    private(set) var today: PrayerDay?
    private(set) var next: PrayerEvent?
    /// True when a reminder is on but macOS isn't allowed to show it.
    private(set) var notificationsAreOff = false

    var location: Location? {
        didSet {
            defaults.set(try? JSONEncoder().encode(location), forKey: Key.location)
            update()
            reschedule()
        }
    }
    var language: Language {
        didSet {
            defaults.set(language.rawValue, forKey: Key.language)
            reschedule()
        }
    }
    var titleStyle: TitleStyle {
        didSet { defaults.set(titleStyle.rawValue, forKey: Key.titleStyle) }
    }

    var method: PrayerMethod {
        didSet {
            defaults.set(method.rawValue, forKey: Key.method)
            update()
            reschedule()
        }
    }
    /// Minutes before a prayer's time ends to show a warning, or 0 for none.
    var warningMinutes: Int {
        didSet {
            defaults.set(warningMinutes, forKey: Key.warningMinutes)
            reschedule()
        }
    }

    static let warningChoices = [0, 5, 10, 15, 20, 30, 45, 60]

    private enum Key {
        static let method = "method"
        static let warningMinutes = "warningMinutes"
        static let location = "location"
        static let language = "language"
        static let titleStyle = "titleStyle"
    }

    @ObservationIgnored private let defaults = UserDefaults.standard
    @ObservationIgnored private var scheduledDay: Date?
    @ObservationIgnored private let notifier = Notifier()

    init() {
        location = defaults.data(forKey: Key.location).flatMap { try? JSONDecoder().decode(Location.self, from: $0) }
        language = defaults.string(forKey: Key.language).flatMap(Language.init) ?? .preferred()
        titleStyle = defaults.string(forKey: Key.titleStyle).flatMap(TitleStyle.init) ?? .time
        method = defaults.string(forKey: Key.method).flatMap(PrayerMethod.init) ?? .diyanet
        warningMinutes = defaults.integer(forKey: Key.warningMinutes)
        update()
        startClock()
    }

    /// The menu bar text, or nil to show the icon.
    var title: String? {
        guard let next else { return nil }
        switch titleStyle {
        case .time: return "\(language.name(of: next.prayer)) \(time(of: next))"
        case .countdown: return language.countdown(to: next, from: now)
        }
    }

    var urgency: Urgency {
        next.map { Urgency(from: now, to: $0.date) } ?? .normal
    }

    /// The time on the chosen location's clock, which may not be the Mac's.
    func time(of event: PrayerEvent) -> String {
        language.time(event.date, in: location?.timeZone ?? .current)
    }

    private func update() {
        now = Date()
        let calculator = location.map { PrayerCalculator(location: $0, method: method) }
        today = calculator?.day(containing: now)
        next = calculator?.next(after: now)
        if scheduledDay != Calendar.current.startOfDay(for: now) { reschedule() }
    }

    /// Plans the coming week's reminders.
    private func reschedule() {
        scheduledDay = Calendar.current.startOfDay(for: now)
        let reminders = location.map {
            warningMinutes > 0
                ? PrayerCalculator(location: $0, method: method).reminders(minutesBefore: warningMinutes, after: now)
                : []
        }
        notifier.schedule(reminders ?? [], language: language, timeZone: location?.timeZone ?? .current)
    }

    /// Asks to show notifications if a reminder is on. Schedules again because macOS ignores requests made before it is allowed.
    func checkNotifications() async {
        guard warningMinutes > 0 else {
            notificationsAreOff = false
            return
        }
        notificationsAreOff = !(await notifier.requestPermission())
        if !notificationsAreOff { reschedule() }
    }

    private func startClock() {
        Task { [weak self] in
            while let self {
                self.update()
                // Wake just after each minute starts, so the text changes with the system clock.
                let seconds = 60 - Date().timeIntervalSince1970.truncatingRemainder(dividingBy: 60)
                try? await Task.sleep(for: .seconds(seconds + 0.05))
            }
        }
        // Sleep can stretch the wait above, so also update as soon as the Mac wakes.
        Task { [weak self] in
            for await _ in NSWorkspace.shared.notificationCenter.notifications(named: NSWorkspace.didWakeNotification) {
                self?.update()
            }
        }
    }
}

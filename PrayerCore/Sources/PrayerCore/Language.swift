import Foundation

/// The app's two languages, and every piece of text that depends on them.
public enum Language: String, CaseIterable, Identifiable, Sendable {
    case turkish = "tr", english = "en"

    public var id: Self { self }

    /// Turkish if that is the first of the user's preferred languages, otherwise English.
    public static func preferred(from languages: [String] = Locale.preferredLanguages) -> Language {
        languages.first?.hasPrefix("tr") == true ? .turkish : .english
    }

    /// Each language's own name, so it can be found whichever one is showing.
    public var name: String { self == .turkish ? "Türkçe" : "English" }

    public func text(_ turkish: String, _ english: String) -> String {
        self == .turkish ? turkish : english
    }

    /// English keeps the Mac's 12 or 24 hour setting. Turkish always uses 24 hours, as Diyanet does.
    public var locale: Locale {
        var components = Locale.Components(locale: .current)
        components.languageComponents = Locale.Language.Components(identifier: rawValue)
        if self == .turkish { components.hourCycle = .zeroToTwentyThree }
        return Locale(components: components)
    }

    public func name(of prayer: Prayer) -> String {
        switch prayer {
        case .fajr: text("İmsak", "Fajr")
        case .sunrise: text("Güneş", "Sunrise")
        case .dhuhr: text("Öğle", "Dhuhr")
        case .asr: text("İkindi", "Asr")
        case .maghrib: text("Akşam", "Maghrib")
        case .isha: text("Yatsı", "Isha")
        }
    }

    public func time(_ date: Date, in timeZone: TimeZone) -> String {
        var style = Date.FormatStyle(date: .omitted, time: .shortened, locale: locale)
        style.timeZone = timeZone
        return date.formatted(style)
    }

    /// "Asr in 1h 12m" or "İkindi 1 sa 12 dk", rounded up so it never reads zero before the prayer starts.
    public func countdown(to event: PrayerEvent, from now: Date) -> String {
        let total = max(0, Int((event.date.timeIntervalSince(now) / 60).rounded(.up)))
        let (hours, minutes) = total.quotientAndRemainder(dividingBy: 60)
        var parts: [String] = []
        if hours > 0 { parts.append(text("\(hours) sa", "\(hours)h")) }
        if minutes > 0 || hours == 0 { parts.append(text("\(minutes) dk", "\(minutes)m")) }
        return name(of: event.prayer) + text(" ", " in ") + parts.joined(separator: " ")
    }

    /// "İkindi vaktinin çıkmasına 15 dakika kaldı" or "15 minutes left for Asr".
    public func reminderTitle(_ reminder: Reminder) -> String {
        // The list calls the first time İmsak, when fasting starts, but the prayer itself is Sabah.
        let turkishName = reminder.prayer == .fajr ? "Sabah" : name(of: reminder.prayer)
        return text("\(turkishName) vaktinin çıkmasına \(reminder.minutes) dakika kaldı",
                    "\(reminder.minutes) minutes left for \(name(of: reminder.prayer))")
    }

    /// The end time stays correct even if a sleeping Mac shows the reminder late.
    public func reminderBody(_ reminder: Reminder, in timeZone: TimeZone) -> String {
        text("Vakit \(time(reminder.end, in: timeZone)) itibarıyla çıkıyor.",
             "Its time ends at \(time(reminder.end, in: timeZone)).")
    }

    /// "21 Recep 1448" or "21 Rajab 1448".
    public func hijriDate(_ date: Date, in timeZone: TimeZone) -> String {
        var calendar = Calendar(identifier: .islamicUmmAlQura)
        calendar.timeZone = timeZone
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        let months = self == .turkish
            ? ["Muharrem", "Safer", "Rebiulevvel", "Rebiulahir", "Cemaziyelevvel", "Cemaziyelahir",
               "Recep", "Şaban", "Ramazan", "Şevval", "Zilkade", "Zilhicce"]
            : ["Muharram", "Safar", "Rabi al-Awwal", "Rabi al-Thani", "Jumada al-Ula", "Jumada al-Akhirah",
               "Rajab", "Shaban", "Ramadan", "Shawwal", "Dhu al-Qadah", "Dhu al-Hijjah"]
        return "\(parts.day!) \(months[parts.month! - 1]) \(parts.year!)"
    }
}

import Adhan

/// The published rules a timetable follows. Each one is a set of sun angles and margins, so none needs a server.
public enum PrayerMethod: String, CaseIterable, Identifiable, Sendable {
    case diyanet, northAmerica, muslimWorldLeague, egyptian, karachi, ummAlQura, dubai, kuwait, qatar, singapore

    public var id: Self { self }

    public func name(in language: Language) -> String {
        switch self {
        case .diyanet: language.text("Diyanet", "Diyanet (Turkey)")
        case .northAmerica: language.text("Kuzey Amerika (ISNA)", "North America (ISNA)")
        case .muslimWorldLeague: language.text("Dünya İslam Birliği (MWL)", "Muslim World League")
        case .egyptian: language.text("Mısır", "Egypt")
        case .karachi: language.text("Karaçi İslami İlimler Üniversitesi", "University of Islamic Sciences, Karachi")
        case .ummAlQura: language.text("Ümmü'l-Kura (Mekke)", "Umm al-Qura (Makkah)")
        case .dubai: language.text("Birleşik Arap Emirlikleri", "United Arab Emirates")
        case .kuwait: language.text("Kuveyt", "Kuwait")
        case .qatar: language.text("Katar", "Qatar")
        case .singapore: language.text("Singapur ve Endonezya", "Singapore and Indonesia")
        }
    }

    var parameters: CalculationParameters {
        switch self {
        case .diyanet: CalculationMethod.turkey.params
        case .northAmerica: CalculationMethod.northAmerica.params
        case .muslimWorldLeague: CalculationMethod.muslimWorldLeague.params
        case .egyptian: CalculationMethod.egyptian.params
        case .karachi: CalculationMethod.karachi.params
        case .ummAlQura: CalculationMethod.ummAlQura.params
        case .dubai: CalculationMethod.dubai.params
        case .kuwait: CalculationMethod.kuwait.params
        case .qatar: CalculationMethod.qatar.params
        case .singapore: CalculationMethod.singapore.params
        }
    }
}

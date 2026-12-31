import Adhan

/// The published rules a timetable follows. Each one is a set of sun angles and margins, so none needs a server.
public enum PrayerMethod: String, CaseIterable, Identifiable, Sendable {
    case diyanet, northAmerica, muslimWorldLeague, egyptian, karachi, ummAlQura, dubai, kuwait, qatar, singapore,
         moonsighting, france, tehran, jafari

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
        case .moonsighting: language.text("Moonsighting Committee", "Moonsighting Committee")
        case .france: language.text("Fransa (UOIF, 12°)", "France (UOIF, 12°)")
        case .tehran: language.text("Tahran Üniversitesi", "University of Tehran")
        case .jafari: language.text("Caferi (Kum)", "Jafari (Qom)")
        }
    }

    var parameters: CalculationParameters {
        switch self {
        case .diyanet: return CalculationMethod.turkey.params
        case .northAmerica: return CalculationMethod.northAmerica.params
        case .muslimWorldLeague: return CalculationMethod.muslimWorldLeague.params
        case .egyptian: return CalculationMethod.egyptian.params
        case .karachi: return CalculationMethod.karachi.params
        case .ummAlQura: return CalculationMethod.ummAlQura.params
        case .dubai: return CalculationMethod.dubai.params
        case .kuwait: return CalculationMethod.kuwait.params
        case .qatar: return CalculationMethod.qatar.params
        case .singapore: return CalculationMethod.singapore.params
        case .moonsighting: return CalculationMethod.moonsightingCommittee.params
        case .tehran: return CalculationMethod.tehran.params
        case .france:
            var parameters = CalculationMethod.other.params
            parameters.fajrAngle = 12
            parameters.ishaAngle = 12
            return parameters
        case .jafari:
            var parameters = CalculationMethod.other.params
            parameters.fajrAngle = 16
            parameters.maghribAngle = 4
            parameters.ishaAngle = 14
            return parameters
        }
    }
}

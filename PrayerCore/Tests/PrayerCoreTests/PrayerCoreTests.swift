import Foundation
import XCTest
@testable import PrayerCore

private func location(_ latitude: Double, _ longitude: Double, _ zone: String, _ country: String) -> Location {
    Location(name: "", latitude: latitude, longitude: longitude, timeZone: TimeZone(identifier: zone)!,
             countryCode: country)
}

private let newYork = location(40.7128, -74.006, "America/New_York", "US")

private func at(_ iso: String) -> Date { ISO8601DateFormatter().date(from: iso)! }

/// Compares the calculation with times published on namazvakitleri.diyanet.gov.tr, saved 30 Dec 2026.
final class OfficialTimesTests: XCTestCase {
    private struct City: Decodable {
        struct Day: Decodable { let date: String, hijri: String, times: [String] }
        let city: String, country: String, latitude: Double, longitude: Double, timeZone: String, days: [Day]
    }

    private func cities() throws -> [City] {
        let url = try XCTUnwrap(Bundle.module.url(forResource: "official-times", withExtension: "json"))
        return try JSONDecoder().decode([City].self, from: Data(contentsOf: url))
    }

    func testTimesStayCloseToDiyanet() throws {
        for city in try cities() {
            let place = location(city.latitude, city.longitude, city.timeZone, city.country)
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = place.timeZone
            for day in city.days {
                let date = day.date.split(separator: "-").compactMap { Int($0) }
                let noon = calendar.date(from: DateComponents(year: date[0], month: date[1], day: date[2], hour: 12))!
                let result = try XCTUnwrap(PrayerCalculator(location: place).day(containing: noon))
                XCTAssertEqual(result.events.map(\.date), result.events.map(\.date).sorted())

                for (event, official) in zip(result.events, day.times) {
                    let clock = official.split(separator: ":").compactMap { Int($0) }
                    let parts = calendar.dateComponents([.hour, .minute], from: event.date)
                    var error = (parts.hour! * 60 + parts.minute!) - (clock[0] * 60 + clock[1])
                    if error > 720 { error -= 1440 } else if error < -720 { error += 1440 }

                    let isTwilight = event.prayer == .fajr || event.prayer == .isha
                    let isFarNorth = city.latitude > 59
                    // North of 44° Diyanet's summer rule for Fajr and Isha is only approximated.
                    let allowed = isTwilight && city.latitude > 44 ? 20 : isFarNorth && event.prayer == .sunrise ? 10 : 4
                    XCTAssertLessThanOrEqual(abs(error), allowed, "\(city.city) \(day.date) \(event.prayer)")
                }
            }
        }
    }

    func testHijriDateMatchesDiyanet() throws {
        let city = try XCTUnwrap(cities().first)
        let zone = TimeZone(identifier: city.timeZone)!
        for day in city.days {
            let noon = at("\(day.date)T12:00:00+03:00")
            XCTAssertEqual(Language.turkish.hijriDate(noon, in: zone), day.hijri, day.date)
        }
    }
}

final class PrayerCalculatorTests: XCTestCase {
    private let calculator = PrayerCalculator(location: newYork)

    func testNextSkipsSunrise() {
        XCTAssertEqual(calculator.next(after: at("2026-12-30T07:00:00-05:00"))?.prayer, .dhuhr)
    }

    func testAfterIshaIsTomorrowsFajr() throws {
        let next = try XCTUnwrap(calculator.next(after: at("2026-12-31T22:00:00-05:00")))
        XCTAssertEqual(next.prayer, .fajr)
        XCTAssertGreaterThan(next.date, at("2027-01-01T05:00:00-05:00"))
        XCTAssertLessThan(next.date, at("2027-01-01T06:30:00-05:00"))
    }

    func testIshaAfterMidnightIsStillNext() {
        // Anchorage's published Isha on 21 June 2027 is 00:30.
        let anchorage = PrayerCalculator(location: location(61.2181, -149.9003, "America/Anchorage", "US"))
        XCTAssertEqual(anchorage.next(after: at("2027-06-22T00:05:00-08:00"))?.prayer, .isha)
    }

    func testUsesTheLocationsDayNotTheMacs() throws {
        let sydney = PrayerCalculator(location: location(-33.8688, 151.2093, "Australia/Sydney", "AU"))
        let day = try XCTUnwrap(sydney.day(containing: at("2026-12-30T20:00:00Z")))
        XCTAssertGreaterThan(day.events[0].date, at("2026-12-31T00:00:00+11:00"))
        XCTAssertLessThan(day.events[5].date, at("2027-01-01T00:00:00+11:00"))
    }

    func testRemindersComeBeforeEachPrayerEnds() throws {
        let start = at("2026-12-30T00:30:00-05:00")
        let reminders = calculator.reminders(minutesBefore: 15, after: start, days: 1)
        let today = try XCTUnwrap(calculator.day(containing: start)).events.map(\.date)
        // Isha from the day before comes first. Nothing ends at Dhuhr.
        XCTAssertEqual(reminders.map(\.prayer), [.isha, .fajr, .dhuhr, .asr, .maghrib])
        XCTAssertEqual(reminders.map(\.end), [today[0], today[1], today[3], today[4], today[5]])
        for reminder in reminders { XCTAssertEqual(reminder.end.timeIntervalSince(reminder.date), 15 * 60) }
    }

    func testReminderBeforeThePrayerStartsIsSkipped() throws {
        let start = at("2026-12-30T00:30:00-05:00")
        let today = try XCTUnwrap(calculator.day(containing: start)).events.map(\.date)
        let maghribMinutes = Int(today[5].timeIntervalSince(today[4]) / 60)
        func prayers(_ minutes: Int) -> [Prayer] {
            calculator.reminders(minutesBefore: minutes, after: start, days: 1).map(\.prayer)
        }
        XCTAssertTrue(prayers(maghribMinutes).contains(.maghrib))
        XCTAssertFalse(prayers(maghribMinutes + 1).contains(.maghrib))
    }

    func testRemindersStayUnderTheSystemLimit() {
        let now = at("2026-12-30T12:00:00-05:00")
        for minutes in [5, 60] {
            let reminders = calculator.reminders(minutesBefore: minutes, after: now)
            XCTAssertGreaterThanOrEqual(reminders.count, 28)
            XCTAssertLessThan(reminders.count, 64)
            XCTAssertTrue(reminders.allSatisfy { $0.date > now && $0.date <= now + 7 * 24 * 3600 })
        }
    }

    func testEveryMethodGivesOrderedTimes() throws {
        for method in PrayerMethod.allCases {
            for date in ["2026-12-30T12:00:00-05:00", "2027-06-21T12:00:00-04:00"] {
                let day = try XCTUnwrap(PrayerCalculator(location: newYork, method: method).day(containing: at(date)))
                XCTAssertEqual(day.events.map(\.date), day.events.map(\.date).sorted(), "\(method) \(date)")
            }
        }
    }

    func testSmallerAnglesShortenTheNight() throws {
        func day(_ method: PrayerMethod) throws -> PrayerDay {
            try XCTUnwrap(PrayerCalculator(location: newYork, method: method)
                .day(containing: at("2026-12-30T12:00:00-05:00")))
        }
        let league = try day(.muslimWorldLeague), isna = try day(.northAmerica)
        XCTAssertLessThan(league.events[0].date, isna.events[0].date)
        XCTAssertGreaterThan(league.events[5].date, isna.events[5].date)
    }

    func testUmmAlQuraIshaIsLaterInRamadan() throws {
        let makkah = PrayerCalculator(location: location(21.4225, 39.8262, "Asia/Riyadh", "SA"), method: .ummAlQura)
        func minutes(_ date: String) throws -> Double {
            let day = try XCTUnwrap(makkah.day(containing: at(date)))
            return day.events[5].date.timeIntervalSince(day.events[4].date) / 60
        }
        XCTAssertEqual(try minutes("2027-02-20T12:00:00+03:00"), 120, accuracy: 1)
        XCTAssertEqual(try minutes("2027-04-20T12:00:00+03:00"), 90, accuracy: 1)
    }

    func testMidnightSunHasNoTimes() {
        let tromso = PrayerCalculator(location: location(69.6492, 18.9553, "Europe/Oslo", "NO"))
        XCTAssertNil(tromso.day(containing: at("2027-06-21T12:00:00+02:00")))
        XCTAssertNil(tromso.next(after: at("2027-06-21T12:00:00+02:00")))
    }
}

final class UrgencyTests: XCTestCase {
    func testChangesAt45And15Minutes() {
        let now = Date(timeIntervalSince1970: 0)
        func urgency(_ minutes: Double) -> Urgency { Urgency(from: now, to: now + minutes * 60) }
        XCTAssertEqual(urgency(45.1), .normal)
        XCTAssertEqual(urgency(45), .soon)
        XCTAssertEqual(urgency(15.1), .soon)
        XCTAssertEqual(urgency(15), .imminent)
        XCTAssertEqual(urgency(0.1), .imminent)
    }
}

final class LanguageTests: XCTestCase {
    func testPreferredLanguage() {
        XCTAssertEqual(Language.preferred(from: ["tr-TR", "en-US"]), .turkish)
        XCTAssertEqual(Language.preferred(from: ["de-DE", "tr-TR"]), .english)
        XCTAssertEqual(Language.preferred(from: []), .english)
    }

    func testCountdownRoundsUp() {
        let now = Date(timeIntervalSince1970: 0)
        func asr(_ seconds: TimeInterval) -> PrayerEvent { PrayerEvent(prayer: .asr, date: now + seconds) }
        XCTAssertEqual(Language.english.countdown(to: asr(1), from: now), "Asr in 1m")
        XCTAssertEqual(Language.english.countdown(to: asr(3600), from: now), "Asr in 1h")
        XCTAssertEqual(Language.english.countdown(to: asr(4320), from: now), "Asr in 1h 12m")
        XCTAssertEqual(Language.turkish.countdown(to: asr(4320), from: now), "İkindi 1 sa 12 dk")
    }

    func testReminderText() {
        let end = at("2026-12-30T16:42:00-05:00")
        func reminder(_ prayer: Prayer) -> Reminder {
            Reminder(prayer: prayer, date: end - 15 * 60, end: end, minutes: 15)
        }
        XCTAssertEqual(Language.turkish.reminderTitle(reminder(.fajr)), "Sabah vaktinin çıkmasına 15 dakika kaldı")
        XCTAssertEqual(Language.turkish.reminderTitle(reminder(.asr)), "İkindi vaktinin çıkmasına 15 dakika kaldı")
        XCTAssertEqual(Language.english.reminderTitle(reminder(.asr)), "15 minutes left for Asr")
        XCTAssertEqual(Language.turkish.reminderBody(reminder(.asr), in: newYork.timeZone),
                       "Vakit 16:42 itibarıyla çıkıyor.")
    }

    func testTurkishUses24Hours() {
        XCTAssertEqual(Language.turkish.time(at("2026-12-30T15:01:00-05:00"), in: newYork.timeZone), "15:01")
    }
}

import AppKit
import PrayerCore
import SwiftUI

struct MenuView: View {
    let store: PrayerStore
    @Environment(\.openSettings) private var openSettings

    private var language: Language { store.language }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let location = store.location {
                header(location)
                Divider()
                if let today = store.today {
                    times(today)
                } else {
                    note(language.text("Güneş bugün burada doğmuyor veya batmıyor; vakitler hesaplanamıyor.",
                                       "The sun doesn't rise or set here today, so times can't be calculated."))
                }
            } else {
                note(language.text("Başlamak için Ayarlar'dan konumunuzu seçin.",
                                   "Choose your location in Settings to start."))
            }
            Divider()
            footer
        }
        .padding(14)
        .frame(width: 270)
    }

    private func header(_ location: Location) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(location.name).font(.headline)
            Text(language.hijriDate(store.now, in: location.timeZone))
                .font(.caption)
                .foregroundStyle(.secondary)
            if let next = store.next {
                Text(language.countdown(to: next, from: store.now))
                    .font(.callout)
                    .monospacedDigit()
                    .padding(.top, 4)
            }
        }
    }

    @ViewBuilder
    private func times(_ day: PrayerDay) -> some View {
        VStack(spacing: 6) {
            ForEach(day.events, content: row)
        }
        if day.isEstimated {
            note(language.text("Bu enlemde yazın İmsak ve Yatsı yaklaşıktır; Diyanet takviminden 20 dakikaya kadar sapabilir.",
                               "At this latitude, summer Fajr and Isha are approximate and can be up to 20 minutes off Diyanet's timetable."))
        }
    }

    private func row(_ event: PrayerEvent) -> some View {
        let isNext = event == store.next
        return HStack {
            Text(language.name(of: event.prayer))
            Spacer()
            Text(store.time(of: event)).monospacedDigit()
        }
        .fontWeight(isNext ? .semibold : .regular)
        .foregroundStyle(event.prayer.isPrayer && event.date > store.now ? .primary : .secondary)
        .accessibilityElement(children: .combine)
        .accessibilityHint(isNext ? language.text("Sıradaki vakit", "Next prayer") : "")
    }

    private func note(_ text: String) -> some View {
        Text(text)
            .font(.caption)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var footer: some View {
        HStack {
            Button(language.text("Ayarlar…", "Settings…")) {
                // A menu bar app is never frontmost, so bring it forward or the window opens behind.
                NSApp.activate(ignoringOtherApps: true)
                openSettings()
            }
            Spacer()
            Button(language.text("Çık", "Quit")) { NSApp.terminate(nil) }
        }
        .controlSize(.small)
    }
}

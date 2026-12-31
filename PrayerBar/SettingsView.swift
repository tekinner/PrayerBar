import PrayerCore
import ServiceManagement
import SwiftUI

struct SettingsView: View {
    @Bindable var store: PrayerStore

    @State private var finder = LocationFinder()
    @State private var query = ""
    @State private var results: [Location] = []
    @State private var isBusy = false
    @State private var locationError: LocationError?
    @State private var loginError: String?
    @State private var opensAtLogin = SMAppService.mainApp.status == .enabled

    private var language: Language { store.language }

    var body: some View {
        Form {
            Section(language.text("Konum", "Location")) {
                if let location = store.location {
                    LabeledContent(language.text("Seçili", "Current"), value: location.name)
                }
                HStack {
                    TextField(language.text("Şehir ara", "Search for a city"), text: $query)
                        .onSubmit(search)
                    Button(language.text("Ara", "Search"), action: search)
                        .disabled(trimmedQuery.isEmpty || isBusy)
                }
                ForEach(results, id: \.self) { location in
                    Button(location.name) { choose(location) }
                        .buttonStyle(.link)
                }
                HStack {
                    Button(language.text("Konumumu Kullan", "Use My Location"), systemImage: "location") {
                        run { choose(try await finder.current(language: language)) }
                    }
                    .disabled(isBusy)
                    if isBusy { ProgressView().controlSize(.small) }
                }
                if let locationError {
                    Text(locationError.message(in: language)).foregroundStyle(.red)
                }
            }

            Section(language.text("Vakitler", "Prayer times")) {
                Picker(language.text("Hesaplama yöntemi", "Calculation method"), selection: $store.method) {
                    ForEach(PrayerMethod.allCases) { Text($0.name(in: language)).tag($0) }
                }
                Picker(language.text("Vakit çıkmadan uyar", "Warn before a prayer's time ends"),
                       selection: $store.warningMinutes) {
                    ForEach(PrayerStore.warningChoices, id: \.self) { minutes in
                        Text(minutes == 0 ? language.text("Kapalı", "Off")
                                          : language.text("\(minutes) dakika kala", "\(minutes) minutes before"))
                            .tag(minutes)
                    }
                }
                if store.notificationsAreOff {
                    Text(language.text(
                        "Bildirimler kapalı. Sistem Ayarları > Bildirimler > PrayerBar'dan açın.",
                        "Notifications are off. Turn them on in System Settings > Notifications > PrayerBar."))
                        .foregroundStyle(.red)
                }
            }

            Section(language.text("Görünüm", "Display")) {
                Picker(language.text("Dil", "Language"), selection: $store.language) {
                    ForEach(Language.allCases) { Text($0.name).tag($0) }
                }
                Picker(language.text("Menü çubuğu", "Menu bar"), selection: $store.titleStyle) {
                    ForEach(TitleStyle.allCases) { Text($0.label(in: language)).tag($0) }
                }
                Toggle(language.text("Oturum açılınca başlat", "Open at login"), isOn: $opensAtLogin)
                if let loginError {
                    Text(loginError).foregroundStyle(.red)
                }
            }

            Section {
                Text(store.method == .diyanet
                    ? language.text(
                        "Vakitler Mac'inizde, Diyanet takvimine yakın olacak şekilde hesaplanır; birkaç dakika fark olabilir. Diyanet'in resmî uygulaması değildir.",
                        "Times are calculated on your Mac to closely follow Diyanet's timetable, and can differ by a few minutes. This is not an official Diyanet app.")
                    : language.text(
                        "Vakitler Mac'inizde, seçilen yöntemin açılarıyla hesaplanır. Resmî takvimlerden birkaç dakika farklı olabilir.",
                        "Times are calculated on your Mac from the chosen method's angles. They can differ from official timetables by a few minutes."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .frame(width: 440, height: 580)
        .task(id: store.warningMinutes) { await store.checkNotifications() }
        .onChange(of: opensAtLogin) { _, enabled in
            setOpensAtLogin(enabled)
        }
    }

    private var trimmedQuery: String { query.trimmingCharacters(in: .whitespaces) }

    private func search() {
        guard !trimmedQuery.isEmpty, !isBusy else { return }
        run { results = try await finder.search(trimmedQuery, language: language) }
    }

    private func choose(_ location: Location) {
        store.location = location
        query = ""
        results = []
    }

    private func run(_ work: @escaping @MainActor () async throws -> Void) {
        locationError = nil
        results = []
        isBusy = true
        Task { @MainActor in
            defer { isBusy = false }
            do {
                try await work()
            } catch {
                locationError = error as? LocationError ?? .unavailable
            }
        }
    }

    private func setOpensAtLogin(_ enabled: Bool) {
        guard enabled != (SMAppService.mainApp.status == .enabled) else { return }
        loginError = nil
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            loginError = error.localizedDescription
            opensAtLogin = SMAppService.mainApp.status == .enabled
        }
    }
}

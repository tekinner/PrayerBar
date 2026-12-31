import PrayerCore
import SwiftUI

@main
struct PrayerBarApp: App {
    @State private var store = PrayerStore()

    var body: some Scene {
        MenuBarExtra {
            MenuView(store: store)
        } label: {
            if let title = store.title {
                MenuBarTitle(text: title, urgency: store.urgency)
            } else {
                Image(systemName: "moon.stars")
            }
        }
        .menuBarExtraStyle(.window)

        Settings {
            SettingsView(store: store)
        }
    }
}

import AppKit
import PrayerCore
import SwiftUI

/// The menu bar text: orange from 45 minutes before the next prayer, red from 15.
struct MenuBarTitle: View {
    let text: String
    let urgency: Urgency

    var body: some View {
        switch urgency {
        case .normal: Text(text)
        case .soon: colored(.systemOrange)
        case .imminent: colored(.systemRed)
        }
    }

    /// The menu bar draws text in its own color, so colored text has to be an image.
    private func colored(_ color: NSColor) -> some View {
        let string = NSAttributedString(string: text, attributes: [
            .font: NSFont.menuBarFont(ofSize: 0),
            .foregroundColor: color,
        ])
        let size = string.size()
        let image = NSImage(size: NSSize(width: size.width.rounded(.up), height: size.height.rounded(.up)),
                            flipped: false) { bounds in
            string.draw(in: bounds)
            return true
        }
        image.isTemplate = false
        return Image(nsImage: image).accessibilityLabel(text)
    }
}

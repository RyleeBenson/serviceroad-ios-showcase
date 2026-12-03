// The crew member's shift on the lock screen and in the Dynamic Island. Compiled into the app and the widget extension.
import ActivityKit
import Foundation

nonisolated struct ShiftAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        /// "start", "arrived", "leaving" (the last clock tap)
        var step: String
        var jobNumber: String
        var customer: String
        var site: String
        /// When the shift started: the lock screen counts up from here.
        var shiftStart: Date
        /// When the current step started (arrived on site, left site).
        var stepStart: Date
        /// True in the read-only demo: taps stay on the phone.
        var demo: Bool
        /// Lone-worker check-in: when the next "I'm OK" is due, and the server's journey id (empty in the demo).
        var checkInDue: Date? = nil
        var journeyId: String = ""
        /// Last "I'm OK", shown on the card so the tap has visible feedback.
        var lastCheckIn: Date? = nil
    }
    var person: String
    var unit: String
    var company: String
}

nonisolated extension ShiftAttributes.ContentState {
    var headline: String {
        switch step {
        case "arrived": "On site"
        case "leaving": "Driving"
        default: "On shift"
        }
    }
    var symbol: String {
        switch step {
        case "arrived": "mappin.circle.fill"
        case "leaving": "truck.box.fill"
        default: "clock.fill"
        }
    }
}

import AppIntents

/// "I'm OK" from the lock screen. Runs in the app's process (LiveActivityIntent), which posts the check-in
/// to the server and moves the next due time; the widget extension only shows the button.
struct CheckInIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "I'm OK"
    static let description = IntentDescription("Check in on your lone-worker timer.")
    @Parameter(title: "Journey") var journeyId: String
    init() { journeyId = "" }
    init(journeyId: String) { self.journeyId = journeyId }
    func perform() async throws -> some IntentResult {
        // Update the lock screen first, so it responds even if the app isn't running; then tell the server.
        for a in Activity<ShiftAttributes>.activities {
            var st = a.content.state
            st.lastCheckIn = .now
            st.checkInDue = .now.addingTimeInterval(CheckIn.demoInterval)
            await a.update(ActivityContent(state: st, staleDate: nil))
        }
        await CheckIn.handler?(journeyId)
        return .result()
    }
}

nonisolated enum CheckIn {
    /// Set by the app at launch. Nil in the widget extension.
    nonisolated(unsafe) static var handler: ((String) async -> Void)?
    static let demoInterval: TimeInterval = 2 * 3600
}

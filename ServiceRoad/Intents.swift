// Siri, Spotlight and Shortcuts: "What needs a truck?" answers from the live board; others open the right tab.
// App Intents run in the app's process with the same session cookie, so the server's role rules still apply.
import AppIntents
import Foundation

/// Lets an intent switch tabs in the running app.
@MainActor final class IntentRouter {
    static let shared = IntentRouter()
    weak var session: Session?
}

struct NeedsATruckIntent: AppIntent {
    static let title: LocalizedStringResource = "What needs a truck?"
    static let description = IntentDescription("Jobs on today's board that still need a truck or crew.")

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let board: Board = try await API().get("/api/ops/board")
        let waiting = board.jobs.filter { j in (j.needs ?? []).contains { $0.booked < $0.qty } && !["done", "invoiced", "cancelled"].contains(j.status) }
        guard !waiting.isEmpty else { return .result(dialog: "Every job on the board has a truck.") }
        let list = waiting.prefix(3).map { "\($0.number) for \($0.customer ?? "a customer") at \(hhmm($0.reqStart))" }.joined(separator: "; ")
        return .result(dialog: "\(waiting.count) \(waiting.count == 1 ? "job needs" : "jobs need") a truck. \(list).")
    }
}

struct OpenBoardIntent: AppIntent {
    static let title: LocalizedStringResource = "Open the board"
    static let openAppWhenRun = true
    @MainActor func perform() async throws -> some IntentResult { IntentRouter.shared.session?.tab = .board; return .result() }
}

struct OpenDispatchIntent: AppIntent {
    static let title: LocalizedStringResource = "Open dispatch channel"
    static let openAppWhenRun = true
    @MainActor func perform() async throws -> some IntentResult { IntentRouter.shared.session?.tab = .channels; return .result() }
}

struct ServiceRoadShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: NeedsATruckIntent(), phrases: ["What needs a truck in \(.applicationName)", "Ask \(.applicationName) what needs a truck"], shortTitle: "Needs a truck", systemImageName: "truck.box.badge.clock")
        AppShortcut(intent: OpenBoardIntent(), phrases: ["Open the board in \(.applicationName)", "Show the \(.applicationName) board"], shortTitle: "Board", systemImageName: "rectangle.split.3x1.fill")
        AppShortcut(intent: OpenDispatchIntent(), phrases: ["Open dispatch in \(.applicationName)"], shortTitle: "Dispatch", systemImageName: "number")
    }
}

// Service Road for iPhone: the crew's day on the phone they already carry.
// Built with SwiftUI and the iOS 27 SDK; system navigation, Liquid Glass and Dynamic Type come with it.
import SwiftUI

@main
struct ServiceRoadApp: App {
    @State private var api = API()
    @State private var session = Session()
    @State private var themeStore = ThemeStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(api)
                .environment(session)
                .environment(themeStore)
                .environment(\.srTheme, themeStore.theme)
                .task { IntentRouter.shared.session = session; await session.restore(api) }
        }
    }
}

/// Who is signed in, and as what role. Checked against the server at launch.
@Observable
final class Session {
    var meta: Meta?
    var name = ""
    var isGuest = false
    var checked = false
    var tab: AppTab = .today
    var askDraft = ""

    var role: String { meta?.role ?? "" }
    /// Roles that browse facilities and plan site visits (same rule as the server's 'sites' permission).
    var canBrowse: Bool { ["owner", "dispatcher", "office", "sales"].contains(role) }

    func restore(_ api: API) async {
        defer { checked = true }
        #if DEBUG
        // Recording and testing only: `-server http://localhost:8794 -session <token>` starts signed in as a test account.
        let args = ProcessInfo.processInfo.arguments
        if let i = args.firstIndex(of: "-server"), i + 1 < args.count, let sv = Server(rawValue: args[i + 1]) { api.server = sv }
        if let i = args.firstIndex(of: "-session"), i + 1 < args.count, let host = URL(string: api.server.rawValue)?.host,
           let c = HTTPCookie(properties: [.name: "sh_session", .value: args[i + 1], .domain: host, .path: "/"]) {
            HTTPCookieStorage.shared.setCookie(c)
        }
        #endif
        do {
            let me: Me = try await api.get("/api/me")
            let meta: Meta = try await api.get("/api/ops/meta")
            name = me.user.name
            isGuest = me.user.id.hasPrefix("guest-")
            self.meta = meta
            tab = meta.role == "sales" ? .map : meta.role == "dispatcher" ? .board : .today
        } catch { meta = nil }
    }

    func signOut(_ api: API) async {
        let _: OK? = try? await api.post("/api/auth/signout")
        api.clearSession()
        meta = nil
    }
}

struct RootView: View {
    @Environment(Session.self) private var session

    var body: some View {
        Group {
            if !session.checked {
                ProgressView()
            } else if session.meta == nil {
                SignInView()
            } else {
                @Bindable var session = session
                TabView(selection: $session.tab) {
                    switch session.role {
                    case "field":
                        Tab("Today", systemImage: "sun.horizon", value: AppTab.today) { TodayView() }
                        Tab("Jobs", systemImage: "shippingbox", value: AppTab.jobs) { JobsView() }
                        Tab("Chat", systemImage: "number", value: AppTab.channels) { ChannelsView() }
                        Tab("Tickets", systemImage: "doc.text", value: AppTab.tickets) { TicketsView() }
                    case "sales":
                        Tab("Map", systemImage: "map", value: AppTab.map) { NavigationStack { FacilityMapView() } }
                        Tab("Route", systemImage: "point.topright.arrow.triangle.backward.to.point.bottomleft.scurvepath", value: AppTab.route) { RouteView() }
                        Tab("Chat", systemImage: "number", value: AppTab.channels) { ChannelsView() }
                    case "customer":
                        Tab("Your work", systemImage: "person.crop.square", value: AppTab.today) { NavigationStack { WebModuleView(path: "/portal").navigationTitle("Your work") } }
                    case "dispatcher":
                        Tab("Board", systemImage: "rectangle.split.3x1", value: AppTab.board) { BoardView() }
                        Tab("Jobs", systemImage: "shippingbox", value: AppTab.jobs) { JobsView() }
                        Tab("Chat", systemImage: "number", value: AppTab.channels) { ChannelsView() }
                        Tab("Home", systemImage: "square.grid.2x2", value: AppTab.today) { TodayView() }
                    default:
                        Tab("Home", systemImage: "square.grid.2x2", value: AppTab.today) { TodayView() }
                        Tab("Board", systemImage: "rectangle.split.3x1", value: AppTab.board) { BoardView() }
                        Tab("Jobs", systemImage: "shippingbox", value: AppTab.jobs) { JobsView() }
                        Tab("Chat", systemImage: "number", value: AppTab.channels) { ChannelsView() }
                    }
                    Tab("More", systemImage: "ellipsis", value: AppTab.more) { ModulesView() }
                }
            }
        }
        .tint(SR.copper)
        .preferredColorScheme(.dark)
    }
}

enum AppTab: Hashable { case today, board, jobs, channels, map, route, tickets, ask, me, more }

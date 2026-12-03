// More: every module of Service Road Ops, filtered by the role's permissions (same list and rules as the web app's More page).
// Modules with a native screen open natively; the rest open the web app's own screen inside the app, signed in with the
// same session and reading the same database, until each gets its native screen.
import SwiftUI
import WebKit

struct OpsModule: Identifiable, Hashable {
    let path: String, label: String, detail: String, icon: String, perm: String?
    var id: String { path }
}

enum Modules {
    /// Mirrors web/src/pages/More.tsx in solutions-services-app.
    static let all: [OpsModule] = [
        .init(path: "/home", label: "Home", detail: "The business on one page, with your brief", icon: "sun.horizon", perm: "home"),
        .init(path: "/board", label: "Board", detail: "Every truck and crew on today's timeline", icon: "rectangle.split.3x1", perm: "ops.read"),
        .init(path: "/jobs", label: "Jobs", detail: "Every job, its site, crew and timeline", icon: "shippingbox", perm: "ops.read"),
        .init(path: "/finance", label: "Finance", detail: "Revenue, profit by truck and job, who owes us, the next 90 days", icon: "chart.line.uptrend.xyaxis", perm: "finance"),
        .init(path: "/scheduled", label: "Scheduled reports", detail: "Daily, weekly and customer reports written by AI", icon: "paperplane", perm: "reports"),
        .init(path: "/tasks", label: "Follow-ups", detail: "Calls and emails to return, quotes to send", icon: "clock", perm: "tasks"),
        .init(path: "/quotes", label: "Quotes", detail: "Price work from the price book; accepted by a link", icon: "doc.plaintext", perm: "quotes"),
        .init(path: "/capture", label: "Capture", detail: "Photograph tickets, invoices, the whiteboard", icon: "camera", perm: nil),
        .init(path: "/calendar", label: "Calendar", detail: "Jobs, shop days, time off and expiries", icon: "calendar", perm: nil),
        .init(path: "/team", label: "Team chat", detail: "Channels and threads for dispatch, shop, safety, office", icon: "number", perm: nil),
        .init(path: "/timesheets", label: "Timesheets", detail: "Approve hours, overtime and LOA; export to payroll", icon: "clock.badge.checkmark", perm: "time.approve"),
        .init(path: "/safety", label: "Safety", detail: "Hazard assessments, journeys and check-ins, incidents", icon: "shield", perm: nil),
        .init(path: "/roads", label: "Roads and LSDs", detail: "LSD finder and road reports on today's routes", icon: "road.lanes", perm: nil),
        .init(path: "/tickets", label: "Field tickets", detail: "Review, approve and fix tickets from the field", icon: "doc.text", perm: nil),
        .init(path: "/invoices", label: "Invoices", detail: "Approved tickets into invoices, export to accounting", icon: "doc.richtext", perm: "billing"),
        .init(path: "/prices", label: "Price book", detail: "Standard and customer rates", icon: "list.bullet.rectangle", perm: "billing"),
        .init(path: "/inbox", label: "Inbox", detail: "Company email sorted by the AI", icon: "tray", perm: "inbox"),
        .init(path: "/spend", label: "Spend", detail: "Fuel and card charges by person, truck and job", icon: "creditcard", perm: "spend"),
        .init(path: "/records", label: "Records", detail: "Documents and photos of paperwork, searchable", icon: "folder", perm: nil),
        .init(path: "/stock", label: "Equipment and stock", detail: "Tags, check-outs, broken gear and parts", icon: "wrench.and.screwdriver", perm: nil),
        .init(path: "/fleet", label: "Fleet", detail: "Trucks, inspections, service due", icon: "truck.box", perm: "ops.read"),
        .init(path: "/people", label: "People", detail: "Crew, licences, tickets, time off", icon: "person.2", perm: "ops.read"),
        .init(path: "/customers", label: "Customers", detail: "Operators, sites, contacts and their timelines", icon: "building.2", perm: "ops.read"),
        .init(path: "/sheets", label: "Crew sheets", detail: "Each person's day: jobs, sites, crew, directions", icon: "list.clipboard", perm: nil),
        .init(path: "/connections", label: "Connections", detail: "Email, fuel cards, accounting, GPS, FieldCap", icon: "powerplug", perm: "connect"),
        .init(path: "/import", label: "Import", detail: "Fleet and crew lists from CSV or Google Sheets", icon: "square.and.arrow.down", perm: "import"),
        .init(path: "/sales/pipeline", label: "Sales pipeline", detail: "Who to call, deals, weekly report", icon: "chart.bar", perm: "crm"),
        .init(path: "/sales", label: "Market activity", detail: "New AER licences and spuds this week", icon: "antenna.radiowaves.left.and.right", perm: "sites"),
        .init(path: "/map", label: "Map", detail: "Facilities, licences and rigs", icon: "map", perm: "sites"),
        .init(path: "/operators", label: "Operators", detail: "Who is drilling, ranked", icon: "flame", perm: "sites"),
        .init(path: "/dispatch", label: "Ask AI", detail: "Evidence-cited answers from your records", icon: "sparkles", perm: "ask"),
        .init(path: "/reports", label: "AI reports", detail: "Everything the AI has written for you", icon: "doc.text.magnifyingglass", perm: "reports"),
        .init(path: "/portal", label: "Your work", detail: "Your jobs, tickets and reports", icon: "person.crop.square", perm: "portal"),
        .init(path: "/settings", label: "Settings", detail: "Notifications, team and roles, connections", icon: "gearshape", perm: nil),
    ]

    static func visible(permissions: [String], role: String) -> [OpsModule] {
        all.filter { m in
            if role == "customer" { return ["/portal", "/settings"].contains(m.path) }
            if m.path == "/portal" { return false }
            return m.perm == nil || permissions.contains(m.perm!) || permissions.contains(where: { $0.hasPrefix(m.perm! + ".") })
        }
    }
}

struct ModulesView: View {
    @Environment(Session.self) private var session
    @Environment(\.srTheme) private var t

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(Modules.visible(permissions: session.meta?.permissions ?? [], role: session.role)) { m in
                        NavigationLink(value: m) {
                            HStack(spacing: 14) {
                                Image(systemName: m.icon).font(.system(size: 17)).foregroundStyle(t.accent).frame(width: 26)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(m.label).font(.system(size: 16, weight: .semibold)).foregroundStyle(t.text)
                                    Text(m.detail).font(.footnote).foregroundStyle(t.muted).lineLimit(2)
                                }
                                Spacer()
                                Image(systemName: "chevron.right").font(.footnote).foregroundStyle(t.muted)
                            }
                            .padding(.horizontal, 16).padding(.vertical, 12).contentShape(.rect)
                        }.buttonStyle(.plain)
                        Rectangle().fill(t.border).frame(height: 1).padding(.leading, 56)
                    }
                }
            }
            .background(t.canvas)
            .navigationTitle("More")
            .navigationDestination(for: OpsModule.self) { ModuleScreen(module: $0).environment(\.inNavigationStack, true) }
        }
    }
}

/// Native where we have it, the web app's screen otherwise.
struct ModuleScreen: View {
    @Environment(Session.self) private var session
    let module: OpsModule
    var body: some View {
        switch module.path {
        case "/home": OfficeToday()
        case "/board": BoardView()
        case "/jobs": JobsView()
        case "/team": ChannelsView()
        case "/map": FacilityMapView()
        case "/dispatch": AskView()
        case "/sheets" where session.role == "field": CrewToday()
        case "/tickets" where session.role == "field": TicketsView()
        case "/fleet": FleetView()
        case "/people": PeopleView()
        case "/customers": CustomersView()
        case "/quotes": QuotesView()
        case "/timesheets": TimesheetsView()
        case "/safety": SafetyView()
        case "/invoices": InvoicesView()
        case "/settings": MeView()
        default: WebModuleView(path: module.path).navigationTitle(module.label).navigationBarTitleDisplayMode(.inline)
        }
    }
}

/// The web app's screen for a module, signed in with this app's session cookie.
struct WebModuleView: UIViewRepresentable {
    @Environment(API.self) private var api
    let path: String

    func makeUIView(context: Context) -> WKWebView {
        let cfg = WKWebViewConfiguration()
        cfg.websiteDataStore = .default()
        cfg.userContentController.addUserScript(WKUserScript(source: Self.embedCSS, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        let web = WKWebView(frame: .zero, configuration: cfg)
        web.isOpaque = false
        web.backgroundColor = UIColor(red: 0.06, green: 0.075, blue: 0.10, alpha: 1)
        web.allowsBackForwardNavigationGestures = true
        let url = URL(string: path, relativeTo: URL(string: api.server.rawValue))!.absoluteURL
        let cookies = HTTPCookieStorage.shared.cookies ?? []
        let store = cfg.websiteDataStore.httpCookieStore
        let group = DispatchGroup()
        for c in cookies { group.enter(); store.setCookie(c) { group.leave() } }
        group.notify(queue: .main) { web.load(URLRequest(url: url)) }
        return web
    }
    func updateUIView(_ web: WKWebView, context: Context) {}

    /// Embedded mode: the native app supplies the tab bar, demo label and Ask, so the web app's own chrome is hidden,
    /// and its colours switch to Night Shift v2.0 so the module reads as part of the app.
    static let embedCSS = """
    (function(){var css=`
    :root{--paper:#0F131A!important;--sheet:#181E29!important;--hover:#1F2633!important;--rule:rgba(255,255,255,.08)!important;--rule-2:rgba(255,255,255,.05)!important;
    --ink:#F2EEE8!important;--ink-2:#D6D1C9!important;--mute:#A29D95!important;--faint:#6E6A64!important;
    --amber:#D97706!important;--amber-bg:rgba(217,119,6,.14)!important;--amber-line:rgba(217,119,6,.35)!important;
    --green:#10B981!important;--green-bg:rgba(16,185,129,.12)!important;--green-line:rgba(16,185,129,.3)!important;
    --red:#D93829!important;--red-bg:rgba(217,56,41,.12)!important;--red-line:rgba(217,56,41,.3)!important;
    --blue:#3B82F6!important;--blue-bg:rgba(59,130,246,.12)!important;--blue-line:rgba(59,130,246,.3)!important;
    --bg:#0F131A!important;--sh-1:none!important;--sh-2:none!important;--r-sm:4px!important;--r:4px!important;--r-lg:6px!important;color-scheme:dark}
    html,body{background:#0F131A!important}
    .tabbar,.banner.install,.viewbar,.ask-fab,.sidebar{display:none!important}
    .btn:not(.ghost){background:#C87533!important;border-color:#C87533!important;color:#0F131A!important}
    `;var s=document.createElement('style');s.textContent=css;(document.head||document.documentElement).appendChild(s);})();
    """
}

// Fleet (/api/ops/units), People (/api/ops/people) and Customers (/api/ops/customers), with their detail pages.
// Same records as the web app; the person page is the crew dossier (vitals, qualifications, certs, schedule, timeline).
import SwiftUI

// MARK: - Shared

/// Timeline ids are numbers for logged events and strings ("t-123") for FieldCap tickets merged into the same list.
struct TimelineEvent: Decodable, Identifiable {
    let id: String; let at: String; let title: String; let body: String?; let actor: String?
    private enum K: String, CodingKey { case id, at, title, body, actor }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: K.self)
        if let n = try? c.decode(Int.self, forKey: .id) { id = String(n) } else { id = try c.decode(String.self, forKey: .id) }
        at = try c.decode(String.self, forKey: .at); title = try c.decode(String.self, forKey: .title)
        body = try c.decodeIfPresent(String.self, forKey: .body); actor = try c.decodeIfPresent(String.self, forKey: .actor)
    }
}
struct Upcoming: Decodable, Identifiable {
    let id: String; let kind: String?; let startAt: String?; let endAt: String?; let note: String?
    let number: String?; let title: String?; let customer: String?; let unitNo: String?
}

struct SectionHead: View {
    @Environment(\.srTheme) private var t
    let text: String
    var body: some View { Text(text.uppercased()).font(.system(size: 11, weight: .semibold, design: .monospaced)).tracking(1.2).foregroundStyle(t.muted).padding(.top, 6) }
}

struct TimelineList: View {
    @Environment(\.srTheme) private var t
    let events: [TimelineEvent]
    var body: some View {
        ForEach(events.prefix(12)) { e in
            HStack(alignment: .top, spacing: 10) {
                Circle().fill(t.accent).frame(width: 6, height: 6).padding(.top, 6)
                VStack(alignment: .leading, spacing: 2) {
                    Text(e.title).font(.subheadline).foregroundStyle(t.text)
                    Text("\(e.actor ?? "") · \(ago(e.at))").font(.system(size: 11, design: .monospaced)).foregroundStyle(t.muted)
                }
            }
        }
    }
}

private struct UpcomingList: View {
    @Environment(\.srTheme) private var t
    let items: [Upcoming]
    var body: some View {
        ForEach(items.prefix(8)) { u in
            HStack(alignment: .firstTextBaseline) {
                Text("\(shortDate(u.startAt)) \(hhmm(u.startAt))").font(.system(size: 12, design: .monospaced)).foregroundStyle(t.accent).frame(width: 92, alignment: .leading)
                VStack(alignment: .leading, spacing: 2) {
                    Text(u.kind == "maintenance" ? (u.note ?? "Shop") : "\(u.number ?? "") · \(u.customer ?? "")").font(.subheadline).foregroundStyle(t.text).lineLimit(1)
                    if let tt = u.title { Text(tt).font(.caption).foregroundStyle(t.muted).lineLimit(1) }
                }
                Spacer()
                if let un = u.unitNo { Text(un).font(.system(size: 11, design: .monospaced)).foregroundStyle(t.muted) }
            }
        }
    }
}

func shortDate(_ s: String?) -> String {
    let d = dayOf(s); let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"
    guard let date = f.date(from: d) else { return d }
    return date.formatted(.dateTime.month(.abbreviated).day())
}

/// Expiry state for a date string: expired, within 30 days, or fine.
func expiryColor(_ s: String?) -> Color {
    guard let s, s.count >= 10 else { return SRTheme.standby }
    let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"
    guard let d = f.date(from: String(s.prefix(10))) else { return SRTheme.standby }
    let days = d.timeIntervalSinceNow / 86400
    return days < 0 ? SRTheme.urgent : days < 30 ? SRTheme.standby : SRTheme.active
}

struct ListRow<Trailing: View>: View {
    @Environment(\.srTheme) private var t
    let bar: Color; let title: String; let subtitle: String; let meta: String
    @ViewBuilder let trailing: Trailing
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Rectangle().fill(bar).frame(width: 3)
            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .firstTextBaseline) {
                    Text(title).font(.system(size: 17, weight: .semibold)).foregroundStyle(t.text).lineLimit(2)
                    Spacer()
                    trailing
                }
                if !subtitle.isEmpty { Text(subtitle).font(.subheadline).foregroundStyle(t.muted).lineLimit(1) }
                if !meta.isEmpty { Text(meta).font(.system(size: 11, weight: .medium, design: .monospaced)).foregroundStyle(t.muted).lineLimit(1) }
            }
        }
        .padding(.horizontal, 16).padding(.vertical, 12).contentShape(.rect)
    }
}

struct Divider1: View {
    @Environment(\.srTheme) private var t
    var body: some View { Rectangle().fill(t.border).frame(height: 1).padding(.leading, 16) }
}

struct ContactButtons: View {
    @Environment(\.srTheme) private var t
    let phone: String?; let email: String?
    var body: some View {
        HStack(spacing: 10) {
            if let p = phone, !p.isEmpty, let u = URL(string: "tel:\(p.filter(\.isNumber))") { btn("Call", "phone", u, primary: true) }
            if let p = phone, !p.isEmpty, let u = URL(string: "sms:\(p.filter(\.isNumber))") { btn("Text", "message", u, primary: false) }
            if let e = email, !e.isEmpty, let u = URL(string: "mailto:\(e)") { btn("Email", "envelope", u, primary: false) }
        }.font(.subheadline.weight(.semibold))
    }
    private func btn(_ l: String, _ i: String, _ u: URL, primary: Bool) -> some View {
        Link(destination: u) { Label(l, systemImage: i).frame(maxWidth: .infinity, minHeight: 44) }
            .foregroundStyle(primary ? t.canvas : t.text)
            .background(primary ? t.accent : t.surface, in: .rect(cornerRadius: 4))
            .overlay(RoundedRectangle(cornerRadius: 4).stroke(t.border))
    }
}

struct Chips<T: Hashable>: View {
    @Environment(\.srTheme) private var t
    let options: [(T, String)]; @Binding var selection: T
    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 6) {
                ForEach(options, id: \.0) { o in
                    Button { withAnimation(.spring(response: 0.24, dampingFraction: 0.92)) { selection = o.0 } } label: {
                        Text(o.1.uppercased()).font(.system(size: 11, weight: .semibold, design: .monospaced)).tracking(0.8)
                            .padding(.horizontal, 10).padding(.vertical, 7)
                            .foregroundStyle(selection == o.0 ? t.canvas : t.muted)
                            .background(selection == o.0 ? t.accent : t.surface, in: .rect(cornerRadius: 4))
                            .overlay(RoundedRectangle(cornerRadius: 4).stroke(t.border))
                    }.buttonStyle(.plain)
                }
            }.padding(.horizontal, 16).padding(.vertical, 10)
        }.scrollIndicators(.hidden)
    }
}

private func unitStatusColor(_ s: String) -> Color {
    switch s { case "active": SRTheme.active; case "in_shop", "out_of_service", "down": SRTheme.urgent; default: SRTheme.standby }
}

// MARK: - Fleet

struct UnitItem: Decodable, Identifiable, Hashable {
    let id: String; let unitNo: String; let type: String; let make: String?; let model: String?; let year: Int?
    let plate: String?; let vin: String?; let status: String; let statusNote: String?
    let regExpiry: String?; let cvipExpiry: String?; let odometerKm: Double?; let engineHours: Double?
    let serviceDueDate: String?; let lastServiceDate: String?; let capacity: String?; let dayRate: Double?
}
private struct UnitsResponse: Decodable { let units: [UnitItem] }
private struct UnitDetailResponse: Decodable {
    struct Stats: Decodable { let jobs: Int?; let hours: Double?; let utilization: Double? }
    let unit: UnitItem; let upcoming: [Upcoming]?; let timeline: [TimelineEvent]?; let stats: Stats?
}

struct FleetView: View {
    @Environment(API.self) private var api
    @Environment(\.srTheme) private var t
    @State private var units: [UnitItem] = []
    @State private var type = "all"
    @State private var query = ""
    @State private var loaded = false

    private var types: [String] { ["all"] + Array(Set(units.map(\.type))).sorted() }
    private var shown: [UnitItem] {
        units.filter { (type == "all" || $0.type == type) && (query.isEmpty || "\($0.unitNo) \($0.make ?? "") \($0.model ?? "") \($0.plate ?? "")".localizedCaseInsensitiveContains(query)) }
            .sorted { ($0.status == "active" ? 1 : 0, $0.unitNo) < ($1.status == "active" ? 1 : 0, $1.unitNo) }
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                Chips(options: types.map { ($0, $0 == "all" ? "All \(units.count)" : $0.capitalized) }, selection: $type)
                ForEach(shown) { u in
                    NavigationLink(value: u) {
                        ListRow(bar: unitStatusColor(u.status), title: u.unitNo,
                                subtitle: u.status == "active" ? "\(u.type.capitalized) · \(u.make ?? "") \(u.model ?? "")" : (u.statusNote?.isEmpty == false ? u.statusNote! : u.status.replacingOccurrences(of: "_", with: " ").capitalized),
                                meta: "SERVICE \(u.serviceDueDate ?? "—") · CVIP \(u.cvipExpiry ?? "—")") {
                            Text(u.status.replacingOccurrences(of: "_", with: " ").uppercased()).font(.system(size: 10, weight: .semibold, design: .monospaced)).foregroundStyle(unitStatusColor(u.status))
                        }
                    }.buttonStyle(.plain)
                    Divider1()
                }
            }
        }
        .background(t.canvas)
        .navigationTitle("Fleet")
        .searchable(text: $query, prompt: "Unit, make, plate")
        .navigationDestination(for: UnitItem.self) { UnitDetailView(id: $0.id) }
        .refreshable { await load() }
        .overlay { if !loaded { ProgressView().tint(t.accent) } }
        .task { await load() }
    }
    private func load() async { defer { loaded = true }; units = (try? await api.get("/api/ops/units", as: UnitsResponse.self))?.units ?? [] }
}

struct UnitDetailView: View {
    @Environment(API.self) private var api
    @Environment(\.srTheme) private var t
    let id: String
    @State private var d: UnitDetailResponse?

    var body: some View {
        ScrollView {
            if let d {
                let u = d.unit
                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(u.type.uppercased()).font(.system(size: 12, weight: .semibold, design: .monospaced)).foregroundStyle(t.accent)
                            Spacer()
                            Text(u.status.replacingOccurrences(of: "_", with: " ").uppercased()).font(.system(size: 11, weight: .semibold, design: .monospaced)).foregroundStyle(unitStatusColor(u.status))
                        }
                        Text(u.unitNo).font(.system(size: 34, weight: .semibold, design: .monospaced)).foregroundStyle(t.text)
                        Text("\(u.year.map(String.init) ?? "") \(u.make ?? "") \(u.model ?? "")").foregroundStyle(t.muted)
                        if let n = u.statusNote, !n.isEmpty { Label(n, systemImage: "wrench.and.screwdriver").font(.footnote).foregroundStyle(SRTheme.urgent) }
                    }
                    SpecGrid(cells: [("PLATE", u.plate ?? "—"), ("CAPACITY", u.capacity ?? "—"),
                                     ("ODOMETER", u.odometerKm.map { "\(Int($0).formatted()) km" } ?? "—"), ("ENGINE HOURS", u.engineHours.map { "\(Int($0).formatted()) h" } ?? "—"),
                                     ("SERVICE DUE", u.serviceDueDate ?? "—"), ("LAST SERVICE", u.lastServiceDate ?? "—"),
                                     ("REGISTRATION", u.regExpiry ?? "—"), ("CVIP", u.cvipExpiry ?? "—"),
                                     ("DAY RATE", money(u.dayRate)), ("UTILIZATION 30D", d.stats?.utilization.map { "\(Int($0))%" } ?? "—")])
                    if let up = d.upcoming, !up.isEmpty { SectionHead(text: "Schedule"); UpcomingList(items: up) }
                    if let tl = d.timeline, !tl.isEmpty { SectionHead(text: "Timeline"); TimelineList(events: tl) }
                }.padding(16)
            } else { ProgressView().tint(t.accent).padding(40).frame(maxWidth: .infinity) }
        }
        .background(t.canvas).navigationBarTitleDisplayMode(.inline)
        .task { d = try? await api.get("/api/ops/units/\(id)") }
    }
}

// MARK: - People

struct Cert: Decodable, Identifiable, Hashable { let id: String; let name: String; let issued: String?; let expires: String? }
struct PersonItem: Decodable, Identifiable, Hashable {
    let id: String; let name: String; let position: String?; let phone: String?; let email: String?
    let licenceClass: Int?; let airBrake: Int?; let licenceExpiry: String?; let status: String?; let yard: String?
    let certs: [Cert]?
}
private struct PeopleResponse: Decodable { let people: [PersonItem] }
private struct PersonDetailResponse: Decodable {
    struct Qual: Decodable, Identifiable { let type: String; let label: String; let ok: Bool; let blocks: [String]?; var id: String { type } }
    let person: PersonItem; let certs: [Cert]?; let upcoming: [Upcoming]?; let timeline: [TimelineEvent]?; let qualifies: [Qual]?; let hours7: Double?
}

struct PeopleView: View {
    @Environment(API.self) private var api
    @Environment(\.srTheme) private var t
    @State private var people: [PersonItem] = []
    @State private var query = ""
    @State private var loaded = false

    private var shown: [PersonItem] { people.filter { query.isEmpty || "\($0.name) \($0.position ?? "")".localizedCaseInsensitiveContains(query) }.sorted { $0.name < $1.name } }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                ForEach(shown) { p in
                    let soonest = (p.certs ?? []).compactMap(\.expires).min()
                    NavigationLink(value: p) {
                        HStack(alignment: .top, spacing: 12) {
                            Avatar(name: p.name, size: 36)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(p.name).font(.system(size: 17, weight: .semibold)).foregroundStyle(t.text)
                                Text(p.position ?? "").font(.subheadline).foregroundStyle(t.muted)
                                HStack(spacing: 8) {
                                    Text("CLASS \(p.licenceClass.map(String.init) ?? "—")\(p.airBrake == 1 ? " Q" : "")")
                                    if let s = soonest { Text("NEXT EXPIRY \(s)").foregroundStyle(expiryColor(s)) }
                                }.font(.system(size: 11, weight: .medium, design: .monospaced)).foregroundStyle(t.muted)
                            }
                            Spacer()
                        }
                        .padding(.horizontal, 16).padding(.vertical, 12).contentShape(.rect)
                    }.buttonStyle(.plain)
                    Divider1()
                }
            }
        }
        .background(t.canvas)
        .navigationTitle("People")
        .searchable(text: $query, prompt: "Name or position")
        .navigationDestination(for: PersonItem.self) { PersonDetailView(id: $0.id) }
        .refreshable { await load() }
        .overlay { if !loaded { ProgressView().tint(t.accent) } }
        .task { await load() }
    }
    private func load() async { defer { loaded = true }; people = (try? await api.get("/api/ops/people", as: PeopleResponse.self))?.people ?? [] }
}

struct PersonDetailView: View {
    @Environment(API.self) private var api
    @Environment(\.srTheme) private var t
    let id: String
    @State private var d: PersonDetailResponse?

    var body: some View {
        ScrollView {
            if let d {
                let p = d.person
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 14) {
                        Avatar(name: p.name, size: 56)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(p.name).font(.system(size: 24, weight: .semibold)).foregroundStyle(t.text)
                            Text("\(p.position ?? "") · \(p.yard ?? "")").font(.subheadline).foregroundStyle(t.muted)
                        }
                    }
                    ContactButtons(phone: p.phone, email: p.email)
                    SpecGrid(cells: [("LICENCE", "Class \(p.licenceClass.map(String.init) ?? "—")\(p.airBrake == 1 ? " + air brake" : "")"), ("LICENCE EXPIRES", p.licenceExpiry ?? "—"),
                                     ("HOURS, 7 DAYS", d.hours7.map { "\(Int($0)) h" } ?? "—"), ("STATUS", (p.status ?? "—").capitalized)])
                    if let q = d.qualifies, !q.isEmpty {
                        SectionHead(text: "Can run")
                        FlowWrap(items: q.map { ($0.label, $0.ok) })
                    }
                    let certs = d.certs ?? p.certs ?? []
                    if !certs.isEmpty {
                        SectionHead(text: "Tickets and certs")
                        ForEach(certs) { c in
                            HStack {
                                Text(c.name).font(.subheadline).foregroundStyle(t.text)
                                Spacer()
                                Text(c.expires ?? "No expiry").font(.system(size: 12, design: .monospaced)).foregroundStyle(expiryColor(c.expires))
                            }
                        }
                    }
                    if let up = d.upcoming, !up.isEmpty { SectionHead(text: "Schedule"); UpcomingList(items: up) }
                    if let tl = d.timeline, !tl.isEmpty { SectionHead(text: "Shift log and activity"); TimelineList(events: tl) }
                }.padding(16)
            } else { ProgressView().tint(t.accent).padding(40).frame(maxWidth: .infinity) }
        }
        .background(t.canvas).navigationBarTitleDisplayMode(.inline)
        .task { d = try? await api.get("/api/ops/people/\(id)") }
    }
}

/// Wrapped tags, green when they qualify and muted when they don't.
private struct FlowWrap: View {
    @Environment(\.srTheme) private var t
    let items: [(String, Bool)]
    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 120), spacing: 6)], alignment: .leading, spacing: 6) {
            ForEach(items, id: \.0) { i in
                HStack(spacing: 6) {
                    Image(systemName: i.1 ? "checkmark" : "xmark").font(.caption2.weight(.bold))
                    Text(i.0).font(.caption).lineLimit(1)
                }
                .foregroundStyle(i.1 ? SRTheme.active : t.muted)
                .padding(.horizontal, 8).padding(.vertical, 6).frame(maxWidth: .infinity, alignment: .leading)
                .background(t.surface, in: .rect(cornerRadius: 4)).overlay(RoundedRectangle(cornerRadius: 4).stroke(t.border))
            }
        }
    }
}

// MARK: - Customers

struct CustomerItem: Decodable, Identifiable, Hashable {
    let id: String; let name: String; let msaStatus: String?; let rateNote: String?; let termsDays: Int?; let requiresPo: Int?
    let sites: Int?; let jobs: Int?; let openJobs: Int?; let lastJob: String?
}
private struct CustomersResponse: Decodable { let customers: [CustomerItem] }
private struct CustomerDetailResponse: Decodable {
    struct C: Decodable { let id: String; let name: String; let msaStatus: String?; let rateNote: String?; let termsDays: Int?; let requiresPo: Int?; let billingEmail: String? }
    struct Site: Decodable, Identifiable { let id: String; let name: String; let lsd: String?; let facilityId: String?; let lat: Double?; let lon: Double?; let accessNotes: String? }
    struct Contact: Decodable, Identifiable { let id: String; let name: String; let role: String?; let phone: String?; let email: String? }
    let customer: C; let sites: [Site]?; let contacts: [Contact]?; let jobs: [JobListItem]?; let timeline: [TimelineEvent]?
}

struct CustomersView: View {
    @Environment(API.self) private var api
    @Environment(\.srTheme) private var t
    @State private var customers: [CustomerItem] = []
    @State private var loaded = false

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                ForEach(customers.sorted { ($0.openJobs ?? 0, $0.jobs ?? 0) > ($1.openJobs ?? 0, $1.jobs ?? 0) }) { c in
                    NavigationLink(value: c) {
                        ListRow(bar: c.msaStatus == "signed" ? SRTheme.active : SRTheme.standby, title: c.name,
                                subtitle: c.rateNote ?? "",
                                meta: "\(c.sites ?? 0) \((c.sites ?? 0) == 1 ? "SITE" : "SITES") · \(c.jobs ?? 0) \((c.jobs ?? 0) == 1 ? "JOB" : "JOBS") · MSA \((c.msaStatus ?? "—").uppercased())\(c.requiresPo == 1 ? " · PO REQUIRED" : "")") {
                            if let o = c.openJobs, o > 0 { Text("\(o) OPEN").font(.system(size: 11, weight: .semibold, design: .monospaced)).foregroundStyle(SRTheme.scheduled) }
                        }
                    }.buttonStyle(.plain)
                    Divider1()
                }
            }
        }
        .background(t.canvas)
        .navigationTitle("Customers")
        .navigationDestination(for: CustomerItem.self) { CustomerDetailView(id: $0.id) }
        .refreshable { await load() }
        .overlay { if !loaded { ProgressView().tint(t.accent) } }
        .task { await load() }
    }
    private func load() async { defer { loaded = true }; customers = (try? await api.get("/api/ops/customers", as: CustomersResponse.self))?.customers ?? [] }
}

struct CustomerDetailView: View {
    @Environment(API.self) private var api
    @Environment(\.srTheme) private var t
    let id: String
    @State private var d: CustomerDetailResponse?

    var body: some View {
        ScrollView {
            if let d {
                let c = d.customer
                VStack(alignment: .leading, spacing: 14) {
                    Text(c.name).font(.system(size: 26, weight: .semibold)).foregroundStyle(t.text)
                    if let r = c.rateNote, !r.isEmpty { Text(r).font(.subheadline).foregroundStyle(t.muted) }
                    SpecGrid(cells: [("MSA", (c.msaStatus ?? "—").capitalized), ("TERMS", c.termsDays.map { "Net \($0)" } ?? "—"),
                                     ("PO", c.requiresPo == 1 ? "Required" : "Not required"), ("BILLING EMAIL", (c.billingEmail ?? "").isEmpty ? "—" : c.billingEmail!)])
                    if let cs = d.contacts, !cs.isEmpty {
                        SectionHead(text: "Contacts")
                        ForEach(cs) { ct in
                            VStack(alignment: .leading, spacing: 6) {
                                Text(ct.name).font(.headline).foregroundStyle(t.text)
                                if let r = ct.role, !r.isEmpty { Text(r).font(.caption).foregroundStyle(t.muted) }
                                ContactButtons(phone: ct.phone, email: ct.email)
                            }.padding(.vertical, 4)
                        }
                    }
                    if let ss = d.sites, !ss.isEmpty {
                        SectionHead(text: "Sites")
                        ForEach(ss) { s in
                            HStack(alignment: .top) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(s.name).font(.subheadline.weight(.semibold)).foregroundStyle(t.text)
                                    Text("\(s.lsd ?? "") \(s.facilityId.map { "· \($0)" } ?? "")").font(.system(size: 11, design: .monospaced)).foregroundStyle(t.muted)
                                }
                                Spacer()
                                if let la = s.lat, let lo = s.lon, let u = URL(string: "maps://?daddr=\(la),\(lo)&dirflg=d") {
                                    Link(destination: u) { Image(systemName: "arrow.triangle.turn.up.right.diamond").font(.title3) }.foregroundStyle(t.accent)
                                }
                            }
                        }
                    }
                    if let js = d.jobs, !js.isEmpty {
                        SectionHead(text: "Recent jobs")
                        ForEach(js.prefix(10)) { j in
                            NavigationLink(value: j.id) { JobRow(job: j) }.buttonStyle(.plain)
                        }
                    }
                    if let tl = d.timeline, !tl.isEmpty { SectionHead(text: "Timeline"); TimelineList(events: tl) }
                }.padding(16)
            } else { ProgressView().tint(t.accent).padding(40).frame(maxWidth: .infinity) }
        }
        .background(t.canvas).navigationBarTitleDisplayMode(.inline)
        .navigationDestination(for: String.self) { JobDetailView(jobId: $0) }
        .task { d = try? await api.get("/api/ops/customers/\(id)") }
    }
}

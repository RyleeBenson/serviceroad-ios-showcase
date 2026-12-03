// Timesheets and Safety, native, on the same endpoints the web app uses (/api/ops/timesheets/*, /api/ops/safety/*, /api/ops/journeys).
import SwiftUI

// MARK: - Timesheets

struct TSDay: Decodable, Hashable { let id: String; let hours: Double; let status: String; let loa: Bool?; let flags: [String] }
struct TSPerson: Decodable, Identifiable, Hashable {
    struct Counts: Decodable, Hashable { let draft: Int?; let submitted: Int?; let approved: Int?; let exported: Int? }
    let personId: String; let name: String; let position: String?
    let days: [String: TSDay]; let total: Double; let regular: Double; let ot: Double; let loa: Int?
    let gross: Double?; let rate: Double?; let status: Counts
    var id: String { personId }
}
struct TSPeriod: Decodable {
    struct P: Decodable { let start: String; let end: String; let len: Int }
    struct Pay: Decodable { let otDaily: Double?; let otWeekly: Double?; let loaRate: Double? }
    struct Holiday: Decodable { let date: String; let name: String }
    let period: P; let prev: String; let next: String; let today: String; let pay: Pay
    let holidays: [Holiday]; let people: [TSPerson]; let canApprove: Bool?; let canPayroll: Bool?
}

private func hours(_ v: Double) -> String { let s = String(format: "%.2f", v); return s.hasSuffix(".00") ? String(s.dropLast(3)) : s.hasSuffix("0") ? String(s.dropLast()) : s }
private func periodDays(_ start: String, _ len: Int) -> [String] {
    let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"; f.timeZone = .current
    guard let d0 = f.date(from: start) else { return [] }
    return (0..<len).compactMap { Calendar.current.date(byAdding: .day, value: $0, to: d0).map { f.string(from: $0) } }
}
private func dayName(_ s: String) -> String {
    let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"; guard let d = f.date(from: s) else { return s }
    let o = DateFormatter(); o.dateFormat = "EEE MMM d"; return o.string(from: d)
}
func tsColor(_ s: String?) -> Color {
    switch s { case "submitted": SRTheme.scheduled; case "approved": SRTheme.active; case "exported": Color(hex: 0x6E6A64); default: Color(hex: 0xA29D95) }
}
private let tsLabel = ["draft": "NOT SUBMITTED", "submitted": "SUBMITTED", "approved": "APPROVED", "exported": "EXPORTED"]

/// Fourteen small cells: one per day of the pay period, coloured by status, amber edge when flagged.
private struct PeriodStrip: View {
    @Environment(\.srTheme) private var t
    let days: [String]; let person: TSPerson; let today: String
    var body: some View {
        HStack(spacing: 2) {
            ForEach(days, id: \.self) { d in
                let x = person.days[d]
                Rectangle().fill(x.map { tsColor($0.status).opacity(0.85) } ?? (d > today ? Color.clear : t.well))
                    .overlay(Rectangle().stroke(x?.flags.isEmpty == false ? SRTheme.standby : (d == today ? t.text : t.border), lineWidth: x?.flags.isEmpty == false || d == today ? 1.5 : 1))
                    .frame(height: 10)
            }
        }
    }
}

struct TimesheetsView: View {
    @Environment(API.self) private var api
    @Environment(\.srTheme) private var t
    @State private var date = ""
    @State private var d: TSPeriod?
    @State private var notice: (String, Bool)?

    var body: some View {
        ScrollView {
            if let d {
                let cols = periodDays(d.period.start, d.period.len)
                let rows = d.people.filter { $0.total > 0 || !$0.days.isEmpty }
                let open = rows.flatMap { $0.days.values }.filter { ["draft", "submitted"].contains($0.status) }
                let clean = open.filter { $0.flags.isEmpty }
                let flagged = open.count - clean.count
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Button { date = d.prev; Task { await load() } } label: { Image(systemName: "chevron.left") }
                        Spacer()
                        VStack(spacing: 2) {
                            Text("\(shortDate(d.period.start)) – \(shortDate(d.period.end))").font(.system(size: 15, weight: .semibold, design: .monospaced)).foregroundStyle(t.text)
                            if d.period.start <= d.today && d.period.end >= d.today { Text("CURRENT PERIOD").font(.system(size: 10, weight: .semibold, design: .monospaced)).foregroundStyle(t.accent) }
                        }
                        Spacer()
                        Button { date = d.next; Task { await load() } } label: { Image(systemName: "chevron.right") }
                    }.foregroundStyle(t.accent).padding(.vertical, 4)

                    let tot = rows.reduce(into: (h: 0.0, ot: 0.0, loa: 0, gross: 0.0)) { a, r in a.h += r.total; a.ot += r.ot; a.loa += r.loa ?? 0; a.gross += r.gross ?? 0 }
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 1), GridItem(.flexible(), spacing: 1)], spacing: 1) {
                        Figure(label: "HOURS", value: hours(tot.h))
                        Figure(label: "OVERTIME", value: hours(tot.ot), color: tot.ot > 0 ? SRTheme.standby : nil)
                        Figure(label: "LOA DAYS", value: "\(tot.loa)")
                        if d.canPayroll == true { Figure(label: "GROSS ESTIMATE", value: moneyShort(tot.gross)) }
                        else { Figure(label: "WAITING ON YOU", value: "\(open.count)") }
                    }.background(t.border).overlay(Rectangle().stroke(t.border))

                    Text("Overtime after \(hours(d.pay.otDaily ?? 8)) h a day or \(hours(d.pay.otWeekly ?? 44)) h a week. Days fill in from the board, tickets and check-ins; crews confirm on their phone.")
                        .font(.caption).foregroundStyle(t.muted)

                    if let n = notice { Notice(text: n.0, ok: n.1) }
                    if d.canApprove == true && !clean.isEmpty {
                        ActionButton(title: "Approve \(clean.count) clean day\(clean.count == 1 ? "" : "s")", icon: "checkmark.seal") { await approve(clean.map(\.id)) }
                    }
                    if flagged > 0 { Text("\(flagged) flagged day\(flagged == 1 ? "" : "s") to look at, marked in amber.").font(.caption).foregroundStyle(SRTheme.standby) }
                    if d.period.end < d.today && !open.isEmpty { Notice(text: "This pay period is over and \(open.count) day\(open.count == 1 ? " isn't" : "s aren't") approved yet.", ok: false) }

                    SectionHead(text: "People")
                    if rows.isEmpty { Text("No hours in this period yet.").font(.subheadline).foregroundStyle(t.muted) }
                    VStack(spacing: 0) {
                        ForEach(rows.sorted { $0.total > $1.total }) { r in
                            NavigationLink(value: r) {
                                VStack(alignment: .leading, spacing: 8) {
                                    HStack(alignment: .firstTextBaseline) {
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(r.name).font(.headline).foregroundStyle(t.text)
                                            Text(statusLine(r)).font(.system(size: 11, design: .monospaced)).foregroundStyle(t.muted)
                                        }
                                        Spacer()
                                        VStack(alignment: .trailing, spacing: 2) {
                                            Text("\(hours(r.total)) h").font(.system(size: 17, weight: .semibold, design: .monospaced)).foregroundStyle(t.text)
                                            if r.ot > 0 { Text("\(hours(r.ot)) OT").font(.system(size: 11, weight: .semibold, design: .monospaced)).foregroundStyle(SRTheme.standby) }
                                        }
                                    }
                                    PeriodStrip(days: cols, person: r, today: d.today)
                                }.padding(.vertical, 12).contentShape(.rect)
                            }.buttonStyle(.plain)
                            Rectangle().fill(t.border).frame(height: 1)
                        }
                    }
                    HStack(spacing: 12) {
                        ForEach(["draft", "submitted", "approved", "exported"], id: \.self) { s in
                            HStack(spacing: 4) { Rectangle().fill(tsColor(s)).frame(width: 8, height: 8); Text(s == "draft" ? "Not submitted" : s.capitalized) }
                        }
                    }.font(.system(size: 10, design: .monospaced)).foregroundStyle(t.muted)
                    if !d.holidays.isEmpty { Text("General holiday: " + d.holidays.map { "\($0.name) (\(shortDate($0.date)))" }.joined(separator: ", ")).font(.caption).foregroundStyle(t.muted) }
                }.padding(16)
            } else { ProgressView().tint(t.accent).padding(40).frame(maxWidth: .infinity) }
        }
        .background(t.canvas)
        .navigationTitle("Timesheets")
        .navigationDestination(for: TSPerson.self) { p in
            if let d { TimesheetPersonView(person: p, period: d) { await load() } }
        }
        .refreshable { await load() }
        .task { if d == nil { await load() } }
    }

    private func statusLine(_ r: TSPerson) -> String {
        var parts: [String] = []
        if let s = r.status.submitted, s > 0 { parts.append("\(s) SUBMITTED") }
        if let s = r.status.draft, s > 0 { parts.append("\(s) NOT SUBMITTED") }
        if parts.isEmpty && r.total > 0 { parts.append((r.status.exported ?? 0) > 0 ? "EXPORTED" : "ALL APPROVED") }
        return ([r.position?.uppercased()].compactMap { $0 } + parts).joined(separator: " · ")
    }
    private func load() async {
        let q = date.isEmpty ? "" : "?date=\(date)"
        if let x = try? await api.get("/api/ops/timesheets/period\(q)", as: TSPeriod.self) { d = x; date = x.today == date ? date : date }
    }
    private func approve(_ ids: [String]) async {
        struct R: Decodable { let approved: Int? }
        do { let r: R = try await api.post("/api/ops/timesheets/approve", ["ids": ids]); notice = ("\(r.approved ?? ids.count) day\((r.approved ?? ids.count) == 1 ? "" : "s") approved.", true); await load() }
        catch { notice = (error.localizedDescription, false) }
    }
}

struct TimesheetPersonView: View {
    @Environment(API.self) private var api
    @Environment(\.srTheme) private var t
    let person: TSPerson; let period: TSPeriod; let reload: () async -> Void
    @State private var notice: (String, Bool)?

    var body: some View {
        let list = periodDays(period.period.start, period.period.len).filter { $0 <= period.today }.reversed()
        let open = person.days.values.filter { ["draft", "submitted"].contains($0.status) }
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    Avatar(name: person.name, size: 44)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(person.name).font(.system(size: 22, weight: .semibold)).foregroundStyle(t.text)
                        Text("\(person.position ?? "") · \(shortDate(period.period.start)) – \(shortDate(period.period.end))").font(.caption).foregroundStyle(t.muted)
                    }
                }
                SpecGrid(cells: [("HOURS", hours(person.total)), ("REGULAR", hours(person.regular)), ("OVERTIME", hours(person.ot)),
                                 ("LOA DAYS", "\(person.loa ?? 0)")] + (period.canPayroll == true ? [("RATE", person.rate.map { money($0) + "/h" } ?? "No rate"), ("GROSS", person.gross.map { money($0) } ?? "—")] : []))
                if let n = notice { Notice(text: n.0, ok: n.1) }
                if period.canApprove == true && !open.isEmpty {
                    ActionButton(title: "Approve \(open.count) day\(open.count == 1 ? "" : "s")", icon: "checkmark.seal") {
                        struct R: Decodable { let approved: Int? }
                        do { let r: R = try await api.post("/api/ops/timesheets/approve", ["ids": open.map(\.id)]); notice = ("\(r.approved ?? open.count) approved.", true); await reload() }
                        catch { notice = (error.localizedDescription, false) }
                    }
                }
                SectionHead(text: "Days")
                VStack(spacing: 0) {
                    ForEach(Array(list), id: \.self) { day in
                        let x = person.days[day]
                        let hol = period.holidays.first { $0.date == day }
                        HStack(alignment: .top) {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(dayName(day) + (day == period.today ? " · today" : "")).font(.subheadline.weight(.semibold)).foregroundStyle(t.text)
                                if let hol { Text(hol.name).font(.caption).foregroundStyle(t.accent) }
                                ForEach(x?.flags ?? [], id: \.self) { f in Label(f, systemImage: "exclamationmark.triangle").font(.caption).foregroundStyle(SRTheme.standby) }
                            }
                            Spacer()
                            if let x {
                                VStack(alignment: .trailing, spacing: 4) {
                                    Text("\(hours(x.hours)) h").font(.system(size: 15, weight: .semibold, design: .monospaced)).foregroundStyle(t.text)
                                    HStack(spacing: 4) {
                                        if x.loa == true { Text("LOA").font(.system(size: 10, weight: .bold, design: .monospaced)).foregroundStyle(t.accent) }
                                        Text(tsLabel[x.status] ?? x.status.uppercased()).font(.system(size: 10, weight: .semibold, design: .monospaced)).foregroundStyle(tsColor(x.status))
                                    }
                                }
                            } else { Text("OFF").font(.system(size: 11, design: .monospaced)).foregroundStyle(t.muted) }
                        }.padding(.vertical, 10)
                        Rectangle().fill(t.border).frame(height: 1)
                    }
                }
            }.padding(16)
        }
        .background(t.canvas).navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Safety

struct SafetyForm: Decodable, Identifiable, Hashable {
    let id: String; let number: String; let kind: String; let status: String; let formDate: String?; let title: String?
    let author: String?; let jobNumber: String?; let customer: String?; let lsd: String?; let unitNo: String?
    let openActions: Int?; let signed: Int?; let crewNames: [String]?; let hazardCount: Int?; let high: Int?
    let kindLabel: String?; let severityLabel: String?
}
struct Journey: Decodable, Identifiable {
    struct Local: Decodable { let departed: String?; let eta: String?; let lastCheckin: String?; let checkInDue: String?; let back: String? }
    struct Truck: Decodable { let place: String? }
    let id: String; let name: String; let status: String; let fromLabel: String?; let toLabel: String?
    let unitNo: String?; let jobNumber: String?; let jobId: String?; let phone: String?; let overdue: Bool?; let alertLevel: Int?
    let localTimes: Local?; let truck: Truck?
}
private struct SafetyFacts: Decodable {
    struct Action: Decodable, Identifiable { let id: String; let what: String; let owner: String?; let dueDate: String?; let number: String?; let formId: String; let overdue: Bool? }
    struct Missing: Decodable, Identifiable { let bookingId: String; let number: String?; let customer: String?; let unitNo: String?; let crew: String?; var id: String { bookingId } }
    struct J: Decodable { let out: Int; let travelling: Int?; let onSite: Int?; let overdue: [Over] }
    struct Over: Decodable { let id: String }
    let daysSinceRecordable: Int?; let flhaRate30: Int?; let missingFlha: [Missing]; let openReports: [SafetyForm]; let actions: [Action]; let journeys: J
}

func safetyStatusColor(_ s: String) -> Color {
    switch s { case "open": SRTheme.urgent; case "investigating": SRTheme.standby; case "closed", "reviewed", "signed": SRTheme.active; case "submitted": SRTheme.scheduled; default: Color(hex: 0xA29D95) }
}

struct SafetyView: View {
    enum Tab: Hashable { case journeys, flha, tailgate, reports, actions }
    @Environment(API.self) private var api
    @Environment(\.srTheme) private var t
    @State private var tab: Tab = .journeys
    @State private var forms: [SafetyForm] = []
    @State private var facts: SafetyFacts?
    @State private var journeys: [Journey] = []
    @State private var loaded = false
    @State private var report: String?
    @State private var notice: (String, Bool)?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                if let f = facts {
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 1), GridItem(.flexible(), spacing: 1)], spacing: 1) {
                        Button { tab = .journeys } label: { Figure(label: f.journeys.overdue.isEmpty ? "ON THE ROAD" : "OVERDUE CHECK-IN", value: f.journeys.overdue.isEmpty ? "\(f.journeys.out)" : "\(f.journeys.overdue.count)", color: f.journeys.overdue.isEmpty ? nil : SRTheme.urgent) }.buttonStyle(.plain)
                        Button { tab = .flha } label: { Figure(label: "FLHA, 30 DAYS", value: f.flhaRate30.map { "\($0)%" } ?? "–", color: f.missingFlha.isEmpty ? nil : SRTheme.standby) }.buttonStyle(.plain)
                        Button { tab = .reports } label: { Figure(label: "OPEN REPORTS", value: "\(f.openReports.count)", color: f.openReports.isEmpty ? nil : SRTheme.standby) }.buttonStyle(.plain)
                        Figure(label: "DAYS SINCE RECORDABLE", value: f.daysSinceRecordable.map(String.init) ?? "—")
                    }.background(t.border).overlay(Rectangle().stroke(t.border))
                }
                HStack(spacing: 8) {
                    Button { report = "near_miss" } label: { Label("Near miss", systemImage: "exclamationmark.bubble").frame(maxWidth: .infinity) }
                        .buttonStyle(.bordered).buttonBorderShape(.roundedRectangle(radius: 4)).tint(t.text)
                    Button { report = "incident" } label: { Label("Incident", systemImage: "cross.case").frame(maxWidth: .infinity) }
                        .buttonStyle(.borderedProminent).buttonBorderShape(.roundedRectangle(radius: 4)).tint(SRTheme.urgent)
                }.font(.subheadline.weight(.semibold))
                if let n = notice { Notice(text: n.0, ok: n.1) }
            }.padding(.horizontal, 16).padding(.top, 8)

            FilterBar(options: (facts != nil ? [(Tab.journeys, "Journeys")] : []) + [(.flha, "Hazard assessments"), (.tailgate, "Tailgates"), (.reports, "Near misses + incidents")] + (facts != nil ? [(.actions, "Fixes")] : []), selection: $tab)

            LazyVStack(alignment: .leading, spacing: 0) {
                switch tab {
                case .journeys: journeyList
                case .actions: actionList
                default: formList
                }
            }.padding(.horizontal, 16)
        }
        .background(t.canvas)
        .navigationTitle("Safety")
        .navigationDestination(for: SafetyForm.self) { SafetyFormView(id: $0.id) }
        .sheet(item: Binding(get: { report.map { ReportKind(kind: $0) } }, set: { report = $0?.kind })) { r in
            NewSafetyReport(kind: r.kind) { msg in notice = (msg, true); Task { await load() } }
        }
        .refreshable { await load() }
        .overlay { if !loaded { ProgressView().tint(t.accent) } }
        .task { if !loaded { await load() } }
    }

    @ViewBuilder private var journeyList: some View {
        let open = journeys.filter { $0.status != "closed" }.sorted { ($0.overdue == true ? 0 : 1) < ($1.overdue == true ? 0 : 1) }
        let done = journeys.filter { $0.status == "closed" }
        Text("Check-in every 2 hours on site. A missed check-in reminds the driver, then alerts dispatch and #safety 15 minutes later.").font(.caption).foregroundStyle(t.muted).padding(.bottom, 8)
        if journeys.isEmpty { Text("Nobody is out right now. Trips start when a crew taps On my way.").font(.subheadline).foregroundStyle(t.muted) }
        ForEach(open + done) { j in
            JourneyRow(j: j) { await markSafe(j) }
            Rectangle().fill(t.border).frame(height: 1)
        }
    }

    @ViewBuilder private var actionList: some View {
        let acts = facts?.actions ?? []
        if acts.isEmpty { Text("No open corrective actions.").font(.subheadline).foregroundStyle(t.muted).padding(.vertical, 12) }
        ForEach(acts) { a in
            NavigationLink(value: forms.first { $0.id == a.formId } ?? SafetyForm(id: a.formId, number: a.number ?? "", kind: "", status: "", formDate: nil, title: nil, author: nil, jobNumber: nil, customer: nil, lsd: nil, unitNo: nil, openActions: nil, signed: nil, crewNames: nil, hazardCount: nil, high: nil, kindLabel: nil, severityLabel: nil)) {
                ListRow(bar: a.overdue == true ? SRTheme.urgent : SRTheme.standby, title: a.what, subtitle: a.owner ?? "",
                        meta: "\(a.number ?? "") · DUE \(shortDate(a.dueDate).uppercased())\(a.overdue == true ? " · PAST DUE" : "")") { EmptyView() }
            }.buttonStyle(.plain)
            Divider1()
        }
    }

    @ViewBuilder private var formList: some View {
        if tab == .flha, let m = facts?.missingFlha, !m.isEmpty {
            Notice(text: "\(m.count) crew\(m.count == 1 ? "" : "s") working today with no hazard assessment: " + m.map { "\($0.number ?? "") \($0.unitNo ?? "")" }.joined(separator: ", "), ok: false).padding(.bottom, 8)
        }
        let list = forms.filter { tab == .reports ? ["near_miss", "incident"].contains($0.kind) : $0.kind == (tab == .flha ? "flha" : "tailgate") }
        if loaded && list.isEmpty {
            Text(tab == .flha ? "No hazard assessments yet. Crews start one from a job on their day." : tab == .tailgate ? "No tailgate meetings yet." : "Nothing reported. Near misses are worth reporting: they're the free lessons.")
                .font(.subheadline).foregroundStyle(t.muted).padding(.vertical, 12)
        }
        ForEach(list) { x in
            NavigationLink(value: x) { SafetyFormRow(f: x) }.buttonStyle(.plain)
            Divider1()
        }
    }

    private func load() async {
        defer { loaded = true }
        struct FR: Decodable { let forms: [SafetyForm] }
        struct JR: Decodable { let journeys: [Journey] }
        forms = (try? await api.get("/api/ops/safety", as: FR.self))?.forms ?? []
        facts = try? await api.get("/api/ops/safety/facts", as: SafetyFacts.self)
        journeys = (try? await api.get("/api/ops/journeys", as: JR.self))?.journeys ?? []
        if facts == nil && tab == .journeys { tab = .flha }
    }
    private func markSafe(_ j: Journey) async {
        do { let _: OK? = try await api.post("/api/ops/journeys/\(j.id)/safe", [:]); notice = ("\(j.name) marked safe.", true); await load() }
        catch { notice = (error.localizedDescription, false) }
    }
}

private struct ReportKind: Identifiable { let kind: String; var id: String { kind } }

private struct JourneyRow: View {
    @Environment(\.srTheme) private var t
    let j: Journey; let safe: () async -> Void
    var body: some View {
        let lt = j.localTimes
        let (label, color): (String, Color) = j.status == "closed" ? ("BACK \(lt?.back ?? "")", t.muted)
            : j.overdue == true ? ("OVERDUE", SRTheme.urgent)
            : j.status == "on_site" ? ("ON SITE", SRTheme.active)
            : j.status == "travelling" ? ("DRIVING · ETA \(lt?.eta ?? "")", SRTheme.scheduled) : ("RETURNING · ETA \(lt?.eta ?? "")", SRTheme.scheduled)
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Circle().fill(color).frame(width: 7, height: 7)
                Text(j.name).font(.headline).foregroundStyle(t.text)
                Text(j.unitNo ?? "").font(.system(size: 12, design: .monospaced)).foregroundStyle(t.muted)
                Spacer()
                Text(label).font(.system(size: 11, weight: .semibold, design: .monospaced)).foregroundStyle(color)
            }
            Text("\(j.fromLabel ?? "") → \(j.toLabel ?? "")").font(.subheadline).foregroundStyle(t.text.opacity(0.85)).fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 12) {
                if j.status != "closed" { Text("CHECK IN BY \(lt?.checkInDue ?? "—")").foregroundStyle(j.overdue == true ? SRTheme.urgent : t.muted) }
                Text("LAST \(lt?.lastCheckin ?? "—")")
                if let n = j.jobNumber { Text(n) }
            }.font(.system(size: 11, design: .monospaced)).foregroundStyle(t.muted)
            if let p = j.truck?.place { Text("Truck GPS: \(p)").font(.caption).foregroundStyle(t.muted) }
            if (j.alertLevel ?? 0) >= 2 && j.status != "closed" { Text("Dispatch alerted").font(.caption.weight(.semibold)).foregroundStyle(SRTheme.urgent) }
            if j.status != "closed" {
                HStack(spacing: 8) {
                    if let ph = j.phone, let u = URL(string: "tel:\(ph.filter { $0.isNumber })") {
                        Link(destination: u) { Label("Call", systemImage: "phone").frame(maxWidth: .infinity) }.buttonStyle(.bordered).buttonBorderShape(.roundedRectangle(radius: 4)).tint(t.text)
                    }
                    if j.overdue == true {
                        Button { Task { await safe() } } label: { Label("Reached them: safe", systemImage: "checkmark.shield").frame(maxWidth: .infinity) }
                            .buttonStyle(.borderedProminent).buttonBorderShape(.roundedRectangle(radius: 4)).tint(t.accent)
                    }
                }.font(.subheadline.weight(.semibold))
            }
        }.padding(.vertical, 12)
    }
}

private struct SafetyFormRow: View {
    @Environment(\.srTheme) private var t
    let f: SafetyForm
    var body: some View {
        let incident = ["near_miss", "incident"].contains(f.kind)
        let title = f.kind == "flha" ? "\(f.jobNumber ?? "") · \(f.customer ?? "")" : (f.title ?? "")
        var meta = [f.number, shortDate(f.formDate).uppercased()]
        if f.kind == "flha" { meta += [f.lsd, f.unitNo, "\(f.hazardCount ?? 0) HAZARDS" + ((f.high ?? 0) > 0 ? " · \(f.high!) HIGH" : "")].compactMap { $0 } }
        if incident { meta.append((f.author ?? "").uppercased()) } else { meta.append("\(f.signed ?? 0) SIGNED") }
        return ListRow(bar: safetyStatusColor(f.status), title: title, subtitle: f.kind == "incident" ? (f.severityLabel ?? "") : (f.kind == "flha" ? (f.crewNames ?? []).prefix(3).joined(separator: ", ") : (f.kindLabel ?? "")), meta: meta.filter { !$0.isEmpty }.joined(separator: " · ")) {
            VStack(alignment: .trailing, spacing: 2) {
                Text(f.status.uppercased()).font(.system(size: 10, weight: .semibold, design: .monospaced)).foregroundStyle(safetyStatusColor(f.status))
                if let o = f.openActions, o > 0 { Text("\(o) FIX\(o > 1 ? "ES" : "")").font(.system(size: 10, design: .monospaced)).foregroundStyle(t.muted) }
            }
        }
    }
}

/// One form. Its `data` blob differs by kind, so it is read loosely.
struct SafetyFormView: View {
    @Environment(API.self) private var api
    @Environment(\.srTheme) private var t
    let id: String
    @State private var f: [String: Any]?
    @State private var note = ""
    @State private var root = ""
    @State private var notice: (String, Bool)?

    var body: some View {
        ScrollView {
            if let f {
                let kind = f["kind"] as? String ?? ""
                let status = f["status"] as? String ?? ""
                let D = f["data"] as? [String: Any] ?? [:]
                let incident = ["near_miss", "incident"].contains(kind)
                let canReview = f["can_review"] as? Bool ?? false
                VStack(alignment: .leading, spacing: 14) {
                    HStack(alignment: .firstTextBaseline) {
                        Text((kind == "incident" ? "INCIDENT · \(f["severity_label"] as? String ?? "")" : (f["kind_label"] as? String ?? "")).uppercased())
                            .font(.system(size: 11, weight: .semibold, design: .monospaced)).tracking(1).foregroundStyle(t.accent)
                        Spacer()
                        Text(status.uppercased()).font(.system(size: 11, weight: .semibold, design: .monospaced)).foregroundStyle(safetyStatusColor(status))
                    }
                    Text(f["number"] as? String ?? "").font(.system(size: 28, weight: .semibold, design: .monospaced)).foregroundStyle(t.text)
                    let place = [f["job_number"], f["customer"], f["lsd"] ?? f["location"], f["unit_no"]].compactMap { ($0 as? String).flatMap { $0.isEmpty ? nil : $0 } }
                    if !place.isEmpty { Text(place.joined(separator: " · ")).font(.subheadline).foregroundStyle(t.muted) }
                    Text("\(shortDate(f["form_date"] as? String)) · by \(f["author"] as? String ?? "")").font(.system(size: 11, design: .monospaced)).foregroundStyle(t.muted)

                    if kind == "flha" {
                        SectionHead(text: "Task")
                        Text(D["task"] as? String ?? "—").foregroundStyle(t.text)
                        let hz = f["hazards"] as? [[String: Any]] ?? []
                        if !hz.isEmpty {
                            SectionHead(text: "Hazards and controls")
                            ForEach(hz.indices, id: \.self) { i in
                                let h = hz[i]; let risk = h["risk"] as? String ?? ""
                                HStack(alignment: .top) {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(h["hazard"] as? String ?? "").font(.subheadline.weight(.semibold)).foregroundStyle(t.text)
                                        Text(h["controls"] as? String ?? "").font(.caption).foregroundStyle(t.muted)
                                    }
                                    Spacer()
                                    Text(risk.uppercased()).font(.system(size: 10, weight: .semibold, design: .monospaced))
                                        .foregroundStyle(risk == "high" ? SRTheme.urgent : risk == "medium" ? SRTheme.standby : SRTheme.active)
                                }.padding(.vertical, 4)
                            }
                        }
                        if let ppe = D["ppe"] as? [String], !ppe.isEmpty { SectionHead(text: "PPE"); Text(ppe.joined(separator: " · ")).font(.subheadline).foregroundStyle(t.text) }
                        if let ck = D["checks"] as? [String: String], !ck.isEmpty {
                            SectionHead(text: "Checks")
                            ForEach(ck.keys.sorted(), id: \.self) { q in
                                HStack { Text(q).font(.subheadline).foregroundStyle(t.text); Spacer()
                                    Text((ck[q] ?? "").uppercased()).font(.system(size: 11, weight: .semibold, design: .monospaced)).foregroundStyle(ck[q] == "no" ? SRTheme.urgent : ck[q] == "yes" ? SRTheme.active : t.muted) }
                            }
                        }
                    }
                    if kind == "tailgate" {
                        SectionHead(text: D["topic"] as? String ?? "Tailgate")
                        Text(D["notes"] as? String ?? "").foregroundStyle(t.text)
                        if let q = D["questions"] as? String, !q.isEmpty { Text("Raised: \(q)").font(.subheadline).foregroundStyle(t.muted) }
                    }
                    if incident {
                        SectionHead(text: "What happened")
                        Text(D["what"] as? String ?? "").foregroundStyle(t.text)
                        let facts: [(String, String)] = [("COULD HAVE", "could"), ("PEOPLE", "people"), ("INJURY", "injury"), ("TREATMENT", "treatment"), ("SUBSTANCE", "spill_substance"), ("VOLUME", "spill_volume"), ("OPERATOR TOLD", "operator_told"), ("DONE RIGHT AWAY", "immediate"), ("SUGGESTED FIX", "fix"), ("ROOT CAUSE", "root_cause")]
                            .compactMap { l, k in (D[k] as? String).flatMap { $0.isEmpty ? nil : (l, $0) } }
                        if !facts.isEmpty { SpecGrid(cells: facts) }
                    }
                    let photos = (f["photos"] as? [[String: Any]] ?? []).compactMap { dataImage($0["data"] as? String) }
                    if !photos.isEmpty {
                        SectionHead(text: "Photos")
                        ScrollView(.horizontal) { HStack { ForEach(photos.indices, id: \.self) { Image(uiImage: photos[$0]).resizable().scaledToFill().frame(width: 140, height: 140).clipped() } } }
                    }
                    let crew = f["crew"] as? [[String: Any]] ?? []
                    if !incident && !crew.isEmpty {
                        SectionHead(text: "Signed by")
                        ForEach(crew.indices, id: \.self) { i in
                            let c = crew[i]; let sig = dataImage(c["signature"] as? String)
                            HStack {
                                Text(c["name"] as? String ?? "").font(.subheadline).foregroundStyle(t.text)
                                Spacer()
                                if let sig { Image(uiImage: sig).resizable().scaledToFit().frame(height: 28).colorInvert().opacity(0.85) }
                                else { Text("NOT SIGNED").font(.system(size: 10, design: .monospaced)).foregroundStyle(SRTheme.standby) }
                            }.padding(.vertical, 2)
                        }
                    }
                    let acts = f["actions"] as? [[String: Any]] ?? []
                    if incident || !acts.isEmpty {
                        SectionHead(text: "Corrective actions")
                        if acts.isEmpty { Text("None yet.").font(.subheadline).foregroundStyle(t.muted) }
                        ForEach(acts.indices, id: \.self) { i in
                            let a = acts[i]; let done = !((a["done_at"] as? String) ?? "").isEmpty
                            Button {
                                guard canReview, let aid = a["id"] as? String else { return }
                                Task { do { let _: OK? = try await api.patch("/api/ops/safety/actions/\(aid)", ["done": !done]); await load() } catch { notice = (error.localizedDescription, false) } }
                            } label: {
                                HStack(alignment: .top) {
                                    Image(systemName: done ? "checkmark.square.fill" : "square").foregroundStyle(done ? SRTheme.active : t.muted)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(a["what"] as? String ?? "").font(.subheadline).foregroundStyle(t.text).strikethrough(done)
                                        Text("\(a["owner"] as? String ?? "") · due \(shortDate(a["due_date"] as? String))").font(.caption).foregroundStyle(t.muted)
                                    }
                                    Spacer()
                                }
                            }.buttonStyle(.plain)
                        }
                    }
                    if let n = notice { Notice(text: n.0, ok: n.1) }
                    if canReview {
                        SectionHead(text: "Supervisor review")
                        if let by = f["reviewed_by"] as? String, !by.isEmpty { Text("\(by) · \(shortDate(f["reviewed_at"] as? String))").font(.caption).foregroundStyle(t.muted) }
                        if incident { field("Root cause: why it happened, not just what", $root) }
                        field("Note", $note)
                        if incident {
                            HStack(spacing: 8) {
                                ActionButton(title: "Save", icon: "tray.and.arrow.down", primary: false) { await review("investigating") }
                                if status != "closed" { ActionButton(title: "Close it", icon: "checkmark.seal") { await review("closed") } }
                            }
                        } else {
                            ActionButton(title: status == "reviewed" ? "Save note" : "Mark reviewed", icon: "checkmark.seal") { await review(nil) }
                        }
                    }
                }.padding(16)
            } else { ProgressView().tint(t.accent).padding(40).frame(maxWidth: .infinity) }
        }
        .background(t.canvas).navigationBarTitleDisplayMode(.inline)
        .task { await load() }
    }

    private func field(_ placeholder: String, _ text: Binding<String>) -> some View {
        TextField(placeholder, text: text, axis: .vertical).lineLimit(2...5).font(.subheadline).foregroundStyle(t.text)
            .padding(10).background(t.surface).overlay(Rectangle().stroke(t.border))
    }
    private func load() async {
        guard let x = try? await api.json("/api/ops/safety/\(id)") else { return }
        f = x; note = x["review_note"] as? String ?? ""; root = (x["data"] as? [String: Any])?["root_cause"] as? String ?? ""
    }
    private func review(_ status: String?) async {
        var body: [String: Any] = ["note": note, "root_cause": root]
        if let status { body["status"] = status }
        do { let _: OK? = try await api.post("/api/ops/safety/\(id)/review", body); notice = ("Saved.", true); await load() }
        catch { notice = (error.localizedDescription, false) }
    }
}

private func dataImage(_ s: String?) -> UIImage? {
    guard let s, let comma = s.firstIndex(of: ","), let data = Data(base64Encoded: String(s[s.index(after: comma)...])) else { return nil }
    return UIImage(data: data)
}

/// Near miss or incident, same fields as the web form; photos and the crew sign-off stay on the web/tailgate flow for now.
struct NewSafetyReport: View {
    @Environment(API.self) private var api
    @Environment(\.srTheme) private var t
    @Environment(\.dismiss) private var dismiss
    let kind: String; let done: (String) -> Void
    @State private var severity = "first_aid"
    @State private var location = ""
    @State private var when = Date()
    @State private var what = ""
    @State private var could = ""
    @State private var people = ""
    @State private var injury = ""
    @State private var treatment = ""
    @State private var immediate = ""
    @State private var fix = ""
    @State private var substance = ""
    @State private var volume = ""
    @State private var operatorTold = ""
    @State private var anonymous = false
    @State private var busy = false
    @State private var error: String?
    private let severities: [(String, String)] = [("first_aid", "First aid"), ("medical_aid", "Medical aid"), ("lost_time", "Lost time"), ("property", "Damage"), ("spill", "Spill"), ("vehicle", "Vehicle")]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text(kind == "near_miss" ? "Nobody got hurt, but it could have gone differently. Reporting it is how the next one gets prevented." : "Someone was hurt, equipment was damaged, something spilled, or a vehicle was involved.")
                        .font(.subheadline).foregroundStyle(t.muted)
                    if kind == "incident" { label("What kind"); Chips(options: severities, selection: $severity).padding(.horizontal, -16) }
                    DatePicker("When", selection: $when).font(.subheadline).foregroundStyle(t.text)
                    input("Where: LSD, lease road, yard", $location)
                    input("What happened, in plain words", $what, lines: 4)
                    if kind == "near_miss" { input("What could have happened", $could) }
                    if kind == "incident" {
                        input("People involved or hurt", $people)
                        if ["first_aid", "medical_aid", "lost_time"].contains(severity) { input("Injury", $injury); input("Treatment", $treatment) }
                        if severity == "spill" {
                            input("Substance: produced water, crude, emulsion", $substance); input("Roughly how much", $volume)
                            Notice(text: "Tell the operator right away. Releases on a licensed site may have to be reported to the AER; the operator usually files it.", ok: false)
                        }
                        label("Operator or customer told?")
                        Chips(options: [("yes", "Yes"), ("no", "Not yet")], selection: $operatorTold).padding(.horizontal, -16)
                    }
                    input("What you did right away", $immediate)
                    input("How do we stop it happening again?", $fix)
                    if kind == "near_miss" { Toggle("Don't put my name on it", isOn: $anonymous).font(.subheadline).tint(t.accent) }
                    if let error { Notice(text: error, ok: false) }
                }.padding(16)
            }
            .background(t.canvas)
            .navigationTitle(kind == "near_miss" ? "Near miss" : "Report an incident").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button(busy ? "Sending…" : "Send") { Task { await send() } }.disabled(busy || what.trimmingCharacters(in: .whitespaces).isEmpty) }
            }
        }
    }
    private func label(_ s: String) -> some View { Text(s.uppercased()).font(.system(size: 11, weight: .semibold, design: .monospaced)).tracking(1).foregroundStyle(t.muted) }
    private func input(_ p: String, _ b: Binding<String>, lines: Int = 1) -> some View {
        TextField(p, text: b, axis: .vertical).lineLimit(lines...max(lines, 6)).font(.subheadline).foregroundStyle(t.text)
            .padding(10).background(t.surface).overlay(Rectangle().stroke(t.border))
    }
    private func send() async {
        busy = true; defer { busy = false }
        let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd'T'HH:mm"
        let data: [String: Any] = ["what": what, "could": could, "people": people, "injury": injury, "treatment": treatment, "immediate": immediate, "fix": fix,
                                   "spill_substance": substance, "spill_volume": volume, "operator_told": operatorTold, "anonymous": anonymous]
        struct R: Decodable { let number: String? }
        do {
            let r: R = try await api.post("/api/ops/safety", ["client_id": UUID().uuidString, "kind": kind, "severity": kind == "incident" ? severity : "near_miss",
                                                              "location": location, "happened_at": f.string(from: when), "photos": [], "crew": [], "data": data])
            UIImpactFeedbackGenerator(style: .rigid).impactOccurred()
            done("\(r.number ?? "Report") sent. The office has been told."); dismiss()
        } catch { self.error = error.localizedDescription }
    }
}

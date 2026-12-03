// Jobs: every job for office roles (/api/ops/jobs), the crew member's own sheet for crews (/api/ops/sheets).
// Tap a job for its detail (/api/ops/jobs/:id): scope, site, contact, crew and trucks, and its timeline.
import SwiftUI

struct JobListItem: Decodable, Identifiable, Hashable {
    let id: String
    let number: String
    let title: String
    let status: String
    let priority: String?
    let reqDate: String?
    let reqStart: String?
    let customer: String?
    let lsd: String?
    let siteName: String?
    let units: String?
}
private struct JobsResponse: Decodable { let today: String?; let jobs: [JobListItem] }

struct JobDetail: Decodable {
    struct Job: Decodable {
        let id: String, number: String, title: String, status: String
        let scope: String?, reqDate: String?, reqStart: String?, hours: Double?, po: String?
        let customer: String?, siteName: String?, lsd: String?, lat: Double?, lon: Double?
        let accessNotes: String?, contactName: String?, contactPhone: String?
    }
    struct Booking: Decodable, Identifiable {
        let id: String; let unitNo: String?; let startAt: String?; let endAt: String?
        let crew: [Crew]?
        struct Crew: Decodable { let name: String? }
    }
    struct Event: Decodable, Identifiable { let id: Int; let at: String; let title: String; let body: String?; let actor: String? }
    let job: Job
    let bookings: [Booking]?
    let timeline: [Event]?
}

enum JobFilter: String, CaseIterable { case today = "Today", open = "Open", needsTruck = "Needs a truck", done = "Done" }

struct JobsView: View {
    @Environment(API.self) private var api
    @Environment(Session.self) private var session
    @Environment(\.srTheme) private var t
    @State private var jobs: [JobListItem] = []
    @State private var today = ""
    @State private var filter: JobFilter = .today
    @State private var query = ""
    @State private var loaded = false

    private var isCrew: Bool { session.role == "field" }
    private var shown: [JobListItem] {
        jobs.filter { j in
            let q = query.lowercased()
            let matches = q.isEmpty || [j.number, j.customer ?? "", j.title, j.lsd ?? "", j.siteName ?? ""].contains { $0.lowercased().contains(q) }
            guard matches else { return false }
            if isCrew { return true }
            switch filter {
            case .today: return j.reqDate == today
            case .open: return !["done", "invoiced", "cancelled", "complete"].contains(j.status)
            case .needsTruck: return j.status == "requested"
            case .done: return ["done", "invoiced", "complete"].contains(j.status)
            }
        }
        .sorted { ($0.reqDate ?? "", $0.reqStart ?? "") < ($1.reqDate ?? "", $1.reqStart ?? "") }
    }

    var body: some View {
        RootStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    if !isCrew {
                        ScrollView(.horizontal) {
                            HStack(spacing: 6) {
                                ForEach(JobFilter.allCases, id: \.self) { f in
                                    Button { withAnimation(.spring(response: 0.24, dampingFraction: 0.92)) { filter = f } } label: {
                                        Text(f.rawValue.uppercased()).font(.system(size: 11, weight: .semibold, design: .monospaced)).tracking(0.8)
                                            .padding(.horizontal, 10).padding(.vertical, 7)
                                            .foregroundStyle(filter == f ? t.canvas : t.muted)
                                            .background(filter == f ? t.accent : t.surface, in: .rect(cornerRadius: 4))
                                            .overlay(RoundedRectangle(cornerRadius: 4).stroke(t.border))
                                    }.buttonStyle(.plain)
                                }
                            }.padding(.horizontal, 16).padding(.vertical, 10)
                        }.scrollIndicators(.hidden)
                    }
                    Text("\(shown.count) \(shown.count == 1 ? "JOB" : "JOBS")").font(.system(size: 11, weight: .semibold, design: .monospaced)).tracking(1).foregroundStyle(t.muted)
                        .padding(.horizontal, 16).padding(.bottom, 6)
                    ForEach(shown) { j in
                        NavigationLink(value: j.id) { JobRow(job: j) }.buttonStyle(.plain)
                        Rectangle().fill(t.border).frame(height: 1).padding(.leading, 16)
                    }
                    if loaded && shown.isEmpty {
                        Text(isCrew ? "No jobs on your sheet today." : "No jobs match.").foregroundStyle(t.muted).padding(16)
                    }
                }
            }
            .background(t.canvas)
            .navigationTitle("Jobs")
            .toolbarColorScheme(t.mode == .night ? .dark : .light, for: .navigationBar)
            .searchable(text: $query, prompt: "Job, customer, LSD")
            .navigationDestination(for: String.self) { JobDetailView(jobId: $0) }
            .refreshable { await load() }
            .overlay { if !loaded { ProgressView().tint(t.accent) } }
        }
        .task { await load() }
    }

    private func load() async {
        defer { loaded = true }
        if isCrew {
            let d = localDay(.now)
            let stops = (try? await api.get("/api/ops/sheets?date=\(d)", as: SheetsResponse.self))?.sheets.first?.stops ?? []
            jobs = stops.map { JobListItem(id: $0.jobId, number: $0.number, title: $0.title, status: "scheduled", priority: nil,
                                           reqDate: dayOf($0.startAt), reqStart: hhmm($0.startAt), customer: $0.customer, lsd: $0.lsd, siteName: $0.siteName, units: $0.unitNo) }
        } else if let r = try? await api.get("/api/ops/jobs", as: JobsResponse.self) {
            jobs = r.jobs; today = r.today ?? ""
        }
    }
}

struct JobRow: View {
    @Environment(\.srTheme) private var t
    let job: JobListItem
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Rectangle().fill(SR.status(job.status)).frame(width: 3)
            VStack(alignment: .leading, spacing: 4) {
                Text(job.customer ?? "No customer").font(.system(size: 17, weight: .semibold)).foregroundStyle(t.text)
                    .lineLimit(2).fixedSize(horizontal: false, vertical: true)
                Text(job.title).font(.subheadline).foregroundStyle(t.muted).lineLimit(1)
                HStack(spacing: 8) {
                    Text(job.number).foregroundStyle(t.accent)
                    if let l = job.lsd, !l.isEmpty { Text(l) }
                    if let u = job.units, !u.isEmpty { Text(u) }
                    Spacer()
                    Text("\(shortDay(job.reqDate)) \(job.reqStart ?? "")")
                }
                .font(.system(size: 11, weight: .medium, design: .monospaced)).foregroundStyle(t.muted)
                Text(job.status.replacingOccurrences(of: "_", with: " ").uppercased())
                    .font(.system(size: 10, weight: .semibold, design: .monospaced)).tracking(0.8).foregroundStyle(SR.status(job.status))
            }
        }
        .padding(.horizontal, 16).padding(.vertical, 12)
        .contentShape(.rect)
    }
    private func shortDay(_ d: String?) -> String {
        guard let d, d.count >= 10 else { return "" }
        let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"
        guard let date = f.date(from: d) else { return d }
        return date.formatted(.dateTime.month(.abbreviated).day())
    }
}

struct JobDetailView: View {
    @Environment(API.self) private var api
    @Environment(\.srTheme) private var t
    let jobId: String
    @State private var detail: JobDetail?
    @State private var error: String?

    var body: some View {
        ScrollView {
            if let d = detail {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(d.job.number).font(.system(size: 12, weight: .semibold, design: .monospaced)).foregroundStyle(t.accent)
                            Spacer()
                            Text(d.job.status.replacingOccurrences(of: "_", with: " ").uppercased()).font(.system(size: 11, weight: .semibold, design: .monospaced)).foregroundStyle(SR.status(d.job.status))
                        }
                        Text(d.job.customer ?? "").font(.system(size: 26, weight: .semibold)).foregroundStyle(t.text)
                        Text(d.job.title).font(.body).foregroundStyle(t.text)
                        if let s = d.job.scope, !s.isEmpty { Text(s).font(.subheadline).foregroundStyle(t.muted) }
                    }
                    grid(d.job)
                    if let n = d.job.accessNotes, !n.isEmpty {
                        Label(n, systemImage: "exclamationmark.triangle").font(.footnote).foregroundStyle(SRTheme.standby)
                    }
                    HStack(spacing: 10) {
                        if let p = d.job.contactPhone, let u = URL(string: "tel:\(p.filter(\.isNumber))") {
                            Link(destination: u) { Label("Call \(d.job.contactName?.components(separatedBy: " ").first ?? "contact")", systemImage: "phone").frame(maxWidth: .infinity, minHeight: 46) }
                                .foregroundStyle(t.text).overlay(RoundedRectangle(cornerRadius: 4).stroke(t.border)).background(t.surface, in: .rect(cornerRadius: 4))
                        }
                        if let la = d.job.lat, let lo = d.job.lon, let u = URL(string: "maps://?daddr=\(la),\(lo)&dirflg=d") {
                            Link(destination: u) { Label("Directions", systemImage: "arrow.triangle.turn.up.right.diamond").frame(maxWidth: .infinity, minHeight: 46) }
                                .foregroundStyle(t.canvas).background(t.accent, in: .rect(cornerRadius: 4))
                        }
                    }.font(.subheadline.weight(.semibold))
                    if let b = d.bookings, !b.isEmpty {
                        section("TRUCKS, CREW AND LOAD")
                        ForEach(b) { bk in LoadoutCard(bookingId: bk.id) }
                    }
                    NotesThread(entity: "job", id: jobId, title: "Job thread",
                                hint: "For the crew and dispatch on this job: gate codes, changes, what the foreman said.",
                                quick: ["Access", "Change", "Hazard", "Tip"])
                    if let tl = d.timeline, !tl.isEmpty {
                        section("TIMELINE")
                        ForEach(tl) { e in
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
                .padding(16)
            } else if let error {
                ContentUnavailableView("Job didn't load", systemImage: "exclamationmark.triangle", description: Text(error))
            } else { ProgressView().tint(t.accent).padding(40).frame(maxWidth: .infinity) }
        }
        .background(t.canvas)
        .navigationBarTitleDisplayMode(.inline)
        .task {
            do { detail = try await api.get("/api/ops/jobs/\(jobId)") } catch { self.error = error.localizedDescription }
        }
    }

    private func section(_ s: String) -> some View {
        Text(s).font(.system(size: 11, weight: .semibold, design: .monospaced)).tracking(1.2).foregroundStyle(t.muted).padding(.top, 4)
    }
    private func grid(_ j: JobDetail.Job) -> some View {
        let cells: [(String, String)] = [
            ("WHEN", "\(j.reqDate ?? "") \(j.reqStart ?? "")"), ("HOURS", j.hours.map { String(format: "%.0f", $0) } ?? "—"),
            ("SITE", j.siteName ?? "—"), ("LSD", j.lsd ?? "—"), ("PO", (j.po ?? "").isEmpty ? "—" : j.po!), ("CONTACT", j.contactName ?? "—")]
        return LazyVGrid(columns: [GridItem(.flexible(), spacing: 1), GridItem(.flexible(), spacing: 1)], spacing: 1) {
            ForEach(cells, id: \.0) { c in
                VStack(alignment: .leading, spacing: 3) {
                    Text(c.0).font(.system(size: 10, weight: .semibold, design: .monospaced)).tracking(1).foregroundStyle(t.muted)
                    Text(c.1).font(.system(size: 14, weight: .medium, design: .monospaced)).foregroundStyle(t.text).lineLimit(2)
                }
                .padding(12).frame(maxWidth: .infinity, minHeight: 58, alignment: .topLeading).background(t.surface)
            }
        }
        .background(t.border).overlay(Rectangle().stroke(t.border))
    }
}

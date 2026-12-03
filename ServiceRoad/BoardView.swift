// The dispatch board: every truck as a card with today's run on a timeline, jobs still waiting for a truck on top,
// and a live scoreboard. Data is /api/ops/board, the same board the web app uses; role rules stay on the server.
import SwiftUI

struct Board: Decodable {
    struct Settings: Decodable { let dayStart: Double?; let dayEnd: Double? }
    struct Unit: Decodable, Identifiable, Hashable {
        let id: String
        let unitNo: String
        let type: String
        let yard: String?
        let make: String?
        let model: String?
        let status: String
        let statusNote: String?
        let hours: Double?
    }
    struct Need: Decodable, Hashable { let type: String; let qty: Int; let booked: Int }
    struct Crew: Decodable, Hashable { let name: String? }
    struct Booking: Decodable, Identifiable, Hashable {
        let id: String
        let unitId: String?
        let jobId: String?
        let kind: String?
        let startAt: String
        let endAt: String
        let note: String?
        let number: String?
        let title: String?
        let jobStatus: String?
        let customer: String?
        let lsd: String?
        let siteName: String?
        let crew: [Crew]?
    }
    struct Job: Decodable, Identifiable, Hashable {
        let id: String
        let number: String
        let title: String
        let scope: String?
        let status: String
        let priority: String?
        let reqDate: String?
        let reqStart: String?
        let hours: Double?
        let needs: [Need]?
        let customer: String?
        let lsd: String?
        let siteName: String?
    }
    struct Person: Decodable, Identifiable, Hashable {
        let id: String
        let name: String
        let position: String?
        let status: String?
        let hours: Double?
    }
    let date: String
    let settings: Settings?
    let units: [Unit]
    let people: [Person]
    let bookings: [Booking]
    let jobs: [Job]
}

struct BoardView: View {
    @Environment(API.self) private var api
    @State private var board: Board?
    @State private var error: String?
    @State private var filter = "all"
    @State private var openUnit: Board.Unit?
    @State private var openJob: Board.Job?

    private var day: String { board?.date ?? "" }
    private var start: Double { board?.settings?.dayStart ?? 5 }
    private var end: Double { board?.settings?.dayEnd ?? 21 }

    private func runs(_ u: Board.Unit) -> [Board.Booking] {
        (board?.bookings ?? []).filter { $0.unitId == u.id && dayOf($0.startAt) <= day && dayOf($0.endAt) >= day }
            .sorted { $0.startAt < $1.startAt }
    }
    private var waiting: [Board.Job] {
        (board?.jobs ?? []).filter { j in (j.needs ?? []).contains { $0.booked < $0.qty } && !["done", "invoiced", "cancelled"].contains(j.status) }
            .sorted { ($0.reqDate ?? "", $0.reqStart ?? "") < ($1.reqDate ?? "", $1.reqStart ?? "") }
    }
    private var types: [String] { Array(Set((board?.units ?? []).map(\.type))).sorted() }
    private var shown: [Board.Unit] {
        (board?.units ?? []).filter { filter == "all" || $0.type == filter }
            .sorted { (runs($0).isEmpty ? 1 : 0, $0.unitNo) < (runs($1).isEmpty ? 1 : 0, $1.unitNo) }
    }
    private var working: Int { (board?.units ?? []).filter { u in runs(u).contains { $0.kind != "maintenance" } }.count }
    private var down: Int { (board?.units ?? []).filter { u in u.status != "active" || runs(u).contains { $0.kind == "maintenance" } }.count }

    var body: some View {
        RootStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 18, pinnedViews: [.sectionHeaders]) {
                    scoreboard
                    if !waiting.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack { Kicker(text: "On the wire · needs a truck", color: SR.warn); Spacer(); Text("\(waiting.count)").font(SR.mono(12)).foregroundStyle(SR.warn) }
                                .padding(.horizontal, 20)
                            ScrollView(.horizontal) {
                                LazyHStack(spacing: 12) {
                                    ForEach(waiting) { j in
                                        Button { SR.tap(); openJob = j } label: { WaitingCard(job: j) }.buttonStyle(.plain)
                                    }
                                }.padding(.horizontal, 20).scrollTargetLayout()
                            }
                            .scrollIndicators(.hidden).scrollTargetBehavior(.viewAligned)
                        }
                    }
                    Section {
                        ForEach(shown) { u in
                            Button { SR.tap(); openUnit = u } label: { TruckRow(unit: u, runs: runs(u), day: day, start: start, end: end) }
                                .buttonStyle(.plain).padding(.horizontal, 16)
                        }
                    } header: { filters }
                }
                .padding(.bottom, 30)
            }
            .background(SR.ink)
            .refreshable { await load() }
            .navigationTitle("Board")
            .toolbarBackground(SR.ink, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .overlay { if board == nil { if let error { ContentUnavailableView("Board didn't load", systemImage: "exclamationmark.triangle", description: Text(error)) } else { ProgressView().tint(SR.copper) } } }
            .sheet(item: $openUnit) { u in TruckSheet(unit: u, runs: runs(u), day: day).presentationDetents([.medium, .large]).presentationBackground(SR.ink) }
            .sheet(item: $openJob) { j in JobSheet(job: j).presentationDetents([.medium, .large]).presentationBackground(SR.ink) }
        }
        .task { await load() }
    }

    private var scoreboard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Circle().fill(SR.go).frame(width: 8, height: 8).symbolEffect(.pulse)
                    .phaseAnimator([1.0, 0.35]) { v, p in v.opacity(p) } animation: { _ in .easeInOut(duration: 0.9) }
                Kicker(text: "Live · \(dateLabel)", color: SR.go)
            }
            HStack(alignment: .firstTextBaseline, spacing: 0) {
                Score(value: "\(working)", of: "/\(board?.units.count ?? 0)", label: "Trucks out", color: SR.text)
                Spacer()
                Score(value: "\(waiting.count)", of: nil, label: "Need a truck", color: waiting.isEmpty ? SR.text : SR.warn)
                Spacer()
                Score(value: "\(down)", of: nil, label: "Down", color: down == 0 ? SR.text : SR.stop)
            }
        }
        .padding(18)
        .background(LinearGradient(colors: [SR.copperLo.opacity(0.28), SR.panel], startPoint: .topLeading, endPoint: .bottomTrailing), in: .rect(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(SR.copper.opacity(0.25)))
        .padding(.horizontal, 16).padding(.top, 6)
    }

    private var dateLabel: String {
        let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"
        guard let d = f.date(from: day) else { return day }
        return d.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day())
    }

    private var filters: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(["all"] + types, id: \.self) { t in
                    Button { SR.tap(); withAnimation(.snappy) { filter = t } } label: {
                        Text(t == "all" ? "All trucks" : t.capitalized)
                            .font(.subheadline.weight(.semibold))
                            .padding(.horizontal, 14).padding(.vertical, 8)
                            .foregroundStyle(filter == t ? SR.ink : SR.text)
                            .background(filter == t ? SR.copper : SR.panel2, in: .capsule)
                    }.buttonStyle(.plain)
                }
            }.padding(.horizontal, 16).padding(.vertical, 10)
        }
        .scrollIndicators(.hidden)
        .background(SR.ink)
    }

    private func load() async {
        do { board = try await api.get("/api/ops/board"); error = nil } catch { self.error = error.localizedDescription }
    }
}

private struct Score: View {
    let value: String; let of: String?; let label: String; let color: Color
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(alignment: .firstTextBaseline, spacing: 1) {
                Text(value).font(SR.display(52)).foregroundStyle(color).contentTransition(.numericText())
                if let of { Text(of).font(SR.display(24, .bold)).foregroundStyle(SR.muted) }
            }
            Text(label.uppercased()).font(SR.mono(10)).tracking(1.2).foregroundStyle(SR.muted)
        }
    }
}

private struct WaitingCard: View {
    let job: Board.Job
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(job.number).font(SR.mono(12)).foregroundStyle(SR.copper)
                Spacer()
                if job.priority == "urgent" || job.priority == "high" { StatusPill(label: job.priority ?? "", color: SR.stop) }
            }
            Text(job.customer ?? "").font(SR.display(24, .bold)).foregroundStyle(SR.text).lineLimit(1)
            Text(job.title).font(.subheadline).foregroundStyle(SR.muted).lineLimit(2).frame(maxWidth: .infinity, alignment: .leading)
            Spacer(minLength: 0)
            HStack(spacing: 6) {
                ForEach(job.needs ?? [], id: \.self) { n in
                    Text("\(n.qty - n.booked)× \(n.type)").font(SR.mono(11)).foregroundStyle(SR.warn)
                        .padding(.horizontal, 8).padding(.vertical, 4).background(SR.warn.opacity(0.12), in: .capsule)
                }
                Spacer()
                Text(hhmm(job.reqStart)).font(SR.mono(12)).foregroundStyle(SR.text)
            }
        }
        .frame(width: 250, height: 150)
        .srCard()
    }
}

/// One truck: unit number big, type and yard, then today's run as blocks on a 5am–9pm line.
struct TruckRow: View {
    let unit: Board.Unit
    let runs: [Board.Booking]
    let day: String
    let start: Double
    let end: Double
    private var isDown: Bool { unit.status != "active" || runs.contains { $0.kind == "maintenance" } }
    private var current: Board.Booking? { runs.first { $0.kind != "maintenance" } }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(unit.unitNo).font(SR.display(30)).foregroundStyle(isDown ? SR.muted : SR.text)
                Text("\(unit.type.capitalized) · \(unit.make ?? "") \(unit.model ?? "")").font(.system(size: 12, design: .monospaced)).foregroundStyle(SR.muted).lineLimit(1)
                Spacer(minLength: 6)
                if isDown { StatusPill(label: "Down", color: SR.stop) }
                else if let c = current { StatusPill(label: c.jobStatus ?? "booked", color: SR.status(c.jobStatus)) }
                else { StatusPill(label: "Open", color: SR.muted) }
            }
            Text(current?.customer ?? (isDown ? (runs.first?.note ?? unit.statusNote ?? "Out of service") : "Open today"))
                .font(.headline).foregroundStyle(isDown ? SR.muted : SR.text).lineLimit(2).fixedSize(horizontal: false, vertical: true)
            Timeline(runs: runs, day: day, start: start, end: end)
        }
        .srCard()
        .opacity(isDown ? 0.75 : 1)
    }
}

private struct Timeline: View {
    let runs: [Board.Booking]
    let day: String
    let start: Double
    let end: Double
    var body: some View {
        GeometryReader { g in
            let w = g.size.width, span = max(1, end - start)
            ZStack(alignment: .leading) {
                Capsule().fill(SR.panel2).frame(height: 18)
                ForEach([9.0, 13.0, 17.0], id: \.self) { h in
                    Rectangle().fill(SR.line).frame(width: 1, height: 18).offset(x: w * (h - start) / span)
                }
                ForEach(runs) { b in
                    let s = dayOf(b.startAt) < day ? start : max(start, hourOf(b.startAt) ?? start)
                    let e = dayOf(b.endAt) > day ? end : min(end, hourOf(b.endAt) ?? end)
                    let color = b.kind == "maintenance" ? SR.stop : SR.status(b.jobStatus)
                    RoundedRectangle(cornerRadius: 9).fill(color.gradient)
                        .frame(width: max(8, w * (e - s) / span), height: 18)
                        .overlay(alignment: .leading) {
                            Text(b.number ?? (b.kind == "maintenance" ? "SHOP" : "")).font(SR.mono(9, .bold)).foregroundStyle(SR.ink.opacity(0.85)).padding(.leading, 6).lineLimit(1)
                        }
                        .offset(x: w * (s - start) / span)
                }
                if let now = nowHour, now > start, now < end {
                    Rectangle().fill(SR.copper).frame(width: 2, height: 26).offset(x: w * (now - start) / span)
                }
            }
        }
        .frame(height: 26)
        .overlay(alignment: .bottom) {
            HStack { Text("5a"); Spacer(); Text("9a"); Spacer(); Text("1p"); Spacer(); Text("5p"); Spacer(); Text("9p") }
                .font(SR.mono(8)).foregroundStyle(SR.muted.opacity(0.7)).offset(y: 14)
        }
        .padding(.bottom, 10)
    }
    private var nowHour: Double? {
        let c = Calendar.current.dateComponents([.hour, .minute], from: .now)
        return Double(c.hour ?? 0) + Double(c.minute ?? 0) / 60
    }
}

private struct TruckSheet: View {
    let unit: Board.Unit
    let runs: [Board.Booking]
    let day: String
    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 6) {
                        Kicker(text: "\(unit.type) · \(unit.yard ?? "")")
                        Text(unit.unitNo).font(SR.display(64)).foregroundStyle(SR.text)
                        Text("\(unit.make ?? "") \(unit.model ?? "")").foregroundStyle(SR.muted)
                    }.listRowBackground(Color.clear)
                }
                Section { if runs.isEmpty { Text("Nothing booked today.").foregroundStyle(SR.muted) } ;
                    ForEach(runs) { b in
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text("\(hhmm(b.startAt))–\(hhmm(b.endAt))").font(SR.mono(12)).foregroundStyle(SR.copper)
                                Spacer()
                                StatusPill(label: b.kind == "maintenance" ? "shop" : (b.jobStatus ?? "booked"), color: b.kind == "maintenance" ? SR.stop : SR.status(b.jobStatus))
                            }
                            Text(b.kind == "maintenance" ? (b.note ?? "Maintenance") : "\(b.number ?? "") · \(b.customer ?? "")").font(.headline).foregroundStyle(SR.text)
                            if let t = b.title { Text(t).font(.subheadline).foregroundStyle(SR.muted) }
                            let crew = (b.crew ?? []).compactMap(\.name)
                            if !crew.isEmpty { Text(crew.joined(separator: ", ")).font(.caption).foregroundStyle(SR.muted) }
                        }.listRowBackground(SR.panel)
                    }
                } header: { Kicker(text: "Today's run") }
            }
            .scrollContentBackground(.hidden).background(SR.ink)
        }
    }
}

struct JobSheet: View {
    let job: Board.Job
    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack { Kicker(text: job.number); Spacer(); StatusPill(label: job.status, color: SR.status(job.status)) }
                        Text(job.customer ?? "").font(SR.display(40)).foregroundStyle(SR.text)
                        Text(job.title).font(.title3.weight(.semibold)).foregroundStyle(SR.text)
                        if let s = job.scope, !s.isEmpty { Text(s).foregroundStyle(SR.muted) }
                    }.listRowBackground(Color.clear)
                }
                Section {
                    LabeledContent("When", value: "\(job.reqDate ?? "") \(hhmm(job.reqStart))")
                    if let h = job.hours { LabeledContent("Hours", value: String(format: "%.0f", h)) }
                    if let s = job.siteName { LabeledContent("Site", value: s) }
                    if let l = job.lsd { LabeledContent("LSD", value: l) }
                    ForEach(job.needs ?? [], id: \.self) { n in LabeledContent(n.type.capitalized, value: "\(n.booked) of \(n.qty) booked") }
                } header: { Kicker(text: "The job") }
                .listRowBackground(SR.panel).foregroundStyle(SR.text)
            }
            .scrollContentBackground(.hidden).background(SR.ink)
        }
    }
}

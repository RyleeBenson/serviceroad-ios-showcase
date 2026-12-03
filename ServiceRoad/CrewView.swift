// The crew's day: the shift clock as one big button, the shift on the lock screen (Live Activity), then each job.
// Real accounts: every tap goes to the server (/api/ops/field/clock) and drafts the timesheet.
// Read-only demo: the server refuses the write, so the tap runs on the phone only and says so ("Demo · not saved").
import ActivityKit
import SwiftUI

private struct MyJourney: Decodable { struct J: Decodable { let id: String; let nextDueAt: String? }; let journey: J? }
private struct ClockTapResponse: Decodable { let ok: Bool?; let warn: String? }

/// Starts, updates and ends the shift Live Activity.
nonisolated enum ShiftLive {
    static var current: Activity<ShiftAttributes>? { Activity<ShiftAttributes>.activities.first }

    @concurrent static func show(_ state: ShiftAttributes.ContentState, person: String, unit: String, company: String) async {
        let content = ActivityContent(state: state, staleDate: nil)
        if let a = current { await a.update(content); return }
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        _ = try? Activity.request(attributes: ShiftAttributes(person: person, unit: unit, company: company), content: content)
    }
    @concurrent static func end() async {
        for a in Activity<ShiftAttributes>.activities { await a.end(nil, dismissalPolicy: .immediate) }
    }
}

struct CrewToday: View {
    @Environment(API.self) private var api
    @Environment(Session.self) private var session
    @State private var stops: [Stop] = []
    @State private var serverTaps: [ClockResponse.Tap] = []
    @State private var demoSteps: [(String, Date)] = []
    @State private var loading = true
    @State private var notice: String?
    @State private var busy = false
    @State private var journey: (id: String, due: Date)?
    @State private var demoCheckIn: Date?

    /// Steps so far today: the server's, or the phone-only ones in the demo.
    private var steps: [(String, Date)] {
        if !demoSteps.isEmpty { return demoSteps }
        return serverTaps.map { ($0.action, Self.instant($0.at) ?? Self.date($0.local)) }
    }
    private var last: String? { steps.last?.0 }
    private var onShift: Bool { last != nil && last != "end" }
    private var shiftStart: Date? { steps.first { $0.0 == "start" }?.1 }
    private var next: Stop? { stops.first }

    private var actions: [(String, String, String)] {
        switch last {
        case nil, "end": [("start", "Start day", "play.fill")]
        case "start", "leaving": [("arrived", "Arrived on site", "mappin.circle.fill"), ("end", "End day", "stop.fill")]
        case "arrived": [("leaving", "Leaving site", "truck.box.fill")]
        default: []
        }
    }

    var body: some View {
        RootStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    header
                    clock
                    if let notice {
                        Label(notice, systemImage: "info.circle").font(.footnote).foregroundStyle(SR.muted)
                            .frame(maxWidth: .infinity, alignment: .leading).srCard(padding: 12)
                    }
                    MyLoadouts()
                    Kicker(text: stops.isEmpty ? "No jobs on your sheet today" : "Your jobs · \(stops.count)")
                    ForEach(stops) { CrewStopCard(stop: $0) }
                }
                .padding(16)
            }
            .background(SR.ink)
            .toolbarVisibility(.hidden, for: .navigationBar)
            .refreshable { await load() }
            .overlay { if loading && stops.isEmpty { ProgressView().tint(SR.copper) } }
            .task { registerCheckIn(); await load() }
        }
    }

    /// "I'm OK" from the lock screen lands here (app process): post it, then move the due time.
    private func registerCheckIn() {
        CheckIn.handler = { id in
            await MainActor.run { SR.tap(.medium) }
            if !id.isEmpty, let _: OK = try? await api.post("/api/ops/journeys/\(id)/checkin") { await load(); await syncActivity() }
            else { await MainActor.run { demoCheckIn = .now.addingTimeInterval(CheckIn.demoInterval) } }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Kicker(text: Date.now.formatted(.dateTime.weekday(.wide).month(.wide).day()))
            Text(onShift ? stateLabel : (last == "end" ? "Day done" : "Off shift")).font(SR.display(46)).foregroundStyle(SR.text)
            if last == "arrived", let due = journey?.due ?? demoCheckIn {
                Label { Text("Check in by \(due.formatted(date: .omitted, time: .shortened))") } icon: { Image(systemName: "checkmark.shield.fill") }
                    .font(.subheadline.weight(.semibold)).foregroundStyle(SR.copper)
            }
            if let s = shiftStart, onShift {
                HStack(spacing: 6) {
                    Text(s, style: .timer).font(SR.display(28, .bold)).monospacedDigit().foregroundStyle(SR.copper)
                    Text("ON SHIFT").font(SR.mono(10)).tracking(1.2).foregroundStyle(SR.muted)
                }
            } else {
                Text(session.meta?.company.name ?? "").foregroundStyle(SR.muted)
            }
        }
    }
    private var stateLabel: String { last == "arrived" ? "On site" : last == "leaving" ? "Driving" : "On shift" }

    private var clock: some View {
        VStack(spacing: 10) {
            ForEach(actions, id: \.0) { action, label, icon in
                Button { Task { await tap(action) } } label: {
                    HStack {
                        Image(systemName: icon)
                        Text(label)
                        Spacer()
                        if busy { ProgressView().tint(SR.ink) }
                    }
                    .font(.title3.weight(.bold))
                    .foregroundStyle(action == "end" ? SR.text : SR.ink)
                    .padding(.horizontal, 20).frame(height: 64)
                    .background(action == "end" ? AnyShapeStyle(SR.panel2) : AnyShapeStyle(SR.copper.gradient), in: .rect(cornerRadius: 18))
                }
                .buttonStyle(.plain).disabled(busy)
                .sensoryFeedback(.impact(weight: .heavy), trigger: steps.count)
            }
            Text("Your taps draft your timesheet. Location is taken only when you tap, never in the background.")
                .font(.caption).foregroundStyle(SR.muted).frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func tap(_ action: String) async {
        busy = true; defer { busy = false }
        do {
            let r: ClockTapResponse = try await api.post("/api/ops/field/clock", ["action": action])
            notice = (r.warn?.isEmpty ?? true) ? nil : r.warn
            await load()
        } catch {
            guard session.isGuest else { notice = error.localizedDescription; return }
            // Read-only demo: run the shift on this phone only, and say so.
            demoSteps.append((action, .now))
            if action == "arrived" { demoCheckIn = .now.addingTimeInterval(CheckIn.demoInterval) }
            notice = "Demo: this tap stays on your phone and isn't saved. Lock the phone to see your shift on the lock screen."
        }
        await syncActivity()
    }

    private func syncActivity() async {
        guard let last, last != "end", let start = shiftStart else { await ShiftLive.end(); return }
        let state = ShiftAttributes.ContentState(
            step: last, jobNumber: next?.number ?? "No job", customer: next?.customer ?? "", site: next?.siteName ?? next?.lsd ?? "",
            shiftStart: start, stepStart: steps.last?.1 ?? start, demo: !demoSteps.isEmpty,
            checkInDue: last == "arrived" ? (journey?.due ?? demoCheckIn) : nil, journeyId: journey?.id ?? "")
        await ShiftLive.show(state, person: session.name, unit: next?.unitNo ?? "", company: session.meta?.company.name ?? "")
    }

    private func load() async {
        loading = true; defer { loading = false }
        let today = localDay(.now)
        stops = (try? await api.get("/api/ops/sheets?date=\(today)", as: SheetsResponse.self))?.sheets.first?.stops ?? []
        serverTaps = (try? await api.get("/api/ops/field/clock", as: ClockResponse.self))?.taps ?? []
        if let j = (try? await api.get("/api/ops/journeys/mine", as: MyJourney.self))?.journey { journey = (j.id, Self.iso(j.nextDueAt)) } else { journey = nil }
        if demoSteps.isEmpty { await syncActivity() }
    }

    static func iso(_ s: String?) -> Date {
        let f = ISO8601DateFormatter(); f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return s.flatMap { f.date(from: $0) ?? ISO8601DateFormatter().date(from: $0) } ?? .now.addingTimeInterval(CheckIn.demoInterval)
    }

    /// "2026-11-29 06:12" or "06:12" (local) → today's Date.
    /// The tap's exact moment (UTC from the server), so the clock is right whatever the phone's timezone.
    static func instant(_ s: String?) -> Date? {
        guard let s else { return nil }
        let f = ISO8601DateFormatter(); f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f.date(from: s) ?? ISO8601DateFormatter().date(from: s)
    }
    static func date(_ s: String?) -> Date {
        guard let h = hourOf(s) else { return .now }
        return Calendar.current.startOfDay(for: .now).addingTimeInterval(h * 3600)
    }
}

struct CrewStopCard: View {
    let stop: Stop
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(hhmm(stop.startAt)).font(SR.display(36)).foregroundStyle(SR.text)
                Text("to \(hhmm(stop.endAt))").font(SR.mono(12)).foregroundStyle(SR.muted)
                Spacer()
                if let u = stop.unitNo { Text(u).font(SR.mono(12)).foregroundStyle(SR.copper).padding(.horizontal, 8).padding(.vertical, 4).background(SR.copper.opacity(0.12), in: .capsule) }
            }
            Text(stop.customer ?? "").font(.title3.weight(.bold)).foregroundStyle(SR.text)
            Text("\(stop.number) · \(stop.title)").font(.subheadline).foregroundStyle(SR.muted)
            if let site = stop.siteName ?? stop.lsd { Label(site, systemImage: "mappin.and.ellipse").font(.subheadline).foregroundStyle(SR.text) }
            if let notes = stop.accessNotes, !notes.isEmpty {
                Label(notes, systemImage: "exclamationmark.triangle.fill").font(.footnote).foregroundStyle(SR.warn)
            }
            HStack(spacing: 10) {
                if let phone = stop.contactPhone, let url = URL(string: "tel:\(phone.filter(\.isNumber))") {
                    Link(destination: url) { Label("Call \(stop.contactName?.components(separatedBy: " ").first ?? "")", systemImage: "phone.fill").frame(maxWidth: .infinity, minHeight: 46) }
                        .foregroundStyle(SR.text).background(SR.panel2, in: .rect(cornerRadius: 12))
                }
                if let lat = stop.lat, let lon = stop.lon, let url = URL(string: "maps://?daddr=\(lat),\(lon)&dirflg=d") {
                    Link(destination: url) { Label("Directions", systemImage: "arrow.triangle.turn.up.right.diamond.fill").frame(maxWidth: .infinity, minHeight: 46) }
                        .foregroundStyle(SR.ink).background(SR.copper, in: .rect(cornerRadius: 12))
                }
            }
            .font(.subheadline.weight(.semibold))
        }
        .srCard()
    }
}

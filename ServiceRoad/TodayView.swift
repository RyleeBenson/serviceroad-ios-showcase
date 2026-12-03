import SwiftUI

struct TodayView: View {
    @Environment(Session.self) private var session
    var body: some View { if session.role == "field" { CrewToday() } else { OfficeToday() } }
}

/// Owner, dispatcher and office: the morning brief, a few numbers, and jobs that still need a truck or crew.
/// Owner, dispatcher and office: the day as a scoreboard, then what needs a person. Data: /api/ops/home.
struct OfficeToday: View {
    @Environment(API.self) private var api
    @Environment(Session.self) private var session
    @State private var home: [String: Any] = [:]
    @State private var loaded = false

    private func d(_ k: String) -> [String: Any] { home[k] as? [String: Any] ?? [:] }
    private func n(_ v: Any?) -> Int { (v as? Int) ?? (v as? [Any])?.count ?? Int((v as? Double) ?? 0) }
    private func money(_ v: Any?) -> String {
        let x = (v as? Double) ?? Double((v as? Int) ?? 0)
        return x >= 1000 ? "$\(Int((x / 1000).rounded()))k" : "$\(Int(x))"
    }

    private var greeting: String {
        let h = Calendar.current.component(.hour, from: .now)
        return h < 5 ? "Good evening" : h < 12 ? "Good morning" : h < 17 ? "Good afternoon" : "Good evening"
    }

    var body: some View {
        RootStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    VStack(alignment: .leading, spacing: 4) {
                        Kicker(text: Date.now.formatted(.dateTime.weekday(.wide).month(.wide).day()))
                        Text("\(greeting)\(first)").font(SR.display(46)).foregroundStyle(SR.text)
                        Text(home["company"] as? String ?? session.meta?.company.name ?? "").foregroundStyle(SR.muted)
                    }
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                        Tile(label: "Trucks out", value: "\(n(d("trucks")["busy"]))", of: "/\(n(d("trucks")["total"]))", note: "\(n(d("trucks")["down"])) down · \(n(d("trucks")["idle"])) idle", color: SR.text)
                        Tile(label: "Jobs today", value: "\(n(d("jobs")["today"]))", of: nil, note: "\(n(d("jobs")["notTicketed"])) not ticketed", color: SR.text)
                        Tile(label: "Ready to invoice", value: money((d("billing")["readyToInvoice"] as? [String: Any])?["value"]), of: nil, note: "\(n((d("billing")["readyToInvoice"] as? [String: Any])?["n"])) tickets", color: SR.go)
                        Tile(label: "Booked next 7 days", value: money(d("revenue")["next7"]), of: nil, note: "\(n(d("utilization")["next7"]))% of the fleet", color: SR.copper)
                        Tile(label: "Safety", value: "\(n(d("safety")["openReports"]))", of: " open", note: "FLHA \(n(d("safety")["flhaRate30"]))% last 30 days", color: n(d("safety")["openReports"]) > 0 ? SR.warn : SR.text)
                        Tile(label: "Inbox", value: "\(n(d("inbox")["urgent"]))", of: " urgent", note: "\(n(d("inbox")["needsReply"])) need a reply", color: n(d("inbox")["urgent"]) > 0 ? SR.stop : SR.text)
                    }
                    if let risk = home["atRisk"] as? [[String: Any]], !risk.isEmpty {
                        Kicker(text: "Needs a truck or crew", color: SR.warn)
                        VStack(spacing: 0) {
                            ForEach(Array(risk.prefix(6).enumerated()), id: \.offset) { i, j in
                                HStack {
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(j["customer"] as? String ?? "").font(.headline).foregroundStyle(SR.text)
                                        Text(j["title"] as? String ?? "").font(.subheadline).foregroundStyle(SR.muted).lineLimit(1)
                                    }
                                    Spacer()
                                    VStack(alignment: .trailing, spacing: 3) {
                                        Text(j["number"] as? String ?? "").font(SR.mono(11)).foregroundStyle(SR.copper)
                                        Text(hhmm(j["req_start"] as? String)).font(SR.mono(13)).foregroundStyle(SR.text)
                                    }
                                }.padding(.vertical, 12)
                                if i < min(risk.count, 6) - 1 { Divider().overlay(SR.line) }
                            }
                        }.srCard(padding: 14)
                    }
                    if let down = d("trucks")["down"] as? [[String: Any]], !down.isEmpty {
                        Kicker(text: "Trucks down", color: SR.stop)
                        VStack(alignment: .leading, spacing: 10) {
                            ForEach(Array(down.enumerated()), id: \.offset) { _, t in
                                HStack(alignment: .firstTextBaseline, spacing: 12) {
                                    Text(t["unit_no"] as? String ?? "").font(SR.display(24)).foregroundStyle(SR.text).frame(width: 80, alignment: .leading)
                                    Text(t["why"] as? String ?? "").font(.subheadline).foregroundStyle(SR.muted)
                                }
                            }
                        }.frame(maxWidth: .infinity, alignment: .leading).srCard()
                    }
                }
                .padding(16)
            }
            .background(SR.ink)
            .toolbarVisibility(.hidden, for: .navigationBar)
            .overlay { if !loaded { ProgressView().tint(SR.copper) } }
            .refreshable { await load() }
            .task { await load() }
        }
    }
    private var first: String { let f = session.name.components(separatedBy: " ").first ?? ""; return f.isEmpty || f == "Guest" ? "" : ", " + f }
    private func load() async { home = (try? await api.json("/api/ops/home")) ?? [:]; loaded = true }
}

struct Tile: View {
    let label: String; let value: String; let of: String?; let note: String; let color: Color
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label.uppercased()).font(SR.mono(10)).tracking(1.1).foregroundStyle(SR.muted)
            HStack(alignment: .firstTextBaseline, spacing: 1) {
                Text(value).font(SR.display(40)).foregroundStyle(color).minimumScaleFactor(0.6).lineLimit(1)
                if let of { Text(of).font(SR.display(20, .bold)).foregroundStyle(SR.muted) }
            }
            Text(note).font(.caption).foregroundStyle(SR.muted).lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .srCard()
    }
}

import SwiftUI
import MapKit

/// My site-visit route for a day, the best order, and a hand-off to maps.
struct RouteView: View {
    @Environment(API.self) private var api
    @State private var day = Date.now
    @State private var route: RouteResponse?
    @State private var plan: OptimizeResponse?
    @State private var message: String?

    var body: some View {
        NavigationStack {
            List {
                Section { DatePicker("Day", selection: $day, displayedComponents: .date) }
                if let plan {
                    Section { Label("\(Int(plan.totalKm)) km · about \(String(format: "%.1f", plan.totalMinutes / 60)) h from \(plan.from)", systemImage: "road.lanes") }
                }
                Section(route?.stops.isEmpty == false ? "Stops" : "") {
                    if route?.stops.isEmpty ?? true { ContentUnavailableView("Nothing planned", systemImage: "map", description: Text("Open a facility on the map and tap Add to route.")) }
                    ForEach(Array((route?.stops ?? []).enumerated()), id: \.element.id) { i, s in
                        HStack(alignment: .top, spacing: 12) {
                            Text("\(i + 1)").font(.headline).foregroundStyle(.white).frame(width: 28, height: 28).background(Color.accentColor, in: Circle())
                            VStack(alignment: .leading, spacing: 3) {
                                Text(s.name).font(.headline)
                                Text("\(s.operatorName ?? "") · \(s.lsd ?? "")").font(.caption).foregroundStyle(.secondary)
                                if let a = s.alsoPlanned, let o = a.first { Text("Also on \(o.who)'s route \(prettyDay(o.day))").font(.caption.weight(.semibold)).foregroundStyle(Color.accentColor) }
                            }
                        }
                        .swipeActions { Button("Remove", role: .destructive) { Task { await remove(s.id) } } }
                    }
                }
            }
            .navigationTitle("My route")
            .toolbar {
                ToolbarItem(placement: .primaryAction) { Button("Best order") { Task { await optimize() } }.disabled((route?.stops.count ?? 0) < 2) }
                ToolbarItem(placement: .bottomBar) {
                    if let stops = route?.stops, !stops.isEmpty, let u = URL(string: "https://www.google.com/maps/dir/" + stops.compactMap { s in s.lat.flatMap { la in s.lon.map { "\(la),\($0)" } } }.joined(separator: "/")) {
                        Link(destination: u) { Label("Open route in Maps", systemImage: "arrow.up.right.square") }
                    }
                }
            }
            .task(id: day) { await load() }
            .refreshable { await load() }
            .alert("Route", isPresented: .constant(message != nil), actions: { Button("OK") { message = nil } }, message: { Text(message ?? "") })
        }
    }

    private var ds: String { localDay(day) }
    private func load() async { plan = nil; route = try? await api.get("/api/ops/sites/route?day=\(ds)", as: RouteResponse.self) }
    private func optimize() async {
        do { plan = try await api.post("/api/ops/sites/route/optimize", ["day": ds]); await load2() } catch { message = error.localizedDescription }
    }
    private func load2() async { route = try? await api.get("/api/ops/sites/route?day=\(ds)", as: RouteResponse.self) }
    private func remove(_ id: String) async {
        do { let _: OK = try await api.delete("/api/ops/sites/route/\(id)"); await load() } catch { message = error.localizedDescription }
    }
}

struct Tag: View {
    let text: String
    let tint: Color
    var body: some View {
        Text(text.uppercased()).font(.caption2.weight(.bold)).tracking(0.5).padding(.horizontal, 8).padding(.vertical, 3)
            .background(tint.opacity(0.14), in: Capsule()).foregroundStyle(tint)
    }
}

func km(_ v: Double?) -> String { v.map { String(format: "%.1f km", $0) } ?? "" }
func prettyDay(_ s: String) -> String {
    let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"
    guard let d = f.date(from: s) else { return s }
    return d.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day())
}

/// "YYYY-MM-DD" in the phone's own timezone (ISO formatting would give the UTC date, a day ahead in the evening).
func localDay(_ d: Date) -> String {
    let f = DateFormatter(); f.calendar = Calendar(identifier: .gregorian); f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "yyyy-MM-dd"
    return f.string(from: d)
}

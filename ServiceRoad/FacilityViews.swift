// The facility map, rebuilt: a range ring you set in km, a list of listings sorted by distance, a trip you build stop by
// stop with the route drawn on the map, and a full listing page per facility with crew notes (gate codes, roads, hazards).
// Same endpoints as the web app: /api/ops/sites, /api/ops/sites/facility/:id, /api/ops/sites/route*, /api/ops/comments/*.
import SwiftUI
import MapKit

// MARK: - Geometry

private let kmPerDegLat = 111.32
func distanceKm(_ a: CLLocationCoordinate2D, _ b: CLLocationCoordinate2D) -> Double {
    let dx = (a.longitude - b.longitude) * kmPerDegLat * cos((a.latitude + b.latitude) / 2 * .pi / 180)
    let dy = (a.latitude - b.latitude) * kmPerDegLat
    return (dx * dx + dy * dy).squareRoot()
}
func bearing(_ from: CLLocationCoordinate2D, _ to: CLLocationCoordinate2D) -> String {
    let dx = (to.longitude - from.longitude) * cos(from.latitude * .pi / 180), dy = to.latitude - from.latitude
    let deg = (atan2(dx, dy) * 180 / .pi + 360).truncatingRemainder(dividingBy: 360)
    return ["N", "NE", "E", "SE", "S", "SW", "W", "NW"][Int((deg + 22.5) / 45) % 8]
}
extension Facility { var coord: CLLocationCoordinate2D { .init(latitude: lat, longitude: lon) } }
private func fmtKm(_ v: Double) -> String { v < 10 ? String(format: "%.1f km", v) : "\(Int(v.rounded())) km" }

// MARK: - Trip

/// Today's (or any day's) site-visit stops. Saved to the server; in the read-only demo they stay on the phone.
@MainActor @Observable final class TripStore {
    struct Stop: Identifiable, Equatable { let id: String; let facilityId: String; let name: String; let lsd: String?; let lat: Double; let lon: Double; var local = false
        var coord: CLLocationCoordinate2D { .init(latitude: lat, longitude: lon) } }
    var day = Date.now
    var stops: [Stop] = []
    var line: [CLLocationCoordinate2D] = []
    var totalKm: Double?
    var totalMinutes: Double?
    var from: String?
    var note: String?
    var dayString: String { localDay(day) }

    var estimateKm: Double { zip(stops, stops.dropFirst()).reduce(0) { $0 + distanceKm($1.0.coord, $1.1.coord) } * 1.3 }

    func load(_ api: API) async {
        guard let r = try? await api.get("/api/ops/sites/route?day=\(dayString)", as: RouteResponse.self) else { return }
        let server = r.stops.compactMap { s in s.lat.flatMap { la in s.lon.map { Stop(id: s.id, facilityId: s.facilityId, name: s.name, lsd: s.lsd, lat: la, lon: $0) } } }
        stops = server + stops.filter { $0.local && !server.map(\.facilityId).contains($0.facilityId) }
        line = []; totalKm = nil; totalMinutes = nil
    }
    func add(_ f: Facility, api: API) async {
        guard !stops.contains(where: { $0.facilityId == f.id }) else { note = "\(f.name) is already on the trip."; return }
        do { let _: OK = try await api.post("/api/ops/sites/route", ["facility_id": f.id, "day": dayString]); await load(api); note = "Added to your trip for \(prettyDay(dayString))." }
        catch { stops.append(Stop(id: "local-\(f.id)", facilityId: f.id, name: f.name, lsd: f.lsd, lat: f.lat, lon: f.lon, local: true)); line = []; note = "Added. Demo · not saved." }
        UIImpactFeedbackGenerator(style: .rigid).impactOccurred()
    }
    func remove(_ s: Stop, api: API) async {
        if !s.local { let _: OK? = try? await api.delete("/api/ops/sites/route/\(s.id)") }
        stops.removeAll { $0.id == s.id }; line = []; totalKm = nil
    }
    func move(_ from: IndexSet, _ to: Int) { stops.move(fromOffsets: from, toOffset: to); line = []; totalKm = nil }
    /// Truck routing from the yard (server). If that isn't available, order by nearest neighbour on the phone.
    func optimize(_ api: API) async {
        struct Plan: Decodable { let order: [String]; let totalKm: Double; let totalMinutes: Double; let from: String; let geometry: [[Double]]? }
        if !stops.contains(where: \.local), stops.count >= 2, let p = try? await api.post("/api/ops/sites/route/optimize", ["day": dayString], as: Plan.self) {
            stops = p.order.compactMap { id in stops.first { $0.id == id } }
            line = (p.geometry ?? []).compactMap { $0.count == 2 ? CLLocationCoordinate2D(latitude: $0[1], longitude: $0[0]) : nil }
            totalKm = p.totalKm; totalMinutes = p.totalMinutes; from = p.from; note = "Best order by truck route from \(p.from)."
            return
        }
        guard var cur = stops.first else { return }
        var left = Array(stops.dropFirst()), out = [cur]
        while !left.isEmpty { let i = left.indices.min { distanceKm(cur.coord, left[$0].coord) < distanceKm(cur.coord, left[$1].coord) }!; cur = left.remove(at: i); out.append(cur) }
        stops = out; line = []; totalKm = nil
        note = "Ordered by nearest stop. Truck routing runs once the trip is saved."
    }
    var mapsURL: URL? {
        guard !stops.isEmpty else { return nil }
        return URL(string: "https://www.google.com/maps/dir/" + stops.map { "\($0.lat),\($0.lon)" }.joined(separator: "/"))
    }
}

// MARK: - Map

struct FacilityMapView: View {
    enum Mode: Hashable { case map, list }
    @Environment(API.self) private var api
    @Environment(\.srTheme) private var t
    @State private var camera: MapCameraPosition = .region(MKCoordinateRegion(center: .init(latitude: 53.2, longitude: -114.98), span: .init(latitudeDelta: 0.45, longitudeDelta: 0.75)))
    @State private var center = CLLocationCoordinate2D(latitude: 53.2, longitude: -114.98)
    @State private var region: MKCoordinateRegion?
    @State private var facilities: [Facility] = []
    @State private var selected: Facility?
    @State private var open: Facility?
    @State private var search = ""
    @State private var rangeKm: Double? = 25
    @State private var activeOnly = true
    @State private var mode: Mode = .map
    @State private var zoomedOut = false
    @State private var showTrip = false
    @State private var trip = TripStore()
    @State private var loadTask: Task<Void, Never>?

    private var shown: [Facility] {
        facilities.filter { (!activeOnly || $0.isActive) && (rangeKm == nil || distanceKm(center, $0.coord) <= rangeKm!) }
            .sorted { distanceKm(center, $0.coord) < distanceKm(center, $1.coord) }
    }

    var body: some View {
        VStack(spacing: 0) {
            controls
            ZStack(alignment: .bottom) {
                if mode == .map { map } else { list }
                VStack(spacing: 8) {
                    if let s = selected, mode == .map { PreviewCard(f: s, from: center) { open = s } add: { Task { await trip.add(s, api: api) } } close: { selected = nil } }
                    if !trip.stops.isEmpty { tripBar }
                }.padding(.horizontal, 12).padding(.bottom, 10)
            }
        }
        .background(t.canvas)
        .navigationTitle("Facilities").navigationBarTitleDisplayMode(.inline)
        .searchable(text: $search, prompt: "Name, operator, LSD or facility ID")
        .onSubmit(of: .search) { Task { await find() } }
        .navigationDestination(item: $open) { FacilityListingView(facility: $0, trip: trip) }
        .sheet(isPresented: $showTrip) { TripSheet(trip: trip) { f in showTrip = false; open = f }.presentationDetents([.medium, .large]) }
        .task { await trip.load(api) }
        .overlay(alignment: .top) {
            if let n = trip.note {
                Text(n).font(.footnote.weight(.semibold)).foregroundStyle(t.text).padding(.horizontal, 14).padding(.vertical, 9)
                    .background(t.surface, in: .rect(cornerRadius: 4)).overlay(RoundedRectangle(cornerRadius: 4).stroke(t.border)).padding(.top, 60)
                    .task { try? await Task.sleep(for: .seconds(2.5)); trip.note = nil }
            }
        }
    }

    // Range, active-only, map/list.
    private var controls: some View {
        HStack(spacing: 8) {
            Menu {
                Picker("Range", selection: $rangeKm) {
                    ForEach([5.0, 10, 25, 50], id: \.self) { Text("\(Int($0)) km").tag(Optional($0)) }
                    Text("No range").tag(Double?.none)
                }
            } label: { chip(rangeKm.map { "RANGE \(Int($0)) KM" } ?? "NO RANGE", icon: "scope", on: rangeKm != nil) }
            Button { activeOnly.toggle() } label: { chip("ACTIVE", icon: activeOnly ? "checkmark" : "circle", on: activeOnly) }.buttonStyle(.plain)
            Spacer()
            Text("\(shown.count)").font(.system(size: 12, weight: .semibold, design: .monospaced)).foregroundStyle(t.text)
                .contentTransition(.numericText())
            Picker("View", selection: $mode) { Image(systemName: "map").tag(Mode.map); Image(systemName: "list.bullet").tag(Mode.list) }
                .pickerStyle(.segmented).frame(width: 96)
        }
        .padding(.horizontal, 12).padding(.vertical, 8).background(t.canvas)
        .onChange(of: rangeKm) { _, r in if let r { fit(r) } ; reload() }
    }

    private func chip(_ s: String, icon: String, on: Bool) -> some View {
        Label(s, systemImage: icon).font(.system(size: 11, weight: .semibold, design: .monospaced)).tracking(0.6)
            .padding(.horizontal, 10).padding(.vertical, 7)
            .foregroundStyle(on ? t.canvas : t.muted).background(on ? t.accent : t.surface, in: .rect(cornerRadius: 4))
            .overlay(RoundedRectangle(cornerRadius: 4).stroke(t.border))
    }

    private var map: some View {
        Map(position: $camera) {
            if let r = rangeKm {
                MapCircle(center: center, radius: r * 1000).foregroundStyle(t.accent.opacity(0.07)).stroke(t.accent.opacity(0.9), lineWidth: 1.5)
                Annotation("", coordinate: center) { Image(systemName: "plus").font(.system(size: 14, weight: .bold)).foregroundStyle(t.accent) }.annotationTitles(.hidden)
            }
            ForEach(shown.prefix(400)) { f in
                let onTrip = trip.stops.contains { $0.facilityId == f.id }
                Annotation(f.name, coordinate: f.coord, anchor: .center) {
                    Button { withAnimation(.spring(response: 0.24, dampingFraction: 0.92)) { selected = f } } label: {
                        Rectangle().fill(f.planned?.isEmpty == false || onTrip ? t.accent : (f.isActive ? SRTheme.active : Color(hex: 0x6E6A64)))
                            .frame(width: selected?.id == f.id ? 14 : 9, height: selected?.id == f.id ? 14 : 9)
                            .overlay(Rectangle().stroke(selected?.id == f.id ? Color.white : Color.black.opacity(0.6), lineWidth: selected?.id == f.id ? 2 : 1))
                            .rotationEffect(.degrees(45))
                    }.buttonStyle(.plain).accessibilityLabel(f.name)
                }.annotationTitles(.hidden)
            }
            if trip.stops.count >= 2 {
                MapPolyline(coordinates: trip.line.isEmpty ? trip.stops.map(\.coord) : trip.line)
                    .stroke(t.accent, style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round, dash: trip.line.isEmpty ? [6, 5] : []))
            }
            ForEach(Array(trip.stops.enumerated()), id: \.element.id) { i, s in
                Annotation("", coordinate: s.coord) {
                    Text("\(i + 1)").font(.system(size: 11, weight: .bold, design: .monospaced)).foregroundStyle(t.canvas)
                        .frame(width: 20, height: 20).background(t.accent).overlay(Rectangle().stroke(Color.white, lineWidth: 1.5))
                }.annotationTitles(.hidden)
            }
            UserAnnotation()
        }
        .mapStyle(.hybrid(elevation: .realistic, pointsOfInterest: .excludingAll))
        .mapControls { MapUserLocationButton(); MapCompass(); MapScaleView() }
        .onMapCameraChange(frequency: .onEnd) { ctx in region = ctx.region; center = ctx.region.center; reload() }
        .overlay(alignment: .center) {
            if zoomedOut { Text("ZOOM IN OR SET A RANGE").font(.system(size: 11, weight: .semibold, design: .monospaced)).foregroundStyle(t.text)
                .padding(.horizontal, 12).padding(.vertical, 8).background(t.surface.opacity(0.92), in: .rect(cornerRadius: 4)) }
        }
    }

    private var list: some View {
        ScrollView {
            LazyVStack(spacing: 10) {
                Text(rangeKm.map { "\(shown.count) facilities within \(Int($0)) km of the map centre, nearest first." } ?? "\(shown.count) facilities in view, nearest to the map centre first.")
                    .font(.caption).foregroundStyle(t.muted).frame(maxWidth: .infinity, alignment: .leading)
                ForEach(shown.prefix(150)) { f in
                    Button { open = f } label: { ListingCard(f: f, from: center, onTrip: trip.stops.contains { $0.facilityId == f.id }) }.buttonStyle(.plain)
                }
                Color.clear.frame(height: trip.stops.isEmpty ? 10 : 80)
            }.padding(12)
        }.background(t.canvas)
    }

    private var tripBar: some View {
        Button { showTrip = true } label: {
            HStack(spacing: 10) {
                Image(systemName: "point.topright.arrow.triangle.backward.to.point.bottomleft.scurvepath").foregroundStyle(t.accent)
                VStack(alignment: .leading, spacing: 2) {
                    Text("TRIP · \(prettyDay(trip.dayString).uppercased())").font(.system(size: 10, weight: .semibold, design: .monospaced)).tracking(1).foregroundStyle(t.muted)
                    Text("\(trip.stops.count) stop\(trip.stops.count == 1 ? "" : "s") · \(trip.totalKm.map { "\(Int($0)) km" } ?? "~\(Int(trip.estimateKm)) km")\(trip.totalMinutes.map { String(format: " · %.1f h", $0 / 60) } ?? "")")
                        .font(.system(size: 15, weight: .semibold, design: .monospaced)).foregroundStyle(t.text)
                }
                Spacer()
                Image(systemName: "chevron.up").foregroundStyle(t.muted)
            }
            .padding(12).background(t.surface, in: .rect(cornerRadius: 4)).overlay(RoundedRectangle(cornerRadius: 4).stroke(t.border))
        }.buttonStyle(.plain)
    }

    private func fit(_ r: Double) {
        let dLat = r * 2.3 / kmPerDegLat, dLon = dLat / cos(center.latitude * .pi / 180)
        withAnimation { camera = .region(MKCoordinateRegion(center: center, span: .init(latitudeDelta: dLat, longitudeDelta: dLon))) }
    }
    private func reload() {
        loadTask?.cancel()
        loadTask = Task { try? await Task.sleep(for: .milliseconds(250)); if !Task.isCancelled { await load() } }
    }
    private func load() async {
        var w: Double, e: Double, s: Double, n: Double
        if let r = rangeKm {
            let dLat = r / kmPerDegLat, dLon = dLat / cos(center.latitude * .pi / 180)
            (w, e, s, n) = (center.longitude - dLon, center.longitude + dLon, center.latitude - dLat, center.latitude + dLat)
            zoomedOut = false
        } else {
            guard let r = region, r.span.latitudeDelta < 0.9 else { zoomedOut = true; facilities = []; return }
            zoomedOut = false
            (w, e, s, n) = (r.center.longitude - r.span.longitudeDelta / 2, r.center.longitude + r.span.longitudeDelta / 2, r.center.latitude - r.span.latitudeDelta / 2, r.center.latitude + r.span.latitudeDelta / 2)
        }
        if let d = try? await api.get("/api/ops/sites?bbox=\(w),\(s),\(e),\(n)", as: FacilitiesResponse.self) { facilities = d.facilities }
    }
    private func find() async {
        let q = search.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty, let d = try? await api.get("/api/ops/sites?q=\(q.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? q)", as: FacilitiesResponse.self),
              let first = d.facilities.first else { trip.note = "No facility matches \(q)."; return }
        center = first.coord
        camera = .region(MKCoordinateRegion(center: first.coord, span: .init(latitudeDelta: 0.12, longitudeDelta: 0.2)))
        facilities = d.facilities
        if d.facilities.count == 1 { selected = first }
    }
}

private struct PreviewCard: View {
    @Environment(API.self) private var api
    @Environment(\.srTheme) private var t
    let f: Facility; let from: CLLocationCoordinate2D; let tap: () -> Void; let add: () -> Void; let close: () -> Void
    var body: some View {
        HStack(spacing: 12) {
            Button(action: tap) {
                HStack(spacing: 12) {
                    Color.clear.frame(width: 84, height: 84).overlay { SatImage(lat: f.lat, lon: f.lon, z: 16) }.clipped()
                    VStack(alignment: .leading, spacing: 3) {
                        Text("\((f.subtype ?? f.type ?? "").uppercased())").font(.system(size: 10, weight: .semibold, design: .monospaced)).foregroundStyle(f.isActive ? SRTheme.active : t.muted).lineLimit(1)
                        Text(f.name).font(.subheadline.weight(.semibold)).foregroundStyle(t.text).lineLimit(2)
                        Text(f.operatorName ?? "").font(.caption).foregroundStyle(t.muted).lineLimit(1)
                        Text("\(f.lsd ?? "") · \(fmtKm(distanceKm(from, f.coord))) \(bearing(from, f.coord))").font(.system(size: 11, design: .monospaced)).foregroundStyle(t.muted)
                    }
                    Spacer(minLength: 0)
                }.contentShape(.rect)
            }.buttonStyle(.plain)
            VStack(spacing: 8) {
                Button(action: close) { Image(systemName: "xmark").font(.caption.weight(.bold)).foregroundStyle(t.muted).frame(width: 32, height: 32) }
                Button(action: add) { Image(systemName: "plus").font(.subheadline.weight(.bold)).foregroundStyle(t.canvas).frame(width: 32, height: 32).background(t.accent, in: .rect(cornerRadius: 4)) }
                    .accessibilityLabel("Add to trip")
            }
        }
        .padding(10).background(t.surface, in: .rect(cornerRadius: 4)).overlay(RoundedRectangle(cornerRadius: 4).stroke(t.border))
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }
}

private struct ListingCard: View {
    @Environment(\.srTheme) private var t
    let f: Facility; let from: CLLocationCoordinate2D; let onTrip: Bool
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack(alignment: .topLeading) {
                Color.clear.frame(height: 130).frame(maxWidth: .infinity).overlay { SatImage(lat: f.lat, lon: f.lon, z: 16) }.clipped()
                HStack(spacing: 6) {
                    Text((f.status ?? "").uppercased()).padding(.horizontal, 6).padding(.vertical, 3).background(f.isActive ? SRTheme.active : Color(hex: 0x6E6A64))
                    if onTrip { Text("ON TRIP").padding(.horizontal, 6).padding(.vertical, 3).background(t.accent) }
                    if let p = f.planned?.first { Text("\(p.who.uppercased()) · \(prettyDay(p.day).uppercased())").padding(.horizontal, 6).padding(.vertical, 3).background(t.accent) }
                }.font(.system(size: 9, weight: .bold, design: .monospaced)).foregroundStyle(Color(hex: 0x0F131A)).padding(8)
            }
            VStack(alignment: .leading, spacing: 3) {
                HStack(alignment: .firstTextBaseline) {
                    Text(fmtKm(distanceKm(from, f.coord))).font(.system(size: 20, weight: .semibold, design: .monospaced)).foregroundStyle(t.text)
                    Text(bearing(from, f.coord)).font(.system(size: 12, weight: .semibold, design: .monospaced)).foregroundStyle(t.muted)
                    Spacer()
                    Text(f.id).font(.system(size: 10, design: .monospaced)).foregroundStyle(t.muted)
                }
                Text(f.name).font(.subheadline.weight(.semibold)).foregroundStyle(t.text).lineLimit(2)
                Text("\(f.operatorName ?? "") · \((f.subtype ?? f.type ?? "").capitalized)").font(.caption).foregroundStyle(t.muted).lineLimit(1)
                Text(f.lsd ?? "").font(.system(size: 11, design: .monospaced)).foregroundStyle(t.muted)
            }.padding(10)
        }
        .background(t.surface).overlay(Rectangle().stroke(t.border))
    }
}

struct SatImage: View {
    @Environment(API.self) private var api
    let lat: Double; let lon: Double; var z = 17
    var body: some View {
        AsyncImage(url: URL(string: "\(api.server.rawValue)/api/sat?lat=\(lat)&lon=\(lon)&z=\(z)")) { img in img.resizable().scaledToFill() }
            placeholder: { Rectangle().fill(Color(hex: 0x0B0E14)) }
    }
}

// MARK: - Trip sheet

private struct TripSheet: View {
    @Environment(API.self) private var api
    @Environment(\.srTheme) private var t
    @Bindable var trip: TripStore
    let openFacility: (Facility) -> Void
    @State private var busy = false
    var body: some View {
        NavigationStack {
            List {
                Section {
                    DatePicker("Day", selection: $trip.day, displayedComponents: .date).onChange(of: trip.day) { _, _ in Task { await trip.load(api) } }
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(trip.totalKm.map { "\(Int($0)) KM" } ?? "~\(Int(trip.estimateKm)) KM").font(.system(size: 20, weight: .semibold, design: .monospaced))
                            Text(trip.totalMinutes.map { String(format: "about %.1f h driving from %@", $0 / 60, trip.from ?? "the yard") } ?? "Straight-line estimate between stops").font(.caption).foregroundStyle(t.muted)
                        }
                        Spacer()
                        Button { Task { busy = true; await trip.optimize(api); busy = false } } label: { if busy { ProgressView() } else { Label("Best order", systemImage: "arrow.triangle.swap") } }
                            .buttonStyle(.bordered).buttonBorderShape(.roundedRectangle(radius: 4)).disabled(trip.stops.count < 2)
                    }
                    if let n = trip.note { Text(n).font(.caption).foregroundStyle(t.accent) }
                }
                Section("Stops") {
                    if trip.stops.isEmpty { Text("Tap a facility on the map, then +.").foregroundStyle(t.muted) }
                    ForEach(Array(trip.stops.enumerated()), id: \.element.id) { i, s in
                        Button { openFacility(Facility(id: s.facilityId, name: s.name, operatorName: nil, type: nil, subtype: nil, status: nil, lsd: s.lsd, lat: s.lat, lon: s.lon, planned: nil)) } label: {
                            HStack(spacing: 12) {
                                Text("\(i + 1)").font(.system(size: 12, weight: .bold, design: .monospaced)).foregroundStyle(t.canvas).frame(width: 24, height: 24).background(t.accent)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(s.name).font(.subheadline.weight(.semibold)).foregroundStyle(t.text).lineLimit(2)
                                    HStack(spacing: 6) {
                                        Text(s.lsd ?? "").font(.system(size: 11, design: .monospaced)).foregroundStyle(t.muted)
                                        if i > 0 { Text("+\(fmtKm(distanceKm(trip.stops[i - 1].coord, s.coord)))").font(.system(size: 11, design: .monospaced)).foregroundStyle(t.muted) }
                                        if s.local { Text("DEMO · NOT SAVED").font(.system(size: 9, weight: .semibold, design: .monospaced)).foregroundStyle(SRTheme.standby) }
                                    }
                                }
                            }
                        }.buttonStyle(.plain)
                        .swipeActions { Button("Remove", role: .destructive) { Task { await trip.remove(s, api: api) } } }
                    }
                    .onMove { trip.move($0, $1) }
                }
            }
            .scrollContentBackground(.hidden).background(t.canvas)
            .navigationTitle("Trip").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { EditButton().disabled(trip.stops.count < 2) }
                ToolbarItem(placement: .topBarTrailing) { if let u = trip.mapsURL { Link(destination: u) { Label("Drive", systemImage: "arrow.triangle.turn.up.right.diamond.fill") } } }
            }
        }
    }
}

// MARK: - Listing

/// One facility, laid out like a listing: photo, the headline facts, what we know, who to call, what's around it,
/// and the crew's own notes.
struct FacilityListingView: View {
    @Environment(API.self) private var api
    @Environment(Session.self) private var session
    @Environment(\.srTheme) private var t
    let facility: Facility
    let trip: TripStore
    @State private var d: FacilityDetail?
    @State private var copied: String?

    private var f: Facility { d?.facility ?? facility }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                ZStack(alignment: .bottomLeading) {
                    Color.clear.frame(height: 260).frame(maxWidth: .infinity).overlay { SatImage(lat: f.lat, lon: f.lon, z: 17).grayscale(0.35) }.clipped()
                    Image(systemName: "plus").font(.system(size: 26, weight: .light)).foregroundStyle(t.accent).frame(maxWidth: .infinity, maxHeight: .infinity)
                    LinearGradient(colors: [.clear, t.canvas], startPoint: .center, endPoint: .bottom)
                    HStack(spacing: 6) {
                        Text((f.status ?? "—").uppercased()).padding(.horizontal, 7).padding(.vertical, 4).background(f.isActive ? SRTheme.active : Color(hex: 0x6E6A64))
                        Text(f.id).padding(.horizontal, 7).padding(.vertical, 4).background(Color(hex: 0xF2EEE8))
                    }.font(.system(size: 10, weight: .bold, design: .monospaced)).foregroundStyle(Color(hex: 0x0F131A)).padding(16)
                }.frame(height: 260)

                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text((f.subtype ?? f.type ?? "Facility").uppercased()).font(.system(size: 11, weight: .semibold, design: .monospaced)).tracking(1).foregroundStyle(t.accent)
                        Text(f.name).font(.system(size: 24, weight: .semibold)).foregroundStyle(t.text).fixedSize(horizontal: false, vertical: true)
                        Text(f.operatorName ?? "").font(.subheadline).foregroundStyle(t.muted)
                    }

                    // The headline row, like beds / baths / sq ft.
                    HStack(spacing: 0) {
                        stat(d.map { "\($0.ours.jobs.count)" } ?? "–", "JOBS HERE")
                        stat(d.map { "\($0.drilling.spuds.count + $0.drilling.licences.count)" } ?? "–", "DRILLING 15 KM")
                        stat(d.map { "\($0.nearby.count)" } ?? "–", "FACILITIES 5 KM")
                        stat(d?.notes.map { "\($0)" } ?? "–", "CREW NOTES")
                    }.background(t.surface).overlay(Rectangle().stroke(t.border))

                    HStack(spacing: 8) {
                        Link(destination: URL(string: "maps://?daddr=\(f.lat),\(f.lon)&dirflg=d")!) { Label("Directions", systemImage: "arrow.triangle.turn.up.right.diamond.fill").frame(maxWidth: .infinity) }
                            .buttonStyle(.borderedProminent).tint(t.accent)
                        Button { Task { await trip.add(f, api: api) } } label: {
                            Label(trip.stops.contains { $0.facilityId == f.id } ? "On trip" : "Add to trip", systemImage: trip.stops.contains { $0.facilityId == f.id } ? "checkmark" : "plus").frame(maxWidth: .infinity)
                        }.buttonStyle(.bordered).tint(t.text)
                        Button {
                            session.askDraft = "Tell me about \(f.name) (\(f.id), \(f.lsd ?? "")), operated by \(f.operatorName ?? ""): what we've done there or nearby, who to call, and new drilling around it."
                            session.tab = .ask
                        } label: { Image(systemName: "sparkles").frame(width: 30) }.buttonStyle(.bordered).tint(t.text).accessibilityLabel("Ask AI")
                    }
                    .buttonBorderShape(.roundedRectangle(radius: 4)).font(.subheadline.weight(.semibold))
                    if let n = trip.note { Text(n).font(.caption).foregroundStyle(t.accent) }

                    if let p = d?.planned, !p.isEmpty {
                        ForEach(Array(p.enumerated()), id: \.offset) { _, x in
                            Label("\(x.who) \(x.mine == true ? "have" : "has") a visit planned \(prettyDay(x.day))\(x.note.map { $0.isEmpty ? "" : " · \($0)" } ?? "")", systemImage: "calendar")
                                .font(.footnote).foregroundStyle(t.accent)
                        }
                    }

                    SectionHead(text: "Facts")
                    VStack(spacing: 1) {
                        fact("FACILITY ID", f.id)
                        fact("LSD", f.lsd)
                        fact("GPS", String(format: "%.5f, %.5f", f.lat, f.lon))
                        fact("TYPE", [f.type, f.subtype].compactMap { $0 }.joined(separator: " · "))
                        fact("OPERATOR", f.operatorName)
                        fact("STATUS", f.status?.capitalized)
                    }.background(t.border).overlay(Rectangle().stroke(t.border))
                    if let c = copied { Text("\(c) copied").font(.caption).foregroundStyle(SRTheme.active) }

                    if let d {
                        SectionHead(text: "Our history here")
                        if d.ours.sites.isEmpty && d.ours.jobs.isEmpty { Text("We haven't worked here yet.").font(.subheadline).foregroundStyle(t.muted) }
                        ForEach(d.ours.sites) { s in
                            VStack(alignment: .leading, spacing: 2) {
                                Text(s.customer ?? "").font(.headline).foregroundStyle(t.text)
                                Text(s.name ?? "").font(.caption).foregroundStyle(t.muted)
                                if let a = s.accessNotes, !a.isEmpty { Label(a, systemImage: "key").font(.caption).foregroundStyle(t.text) }
                            }
                        }
                        ForEach(d.ours.jobs) { j in
                            NavigationLink(value: j.id) {
                                HStack {
                                    Text(j.number).font(.system(size: 13, weight: .semibold, design: .monospaced)).foregroundStyle(t.accent)
                                    Text(j.title ?? "").font(.subheadline).foregroundStyle(t.text).lineLimit(1)
                                    Spacer()
                                    Text((j.status ?? "").uppercased()).font(.system(size: 10, design: .monospaced)).foregroundStyle(t.muted)
                                }.padding(.vertical, 4)
                            }.buttonStyle(.plain)
                        }
                        if !d.ours.contacts.isEmpty {
                            SectionHead(text: "Who to call")
                            ForEach(d.ours.contacts) { c in
                                VStack(alignment: .leading, spacing: 6) {
                                    Text(c.name).font(.headline).foregroundStyle(t.text)
                                    if let r = c.role, !r.isEmpty { Text(r).font(.caption).foregroundStyle(t.muted) }
                                    ContactButtons(phone: c.phone, email: c.email)
                                }
                            }
                        }

                        NotesThread(entity: "facility", id: f.id, title: "Crew notes",
                                    hint: "Gate codes, road conditions, hazards, where to turn around. Everyone who drives here sees it.",
                                    quick: ["Access", "Road", "Hazard", "Turnaround", "Tip"])

                        SectionHead(text: "Drilling within 15 km")
                        if d.drilling.spuds.isEmpty && d.drilling.licences.isEmpty { Text("No new licences or spuds nearby.").font(.subheadline).foregroundStyle(t.muted) }
                        ForEach(d.drilling.spuds, id: \.uwi) { s in nearRow("SPUD", s.licensee, "\(s.activityAt?.prefix(10) ?? "") · \(km(s.km))", SRTheme.standby) }
                        ForEach(d.drilling.licences, id: \.licence) { l in nearRow("LICENCE", l.licensee, "\(l.issuedDate?.prefix(10) ?? "") · \(km(l.km))", SRTheme.scheduled) }

                        if !d.nearby.isEmpty {
                            SectionHead(text: "Around it")
                            ScrollView(.horizontal) {
                                HStack(spacing: 8) {
                                    ForEach(d.nearby) { n in
                                        VStack(alignment: .leading, spacing: 4) {
                                            Text(km(n.km)).font(.system(size: 15, weight: .semibold, design: .monospaced)).foregroundStyle(t.text)
                                            Text(n.name).font(.caption).foregroundStyle(t.muted).lineLimit(2)
                                        }.frame(width: 150, alignment: .leading).padding(10).background(t.surface).overlay(Rectangle().stroke(t.border))
                                    }
                                }
                            }.scrollIndicators(.hidden)
                        }
                    } else { ProgressView().tint(t.accent).frame(maxWidth: .infinity).padding(30) }
                }.padding(16)
            }
        }
        .background(t.canvas).ignoresSafeArea(edges: .top)
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(for: String.self) { JobDetailView(jobId: $0) }
        .task { d = try? await api.get("/api/ops/sites/facility/\(facility.id)", as: FacilityDetail.self) }
    }

    private func stat(_ v: String, _ l: String) -> some View {
        VStack(spacing: 3) {
            Text(v).font(.system(size: 20, weight: .semibold, design: .monospaced)).foregroundStyle(t.text)
            Text(l).font(.system(size: 8, weight: .semibold, design: .monospaced)).tracking(0.5).foregroundStyle(t.muted).multilineTextAlignment(.center)
        }.frame(maxWidth: .infinity).padding(.vertical, 12)
    }
    private func fact(_ l: String, _ v: String?) -> some View {
        HStack {
            Text(l).font(.system(size: 10, weight: .semibold, design: .monospaced)).tracking(1).foregroundStyle(t.muted).frame(width: 96, alignment: .leading)
            Text(v?.isEmpty == false ? v! : "Not recorded").font(.system(size: 13, design: .monospaced)).foregroundStyle(v?.isEmpty == false ? t.text : t.muted)
            Spacer()
            if let v, !v.isEmpty {
                Button { UIPasteboard.general.string = v; copied = l.capitalized; UIImpactFeedbackGenerator(style: .rigid).impactOccurred() } label: { Image(systemName: "doc.on.doc").font(.caption) }
                    .foregroundStyle(t.accent).accessibilityLabel("Copy \(l.lowercased())")
            }
        }.padding(.horizontal, 12).padding(.vertical, 10).background(t.surface)
    }
    private func nearRow(_ tag: String, _ who: String?, _ meta: String, _ c: Color) -> some View {
        HStack {
            Text(tag).font(.system(size: 9, weight: .bold, design: .monospaced)).foregroundStyle(c).frame(width: 58, alignment: .leading)
            Text(who ?? "").font(.subheadline).foregroundStyle(t.text).lineLimit(1)
            Spacer()
            Text(meta).font(.system(size: 11, design: .monospaced)).foregroundStyle(t.muted)
        }
    }
}

// MARK: - Notes thread (per facility, site, job, truck…)

/// A comment thread on any record: /api/ops/comments/:entity/:id. Quick tags prefix the note ("Access: …").
struct NotesThread: View {
    struct Note: Decodable, Identifiable { let id: String; let author: String; let authorRole: String?; let body: String; let createdAt: String; let mine: Bool?; var local: Bool? = nil }
    private struct R: Decodable { let comments: [Note] }
    @Environment(API.self) private var api
    @Environment(\.srTheme) private var t
    let entity: String; let id: String; var title = "Notes"; var hint = ""; var quick: [String] = []
    @State private var notes: [Note] = []
    @State private var draft = ""
    @State private var sending = false
    @State private var error: String?
    @FocusState private var focused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack { SectionHead(text: title); Spacer(); Text("\(notes.count)").font(.system(size: 11, design: .monospaced)).foregroundStyle(t.muted) }
            if !hint.isEmpty { Text(hint).font(.caption).foregroundStyle(t.muted) }
            ForEach(notes.reversed()) { n in
                let tag = n.body.split(separator: ":", maxSplits: 1).first.map(String.init).flatMap { quick.contains($0) ? $0 : nil }
                HStack(alignment: .top, spacing: 10) {
                    Avatar(name: n.author, size: 30)
                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 6) {
                            Text(n.author).font(.subheadline.weight(.semibold)).foregroundStyle(t.text)
                            if let r = n.authorRole { Text(r.uppercased()).font(.system(size: 9, weight: .semibold, design: .monospaced)).foregroundStyle(t.muted) }
                            Spacer()
                            Text(n.local == true ? "DEMO · NOT SAVED" : ago(n.createdAt)).font(.system(size: 10, design: .monospaced)).foregroundStyle(n.local == true ? SRTheme.standby : t.muted)
                        }
                        if let tag {
                            Text(tag.uppercased()).font(.system(size: 9, weight: .bold, design: .monospaced)).foregroundStyle(tagColor(tag))
                            let rest = n.body.dropFirst(tag.count + 1).trimmingCharacters(in: .whitespaces)
                            Text(rest.prefix(1).uppercased() + rest.dropFirst()).font(.subheadline).foregroundStyle(t.text)
                        } else { Text(n.body).font(.subheadline).foregroundStyle(t.text) }
                    }
                }.padding(.vertical, 4)
            }
            if !quick.isEmpty {
                ScrollView(.horizontal) {
                    HStack(spacing: 6) {
                        ForEach(quick, id: \.self) { q in
                            Button { draft = "\(q): " + draft.replacingOccurrences(of: #"^\w+: "#, with: "", options: .regularExpression); focused = true } label: {
                                Text(q.uppercased()).font(.system(size: 10, weight: .semibold, design: .monospaced)).padding(.horizontal, 9).padding(.vertical, 6)
                                    .foregroundStyle(draft.hasPrefix(q + ":") ? t.canvas : tagColor(q)).background(draft.hasPrefix(q + ":") ? tagColor(q) : t.surface, in: .rect(cornerRadius: 4))
                                    .overlay(RoundedRectangle(cornerRadius: 4).stroke(t.border))
                            }.buttonStyle(.plain)
                        }
                    }
                }.scrollIndicators(.hidden)
            }
            HStack(alignment: .bottom, spacing: 8) {
                TextField("Add a note for the crew", text: $draft, axis: .vertical).lineLimit(1...5).focused($focused)
                    .font(.subheadline).foregroundStyle(t.text).padding(10).background(t.surface).overlay(Rectangle().stroke(t.border))
                Button { Task { await send() } } label: {
                    Image(systemName: sending ? "ellipsis" : "arrow.up").font(.subheadline.weight(.bold)).foregroundStyle(t.canvas).frame(width: 40, height: 40).background(t.accent, in: .rect(cornerRadius: 4))
                }.disabled(draft.trimmingCharacters(in: .whitespaces).isEmpty || sending)
            }
            if let error { Text(error).font(.caption).foregroundStyle(SRTheme.standby) }
        }
        .task(id: id) { notes = (try? await api.get("/api/ops/comments/\(entity)/\(id)", as: R.self))?.comments ?? [] }
    }

    private func tagColor(_ q: String) -> Color {
        switch q { case "Hazard": SRTheme.urgent; case "Road": SRTheme.standby; case "Access": SRTheme.scheduled; case "Turnaround": SRTheme.active; default: t.accent }
    }
    private func send() async {
        let body = draft.trimmingCharacters(in: .whitespacesAndNewlines); guard !body.isEmpty else { return }
        sending = true; defer { sending = false }
        struct P: Decodable { let id: String }
        do {
            let _: P = try await api.post("/api/ops/comments/\(entity)/\(id)", ["body": body])
            notes = (try? await api.get("/api/ops/comments/\(entity)/\(id)", as: R.self))?.comments ?? notes; error = nil
        } catch {
            notes.append(Note(id: UUID().uuidString, author: "You", authorRole: nil, body: body, createdAt: ISO8601DateFormatter().string(from: .now), mine: true, local: true))
            self.error = nil
        }
        draft = ""; UIImpactFeedbackGenerator(style: .rigid).impactOccurred()
    }
}

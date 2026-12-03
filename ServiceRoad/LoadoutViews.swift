// Load lists: what goes out with each truck, and the crew's yes. Dispatch builds the list on the job page and sends it;
// the crew accepts (or asks for a change) on their day or by replying to the text. Accepting books the extra trucks
// onto the job, checks the equipment out to them and moves parts onto the truck. Same endpoints as the web app:
// /api/ops/loadout/*.
import SwiftUI

struct Loadout: Decodable {
    struct Booking: Decodable { let id: String; let unitId: String; let unitNo: String; let unitType: String?; let startAt: String; let endAt: String; let jobId: String?; let number: String?; let title: String?; let customer: String?; let site: String?; let lsd: String? }
    struct Offer: Decodable { let status: String; let note: String?; let via: String?; let respondedAt: String? }
    struct Crew: Decodable, Identifiable { let personId: String; let role: String?; let name: String; let phone: String?; let offer: Offer?; var id: String { personId } }
    struct Item: Decodable, Identifiable { let id: String; let kind: String; let refId: String; let qty: Double; let status: String; let name: String?; let code: String?; let uom: String?; let fromName: String?; let note: String? }
    let booking: Booking; let crew: [Crew]; let items: [Item]
    let canEdit: Bool?; let me: String?
}
private struct LoadoutOptions: Decodable {
    struct U: Decodable, Identifiable { let id: String; let name: String; let type: String? }
    struct A: Decodable, Identifiable { let id: String; let name: String; let code: String?; let kind: String?; let status: String }
    struct I: Decodable, Identifiable { let id: String; let name: String; let uom: String?; let placeId: String; let qty: Double; let place: String?; var key: String { id + placeId } }
    let units: [U]; let assets: [A]; let items: [I]
}

func offerColor(_ s: String?) -> Color {
    switch s { case "accepted": SRTheme.active; case "sent": SRTheme.scheduled; case "changes": SRTheme.standby; case "declined": SRTheme.urgent; default: Color(hex: 0x6E6A64) }
}
func offerLabel(_ s: String?) -> String {
    switch s { case "accepted": "ACCEPTED"; case "sent": "WAITING"; case "changes": "WANTS CHANGES"; case "declined": "CAN'T"; default: "NOT SENT" }
}
private func itemIcon(_ kind: String) -> String { kind == "unit" ? "truck.box" : kind == "asset" ? "wrench.and.screwdriver" : "shippingbox" }
private func qtyName(_ i: Loadout.Item) -> String { (i.kind == "item" && i.qty != 1 ? "\(i.qty == i.qty.rounded() ? String(Int(i.qty)) : String(i.qty)) x " : "") + (i.name ?? "—") }

/// Dispatch's view of one booking's load list, on the job page.
struct LoadoutCard: View {
    @Environment(API.self) private var api
    @Environment(\.srTheme) private var t
    let bookingId: String
    @State private var l: Loadout?
    @State private var adding = false
    @State private var notice: (String, Bool)?
    @State private var busy = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let l {
                HStack(alignment: .firstTextBaseline) {
                    Text(l.booking.unitNo).font(.system(size: 17, weight: .semibold, design: .monospaced)).foregroundStyle(t.text)
                    Text("\(hhmmLocal(l.booking.startAt))–\(hhmmLocal(l.booking.endAt))").font(.system(size: 12, design: .monospaced)).foregroundStyle(t.muted)
                    Spacer()
                    if l.items.contains(where: { $0.status == "out" }) { Text("OUT").font(.system(size: 10, weight: .bold, design: .monospaced)).foregroundStyle(SRTheme.active) }
                }
                ForEach(l.crew) { c in
                    HStack(spacing: 8) {
                        Avatar(name: c.name, size: 26)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(c.name).font(.subheadline.weight(.semibold)).foregroundStyle(t.text)
                            if let n = c.offer?.note, !n.isEmpty { Text(n).font(.caption).foregroundStyle(SRTheme.standby) }
                        }
                        Spacer()
                        Text(offerLabel(c.offer?.status) + (c.offer?.via == "text" ? " · TEXT" : "")).font(.system(size: 10, weight: .semibold, design: .monospaced)).foregroundStyle(offerColor(c.offer?.status))
                    }
                }
                VStack(spacing: 0) {
                    ForEach(l.items) { i in
                        HStack(spacing: 10) {
                            Image(systemName: itemIcon(i.kind)).font(.subheadline).foregroundStyle(t.accent).frame(width: 22)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(qtyName(i)).font(.subheadline).foregroundStyle(t.text)
                                let sub = [i.code, i.fromName.map { "from \($0)" }, i.note?.isEmpty == false ? i.note : nil].compactMap { $0 }
                                if !sub.isEmpty { Text(sub.joined(separator: " · ")).font(.system(size: 11, design: .monospaced)).foregroundStyle(t.muted) }
                            }
                            Spacer()
                            Text(i.status.uppercased()).font(.system(size: 10, weight: .semibold, design: .monospaced)).foregroundStyle(i.status == "out" ? SRTheme.active : i.status == "returned" ? t.muted : SRTheme.scheduled)
                            if l.canEdit == true && i.status == "planned" {
                                Button { Task { await remove(i) } } label: { Image(systemName: "xmark").font(.caption.weight(.bold)).foregroundStyle(t.muted).frame(width: 28, height: 28) }
                                    .accessibilityLabel("Remove \(i.name ?? "")")
                            }
                        }.padding(.vertical, 7)
                        Rectangle().fill(t.border).frame(height: 1)
                    }
                    if l.items.isEmpty { Text("Nothing extra on the list yet. Their usual kit is added when you send it.").font(.caption).foregroundStyle(t.muted).padding(.vertical, 6) }
                }
                if let n = notice { Notice(text: n.0, ok: n.1) }
                if l.canEdit == true {
                    HStack(spacing: 8) {
                        Button { adding = true } label: { Label("Add", systemImage: "plus").frame(maxWidth: .infinity) }.buttonStyle(.bordered).tint(t.text)
                        if l.items.contains(where: { $0.status == "out" }) {
                            Button { Task { await act("return", ok: "Equipment checked back in.") } } label: { Label("Back in", systemImage: "arrow.uturn.backward").frame(maxWidth: .infinity) }.buttonStyle(.bordered).tint(t.text)
                        }
                        Button { Task { await offer() } } label: { Label(busy ? "Sending…" : (l.crew.contains { $0.offer != nil } ? "Send again" : "Send to crew"), systemImage: "paperplane").frame(maxWidth: .infinity) }
                            .buttonStyle(.borderedProminent).tint(t.accent).disabled(busy || l.crew.isEmpty)
                    }.buttonBorderShape(.roundedRectangle(radius: 4)).font(.subheadline.weight(.semibold))
                    if let waiting = l.crew.first(where: { $0.offer != nil && $0.offer?.status != "accepted" }) {
                        Button { Task { await act("accept", body: ["person_id": waiting.personId], ok: "Accepted for \(waiting.name).") } } label: {
                            Text("\(waiting.name.components(separatedBy: " ").first ?? "") said yes on the phone").font(.caption.weight(.semibold))
                        }.foregroundStyle(t.accent)
                    }
                }
            } else { ProgressView().tint(t.accent).frame(maxWidth: .infinity) }
        }
        .padding(12).background(t.surface).overlay(Rectangle().stroke(t.border))
        .sheet(isPresented: $adding) { AddToLoadout(bookingId: bookingId) { l = $0 } }
        .task { await load() }
    }

    private func load() async { l = try? await api.get("/api/ops/loadout/booking/\(bookingId)") }
    private func remove(_ i: Loadout.Item) async {
        do { l = try await api.delete("/api/ops/loadout/items/\(i.id)") } catch { notice = (error.localizedDescription, false) }
    }
    private func offer() async {
        struct R: Decodable { struct S: Decodable { let name: String; let status: String }; let sent: [S]; let kitAdded: Int?; let loadout: Loadout }
        busy = true; defer { busy = false }
        do {
            let r: R = try await api.post("/api/ops/loadout/booking/\(bookingId)/offer")
            l = r.loadout
            let first = { (n: String) in n.components(separatedBy: " ").first ?? n }
            let ok = r.sent.filter { ["logged", "queued", "sent", "already accepted"].contains($0.status) }.map { first($0.name) }
            let problems = r.sent.filter { !["logged", "queued", "sent", "already accepted"].contains($0.status) }.map { "\(first($0.name)): \($0.status == "no phone" ? "no mobile number on file" : $0.status == "blocked" ? "opted out of texts" : "didn't send")" }
            notice = ((ok.isEmpty ? "" : "Sent to \(ok.joined(separator: " and ")).") + ((r.kitAdded ?? 0) > 0 ? " Usual kit added." : "") + (problems.isEmpty ? "" : " " + problems.joined(separator: "; ") + "."), problems.isEmpty)
            UIImpactFeedbackGenerator(style: .rigid).impactOccurred()
        } catch { notice = (error.localizedDescription, false) }
    }
    private func act(_ path: String, body: [String: Any] = [:], ok: String) async {
        struct R: Decodable { let loadout: Loadout }
        do { let r: R = try await api.post("/api/ops/loadout/booking/\(bookingId)/\(path)", body); l = r.loadout; notice = (ok, true) }
        catch { notice = (error.localizedDescription, false) }
    }
}

/// Pick another truck or trailer, a piece of tagged equipment, or parts from a shelf.
private struct AddToLoadout: View {
    enum Tab: Hashable { case equipment, parts, trucks }
    @Environment(API.self) private var api
    @Environment(\.srTheme) private var t
    @Environment(\.dismiss) private var dismiss
    let bookingId: String; let done: (Loadout) -> Void
    @State private var o: LoadoutOptions?
    @State private var tab: Tab = .equipment
    @State private var qty: [String: Double] = [:]
    @State private var error: String?

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                FilterBar(options: [(Tab.equipment, "Equipment"), (.parts, "Parts and supplies"), (.trucks, "Trucks and trailers")], selection: $tab)
                if let error { Notice(text: error, ok: false).padding(.horizontal, 16) }
                List {
                    if let o {
                        switch tab {
                        case .equipment:
                            ForEach(o.assets) { a in
                                row(a.name, a.code ?? "", a.status == "in" ? nil : a.status.uppercased(), enabled: a.status == "in") { await add(["kind": "asset", "ref_id": a.id]) }
                            }
                        case .parts:
                            ForEach(o.items, id: \.key) { i in
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(i.name).font(.subheadline).foregroundStyle(t.text)
                                        Text("\(i.place ?? "") · \(i.qty == i.qty.rounded() ? String(Int(i.qty)) : String(i.qty)) on hand").font(.system(size: 11, design: .monospaced)).foregroundStyle(t.muted)
                                    }
                                    Spacer()
                                    Stepper("\(Int(qty[i.key] ?? 1))", value: Binding(get: { qty[i.key] ?? 1 }, set: { qty[i.key] = $0 }), in: 1...max(1, i.qty)).fixedSize().font(.system(size: 13, design: .monospaced))
                                    Button { Task { await add(["kind": "item", "ref_id": i.id, "qty": qty[i.key] ?? 1, "from_place": i.placeId]) } } label: { Image(systemName: "plus.circle.fill").font(.title3) }.foregroundStyle(t.accent).buttonStyle(.plain)
                                }.listRowBackground(t.surface)
                            }
                        case .trucks:
                            ForEach(o.units) { u in row(u.name, (u.type ?? "").capitalized, nil, enabled: true) { await add(["kind": "unit", "ref_id": u.id]) } }
                        }
                    } else { ProgressView().listRowBackground(t.surface) }
                }.scrollContentBackground(.hidden)
            }
            .background(t.canvas)
            .navigationTitle("Add to the load").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
            .task { o = try? await api.get("/api/ops/loadout/options") }
        }
    }
    private func row(_ title: String, _ sub: String, _ tag: String?, enabled: Bool, action: @escaping () async -> Void) -> some View {
        Button { Task { await action() } } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.subheadline).foregroundStyle(enabled ? t.text : t.muted)
                    if !sub.isEmpty { Text(sub).font(.system(size: 11, design: .monospaced)).foregroundStyle(t.muted) }
                }
                Spacer()
                if let tag { Text(tag).font(.system(size: 10, weight: .semibold, design: .monospaced)).foregroundStyle(SRTheme.standby) }
                else { Image(systemName: "plus.circle.fill").font(.title3).foregroundStyle(t.accent) }
            }
        }.disabled(!enabled).listRowBackground(t.surface)
    }
    private func add(_ body: [String: Any]) async {
        do { let l: Loadout = try await api.post("/api/ops/loadout/booking/\(bookingId)/items", body); done(l); error = nil; UIImpactFeedbackGenerator(style: .rigid).impactOccurred() }
        catch { self.error = error.localizedDescription }
    }
}

/// Crew: each upcoming job with what's going out, Accept or Ask for a change.
struct MyLoadouts: View {
    private struct R: Decodable { let bookings: [Loadout] }
    @Environment(API.self) private var api
    @State private var list: [Loadout] = []
    @State private var changeFor: String?
    @State private var note = ""
    @State private var notice: (String, Bool)?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if !list.isEmpty { Kicker(text: "What's going out") }
            if let n = notice { Notice(text: n.0, ok: n.1) }
            ForEach(list.prefix(3), id: \.booking.id) { l in
                let mine = l.crew.first { $0.personId == l.me } ?? l.crew.first
                VStack(alignment: .leading, spacing: 8) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(l.booking.number ?? "Job").font(.system(size: 15, weight: .semibold, design: .monospaced)).foregroundStyle(SR.copper)
                        Text("\(dayLocal(l.booking.startAt)) \(hhmmLocal(l.booking.startAt))").font(.system(size: 13, design: .monospaced)).foregroundStyle(SR.muted)
                        Spacer()
                        Text(offerLabel(mine?.offer?.status)).font(.system(size: 10, weight: .bold, design: .monospaced)).foregroundStyle(offerColor(mine?.offer?.status))
                    }
                    Text([l.booking.customer, l.booking.lsd].compactMap { $0 }.joined(separator: " · ")).font(.subheadline.weight(.semibold)).foregroundStyle(SR.text)
                    VStack(alignment: .leading, spacing: 4) {
                        Label(l.booking.unitNo, systemImage: "truck.box.fill").font(.subheadline.weight(.semibold))
                        ForEach(l.items.filter { $0.status != "returned" }) { i in
                            Label(qtyName(i), systemImage: itemIcon(i.kind)).font(.subheadline)
                        }
                    }.foregroundStyle(SR.text)
                    if mine?.offer == nil {
                        Text("Dispatch hasn't sent this one yet.").font(.caption).foregroundStyle(SR.muted)
                    } else if mine?.offer?.status != "accepted" {
                        HStack(spacing: 8) {
                            Button { Task { await accept(l) } } label: { Label("Accept", systemImage: "checkmark").frame(maxWidth: .infinity, minHeight: 40) }
                                .buttonStyle(.borderedProminent).tint(SR.copper)
                            Button { changeFor = l.booking.id } label: { Label("Change", systemImage: "pencil").frame(maxWidth: .infinity, minHeight: 40) }
                                .buttonStyle(.bordered).tint(SR.text)
                        }.buttonBorderShape(.roundedRectangle(radius: 4)).font(.subheadline.weight(.semibold))
                    } else {
                        Button { changeFor = l.booking.id } label: { Text("Something's different? Tell dispatch").font(.caption.weight(.semibold)) }.foregroundStyle(SR.copper)
                    }
                }.srCard(padding: 14)
            }
        }
        .task { await load() }
        .alert("What should change?", isPresented: Binding(get: { changeFor != nil }, set: { if !$0 { changeFor = nil } })) {
            TextField("e.g. need the jetter too", text: $note)
            Button("Send") { if let id = changeFor { Task { await change(id, decline: false) } } }
            Button("I can't make it", role: .destructive) { if let id = changeFor { Task { await change(id, decline: true) } } }
            Button("Cancel", role: .cancel) { note = "" }
        }
    }
    private func load() async { list = (try? await api.get("/api/ops/loadout/mine", as: R.self))?.bookings ?? [] }
    private func accept(_ l: Loadout) async {
        struct A: Decodable { let moved: [String]; let skipped: [String] }
        do {
            let r: A = try await api.post("/api/ops/loadout/booking/\(l.booking.id)/accept")
            SR.tap(.rigid)
            notice = ("Accepted. \(r.moved.isEmpty ? "" : "\(r.moved.count) item\(r.moved.count == 1 ? "" : "s") assigned to you for the job. ")\(r.skipped.isEmpty ? "" : "Dispatch will check: \(r.skipped.joined(separator: "; ")).")", r.skipped.isEmpty)
            await load()
        } catch { notice = (error.localizedDescription, false) }
    }
    private func change(_ id: String, decline: Bool) async {
        struct C: Decodable { let status: String }
        do { let _: C = try await api.post("/api/ops/loadout/booking/\(id)/changes", ["note": note, "decline": decline]); notice = (decline ? "Dispatch knows you can't make it." : "Sent to dispatch.", true); note = ""; await load() }
        catch { notice = (error.localizedDescription, false) }
        changeFor = nil
    }
}

/// Bookings store local "YYYY-MM-DDTHH:MM".
func hhmmLocal(_ s: String) -> String { s.count >= 16 ? String(s.dropFirst(11).prefix(5)) : s }
func dayLocal(_ s: String) -> String {
    let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"; guard let d = f.date(from: String(s.prefix(10))) else { return s }
    if Calendar.current.isDateInToday(d) { return "Today" }
    if Calendar.current.isDateInTomorrow(d) { return "Tomorrow" }
    let o = DateFormatter(); o.dateFormat = "EEE MMM d"; return o.string(from: d)
}

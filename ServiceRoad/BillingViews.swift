// Quotes (/api/ops/quotes) and Invoices (/api/ops/invoices): the same records and actions as the web app.
// Writes go to the same endpoints; in the read-only demo the server refuses them and the screen shows its message.
import SwiftUI

// MARK: - Shared bits

func money(_ v: Double?) -> String {
    guard let v else { return "—" }
    return v.formatted(.currency(code: "CAD").precision(.fractionLength(v.rounded() == v ? 0 : 2)))
}
func moneyShort(_ v: Double) -> String { v >= 1000 ? "$\(String(format: v >= 10000 ? "%.0f" : "%.1f", v / 1000))k" : money(v) }

struct LineItem: Decodable, Identifiable {
    let id: String; let code: String?; let label: String; let uom: String?; let qty: Double?; let rate: Double?; let amount: Double?
}

struct Figure: View {
    @Environment(\.srTheme) private var t
    let label: String; let value: String; var color: Color? = nil
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label).font(.system(size: 10, weight: .semibold, design: .monospaced)).tracking(1).foregroundStyle(t.muted)
            Text(value).font(.system(size: 22, weight: .semibold, design: .monospaced)).foregroundStyle(color ?? t.text)
                .contentTransition(.numericText()).lineLimit(1).minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading).padding(12).background(t.surface)
    }
}

struct FilterBar<F: Hashable>: View {
    @Environment(\.srTheme) private var t
    let options: [(F, String)]
    @Binding var selection: F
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

private struct LinesTable: View {
    @Environment(\.srTheme) private var t
    let lines: [LineItem]
    var body: some View {
        VStack(spacing: 0) {
            ForEach(lines) { l in
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(l.label).font(.subheadline).foregroundStyle(t.text)
                        Text("\(fmt(l.qty)) \(l.uom ?? "") × \(money(l.rate))").font(.system(size: 11, design: .monospaced)).foregroundStyle(t.muted)
                    }
                    Spacer()
                    Text(money(l.amount)).font(.system(size: 14, weight: .medium, design: .monospaced)).foregroundStyle(t.text)
                }
                .padding(.vertical, 10)
                Rectangle().fill(t.border).frame(height: 1)
            }
        }
    }
    private func fmt(_ v: Double?) -> String { guard let v else { return "" }; return v.rounded() == v ? String(Int(v)) : String(format: "%.1f", v) }
}

private struct Totals: View {
    @Environment(\.srTheme) private var t
    let subtotal: Double?, gst: Double?, total: Double?
    var body: some View {
        VStack(spacing: 6) {
            row("Subtotal", subtotal, bold: false); row("GST", gst, bold: false); row("Total", total, bold: true)
        }
    }
    private func row(_ l: String, _ v: Double?, bold: Bool) -> some View {
        HStack {
            Text(l.uppercased()).font(.system(size: 11, weight: .semibold, design: .monospaced)).tracking(1).foregroundStyle(t.muted)
            Spacer()
            Text(money(v)).font(.system(size: bold ? 20 : 14, weight: bold ? .semibold : .regular, design: .monospaced)).foregroundStyle(bold ? t.accent : t.text)
        }
    }
}

struct ActionButton: View {
    @Environment(\.srTheme) private var t
    let title: String; let icon: String; var primary = true; let action: () async -> Void
    @State private var busy = false
    var body: some View {
        Button { Task { busy = true; await action(); busy = false } } label: {
            HStack { Image(systemName: icon); Text(title); Spacer(); if busy { ProgressView().tint(primary ? t.canvas : t.text) } }
                .font(.system(size: 16, weight: .semibold)).padding(.horizontal, 16).frame(minHeight: 50)
                .foregroundStyle(primary ? t.canvas : t.text)
                .background(primary ? t.accent : t.surface, in: .rect(cornerRadius: 4))
                .overlay(RoundedRectangle(cornerRadius: 4).stroke(t.border))
        }
        .buttonStyle(.plain).disabled(busy)
        .sensoryFeedback(.impact(flexibility: .rigid), trigger: busy) { _, new in new }
    }
}

struct Notice: View {
    @Environment(\.srTheme) private var t
    let text: String; let ok: Bool
    var body: some View {
        Label(text, systemImage: ok ? "checkmark.circle" : "info.circle").font(.footnote).foregroundStyle(ok ? SRTheme.active : t.muted)
            .frame(maxWidth: .infinity, alignment: .leading).padding(12).background(t.surface).overlay(Rectangle().stroke(t.border))
    }
}

private func statusColor(_ s: String) -> Color {
    switch s { case "accepted", "paid": SRTheme.active; case "sent": SRTheme.scheduled; case "declined", "void", "overdue": SRTheme.urgent; default: SRTheme.standby }
}

// MARK: - Quotes

struct QuoteRow: Decodable, Identifiable, Hashable {
    let id: String; let number: String; let title: String; let status: String; let statusLabel: String?
    let total: Double?; let validUntil: String?; let estDate: String?; let customer: String?; let jobNumber: String?; let createdBy: String?
}
private struct QuotesResponse: Decodable {
    struct T: Decodable { let waiting: Double?; let acceptedNotBooked: Double?; let won90: Double? }
    let quotes: [QuoteRow]; let totals: T?
}
struct QuoteFull: Decodable {
    let id: String; let number: String; let title: String; let status: String
    let scope: String?; let estDate: String?; let hours: Double?; let validUntil: String?
    let subtotal: Double?; let gst: Double?; let total: Double?
    let customer: String?; let site: String?; let lsd: String?; let contact: String?; let contactEmail: String?
    let sentAt: String?; let acceptedAt: String?; let acceptedName: String?; let jobId: String?; let jobNumber: String?
    let lines: [LineItem]?
}

enum QuoteFilter: Hashable { case all, draft, sent, accepted }

struct QuotesView: View {
    @Environment(API.self) private var api
    @Environment(\.srTheme) private var t
    @State private var quotes: [QuoteRow] = []
    @State private var totals: QuotesResponse.T?
    @State private var filter: QuoteFilter = .all
    @State private var loaded = false
    @State private var error: String?

    private var shown: [QuoteRow] {
        quotes.filter { q in
            switch filter { case .all: true; case .draft: q.status == "draft"; case .sent: q.status == "sent"; case .accepted: q.status == "accepted" }
        }
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 1) {
                    Figure(label: "WAITING", value: moneyShort(totals?.waiting ?? 0), color: SRTheme.scheduled)
                    Figure(label: "WON, NOT BOOKED", value: moneyShort(totals?.acceptedNotBooked ?? 0), color: SRTheme.standby)
                    Figure(label: "WON 90 DAYS", value: moneyShort(totals?.won90 ?? 0), color: SRTheme.active)
                }
                .background(t.border).overlay(Rectangle().stroke(t.border)).padding(.horizontal, 16).padding(.top, 8)
                FilterBar(options: [(.all, "All"), (.draft, "Draft"), (.sent, "Sent"), (.accepted, "Accepted")], selection: $filter)
                ForEach(shown) { q in
                    NavigationLink(value: q) {
                        HStack(alignment: .top, spacing: 12) {
                            Rectangle().fill(statusColor(q.status)).frame(width: 3)
                            VStack(alignment: .leading, spacing: 4) {
                                HStack(alignment: .firstTextBaseline) {
                                    Text(q.customer ?? "No customer").font(.system(size: 17, weight: .semibold)).foregroundStyle(t.text).lineLimit(2)
                                    Spacer()
                                    Text(money(q.total)).font(.system(size: 15, weight: .semibold, design: .monospaced)).foregroundStyle(t.text)
                                }
                                Text(q.title).font(.subheadline).foregroundStyle(t.muted).lineLimit(1)
                                HStack(spacing: 8) {
                                    Text(q.number).foregroundStyle(t.accent)
                                    Text((q.statusLabel ?? q.status).uppercased()).foregroundStyle(statusColor(q.status))
                                    if let j = q.jobNumber { Text("→ \(j)") }
                                    Spacer()
                                    if let v = q.validUntil, !v.isEmpty { Text("VALID TO \(v)") }
                                }
                                .font(.system(size: 11, weight: .medium, design: .monospaced)).foregroundStyle(t.muted)
                            }
                        }
                        .padding(.horizontal, 16).padding(.vertical, 12).contentShape(.rect)
                    }.buttonStyle(.plain)
                    Rectangle().fill(t.border).frame(height: 1).padding(.leading, 16)
                }
                if loaded && shown.isEmpty { Text(error ?? "No quotes here.").foregroundStyle(t.muted).padding(16) }
            }
        }
        .background(t.canvas)
        .navigationTitle("Quotes")
        .navigationDestination(for: QuoteRow.self) { QuoteDetailView(id: $0.id) }
        .refreshable { await load() }
        .overlay { if !loaded { ProgressView().tint(t.accent) } }
        .task { await load() }
    }

    private func load() async {
        defer { loaded = true }
        do { let r: QuotesResponse = try await api.get("/api/ops/quotes"); quotes = r.quotes; totals = r.totals; error = nil }
        catch { self.error = error.localizedDescription }
    }
}

struct QuoteDetailView: View {
    @Environment(API.self) private var api
    @Environment(\.srTheme) private var t
    let id: String
    @State private var q: QuoteFull?
    @State private var notice: (String, Bool)?

    var body: some View {
        ScrollView {
            if let q {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(q.number).font(.system(size: 12, weight: .semibold, design: .monospaced)).foregroundStyle(t.accent)
                            Spacer()
                            Text(q.status.uppercased()).font(.system(size: 11, weight: .semibold, design: .monospaced)).foregroundStyle(statusColor(q.status))
                        }
                        Text(q.customer ?? "").font(.system(size: 26, weight: .semibold)).foregroundStyle(t.text)
                        Text(q.title).foregroundStyle(t.text)
                        if let s = q.scope, !s.isEmpty { Text(s).font(.subheadline).foregroundStyle(t.muted) }
                    }
                    SpecGrid(cells: [("SITE", q.site ?? "—"), ("LSD", q.lsd ?? "—"), ("WORK DATE", q.estDate ?? "—"), ("VALID TO", q.validUntil ?? "—"),
                                     ("CONTACT", q.contact ?? "—"), ("STATUS", q.acceptedAt?.isEmpty == false ? "Accepted by \(q.acceptedName ?? "")" : (q.sentAt?.isEmpty == false ? "Sent \(ago(q.sentAt))" : "Not sent"))])
                    Text("LINES").font(.system(size: 11, weight: .semibold, design: .monospaced)).tracking(1.2).foregroundStyle(t.muted)
                    LinesTable(lines: q.lines ?? [])
                    Totals(subtotal: q.subtotal, gst: q.gst, total: q.total)
                    if let n = notice { Notice(text: n.0, ok: n.1) }
                    VStack(spacing: 10) {
                        if ["draft", "sent"].contains(q.status) {
                            ActionButton(title: q.status == "draft" ? "Send to \(q.contact?.components(separatedBy: " ").first ?? "customer")" : "Send again", icon: "paperplane") { await act("/api/ops/quotes/\(q.id)/send", [:], ok: "Sent.") }
                            ActionButton(title: "Mark accepted", icon: "checkmark.seal", primary: false) { await act("/api/ops/quotes/\(q.id)/status", ["status": "accepted", "name": "Accepted by phone"], ok: "Marked accepted.") }
                        }
                        if q.status == "accepted" && q.jobId == nil {
                            ActionButton(title: "Make the job", icon: "shippingbox") { await act("/api/ops/quotes/\(q.id)/job", [:], ok: "Job created.") }
                        }
                        if let j = q.jobNumber { Notice(text: "Booked as \(j).", ok: true) }
                    }
                }
                .padding(16)
            } else { ProgressView().tint(t.accent).padding(40).frame(maxWidth: .infinity) }
        }
        .background(t.canvas)
        .navigationBarTitleDisplayMode(.inline)
        .task { await load() }
    }

    private func load() async { q = try? await api.get("/api/ops/quotes/\(id)") }
    private func act(_ path: String, _ body: [String: Any], ok: String) async {
        do { let _: OK? = try await api.post(path, body); notice = (ok, true); await load() }
        catch { notice = (error.localizedDescription, false) }
    }
}

// MARK: - Invoices

struct InvoiceRow: Decodable, Identifiable, Hashable {
    let id: String; let number: String; let status: String; let issueDate: String?; let dueDate: String?
    let po: String?; let total: Double?; let customer: String?; let ntickets: Int?; let overdue: Bool?
}
struct ReadyTicket: Decodable, Identifiable, Hashable {
    let id: String; let number: String; let workDate: String?; let total: Double?; let customer: String?; let unitNo: String?; let jobNumber: String?
}
private struct InvoicesResponse: Decodable { let invoices: [InvoiceRow]; let ready: [ReadyTicket]? }
struct InvoiceFull: Decodable {
    struct Ticket: Decodable, Identifiable {
        let id: String; let number: String; let workDate: String?; let subtotal: Double?; let signedName: String?; let unitNo: String?; let jobNumber: String?; let lsd: String?
        let lines: [LineItem]?
    }
    let id: String; let number: String; let status: String; let issueDate: String?; let dueDate: String?; let po: String?; let afe: String?
    let subtotal: Double?; let gst: Double?; let total: Double?; let customer: String?; let termsDays: Int?; let paidAt: String?
    let tickets: [Ticket]?
}

enum InvoiceFilter: Hashable { case ready, unpaid, overdue, paid }

struct InvoicesView: View {
    @Environment(API.self) private var api
    @Environment(\.srTheme) private var t
    @State private var invoices: [InvoiceRow] = []
    @State private var ready: [ReadyTicket] = []
    @State private var filter: InvoiceFilter = .unpaid
    @State private var loaded = false
    @State private var notice: (String, Bool)?

    private var unpaid: [InvoiceRow] { invoices.filter { $0.status != "paid" && $0.status != "void" } }
    private var overdue: [InvoiceRow] { invoices.filter { $0.overdue == true } }
    private var shownInvoices: [InvoiceRow] {
        switch filter { case .unpaid: unpaid; case .overdue: overdue; case .paid: invoices.filter { $0.status == "paid" }; case .ready: [] }
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 1) {
                    Figure(label: "READY", value: moneyShort(ready.compactMap(\.total).reduce(0, +)), color: SRTheme.active)
                    Figure(label: "UNPAID", value: moneyShort(unpaid.compactMap(\.total).reduce(0, +)), color: SRTheme.scheduled)
                    Figure(label: "OVERDUE", value: "\(overdue.count)", color: overdue.isEmpty ? nil : SRTheme.urgent)
                }
                .background(t.border).overlay(Rectangle().stroke(t.border)).padding(.horizontal, 16).padding(.top, 8)
                FilterBar(options: [(.ready, "Ready \(ready.count)"), (.unpaid, "Unpaid"), (.overdue, "Overdue"), (.paid, "Paid")], selection: $filter)
                if filter == .ready {
                    if let n = notice { Notice(text: n.0, ok: n.1).padding(.horizontal, 16).padding(.bottom, 8) }
                    if !ready.isEmpty {
                        ActionButton(title: "Invoice all \(ready.count) tickets", icon: "doc.richtext") {
                            do { let _: OK? = try await api.post("/api/ops/invoices", ["ticket_ids": ready.map(\.id)]); notice = ("Invoices made, one per customer and PO.", true); await load() }
                            catch { notice = (error.localizedDescription, false) }
                        }.padding(.horizontal, 16).padding(.bottom, 8)
                    }
                    ForEach(ready) { r in
                        HStack(alignment: .top) {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(r.customer ?? "").font(.system(size: 16, weight: .semibold)).foregroundStyle(t.text)
                                Text("\(r.number) · \(r.jobNumber ?? "") · \(r.unitNo ?? "") · \(r.workDate ?? "")").font(.system(size: 11, design: .monospaced)).foregroundStyle(t.muted)
                            }
                            Spacer()
                            Text(money(r.total)).font(.system(size: 15, weight: .semibold, design: .monospaced)).foregroundStyle(t.text)
                        }
                        .padding(.horizontal, 16).padding(.vertical, 12)
                        Rectangle().fill(t.border).frame(height: 1).padding(.leading, 16)
                    }
                } else {
                    ForEach(shownInvoices) { i in
                        NavigationLink(value: i) {
                            HStack(alignment: .top, spacing: 12) {
                                Rectangle().fill(i.overdue == true ? SRTheme.urgent : statusColor(i.status)).frame(width: 3)
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack(alignment: .firstTextBaseline) {
                                        Text(i.customer ?? "").font(.system(size: 17, weight: .semibold)).foregroundStyle(t.text).lineLimit(2)
                                        Spacer()
                                        Text(money(i.total)).font(.system(size: 15, weight: .semibold, design: .monospaced)).foregroundStyle(t.text)
                                    }
                                    HStack(spacing: 8) {
                                        Text(i.number).foregroundStyle(t.accent)
                                        Text((i.overdue == true ? "OVERDUE" : i.status.uppercased())).foregroundStyle(i.overdue == true ? SRTheme.urgent : statusColor(i.status))
                                        if let p = i.po, !p.isEmpty { Text(p) }
                                        Spacer()
                                        Text("DUE \(i.dueDate ?? "")")
                                    }
                                    .font(.system(size: 11, weight: .medium, design: .monospaced)).foregroundStyle(t.muted)
                                }
                            }
                            .padding(.horizontal, 16).padding(.vertical, 12).contentShape(.rect)
                        }.buttonStyle(.plain)
                        Rectangle().fill(t.border).frame(height: 1).padding(.leading, 16)
                    }
                }
            }
        }
        .background(t.canvas)
        .navigationTitle("Invoices")
        .navigationDestination(for: InvoiceRow.self) { InvoiceDetailView(id: $0.id) }
        .refreshable { await load() }
        .overlay { if !loaded { ProgressView().tint(t.accent) } }
        .task { await load() }
    }

    private func load() async {
        defer { loaded = true }
        if let r = try? await api.get("/api/ops/invoices", as: InvoicesResponse.self) { invoices = r.invoices; ready = r.ready ?? [] }
    }
}

struct InvoiceDetailView: View {
    @Environment(API.self) private var api
    @Environment(\.srTheme) private var t
    let id: String
    @State private var inv: InvoiceFull?
    @State private var notice: (String, Bool)?

    var body: some View {
        ScrollView {
            if let inv {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(inv.number).font(.system(size: 12, weight: .semibold, design: .monospaced)).foregroundStyle(t.accent)
                            Spacer()
                            Text(inv.status.uppercased()).font(.system(size: 11, weight: .semibold, design: .monospaced)).foregroundStyle(statusColor(inv.status))
                        }
                        Text(inv.customer ?? "").font(.system(size: 26, weight: .semibold)).foregroundStyle(t.text)
                    }
                    SpecGrid(cells: [("ISSUED", inv.issueDate ?? "—"), ("DUE", inv.dueDate ?? "—"), ("PO", (inv.po ?? "").isEmpty ? "—" : inv.po!),
                                     ("AFE", (inv.afe ?? "").isEmpty ? "—" : inv.afe!), ("TERMS", inv.termsDays.map { "Net \($0)" } ?? "—"), ("PAID", (inv.paidAt ?? "").isEmpty ? "Not yet" : String(inv.paidAt!.prefix(10)))])
                    ForEach(inv.tickets ?? []) { tk in
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text(tk.number).font(.system(size: 12, weight: .semibold, design: .monospaced)).foregroundStyle(t.accent)
                                Text("\(tk.jobNumber ?? "") · \(tk.unitNo ?? "") · \(tk.workDate ?? "")").font(.system(size: 11, design: .monospaced)).foregroundStyle(t.muted)
                                Spacer()
                            }
                            if let s = tk.signedName, !s.isEmpty { Text("Signed by \(s)\(tk.lsd.map { " at \($0)" } ?? "")").font(.caption).foregroundStyle(t.muted) }
                            LinesTable(lines: tk.lines ?? [])
                        }
                    }
                    Totals(subtotal: inv.subtotal, gst: inv.gst, total: inv.total)
                    if let n = notice { Notice(text: n.0, ok: n.1) }
                    VStack(spacing: 10) {
                        if inv.status == "draft" { ActionButton(title: "Mark sent", icon: "paperplane") { await act("sent") } }
                        if inv.status != "paid" && inv.status != "void" { ActionButton(title: "Mark paid", icon: "checkmark.circle", primary: inv.status != "draft") { await act("paid") } }
                    }
                }
                .padding(16)
            } else { ProgressView().tint(t.accent).padding(40).frame(maxWidth: .infinity) }
        }
        .background(t.canvas)
        .navigationBarTitleDisplayMode(.inline)
        .task { await load() }
    }

    private func load() async { inv = try? await api.get("/api/ops/invoices/\(id)") }
    private func act(_ status: String) async {
        do { let _: OK? = try await api.post("/api/ops/invoices/\(id)/status", ["status": status]); notice = ("Marked \(status).", true); await load() }
        catch { notice = (error.localizedDescription, false) }
    }
}

/// Two-column spec grid with hairline dividers.
struct SpecGrid: View {
    @Environment(\.srTheme) private var t
    let cells: [(String, String)]
    var body: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 1), GridItem(.flexible(), spacing: 1)], spacing: 1) {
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

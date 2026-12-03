import SwiftUI

/// The crew's field tickets, newest first, with where each one stands.
struct TicketsView: View {
    @Environment(API.self) private var api
    @State private var tickets: [Ticket] = []
    @State private var loaded = false

    var body: some View {
        RootStack {
            List(tickets) { t in
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(t.number).font(.headline)
                        Spacer()
                        Text(label(t.status)).font(.caption.weight(.semibold)).padding(.horizontal, 8).padding(.vertical, 3)
                            .background(color(t.status).opacity(0.15), in: Capsule()).foregroundStyle(color(t.status))
                    }
                    Text(t.customer ?? "")
                    Text([t.jobNumber, t.unitNo, t.workDate].compactMap { $0 }.joined(separator: " · ")).font(.footnote).foregroundStyle(.secondary)
                }
                .padding(.vertical, 4)
            }
            .overlay { if loaded && tickets.isEmpty { ContentUnavailableView("No tickets yet", systemImage: "doc.text") } }
            .navigationTitle("Tickets")
            .refreshable { await load() }
            .task { await load() }
        }
    }

    private func load() async {
        tickets = (try? await api.get("/api/ops/tickets", as: TicketsResponse.self))?.tickets ?? []
        loaded = true
    }
    private func label(_ s: String) -> String {
        ["draft": "Draft", "submitted": "Waiting on customer", "signed": "Customer approved", "approved": "Approved", "invoiced": "Invoiced", "disputed": "Disputed"][s] ?? s.capitalized
    }
    private func color(_ s: String) -> Color {
        switch s { case "disputed": .red; case "submitted": .orange; case "signed", "approved": .blue; case "invoiced": .green; default: .secondary }
    }
}

/// Ask anything. Answers come from the company's own records, within what this role may see, with sources.
struct AskView: View {
    @Environment(API.self) private var api
    @Environment(Session.self) private var session
    @State private var question = ""
    @State private var answer: AskResponse?
    @State private var asking = false
    @State private var error: String?

    var body: some View {
        RootStack {
            Form {
                Section {
                    TextField("When is my next job? What's the gate code at 15-09?", text: $question, axis: .vertical)
                        .lineLimit(2...5)
                    Button {
                        Task { await ask() }
                    } label: {
                        HStack { Text("Ask"); if asking { Spacer(); ProgressView() } }.frame(minHeight: 36)
                    }
                    .disabled(question.trimmingCharacters(in: .whitespaces).count < 2 || asking)
                }
                if let a = answer {
                    Section("Answer") { Text(a.answer).textSelection(.enabled) }
                    if let ev = a.evidence, !ev.isEmpty {
                        Section("From these records") {
                            ForEach(Array(ev.enumerated()), id: \.offset) { i, e in Text("\(i + 1). \(e.summary ?? "")").font(.footnote) }
                        }
                    }
                }
                if let error { Section { Text(error).foregroundStyle(.red) } }
            }
            .scrollContentBackground(.hidden).background(SR.ink)
            .navigationTitle("Ask")
            .onAppear { if !session.askDraft.isEmpty { question = session.askDraft; session.askDraft = ""; Task { await ask() } } }
        }
    }

    private func ask() async {
        asking = true; error = nil
        defer { asking = false }
        do { answer = try await api.post("/api/ask", ["question": question]) } catch { self.error = error.localizedDescription }
    }
}

struct MeView: View {
    @Environment(API.self) private var api
    @Environment(Session.self) private var session
    @State private var showAccess = false

    var body: some View {
        RootStack {
            Form {
                Section {
                    LabeledContent("Name", value: session.name)
                    LabeledContent("Company", value: session.meta?.company.name ?? "")
                    LabeledContent("Role", value: session.meta?.role.capitalized ?? "")
                    LabeledContent("Connected to", value: api.server.label)
                }
                if session.isGuest {
                    Section {
                        Text("You're looking at a made-up company. Nothing you tap is saved.")
                        Link("Book a 20-minute walkthrough", destination: URL(string: "https://serviceroad.ca/#contact")!)
                    }
                }
                Section {
                    Button { showAccess = true } label: { Label("Phone access", systemImage: "lock.shield") }
                }
                Section {
                    Button("Sign out", role: .destructive) { Task { await session.signOut(api) } }
                } footer: {
                    Text("Service Road \(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "") (\(Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? ""))")
                        .font(.system(size: 11, design: .monospaced)).frame(maxWidth: .infinity).padding(.top, 8)
                }
            }
            .scrollContentBackground(.hidden).background(SR.ink)
            .navigationTitle("Me")
            .sheet(isPresented: $showAccess) { NavigationStack { PermissionsView() }.presentationBackground(SR.ink) }
        }
    }
}

import SwiftUI

/// Sign in with an emailed code, or look around the Northbound demo in any role with no account.
struct SignInView: View {
    @Environment(API.self) private var api
    @Environment(Session.self) private var session
    @State private var email = ""
    @State private var code = ""
    @State private var sent = false
    @State private var busy: String?
    @State private var error: String?

    private let roles: [(id: String, title: String, line: String, icon: String)] = [
        ("field", "Crew", "My day, the clock, tickets", "person.badge.clock.fill"),
        ("sales", "Sales", "Facility map and routes", "map.fill"),
        ("owner", "Owner", "Money, the brief, everything", "building.2.fill"),
        ("dispatcher", "Dispatcher", "Today's jobs and trucks", "truck.box.fill"),
        ("office", "Office", "Tickets, invoices, time", "doc.text.fill"),
        ("customer", "Customer", "Their jobs and tickets", "person.2.fill"),
    ]

    var body: some View {
        @Bindable var api = api
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                header
                if api.server != .solutions {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Look around, no account").font(.title3.bold())
                        Text("Northbound Field Services is a made-up company running the real app. Pick who you want to be. Nothing you tap is saved.")
                            .font(.subheadline).foregroundStyle(.secondary)
                        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                            ForEach(roles, id: \.id) { r in
                                Button { Task { await run(r.id) { let _: OK = try await api.post("/api/try", ["role": r.id]) } } } label: {
                                    VStack(alignment: .leading, spacing: 8) {
                                        HStack { Image(systemName: r.icon).font(.title2).foregroundStyle(Color.accentColor); Spacer(); if busy == r.id { ProgressView() } }
                                        Text(r.title).font(.headline)
                                        Text(r.line).font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.leading)
                                    }
                                    .frame(maxWidth: .infinity, minHeight: 96, alignment: .topLeading)
                                    .padding(14)
                                    .background(.background, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                                    .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(.quaternary))
                                }
                                .buttonStyle(.plain)
                                .disabled(busy != nil)
                            }
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 12) {
                    Text("Sign in").font(.title3.bold())
                    if !sent {
                        TextField("Work email", text: $email).textContentType(.emailAddress).keyboardType(.emailAddress).textInputAutocapitalization(.never)
                            .padding(14).background(.background, in: RoundedRectangle(cornerRadius: 14))
                        Button { Task { await run("email") { let _: OK = try await api.post("/api/auth/code", ["email": email]); sent = true } } } label: {
                            Text("Email me a code").font(.headline).frame(maxWidth: .infinity, minHeight: 50)
                        }.buttonStyle(.borderedProminent).disabled(email.isEmpty || busy != nil)
                    } else {
                        Text("We sent a code to \(email).").font(.subheadline).foregroundStyle(.secondary)
                        TextField("6-digit code", text: $code).textContentType(.oneTimeCode).keyboardType(.numberPad).font(.title2.monospacedDigit())
                            .padding(14).background(.background, in: RoundedRectangle(cornerRadius: 14))
                        Button { Task { await run("verify") { let _: Me = try await api.post("/api/auth/verify", ["email": email, "code": code]) } } } label: {
                            Text("Sign in").font(.headline).frame(maxWidth: .infinity, minHeight: 50)
                        }.buttonStyle(.borderedProminent).disabled(code.count != 6 || busy != nil)
                        Button("Use a different email") { sent = false; code = "" }.frame(maxWidth: .infinity)
                    }
                }

                Picker("Connect to", selection: $api.server) { ForEach(availableServers) { Text($0.label).tag($0) } }
                    .pickerStyle(.menu).frame(maxWidth: .infinity, alignment: .center).font(.footnote)
            }
            .padding(.horizontal, 20).padding(.bottom, 32)
        }
        .background(Color(.systemGroupedBackground))
        .alert("Couldn't do that", isPresented: .constant(error != nil), actions: { Button("OK") { error = nil } }, message: { Text(error ?? "") })
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Image(systemName: "drop.fill").font(.title2).foregroundStyle(.white)
                    .frame(width: 44, height: 44).background(Color.accentColor.gradient, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                Text("Service Road").font(.headline)
            }
            Text("Your whole operation, in your pocket.").font(.largeTitle.bold()).fixedSize(horizontal: false, vertical: true)
            Text("Jobs, the clock, tickets, every facility on a map, and answers from your own records.").foregroundStyle(.secondary)
        }
        .padding(.top, 24)
    }

    private var availableServers: [Server] {
        #if DEBUG
        Server.allCases
        #else
        [.demo, .solutions]
        #endif
    }

    private func run(_ key: String, _ work: () async throws -> Void) async {
        busy = key
        defer { busy = nil }
        do { try await work(); await session.restore(api) } catch { self.error = error.localizedDescription }
    }
}

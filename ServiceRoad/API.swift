// Talks to the same Service Road Ops API as the web app. The session cookie the server sets is kept by
// URLSession's shared cookie store, so every request after sign-in carries it. Role rules stay on the server.
import Foundation

struct APIError: LocalizedError, Sendable {
    let message: String
    var errorDescription: String? { message }
}

enum Server: String, CaseIterable, Identifiable {
    case demo = "https://demo.serviceroad.ca"
    case solutions = "https://app.example.com"
    case thisMac = "http://localhost:8794"
    var id: String { rawValue }
    var label: String {
        switch self {
        case .demo: "Northbound demo"
        case .solutions: "Company workspace"
        case .thisMac: "This Mac (testing)"
        }
    }
}

@Observable
final class API {
    var server: Server {
        didSet { UserDefaults.standard.set(server.rawValue, forKey: "server") }
    }

    init() {
        server = Server(rawValue: UserDefaults.standard.string(forKey: "server") ?? "") ?? .demo
    }

    private var base: URL { URL(string: server.rawValue)! }
    /// Path may carry a query string, so resolve it against the server instead of appending it as a path.
    private func url(_ path: String) -> URL { URL(string: path, relativeTo: base)!.absoluteURL }

    private let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.keyDecodingStrategy = .convertFromSnakeCase
        return d
    }()

    func get<T: Decodable>(_ path: String, as type: T.Type = T.self) async throws -> T {
        try await send(URLRequest(url: url(path)), as: type)
    }

    func post<T: Decodable>(_ path: String, _ body: [String: Any] = [:], as type: T.Type = T.self) async throws -> T {
        var r = URLRequest(url: url(path))
        r.httpMethod = "POST"
        r.setValue("application/json", forHTTPHeaderField: "content-type")
        r.httpBody = try JSONSerialization.data(withJSONObject: body)
        return try await send(r, as: type)
    }

    /// Loosely typed read, for screens that show a summary of a big response.
    func json(_ path: String) async throws -> [String: Any] {
        let (data, response) = try await URLSession.shared.data(for: URLRequest(url: url(path)))
        guard let h = response as? HTTPURLResponse, (200..<300).contains(h.statusCode) else { throw APIError(message: "Couldn't load that.") }
        return (try JSONSerialization.jsonObject(with: data)) as? [String: Any] ?? [:]
    }

    func patch<T: Decodable>(_ path: String, _ body: [String: Any] = [:], as type: T.Type = T.self) async throws -> T {
        var r = URLRequest(url: url(path))
        r.httpMethod = "PATCH"
        r.setValue("application/json", forHTTPHeaderField: "content-type")
        r.httpBody = try JSONSerialization.data(withJSONObject: body)
        return try await send(r, as: type)
    }

    func delete<T: Decodable>(_ path: String, as type: T.Type = T.self) async throws -> T {
        var r = URLRequest(url: url(path))
        r.httpMethod = "DELETE"
        return try await send(r, as: type)
    }

    private func send<T: Decodable>(_ request: URLRequest, as type: T.Type) async throws -> T {
        var r = request
        r.timeoutInterval = 60
        let (data, response) = try await URLSession.shared.data(for: r)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(status) else {
            let msg = (try? JSONDecoder().decode(ErrorBody.self, from: data))?.error
            throw APIError(message: msg ?? (status == 401 ? "Sign in first." : "Something went wrong (\(status))."))
        }
        return try decoder.decode(T.self, from: data)
    }

    func clearSession() {
        HTTPCookieStorage.shared.cookies?.forEach { HTTPCookieStorage.shared.deleteCookie($0) }
    }
}

private struct ErrorBody: Decodable { let error: String? }
struct OK: Decodable { let ok: Bool? }

// MARK: - Models (only the fields the app shows)

struct Meta: Decodable {
    struct Company: Decodable { let name: String }
    let role: String
    let company: Company
    let permissions: [String]?
}

struct Me: Decodable {
    struct User: Decodable { let id: String; let name: String; let email: String }
    let user: User
}

struct SheetsResponse: Decodable { let date: String; let sheets: [Sheet] }
struct Sheet: Decodable { let name: String; let stops: [Stop] }
struct Stop: Decodable, Identifiable {
    let bid: String
    let jobId: String
    let number: String
    let title: String
    let scope: String?
    let customer: String?
    let siteName: String?
    let lsd: String?
    let lat: Double?
    let lon: Double?
    let accessNotes: String?
    let contactName: String?
    let contactPhone: String?
    let unitNo: String?
    let startAt: String
    let endAt: String
    var id: String { bid }
}

struct ClockResponse: Decodable {
    struct Tap: Decodable, Identifiable { let id: String; let action: String; let at: String?; let local: String?; let label: String? }
    let linked: Bool
    let taps: [Tap]?
    let policy: String?
}

struct TicketsResponse: Decodable { let tickets: [Ticket] }
struct Ticket: Decodable, Identifiable {
    let id: String
    let number: String
    let status: String
    let workDate: String
    let total: Double?
    let customer: String?
    let unitNo: String?
    let jobNumber: String?
}

struct AskResponse: Decodable {
    struct Evidence: Decodable { let id: String?; let summary: String? }
    let answer: String
    let evidence: [Evidence]?
}

// MARK: - Facilities and routes

struct Planned: Decodable, Hashable { let who: String; let day: String }
struct Facility: Decodable, Identifiable, Hashable {
    let id: String
    let name: String
    let operatorName: String?
    let type: String?
    let subtype: String?
    let status: String?
    let lsd: String?
    let lat: Double
    let lon: Double
    let planned: [Planned]?
    var isActive: Bool { status?.lowercased().hasPrefix("active") ?? false }
}
struct FacilitiesResponse: Decodable { let facilities: [Facility] }

struct FacilityDetail: Decodable {
    struct Site: Decodable, Identifiable { let id: String; let name: String?; let customer: String?; let accessNotes: String? }
    struct Contact: Decodable, Identifiable { let id: String; let name: String; let role: String?; let phone: String?; let email: String? }
    struct Job: Decodable, Identifiable { let id: String; let number: String; let title: String?; let status: String?; let reqStart: String? }
    struct Ours: Decodable { let sites: [Site]; let contacts: [Contact]; let jobs: [Job] }
    struct Licence: Decodable { let licence: String; let licensee: String?; let issuedDate: String?; let substance: String?; let km: Double? }
    struct Spud: Decodable { let uwi: String; let licensee: String?; let activityAt: String?; let rig: String?; let km: Double? }
    struct Drilling: Decodable { let licences: [Licence]; let spuds: [Spud] }
    struct Near: Decodable, Identifiable { let id: String; let name: String; let km: Double? }
    struct Plan: Decodable { let who: String; let day: String; let note: String?; let mine: Bool? }
    let facility: Facility
    let ours: Ours
    let drilling: Drilling
    let nearby: [Near]
    let planned: [Plan]
    let notes: Int?
}

struct RouteResponse: Decodable {
    struct Stop: Decodable, Identifiable { let id: String; let facilityId: String; let name: String; let operatorName: String?; let lsd: String?; let lat: Double?; let lon: Double?; let alsoPlanned: [Planned]? }
    let day: String
    let stops: [Stop]
}
struct OptimizeResponse: Decodable { let totalKm: Double; let totalMinutes: Double; let from: String }

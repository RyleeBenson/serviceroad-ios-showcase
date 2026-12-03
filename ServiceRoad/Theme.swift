// Service Road look: black canvas, copper accent, heavy condensed numerals (scoreboard energy), mono labels.
import SwiftUI
import UIKit

enum SR {
    static let ink = Color(hex: 0x0F131A)        // v2.0 Night canvas
    static let panel = Color(hex: 0x181E29)      // v2.0 surface
    static let panel2 = Color(hex: 0x0B0E14)     // v2.0 recessed well
    static let line = Color.white.opacity(0.08)
    static let text = Color(red: 0.949, green: 0.933, blue: 0.910)       // #F2EEE8
    static let muted = Color(red: 0.635, green: 0.616, blue: 0.584)      // #A29D95
    static let copper = Color(hex: 0xC87533)     // v2.0 accent
    static let copperLo = Color(red: 0.722, green: 0.455, blue: 0.247)   // #B8743F
    static let go = SRTheme.active
    static let warn = SRTheme.standby
    static let stop = SRTheme.urgent
    static let info = SRTheme.scheduled

    /// Big scoreboard numbers and headlines.
    static func display(_ size: CGFloat, _ weight: Font.Weight = .heavy) -> Font { .system(size: size, weight: weight).width(.compressed) }
    /// Mono labels: unit numbers, times, section heads.
    static func mono(_ size: CGFloat = 11, _ weight: Font.Weight = .semibold) -> Font { .system(size: size, weight: weight, design: .monospaced) }

    static func status(_ s: String?) -> Color {
        switch (s ?? "").lowercased() {
        case "in_progress", "on_site", "arrived", "working", "busy": go
        case "scheduled", "booked", "dispatched", "confirmed", "en_route": info
        case "requested", "needs_crew", "pending", "quoted": warn
        case "maintenance", "down", "out_of_service", "blocked", "disputed": stop
        case "done", "complete", "completed", "invoiced": muted
        default: copper
        }
    }

    static func tap(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .light) { UIImpactFeedbackGenerator(style: style).impactOccurred() }
}

/// Mono, uppercase, tracked: the section head used everywhere.
struct Kicker: View {
    let text: String
    var color: Color = SR.copper
    var body: some View {
        Text(text.uppercased()).font(SR.mono(11)).tracking(1.6).foregroundStyle(color)
    }
}

/// Initials in a coloured square: avatars for people and channels, picked from the name so they stay stable.
struct Avatar: View {
    let name: String
    var size: CGFloat = 36
    private var initials: String {
        let parts = name.split(separator: " ").prefix(2)
        return parts.map { String($0.prefix(1)) }.joined().uppercased()
    }
    private var hue: Double { Double(abs(name.hashValue % 360)) / 360 }
    var body: some View {
        Text(initials.isEmpty ? "·" : initials)
            .font(SR.display(size * 0.46, .bold))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(Color(hue: stableHue, saturation: 0.35, brightness: 0.42), in: .rect(cornerRadius: size * 0.22))
    }
    private var stableHue: Double { Double(name.unicodeScalars.reduce(0) { ($0 &* 31 &+ Int($1.value)) % 997 }) / 997 }
}

/// A status pill with a live dot.
struct StatusPill: View {
    let label: String
    let color: Color
    var body: some View {
        HStack(spacing: 5) {
            Circle().fill(color).frame(width: 6, height: 6)
            Text(label.replacingOccurrences(of: "_", with: " ").uppercased()).font(SR.mono(10)).tracking(0.8)
        }
        .foregroundStyle(color)
        .padding(.horizontal, 8).padding(.vertical, 4)
        .background(color.opacity(0.12), in: .capsule)
    }
}

extension View {
    /// Dark card used for every block.
    func srCard(padding: CGFloat = 14) -> some View {
        self.padding(padding)
            .background(SR.panel, in: .rect(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(SR.line))
    }
}

/// "2026-11-29T07:30" or "07:30" → hours as a Double (7.5).
func hourOf(_ s: String?) -> Double? {
    guard let s else { return nil }
    let t = s.contains("T") ? String(s.split(separator: "T").last ?? "") : s
    let p = t.split(separator: ":")
    guard p.count >= 2, let h = Double(p[0]), let m = Double(p[1].prefix(2)) else { return nil }
    return h + m / 60
}
func dayOf(_ s: String?) -> String { String((s ?? "").prefix(10)) }
func hhmm(_ s: String?) -> String {
    guard let s else { return "" }
    let t = s.contains("T") ? String(s.split(separator: "T").last ?? "") : s
    return String(t.prefix(5))
}
/// "2026-11-29T01:43:41.753Z" → "2h" style age.
func ago(_ iso: String?) -> String {
    guard let iso else { return "" }
    let f = ISO8601DateFormatter(); f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
    guard let d = f.date(from: iso) ?? ISO8601DateFormatter().date(from: iso) else { return "" }
    let s = Int(Date.now.timeIntervalSince(d))
    if s < 60 { return "now" }
    if s < 3600 { return "\(s / 60)m" }
    if s < 86400 { return "\(s / 3600)h" }
    return "\(s / 86400)d"
}


private struct InStackKey: EnvironmentKey { static let defaultValue = false }
extension EnvironmentValues { var inNavigationStack: Bool { get { self[InStackKey.self] } set { self[InStackKey.self] = newValue } } }

/// A screen that is a tab's root owns its navigation stack; pushed from More, it joins the stack it's in instead of
/// nesting a second one (which SwiftUI won't push).
struct RootStack<Content: View>: View {
    @Environment(\.inNavigationStack) private var inStack
    @ViewBuilder let content: Content
    var body: some View {
        if inStack { content } else { NavigationStack { content.environment(\.inNavigationStack, true) } }
    }
}

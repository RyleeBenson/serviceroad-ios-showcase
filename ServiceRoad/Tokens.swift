// Service Road v2.0 tokens: "Restrained Corporate Telemetry". Night Shift (default) and Paper (high glare).
// Values come from docs/master-style-sheet-and-pagemap.md; the website uses the same numbers as CSS variables.
import SwiftUI

enum SRMode: String { case night, paper }

struct SRTheme {
    let mode: SRMode
    let canvasHex: UInt32, surfaceHex: UInt32, wellHex: UInt32, accentHex: UInt32
    let text: Color, muted: Color, border: Color

    var canvas: Color { Color(hex: canvasHex) }
    var surface: Color { Color(hex: surfaceHex) }
    var well: Color { Color(hex: wellHex) }
    var accent: Color { Color(hex: accentHex) }

    static func make(_ mode: SRMode) -> SRTheme {
        switch mode {
        case .night:
            SRTheme(mode: .night, canvasHex: 0x0F131A, surfaceHex: 0x181E29, wellHex: 0x0B0E14, accentHex: 0xC87533,
                    text: Color(hex: 0xF2EEE8), muted: Color(hex: 0xA29D95), border: Color.white.opacity(0.08))
        case .paper:
            SRTheme(mode: .paper, canvasHex: 0xF4F1EA, surfaceHex: 0xFFFFFF, wellHex: 0xE8E3D9, accentHex: 0x9E551E,
                    text: Color(hex: 0x111111), muted: Color(hex: 0x52525B), border: Color(hex: 0x18181B))
        }
    }

    // Surgical status signals, shared by both modes.
    static let active = Color(hex: 0x10B981)
    static let scheduled = Color(hex: 0x3B82F6)
    static let urgent = Color(hex: 0xD93829)
    static let standby = Color(hex: 0xD97706)
}

extension Color {
    init(hex: UInt32) { self.init(red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255, blue: Double(hex & 0xFF) / 255) }
}

private struct SRThemeKey: EnvironmentKey { static let defaultValue = SRTheme.make(.night) }
extension EnvironmentValues { var srTheme: SRTheme { get { self[SRThemeKey.self] } set { self[SRThemeKey.self] = newValue } } }

/// Holds the chosen mode. Glare never switches the theme by itself: it raises a prompt the person can accept.
@Observable
final class ThemeStore {
    static let glareThreshold: CGFloat = 0.75
    private let defaults: UserDefaults

    var mode: SRMode { didSet { defaults.set(mode.rawValue, forKey: "srMode"); if mode == .paper { glarePrompt = false } } }
    var glarePrompt = false
    var theme: SRTheme { .make(mode) }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        mode = SRMode(rawValue: defaults.string(forKey: "srMode") ?? "") ?? .night
    }

    /// Screen brightness 0...1, sampled when the app becomes active.
    func considerBrightness(_ b: CGFloat) {
        glarePrompt = mode == .night && b > Self.glareThreshold
    }
}

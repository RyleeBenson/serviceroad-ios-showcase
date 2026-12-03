import XCTest
@testable import ServiceRoad

@MainActor final class TokensTests: XCTestCase {
    // Fails if the Night Shift canvas or accent drift from the v2.0 style sheet.
    func testNightTokens() {
        let t = SRTheme.make(.night)
        XCTAssertEqual(t.canvasHex, 0x0F131A)
        XCTAssertEqual(t.surfaceHex, 0x181E29)
        XCTAssertEqual(t.wellHex, 0x0B0E14)
        XCTAssertEqual(t.accentHex, 0xC87533)
    }

    // Fails if Paper drifts from the style sheet.
    func testPaperTokens() {
        let t = SRTheme.make(.paper)
        XCTAssertEqual(t.canvasHex, 0xF4F1EA)
        XCTAssertEqual(t.surfaceHex, 0xFFFFFF)
        XCTAssertEqual(t.wellHex, 0xE8E3D9)
        XCTAssertEqual(t.accentHex, 0x9E551E)
    }

    // Fails if glare ever switches the theme by itself instead of offering a prompt.
    func testGlarePromptNeverSwitches() {
        let store = ThemeStore(defaults: UserDefaults(suiteName: "tokens-test-\(UUID())")!)
        XCTAssertEqual(store.mode, .night)
        store.considerBrightness(0.9)
        XCTAssertTrue(store.glarePrompt)
        XCTAssertEqual(store.mode, .night)
        store.considerBrightness(0.5)
        XCTAssertFalse(store.glarePrompt)
    }

    // Fails if no prompt is offered when already in Paper.
    func testNoGlarePromptInPaper() {
        let store = ThemeStore(defaults: UserDefaults(suiteName: "tokens-test-\(UUID())")!)
        store.mode = .paper
        store.considerBrightness(0.95)
        XCTAssertFalse(store.glarePrompt)
    }

    // Fails if the chosen mode isn't remembered.
    func testModePersists() {
        let d = UserDefaults(suiteName: "tokens-test-\(UUID())")!
        ThemeStore(defaults: d).mode = .paper
        XCTAssertEqual(ThemeStore(defaults: d).mode, .paper)
    }
}

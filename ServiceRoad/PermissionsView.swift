// Phone access: each permission says why, and is asked for only when the person taps it (never at launch).
import SwiftUI
import CoreLocation
import AVFoundation
import UserNotifications
import CoreNFC

@Observable
final class Permissions: NSObject, CLLocationManagerDelegate {
    var location: CLAuthorizationStatus = .notDetermined
    var camera: AVAuthorizationStatus = AVCaptureDevice.authorizationStatus(for: .video)
    var notifications: UNAuthorizationStatus = .notDetermined
    private let lm = CLLocationManager()

    override init() {
        super.init()
        lm.delegate = self
        location = lm.authorizationStatus
        Task { await refreshNotifications() }
    }
    func locationManagerDidChangeAuthorization(_ m: CLLocationManager) { location = m.authorizationStatus }
    func askLocation() { lm.requestWhenInUseAuthorization() }
    func askCamera() async { _ = await AVCaptureDevice.requestAccess(for: .video); camera = AVCaptureDevice.authorizationStatus(for: .video) }
    func askNotifications() async {
        _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound])
        await refreshNotifications()
    }
    @MainActor func refreshNotifications() async { notifications = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus }
    var nfcAvailable: Bool { NFCNDEFReaderSession.readingAvailable }
}

struct PermissionsView: View {
    @State private var p = Permissions()
    @Environment(\.openURL) private var openURL

    var body: some View {
        List {
            Section {
                row("Location", "location.fill", "Recorded only when you tap a clock button, to draft your timesheet. Never in the background.",
                    state: label(p.location)) { p.askLocation() }
                row("Camera", "camera.fill", "Photos of the job, the ticket and paperwork, saved to the job.",
                    state: label(p.camera)) { Task { await p.askCamera() } }
                row("Notifications", "bell.badge.fill", "Your crew sheet, changes to your jobs, and missed check-ins.",
                    state: label(p.notifications)) { Task { await p.askNotifications() } }
                row("Tags (NFC)", "wave.3.right", "Tap a Service Road tag on a truck or tool to take it, return it or report it.",
                    state: p.nfcAvailable ? "Ready" : "Not on this device", action: nil)
            } footer: {
                Text("Service Road never tracks anyone in the background or sells data. You can change any of this in Settings.").foregroundStyle(SR.muted)
            }
            .listRowBackground(SR.panel)
            Section {
                Button("Open Settings") { if let u = URL(string: UIApplication.openSettingsURLString) { openURL(u) } }.foregroundStyle(SR.copper)
            }.listRowBackground(SR.panel)
        }
        .scrollContentBackground(.hidden).background(SR.ink)
        .navigationTitle("Phone access")
        .toolbarColorScheme(.dark, for: .navigationBar)
    }

    private func row(_ title: String, _ icon: String, _ why: String, state: String, action: (() -> Void)?) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon).font(.title3).foregroundStyle(SR.copper).frame(width: 30)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.headline).foregroundStyle(SR.text)
                Text(why).font(.footnote).foregroundStyle(SR.muted)
            }
            Spacer()
            if let action, state == "Ask" {
                Button("Allow") { SR.tap(); action() }.buttonStyle(.borderedProminent).tint(SR.copper).foregroundStyle(SR.ink)
            } else {
                Text(state).font(SR.mono(11)).foregroundStyle(state == "Allowed" || state == "Ready" ? SR.go : SR.muted)
            }
        }.padding(.vertical, 6)
    }

    private func label(_ s: CLAuthorizationStatus) -> String { switch s { case .notDetermined: "Ask"; case .authorizedWhenInUse, .authorizedAlways: "Allowed"; default: "Off" } }
    private func label(_ s: AVAuthorizationStatus) -> String { switch s { case .notDetermined: "Ask"; case .authorized: "Allowed"; default: "Off" } }
    private func label(_ s: UNAuthorizationStatus) -> String { switch s { case .notDetermined: "Ask"; case .authorized, .provisional, .ephemeral: "Allowed"; default: "Off" } }
}

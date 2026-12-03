// Lock screen and Dynamic Island for the crew member's shift. Copper on black, the shift clock big, the job underneath.
import ActivityKit
import SwiftUI
import WidgetKit

@main
struct ServiceRoadWidgets: WidgetBundle {
    var body: some Widget { ShiftLiveActivity() }
}

private let copper = Color(red: 0.851, green: 0.635, blue: 0.451)
private let muted = Color(red: 0.635, green: 0.616, blue: 0.584)
private let ink = Color(red: 0.027, green: 0.031, blue: 0.039)
private func display(_ s: CGFloat) -> Font { .system(size: s, weight: .heavy).width(.compressed) }
private func clock(_ from: Date) -> Text { Text(timerInterval: from...from.addingTimeInterval(16 * 3600), countsDown: false, showsHours: true) }
private func mono(_ s: CGFloat) -> Font { .system(size: s, weight: .semibold, design: .monospaced) }

struct ShiftLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: ShiftAttributes.self) { ctx in
            LockScreen(a: ctx.attributes, s: ctx.state)
                .activityBackgroundTint(ink)
                .activitySystemActionForegroundColor(copper)
        } dynamicIsland: { ctx in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Label(ctx.state.headline, systemImage: ctx.state.symbol).font(.caption.weight(.semibold)).foregroundStyle(copper)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    clock(ctx.state.shiftStart).font(display(26)).monospacedDigit().foregroundStyle(.white).multilineTextAlignment(.trailing)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(ctx.state.jobNumber) · \(ctx.state.customer)").font(.subheadline.weight(.semibold)).foregroundStyle(.white).lineLimit(1)
                        Text("\(ctx.state.site) · \(ctx.attributes.unit)").font(.caption).foregroundStyle(muted).lineLimit(1)
                    }.frame(maxWidth: .infinity, alignment: .leading)
                }
            } compactLeading: {
                Image(systemName: ctx.state.symbol).foregroundStyle(copper)
            } compactTrailing: {
                clock(ctx.state.shiftStart).font(mono(12)).monospacedDigit().foregroundStyle(.white).frame(width: 66, alignment: .trailing)
            } minimal: {
                Image(systemName: ctx.state.symbol).foregroundStyle(copper)
            }
            .keylineTint(copper)
        }
    }
}

private struct LockScreen: View {
    let a: ShiftAttributes
    let s: ShiftAttributes.ContentState
    /// Three rows, inside Apple's lock-screen height: status and shift clock, the job, the check-in.
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Image(systemName: s.symbol).font(.system(size: 12, weight: .bold))
                Text(s.headline.uppercased()).font(mono(11)).tracking(1.2)
                Text("· \(a.unit)").font(mono(11)).foregroundStyle(muted)
                Spacer(minLength: 4)
                clock(s.shiftStart).font(display(30)).monospacedDigit().foregroundStyle(.white).lineLimit(1).frame(maxWidth: 130, alignment: .trailing)
            }.foregroundStyle(copper)
            HStack(alignment: .firstTextBaseline) {
                Text("\(s.jobNumber) · \(s.customer)").font(.subheadline.weight(.semibold)).foregroundStyle(.white).lineLimit(1)
                Spacer(minLength: 6)
                Text(s.site).font(mono(11)).foregroundStyle(muted).lineLimit(1)
            }
            HStack(spacing: 8) {
                if let due = s.checkInDue {
                    HStack(spacing: 4) {
                        if let ok = s.lastCheckIn { Text("OK").foregroundStyle(.green); Text(ok, style: .time).foregroundStyle(.white); Text("· NEXT").foregroundStyle(muted) }
                        else { Text("CHECK IN BY").foregroundStyle(muted) }
                        Text(due, style: .time).foregroundStyle(copper)
                    }.font(mono(11)).lineLimit(1)
                    Spacer(minLength: 4)
                    Button(intent: CheckInIntent(journeyId: s.journeyId)) {
                        Label("I'm OK", systemImage: "checkmark.shield.fill").font(.caption.weight(.bold)).foregroundStyle(ink)
                    }.buttonStyle(.borderedProminent).tint(copper).controlSize(.small)
                } else {
                    Text(s.demo ? "DEMO · NOT SAVED" : a.company.uppercased()).font(mono(10)).foregroundStyle(muted).lineLimit(1)
                    Spacer()
                    Text(s.step == "arrived" ? "ON SITE" : "SINCE").font(mono(9)).foregroundStyle(muted)
                    Group { if s.step == "arrived" { clock(s.stepStart) } else { Text(s.shiftStart, style: .time) } }.font(mono(12)).foregroundStyle(.white)
                }
            }
        }
        .padding(.horizontal, 14).padding(.vertical, 12)
    }
}

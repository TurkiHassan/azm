import ActivityKit
import AppIntents
import SwiftUI
import WidgetKit

/// The running workout on the Lock Screen and in the Dynamic Island. While resting: a countdown that
/// drains, and −15 / +15 / skip buttons that act inside the app. While lifting: elapsed time and the next set.
struct SessionLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: SessionActivityAttributes.self) { context in
            LockScreenView(a: context.attributes, s: context.state, stale: context.isStale)
                .environment(\.layoutDirection, context.attributes.arabic ? .rightToLeft : .leftToRight)
                .environment(\.locale, digits(context.attributes))
                .activityBackgroundTint(Color(hex: 0x16302A))
                .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            let a = context.attributes, s = context.state, stale = context.isStale
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Label { Text(a.routine).font(WS.body(13, ar: a.arabic, bold: true)).lineLimit(1) }
                        icon: { AzmMark(size: 18).foregroundStyle(.white) }
                        .padding(.leading, 4)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text(verbatim: "\(s.done)/\(s.total)").font(WS.number(14)).foregroundStyle(.white).padding(.trailing, 4)
                }
                DynamicIslandExpandedRegion(.center) {
                    clock(a, s, stale: stale, size: 34).environment(\.locale, digits(a))
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(spacing: 8) {
                        Text(s.exercise + (s.detail.isEmpty ? "" : " · " + s.detail))
                            .font(WS.body(12, ar: a.arabic)).foregroundStyle(.white.opacity(0.8)).lineLimit(1)
                        if resting(s, stale) { RestButtons(arabic: a.arabic) }
                    }
                    .environment(\.layoutDirection, a.arabic ? .rightToLeft : .leftToRight)
                }
            } compactLeading: {
                AzmMark(size: 20).foregroundStyle(.white).padding(.leading, 3)
            } compactTrailing: {
                clock(a, s, stale: stale, size: 14).frame(maxWidth: 52).environment(\.locale, digits(a))
            } minimal: {
                AzmMark(size: 20).foregroundStyle(.white)
            }
            .widgetURL(URL(string: "azm://session"))
            .keylineTint(WS.teal)
        }
    }

    @ViewBuilder
    private func clock(_ a: SessionActivityAttributes, _ s: SessionActivityAttributes.ContentState, stale: Bool, size: CGFloat) -> some View {
        if resting(s, stale), let end = s.restEnds {
            Text(timerInterval: Date.now...end, countsDown: true)
                .font(WS.number(size)).foregroundStyle(WS.teal).monospacedDigit().multilineTextAlignment(.center)
        } else {
            Text(a.started, style: .timer)
                .font(WS.number(size)).foregroundStyle(.white).monospacedDigit().multilineTextAlignment(.center)
        }
    }
}

/// Clocks count in Western digits in both languages, like the rest of the app.
private func digits(_ a: SessionActivityAttributes) -> Locale { Locale(identifier: a.arabic ? "ar_SA@numbers=latn" : "en_US") }

/// Resting means a rest end in the future on a fresh activity. The activity goes stale at the
/// rest's end (see LiveSession), so a rest that ran out while the app slept reads as over.
private func resting(_ s: SessionActivityAttributes.ContentState, _ stale: Bool) -> Bool {
    guard let end = s.restEnds, !stale else { return false }
    return end > .now
}

private struct LockScreenView: View {
    var a: SessionActivityAttributes
    var s: SessionActivityAttributes.ContentState
    var stale = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Label { Text(a.routine).font(WS.display(16, ar: a.arabic)) } icon: { AzmMark(size: 20) }
                    .foregroundStyle(.white)
                Spacer()
                Text(verbatim: "\(s.done)/\(s.total)").font(WS.number(13)).foregroundStyle(.white.opacity(0.8))
                Text(a.arabic ? "مجموعات" : "sets").font(WS.body(11, ar: a.arabic)).foregroundStyle(.white.opacity(0.6))
            }
            if resting(s, stale), let end = s.restEnds {
                HStack(alignment: .center, spacing: 12) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(a.arabic ? "استراحة" : "Rest").font(WS.body(12, ar: a.arabic)).foregroundStyle(.white.opacity(0.7))
                        Text(timerInterval: Date.now...end, countsDown: true)
                            .font(WS.number(34)).foregroundStyle(.white).monospacedDigit()
                    }
                    Spacer()
                    RestButtons(arabic: a.arabic)
                }
                ProgressView(timerInterval: end.addingTimeInterval(-Double(s.restTotal))...end, countsDown: true) { EmptyView() } currentValueLabel: { EmptyView() }
                    .tint(WS.teal)
                    .environment(\.layoutDirection, .leftToRight)
            } else {
                HStack {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(a.arabic ? "مدة التمرين" : "Workout time").font(WS.body(12, ar: a.arabic)).foregroundStyle(.white.opacity(0.7))
                        Text(a.started, style: .timer).font(WS.number(30)).foregroundStyle(.white).monospacedDigit()
                    }
                    Spacer()
                    if let art = ToolArt.image(s.art, dark: true) {
                        // The next set's bar, fading out where the picture ends.
                        Image(uiImage: art).resizable().scaledToFit().frame(height: 72)
                            .mask(LinearGradient(stops: [.init(color: .clear, location: 0), .init(color: .black, location: 0.2)],
                                                 startPoint: .leading, endPoint: .trailing))
                            .environment(\.layoutDirection, .leftToRight)
                            .accessibilityHidden(true)
                    }
                }
                ProgressView(value: Double(s.done), total: Double(max(1, s.total))).tint(WS.teal)
            }
            Text(s.exercise + (s.detail.isEmpty ? "" : " · " + s.detail))
                .font(WS.body(12, ar: a.arabic)).foregroundStyle(.white.opacity(0.85)).lineLimit(1)
        }
        .padding(16)
    }
}

private struct RestButtons: View {
    var arabic: Bool
    var body: some View {
        HStack(spacing: 8) {
            Button(intent: AddRestIntent(seconds: -15)) { pill("-15") }.buttonStyle(.plain)
            Button(intent: AddRestIntent(seconds: 15)) { pill("+15") }.buttonStyle(.plain)
            Button(intent: SkipRestIntent()) {
                Image(systemName: "forward.end.fill").font(.system(size: 13, weight: .bold)).foregroundStyle(Color(hex: 0x16302A))
                    .frame(width: 40, height: 40).background(Circle().fill(.white))
            }
            .buttonStyle(.plain)
        }
        .environment(\.layoutDirection, .leftToRight)
    }

    private func pill(_ t: String) -> some View {
        Text(verbatim: t).font(WS.number(13)).foregroundStyle(.white)
            .frame(width: 40, height: 40).background(Circle().fill(.white.opacity(0.15)))
    }
}

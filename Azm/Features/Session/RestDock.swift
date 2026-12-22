import SwiftUI

/// Rest between sets, docked at the bottom like an island that grew: a ring that drains, the
/// time, ±15 s and skip. At zero it rings once, taps your wrist through the phone, and goes.
struct RestDock: View {
    @Environment(AzmStore.self) private var store
    @State private var announcedEnd = false

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.25)) { ctx in
            let left = max(0, (store.restUntil ?? ctx.date).timeIntervalSince(ctx.date))
            let progress = left / Double(max(1, store.restTotal))
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 12) {
                    timer(left: left, progress: progress)
                    Spacer(minLength: 8)
                    controls
                }
                VStack(alignment: .leading, spacing: 8) {
                    timer(left: left, progress: progress)
                    controls.frame(maxWidth: .infinity, alignment: .trailing)
                }
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(AzmColor.dockSurface, in: RoundedRectangle(cornerRadius: 24))
            .overlay(RoundedRectangle(cornerRadius: 24).strokeBorder(UF.line, lineWidth: AzmTheme.isProStyle ? 1 : 0))
            .shadow(color: .black.opacity(0.2), radius: 14, y: 6)
            .onChange(of: left <= 0) { _, ended in
                guard ended, !announcedEnd else { return }
                announcedEnd = true
                Feedback.play(.bong)
                store.skipRest()
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(T("مؤقّت الاستراحة", "Rest timer"))
        .onAppear {
            Reminders.shared.restDockVisible = true
            // Back to a rest that ran out while the dock was closed: it's over, don't sit at 0:00.
            if let until = store.restUntil, until <= .now { store.skipRest() }
        }
        .onDisappear { Reminders.shared.restDockVisible = false }
    }

    private func timer(left: TimeInterval, progress: Double) -> some View {
        HStack(spacing: 9) {
            ZStack {
                Circle().stroke(Color.white.opacity(0.20), lineWidth: 4)
                Circle()
                    .trim(from: 0, to: min(1, max(0, progress)))
                    .stroke(AzmColor.teal, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.linear(duration: 0.25), value: progress)
                Image(systemName: "timer")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
            }
            .frame(width: 38, height: 38)
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 0) {
                Text(T("استراحة", "Rest"))
                    .font(AzmFont.body(12))
                    .foregroundStyle(.white.opacity(0.78))
                Text(verbatim: Fmt.clock(Int(left.rounded(.up))))
                    .font(AzmFont.number(23, .semibold))
                    .foregroundStyle(.white)
                    .monospacedDigit()
                    .contentTransition(.numericText(countsDown: true))
            }
        }
        .fixedSize(horizontal: true, vertical: false)
        .accessibilityElement(children: .combine)
    }

    private var controls: some View {
        HStack(spacing: 6) {
            pill("−15") { store.adjustRest(by: -15) }
            pill("+15") { store.adjustRest(by: 15) }
            Button {
                Feedback.play(.close)
                store.skipRest()
            } label: {
                Image(systemName: "forward.end.fill")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(AzmColor.dockPillInk)
                    .frame(width: AzmMetric.touchTarget, height: AzmMetric.touchTarget)
                    .background(AzmColor.dockPillBg, in: Circle())
            }
            .accessibilityLabel(T("تخطَّ الاستراحة", "Skip rest"))
            .accessibilityIdentifier("rest.skip")
        }
        .fixedSize(horizontal: true, vertical: false)
    }

    private func pill(_ text: String, action: @escaping () -> Void) -> some View {
        Button {
            Feedback.play(.tick)
            action()
        } label: {
            Text(verbatim: text)
                .font(AzmFont.number(13, .semibold)).foregroundStyle(.white)
                .frame(width: AzmMetric.touchTarget, height: AzmMetric.touchTarget)
                .background(Circle().fill(Color.white.opacity(0.12)))
        }
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityLabel(text.hasPrefix("+") ? T("أضف 15 ثانية", "Add 15 seconds") : T("أنقص 15 ثانية", "Remove 15 seconds"))
    }
}

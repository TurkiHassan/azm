import AVKit
import SwiftUI

/// The full player. The cover's own colours wash the background; under it a scrubber you can
/// grab anywhere, skip 15 back and 30 forward, and a row for speed, sleep timer and AirPlay.
/// The episode's notes sit below, a scroll away.
struct NowPlayingView: View {
    @Environment(PodcastPlayer.self) private var player
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var scrub: Double?
    @State private var notesOpen = false

    var body: some View {
        content
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
            .presentationContentInteraction(.resizes)
    }

    @ViewBuilder
    private var content: some View {
        if let ep = player.episode {
            ScrollView {
                VStack(spacing: 18) {
                    Artwork(url: ep.artwork, size: 236, radius: 18, local: ep.cover)
                        .shadow(color: .black.opacity(0.3), radius: 22, y: 14)
                        .scaleEffect(player.isPlaying || reduceMotion ? 1 : 0.9)
                        .animation(reduceMotion ? nil : .spring(response: 0.45, dampingFraction: 0.78), value: player.isPlaying)
                        .padding(.top, 34)

                    VStack(spacing: 3) {
                        Text(ep.title)
                            .font(AzmFont.body(17, .bold)).foregroundStyle(.white)
                            .multilineTextAlignment(.center).lineLimit(2)
                        Text(ep.showTitle)
                            .font(AzmFont.body(13)).foregroundStyle(.white.opacity(0.7)).lineLimit(1)
                    }
                    .padding(.horizontal, 24)

                    Scrubber(position: scrub ?? player.position, duration: player.duration) { value, done in
                        scrub = value
                        if done { player.seek(to: value); scrub = nil }
                    }
                    .padding(.horizontal, 24)

                    if let failure = player.failure {
                        Button { player.retry() } label: {
                            Label(failure, systemImage: "arrow.clockwise")
                                .font(AzmFont.body(13, .semibold)).foregroundStyle(.white)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 16).padding(.vertical, 10)
                                .background(Capsule().fill(Color(hex: 0xE0474C).opacity(0.85)))
                        }
                        .padding(.horizontal, 24)
                        .accessibilityHint(T("يعيد تحميل الحلقة من حيث توقفت", "Reloads the episode where you left off"))
                    }

                    transport

                    options
                        .padding(.horizontal, 24)

                    if let notes = ep.summary?.trimmingCharacters(in: .whitespacesAndNewlines), !notes.isEmpty {
                        notesCard(notes)
                            .padding(.horizontal, 20)
                    }
                }
                .padding(.bottom, 30)
            }
            .scrollIndicators(.hidden)
            .safeAreaInset(edge: .top, spacing: 0) {
                HStack {
                    control("chevron.down", T("تصغير المشغّل", "Minimize player")) { dismiss() }
                    Spacer()
                }
                .padding(.horizontal, 12)
            }
            .background { backdrop(ep.artwork) }
            .environment(\.colorScheme, .dark)
        }
    }

    // MARK: Pieces

    private var transport: some View {
        HStack(spacing: 30) {
            control("gobackward.15", T("رجوع 15 ثانية", "Back 15 seconds")) { player.skip(-15) }
            Button { player.toggle() } label: {
                ZStack {
                    Circle().fill(.white)
                    if player.buffering {
                        ProgressView().tint(.black)
                    } else {
                        Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                            .font(.system(size: 28, weight: .bold))
                            .foregroundStyle(.black)
                            .contentTransition(.symbolEffect(.replace))
                    }
                }
                .frame(width: 68, height: 68)
            }
            .buttonStyle(UFPressStyle(scale: 0.92))
            .accessibilityLabel(player.isPlaying ? T("إيقاف مؤقت", "Pause") : T("تشغيل", "Play"))
            control("goforward.30", T("تقديم 30 ثانية", "Forward 30 seconds")) { player.skip(30) }
        }
        .environment(\.layoutDirection, .leftToRight)
    }

    private var options: some View {
        @Bindable var player = player
        return HStack {
            Menu {
                Picker(T("السرعة", "Speed"), selection: $player.rate) {
                    ForEach(PodcastPlayer.rates, id: \.self) { r in Text(verbatim: Self.rateLabel(r)).tag(r) }
                }
            } label: {
                pill(Self.rateLabel(player.rate), symbol: nil, on: player.rate != 1)
            }
            .accessibilityLabel(T("السرعة \(Self.rateLabel(player.rate))", "Speed \(Self.rateLabel(player.rate))"))

            Spacer()

            Menu {
                Button(T("إيقاف المؤقت", "Off")) { player.setSleep(.off) }
                ForEach([15, 30, 45, 60], id: \.self) { m in
                    Button(T("بعد \(m) دقيقة", "In \(m) minutes")) { player.setSleep(.minutes(m)) }
                }
                Button(T("نهاية الحلقة", "End of episode")) { player.setSleep(.endOfEpisode) }
            } label: {
                pill(sleepLabel, symbol: "moon.zzz.fill", on: player.sleepAt != nil || player.sleepAtEnd)
            }
            .accessibilityLabel(T("مؤقت النوم", "Sleep timer"))

            Spacer()

            RoutePicker()
                .frame(width: 44, height: 44)
                .accessibilityLabel(T("مكبر الصوت", "Speaker"))

            Spacer()

            Button {
                player.stop()
                dismiss()
            } label: {
                Image(systemName: "stop.fill")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.85))
                    .frame(width: 44, height: 44)
            }
            .accessibilityLabel(T("إيقاف", "Stop"))
        }
    }

    private var sleepLabel: String {
        if player.sleepAtEnd { return T("نهاية الحلقة", "End") }
        guard let at = player.sleepAt else { return T("مؤقت", "Timer") }
        let m = max(1, Int(at.timeIntervalSinceNow / 60))
        return T("\(m) د", "\(m)m")
    }

    private func notesCard(_ notes: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(T("عن الحلقة", "About this episode"))
                .font(AzmFont.body(13, .bold)).foregroundStyle(.white)
            Text(notes)
                .font(AzmFont.body(13)).foregroundStyle(.white.opacity(0.78))
                .lineLimit(notesOpen ? nil : 4)
                .fixedSize(horizontal: false, vertical: true)
            if notes.count > 180 {
                Button(notesOpen ? T("أقل", "Less") : T("المزيد", "More")) {
                    withAnimation(.smooth(duration: 0.25)) { notesOpen.toggle() }
                }
                .font(AzmFont.body(12, .semibold)).foregroundStyle(.white)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(.white.opacity(0.08)))
    }

    private func pill(_ text: String, symbol: String?, on: Bool) -> some View {
        HStack(spacing: 5) {
            if let symbol { Image(systemName: symbol).font(.system(size: 12, weight: .semibold)) }
            Text(verbatim: text).font(AzmFont.body(13, .semibold)).lineLimit(1)
        }
        .foregroundStyle(on ? .black : .white)
        .padding(.horizontal, 12).frame(height: 32)
        .background(Capsule().fill(on ? Color.white : Color.white.opacity(0.14)))
        .frame(minHeight: 44)
    }

    private func control(_ symbol: String, _ label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 26, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 52, height: 52)
        }
        .buttonStyle(UFPressStyle(scale: 0.88))
        .accessibilityLabel(label)
    }

    /// The cover, blown up and blurred, under a dark scrim, so every show gets its own room.
    private func backdrop(_ url: URL?) -> some View {
        ZStack {
            Color(hex: 0x111614)
            AsyncImage(url: url) { phase in
                if let image = phase.image { image.resizable().scaledToFill() }
            }
            .blur(radius: 60)
            .opacity(0.75)
            LinearGradient(colors: [.black.opacity(0.15), .black.opacity(0.55)], startPoint: .top, endPoint: .bottom)
        }
        .ignoresSafeArea()
    }

    static func rateLabel(_ r: Float) -> String {
        r == r.rounded() ? "\(Int(r))×" : String(format: "%g×", r)
    }
}

/// A thick track you can grab anywhere. It swells while dragged and shows the time under the
/// finger's position; time always runs left to right.
private struct Scrubber: View {
    var position: Double
    var duration: Double
    var onChange: (Double, Bool) -> Void
    @GestureState private var dragging = false

    var body: some View {
        VStack(spacing: 6) {
            GeometryReader { g in
                let p = duration > 0 ? min(1, max(0, position / duration)) : 0
                ZStack(alignment: .leading) {
                    Capsule().fill(.white.opacity(0.22))
                    Capsule().fill(.white).frame(width: g.size.width * p)
                }
                .frame(height: dragging ? 10 : 6)
                .frame(maxHeight: .infinity)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .updating($dragging) { _, s, _ in s = true }
                        .onChanged { v in onChange(value(v.location.x, g.size.width), false) }
                        .onEnded { v in onChange(value(v.location.x, g.size.width), true) }
                )
                .animation(.spring(response: 0.3, dampingFraction: 0.8), value: dragging)
            }
            .frame(height: 28)

            HStack {
                Text(PodcastFormat.clock(position))
                Spacer()
                Text(verbatim: "-" + PodcastFormat.clock(max(0, duration - position)))
            }
            .font(AzmFont.number(11, .medium))
            .foregroundStyle(.white.opacity(dragging ? 1 : 0.65))
            .monospacedDigit()
        }
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityElement()
        .accessibilityLabel(T("موضع التشغيل", "Playback position"))
        .accessibilityValue(PodcastFormat.clock(position))
        .accessibilityAdjustableAction { dir in
            let step = 30.0
            onChange(min(duration, max(0, position + (dir == .increment ? step : -step))), true)
        }
    }

    private func value(_ x: CGFloat, _ width: CGFloat) -> Double {
        guard width > 0, duration > 0 else { return 0 }
        return Double(min(1, max(0, x / width))) * duration
    }
}

/// The system AirPlay button, for playing on a speaker or the car.
private struct RoutePicker: UIViewRepresentable {
    func makeUIView(context: Context) -> AVRoutePickerView {
        let v = AVRoutePickerView()
        v.tintColor = .white
        v.activeTintColor = UIColor(red: 0.24, green: 0.80, blue: 0.65, alpha: 1)
        v.prioritizesVideoDevices = false
        return v
    }

    func updateUIView(_ uiView: AVRoutePickerView, context: Context) {}
}

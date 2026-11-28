import SwiftUI

/// The episode that's playing, as a slim bar above the tab bar. Tap for the full player.
struct MiniPlayer: View {
    @Environment(PodcastPlayer.self) private var player
    /// Where tapping the bar goes; the session screen opens its own copy of the full player.
    var open: (() -> Void)?

    var body: some View {
        if let ep = player.episode {
            HStack(spacing: 12) {
                Button { if let open { open() } else { player.showFull = true } } label: {
                    HStack(spacing: 10) {
                        Artwork(url: ep.artwork, size: 38, radius: 9, local: ep.cover)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(ep.title).font(AzmFont.body(13, .semibold)).foregroundStyle(.white).lineLimit(1)
                            if player.failure != nil {
                                Text(T("تعذّر التشغيل · اضغط ↻", "Couldn't play · tap ↻"))
                                    .font(AzmFont.body(11, .medium)).foregroundStyle(Color(hex: 0xFFB4A3)).lineLimit(1)
                            } else {
                                Text(ep.showTitle).font(AzmFont.body(11)).foregroundStyle(.white.opacity(0.7)).lineLimit(1)
                            }
                        }
                        Spacer(minLength: 0)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(T("المشغّل: \(ep.title)", "Player: \(ep.title)"))

                Button { player.skip(-15) } label: {
                    Image(systemName: "gobackward.15").font(.system(size: 17, weight: .semibold))
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel(T("رجوع 15 ثانية", "Back 15 seconds"))

                Button { player.toggle() } label: {
                    ZStack {
                        Circle().stroke(.white.opacity(0.2), lineWidth: 2.5)
                        Circle().trim(from: 0, to: progress)
                            .stroke(AzmColor.teal, style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                        if player.failure != nil {
                            Image(systemName: "arrow.clockwise").font(.system(size: 14, weight: .bold))
                        } else if player.buffering { ProgressView().tint(.white).scaleEffect(0.8) }
                        else {
                            Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                                .font(.system(size: 14, weight: .bold))
                                .contentTransition(.symbolEffect(.replace))
                        }
                    }
                    .frame(width: 34, height: 34)
                    .frame(width: 44, height: 44)
                }
                .accessibilityLabel(player.failure != nil ? T("أعد المحاولة", "Retry") : player.isPlaying ? T("إيقاف مؤقت", "Pause") : T("تشغيل", "Play"))
            }
            .foregroundStyle(.white)
            .padding(.leading, 9).padding(.trailing, 8)
            .frame(height: 54)
            .background {
                Capsule(style: .continuous).fill(Color(hex: 0x1E2340))
                    
            }
            .shadow(color: .black.opacity(0.2), radius: 14, y: 8)
            .padding(.horizontal, 18)
        }
    }

    private var progress: CGFloat {
        player.duration > 0 ? CGFloat(min(1, player.position / player.duration)) : 0
    }
}

import SwiftUI

/// A show's cover and its latest episodes, newest first. Tap an episode to play it.
struct PodcastShowView: View {
    let show: PodcastShow
    @Environment(PodcastPlayer.self) private var player
    @Environment(\.dismiss) private var dismiss
    @State private var episodes: [Episode]?
    @State private var failed = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    SoftIconButton(symbol: "chevron.backward", label: T("رجوع", "Back")) { dismiss() }
                    Spacer()
                }
                HStack(alignment: .top, spacing: 14) {
                    Artwork(url: show.artwork, size: 112, radius: 22, local: show.cover)
                        .shadow(color: AzmColor.shadow.opacity(0.16), radius: 14, y: 8)
                    VStack(alignment: .leading, spacing: 6) {
                        Text(show.title)
                            .font(AzmFont.display(21, .bold)).foregroundStyle(UF.ink)
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityAddTraits(.isHeader)
                        Text(show.author).font(AzmFont.body(13)).foregroundStyle(UF.muted).lineLimit(2)
                        if let genre = show.genre {
                            Text(genre)
                                .font(AzmFont.body(11, .semibold)).foregroundStyle(AzmColor.lilac)
                                .padding(.horizontal, 10).frame(height: 24)
                                .background(Capsule().fill(AzmColor.lilacSoft))
                        }
                    }
                }
                if let first = episodes?.first {
                    Button { player.play(first) } label: {
                        Label(T("شغّل أحدث حلقة", "Play latest episode"), systemImage: "play.fill")
                            .font(AzmFont.body(15, .bold))
                            .foregroundStyle(AzmColor.onAccent)
                            .frame(maxWidth: .infinity, minHeight: 50)
                            .background(Capsule().fill(AzmColor.tealDeep))
                    }
                    .buttonStyle(UFPressStyle(scale: 0.97))
                }
                SectionHeader(title: T("الحلقات", "Episodes"))
                list
            }
            .padding(.horizontal, AzmMetric.gutter)
            .padding(.top, 8)
            .padding(.bottom, 40)
        }
        .scrollIndicators(.hidden)
        .background(AzmBackground())
        .qaInsets()
        .task { await load() }
    }

    @ViewBuilder
    private var list: some View {
        if let episodes {
            if episodes.isEmpty {
                Text(T("لا حلقات متاحة للتشغيل", "No playable episodes"))
                    .font(AzmFont.body(14)).foregroundStyle(UF.muted)
                    .frame(maxWidth: .infinity).padding(.vertical, 30)
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(episodes.enumerated()), id: \.element.id) { i, ep in
                        if i > 0 { Divider().overlay(UF.line) }
                        EpisodeRow(episode: ep)
                    }
                }
                .softCard(padding: 12, radius: 20)
            }
        } else if failed {
            Button { Task { await load() } } label: {
                Label(T("تعذّر التحميل، أعد المحاولة", "Couldn't load. Try again"), systemImage: "arrow.clockwise")
                    .font(AzmFont.body(14, .medium)).foregroundStyle(AzmColor.coralText)
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
        } else {
            ProgressView().frame(maxWidth: .infinity).padding(.vertical, 30)
        }
    }

    private func load() async {
        failed = false
        do { episodes = try await PodcastDirectory.episodes(of: show) } catch { failed = true }
    }
}

private struct EpisodeRow: View {
    let episode: Episode
    @Environment(PodcastPlayer.self) private var player

    private var current: Bool { player.episode?.id == episode.id }

    var body: some View {
        Button { player.play(episode) } label: {
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(episode.title)
                        .font(AzmFont.body(14, .semibold))
                        .foregroundStyle(current ? UF.accent : UF.ink)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                    HStack(spacing: 6) {
                        if let d = episode.date { Text(PodcastFormat.date.string(from: d)) }
                        if let s = episode.seconds { Text(verbatim: "·"); Text(PodcastFormat.duration(s)) }
                        let heard = player.resumeSeconds(for: episode)
                        if heard > 0 && !current {
                            Text(verbatim: "·")
                            Text(T("تابِع", "Resume")).foregroundStyle(UF.accent)
                        }
                    }
                    .font(AzmFont.body(11))
                    .foregroundStyle(UF.muted)
                }
                Spacer(minLength: 4)
                Image(systemName: current && player.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                    .font(.system(size: 34))
                    .foregroundStyle(AzmColor.tealDeep)
                    .contentTransition(.symbolEffect(.replace))
            }
            .padding(.vertical, 10)
            .contentShape(Rectangle())
        }
        .buttonStyle(UFPressStyle(scale: 0.98))
        .accessibilityLabel(episode.title)
        .accessibilityHint(current && player.isPlaying ? T("إيقاف مؤقت", "Pause") : T("تشغيل", "Play"))
    }
}

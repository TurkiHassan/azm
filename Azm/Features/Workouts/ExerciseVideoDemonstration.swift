import AVFoundation
import SwiftUI

struct ExerciseVideoAsset {
    private static let slugsByExerciseID = [
        "0025": "barbell-bench-press",
        "0027": "barbell-bent-over-row",
        "0047": "barbell-incline-bench-press",
        "0085": "barbell-romanian-deadlift",
        "0334": "dumbbell-lateral-raise",
        "0662": "push-up",
    ]

    let url: URL
    let poster: URL?

    init?(exerciseID: String) {
        // Azm's own films (Design/exercise-films) cover the whole catalogue.
        let resource = "exercise-\(exerciseID)"
        if let local = Bundle.main.url(forResource: resource, withExtension: "mp4") {
            url = local
            poster = Bundle.main.url(forResource: resource, withExtension: "jpg")
            return
        }
        guard let slug = Self.slugsByExerciseID[exerciseID] else { return nil }

        // MoveKit's watermarked media is for development and evaluation.
        #if DEBUG
        guard let base = URL(string: "https://previews.movekit.com/exercises/\(slug)/") else { return nil }
        url = base.appendingPathComponent("video.mp4")
        poster = base.appendingPathComponent("poster-thumb.webp")
        #else
        return nil
        #endif
    }
}

struct ExerciseVideoDemonstration: View {
    let asset: ExerciseVideoAsset
    let imageName: String
    let animated: Bool

    private struct Playback {
        let player: AVQueuePlayer
        let looper: AVPlayerLooper
    }

    @State private var playback: Playback?

    var body: some View {
        Color.clear
            .aspectRatio(16.0 / 9.0, contentMode: .fit)
            .background { poster.clipped() }
            .overlay {
                if animated, let playback {
                    ExerciseVideoSurface(player: playback.player)
                }
            }
            .clipped()
            .task(id: animated) {
                if animated {
                    await play()
                } else {
                    playback?.player.pause()
                }
            }
            .onDisappear { playback?.player.pause() }
    }

    @ViewBuilder
    private var poster: some View {
        let fallback = Picture(name: imageName, fallback: AzmColor.tealSoft)
        if let url = asset.poster, url.isFileURL {
            if let image = UIImage(contentsOfFile: url.path) {
                Image(uiImage: image).resizable().scaledToFill()
            } else {
                fallback
            }
        } else {
            AsyncImage(url: asset.poster) { image in
                image.resizable().scaledToFill()
            } placeholder: {
                fallback
            }
        }
    }

    private func play() async {
        if let playback {
            playback.player.play()
            return
        }
        let video = AVURLAsset(url: asset.url)
        guard (try? await video.load(.isPlayable)) == true, !Task.isCancelled else { return }

        let player = AVQueuePlayer()
        player.isMuted = true
        let looper = AVPlayerLooper(player: player, templateItem: AVPlayerItem(asset: video))
        playback = Playback(player: player, looper: looper)
        player.play()
    }
}

private struct ExerciseVideoSurface: UIViewRepresentable {
    let player: AVPlayer

    func makeUIView(context: Context) -> Surface { Surface() }

    func updateUIView(_ view: Surface, context: Context) {
        view.playerLayer.videoGravity = .resizeAspectFill
        view.playerLayer.player = player
    }

    static func dismantleUIView(_ view: Surface, coordinator: ()) {
        view.playerLayer.player = nil
    }

    final class Surface: UIView {
        override class var layerClass: AnyClass { AVPlayerLayer.self }
        var playerLayer: AVPlayerLayer { layer as! AVPlayerLayer }
    }
}

#if DEBUG
import SwiftUI

/// Every object on one page, for looking at rather than using: `-page stage [-only bar100]`.
/// `-export` also saves big transparent stills to Documents/stage, for the store pictures.
struct StageGallery: View {
    private let items: [(String, ToolLoad, Bool)] = [
        ("bar60", .bar(60), false), ("bar102.5", .bar(102.5), false), ("bar20", .bar(20), false), ("gold", .bar(80), true),
        ("dumbbell", .dumbbell(16), false), ("kettlebell", .kettlebell(16), false), ("stack", .stack(50), false),
        ("reps", .reps(12), false), ("time", .time(40), false), ("bar180", .bar(180), false),
    ]
    var body: some View {
        let only = QA.value("-only")
        ZStack {
            AzmBackground()
            if let only, let item = items.first(where: { $0.0 == only }) {
                ToolStage(load: item.1, gold: item.2, framing: QA.flag("-face") ? .face : .hero).frame(height: 400)
            } else {
                LazyVGrid(columns: [GridItem(), GridItem()], spacing: 4) {
                    ForEach(items, id: \.0) { item in
                        ToolStage(load: item.1, gold: item.2).frame(height: 150)
                    }
                }
            }
        }
        .task { if QA.flag("-export") { await export() } }
    }

    private func export() async {
        let folder = URL.documentsDirectory.appending(path: "stage")
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        // The loads on the store's screens, so the still lines up with what the phone shows.
        for (name, load, gold) in [("bar55", .bar(55), false), ("bar90", .bar(90), false), ("gold70", .bar(70), true)] as [(String, ToolLoad, Bool)] {
            let stage = ToolStageView()
            stage.still = true; stage.muted = true
            stage.frame = CGRect(x: 0, y: 0, width: 600, height: 400)
            stage.light(for: QA.scheme == .light ? .light : .dark)
            stage.show(load, gold: gold, framing: .hero)
            try? await stage.picture(CGSize(width: 2400, height: 1600))?.pngData()?.write(to: folder.appending(path: name + ".png"))
        }
        try? Data().write(to: folder.appending(path: "done"))
    }
}
#endif

import SwiftUI
import UIKit

/// Draws loads as still, transparent pictures for the widgets and the Live Activity.
@MainActor
enum ToolPicture {
    /// Pixels. Three to two suits the medium and large widgets; the small one crops the empty side.
    static let size = CGSize(width: 780, height: 520)
    private static var busy = false
    private static var queue: [(name: String, load: ToolLoad)] = []
    private static var waiting: [@MainActor () -> Void] = []
    private static var watching = false

    /// Draws whichever of these are missing, one at a time, then calls `done` if there were any.
    static func draw(_ loads: [ToolLoad], then done: @escaping @MainActor () -> Void) {
        let missing = loads.map { (name: $0.artName, load: $0) }
            .filter { item in !(ToolArt.exists(item.name, dark: true) && ToolArt.exists(item.name, dark: false)) }
        guard !missing.isEmpty else { return }
        for item in missing where !queue.contains(where: { $0.name == item.name }) { queue.append(item) }
        waiting.append(done)
        if !watching {
            // The GPU is off limits in the background (and at launch, before the app is active):
            // whatever is left is drawn when the app comes forward.
            watching = true
            NotificationCenter.default.addObserver(forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main) { _ in
                MainActor.assumeIsolated { work() }
            }
        }
        work()
    }

    private static func work() {
        guard !busy, !queue.isEmpty, UIApplication.shared.applicationState == .active else { return }
        busy = true
        Task {
            while let next = queue.first, UIApplication.shared.applicationState == .active {
                for dark in [true, false] {
                    guard let data = await render(next.load, dark: dark)?.pngData(), let url = ToolArt.url(next.name, dark: dark) else { continue }
                    try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
                    try? data.write(to: url, options: .atomic)
                }
                // Left the app halfway: keep it for next time.
                if UIApplication.shared.applicationState == .active { queue.removeAll { $0.name == next.name } }
            }
            busy = false
            guard queue.isEmpty else { return }
            let calls = waiting
            waiting = []
            calls.forEach { $0() }
        }
    }

    static func render(_ load: ToolLoad, dark: Bool) async -> UIImage? {
        let stage = ToolStageView()
        stage.still = true
        stage.muted = true
        stage.frame = CGRect(x: 0, y: 0, width: size.width / 2, height: size.height / 2)
        stage.light(for: dark ? .dark : .light)
        stage.show(load, gold: false, framing: .hero)
        return await stage.picture(size)
    }

    /// Removes pictures no scheduled day or running set uses any more.
    static func prune(keeping loads: [ToolLoad]) {
        guard let folder = ToolArt.folder,
              let files = try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil) else { return }
        let keep = Set(loads.flatMap { load in [true, false].compactMap { ToolArt.url(load.artName, dark: $0)?.lastPathComponent } })
        for file in files where !keep.contains(file.lastPathComponent) { try? FileManager.default.removeItem(at: file) }
    }
}

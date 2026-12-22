import UIKit

/// Pictures of loaded bars, dumbbells and stacks. Widgets cannot run a 3D scene, so the app draws
/// each load once into the App Group and the widgets read it by name.
enum ToolArt {
    /// Raise this when the objects themselves are redrawn, so old pictures are replaced.
    private static let version = "a1"

    static var folder: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: WidgetSnapshot.appGroup)?
            .appendingPathComponent("tool-art", isDirectory: true)
    }

    static func url(_ name: String, dark: Bool) -> URL? {
        folder?.appendingPathComponent("\(version)-\(name)-\(dark ? "dark" : "light").png")
    }

    static func image(_ name: String?, dark: Bool) -> UIImage? {
        guard let name, let url = url(name, dark: dark) else { return nil }
        return UIImage(contentsOfFile: url.path)
    }

    static func exists(_ name: String, dark: Bool) -> Bool {
        url(name, dark: dark).map { FileManager.default.fileExists(atPath: $0.path) } ?? false
    }
}

import SceneKit
import UIKit

/// Sculpted digits authored in Blender (`Design/Blender/digits`): Anton, cap
/// height 1, depth 0.17, a rounded bevel and baked smooth normals. A number is
/// assembled from clones laid out by the font's own advances, so the numeral
/// keeps every runtime behaviour (rise, roll, lean, skin colour) while its
/// geometry is modelled rather than generated.
final class UFDigitLibrary {
    static let shared = UFDigitLibrary()

    private struct Metrics: Decodable {
        struct Digit: Decodable {
            var advance: Float
            var minX: Float
            var maxX: Float
            var minY: Float
            var maxY: Float
        }
        var capHeight: Float
        var digits: [String: Digit]
    }

    private var nodes: [Character: SCNNode] = [:]
    private var metrics: Metrics?

    private init() {
        guard let url = Bundle.main.url(forResource: "UFDigits", withExtension: "usdz"),
              let jsonURL = Bundle.main.url(forResource: "UFDigits", withExtension: "json"),
              let data = try? Data(contentsOf: jsonURL),
              let metrics = try? JSONDecoder().decode(Metrics.self, from: data),
              let scene = try? SCNScene(url: url, options: nil) else { return }
        for digit in "0123456789" {
            if let node = scene.rootNode.childNode(withName: "digit_\(digit)", recursively: true) {
                nodes[digit] = node
            }
        }
        if nodes.count == 10 { self.metrics = metrics } else { nodes = [:] }
    }

    var isAvailable: Bool { metrics != nil }

    /// A centred block for `text`, normalised to a height of 1, plus its
    /// width-to-height ratio. Nil when the text is not all digits or the
    /// assets are missing.
    func block(for text: String, material: SCNMaterial) -> (SCNNode, CGFloat)? {
        guard let metrics, !text.isEmpty, text.allSatisfy({ nodes[$0] != nil }) else { return nil }

        let row = SCNNode()
        var cursor: Float = 0
        var minX = Float.greatestFiniteMagnitude, maxX = -Float.greatestFiniteMagnitude
        var minY = Float.greatestFiniteMagnitude, maxY = -Float.greatestFiniteMagnitude

        for character in text {
            guard let source = nodes[character], let m = metrics.digits[String(character)] else { return nil }
            let glyph = source.clone()
            // Own geometry copies so this block's material never leaks into another numeral.
            glyph.enumerateHierarchy { node, _ in
                if let geometry = node.geometry?.copy() as? SCNGeometry {
                    geometry.materials = [material]
                    node.geometry = geometry
                }
            }
            glyph.position.x += cursor
            row.addChildNode(glyph)
            minX = min(minX, cursor + m.minX)
            maxX = max(maxX, cursor + m.maxX)
            minY = min(minY, m.minY)
            maxY = max(maxY, m.maxY)
            cursor += m.advance
        }

        let width = maxX - minX
        let height = max(0.001, maxY - minY)
        row.position = SCNVector3(-(minX + maxX) / 2, -(minY + maxY) / 2, 0)

        let block = SCNNode()
        block.addChildNode(row)
        let scale = 1 / height
        block.scale = SCNVector3(scale, scale, scale)
        return (block, CGFloat(width / height))
    }
}

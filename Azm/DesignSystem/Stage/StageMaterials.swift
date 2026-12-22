import SceneKit
import UIKit

/// Steel, rubber and gold for the stage, and the studio they reflect. Everything is drawn in
/// code once and cached: no image assets, sharp at any size.
enum StageMaterial {
    static let steel = metal(0.66, roughness: 0.27)
    static let darkSteel = metal(0.30, roughness: 0.38)
    static let brushed: SCNMaterial = {
        let m = metal(0.72, roughness: 0.3)
        m.roughness.contents = rings
        m.roughness.mipFilter = .linear
        return m
    }()
    static let knurl: SCNMaterial = {
        let m = metal(0.58, roughness: 0.36)
        m.normal.contents = diamonds
        m.normal.wrapS = .repeat; m.normal.wrapT = .repeat
        m.normal.contentsTransform = SCNMatrix4MakeScale(9, 46, 1)
        m.normal.mipFilter = .linear
        m.normal.maxAnisotropy = 8
        return m
    }()
    static let rubber = plain(UIColor(white: 0.055, alpha: 1), roughness: 0.58)
    static let gold: SCNMaterial = {
        let m = SCNMaterial()
        m.lightingModel = .physicallyBased
        m.diffuse.contents = UIColor(red: 0.95, green: 0.66, blue: 0.24, alpha: 1)
        m.metalness.contents = 1.0
        m.roughness.contents = 0.24
        return m
    }()

    static func metal(_ white: CGFloat, roughness: CGFloat) -> SCNMaterial {
        let m = SCNMaterial()
        m.lightingModel = .physicallyBased
        m.diffuse.contents = UIColor(white: white, alpha: 1)
        m.metalness.contents = 1.0
        m.roughness.contents = roughness
        return m
    }

    static func plain(_ color: UIColor, roughness: CGFloat) -> SCNMaterial {
        let m = SCNMaterial()
        m.lightingModel = .physicallyBased
        m.diffuse.contents = color
        m.metalness.contents = 0.0
        m.roughness.contents = roughness
        return m
    }

    /// Competition colours, a shade deeper than paint so they sit with steel.
    static func plateColor(_ kg: Double) -> UIColor {
        switch kg {
        case 25...: UIColor(red: 0.70, green: 0.09, blue: 0.08, alpha: 1)
        case 20..<25: UIColor(red: 0.05, green: 0.20, blue: 0.56, alpha: 1)
        case 15..<20: UIColor(red: 0.89, green: 0.62, blue: 0.06, alpha: 1)
        case 10..<15: UIColor(red: 0.04, green: 0.38, blue: 0.22, alpha: 1)
        case 5..<10: UIColor(white: 0.86, alpha: 1)
        case 2.5..<5: UIColor(white: 0.10, alpha: 1)
        default: UIColor(white: 0.42, alpha: 1)
        }
    }

    // MARK: Faces

    @MainActor private static var faces: [String: SCNMaterial] = [:]

    /// A plate's painted face: the brand above, the weight either side, lettered round the disc.
    @MainActor
    static func plateFace(_ kg: Double) -> SCNMaterial {
        cached("plate-\(kg)") {
            let color = plateColor(kg)
            let ink = kg >= 5 && kg < 10 ? UIColor(white: 0.08, alpha: 1) : UIColor(white: 0.97, alpha: 1)
            let m = plain(color, roughness: 0.55)
            m.clearCoat.contents = 0.06
            m.clearCoatRoughness.contents = 0.3
            m.diffuse.contents = disc(color) { ctx, s in
                let big = kg >= 10
                // A thin ring where the moulding steps down.
                ctx.setStrokeColor(ink.withAlphaComponent(0.85).cgColor)
                ctx.setLineWidth(s * 0.006)
                ctx.strokeEllipse(in: CGRect(x: s * 0.07, y: s * 0.07, width: s * 0.86, height: s * 0.86))
                let ring = s * (big ? 0.325 : 0.335)
                let word = UIFont(name: "ReadexPro-Bold", size: s * (big ? 0.125 : 0.11)) ?? .boldSystemFont(ofSize: s * 0.12)
                let digits = UIFont(name: "ReadexPro-Bold", size: s * (big ? 0.15 : 0.13)) ?? .boldSystemFont(ofSize: s * 0.13)
                for turn in [CGFloat(0), .pi] { stamp(brand, word, ink, ctx, s, ring, turn) }
                for turn in [CGFloat.pi / 2, -.pi / 2] { stamp(number(kg), digits, ink, ctx, s, ring, turn) }
            }
            return m
        }
    }

    /// The cap of a dumbbell: weight across the middle.
    @MainActor
    static func capFace(_ text: String, unit: String) -> SCNMaterial {
        cached("cap-\(text)-\(unit)") {
            let m = metal(0.7, roughness: 0.32)
            m.diffuse.contents = disc(UIColor(white: 0.74, alpha: 1)) { ctx, s in
                let ink = UIColor(white: 0.06, alpha: 1)
                let digits = UIFont(name: "ReadexPro-Bold", size: s * (text.count > 3 ? 0.27 : 0.38)) ?? .boldSystemFont(ofSize: s * 0.3)
                let small = UIFont(name: "ReadexPro-SemiBold", size: s * 0.1) ?? .systemFont(ofSize: s * 0.1)
                centre(text, digits, ink, CGPoint(x: s / 2, y: s * 0.47))
                centre(unit, small, ink, CGPoint(x: s / 2, y: s * 0.73))
            }
            return m
        }
    }

    /// The counter disc for moves without a weight: one notch per rep.
    @MainActor
    static func counterFace(_ text: String, notches: Int) -> SCNMaterial {
        cached("count-\(text)-\(notches)") {
            let m = metal(0.72, roughness: 0.33)
            m.diffuse.contents = disc(UIColor(white: 0.72, alpha: 1)) { ctx, s in
                let ink = UIColor(white: 0.05, alpha: 1)
                let digits = UIFont(name: "ReadexPro-Bold", size: s * (text.count > 3 ? 0.20 : 0.36)) ?? .boldSystemFont(ofSize: s * 0.3)
                centre(text, digits, ink, CGPoint(x: s / 2, y: s / 2))
                let n = max(1, min(60, notches))
                ctx.setFillColor(ink.cgColor)
                for i in 0..<n {
                    ctx.saveGState()
                    ctx.translateBy(x: s / 2, y: s / 2)
                    ctx.rotate(by: CGFloat(i) / CGFloat(n) * 2 * .pi)
                    let w = min(s * 0.03, s * 1.1 / CGFloat(n))
                    ctx.addPath(UIBezierPath(roundedRect: CGRect(x: -w / 2, y: -s * 0.44, width: w, height: s * 0.085), cornerRadius: w / 2).cgPath)
                    ctx.fillPath()
                    ctx.restoreGState()
                }
            }
            return m
        }
    }

    @MainActor
    static func goldFace() -> SCNMaterial {
        cached("gold") {
            let m = gold.copy() as! SCNMaterial
            m.diffuse.contents = disc(UIColor(red: 0.95, green: 0.66, blue: 0.24, alpha: 1)) { ctx, s in
                let ink = UIColor(red: 0.30, green: 0.17, blue: 0.02, alpha: 1)
                let word = UIFont(name: "ReadexPro-Bold", size: s * 0.14) ?? .boldSystemFont(ofSize: s * 0.14)
                for turn in [CGFloat(0), .pi] { stamp(brand, word, ink, ctx, s, s * 0.335, turn) }
                for turn in [CGFloat.pi / 2, -.pi / 2] {
                    ctx.saveGState()
                    ctx.translateBy(x: s / 2, y: s / 2); ctx.rotate(by: turn); ctx.translateBy(x: 0, y: -s * 0.335)
                    star(ctx, radius: s * 0.075, color: ink)
                    ctx.restoreGState()
                }
            }
            return m
        }
    }

    /// The front of one block in a weight stack.
    @MainActor
    static func blockFace(_ text: String, chosen: Bool) -> SCNMaterial {
        cached("block-\(text)-\(chosen)") {
            let m = metal(chosen ? 0.74 : 0.3, roughness: 0.36)
            let size = CGSize(width: 1024, height: 104)
            m.diffuse.contents = canvas(size) { ctx in
                UIColor(white: chosen ? 0.74 : 0.17, alpha: 1).setFill()
                ctx.fill(CGRect(origin: .zero, size: size))
                let font = UIFont(name: "ReadexPro-Bold", size: 62) ?? .boldSystemFont(ofSize: 62)
                centre(text, font, UIColor(white: chosen ? 0.04 : 0.62, alpha: 1), CGPoint(x: 150, y: 52))
            }
            return m
        }
    }

    // MARK: Drawing helpers

    /// The maker's name, as cast on a real plate. Latin in both languages, by the owner's choice.
    private static let brand = "AZM"

    private static func number(_ kg: Double) -> String { Fmt.kg(kg) }

    @MainActor
    private static func cached(_ key: String, _ make: () -> SCNMaterial) -> SCNMaterial {
        if let m = faces[key] { return m }
        let m = make()
        m.diffuse.mipFilter = .linear
        m.diffuse.maxAnisotropy = 8
        faces[key] = m
        return m
    }

    /// Always four channels: UIKit's own renderer stores a grey picture in one channel, which Metal can't
    /// read as a colour texture everywhere (it stops the simulator outright).
    static func canvas(_ size: CGSize, draw: (CGContext) -> Void) -> UIImage {
        let ctx = CGContext(data: nil, width: Int(size.width), height: Int(size.height), bitsPerComponent: 8, bytesPerRow: 0,
                            space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        ctx.translateBy(x: 0, y: size.height)
        ctx.scaleBy(x: 1, y: -1)
        UIGraphicsPushContext(ctx)
        draw(ctx)
        UIGraphicsPopContext()
        return UIImage(cgImage: ctx.makeImage()!)
    }

    private static func disc(_ base: UIColor, draw: (CGContext, CGFloat) -> Void) -> UIImage {
        let s: CGFloat = 1024
        return canvas(CGSize(width: s, height: s)) { ctx in
            base.setFill(); ctx.fill(CGRect(x: 0, y: 0, width: s, height: s))
            draw(ctx, s)
        }
    }

    private static func centre(_ text: String, _ font: UIFont, _ color: UIColor, _ point: CGPoint) {
        let line = NSAttributedString(string: text, attributes: [.font: font, .foregroundColor: color])
        let size = line.size()
        line.draw(at: CGPoint(x: point.x - size.width / 2, y: point.y - size.height / 2))
    }

    /// A whole word turned to face outwards.
    private static func stamp(_ text: String, _ font: UIFont, _ color: UIColor, _ ctx: CGContext,
                              _ s: CGFloat, _ radius: CGFloat, _ turn: CGFloat) {
        ctx.saveGState()
        ctx.translateBy(x: s / 2, y: s / 2)
        ctx.rotate(by: turn)
        centre(text, font, color, CGPoint(x: 0, y: -radius))
        ctx.restoreGState()
    }

    private static func star(_ ctx: CGContext, radius: CGFloat, color: UIColor) {
        let path = UIBezierPath()
        for i in 0..<10 {
            let a = CGFloat(i) * .pi / 5 - .pi / 2, r = i % 2 == 0 ? radius : radius * 0.45
            let p = CGPoint(x: cos(a) * r, y: sin(a) * r)
            i == 0 ? path.move(to: p) : path.addLine(to: p)
        }
        path.close()
        ctx.setFillColor(color.cgColor); ctx.addPath(path.cgPath); ctx.fillPath()
    }

    /// Fine turning marks, as left by a lathe.
    private static let rings: UIImage = {
        var rng = SplitMix(seed: 11)
        return disc(UIColor(white: 0.3, alpha: 1)) { ctx, s in
            ctx.setLineWidth(1.6)
            for r in stride(from: CGFloat(2), to: s * 0.72, by: 1.5) {
                ctx.setStrokeColor(UIColor(white: 0.2 + 0.24 * rng.unit(), alpha: 1).cgColor)
                ctx.strokeEllipse(in: CGRect(x: s / 2 - r, y: s / 2 - r, width: r * 2, height: r * 2))
            }
        }
    }()

    /// One tile of diamond knurling as a normal map.
    private static let diamonds: UIImage = {
        let n = 64
        func height(_ x: Int, _ y: Int) -> Double {
            let u = Double((x + n) % n) / Double(n), v = Double((y + n) % n) / Double(n)
            func groove(_ t: Double) -> Double { let d = abs(t - t.rounded()); return min(1, d / 0.16) }
            return min(groove(u + v), groove(u - v))
        }
        var px = [UInt8](repeating: 255, count: n * n * 4)
        for y in 0..<n { for x in 0..<n {
            let dx = (height(x - 1, y) - height(x + 1, y)) * 1.3, dy = (height(x, y - 1) - height(x, y + 1)) * 1.3
            let l = (dx * dx + dy * dy + 1).squareRoot(), i = (y * n + x) * 4
            px[i] = UInt8((dx / l * 0.5 + 0.5) * 255); px[i + 1] = UInt8((dy / l * 0.5 + 0.5) * 255); px[i + 2] = UInt8((1 / l * 0.5 + 0.5) * 255)
        } }
        let ctx = CGContext(data: &px, width: n, height: n, bitsPerComponent: 8, bytesPerRow: n * 4,
                            space: CGColorSpace(name: CGColorSpace.linearSRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        return UIImage(cgImage: ctx.makeImage()!)
    }()

    /// A dark studio with soft boxes, as the six walls of a cube (right, left, top, bottom, then behind
    /// the bar and behind the camera: SceneKit's z runs the other way here). The large panel is behind the
    /// camera, where a flat face looks: it is what makes gold read as gold.
    static let studio: [UIImage] = {
        func wall(_ top: CGFloat, _ bottom: CGFloat, _ boxes: [(CGRect, CGFloat, CGFloat)] = []) -> UIImage {
            let s: CGFloat = 512
            return canvas(CGSize(width: s, height: s)) { ctx in
                let shade = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB)!,
                                       colors: [UIColor(red: top, green: top, blue: top, alpha: 1).cgColor,
                                                UIColor(red: bottom, green: bottom, blue: bottom, alpha: 1).cgColor] as CFArray, locations: [0, 1])!
                ctx.drawLinearGradient(shade, start: .zero, end: CGPoint(x: 0, y: s), options: [])
                for (rect, white, blur) in boxes {
                    ctx.saveGState()
                    // Drawn through its shadow: a soft-edged light. (Shadow offsets ignore the flip, so down is negative.)
                    ctx.setShadow(offset: CGSize(width: 0, height: -2000), blur: blur, color: UIColor(red: white, green: white, blue: white, alpha: 1).cgColor)
                    ctx.setFillColor(UIColor.white.cgColor)
                    ctx.fill(rect.offsetBy(dx: 0, dy: -2000))
                    ctx.restoreGState()
                }
            }
        }
        return [
            wall(0.62, 0.20, [(CGRect(x: 150, y: 60, width: 90, height: 380), 1, 50)]),
            wall(0.55, 0.16, [(CGRect(x: 300, y: 40, width: 60, height: 400), 1, 30)]),
            wall(0.75, 0.75, [(CGRect(x: 60, y: 90, width: 390, height: 130), 1, 50), (CGRect(x: 60, y: 330, width: 390, height: 60), 1, 30)]),
            wall(0.12, 0.12),
            wall(0.52, 0.18, [(CGRect(x: 70, y: 40, width: 80, height: 400), 0.95, 60), (CGRect(x: 380, y: 40, width: 50, height: 400), 0.8, 50)]),
            wall(0.86, 0.42, [(CGRect(x: 40, y: 40, width: 190, height: 330), 1, 110), (CGRect(x: 330, y: 90, width: 120, height: 330), 1, 90)]),
        ]
    }()
}

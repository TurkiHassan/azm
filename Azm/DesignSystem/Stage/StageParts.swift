import SceneKit
import UIKit

/// Turned metal: geometry from a profile spun around the z axis, the way the real parts are made.
/// Units are decimetres, so a competition plate is 4.5 across.
enum StageParts {
    struct Point { var r: Float; var z: Float; init(_ r: Float, _ z: Float) { self.r = r; self.z = z } }

    /// Spins an open profile, listed from the near face (+z), over the rim, to the far face. Each stretch keeps its own normals, so every step stays a crisp machined edge.
    /// Texture coordinates are planar (x, y over `reach`), which puts one painted face on the whole part.
    static func lathe(_ profile: [Point], reach: Float, twoFaced: Bool = false, segments: Int = 96) -> SCNGeometry {
        var positions: [SCNVector3] = [], normals: [SCNVector3] = [], uv: [CGPoint] = [], index: [Int32] = []
        for (a, b) in zip(profile, profile.dropFirst()) {
            let dr = b.r - a.r, dz = b.z - a.z, length = (dr * dr + dz * dz).squareRoot()
            guard length > 0 else { continue }
            let nr = -dz / length, nz = dr / length
            // Lettering on the back is read from the back, so it is laid the other way round.
            let across: Float = twoFaced && a.z + b.z < -0.0001 ? -1 : 1
            let base = Int32(positions.count)
            for i in 0...segments {
                let t = Float(i) / Float(segments) * 2 * .pi, c = cos(t), s = sin(t)
                for p in [a, b] {
                    positions.append(SCNVector3(p.r * c, p.r * s, p.z))
                    normals.append(SCNVector3(nr * c, nr * s, nz))
                    uv.append(CGPoint(x: CGFloat(0.5 + across * p.r * c / reach / 2), y: CGFloat(0.5 - p.r * s / reach / 2)))
                }
            }
            for i in 0..<Int32(segments) {
                let q = base + i * 2
                index += [q, q + 1, q + 2, q + 1, q + 3, q + 2]
            }
        }
        return SCNGeometry(sources: [SCNGeometrySource(vertices: positions), SCNGeometrySource(normals: normals),
                                     SCNGeometrySource(textureCoordinates: uv)],
                           elements: [SCNGeometryElement(indices: index, primitiveType: .triangles)])
    }

    private static func node(_ profile: [Point], _ material: SCNMaterial, reach: Float? = nil, twoFaced: Bool = false) -> SCNNode {
        let g = lathe(profile, reach: reach ?? profile.map(\.r).max() ?? 1, twoFaced: twoFaced)
        g.materials = [material]
        return SCNNode(geometry: g)
    }

    // MARK: Plate

    /// A plate centred on the bar, its near face towards +z.
    @MainActor
    static func plate(_ kg: Double) -> SCNNode {
        let r = Float(Plates.radius(kg) * 10), t = Float(Plates.thickness(kg) * 10)
        let root = SCNNode()
        root.addChildNode(node(body(r, t), StageMaterial.plateFace(kg), reach: r, twoFaced: true))
        root.addChildNode(hub(plate: r, t))
        return root
    }

    @MainActor
    static func goldPlate() -> SCNNode {
        let r: Float = 1.5, t: Float = 0.22, root = SCNNode()
        root.addChildNode(node(body(r, t), StageMaterial.goldFace(), reach: r, twoFaced: true))
        let ring = hub(plate: r, t)
        ring.enumerateHierarchy { n, _ in n.geometry?.materials = [StageMaterial.gold] }
        root.addChildNode(ring)
        return root
    }

    private static func body(_ r: Float, _ t: Float) -> [Point] {
        let h = t / 2, bevel = min(0.07, t * 0.25), dish = min(0.09, t * 0.24)
        let lip = r * 0.93, inner = r * 0.90, boss = r * 0.44
        let near: [Point] = [Point(0.27, h - 0.01), Point(boss - 0.05, h - 0.01), Point(boss, h - dish), Point(inner, h - dish),
                             Point(lip, h), Point(r - bevel, h), Point(r - bevel * 0.3, h - bevel * 0.3), Point(r, h - bevel)]
        return near + near.reversed().map { Point($0.r, -$0.z) }
    }

    private static func hub(plate r: Float, _ t: Float) -> SCNNode {
        let h = t / 2, outer = r * 0.36, root = SCNNode()
        for side in [Float(1), -1] {
            let cap = node([Point(0.262, h - 0.05), Point(0.262, h + 0.012), Point(0.30, h + 0.03), Point(outer - 0.04, h + 0.03), Point(outer, h - 0.01)],
                           StageMaterial.brushed, reach: outer)
            cap.eulerAngles.y = side > 0 ? 0 : .pi
            root.addChildNode(cap)
        }
        if r > 1.4 {
            // Bolts: small, but they are what the eye follows when the plate turns.
            let bolt = SCNCylinder(radius: CGFloat(r) * 0.028, height: 0.05)
            bolt.radialSegmentCount = 6
            bolt.materials = [StageMaterial.darkSteel]
            for i in 0..<6 {
                let n = SCNNode(geometry: bolt), a = Float(i) / 6 * 2 * .pi
                n.position = SCNVector3(cos(a) * r * 0.265, sin(a) * r * 0.265, h + 0.04)
                n.eulerAngles.x = .pi / 2
                root.addChildNode(n)
            }
        }
        return root
    }

    // MARK: Bar

    /// Half the shaft, and where the plates start and the sleeve ends.
    static let collar: Float = 6.55
    static let seat: Float = 6.88
    static let tip: Float = 10.7

    @MainActor
    static func bar() -> SCNNode {
        let root = SCNNode()
        let shaft = SCNCylinder(radius: 0.142, height: CGFloat(collar) * 2)
        shaft.radialSegmentCount = 48
        shaft.materials = [StageMaterial.knurl]
        let middle = SCNNode(geometry: shaft)
        middle.eulerAngles.x = .pi / 2
        root.addChildNode(middle)
        for side in [Float(1), -1] {
            let end = SCNNode()
            end.addChildNode(node([Point(0.15, collar + 0.33), Point(0.40, collar + 0.33), Point(0.44, collar + 0.29), Point(0.44, collar + 0.04), Point(0.40, collar), Point(0.14, collar)],
                                  StageMaterial.steel))
            end.addChildNode(node([Point(0, tip - 0.03), Point(0.10, tip - 0.03), Point(0.11, tip), Point(0.21, tip), Point(0.25, tip - 0.05), Point(0.25, collar + 0.3)],
                                  StageMaterial.steel))
            end.eulerAngles.y = side > 0 ? 0 : .pi
            root.addChildNode(end)
        }
        return root
    }

    /// The clip that holds the plates on.
    @MainActor
    static func clip() -> SCNNode {
        let root = SCNNode()
        root.addChildNode(node([Point(0.26, 0.17), Point(0.46, 0.17), Point(0.5, 0.13), Point(0.5, -0.13), Point(0.46, -0.17), Point(0.26, -0.17)],
                               StageMaterial.rubber))
        root.addChildNode(node([Point(0.51, 0.05), Point(0.515, 0.05), Point(0.515, -0.05), Point(0.51, -0.05)], StageMaterial.steel))
        let lever = SCNBox(width: 0.24, height: 0.34, length: 0.2, chamferRadius: 0.05)
        lever.materials = [StageMaterial.steel]
        let n = SCNNode(geometry: lever)
        n.position = SCNVector3(0, 0.56, 0)
        root.addChildNode(n)
        return root
    }

    // MARK: Dumbbell, kettlebell

    /// Drawn 1.9 times life size: it holds the stage alone.
    @MainActor
    static func dumbbell(_ kg: Double) -> SCNNode {
        let root = SCNNode()
        let r = Float(min(2.0, 0.78 * pow(kg, 1.0 / 3))) , t = r * 0.95, gap: Float = 1.25
        let grip = SCNCapsule(capRadius: 0.27, height: CGFloat(gap + t * 0.5) * 2)
        grip.radialSegmentCount = 48
        grip.materials = [StageMaterial.knurl]
        let handle = SCNNode(geometry: grip)
        handle.eulerAngles.x = .pi / 2
        root.addChildNode(handle)
        for side in [Float(1), -1] {
            let head = SCNNode(), h = t / 2
            head.addChildNode(node([Point(r * 0.72, h), Point(r * 0.9, h), Point(r * 0.97, h - r * 0.05), Point(r, h - r * 0.13), Point(r, -h + r * 0.13), Point(r * 0.97, -h + r * 0.05), Point(r * 0.9, -h), Point(0.2, -h)],
                                   StageMaterial.rubber))
            let cap = node([Point(0, h - 0.02), Point(r * 0.66, h - 0.02), Point(r * 0.70, h + 0.03), Point(r * 0.735, h - 0.03)],
                           StageMaterial.capFace(Fmt.kg(kg), unit: "KG"), reach: r * 0.735)
            head.addChildNode(cap)
            head.addChildNode(node([Point(0.28, -h - 0.14), Point(0.42, -h - 0.1), Point(0.46, -h + 0.02)].reversed(), StageMaterial.steel))
            head.position.z = side * (gap + h)
            head.eulerAngles.y = side > 0 ? 0 : .pi
            root.addChildNode(head)
        }
        return root
    }

    @MainActor
    static func kettlebell(_ kg: Double) -> SCNNode {
        let root = SCNNode()
        let r = Float(min(1.9, 0.62 * pow(kg, 1.0 / 3)))
        let ball = SCNSphere(radius: CGFloat(r)); ball.segmentCount = 96
        ball.materials = [StageMaterial.rubber]
        root.addChildNode(SCNNode(geometry: ball))
        let foot = SCNCylinder(radius: CGFloat(r) * 0.62, height: CGFloat(r) * 0.2)
        foot.materials = [StageMaterial.darkSteel]
        let base = SCNNode(geometry: foot); base.position.y = -r * 0.86
        root.addChildNode(base)
        let loop = SCNTorus(ringRadius: CGFloat(r) * 0.66, pipeRadius: CGFloat(r) * 0.165)
        loop.ringSegmentCount = 72; loop.pipeSegmentCount = 32
        loop.materials = [StageMaterial.steel]
        let handle = SCNNode(geometry: loop)
        handle.eulerAngles.x = .pi / 2
        handle.scale = SCNVector3(1, 1, 0.98)
        handle.position.y = r * 1.02
        root.addChildNode(handle)
        let badge = node([Point(0, 0.06), Point(r * 0.42, 0.06), Point(r * 0.46, -r * 0.14)], StageMaterial.capFace(Fmt.kg(kg), unit: "KG"), reach: r * 0.46)
        badge.position = SCNVector3(0, 0, r * 0.98)
        root.addChildNode(badge)
        root.position.y = -r * 0.4
        let holder = SCNNode(); holder.addChildNode(root)
        return holder
    }

    // MARK: Weight stack, counter

    /// Blocks on two guide rods, everything above the pin lifted clear.
    @MainActor
    static func stack(_ kg: Double) -> SCNNode {
        let root = SCNNode()
        let step: Double = kg <= 60 ? 5 : kg <= 120 ? 10 : 20
        let chosen = max(1, Int((kg / step).rounded(.down))), count = max(9, chosen + 3)
        let h: Float = 4.6 / Float(count), w: Float = 3.3, lift: Float = 0.42
        let top = Float(count) * h / 2
        for i in 0..<count {
            let up = i < chosen
            let box = SCNBox(width: CGFloat(w), height: CGFloat(h * 0.9), length: 1.1, chamferRadius: 0.035)
            let side = up ? StageMaterial.steel : StageMaterial.darkSteel
            box.materials = [StageMaterial.blockFace(Fmt.kg(Double(i + 1) * step), chosen: up), side, side, side, side, side]
            let n = SCNNode(geometry: box)
            n.position.y = top - h * (Float(i) + 0.5) + (up ? lift : 0) - 0.2
            root.addChildNode(n)
        }
        for x in [-w * 0.34, w * 0.34] {
            let rod = SCNCylinder(radius: 0.09, height: 7.4)
            rod.materials = [StageMaterial.steel]
            let n = SCNNode(geometry: rod); n.position = SCNVector3(x, 0.3, 0)
            root.addChildNode(n)
        }
        let pin = SCNNode(), stem = SCNCylinder(radius: 0.06, height: 0.6), knob = SCNSphere(radius: 0.17)
        stem.materials = [StageMaterial.steel]
        knob.materials = [StageMaterial.plain(StageMaterial.plateColor(25), roughness: 0.35)]
        let s = SCNNode(geometry: stem); s.eulerAngles.x = .pi / 2
        let k = SCNNode(geometry: knob); k.position.z = 0.34
        pin.addChildNode(s); pin.addChildNode(k)
        pin.position = SCNVector3(0, top - h * (Float(chosen) - 0.5) + lift - 0.2, 0.75)
        root.addChildNode(pin)
        return root
    }

    @MainActor
    static func counter(_ text: String, notches: Int) -> SCNNode {
        let root = SCNNode(), r: Float = 2.1, h: Float = 0.22
        root.addChildNode(node([Point(0, h - 0.06), Point(r * 0.92, h - 0.06), Point(r * 0.95, h), Point(r - 0.05, h), Point(r, h - 0.05), Point(r, -h + 0.05), Point(r - 0.05, -h), Point(0, -h)],
                               StageMaterial.counterFace(text, notches: notches), reach: r))
        return root
    }
}

import SceneKit
import SwiftUI
import UIKit

/// Loads Blender-authored models and lights them the house way:
/// key from upper-left (physical, even in RTL), soft fill, rim from behind.
enum Scene3D {
    /// A model from the bundle (`name.usdz`), wrapped in a container node whose
    /// bounding box is centred at the origin and whose largest side is `size`.
    static func model(_ name: String, size: Float = 1) -> SCNNode? {
        guard let url = Bundle.main.url(forResource: name, withExtension: "usdz"),
              let scene = try? SCNScene(url: url, options: [.checkConsistency: false]) else { return nil }
        let holder = SCNNode()
        for child in scene.rootNode.childNodes { holder.addChildNode(child) }
        let (minV, maxV) = holder.boundingBox
        let ext = max(maxV.x - minV.x, max(maxV.y - minV.y, maxV.z - minV.z))
        let s = ext > 0 ? size / ext : 1
        let wrap = SCNNode()
        holder.position = SCNVector3(-(minV.x + maxV.x) / 2 * s, -(minV.y + maxV.y) / 2 * s, -(minV.z + maxV.z) / 2 * s)
        holder.scale = SCNVector3(s, s, s)
        wrap.addChildNode(holder)
        wrap.name = name
        return wrap
    }

    /// Finds a node by name anywhere under `root` (Blender object names survive USD export).
    static func find(_ name: String, in root: SCNNode) -> SCNNode? {
        root.childNode(withName: name, recursively: true)
            ?? root.childNodes(passingTest: { n, _ in (n.name ?? "").hasPrefix(name) }).first
    }

    /// Lights and camera. Returns the camera node so callers can frame it.
    @discardableResult
    static func stage(_ scene: SCNScene, fov: CGFloat = 28, distance: Float = 3.2,
                      pitch: Float = -0.18, ortho: Double? = nil, keyIntensity: CGFloat = 1100,
                      tint: UIColor = .white, environment: Bool = true) -> SCNNode {
        let cam = SCNCamera()
        cam.fieldOfView = fov
        cam.zNear = 0.01; cam.zFar = 100
        cam.wantsHDR = true
        cam.wantsExposureAdaptation = false
        cam.exposureOffset = 0
        cam.bloomIntensity = 0.12; cam.bloomThreshold = 0.92
        if let ortho { cam.usesOrthographicProjection = true; cam.orthographicScale = ortho }
        let camNode = SCNNode(); camNode.camera = cam; camNode.name = "camera"
        let pivot = SCNNode(); pivot.name = "cameraPivot"
        pivot.eulerAngles.x = pitch
        camNode.position = SCNVector3(0, 0, distance)
        pivot.addChildNode(camNode)
        scene.rootNode.addChildNode(pivot)

        func light(_ type: SCNLight.LightType, _ i: CGFloat, _ c: UIColor, _ euler: SCNVector3, shadow: Bool = false) {
            let l = SCNLight(); l.type = type; l.intensity = i; l.color = c
            if shadow {
                l.castsShadow = true; l.shadowMode = .deferred; l.shadowRadius = 12
                l.shadowSampleCount = 16; l.shadowColor = UIColor.black.withAlphaComponent(0.35)
            }
            let n = SCNNode(); n.light = l; n.eulerAngles = euler
            scene.rootNode.addChildNode(n)
        }
        light(.ambient, 180, tint, SCNVector3Zero)
        light(.directional, keyIntensity, tint, SCNVector3(-0.75, -0.6, 0), shadow: true) // upper-left key
        light(.directional, 260, tint, SCNVector3(-0.2, 2.4, 0))                          // fill from right
        light(.directional, 520, tint, SCNVector3(0.5, .pi, 0))                           // rim from behind
        if environment {
            scene.lightingEnvironment.contents = Scene3D.studioGradient()
            scene.lightingEnvironment.intensity = 1.0
        }
        return camNode
    }

    /// A soft studio environment for reflections, so metal never reads black.
    static func studioGradient() -> UIImage {
        let size = CGSize(width: 512, height: 256)
        return UIGraphicsImageRenderer(size: size).image { ctx in
            let colors = [UIColor(white: 0.95, alpha: 1).cgColor, UIColor(white: 0.55, alpha: 1).cgColor,
                          UIColor(white: 0.12, alpha: 1).cgColor] as CFArray
            let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 0.48, 1])!
            ctx.cgContext.drawLinearGradient(g, start: .zero, end: CGPoint(x: 0, y: size.height), options: [])
            UIColor(white: 1, alpha: 1).setFill()
            ctx.cgContext.fillEllipse(in: CGRect(x: 90, y: 20, width: 120, height: 50)) // softbox
        }
    }
}

/// SwiftUI host for a SceneKit scene. `build` runs once; `update` runs on every
/// SwiftUI change with the same scene, so data can drive the model.
/// Drag spins the `spin` node (if any) and springs back when released.
struct SceneHost: UIViewRepresentable {
    var build: (SCNScene) -> Void
    var update: (SCNScene) -> Void = { _ in }
    var dragSpins: String? = nil
    var continuous = false
    var antialias: SCNAntialiasingMode = .multisampling4X
    var onTap: (() -> Void)? = nil

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> SCNView {
        let v = SCNView(frame: .zero)
        v.backgroundColor = .clear
        v.antialiasingMode = antialias
        v.rendersContinuously = continuous
        v.isPlaying = true
        v.preferredFramesPerSecond = 60
        let scene = SCNScene()
        scene.background.contents = UIColor.clear
        build(scene)
        v.scene = scene
        if dragSpins != nil {
            let pan = UIPanGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.pan(_:)))
            pan.delegate = context.coordinator
            v.addGestureRecognizer(pan)
        }
        if onTap != nil {
            v.addGestureRecognizer(UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.tap)))
        }
        context.coordinator.view = v
        return v
    }

    func updateUIView(_ v: SCNView, context: Context) {
        context.coordinator.parent = self
        if v.rendersContinuously != continuous {
            v.rendersContinuously = continuous
        }
        if let s = v.scene { update(s) }
    }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        var parent: SceneHost
        weak var view: SCNView?
        private var startY: Float = 0
        private var lastDetentStep: Int = 0
        init(_ p: SceneHost) { parent = p }

        /// Allow vertical ScrollViews to win vertical drags so 3D scenes never hijack scrolling.
        func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
            guard let pan = gestureRecognizer as? UIPanGestureRecognizer, let view = pan.view else { return true }
            let vel = pan.velocity(in: view)
            return abs(vel.x) > abs(vel.y) * 1.15
        }

        @objc func tap() { parent.onTap?() }

        @objc func pan(_ g: UIPanGestureRecognizer) {
            guard let name = parent.dragSpins, let node = view?.scene?.rootNode.childNode(withName: name, recursively: true) else { return }
            switch g.state {
            case .began:
                startY = node.eulerAngles.y
                lastDetentStep = Int((startY / (.pi / 6)).rounded())
                node.removeAllActions()
            case .changed:
                let dx = Float(g.translation(in: g.view).x)
                let nextY = startY + dx * 0.012
                node.eulerAngles.y = nextY
                let step = Int((nextY / (.pi / 6)).rounded())
                if step != lastDetentStep {
                    lastDetentStep = step
                    KitHaptics.shared.play(.magneticDetent(heavy: false))
                }
            default:
                let v = max(-1.8, min(1.8, Float(g.velocity(in: g.view).x) * 0.0014))
                let overshoot = node.eulerAngles.y + v
                let origin = startY
                let a = SCNAction.customAction(duration: 1.05) { n, t in
                    let p = Float(t / 1.05)
                    // Underdamped spring settle with organic glide back to hero framing
                    let decay = exp(-5.2 * p) * cos(p * .pi * 1.65)
                    let blend = 1 - decay
                    n.eulerAngles.y = overshoot + (origin - overshoot) * blend
                }
                node.runAction(a)
                KitHaptics.shared.play(.magneticDetent(heavy: true))
                KitSound.shared.play(.tick, volume: 0.45)
            }
        }
    }
}

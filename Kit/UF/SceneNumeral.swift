import Combine
import SceneKit
import SwiftUI
import UIKit

/// The real thing: an extruded `SCNText` numeral on an orthographic camera,
/// lit from the upper left. The original renders its digits from `Numbers.scn`;
/// this builds the mesh from the same font role at runtime, so it inherits the
/// skin colour and stays crisp at any size.
///
/// It is also alive:
/// - **Rise.** On entrance the block comes up from behind the bottom edge of
///   its frame (the horizon) while turning into its resting angle.
/// - **Roll.** A new value rolls the old block up and away and the new one
///   in from below, like a 3D odometer.
/// - **Lean.** With `interactive`, the block leans with the phone and can be
///   dragged; a tap spins it once.
struct UFNumeral3D: UIViewRepresentable {
    var text: String
    var face: UIColor
    var depthRatio: CGFloat = 0.17
    var yaw: CGFloat = -0.32
    var pitch: CGFloat = -0.05
    var entranceDelay: Double? = nil
    var interactive = false
    var reduceMotion = false

    func makeUIView(context: Context) -> UFNumeralSCNView {
        let view = UFNumeralSCNView()
        view.setup()
        view.reduceMotion = reduceMotion
        view.interactive = interactive
        view.apply(text: text, face: face, depthRatio: depthRatio, yaw: yaw, pitch: pitch,
                   entranceDelay: entranceDelay)
        return view
    }

    func updateUIView(_ view: UFNumeralSCNView, context: Context) {
        view.reduceMotion = reduceMotion
        view.interactive = interactive
        view.apply(text: text, face: face, depthRatio: depthRatio, yaw: yaw, pitch: pitch,
                   entranceDelay: nil)
    }

    static func dismantleUIView(_ view: UFNumeralSCNView, coordinator: ()) {
        view.teardown()
    }
}

final class UFNumeralSCNView: SCNView {
    private let cameraNode = SCNNode()
    /// Resting tilt (yaw / pitch from the design).
    private let holder = SCNNode()
    /// Device tilt and finger drag.
    private let lean = SCNNode()
    /// Entrance travel.
    private let stage = SCNNode()
    private var current: SCNNode?
    private var currentText: String?
    private var currentFace: UIColor?
    private var depthRatio: CGFloat = 0.17
    private var contentAspect: CGFloat = 1
    private var restYaw: CGFloat = 0
    private var restPitch: CGFloat = 0

    var reduceMotion = false
    var interactive = false {
        didSet {
            guard interactive != oldValue else { return }
            pan?.isEnabled = interactive
            tap?.isEnabled = interactive
            updateTiltSubscription()
        }
    }

    private var pan: UIPanGestureRecognizer?
    private var tap: UITapGestureRecognizer?
    private var dragging = false
    private var tiltSubscription: AnyCancellable?
    private var retainedTilt = false

    func setup() {
        backgroundColor = .clear
        isOpaque = false
        antialiasingMode = .multisampling4X
        rendersContinuously = false
        isPlaying = true
        preferredFramesPerSecond = 120
        scene = SCNScene()
        scene?.background.contents = UIColor.clear
        allowsCameraControl = false

        let camera = SCNCamera()
        camera.usesOrthographicProjection = true
        camera.orthographicScale = 0.58
        camera.zNear = 0.01
        camera.zFar = 100
        camera.wantsHDR = false
        cameraNode.camera = camera
        cameraNode.position = SCNVector3(0, 0, 10)
        scene?.rootNode.addChildNode(cameraNode)
        pointOfView = cameraNode

        addLight(.ambient, intensity: 210, angles: SCNVector3Zero)
        addLight(.directional, intensity: 1150, angles: SCNVector3(-0.55, -0.62, 0))
        addLight(.directional, intensity: 120, angles: SCNVector3(-0.15, 0.85, 0))
        addLight(.directional, intensity: 300, angles: SCNVector3(0.9, 0.2, 0))

        holder.addChildNode(lean)
        lean.addChildNode(stage)
        scene?.rootNode.addChildNode(holder)

        let pan = UIPanGestureRecognizer(target: self, action: #selector(handlePan(_:)))
        pan.isEnabled = false
        addGestureRecognizer(pan)
        self.pan = pan

        let tap = UITapGestureRecognizer(target: self, action: #selector(handleTap))
        tap.isEnabled = false
        addGestureRecognizer(tap)
        self.tap = tap
    }

    private func addLight(_ type: SCNLight.LightType, intensity: CGFloat, angles: SCNVector3) {
        let node = SCNNode()
        node.light = SCNLight()
        node.light?.type = type
        node.light?.intensity = intensity
        node.light?.color = UIColor.white
        node.eulerAngles = angles
        scene?.rootNode.addChildNode(node)
    }

    func teardown() {
        tiltSubscription = nil
        if retainedTilt {
            retainedTilt = false
            UFTilt.shared.release()
        }
    }

    // MARK: Content

    func apply(text: String, face: UIColor, depthRatio: CGFloat,
               yaw: CGFloat, pitch: CGFloat, entranceDelay: Double?) {
        if restYaw != yaw || restPitch != pitch {
            restYaw = yaw
            restPitch = pitch
            holder.eulerAngles = SCNVector3(Float(pitch), Float(yaw), 0)
        }
        self.depthRatio = depthRatio

        if currentText == nil {
            currentText = text
            currentFace = face
            let (node, aspect) = makeBlock(text, face: face)
            stage.addChildNode(node)
            current = node
            contentAspect = aspect
            setNeedsLayout()
            if let entranceDelay { rise(after: entranceDelay) }
        } else if currentText != text {
            currentText = text
            roll(to: text, face: face)
        }

        if let old = currentFace, !old.isEqual(face) {
            currentFace = face
            SCNTransaction.begin()
            SCNTransaction.animationDuration = 0.45
            current?.enumerateHierarchy { node, _ in
                node.geometry?.materials.forEach { $0.diffuse.contents = face }
            }
            SCNTransaction.commit()
        }
    }

    private func makeBlock(_ text: String, face: UIColor) -> (SCNNode, CGFloat) {
        let material = SCNMaterial()
        material.lightingModel = .physicallyBased
        material.roughness.contents = 0.55
        material.metalness.contents = 0.03
        material.diffuse.contents = face
        material.emission.contents = UIColor.black

        // Authored digits from Blender when the string is all digits; runtime
        // SCNText for anything else (clip codes carry letters).
        if let built = UFDigitLibrary.shared.block(for: text, material: material) {
            return built
        }

        let font = UIFont(name: UF.world.fonts.numeral, size: 8) ?? UIFont.systemFont(ofSize: 8, weight: .black)
        // One SCNText per glyph, placed by CoreText's advance. SCNText's own layout
        // collapses the advances of some instanced fonts and stacks the glyphs.
        let row = SCNNode()
        var cursor: Float = 0
        var minX = Float.greatestFiniteMagnitude, maxX = -Float.greatestFiniteMagnitude
        var minY = Float.greatestFiniteMagnitude, maxY = -Float.greatestFiniteMagnitude
        var minZ: Float = 0, maxZ: Float = 0
        for ch in text {
            let str = String(ch)
            let advance = Float((str as NSString).size(withAttributes: [.font: font]).width)
            if ch == " " { cursor += advance; continue }
            let g = SCNText(string: str, extrusionDepth: 8 * depthRatio)
            g.font = font
            g.flatness = 0.12
            g.chamferRadius = 0.055
            g.materials = [material]
            let (a, b) = g.boundingBox
            let node = SCNNode(geometry: g)
            node.position.x = cursor
            row.addChildNode(node)
            if b.x > a.x {
                minX = min(minX, cursor + a.x); maxX = max(maxX, cursor + b.x)
                minY = min(minY, a.y); maxY = max(maxY, b.y)
                minZ = a.z; maxZ = b.z
            }
            cursor += advance
        }
        if minX > maxX { minX = 0; maxX = 1; minY = 0; maxY = 1 }
        let width = maxX - minX
        let height = maxY - minY
        row.position = SCNVector3(-(minX + maxX) / 2, -(minY + maxY) / 2, -(minZ + maxZ) / 2)

        let block = SCNNode()
        block.addChildNode(row)
        let scale = 1 / max(0.001, height)
        block.scale = SCNVector3(scale, scale, scale)
        return (block, CGFloat(width / max(0.001, height)))
    }

    // MARK: Motion

    /// Up from behind the horizon, turning into place.
    private func rise(after delay: Double) {
        guard !reduceMotion else {
            stage.opacity = 0
            SCNTransaction.begin()
            SCNTransaction.animationDuration = 0.35
            stage.opacity = 1
            SCNTransaction.commit()
            return
        }
        stage.position = SCNVector3(0, -1.25, 0)
        stage.eulerAngles = SCNVector3(0.35, -0.85, 0)
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
            guard let self else { return }
            SCNTransaction.begin()
            SCNTransaction.animationDuration = 1.15
            SCNTransaction.animationTimingFunction = CAMediaTimingFunction(controlPoints: 0.16, 1, 0.3, 1)
            self.stage.position = SCNVector3Zero
            self.stage.eulerAngles = SCNVector3Zero
            SCNTransaction.commit()
        }
    }

    /// Odometer roll: the old block tips up and away, the new one comes up
    /// from underneath. The camera re-frames for the new width in step.
    private func roll(to text: String, face: UIColor) {
        let (incoming, aspect) = makeBlock(text, face: face)
        let outgoing = current
        current = incoming
        contentAspect = aspect

        guard !reduceMotion else {
            outgoing?.removeFromParentNode()
            stage.addChildNode(incoming)
            incoming.opacity = 0
            SCNTransaction.begin()
            SCNTransaction.animationDuration = 0.25
            incoming.opacity = 1
            SCNTransaction.commit()
            reframe(animated: false)
            return
        }

        incoming.position = SCNVector3(0, -0.95, -0.2)
        incoming.eulerAngles = SCNVector3(Float.pi / 2.2, 0, 0)
        incoming.opacity = 0
        stage.addChildNode(incoming)

        SCNTransaction.begin()
        SCNTransaction.animationDuration = 0.32
        SCNTransaction.animationTimingFunction = CAMediaTimingFunction(controlPoints: 0.5, 0, 0.9, 0.6)
        SCNTransaction.completionBlock = { outgoing?.removeFromParentNode() }
        outgoing?.position = SCNVector3(0, 0.95, -0.2)
        outgoing?.eulerAngles = SCNVector3(-Float.pi / 2.2, 0, 0)
        outgoing?.opacity = 0
        SCNTransaction.commit()

        SCNTransaction.begin()
        SCNTransaction.animationDuration = 0.62
        SCNTransaction.animationTimingFunction = CAMediaTimingFunction(controlPoints: 0.2, 1.35, 0.4, 1)
        incoming.position = SCNVector3Zero
        incoming.eulerAngles = SCNVector3Zero
        incoming.opacity = 1
        SCNTransaction.commit()

        reframe(animated: true)
    }

    @objc private func handleTap() {
        guard !reduceMotion else { return }
        guard stage.action(forKey: "spin") == nil else { return }
        UFFeedback.whoosh()
        let spin = SCNAction.rotateBy(x: 0, y: .pi * 2, z: 0, duration: 1.05)
        // Quick start, long settle: a flick, then friction.
        spin.timingFunction = { t in 1 - pow(1 - t, 4) }
        stage.runAction(spin, forKey: "spin")
    }

    @objc private func handlePan(_ gesture: UIPanGestureRecognizer) {
        let t = gesture.translation(in: self)
        switch gesture.state {
        case .began:
            dragging = true
            lean.removeAllActions()
        case .changed:
            // Rubber-band the drag so the block resists the further it goes.
            let yaw = atan(Float(t.x) / 160) * 0.9
            let pitch = atan(Float(t.y) / 200) * 0.6
            lean.eulerAngles = SCNVector3(pitch, yaw, 0)
        default:
            dragging = false
            SCNTransaction.begin()
            SCNTransaction.animationDuration = 0.7
            SCNTransaction.animationTimingFunction = CAMediaTimingFunction(controlPoints: 0.34, 1.6, 0.5, 1)
            lean.eulerAngles = SCNVector3Zero
            SCNTransaction.commit()
            UFFeedback.tick()
        }
    }

    override func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        // Horizontal drags turn the block; vertical ones belong to the scroll view.
        if let pan = gestureRecognizer as? UIPanGestureRecognizer, pan === self.pan {
            let v = pan.velocity(in: self)
            return abs(v.x) > abs(v.y)
        }
        return super.gestureRecognizerShouldBegin(gestureRecognizer)
    }

    // MARK: Tilt

    override func didMoveToWindow() {
        super.didMoveToWindow()
        updateTiltSubscription()
    }

    private func updateTiltSubscription() {
        let wants = interactive && window != nil && !reduceMotion
        if wants, tiltSubscription == nil {
            if !retainedTilt {
                retainedTilt = true
                UFTilt.shared.retain()
            }
            tiltSubscription = UFTilt.shared.$x
                .combineLatest(UFTilt.shared.$y)
                .sink { [weak self] x, y in
                    guard let self, !self.dragging else { return }
                    self.lean.eulerAngles = SCNVector3(Float(y) * 0.16, Float(x) * 0.34, 0)
                }
        } else if !wants {
            teardown()
        }
    }

    // MARK: Layout

    override func layoutSubviews() {
        super.layoutSubviews()
        reframe(animated: false)
    }

    private func reframe(animated: Bool) {
        guard bounds.width > 1, bounds.height > 1, let camera = cameraNode.camera else { return }
        let viewAspect = bounds.width / bounds.height
        let fitHeight = 0.5 * 1.10
        let fitWidth = contentAspect / viewAspect * 0.5 * 1.10
        let target = max(fitHeight, fitWidth)
        guard abs(camera.orthographicScale - target) > 0.0001 else { return }
        if animated {
            SCNTransaction.begin()
            SCNTransaction.animationDuration = 0.5
            SCNTransaction.animationTimingFunction = CAMediaTimingFunction(controlPoints: 0.16, 1, 0.3, 1)
            camera.orthographicScale = target
            SCNTransaction.commit()
        } else {
            camera.orthographicScale = target
        }
    }
}

// MARK: - SwiftUI surface

/// Skin-aware wrapper: resolves the ink colour for the current appearance and
/// hands SceneKit a concrete `UIColor` (SceneKit does not read SwiftUI's
/// dynamic colours).
struct UFNumeralView: View {
    var text: String
    var height: CGFloat
    var yaw: CGFloat = -0.30
    var pitch: CGFloat = -0.05
    /// Rise over the horizon after this delay the first time it appears.
    var entranceDelay: Double? = nil
    /// Leans with the device, turns under a drag, spins on a tap.
    var interactive = false
    /// Overrides the skin ink, for previews of another skin.
    var face: UIColor? = nil

    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        UFNumeral3D(text: text, face: face ?? resolved(), yaw: yaw, pitch: pitch,
                    entranceDelay: entranceDelay, interactive: interactive,
                    reduceMotion: reduceMotion)
            .frame(height: height)
            .accessibilityHidden(true)
    }

    private func resolved() -> UIColor {
        let palette = UF.world.palette
        let hex = scheme == .dark ? palette.inkDark : palette.inkLight
        return UIColor(ufHex: hex)
    }
}

extension UIColor {
    convenience init(ufHex value: UInt32) {
        self.init(
            red: CGFloat((value >> 16) & 0xFF) / 255,
            green: CGFloat((value >> 8) & 0xFF) / 255,
            blue: CGFloat(value & 0xFF) / 255,
            alpha: 1
        )
    }
}

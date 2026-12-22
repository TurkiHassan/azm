import SceneKit
import SwiftUI

/// The stage: today's bar (or dumbbell, stack, counter) as a real object. Plates slide on and off
/// as the load changes, a finger turns it against its own weight, and during a rest it winds down.
struct ToolStage: View {
    var load: ToolLoad
    /// A gold plate on the end of the bar: this lift set a record.
    var gold = false
    var framing: ToolStageView.Framing = .hero
    /// When the rest ends, and how long it was. The load then turns by the clock, not the finger.
    var restUntil: Date?
    var restTotal: Int = 90
    /// Follows the load without sound or taps, when another stage on screen is already doing that.
    var muted = false
    var onTap: (() -> Void)?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        StageHost(load: load, gold: gold, framing: framing, restUntil: restUntil, restTotal: restTotal,
                  still: reduceMotion, muted: muted, onTap: onTap)
            // Review only: an empty stage, for the store pictures that put a larger bar over the phone.
            .opacity(QA.flag("-nostage") ? 0 : 1)
            .accessibilityElement()
            .accessibilityLabel(gold && load.isBar ? load.spoken + T("، مع قرص ذهبي لرقم قياسي", ", with a gold plate for a record") : load.spoken)
            .accessibilityAddTraits(.isImage)
    }
}

private struct StageHost: UIViewRepresentable {
    var load: ToolLoad
    var gold: Bool
    var framing: ToolStageView.Framing
    var restUntil: Date?
    var restTotal: Int
    var still: Bool
    var muted: Bool
    var onTap: (() -> Void)?
    @Environment(\.colorScheme) private var scheme

    func makeUIView(context: Context) -> ToolStageView { ToolStageView() }

    func updateUIView(_ view: ToolStageView, context: Context) {
        view.still = still
        view.muted = muted
        view.onTap = onTap
        view.light(for: scheme)
        view.show(load, gold: gold, framing: framing)
        view.rest(until: restUntil, total: restTotal)
    }

    static func dismantleUIView(_ view: ToolStageView, coordinator: ()) { view.stop() }
}

final class ToolStageView: SCNView, UIGestureRecognizerDelegate {
    /// `hero` fills the view, `aside` leaves the top right corner free, `face` looks straight at the plate.
    enum Framing: Hashable { case hero, aside, face }

    var still = false
    var muted = false
    var onTap: (() -> Void)? { didSet { tapper.isEnabled = onTap != nil } }

    private let spinner = SCNNode()
    private let cameraNode = SCNNode()
    private let aim = SCNNode()
    private let key = SCNNode()
    private let nearShadow = SCNNode()
    private let farShadow = SCNNode()
    private lazy var tapper = UITapGestureRecognizer(target: self, action: #selector(tapped))

    private var load: ToolLoad?
    private var gold = false
    private var framing: Framing = .hero
    private var scheme: ColorScheme?

    /// Plates in place, near side and far side, inside to outside.
    private var racked: [(kg: Double, near: SCNNode, far: SCNNode)] = []
    private var clips: [SCNNode] = []
    private var goldNodes: [SCNNode] = []

    private var wheel = Flywheel(inertia: 0)
    private var resting = RestWheel()
    private var restUntil: Date?
    private var restTotal = 90.0
    private var finger: Double?
    private var fingerStart = (touch: 0.0, angle: 0.0)
    private var notch = 0
    private var clock: CADisplayLink?
    private var lastTick = CACurrentMediaTime()
    /// SceneKit prepares the reflections in the background and does not redraw when they are ready, so a
    /// still scene would keep its first, unlit frame. Keep drawing until this time.
    private var warmUntil = 0.0
    /// A new object arrives already turning and settles upright: it says "this moves" without a hint label.
    private var arrival: Double?

    init() {
        super.init(frame: .zero, options: nil)
        backgroundColor = .clear
        isOpaque = false
        antialiasingMode = .multisampling4X
        rendersContinuously = false
        let stage = SCNScene()
        stage.background.contents = UIColor.clear
        // Each scene gets its own pictures: scenes starting together on shared ones lose their reflections.
        stage.lightingEnvironment.contents = StageMaterial.studio.map { UIImage(cgImage: $0.cgImage!.copy()!) }
        scene = stage
        stage.rootNode.addChildNode(spinner)
        stage.rootNode.addChildNode(aim)

        let camera = SCNCamera()
        camera.fieldOfView = 24
        camera.projectionDirection = .vertical
        camera.zNear = 0.5; camera.zFar = 80
        camera.wantsHDR = true
        camera.wantsExposureAdaptation = false
        camera.bloomThreshold = 0.95; camera.bloomBlurRadius = 9
        cameraNode.camera = camera
        cameraNode.constraints = [SCNLookAtConstraint(target: aim)]
        (cameraNode.constraints?.first as? SCNLookAtConstraint)?.isGimbalLockEnabled = true
        stage.rootNode.addChildNode(cameraNode)
        pointOfView = cameraNode

        let lamp = SCNLight()
        lamp.type = .directional
        lamp.castsShadow = true
        lamp.shadowMode = .forward
        lamp.shadowRadius = 5; lamp.shadowSampleCount = 12
        lamp.shadowMapSize = CGSize(width: 2048, height: 2048)
        lamp.orthographicScale = 5; lamp.zNear = 1; lamp.zFar = 40
        lamp.shadowColor = UIColor.black.withAlphaComponent(0.55)
        key.light = lamp
        key.position = SCNVector3(-6, 10, 17)
        key.look(at: SCNVector3(0, 0, 7.5))
        stage.rootNode.addChildNode(key)

        for blob in [nearShadow, farShadow] {
            let plane = SCNPlane(width: 1, height: 1)
            let m = SCNMaterial()
            m.lightingModel = .constant
            m.diffuse.contents = Self.softShadow
            m.writesToDepthBuffer = false
            plane.materials = [m]
            blob.geometry = plane
            blob.eulerAngles.x = -.pi / 2
            blob.renderingOrder = -1
            stage.rootNode.addChildNode(blob)
        }

        let pan = UIPanGestureRecognizer(target: self, action: #selector(turned(_:)))
        pan.delegate = self
        addGestureRecognizer(pan)
        tapper.isEnabled = false
        addGestureRecognizer(tapper)
    }

    required init?(coder: NSCoder) { fatalError("Not used from a nib") }

    func stop() { clock?.invalidate(); clock = nil }

    /// A still of the stage, off screen, on nothing. SceneKit prepares the reflections in the
    /// background, so the first frame is thrown away and the picture is taken once they are ready.
    func picture(_ pixels: CGSize) async -> UIImage? {
        guard let device = MTLCreateSystemDefaultDevice(), let scene else { return nil }
        frameCamera(animated: false)
        let camera = SCNRenderer(device: device, options: nil)
        camera.scene = scene
        camera.pointOfView = cameraNode
        _ = camera.snapshot(atTime: 0, with: pixels, antialiasingMode: .multisampling4X)
        try? await Task.sleep(for: .milliseconds(700))
        guard UIApplication.shared.applicationState == .active else { return nil }
        return camera.snapshot(atTime: 1, with: pixels, antialiasingMode: .multisampling4X)
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window == nil { stop() } else { warmUp() }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        frameCamera(animated: false)
    }

    func light(for scheme: ColorScheme) {
        guard self.scheme != scheme else { return }
        self.scheme = scheme
        let dark = scheme == .dark
        scene?.lightingEnvironment.intensity = dark ? 1.25 : 1.6
        key.light?.intensity = dark ? 900 : 1150
        // Bloom is light added to the background: right on black, a halo on paper.
        cameraNode.camera?.bloomIntensity = dark ? 0.18 : 0
        nearShadow.opacity = dark ? 0.8 : 0.34
        farShadow.opacity = dark ? 0.55 : 0.2
        warmUp()
    }

    // MARK: What is on the stage

    func show(_ next: ToolLoad, gold: Bool, framing: Framing) {
        let reframed = framing != self.framing
        self.framing = framing
        if load != next {
            let previous = load
            load = next
            wheel.inertia = next.inertia
            if case .bar = next, case .bar? = previous {
                rack(next.plates, animated: !still)
            } else {
                swap(to: next, animated: !still)
            }
        }
        if self.gold != gold { self.gold = gold; crown(animated: !still) }
        if reframed { frameCamera(animated: !still) }
        if !turns && framing != .face { finger = nil }
    }

    /// A bar, a dumbbell and the counter turn about their own axis; the others swivel.
    private var turns: Bool {
        switch load { case .kettlebell, .stack: false; default: true }
    }

    private func swap(to next: ToolLoad, animated: Bool) {
        let old = spinner.childNodes
        let fresh = SCNNode()
        racked = []; clips = []; goldNodes = []
        wheel.angle = 0; wheel.velocity = 0
        switch next {
        case .bar:
            fresh.addChildNode(StageParts.bar())
        case .dumbbell(let kg): fresh.addChildNode(StageParts.dumbbell(kg))
        case .kettlebell(let kg): fresh.addChildNode(StageParts.kettlebell(kg))
        case .stack(let kg): fresh.addChildNode(StageParts.stack(kg))
        case .reps(let n): fresh.addChildNode(StageParts.counter("\(n)", notches: n))
        case .time(let s): fresh.addChildNode(StageParts.counter(Fmt.clock(s), notches: 60))
        }
        if !turns || !isBar { fresh.position.z = StageParts.seat + 0.6 }
        fresh.name = "tool"
        arrival = animated && turns ? CACurrentMediaTime() : nil
        applyAngle()
        spinner.addChildNode(fresh)
        if case .bar = next { rack(next.plates, animated: animated) }
        old.forEach { node in
            guard animated else { node.removeFromParentNode(); return }
            node.runAction(.sequence([.fadeOut(duration: 0.16), .removeFromParentNode()]))
        }
        if animated { fresh.opacity = 0; fresh.runAction(.fadeIn(duration: 0.3)) }
        frameCamera(animated: animated)
    }

    private var isBar: Bool { load?.isBar == true }
    private var tool: SCNNode? { spinner.childNodes.last { $0.name == "tool" } }

    /// Slides plates off and on so the bar carries exactly `plates`, leaving the ones that stay.
    private func rack(_ plates: [Double], animated: Bool) {
        guard let tool else { return }
        var keep = 0
        while keep < min(racked.count, plates.count), racked[keep].kg == plates[keep] { keep += 1 }

        let leaving = Array(racked[keep...])
        racked.removeLast(leaving.count)
        for (i, item) in leaving.reversed().enumerated() {
            for (node, side) in [(item.near, Float(1)), (item.far, Float(-1))] {
                guard animated else { node.removeFromParentNode(); continue }
                let out = SCNAction.moveBy(x: 0, y: 0, z: CGFloat(side) * 5, duration: 0.32)
                out.timingMode = .easeIn
                node.runAction(.sequence([.wait(duration: Double(i) * 0.05), .group([out, .sequence([.wait(duration: 0.1), .fadeOut(duration: 0.2)])]), .removeFromParentNode()]))
            }
        }

        var z = StageParts.seat
        for item in racked { z += Float(Plates.thickness(item.kg)) * 10 }
        var delay = leaving.isEmpty ? 0.12 : 0.3
        for kg in plates.dropFirst(keep) {
            let t = Float(Plates.thickness(kg)) * 10
            let rest = z + t / 2
            z += t
            let near = StageParts.plate(kg), far = StageParts.plate(kg)
            far.eulerAngles.y = .pi
            slide(near, to: rest, side: 1, delay: delay, animated: animated, kg: kg)
            slide(far, to: rest, side: -1, delay: delay, animated: animated, kg: nil)
            tool.addChildNode(near); tool.addChildNode(far)
            racked.append((kg, near, far))
            delay += 0.13
        }
        crown(animated: animated, after: delay)
        placeShadows()
        run()
    }

    private func slide(_ node: SCNNode, to z: Float, side: Float, delay: Double, animated: Bool, kg: Double?) {
        node.position.z = side * z
        guard animated else { return }
        node.position.z = side * (z + 4.6)
        node.opacity = 0
        // Quick off the hand, then stopped dead by the plate behind it.
        let travel = SCNAction.move(to: SCNVector3(0, 0, side * z), duration: 0.34)
        travel.timingFunction = { t in t < 1 ? 1 - pow(1 - t, 2.2) : 1 }
        var steps: [SCNAction] = [.wait(duration: delay), .group([.fadeIn(duration: 0.1), travel])]
        if let kg {
            steps.append(.run { [weak self] _ in DispatchQueue.main.async { if self?.muted == false { Feedback.plate(kg) } } })
        }
        node.runAction(.sequence(steps))
    }

    /// The clip, and outside it the gold plate when there is one.
    private func crown(animated: Bool, after delay: Double = 0.1) {
        guard isBar, let tool else { return }
        var z = StageParts.seat + racked.reduce(Float(0)) { $0 + Float(Plates.thickness($1.kg)) * 10 }
        if gold {
            z += 0.11
            if goldNodes.isEmpty {
                goldNodes = [StageParts.goldPlate(), StageParts.goldPlate()]
                goldNodes[1].eulerAngles.y = .pi
                goldNodes.forEach(tool.addChildNode)
                for (node, side) in zip(goldNodes, [Float(1), -1]) {
                    node.position.z = side * z
                    guard animated else { continue }
                    node.position.z = side * (z + 5)
                    node.opacity = 0
                    let travel = SCNAction.move(to: SCNVector3(0, 0, side * z), duration: 0.42)
                    travel.timingFunction = { t in 1 - pow(1 - t, 2.4) }
                    var steps: [SCNAction] = [.wait(duration: delay + 0.25), .group([.fadeIn(duration: 0.12), travel])]
                    if side > 0 { steps.append(.run { [weak self] _ in DispatchQueue.main.async { if self?.muted == false { Feedback.goldPlate() } } }) }
                    node.runAction(.sequence(steps))
                }
            } else {
                for (node, side) in zip(goldNodes, [Float(1), -1]) { node.position.z = side * z }
            }
            z += 0.11
        } else {
            goldNodes.forEach { $0.removeFromParentNode() }
            goldNodes = []
        }
        let wanted = !racked.isEmpty || gold
        if clips.isEmpty, wanted {
            clips = [StageParts.clip(), StageParts.clip()]
            clips[1].eulerAngles.y = .pi
            for (node, side) in zip(clips, [Float(1), -1]) { node.position.z = side * (z + 3); tool.addChildNode(node) }
        }
        for (node, side) in zip(clips, [Float(1), -1]) {
            node.removeAllActions()
            let place = SCNVector3(0, 0, side * min(z + 0.19, StageParts.tip - 0.2))
            guard animated else { node.position = place; node.isHidden = !wanted; continue }
            node.isHidden = false
            let move = SCNAction.move(to: place, duration: 0.3)
            move.timingMode = .easeOut
            node.opacity = wanted && node.opacity < 1 ? 0 : node.opacity
            node.runAction(.sequence([.wait(duration: delay + (gold ? 0.6 : 0.05)), .group([move, wanted ? .fadeIn(duration: 0.15) : .fadeOut(duration: 0.15)])]))
        }
    }

    // MARK: Camera

    private func frameCamera(animated: Bool) {
        guard bounds.width > 1, bounds.height > 1, let load else { return }
        let aspect = Float(bounds.width / bounds.height)
        let half = tan(Float(24) * .pi / 360)
        // `span` is what must fit, in decimetres; distance follows from it and the shape of the view.
        func distance(_ width: Float, _ height: Float) -> Float { max(height / 2 / half, width / 2 / half / aspect) }

        var target = SCNVector3(0, 0, StageParts.seat + 0.6), offset: SCNVector3
        switch (load, framing) {
        case (.bar, .hero), (.bar, .aside):
            target = SCNVector3(0.42, 0.02, StageParts.seat + 0.4)
            offset = direction(yaw: -0.62, pitch: 0.2, distance(5.7, 5.7))
        case (_, .face) where turns:
            offset = direction(yaw: -0.10, pitch: 0.05, distance(5.1, 5.1))
        case (.dumbbell, _):
            offset = direction(yaw: -0.72, pitch: 0.26, distance(8.6, 6.6))
        case (.reps, _), (.time, _):
            offset = direction(yaw: -0.42, pitch: 0.12, distance(5.4, 5.0))
        case (.kettlebell, _):
            offset = direction(yaw: -0.4, pitch: 0.16, distance(5.4, 6.2))
        default:
            offset = direction(yaw: -0.5, pitch: 0.16, distance(5.6, 7.2))
        }
        if framing == .aside {
            // Further back, and down and to the left of the corner that holds the movement.
            let back: Float = isBar ? 1.12 : 1.3
            target.x += isBar ? 0.35 : 1.25
            target.y += isBar ? 0.4 : 0
            offset = SCNVector3(offset.x * back, offset.y * back, offset.z * back)
        }
        SCNTransaction.begin()
        SCNTransaction.animationDuration = animated ? 0.85 : 0
        SCNTransaction.animationTimingFunction = CAMediaTimingFunction(controlPoints: 0.3, 0.0, 0.1, 1)
        aim.position = target
        cameraNode.position = SCNVector3(target.x + offset.x, target.y + offset.y, target.z + offset.z)
        SCNTransaction.commit()
        placeShadows()
    }

    private func direction(yaw: Float, pitch: Float, _ d: Float) -> SCNVector3 {
        SCNVector3(sin(yaw) * cos(pitch) * d, sin(pitch) * d, cos(yaw) * cos(pitch) * d)
    }

    private func placeShadows() {
        guard let load else { return }
        var floor: Float = -2.27, width: CGFloat = 3.2, length: CGFloat = 2.2
        var visible = true
        switch load {
        case .bar:
            if let widest = racked.map({ Float(Plates.radius($0.kg)) * 10 }).max() {
                floor = -widest - 0.02
                width = CGFloat(widest) * 1.5
                length = CGFloat(racked.reduce(0) { $0 + Plates.thickness($1.kg) }) * 10 + 1.6
            } else { visible = false }
        case .dumbbell(let kg): floor = -Float(min(2.0, 0.78 * pow(kg, 1.0 / 3))) - 0.02; width = 3; length = 6
        case .kettlebell(let kg): floor = -Float(min(1.9, 0.62 * pow(kg, 1.0 / 3))) * 1.38; width = 4; length = 4
        case .stack: floor = -2.55; width = 5.4; length = 3
        case .reps, .time: floor = -2.12; length = 1.6
        }
        let deep = racked.reduce(Float(0)) { $0 + Float(Plates.thickness($1.kg)) * 5 }
        nearShadow.isHidden = !visible
        farShadow.isHidden = !visible || !isBar
        nearShadow.position = SCNVector3(0, floor, isBar ? StageParts.seat + deep : StageParts.seat + 0.6)
        farShadow.position = SCNVector3(0, floor, -(StageParts.seat + deep))
        for blob in [nearShadow, farShadow] { blob.scale = SCNVector3(Float(width), Float(length), 1) }
    }

    private static let softShadow: UIImage = {
        let s: CGFloat = 256
        return StageMaterial.canvas(CGSize(width: s, height: s)) { ctx in
            let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                               colors: [UIColor.black.cgColor, UIColor.black.withAlphaComponent(0.55).cgColor, UIColor.black.withAlphaComponent(0).cgColor] as CFArray,
                               locations: [0, 0.42, 1])!
            ctx.drawRadialGradient(g, startCenter: CGPoint(x: s / 2, y: s / 2), startRadius: 0,
                                           endCenter: CGPoint(x: s / 2, y: s / 2), endRadius: s / 2, options: [])
        }
    }()

    // MARK: Turning

    func rest(until: Date?, total: Int) {
        restTotal = Double(max(1, total))
        guard restUntil != until else { return }
        if restUntil == nil { resting = RestWheel() }
        restUntil = until
        if until == nil { wheel.angle = resting.angle.truncatingRemainder(dividingBy: 2 * .pi); wheel.velocity = 0 }
        finger = nil
        arrival = nil
        run()
    }

    private func warmUp() {
        warmUntil = CACurrentMediaTime() + 2.5
        run()
    }

    /// Ticks only while something turns.
    private func run() {
        guard clock == nil, window != nil else { return }
        lastTick = CACurrentMediaTime()
        let link = CADisplayLink(target: StageTick(self), selector: #selector(StageTick.tick))
        link.preferredFrameRateRange = CAFrameRateRange(minimum: 30, maximum: 60, preferred: 60)
        link.add(to: .main, forMode: .common)
        clock = link
    }

    fileprivate func tick() {
        let now = CACurrentMediaTime(), dt = now - lastTick
        lastTick = now
        if let restUntil, turns, !still {
            resting.advance(left: restUntil.timeIntervalSinceNow, total: restTotal, dt: dt)
            wheel.angle = resting.angle
        } else if let start = arrival, finger == nil {
            let t = min(1, (now - start) / 1.5)
            wheel.angle = -1.2 * pow(1 - t, 3)
            if t == 1 { arrival = nil }
        } else {
            arrival = nil
            // What swivels, rather than turns, drifts back to face you.
            wheel.step(dt, finger: finger ?? (turns ? nil : 0))
            if finger == nil, !turns, abs(wheel.angle) < 0.002, abs(wheel.velocity) < 0.01 { wheel.angle = 0; wheel.velocity = 0 }
            feel()
            if now >= warmUntil, finger == nil, wheel.isStill { stop() }
        }
        applyAngle()
        // Turning a node does not redraw a view that is otherwise still, so every tick asks for its frame.
        setNeedsDisplay()
    }

    private func applyAngle() {
        SCNTransaction.begin()
        SCNTransaction.disableActions = true
        spinner.eulerAngles = turns ? SCNVector3(0, 0, -Float(wheel.angle)) : SCNVector3Zero
        tool?.eulerAngles.y = turns ? 0 : Float(wheel.angle)
        SCNTransaction.commit()
    }

    /// A tap every 15 degrees, deeper for a heavier load.
    private func feel() {
        let now = Int((wheel.angle / (.pi / 12)).rounded(.down))
        guard now != notch else { return }
        notch = now
        Feedback.tactile(.loadDetent(load: min(1, (load?.mass ?? 0) / 160)))
    }

    private var centre: CGPoint {
        let p = projectPoint(SCNVector3(0, 0, StageParts.seat + 0.6))
        return CGPoint(x: CGFloat(p.x), y: CGFloat(p.y))
    }

    @objc private func turned(_ g: UIPanGestureRecognizer) {
        guard restUntil == nil else { return }
        let at = g.location(in: self), c = centre
        switch g.state {
        case .began:
            fingerStart = (turns ? Double(atan2(at.y - c.y, at.x - c.x)) : Double(at.x), wheel.angle)
            finger = wheel.angle
            run()
        case .changed:
            guard let current = finger else { return }
            if turns {
                // Follow the finger round the plate, across the ±π seam.
                var move = Double(atan2(at.y - c.y, at.x - c.x)) - fingerStart.touch - (current - fingerStart.angle)
                move = atan2(sin(move), cos(move))
                finger = current + move
            } else {
                finger = max(-0.7, min(0.7, fingerStart.angle + (Double(at.x) - fingerStart.touch) * 0.008))
            }
            run()
        default:
            finger = nil
            run()
        }
    }

    @objc private func tapped() { onTap?() }

    /// Vertical drags belong to the page.
    override func gestureRecognizerShouldBegin(_ g: UIGestureRecognizer) -> Bool {
        guard let pan = g as? UIPanGestureRecognizer else { return true }
        let v = pan.velocity(in: self)
        return restUntil == nil && abs(v.x) > abs(v.y)
    }
}

/// Breaks the display link's strong hold on the view.
private final class StageTick: NSObject {
    weak var view: ToolStageView?
    init(_ view: ToolStageView) { self.view = view }
    @objc func tick(_ link: CADisplayLink) {
        guard let view else { link.invalidate(); return }
        view.tick()
    }
}

extension Feedback {
    static func plate(_ kg: Double) {
        KitHaptics.shared.play(.plateLoad(kg: kg))
        // Lighter plates ring higher.
        KitSound.shared.play(file: "azm_plate", volume: Float(0.35 + 0.4 * min(1, kg / 25)), rate: Float(1.35 - 0.4 * min(1, kg / 25)))
    }

    static func goldPlate() {
        KitHaptics.shared.play(.celebration)
        KitSound.shared.play(file: "azm_gold", volume: 0.8)
    }
}

import SwiftUI
import UIKit

/// The world changes from the point you touched. The current screen is
/// frozen as a snapshot, the new skin, appearance or language is applied
/// underneath, and a growing circle cuts through the snapshot to reveal it.
/// A thin accent ring rides the edge of the circle: the horizon passing over.
enum UFThemeReveal {
    static func perform(from origin: CGPoint?, _ change: @escaping () -> Void) {
        guard !UIAccessibility.isReduceMotionEnabled,
              let window = keyWindow,
              let snapshot = window.snapshotView(afterScreenUpdates: false) else {
            withAnimation(.easeInOut(duration: 0.3)) { change() }
            return
        }

        snapshot.isUserInteractionEnabled = true
        window.addSubview(snapshot)
        change()

        let bounds = window.bounds
        let center = origin ?? CGPoint(x: bounds.midX, y: bounds.midY)
        let radius = hypot(max(center.x, bounds.width - center.x),
                           max(center.y, bounds.height - center.y)) + 24

        func holePath(_ r: CGFloat) -> CGPath {
            let path = UIBezierPath(rect: bounds)
            path.append(UIBezierPath(arcCenter: center, radius: r, startAngle: 0,
                                     endAngle: .pi * 2, clockwise: true))
            return path.cgPath
        }

        func ringPath(_ r: CGFloat) -> CGPath {
            UIBezierPath(arcCenter: center, radius: r, startAngle: 0,
                         endAngle: .pi * 2, clockwise: true).cgPath
        }

        let duration: CFTimeInterval = 0.72
        let timing = CAMediaTimingFunction(controlPoints: 0.6, 0.0, 0.2, 1.0)

        let mask = CAShapeLayer()
        mask.fillRule = .evenOdd
        mask.path = holePath(radius)
        snapshot.layer.mask = mask

        let ring = CAShapeLayer()
        ring.fillColor = UIColor.clear.cgColor
        ring.strokeColor = UIColor(ufHex: UF.world.palette.accentFill).cgColor
        ring.lineWidth = 2
        ring.path = ringPath(radius)
        ring.opacity = 0
        window.layer.addSublayer(ring)

        CATransaction.begin()
        CATransaction.setCompletionBlock {
            snapshot.removeFromSuperview()
            ring.removeFromSuperlayer()
        }

        let grow = CABasicAnimation(keyPath: "path")
        grow.fromValue = holePath(1)
        grow.toValue = holePath(radius)
        grow.duration = duration
        grow.timingFunction = timing
        mask.add(grow, forKey: "reveal")

        let ringGrow = CABasicAnimation(keyPath: "path")
        ringGrow.fromValue = ringPath(1)
        ringGrow.toValue = ringPath(radius)
        ringGrow.duration = duration
        ringGrow.timingFunction = timing
        ring.add(ringGrow, forKey: "ring")

        let ringFade = CAKeyframeAnimation(keyPath: "opacity")
        ringFade.values = [0, 1, 1, 0]
        ringFade.keyTimes = [0, 0.08, 0.6, 1]
        ringFade.duration = duration
        ring.add(ringFade, forKey: "fade")

        CATransaction.commit()
    }

    private static var keyWindow: UIWindow? {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
            .first { $0.isKeyWindow }
    }
}

/// Records a view's centre in window coordinates, so a reveal can start
/// from the control that triggered it.
struct UFGlobalCenter: ViewModifier {
    @Binding var point: CGPoint?

    func body(content: Content) -> some View {
        content.onGeometryChange(for: CGRect.self) { proxy in
            proxy.frame(in: .global)
        } action: { frame in
            point = CGPoint(x: frame.midX, y: frame.midY)
        }
    }
}

extension View {
    func ufGlobalCenter(_ point: Binding<CGPoint?>) -> some View {
        modifier(UFGlobalCenter(point: point))
    }
}

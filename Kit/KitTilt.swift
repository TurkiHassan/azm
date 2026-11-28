import Combine
import CoreMotion
import SwiftUI
import UIKit

/// Device tilt, normalised to −1…1 on each axis and measured relative to how
/// the phone is being held: the rest pose drifts slowly toward the current
/// pose, so the objects lean when you move and settle when you stop.
///
/// Reference-counted: sensors run only while at least one view is listening,
/// and never under Reduce Motion. Device motion needs no permission prompt.
final class Tilt: ObservableObject {
    static let shared = Tilt()

    @Published private(set) var x: Double = 0
    @Published private(set) var y: Double = 0

    private let manager = CMMotionManager()
    private var listeners = 0
    private var restX: Double?
    private var restY: Double = 0

    var isAvailable: Bool { manager.isDeviceMotionAvailable }

    func retain() {
        listeners += 1
        guard listeners == 1, manager.isDeviceMotionAvailable,
              !UIAccessibility.isReduceMotionEnabled else { return }
        manager.deviceMotionUpdateInterval = 1.0 / 45.0
        manager.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
            guard let self, let g = motion?.gravity else { return }
            if self.restX == nil {
                self.restX = g.x
                self.restY = g.y
            }
            // Slow drift of the rest pose: relative tilt, not absolute.
            self.restX = (self.restX ?? g.x) * 0.985 + g.x * 0.015
            self.restY = self.restY * 0.985 + g.y * 0.015
            let tx = max(-1, min(1, (g.x - (self.restX ?? 0)) * 3.2))
            let ty = max(-1, min(1, (g.y - self.restY) * 3.2))
            // Light low-pass so the light never jitters.
            self.x = self.x * 0.7 + tx * 0.3
            self.y = self.y * 0.7 + ty * 0.3
        }
    }

    func release() {
        listeners = max(0, listeners - 1)
        guard listeners == 0 else { return }
        manager.stopDeviceMotionUpdates()
        restX = nil
        x = 0
        y = 0
    }
}

/// Subscribes a SwiftUI view to device tilt for as long as it is on screen.
struct TiltReader<Content: View>: View {
    @ObservedObject private var tilt = Tilt.shared
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ViewBuilder var content: (_ x: Double, _ y: Double) -> Content

    var body: some View {
        content(reduceMotion ? 0 : tilt.x, reduceMotion ? 0 : tilt.y)
            .onAppear { Tilt.shared.retain() }
            .onDisappear { Tilt.shared.release() }
    }
}

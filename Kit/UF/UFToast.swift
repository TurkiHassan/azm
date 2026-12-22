import SwiftUI
import UIKit

struct UFToastItem: Identifiable, Equatable {
    let id = UUID()
    var message: String
    var symbol: String
    var tone: Tone = .success

    enum Tone { case success, neutral, alert }
}

/// The toast lives in its own pass-through window above every full-screen
/// flow, so a confirmation is never hidden behind the screen that caused it.
@MainActor
final class UFToastPresenter {
    static let shared = UFToastPresenter()
    private var window: UIWindow?

    func install() {
        guard window == nil,
              let scene = UIApplication.shared.connectedScenes
                .compactMap({ $0 as? UIWindowScene })
                .first(where: { $0.activationState == .foregroundActive || $0.activationState == .foregroundInactive })
        else { return }

        let host = UIHostingController(rootView: UFToastHost().environmentObject(UFToastCenter.shared))
        host.view.backgroundColor = .clear
        let window = UFPassthroughWindow(windowScene: scene)
        window.rootViewController = host
        window.windowLevel = .alert + 1
        window.backgroundColor = .clear
        window.isHidden = false
        self.window = window
    }
}

private final class UFPassthroughWindow: UIWindow {
    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? { nil }
}

private struct UFToastHost: View {
    @EnvironmentObject private var app: UFToastCenter

    var body: some View {
        VStack {
            if let toast = app.toast {
                UFToastView(item: toast)
                    .id(toast.id)
                    .transition(
                        .asymmetric(
                            insertion: .modifier(
                                active: UFIslandMorph(progress: 0),
                                identity: UFIslandMorph(progress: 1)
                            ),
                            removal: .modifier(
                                active: UFIslandMorph(progress: 0),
                                identity: UFIslandMorph(progress: 1)
                            )
                        )
                    )
            }
            Spacer()
        }
        .padding(.top, QA.top + 8)
        .frame(maxWidth: .infinity)
        .environment(\.layoutDirection, Lang.current.direction)
        .preferredColorScheme(QA.scheme ?? UF.world.scheme)
        .allowsHitTesting(false)
    }
}

/// Dynamic-Island grammar: the capsule grows out of a small pill at the top
/// edge, and its content arrives a beat after the shape.
private struct UFIslandMorph: ViewModifier {
    var progress: CGFloat

    func body(content: Content) -> some View {
        content
            .scaleEffect(x: 0.42 + 0.58 * progress, y: 0.6 + 0.4 * progress, anchor: .top)
            .offset(y: -14 * (1 - progress))
            .blur(radius: 10 * (1 - progress))
            .opacity(Double(progress))
    }
}

private struct UFToastView: View {
    var item: UFToastItem

    @State private var bounce = 0

    private var tint: Color {
        switch item.tone {
        case .success: return UF.accentFill
        case .neutral: return UF.cinemaInk.opacity(0.85)
        case .alert: return UF.alert
        }
    }

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: item.symbol)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(item.tone == .success ? UF.accentInk : UF.cinema)
                .frame(width: 26, height: 26)
                .background(Circle().fill(tint))
                .symbolEffect(.bounce.up, value: bounce)

            Text(item.message)
                .font(UFFont.body(14, .semibold))
                .foregroundStyle(UF.cinemaInk)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .padding(.leading, 7)
        .padding(.trailing, 18)
        .frame(height: 40)
        .background(
            Capsule()
                .fill(UF.cinema)
                .overlay(Capsule().stroke(.white.opacity(0.09), lineWidth: 0.75))
                .shadow(color: .black.opacity(0.32), radius: 18, y: 10)
        )
        .environment(\.layoutDirection, AppLanguage.current.layoutDirection)
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.22) { bounce += 1 }
        }
        .accessibilityElement(children: .combine)
    }
}

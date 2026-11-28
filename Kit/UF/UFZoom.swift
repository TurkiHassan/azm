import SwiftUI

/// The namespace that ties a thumbnail on a page to the full-screen flow it
/// opens. iOS 18's zoom transition grows the tapped frame into the new screen
/// and shrinks it back on dismiss, including the interactive pull-down.
private struct UFZoomNamespaceKey: EnvironmentKey {
    static let defaultValue: Namespace.ID? = nil
}

extension EnvironmentValues {
    var ufZoom: Namespace.ID? {
        get { self[UFZoomNamespaceKey.self] }
        set { self[UFZoomNamespaceKey.self] = newValue }
    }
}

private struct UFZoomSource: ViewModifier {
    var id: String
    var corner: CGFloat

    @Environment(\.ufZoom) private var namespace

    func body(content: Content) -> some View {
        if let namespace {
            content.matchedTransitionSource(id: id, in: namespace) { source in
                source.clipShape(RoundedRectangle(cornerRadius: corner, style: .continuous))
            }
        } else {
            content
        }
    }
}

extension View {
    /// Marks this view as the origin of a zoom into a flow.
    func ufZoomSource(_ id: String, corner: CGFloat = 10) -> some View {
        modifier(UFZoomSource(id: id, corner: corner))
    }

    /// Applies the zoom transition when the flow was opened from a source.
    @ViewBuilder
    func ufZoomDestination(_ id: String?, in namespace: Namespace.ID) -> some View {
        if let id {
            navigationTransition(.zoom(sourceID: id, in: namespace))
        } else {
            self
        }
    }
}

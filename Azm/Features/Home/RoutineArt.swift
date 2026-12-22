import SwiftUI

/// Routine photography. Card images are shot with the athlete on the right; in Arabic the photo
/// is mirrored so the athlete stays on the reading-end side and the text gets the open space.
/// Each photo is cropped around its athlete (`ArtFocus`), not its centre, so a square thumbnail
/// keeps his head and body in frame instead of an empty wall or half a torso.
struct RoutineArt: View {
    var name: String
    var mirrorsInRTL = true
    @Environment(\.layoutDirection) private var direction

    var body: some View {
        GeometryReader { geo in
            Group {
                if let img = Pictures.ui(name) {
                    let focus = ArtFocus.of(name)
                    let box = geo.size
                    // Fill the frame, then zoom more the narrower the frame is against the photo,
                    // so a square crop of a wide pose still reads as a person, not a strip.
                    let fill = max(box.width / img.size.width, box.height / img.size.height)
                    // 0 for a frame as wide as the photo (the home card), 1 for a square thumbnail.
                    let ratio = (box.height / max(1, box.width)) / (img.size.height / img.size.width)
                    let squareness = min(1, max(0, (ratio - 1) / 0.3))
                    let scale = fill * (1 + (focus.zoom - 1) * squareness)
                    let size = CGSize(width: img.size.width * scale, height: img.size.height * scale)
                    let x = min(0, max(box.width - size.width, box.width / 2 - focus.point.x * size.width))
                    let y = min(0, max(box.height - size.height, box.height / 2 - focus.point.y * size.height))
                    Image(uiImage: img)
                        .resizable()
                        .frame(width: size.width, height: size.height)
                        .offset(x: x, y: y)
                        .frame(width: box.width, height: box.height, alignment: .topLeading)
                } else {
                    Rectangle().fill(AzmColor.coralSoft)
                }
            }
            // The crop is measured from the photo's own left edge; mirroring for Arabic is the
            // flip below, so the frame itself must not be laid out right to left.
            .environment(\.layoutDirection, .leftToRight)
            .scaleEffect(x: mirrorsInRTL && direction == .rightToLeft && name.hasPrefix("card-") ? -1 : 1, y: 1)
            .clipped()
        }
        .accessibilityHidden(true)
    }
}

/// Where the athlete is in each photo (unit coordinates of the original, before any mirroring),
/// and how much a near-square crop may zoom in on him. Measured from the images themselves.
enum ArtFocus {
    struct Point { let point: UnitPoint; let zoom: CGFloat }

    static func of(_ name: String) -> Point {
        switch name {
        case "card-push": Point(point: UnitPoint(x: 0.74, y: 0.58), zoom: 1.35)
        case "card-pull": Point(point: UnitPoint(x: 0.71, y: 0.42), zoom: 1.0)
        case "card-legs": Point(point: UnitPoint(x: 0.69, y: 0.48), zoom: 1.0)
        case "card-core": Point(point: UnitPoint(x: 0.76, y: 0.6), zoom: 1.35)
        case "card-hiit": Point(point: UnitPoint(x: 0.7, y: 0.45), zoom: 1.0)
        case "card-home": Point(point: UnitPoint(x: 0.72, y: 0.5), zoom: 1.0)
        case "card-strength": Point(point: UnitPoint(x: 0.76, y: 0.45), zoom: 1.0)
        default: Point(point: .center, zoom: 1)
        }
    }
}

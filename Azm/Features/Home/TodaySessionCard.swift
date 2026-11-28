import SwiftUI

/// The next training action, based on the scheduled day or the current session.
struct TodaySessionCard: View {
    @Environment(AzmStore.self) private var store
    @Environment(Router.self) private var router
    @Environment(\.layoutDirection) private var direction
    @ScaledMetric(relativeTo: .title) private var heroHeight = 206.0

    var body: some View {
        if let session = store.session, let routine = store.routine(session.routineID) {
            card(routine, caption: T("تمرين جارٍ", "Workout in progress"),
                 actionTitle: T("استأنف التمرين", "Resume workout"), isResume: true)
        } else if let routine = store.todayRoutine, !store.trainedToday {
            card(routine, caption: T("تمرين اليوم", "Today’s workout"),
                 actionTitle: T("عرض تمرين اليوم", "View today’s workout"))
        } else if let next = store.nextRoutine {
            card(next.routine,
                 caption: T("التمرين القادم · \(Fmt.weekdayName(next.weekday))", "Up next · \(Fmt.weekdayName(next.weekday))"),
                 actionTitle: T("عرض التمرين", "View workout"))
        } else {
            Button {
                router.tab = .workouts
            } label: {
                Label(T("اختر تمرينًا", "Find a workout"), systemImage: "dumbbell")
            }
            .buttonStyle(.azm)
        }
    }

    private func card(_ routine: Routine, caption: String, actionTitle: String, isResume: Bool = false) -> some View {
        Button {
            if isResume {
                Feedback.play(.open)
                router.showSession = true
            } else {
                router.zoomSource = "routine-\(routine.id)"
                router.open(.routine(routine.id))
            }
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                Text(caption)
                    .font(AzmFont.body(13, .semibold))
                    .foregroundStyle(Color(hex: 0xB6F0DA))
                Text(routine.title)
                    .font(AzmFont.display(29, .bold))
                    .foregroundStyle(.white)
                    .fixedSize(horizontal: false, vertical: true)
                Text(T("نحو \(routine.minutes) د · \(routine.slots.count) حركات",
                       "About \(routine.minutes) min · \(routine.slots.count) exercises"))
                    .font(AzmFont.body(13, .medium))
                    .foregroundStyle(.white.opacity(0.85))
                    .fixedSize(horizontal: false, vertical: true)
                Label(actionTitle, systemImage: isResume ? "play.fill" : "arrow.forward")
                    .font(AzmFont.body(14, .bold))
                    .foregroundStyle(Color(hex: 0x10362B))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 6)
                    .frame(minHeight: AzmMetric.touchTarget)
                    .background(.white, in: Capsule())
                    .padding(.top, 5)
            }
            .multilineTextAlignment(.leading)
            .padding(20)
            .frame(maxWidth: .infinity, minHeight: heroHeight, alignment: .bottomLeading)
            .background {
                let shade = Color(hex: 0x102820)
                ZStack {
                    shade
                    RoutineArt(name: routine.image)
                    LinearGradient(stops: [
                        .init(color: shade.opacity(0.97), location: 0),
                        .init(color: shade.opacity(0.88), location: 0.43),
                        .init(color: shade.opacity(0.25), location: 1),
                    ], startPoint: direction == .rightToLeft ? .trailing : .leading,
                    endPoint: direction == .rightToLeft ? .leading : .trailing)
                    LinearGradient(colors: [.clear, shade.opacity(0.55)], startPoint: .center, endPoint: .bottom)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .ufZoomSource("routine-\(routine.id)", corner: 24)
        }
        .buttonStyle(UFPressStyle(scale: 0.98))
        .accessibilityElement(children: .combine)
    }
}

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
                    let ratio = (box.height / box.width) / (img.size.height / img.size.width)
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

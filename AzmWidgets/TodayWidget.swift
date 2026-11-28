import SwiftUI
import WidgetKit

struct TodayEntry: TimelineEntry {
    let date: Date
    let s: WidgetSnapshot
}

struct TodayProvider: TimelineProvider {
    func placeholder(in context: Context) -> TodayEntry { TodayEntry(date: .now, s: .preview) }

    func getSnapshot(in context: Context, completion: @escaping (TodayEntry) -> Void) {
        let s = context.isPreview ? .preview : (WidgetSnapshot.load()?.rolled(to: .now) ?? .empty)
        completion(TodayEntry(date: .now, s: s))
    }

    /// The illustrative numbers are for the gallery only; on the Home Screen, before the app has
    /// written anything, the widget shows an empty day instead of made-up progress.
    func getTimeline(in context: Context, completion: @escaping (Timeline<TodayEntry>) -> Void) {
        guard let saved = WidgetSnapshot.load() else {
            completion(Timeline(entries: [TodayEntry(date: .now, s: .empty)], policy: .never))
            return
        }
        // Today as written by the app (rolled forward if it was written on an earlier day), then
        // a second entry at midnight that already shows the new day, so yesterday never lingers.
        let cal = Calendar.current
        let midnight = cal.startOfDay(for: .now.addingTimeInterval(86_400))
        let entries = [TodayEntry(date: .now, s: saved.rolled(to: .now)),
                       TodayEntry(date: midnight, s: saved.rolled(to: midnight))]
        completion(Timeline(entries: entries, policy: .after(midnight.addingTimeInterval(300))))
    }
}

struct TodayWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "AzmToday", provider: TodayProvider()) { entry in
            TodayWidgetView(s: entry.s)
        }
        .configurationDisplayName("عزم · اليوم")
        .description("تمرين اليوم وتقدّمك وأسبوعك.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryCircular, .accessoryRectangular, .accessoryInline])
        .contentMarginsDisabled()
    }
}

struct TodayWidgetView: View {
    var s: WidgetSnapshot
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        content
            .environment(\.layoutDirection, s.arabic ? .rightToLeft : .leftToRight)
            .widgetURL(URL(string: "azm://today"))
            .containerBackground(for: .widget) {
                if family.isAccessory { Color.clear } else { WS.wash(scheme) }
            }
    }

    @ViewBuilder private var content: some View {
        switch family {
        case .systemSmall: small
        case .systemMedium: medium
        case .systemLarge: large
        case .accessoryCircular: circular
        case .accessoryRectangular: rectangular
        case .accessoryInline: inline
        default: small
        }
    }

    // MARK: Home Screen

    private var small: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .top) {
                WRing(progress: s.progress, line: 6).frame(width: 50, height: 50)
                Spacer()
                if s.streak > 0 {
                    Label { Text(verbatim: "\(s.streak)").font(WS.number(12)) } icon: { Image(systemName: "flame.fill") }
                        .foregroundStyle(WS.coral)
                        .labelStyle(.titleAndIcon)
                }
            }
            Spacer(minLength: 0)
            dayBlock(compact: true)
        }
        .padding(14)
    }

    private var medium: some View {
        HStack(spacing: 0) {
            photo
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .clipped()
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 10) {
                    WRing(progress: s.progress, line: 6).frame(width: 46, height: 46)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(verbatim: num(s.steps)).font(WS.number(14)).foregroundStyle(WS.ink)
                        Text(s.t("خطوة", "steps")).font(WS.body(10, ar: s.arabic)).foregroundStyle(WS.muted)
                    }
                }
                WWeek(s: s, height: 26)
                HStack(spacing: 4) {
                    Text(verbatim: "\(s.sessions)/\(s.planDays)").font(WS.number(11)).foregroundStyle(WS.ink)
                    Text(s.t("حصص", "sessions")).font(WS.body(10, ar: s.arabic)).foregroundStyle(WS.muted)
                    if s.streak > 0 {
                        Spacer(minLength: 2)
                        Image(systemName: "flame.fill").font(.system(size: 10)).foregroundStyle(WS.coral)
                        Text(verbatim: "\(s.streak)").font(WS.number(11)).foregroundStyle(WS.ink)
                    }
                }
            }
            .padding(12)
            .frame(width: 150)
        }
    }

    private var large: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                WRing(progress: s.progress, line: 7).frame(width: 60, height: 60)
                VStack(alignment: .leading, spacing: 2) {
                    Text(s.t("أهلًا، \(s.name)", "Hi, \(s.name)")).font(WS.display(18, ar: s.arabic)).foregroundStyle(WS.ink).lineLimit(1)
                    HStack(spacing: 10) {
                        stat("figure.walk", num(s.steps))
                        stat("flame", "\(s.kcal)")
                        stat("timer", "\(s.minutes)")
                    }
                }
                Spacer(minLength: 0)
            }
            ZStack(alignment: .bottomLeading) {
                photo
                LinearGradient(colors: [.clear, .black.opacity(0.55)], startPoint: .center, endPoint: .bottom)
                VStack(alignment: .leading, spacing: 3) {
                    Text(caption).font(WS.body(11, ar: s.arabic, bold: true)).foregroundStyle(.white.opacity(0.9))
                    Text((s.today ?? s.next)?.title ?? "").font(WS.display(20, ar: s.arabic)).foregroundStyle(.white).lineLimit(1)
                    if let d = s.today ?? s.next, !d.firstMoves.isEmpty {
                        Text(d.firstMoves.joined(separator: " · ")).font(WS.body(11, ar: s.arabic)).foregroundStyle(.white.opacity(0.85)).lineLimit(1)
                    }
                }
                .padding(12)
            }
            .frame(maxHeight: .infinity)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            WWeek(s: s, height: 30)
            if let r = s.lastRecord {
                HStack(spacing: 6) {
                    Image(systemName: "trophy.fill").font(.system(size: 11)).foregroundStyle(WS.amber)
                    Text(r.exercise).font(WS.body(11, ar: s.arabic)).foregroundStyle(WS.ink).lineLimit(1)
                    Spacer(minLength: 4)
                    Text(verbatim: kg(r.kg) + " " + s.t("كجم", "kg")).font(WS.number(11)).foregroundStyle(WS.ink)
                }
            }
        }
        .padding(16)
    }

    // MARK: Lock Screen

    private var circular: some View {
        Gauge(value: min(1, s.progress)) {
            Image(systemName: "dumbbell.fill")
        } currentValueLabel: {
            Text(verbatim: "\(Int((s.progress * 100).rounded()))")
        }
        .gaugeStyle(.accessoryCircularCapacity)
        .widgetAccentable()
    }

    private var rectangular: some View {
        VStack(alignment: .leading, spacing: 1) {
            HStack(spacing: 4) {
                Image(systemName: s.today == nil || s.trainedToday ? "moon.zzz.fill" : "dumbbell.fill").font(.system(size: 11))
                Text(caption).font(WS.body(11, ar: s.arabic, bold: true)).lineLimit(1)
            }
            .widgetAccentable()
            Text((s.today ?? s.next)?.title ?? "").font(WS.display(15, ar: s.arabic)).lineLimit(1)
            if let d = s.today ?? s.next {
                Text(verbatim: "\(d.moves) " + s.t("تمارين", "moves") + " · \(d.minutes) " + s.t("د", "min"))
                    .font(WS.body(11, ar: s.arabic)).lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder private var inline: some View {
        if let d = s.today, !s.trainedToday {
            Text(s.t("اليوم: \(d.title)", "Today: \(d.title)"))
        } else {
            Text(s.t("راحة · التالي \(s.nextWeekday)", "Rest · next \(s.nextWeekday)"))
        }
    }

    // MARK: Parts

    private var caption: String {
        if s.today != nil && !s.trainedToday { return s.t("تمرين اليوم", "Today") }
        if s.trainedToday { return s.t("أنجزت اليوم · التالي \(s.nextWeekday)", "Done · next \(s.nextWeekday)") }
        return s.t("راحة · التالي \(s.nextWeekday)", "Rest · next \(s.nextWeekday)")
    }

    private func dayBlock(compact: Bool) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(caption).font(WS.body(10, ar: s.arabic, bold: true)).foregroundStyle(WS.tealDeep).lineLimit(1)
            Text((s.today ?? s.next)?.title ?? "").font(WS.display(compact ? 17 : 20, ar: s.arabic)).foregroundStyle(WS.ink)
                .lineLimit(2).minimumScaleFactor(0.8)
            if let d = s.today ?? s.next {
                Text(verbatim: "\(d.moves) " + s.t("تمارين", "moves") + " · \(d.minutes) " + s.t("د", "min"))
                    .font(WS.body(10, ar: s.arabic)).foregroundStyle(WS.muted)
            }
        }
    }

    private var photo: some View {
        ZStack(alignment: .bottomLeading) {
            if let name = (s.today ?? s.next)?.image, let img = UIImage(named: name + ".jpg") {
                Image(uiImage: img).resizable().scaledToFill()
                    .scaleEffect(x: s.arabic ? -1 : 1, y: 1)
            } else {
                WS.coral.opacity(0.25)
            }
            if family == .systemMedium {
                LinearGradient(colors: [.clear, .black.opacity(0.5)], startPoint: .center, endPoint: .bottom)
                VStack(alignment: .leading, spacing: 2) {
                    Text(caption).font(WS.body(10, ar: s.arabic, bold: true)).foregroundStyle(.white.opacity(0.9)).lineLimit(1)
                    Text((s.today ?? s.next)?.title ?? "").font(WS.display(18, ar: s.arabic)).foregroundStyle(.white).lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                .padding(12)
            }
        }
    }

    private func stat(_ symbol: String, _ value: String) -> some View {
        HStack(spacing: 3) {
            Image(systemName: symbol).font(.system(size: 10, weight: .semibold)).foregroundStyle(WS.muted)
            Text(verbatim: value).font(WS.number(12)).foregroundStyle(WS.ink)
        }
    }
}

func num(_ v: Int) -> String {
    let f = NumberFormatter(); f.locale = Locale(identifier: "en_US"); f.numberStyle = .decimal
    return f.string(from: NSNumber(value: v)) ?? "\(v)"
}

func kg(_ v: Double) -> String {
    v.truncatingRemainder(dividingBy: 1) == 0 ? String(format: "%.0f", v) : String(format: "%.1f", v)
}

extension WidgetFamily {
    var isAccessory: Bool { [.accessoryCircular, .accessoryRectangular, .accessoryInline].contains(self) }
}

#Preview(as: .systemMedium) { TodayWidget() } timeline: { TodayEntry(date: .now, s: .preview) }

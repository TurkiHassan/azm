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
            // A widget cannot grow with its text, and the number must stay clear of the plate.
            .dynamicTypeSize(...DynamicTypeSize.large)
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
        ZStack(alignment: .bottomLeading) {
            stage.padding(.bottom, 52)
            VStack(alignment: .leading, spacing: 0) {
                AzmMark(size: 18).foregroundStyle(WS.ink)
                Spacer(minLength: 0)
                amount(34)
                Text(s.lead?.title ?? caption).font(WS.display(14, ar: s.arabic)).foregroundStyle(WS.ink)
                    .lineLimit(1).minimumScaleFactor(0.8)
                HStack(spacing: 4) {
                    Text(caption).font(WS.body(10, ar: s.arabic, bold: true)).foregroundStyle(WS.accent(scheme))
                        .lineLimit(1).minimumScaleFactor(0.8)
                    Spacer(minLength: 2)
                    streak
                }
            }
            .padding(14)
        }
    }

    private var medium: some View {
        let way: LayoutDirection = s.arabic ? .rightToLeft : .leftToRight
        return HStack(spacing: 0) {
            ZStack(alignment: .bottomLeading) {
                stage.padding(.bottom, 44)
                VStack(alignment: .leading, spacing: 0) {
                    AzmMark(size: 18).foregroundStyle(WS.ink)
                    Spacer(minLength: 0)
                    amount(34)
                    Text(s.lead?.title ?? caption).font(WS.display(15, ar: s.arabic)).foregroundStyle(WS.ink)
                        .lineLimit(1).minimumScaleFactor(0.8)
                    Text(caption).font(WS.body(10, ar: s.arabic, bold: true)).foregroundStyle(WS.accent(scheme)).lineLimit(1)
                }
                .padding(14)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .clipped()
            .environment(\.layoutDirection, way)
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
                    Spacer(minLength: 2)
                    streak
                }
            }
            .padding(12)
            .frame(width: 150)
            .environment(\.layoutDirection, way)
        }
        .environment(\.layoutDirection, .leftToRight)
    }

    private var large: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                WRing(progress: s.progress, line: 7).frame(width: 60, height: 60)
                VStack(alignment: .leading, spacing: 2) {
                    Text(s.name.isEmpty ? s.t("أهلًا بك", "Welcome") : s.t("أهلًا، \(s.name)", "Hi, \(s.name)")).font(WS.display(18, ar: s.arabic)).foregroundStyle(WS.ink).lineLimit(1)
                    HStack(spacing: 10) {
                        stat("figure.walk", num(s.steps))
                        stat("flame", "\(s.kcal)")
                        stat("timer", "\(s.minutes)")
                    }
                }
                Spacer(minLength: 0)
                AzmMark(size: 22).foregroundStyle(WS.ink)
            }
            // The bar comes in from the left edge and the words sit to its right, in both languages.
            ZStack(alignment: .bottomTrailing) {
                stage
                VStack(alignment: s.arabic ? .leading : .trailing, spacing: 0) {
                    Text(caption).font(WS.body(11, ar: s.arabic, bold: true)).foregroundStyle(WS.accent(scheme))
                    amount(46)
                    Text(s.lead?.title ?? "").font(WS.display(18, ar: s.arabic)).foregroundStyle(WS.ink).lineLimit(1)
                    if let lift = s.lead?.lift {
                        Text(lift).font(WS.body(11, ar: s.arabic)).foregroundStyle(WS.muted).lineLimit(1)
                    }
                }
                .environment(\.layoutDirection, s.arabic ? .rightToLeft : .leftToRight)
                .padding(.trailing, 16)
            }
            .environment(\.layoutDirection, .leftToRight)
            .frame(maxHeight: .infinity)
            .padding(.horizontal, -16)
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
            AzmMark(size: 12)
        } currentValueLabel: {
            Text(verbatim: "\(Int((s.progress * 100).rounded()))")
        }
        .gaugeStyle(.accessoryCircularCapacity)
        .widgetAccentable()
    }

    private var rectangular: some View {
        VStack(alignment: .leading, spacing: 1) {
            HStack(spacing: 4) {
                AzmMark(size: 13)
                Text(caption).font(WS.body(11, ar: s.arabic, bold: true)).lineLimit(1)
            }
            .widgetAccentable()
            Text(s.lead?.title ?? "").font(WS.display(15, ar: s.arabic)).lineLimit(1)
            if let d = s.lead {
                Text(verbatim: [d.amount.map { $0 + " " + (d.unit ?? "") }, "\(d.minutes) " + s.t("د", "min")].compactMap { $0 }.joined(separator: " · "))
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

    /// The day's bar. Until the app has drawn it, the workout's photo stands in.
    @ViewBuilder private var stage: some View {
        if let art = ToolArt.image(s.lead?.art, dark: scheme == .dark) {
            // The object is physical: it is not mirrored in Arabic, and it always comes in from the widget's left edge.
            Image(uiImage: art).resizable().scaledToFit()
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                .environment(\.layoutDirection, .leftToRight)
                .accessibilityHidden(true)
        } else if let name = s.lead?.image, let photo = UIImage(named: name + ".jpg") {
            Image(uiImage: photo).resizable().scaledToFill()
                .frame(minWidth: 0, maxWidth: .infinity, minHeight: 0, maxHeight: .infinity)
                .mask(LinearGradient(colors: [.black, .black, .clear], startPoint: .top, endPoint: .bottom))
                .accessibilityHidden(true)
        }
    }

    @ViewBuilder private func amount(_ size: CGFloat) -> some View {
        if let day = s.lead, let value = day.amount {
            HStack(alignment: .lastTextBaseline, spacing: 3) {
                Text(verbatim: value).font(WS.number(size)).foregroundStyle(WS.ink)
                Text(day.unit ?? "").font(WS.body(size * 0.36, ar: s.arabic, bold: true)).foregroundStyle(WS.muted)
            }
            .lineLimit(1).minimumScaleFactor(0.7)
        }
    }

    @ViewBuilder private var streak: some View {
        if s.streak > 0 {
            HStack(spacing: 3) {
                Image(systemName: "flame.fill").font(.system(size: 10)).foregroundStyle(WS.coral)
                Text(verbatim: "\(s.streak)").font(WS.number(11)).foregroundStyle(WS.ink)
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

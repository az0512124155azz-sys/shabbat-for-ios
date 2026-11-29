import WidgetKit
import SwiftUI
import AppIntents

// MARK: - Language

private func widgetLanguage() -> String {
    let shared = UserDefaults(suiteName: ShabbatCore.appGroup)
    shared?.synchronize()
    if let language = shared?.string(forKey: "language"),
       ["he", "en", "fr"].contains(language) {
        return language
    }
    return ShabbatCore.language
}
private var widgetDirection: LayoutDirection { widgetLanguage() == "he" ? .rightToLeft : .leftToRight }

private let WSTR_HE: [String: String] = [
    "shabbat.title": "שבת",
    "shabbat.candle": "כניסה",
    "shabbat.havdalah": "יציאה",
    "shabbat.config_name": "זמני שבת וחג",
    "shabbat.config_desc": "כניסה ויציאה של שבת או החג הקרובים",
    "netz.title": "הנץ החמה",
    "netz.config_name": "הנץ החמה",
    "netz.config_desc": "זמן הנץ החמה היום",
    "tzeit.title": "צאת הכוכבים",
    "tzeit.config_name": "צאת הכוכבים",
    "tzeit.config_desc": "זמן צאת הכוכבים היום",
    "sun.title": "זמני היום",
    "sun.sunrise": "הנץ החמה",
    "sun.nightfall": "צאת הכוכבים",
    "sun.config_name": "הנץ וצאת הכוכבים",
    "sun.config_desc": "הנץ החמה וצאת הכוכבים",
    "parasha.title": "פרשת השבוע",
    "parasha.placeholder": "—",
    "parasha.format": "פרשת %@",
    "parasha.config_name": "פרשת השבוע",
    "parasha.config_desc": "פרשת השבוע הקרובה",
    "tefillin.title": "הנחת תפילין",
    "tefillin.on": "הנחתי היום",
    "tefillin.off": "עדיין לא הנחתי",
    "tefillin.tap": "לחץ לסימון",
    "tefillin.config_name": "הנחת תפילין",
    "tefillin.config_desc": "מעקב הנחת תפילין יומי",
    "hanukkah.config_name": "חנוכה",
    "hanukkah.config_desc": "החנוכייה וזמן ההדלקה",
    "combo.config_name": "כל הזמנים",
    "combo.config_desc": "שבת וחג, הנץ וצאת הכוכבים"
]

private let WSTR_EN: [String: String] = [
    "shabbat.title": "Shabbat",
    "shabbat.candle": "Entry",
    "shabbat.havdalah": "Exit",
    "shabbat.config_name": "Shabbat & Holiday Times",
    "shabbat.config_desc": "Upcoming Shabbat or holiday entry and exit",
    "netz.title": "Sunrise",
    "netz.config_name": "Sunrise",
    "netz.config_desc": "Today's sunrise time",
    "tzeit.title": "Nightfall",
    "tzeit.config_name": "Nightfall",
    "tzeit.config_desc": "Today's nightfall time",
    "sun.title": "Today's Times",
    "sun.sunrise": "Sunrise",
    "sun.nightfall": "Nightfall",
    "sun.config_name": "Sun Times",
    "sun.config_desc": "Sunrise and nightfall",
    "parasha.title": "Weekly Parasha",
    "parasha.placeholder": "—",
    "parasha.format": "Parasha %@",
    "parasha.config_name": "Weekly Parasha",
    "parasha.config_desc": "Upcoming weekly Torah portion",
    "tefillin.title": "Tefillin",
    "tefillin.on": "Done today",
    "tefillin.off": "Not done yet",
    "tefillin.tap": "Tap to mark",
    "tefillin.config_name": "Tefillin",
    "tefillin.config_desc": "Daily tefillin tracking",
    "hanukkah.config_name": "Hanukkah",
    "hanukkah.config_desc": "Menorah and candle-lighting times",
    "combo.config_name": "All Times",
    "combo.config_desc": "Shabbat, holidays, sunrise and nightfall"
]

private let WSTR_FR: [String: String] = [
    "shabbat.title": "Chabbat",
    "shabbat.candle": "Entrée",
    "shabbat.havdalah": "Sortie",
    "shabbat.config_name": "Horaires Chabbat & fêtes",
    "shabbat.config_desc": "Entrée et sortie du prochain Chabbat ou fête",
    "netz.title": "Lever du soleil",
    "netz.config_name": "Lever du soleil",
    "netz.config_desc": "Heure du lever du soleil aujourd’hui",
    "tzeit.title": "Tombée de la nuit",
    "tzeit.config_name": "Tombée de la nuit",
    "tzeit.config_desc": "Heure de la tombée de la nuit aujourd’hui",
    "sun.title": "Horaires du jour",
    "sun.sunrise": "Lever",
    "sun.nightfall": "Nuit",
    "sun.config_name": "Horaires solaires",
    "sun.config_desc": "Lever du soleil et tombée de la nuit",
    "parasha.title": "Paracha de la semaine",
    "parasha.placeholder": "—",
    "parasha.format": "Paracha %@",
    "parasha.config_name": "Paracha",
    "parasha.config_desc": "Paracha de la semaine",
    "tefillin.title": "Téfilines",
    "tefillin.on": "Mis aujourd’hui",
    "tefillin.off": "Pas encore",
    "tefillin.tap": "Touchez pour marquer",
    "tefillin.config_name": "Téfilines",
    "tefillin.config_desc": "Suivi quotidien des téfilines",
    "hanukkah.config_name": "Hanoucca",
    "hanukkah.config_desc": "Hanoukkia et horaires d’allumage",
    "combo.config_name": "Tous les horaires",
    "combo.config_desc": "Chabbat, fêtes, lever du soleil et nuit"
]

private func wl(_ key: String) -> String {
    let table = widgetLanguage() == "fr" ? WSTR_FR : (widgetLanguage() == "en" ? WSTR_EN : WSTR_HE)
    return table[key] ?? WSTR_HE[key] ?? key
}

// MARK: - Shared timeline

struct ShabEntry: TimelineEntry {
    let date: Date
    let festive: Bool
}

struct ShabProvider: TimelineProvider {
    private func entry(at date: Date) -> ShabEntry {
        ShabEntry(date: date, festive: ShabbatCore.hanukkahDay(at: date) != nil)
    }

    func placeholder(in context: Context) -> ShabEntry { ShabEntry(date: Date(), festive: false) }

    func getSnapshot(in context: Context, completion: @escaping (ShabEntry) -> Void) {
        completion(entry(at: Date()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<ShabEntry>) -> Void) {
        let now = Date()
        let days = ShabbatCore.hanukkahSeasons(around: now, count: 1).first ?? []
        var timeline = [entry(at: now)]
        if let start = days.first?.start, start > now {
            timeline.append(ShabEntry(date: start, festive: true))
        }
        if let end = days.last?.end, end > now {
            // The theme explicitly switches back at the selected city's
            // midnight, while the original widget's data and layout stay put.
            timeline.append(ShabEntry(date: end, festive: false))
        }
        completion(Timeline(entries: timeline, policy: .after(now.addingTimeInterval(30 * 60))))
    }
}

// MARK: - Shared visual system

private let widgetNavy = Color(red: 0.035, green: 0.055, blue: 0.105)
private let widgetNavy2 = Color(red: 0.07, green: 0.09, blue: 0.18)
private let gold = Color(red: 0.96, green: 0.65, blue: 0.14)
private let purple = Color(red: 0.70, green: 0.62, blue: 0.98)
private let muted = Color.white.opacity(0.58)
private let faint = Color.white.opacity(0.12)
private let holidayNavy = Color(red: 0.016, green: 0.027, blue: 0.062)
private let holidayNavy2 = Color(red: 0.07, green: 0.09, blue: 0.16)
private let holidayGold = Color(red: 1, green: 0.82, blue: 0.53)
private let holidayCopper = Color(red: 0.78, green: 0.50, blue: 0.30)

private struct HanukkahWidgetStyleKey: EnvironmentKey {
    static let defaultValue = false
}

private extension EnvironmentValues {
    var hanukkahWidgetStyle: Bool {
        get { self[HanukkahWidgetStyleKey.self] }
        set { self[HanukkahWidgetStyleKey.self] = newValue }
    }
}

private struct WidgetSurface: ViewModifier {
    @Environment(\.hanukkahWidgetStyle) private var festive
    let insets: CGFloat

    private var decoration: some View {
        GeometryReader { frame in
            ZStack {
                LinearGradient(
                    colors: festive ? [holidayNavy2, holidayNavy] : [widgetNavy2, widgetNavy],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                if festive {
                    let motifSize = min(48, frame.size.width * 0.26)
                    HStack(alignment: .bottom) {
                        Image("HanukkahEdgeLeft").resizable().scaledToFit()
                            .frame(width: motifSize, height: motifSize)
                            .offset(x: -6, y: 6)
                        Spacer(minLength: 0)
                        Image("HanukkahEdgeRight").resizable().scaledToFit()
                            .frame(width: motifSize, height: motifSize)
                            .offset(x: 6, y: 6)
                    }
                    .environment(\.layoutDirection, .leftToRight)
                    .frame(maxHeight: .infinity, alignment: .bottom)
                    .opacity(0.44)
                }
            }
            .clipped()
        }
        .accessibilityHidden(true)
    }

    func body(content: Content) -> some View {
        let decorated = content
            .padding(insets)
            .background(decoration)
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .stroke(festive ? holidayCopper.opacity(0.58) : Color.white.opacity(0.08), lineWidth: 1)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            )

        if #available(iOS 17.0, *) {
            decorated.containerBackground(for: .widget) { festive ? holidayNavy : widgetNavy }
        } else {
            decorated
        }
    }
}

private extension View {
    func widgetSurface(insets: CGFloat = 14) -> some View {
        modifier(WidgetSurface(insets: insets))
    }

    func oneLine(_ minimum: CGFloat = 0.55) -> some View {
        lineLimit(1)
            .minimumScaleFactor(minimum)
            .allowsTightening(true)
    }
}

private struct WidgetHeader: View {
    @Environment(\.hanukkahWidgetStyle) private var festive
    let icon: String
    let title: String
    let city: String?

    var body: some View {
        HStack(spacing: 7) {
            Text(icon).font(.system(size: 15))
            Text(title)
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundColor(festive ? holidayGold : .white.opacity(0.88))
                .oneLine(0.6)
            Spacer(minLength: 4)
            if let city, !city.isEmpty {
                Text(city)
                    .font(.system(size: 10, weight: .medium, design: .rounded))
                    .foregroundColor(muted)
                    .oneLine(0.45)
            }
        }
    }
}

private struct TimePill: View {
    @Environment(\.hanukkahWidgetStyle) private var festive
    let label: String
    let time: String
    let accent: Color
    let compact: Bool

    private var ink: Color { festive ? holidayGold : accent }

    var body: some View {
        VStack(spacing: compact ? 3 : 5) {
            Text(label)
                .font(.system(size: compact ? 10 : 11, weight: .semibold, design: .rounded))
                .foregroundColor(ink.opacity(0.9))
                .oneLine(0.5)
            Text(time)
                .font(.system(size: compact ? 22 : 27, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundColor(.white)
                .oneLine(0.6)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, compact ? 8 : 10)
        .background((festive ? holidayCopper : accent).opacity(0.12))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke((festive ? holidayCopper : accent).opacity(0.28), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

// MARK: - Shabbat / holiday times

struct ShabbatTimesView: View {
    @Environment(\.widgetFamily) private var family

    var body: some View {
        let snapshot = ShabbatCore.appSnapshot()
        let fallbackCity = ShabbatCore.loadCity().localizedName()
        let city = snapshot?.city.isEmpty == false ? snapshot!.city : fallbackCity
        let title = snapshot?.eventTitle.isEmpty == false ? snapshot!.eventTitle : wl("shabbat.title")
        let entry = snapshot?.eventEntry.isEmpty == false ? snapshot!.eventEntry : "—"
        let exit = snapshot?.eventExit.isEmpty == false ? snapshot!.eventExit : "—"
        let compact = family == .systemSmall

        VStack(alignment: .leading, spacing: compact ? 9 : 12) {
            WidgetHeader(icon: "🕯️", title: title, city: city)

            if compact {
                VStack(spacing: 7) {
                    TimePill(label: wl("shabbat.candle"), time: entry, accent: gold, compact: true)
                    TimePill(label: wl("shabbat.havdalah"), time: exit, accent: purple, compact: true)
                }
            } else {
                HStack(spacing: 10) {
                    TimePill(label: wl("shabbat.candle"), time: entry, accent: gold, compact: false)
                    TimePill(label: wl("shabbat.havdalah"), time: exit, accent: purple, compact: false)
                }
            }
        }
        .environment(\.layoutDirection, widgetDirection)
        .widgetSurface()
        .widgetURL(URL(string: "shabbat://open"))
    }
}

// MARK: - Dedicated Hanukkah widget

private struct HanukkahEntry: TimelineEntry {
    let date: Date
    let day: ShabbatCore.HanukkahDay?
}

private struct HanukkahProvider: TimelineProvider {
    // A sample is used in the picker even outside Hanukkah. Pinned widgets use
    // the live timeline and return to regular Shabbat information at midnight.
    private func preview(_ now: Date) -> HanukkahEntry {
        let day = ShabbatCore.HanukkahDay(date: "", night: 3, start: now,
            end: now.addingTimeInterval(86400), time: now.addingTimeInterval(3600))
        return HanukkahEntry(date: now, day: day)
    }

    func placeholder(in context: Context) -> HanukkahEntry { preview(Date()) }

    func getSnapshot(in context: Context, completion: @escaping (HanukkahEntry) -> Void) {
        let now = Date()
        if context.isPreview {
            completion(preview(now))
        } else {
            completion(HanukkahEntry(date: now, day: ShabbatCore.hanukkahDay(at: now)))
        }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<HanukkahEntry>) -> Void) {
        let now = Date()
        let days = ShabbatCore.hanukkahSeasons(around: now, count: 1).first ?? []
        var entries = [HanukkahEntry(date: now, day: days.first { $0.start <= now && now < $0.end })]
        // Include the actual selected city's midnight at both ends. No app
        // launch is needed just to revert the pinned widget's appearance.
        entries += days.filter { $0.start > now }.map { HanukkahEntry(date: $0.start, day: $0) }
        if let end = days.last?.end, end > now {
            entries.append(HanukkahEntry(date: end, day: nil))
        }
        completion(Timeline(entries: entries, policy: .after(now.addingTimeInterval(30 * 60))))
    }
}

private struct HanukkahTimesView: View {
    @Environment(\.widgetFamily) private var family
    let day: ShabbatCore.HanukkahDay

    private var night: Int { max(1, min(day.night, 8)) }
    private var location: ShabbatCore.HanukkahLocation { ShabbatCore.hanukkahLocation() }
    private var copy: (title: String, night: String, timeLabel: String, unavailable: String) {
        switch widgetLanguage() {
        case "en":
            return ("Happy Hanukkah", day.night == 9 ? "Eighth day" : "Night \(night)", "Candle lighting from", "Time unavailable")
        case "fr":
            return ("Joyeuse Hanoucca", day.night == 9 ? "Huitième jour" : "Soir \(night)", "Allumage à partir de", "Horaire indisponible")
        default:
            let ordinals = ["ראשון", "שני", "שלישי", "רביעי", "חמישי", "שישי", "שביעי", "שמיני"]
            return ("חנוכה שמח", day.night == 9 ? "זאת חנוכה" : "נר \(ordinals[night - 1])",
                    "אפשר להתחיל להדליק בשעה", "זמן הדלקה אינו זמין")
        }
    }

    private var time: String? {
        guard let instant = day.time, day.night <= 8 else { return nil }
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        formatter.dateStyle = .none
        let lang = widgetLanguage()
        formatter.locale = Locale(identifier: lang == "he" ? "he_IL" : (lang == "fr" ? "fr_FR" : "en_US"))
        formatter.timeZone = TimeZone(identifier: location.tz)
        return formatter.string(from: instant)
    }

    private var artwork: some View {
        Image("HanukkahNight\(night)")
            .resizable()
            .scaledToFit()
            .accessibilityHidden(true)
            .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous)
                .stroke(holidayCopper.opacity(0.45), lineWidth: 1))
    }

    private func greeting(_ compact: Bool) -> some View {
        VStack(alignment: .leading, spacing: compact ? 2 : 4) {
            Text(copy.title)
                .font(.system(size: compact ? 15 : 24, weight: .bold, design: .serif))
                .foregroundColor(holidayGold).oneLine(0.55)
            Text(copy.night + (compact || location.city.isEmpty ? "" : " · \(location.city)"))
                .font(.system(size: compact ? 10 : 13, weight: .semibold, design: .rounded))
                .foregroundColor(.white.opacity(0.88)).oneLine()
        }
    }

    @ViewBuilder private func lighting(_ compact: Bool) -> some View {
        if day.night <= 8 {
            if let time {
                VStack(alignment: .leading, spacing: 0) {
                    Text(copy.timeLabel)
                        .font(.system(size: compact ? 9 : 12, weight: .semibold, design: .rounded))
                        .foregroundColor(holidayGold).oneLine()
                    Text(time)
                        .font(.system(size: compact ? 19 : 33, weight: .bold, design: .rounded))
                        .foregroundColor(.white).monospacedDigit().oneLine()
                }
                .accessibilityElement(children: .combine)
            } else {
                Text(copy.unavailable)
                    .font(.system(size: compact ? 10 : 13, weight: .medium, design: .rounded))
                    .foregroundColor(.white.opacity(0.75)).oneLine()
            }
        }
    }

    private var home: some View {
        GeometryReader { layout in
            if family == .systemMedium || family == .systemExtraLarge {
                let compact = family == .systemMedium
                HStack(spacing: compact ? 8 : 20) {
                    VStack(alignment: .leading, spacing: compact ? 8 : 16) {
                        greeting(compact)
                        lighting(compact)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    artwork.frame(width: layout.size.width * (compact ? 0.53 : 0.58),
                                  height: layout.size.height)
                }
                .frame(maxHeight: .infinity)
            } else {
                let compact = family == .systemSmall
                VStack(alignment: .leading, spacing: compact ? 4 : 8) {
                    greeting(compact)
                    artwork.frame(maxWidth: .infinity, maxHeight: min(layout.size.height * 0.62,
                        max(25, layout.size.height - (compact ? 62 : 98))))
                    lighting(compact)
                }
                .frame(maxHeight: .infinity)
            }
        }
        .environment(\.layoutDirection, widgetDirection)
        .widgetSurface(insets: 5)
        .environment(\.hanukkahWidgetStyle, true)
    }

    @available(iOS 16.0, *)
    @ViewBuilder private var accessory: some View {
        switch family {
        case .accessoryInline:
            Text(time.map { "\(copy.night) · \($0)" } ?? copy.night)
        case .accessoryCircular:
            VStack(spacing: 1) {
                lightGlyph
                Text(time ?? "\(night)/8")
                    .font(.system(size: 9, weight: .bold, design: .rounded))
                    .monospacedDigit().oneLine(0.65)
            }
            .accessibilityLabel(Text(time.map { "\(copy.night) · \(copy.timeLabel) \($0)" } ?? copy.night))
        case .accessoryRectangular:
            HStack(spacing: 7) {
                lightGlyph
                VStack(alignment: .leading, spacing: 1) {
                    Text(copy.night).font(.headline).oneLine()
                    if day.night <= 8 {
                        Text(time.map { "\(copy.timeLabel) \($0)" } ?? copy.unavailable)
                            .font(.caption2).oneLine()
                    }
                }
            }
            .environment(\.layoutDirection, widgetDirection)
        default:
            home
        }
    }

    @available(iOS 16.0, *)
    private var lightGlyph: some View {
        HStack(alignment: .bottom, spacing: 1.5) {
            // Physical right-to-left lighting order; center is the taller shamash.
            ForEach(0..<9, id: \.self) { i in
                let active = i == 4 || (i > 4 ? 9 - i : 8 - i) <= night
                VStack(spacing: 1) {
                    Circle().frame(width: 2, height: 2)
                    Capsule().frame(width: 2, height: i == 4 ? 9 : 6)
                }
                .opacity(active ? 1 : 0.22)
            }
        }
        .environment(\.layoutDirection, .leftToRight)
        .widgetAccentable()
        .accessibilityHidden(true)
    }

    var body: some View {
        Group {
            if #available(iOS 16.0, *), family == .accessoryInline ||
                family == .accessoryCircular || family == .accessoryRectangular {
                accessorySurface(accessory)
            } else {
                home
            }
        }
        .widgetURL(URL(string: "shabbat://open"))
    }
}

private func accessorySurface<Body: View>(_ content: Body) -> some View {
    Group {
        if #available(iOS 17.0, *) {
            content.containerBackground(for: .widget) { Color.clear }
        } else {
            content
        }
    }
}

private struct HanukkahFallbackView: View {
    @Environment(\.widgetFamily) private var family

    var body: some View {
        if #available(iOS 16.0, *) {
            switch family {
            case .accessoryInline:
                accessorySurface(Text(ShabbatCore.appSnapshot()?.eventTitle ?? wl("shabbat.title")))
                    .widgetURL(URL(string: "shabbat://open"))
            case .accessoryCircular:
                accessorySurface(Image(systemName: "calendar").accessibilityLabel(Text(wl("shabbat.title"))))
                    .widgetURL(URL(string: "shabbat://open"))
            case .accessoryRectangular:
                accessorySurface(Label(wl("shabbat.title"), systemImage: "calendar"))
                    .widgetURL(URL(string: "shabbat://open"))
            default:
                ShabbatTimesView()
            }
        } else {
            ShabbatTimesView()
        }
    }
}

struct HanukkahWidget: Widget {
    private var families: [WidgetFamily] {
        let home: [WidgetFamily] = [.systemSmall, .systemMedium, .systemLarge, .systemExtraLarge]
        if #available(iOS 16.0, *) {
            return home + [.accessoryInline, .accessoryCircular, .accessoryRectangular]
        }
        return home
    }

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "HanukkahWidget", provider: HanukkahProvider()) { entry in
            if let day = entry.day {
                HanukkahTimesView(day: day)
            } else {
                HanukkahFallbackView()
            }
        }
        .configurationDisplayName(wl("hanukkah.config_name"))
        .description(wl("hanukkah.config_desc"))
        .supportedFamilies(families)
    }
}

struct ShabbatTimesWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "ShabbatTimesWidget", provider: ShabProvider()) { entry in
            ShabbatTimesView().environment(\.hanukkahWidgetStyle, entry.festive)
        }
        .configurationDisplayName(wl("shabbat.config_name"))
        .description(wl("shabbat.config_desc"))
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

// MARK: - Sunrise

struct NetzView: View {
    @Environment(\.hanukkahWidgetStyle) private var festive
    @Environment(\.widgetFamily) private var family

    var body: some View {
        let snapshot = ShabbatCore.appSnapshot()
        let city = snapshot?.city.isEmpty == false ? snapshot!.city : ShabbatCore.loadCity().localizedName()
        let time = snapshot?.sunrise.isEmpty == false ? snapshot!.sunrise : "—"

        VStack(alignment: .leading, spacing: 12) {
            WidgetHeader(icon: "🌅", title: wl("netz.title"), city: city)
            Spacer(minLength: 0)
            Text(time)
                .font(.system(size: family == .systemSmall ? 34 : 38, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundColor(festive ? holidayGold : gold)
                .oneLine(0.6)
            Spacer(minLength: 0)
        }
        .environment(\.layoutDirection, widgetDirection)
        .widgetSurface()
        .widgetURL(URL(string: "shabbat://open"))
    }
}

struct NetzWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "NetzWidget", provider: ShabProvider()) { entry in
            NetzView().environment(\.hanukkahWidgetStyle, entry.festive)
        }
            .configurationDisplayName(wl("netz.config_name"))
            .description(wl("netz.config_desc"))
            .supportedFamilies([.systemSmall, .systemMedium])
    }
}

// MARK: - Nightfall

struct TzeitView: View {
    @Environment(\.hanukkahWidgetStyle) private var festive
    @Environment(\.widgetFamily) private var family

    var body: some View {
        let snapshot = ShabbatCore.appSnapshot()
        let city = snapshot?.city.isEmpty == false ? snapshot!.city : ShabbatCore.loadCity().localizedName()
        let time = snapshot?.nightfall.isEmpty == false ? snapshot!.nightfall : "—"

        VStack(alignment: .leading, spacing: 12) {
            WidgetHeader(icon: "✨", title: wl("tzeit.title"), city: city)
            Spacer(minLength: 0)
            Text(time)
                .font(.system(size: family == .systemSmall ? 34 : 38, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundColor(festive ? holidayGold : purple)
                .oneLine(0.6)
            Spacer(minLength: 0)
        }
        .environment(\.layoutDirection, widgetDirection)
        .widgetSurface()
        .widgetURL(URL(string: "shabbat://open"))
    }
}

struct TzeitWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "TzeitWidget", provider: ShabProvider()) { entry in
            TzeitView().environment(\.hanukkahWidgetStyle, entry.festive)
        }
            .configurationDisplayName(wl("tzeit.config_name"))
            .description(wl("tzeit.config_desc"))
            .supportedFamilies([.systemSmall, .systemMedium])
    }
}

// MARK: - Sun times

struct SunTimesView: View {
    @Environment(\.widgetFamily) private var family

    var body: some View {
        let snapshot = ShabbatCore.appSnapshot()
        let city = snapshot?.city.isEmpty == false ? snapshot!.city : ShabbatCore.loadCity().localizedName()
        let sunrise = snapshot?.sunrise.isEmpty == false ? snapshot!.sunrise : "—"
        let nightfall = snapshot?.nightfall.isEmpty == false ? snapshot!.nightfall : "—"
        let compact = family == .systemSmall

        VStack(alignment: .leading, spacing: 10) {
            WidgetHeader(icon: "☀️", title: wl("sun.title"), city: city)
            if compact {
                VStack(spacing: 7) {
                    TimePill(label: wl("sun.sunrise"), time: sunrise, accent: gold, compact: true)
                    TimePill(label: wl("sun.nightfall"), time: nightfall, accent: purple, compact: true)
                }
            } else {
                HStack(spacing: 10) {
                    TimePill(label: wl("sun.sunrise"), time: sunrise, accent: gold, compact: false)
                    TimePill(label: wl("sun.nightfall"), time: nightfall, accent: purple, compact: false)
                }
            }
        }
        .environment(\.layoutDirection, widgetDirection)
        .widgetSurface()
        .widgetURL(URL(string: "shabbat://open"))
    }
}

struct SunTimesWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "SunTimesWidget", provider: ShabProvider()) { entry in
            SunTimesView().environment(\.hanukkahWidgetStyle, entry.festive)
        }
            .configurationDisplayName(wl("sun.config_name"))
            .description(wl("sun.config_desc"))
            .supportedFamilies([.systemSmall, .systemMedium])
    }
}

// MARK: - Parasha

struct ParashaView: View {
    @Environment(\.hanukkahWidgetStyle) private var festive
    var body: some View {
        let snapshot = ShabbatCore.appSnapshot()
        let city = snapshot?.city.isEmpty == false ? snapshot!.city : ShabbatCore.loadCity().localizedName()
        let text = snapshot?.parasha.isEmpty == false ? snapshot!.parasha : wl("parasha.placeholder")

        VStack(alignment: .leading, spacing: 12) {
            WidgetHeader(icon: "📖", title: wl("parasha.title"), city: city)
            Spacer(minLength: 0)
            Text(text)
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundColor(festive ? holidayGold : gold)
                .oneLine(0.45)
            Spacer(minLength: 0)
        }
        .environment(\.layoutDirection, widgetDirection)
        .widgetSurface()
        .widgetURL(URL(string: "shabbat://open"))
    }
}

struct ParashaWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "ParashaWidget", provider: ShabProvider()) { entry in
            ParashaView().environment(\.hanukkahWidgetStyle, entry.festive)
        }
            .configurationDisplayName(wl("parasha.config_name"))
            .description(wl("parasha.config_desc"))
            .supportedFamilies([.systemSmall, .systemMedium])
    }
}

// MARK: - Interactive Tefillin

@available(iOS 17.0, *)
struct ToggleTefillinIntent: AppIntent {
    static var title: LocalizedStringResource = "Toggle Tefillin"
    static var description = IntentDescription("Toggle today's Tefillin status")
    static var openAppWhenRun = false

    func perform() async throws -> some IntentResult {
        ShabbatCore.toggleTefillinToday()
        WidgetCenter.shared.reloadTimelines(ofKind: "TefillinWidget")
        return .result()
    }
}

private struct TefillinStatusContent: View {
    let on: Bool

    var body: some View {
        HStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(on ? Color.green.opacity(0.22) : Color.white.opacity(0.08))
                    .frame(width: 38, height: 38)
                Image(systemName: on ? "checkmark" : "hand.tap")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(on ? .green : .white.opacity(0.8))
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(on ? wl("tefillin.on") : wl("tefillin.off"))
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .oneLine(0.55)
                Text(wl("tefillin.tap"))
                    .font(.system(size: 10, weight: .medium, design: .rounded))
                    .foregroundColor(muted)
                    .oneLine(0.55)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 10)
        .background(on ? Color.green.opacity(0.12) : Color.white.opacity(0.055))
        .overlay(
            RoundedRectangle(cornerRadius: 15, style: .continuous)
                .stroke(on ? Color.green.opacity(0.32) : faint, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
    }
}

struct TefillinView: View {
    var body: some View {
        let on = ShabbatCore.isTefillinToday()

        VStack(alignment: .leading, spacing: 12) {
            WidgetHeader(icon: "👉", title: wl("tefillin.title"), city: nil)
            Spacer(minLength: 0)

            if #available(iOS 17.0, *) {
                Button(intent: ToggleTefillinIntent()) {
                    TefillinStatusContent(on: on)
                }
                .buttonStyle(.plain)
            } else {
                Link(destination: URL(string: "shabbat://tefillin")!) {
                    TefillinStatusContent(on: on)
                }
            }

            Spacer(minLength: 0)
        }
        .environment(\.layoutDirection, widgetDirection)
        .widgetSurface()
    }
}

struct TefillinWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "TefillinWidget", provider: ShabProvider()) { entry in
            TefillinView().environment(\.hanukkahWidgetStyle, entry.festive)
        }
            .configurationDisplayName(wl("tefillin.config_name"))
            .description(wl("tefillin.config_desc"))
            .supportedFamilies([.systemSmall, .systemMedium])
    }
}

// MARK: - Combo

struct ComboView: View {
    var body: some View {
        let snapshot = ShabbatCore.appSnapshot()
        let city = snapshot?.city.isEmpty == false ? snapshot!.city : ShabbatCore.loadCity().localizedName()
        let title = snapshot?.eventTitle.isEmpty == false ? snapshot!.eventTitle : wl("shabbat.title")
        let entry = snapshot?.eventEntry.isEmpty == false ? snapshot!.eventEntry : "—"
        let exit = snapshot?.eventExit.isEmpty == false ? snapshot!.eventExit : "—"
        let sunrise = snapshot?.sunrise.isEmpty == false ? snapshot!.sunrise : "—"
        let nightfall = snapshot?.nightfall.isEmpty == false ? snapshot!.nightfall : "—"

        VStack(alignment: .leading, spacing: 10) {
            WidgetHeader(icon: "🕯️", title: title, city: city)
            HStack(spacing: 8) {
                TimePill(label: wl("shabbat.candle"), time: entry, accent: gold, compact: true)
                TimePill(label: wl("shabbat.havdalah"), time: exit, accent: purple, compact: true)
            }
            HStack(spacing: 8) {
                TimePill(label: wl("sun.sunrise"), time: sunrise, accent: gold, compact: true)
                TimePill(label: wl("sun.nightfall"), time: nightfall, accent: purple, compact: true)
            }
        }
        .environment(\.layoutDirection, widgetDirection)
        .widgetSurface()
        .widgetURL(URL(string: "shabbat://open"))
    }
}

struct ComboWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "ComboWidget", provider: ShabProvider()) { entry in
            ComboView().environment(\.hanukkahWidgetStyle, entry.festive)
        }
            .configurationDisplayName(wl("combo.config_name"))
            .description(wl("combo.config_desc"))
            .supportedFamilies([.systemMedium, .systemLarge])
    }
}

// MARK: - Bundle

@main
struct ShabbatWidgetsBundle: WidgetBundle {
    var body: some Widget {
        ShabbatTimesWidget()
        NetzWidget()
        TzeitWidget()
        SunTimesWidget()
        ParashaWidget()
        TefillinWidget()
        ComboWidget()
        HanukkahWidget()
    }
}

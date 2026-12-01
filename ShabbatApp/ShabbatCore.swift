import Foundation

public struct ShabCity {
    public let name: String
    public let nameEn: String
    public let nameFr: String
    public let lat: Double
    public let lon: Double
    public let tz: String
    public let country: String
    public let isGPS: Bool

    public func localizedName(_ language: String = ShabbatCore.language) -> String {
        switch language {
        case "fr":
            return nameFr.isEmpty ? (nameEn.isEmpty ? name : nameEn) : nameFr
        case "en":
            return nameEn.isEmpty ? name : nameEn
        default:
            return name
        }
    }
}

public enum ShabbatCore {
    public static let appGroup = "group.com.coralstudiosltd.shabbat"

    public static var defaults: UserDefaults {
        UserDefaults(suiteName: appGroup) ?? .standard
    }

    public static var language: String {
        get {
            if let saved = defaults.string(forKey: "language"),
               ["he", "en", "fr"].contains(saved) {
                return saved
            }

            let preferred = Locale.preferredLanguages.first?.lowercased() ?? "he"
            if preferred.hasPrefix("fr") { return "fr" }
            if preferred.hasPrefix("en") { return "en" }
            return "he"
        }
        set {
            guard ["he", "en", "fr"].contains(newValue) else { return }
            defaults.set(newValue, forKey: "language")
            // WidgetKit runs in a separate process. Flush the shared App Group
            // defaults before requesting timeline reloads so the extension sees
            // the newly selected language immediately.
            defaults.synchronize()
        }
    }

    public static func saveCity(
        name: String,
        nameEn: String = "",
        nameFr: String = "",
        lat: Double,
        lon: Double,
        tz: String,
        country: String = "",
        isGPS: Bool = false
    ) {
        defaults.set(
            [
                "n": name,
                "e": nameEn,
                "f": nameFr,
                "la": lat,
                "lo": lon,
                "tz": tz,
                "c": country,
                "gps": isGPS
            ] as [String: Any],
            forKey: "city"
        )
    }

    public static func loadCity() -> ShabCity {
        if let object = defaults.dictionary(forKey: "city"),
           let lat = number(object["la"]),
           let lon = number(object["lo"]) {
            let hebrewName = object["n"] as? String ?? "ירושלים"
            let englishName = object["e"] as? String ?? hebrewName
            return ShabCity(
                name: hebrewName,
                nameEn: englishName,
                nameFr: object["f"] as? String ?? englishName,
                lat: lat,
                lon: lon,
                tz: object["tz"] as? String ?? "Asia/Jerusalem",
                country: object["c"] as? String ?? "",
                isGPS: object["gps"] as? Bool ?? false
            )
        }

        return ShabCity(
            name: "ירושלים",
            nameEn: "Jerusalem",
            nameFr: "Jérusalem",
            lat: 31.7683,
            lon: 35.2137,
            tz: "Asia/Jerusalem",
            country: "ישראל",
            isGPS: false
        )
    }

    public static func todayKey(now: Date = Date()) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: loadCity().tz) ?? .current
        return formatter.string(from: now)
    }

    public static func tefillinMap() -> [String: Bool] {
        (defaults.dictionary(forKey: "tef") as? [String: Bool]) ?? [:]
    }

    public static func isTefillinToday() -> Bool {
        tefillinMap()[todayKey()] ?? false
    }

    public static func setTefillin(_ key: String, _ value: Bool) {
        var map = tefillinMap()
        map[key] = value
        defaults.set(map, forKey: "tef")
    }

    public static func toggleTefillinToday() {
        setTefillin(todayKey(), !isTefillinToday())
    }

    public static var notifEnabled: Bool {
        get { defaults.bool(forKey: "notif") }
        set { defaults.set(newValue, forKey: "notif") }
    }

    public struct SnapshotEvent {
        public let title: String
        public let entry: String
        public let exit: String
        public let entryEpoch: Int64
        public let exitEpoch: Int64
    }

    public struct AppSnapshot {
        public let source: String
        public let sourceDate: String
        public let updatedAt: Int64
        public let city: String
        public let timezone: String
        public let latitude: Double
        public let longitude: Double
        public let sunrise: String
        public let nightfall: String
        public let eventTitle: String
        public let eventEntry: String
        public let eventExit: String
        public let eventEntryEpoch: Int64
        public let eventExitEpoch: Int64
        public let parasha: String
        public let events: [SnapshotEvent]
    }

    @discardableResult
    public static func saveAppSnapshot(_ object: [String: Any]) -> Bool {
        guard (object["source"] as? String) == "hebcal" else { return false }

        let rawEvents = object["events"] as? [[String: Any]] ?? []
        let events: [[String: Any]] = rawEvents.map { event in
            [
                "title": event["title"] as? String ?? "",
                "entry": event["entry"] as? String ?? "",
                "exit": event["exit"] as? String ?? "",
                "entryEpoch": int64(event["entryEpoch"]),
                "exitEpoch": int64(event["exitEpoch"])
            ]
        }

        let snapshot: [String: Any] = [
            "source": "hebcal",
            "sourceDate": object["sourceDate"] as? String ?? "",
            "updatedAt": int64(object["updatedAt"]),
            "city": object["city"] as? String ?? "",
            "timezone": object["timezone"] as? String ?? "",
            "latitude": number(object["latitude"]) ?? 0,
            "longitude": number(object["longitude"]) ?? 0,
            "sunrise": object["sunrise"] as? String ?? "",
            "nightfall": object["nightfall"] as? String ?? "",
            "eventTitle": object["eventTitle"] as? String ?? "",
            "eventEntry": object["eventEntry"] as? String ?? "",
            "eventExit": object["eventExit"] as? String ?? "",
            "eventEntryEpoch": int64(object["eventEntryEpoch"]),
            "eventExitEpoch": int64(object["eventExitEpoch"]),
            "parasha": object["parasha"] as? String ?? "",
            "events": events
        ]

        defaults.set(snapshot, forKey: "app_snapshot")
        return true
    }

    public static func appSnapshot() -> AppSnapshot? {
        guard
            let object = defaults.dictionary(forKey: "app_snapshot"),
            (object["source"] as? String) == "hebcal"
        else {
            return nil
        }

        let rawEvents = object["events"] as? [[String: Any]] ?? []
        let events = rawEvents.map { event in
            SnapshotEvent(
                title: event["title"] as? String ?? "",
                entry: event["entry"] as? String ?? "",
                exit: event["exit"] as? String ?? "",
                entryEpoch: int64(event["entryEpoch"]),
                exitEpoch: int64(event["exitEpoch"])
            )
        }

        return AppSnapshot(
            source: "hebcal",
            sourceDate: object["sourceDate"] as? String ?? "",
            updatedAt: int64(object["updatedAt"]),
            city: object["city"] as? String ?? "",
            timezone: object["timezone"] as? String ?? "",
            latitude: number(object["latitude"]) ?? 0,
            longitude: number(object["longitude"]) ?? 0,
            sunrise: object["sunrise"] as? String ?? "",
            nightfall: object["nightfall"] as? String ?? "",
            eventTitle: object["eventTitle"] as? String ?? "",
            eventEntry: object["eventEntry"] as? String ?? "",
            eventExit: object["eventExit"] as? String ?? "",
            eventEntryEpoch: int64(object["eventEntryEpoch"]),
            eventExitEpoch: int64(object["eventExitEpoch"]),
            parasha: object["parasha"] as? String ?? "",
            events: events
        )
    }

    public static func clearAppSnapshot() {
        defaults.removeObject(forKey: "app_snapshot")
    }


    // The calendar day is based on the selected city, not the phone's timezone.
    // Kislev 24 is the civil date of the first evening. Day 9 is the final
    // daytime only (no new candle); its exclusive end is local midnight.
    public struct HanukkahDay: Sendable {
        public let date: String
        public let night: Int
        public let start: Date
        public let end: Date
        public let time: Date?
    }

    public struct HanukkahLocation: Sendable {
        public let city: String
        public let tz: String
        public let lat: Double
        public let lon: Double
        public let candleOffset: Int
        public let isIsrael: Bool

        public var key: String {
            let coordinate = String(format: "%.6f|%.6f", locale: Locale(identifier: "en_US_POSIX"), lat, lon)
            return "\(coordinate)|\(tz)|\(candleOffset)|\(isIsrael)"
        }
    }

    public static var hanukkahEnabled: Bool {
        get { defaults.bool(forKey: "hanukkah.enabled") }
        set { defaults.set(newValue, forKey: "hanukkah.enabled") }
    }

    public static func hanukkahLocation() -> HanukkahLocation {
        let city = loadCity()
        let fallbackOffset = proximityToJerusalem(city) ? 40 :
            (proximityToHaifa(city) ? 30 : (isIsraeli(city) ? 20 : 18))
        let stored = defaults.dictionary(forKey: "hanukkah.location") ?? [:]
        let matches = (stored["tz"] as? String) == city.tz &&
            abs((number(stored["lat"]) ?? 999) - city.lat) <= 0.000001 &&
            abs((number(stored["lon"]) ?? 999) - city.lon) <= 0.000001
        let offset = matches ? Int(int64(stored["offset"])) : fallbackOffset
        return HanukkahLocation(
            city: city.localizedName(), tz: city.tz, lat: city.lat, lon: city.lon,
            candleOffset: (0...120).contains(offset) ? offset : fallbackOffset,
            isIsrael: isIsraeli(city)
        )
    }

    private static func isIsraeli(_ city: ShabCity) -> Bool {
        city.tz == "Asia/Jerusalem" ||
        ["il", "israel", "israël", "ישראל"].contains(city.country.lowercased())
    }

    private static func proximityToJerusalem(_ city: ShabCity) -> Bool {
        distance(city, lat: 31.7683, lon: 35.2137) <= 15
    }

    private static func proximityToHaifa(_ city: ShabCity) -> Bool {
        distance(city, lat: 32.794, lon: 34.9896) <= 15
    }

    private static func distance(_ city: ShabCity, lat: Double, lon: Double) -> Double {
        let rad = Double.pi / 180
        let a = pow(sin((city.lat - lat) * rad / 2), 2) +
            cos(lat * rad) * cos(city.lat * rad) * pow(sin((city.lon - lon) * rad / 2), 2)
        return 2 * 6371 * asin(sqrt(min(1, max(0, a))))
    }

    public static func hanukkahSeasons(around now: Date = Date(), count: Int = 4) -> [[HanukkahDay]] {
        rawHanukkahSeasons(around: now, location: hanukkahLocation(), count: count)
    }

    private static func rawHanukkahSeasons(around now: Date, location: HanukkahLocation, count: Int) -> [[HanukkahDay]] {
        guard let zone = TimeZone(identifier: location.tz), count > 0 else { return [] }
        var calendar = Calendar(identifier: .hebrew)
        calendar.timeZone = zone
        let hebrewYear = calendar.component(.year, from: now)
        let stored = defaults.dictionary(forKey: "hanukkah.times") ?? [:]
        let times = (stored["key"] as? String) == location.key ? (stored["times"] as? [String: Any] ?? [:]) : [:]
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = zone
        formatter.dateFormat = "yyyy-MM-dd"

        return (hebrewYear...(hebrewYear + count)).compactMap { year in
            guard let eve = calendar.date(from: DateComponents(year: year, month: 3, day: 24, hour: 12)) else {
                return nil
            }
            let start = calendar.startOfDay(for: eve)
            guard let end = calendar.date(byAdding: .day, value: 9, to: start), end > now else { return nil }
            let days: [HanukkahDay] = (0..<9).compactMap { index in
                guard let day = calendar.date(byAdding: .day, value: index, to: start),
                      let following = calendar.date(byAdding: .day, value: index + 1, to: start) else { return nil }
                let key = formatter.string(from: day)
                let millis = int64(times[key])
                let instant = Date(timeIntervalSince1970: Double(millis) / 1000)
                return HanukkahDay(date: key, night: index + 1, start: day, end: following,
                    time: index < 8 && millis > 0 && instant >= day && instant < following ? instant : nil)
            }
            return days.count == 9 ? days : nil
        }.prefix(count).map { $0 }
    }

    public static func hanukkahDay(at instant: Date) -> HanukkahDay? {
        hanukkahSeasons(around: instant, count: 1).first?.first {
            $0.start <= instant && instant < $0.end
        }
    }

    // Empty snapshots during an API fetch leave previously confirmed same-city
    // events intact. A city/offset switch never reuses a different city's times.
    @discardableResult
    public static func saveHanukkahSnapshot(_ object: [String: Any], now: Date = Date()) -> Bool {
        let city = loadCity()
        guard let tz = object["tz"] as? String, tz == city.tz, TimeZone(identifier: tz) != nil,
              let lat = number(object["lat"]), lat.isFinite, abs(lat) <= 90, abs(lat - city.lat) <= 0.000001,
              let lon = number(object["lon"]), lon.isFinite, abs(lon) <= 180, abs(lon - city.lon) <= 0.000001 else {
            return false
        }
        if let offset = number(object["candleOffset"]), offset.isFinite,
           (0...120).contains(offset), offset == offset.rounded() {
            defaults.set(["tz": tz, "lat": lat, "lon": lon, "offset": Int(offset)], forKey: "hanukkah.location")
        }
        let location = hanukkahLocation()
        let raw = object["days"] as? [[String: Any]] ?? []
        var candidates: [String: Date] = [:]
        for item in raw.prefix(100) {
            if let date = item["date"] as? String, let value = number(item["time"]),
               value.isFinite, value > 0 {
                candidates[date] = Date(timeIntervalSince1970: value / 1000)
            }
        }
        return mergeHanukkahTimes(candidates, for: location, now: now)
    }

    @discardableResult
    public static func mergeHanukkahTimes(_ candidates: [String: Date], for location: HanukkahLocation, now: Date = Date()) -> Bool {
        guard hanukkahLocation().key == location.key else { return false }
        let valid = rawHanukkahSeasons(around: now, location: location, count: 4).flatMap { $0 }
        let stored = defaults.dictionary(forKey: "hanukkah.times") ?? [:]
        let previous = (stored["key"] as? String) == location.key ? (stored["times"] as? [String: Any] ?? [:]) : [:]
        var next: [String: Int64] = [:]
        for day in valid where day.night <= 8 {
            if let time = candidates[day.date], time >= day.start && time < day.end {
                next[day.date] = Int64((time.timeIntervalSince1970 * 1000).rounded())
            } else if let time = day.time {
                next[day.date] = Int64((time.timeIntervalSince1970 * 1000).rounded())
            }
        }
        let old = previous.mapValues { int64($0) }
        guard old != next || (stored["key"] as? String) != location.key else { return false }
        defaults.set(["key": location.key, "times": next], forKey: "hanukkah.times")
        return true
    }

    private static func int64(_ value: Any?) -> Int64 {
        if let value = value as? Int64 { return value }
        if let value = value as? Int { return Int64(value) }
        if let value = value as? Double { return Int64(value) }
        if let value = value as? NSNumber { return value.int64Value }
        if let value = value as? String { return Int64(value) ?? 0 }
        return 0
    }

    private static func number(_ value: Any?) -> Double? {
        if let value = value as? Double { return value }
        if let value = value as? NSNumber { return value.doubleValue }
        if let value = value as? String { return Double(value) }
        return nil
    }
}

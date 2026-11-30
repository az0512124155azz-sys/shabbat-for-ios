import Foundation
import UserNotifications

enum NotificationScheduler {

    static func refresh() {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: ["observance-erev", "observance-exit"])

        guard ShabbatCore.notifEnabled,
              let snapshot = ShabbatCore.appSnapshot()
        else {
            return
        }

        let now = Date().timeIntervalSince1970 * 1000.0
        let futureEntry = snapshot.events
            .filter { $0.entryEpoch > 0 && Double($0.entryEpoch) - 3 * 60 * 60 * 1000 > now + 60_000 }
            .min { $0.entryEpoch < $1.entryEpoch }

        let futureExit = snapshot.events
            .filter { $0.exitEpoch > 0 && Double($0.exitEpoch) + 10 * 60 * 1000 > now + 60_000 }
            .min { $0.exitEpoch < $1.exitEpoch }

        if let event = futureEntry {
            let fire = Date(timeIntervalSince1970: Double(event.entryEpoch) / 1000.0)
                .addingTimeInterval(-3 * 60 * 60)
            let copy = erevCopy(event: event.title, time: event.entry)
            schedule(
                id: "observance-erev",
                title: copy.0,
                body: copy.1,
                at: fire,
                timeZoneID: snapshot.timezone
            )
        }

        if let event = futureExit {
            let fire = Date(timeIntervalSince1970: Double(event.exitEpoch) / 1000.0)
                .addingTimeInterval(10 * 60)
            let copy = motzaeiCopy(event: event.title)
            schedule(
                id: "observance-exit",
                title: copy.0,
                body: copy.1,
                at: fire,
                timeZoneID: snapshot.timezone
            )
        }
    }

    static func disablePendingOnly() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["observance-erev", "observance-exit"])
    }


    private static let hanukkahPrefix = "hanukkah-"
    private static let foregroundPresentation = HanukkahForegroundPresentation()

    static func installHanukkahForegroundPresentation() {
        UNUserNotificationCenter.current().delegate = foregroundPresentation
    }

    private final class HanukkahForegroundPresentation: NSObject, UNUserNotificationCenterDelegate {
        func userNotificationCenter(
            _ center: UNUserNotificationCenter, willPresent notification: UNNotification,
            withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
        ) {
            let request = notification.request.identifier
            guard ShabbatCore.hanukkahEnabled,
                  let day = ShabbatCore.hanukkahDay(at: Date()), day.night <= 8,
                  request == NotificationScheduler.hanukkahPrefix + day.date else {
                // Preserve the app's previous default: no regular Shabbat
                // alert while the app is already in the foreground.
                completionHandler([])
                return
            }
            completionHandler([.banner, .list, .sound])
        }
    }
    private static var hanukkahRefreshTask: Task<Void, Never>?
    private static var hanukkahFetchTask: Task<Void, Never>?
    private static var hanukkahFetchKey: String?
    private static var toggleToken = UUID()

    // This is independent of the opt-in for regular Shabbat reminders.
    static func setHanukkahEnabled(_ enabled: Bool, completion: @escaping (Bool) -> Void) {
        let token = UUID()
        toggleToken = token
        guard enabled else {
            ShabbatCore.hanukkahEnabled = false
            refreshHanukkah()
            completion(false)
            return
        }
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            DispatchQueue.main.async {
                guard token == toggleToken else { return }
                ShabbatCore.hanukkahEnabled = granted
                refreshHanukkah()
                completion(granted)
            }
        }
    }

    static func refreshHanukkah() {
        hanukkahRefreshTask?.cancel()
        hanukkahRefreshTask = Task { @MainActor in
            let center = UNUserNotificationCenter.current()
            let settings = await center.notificationSettings()
            let permitted = [.authorized, .provisional, .ephemeral].contains(settings.authorizationStatus)
            let pending = await center.pendingNotificationRequests().filter { $0.identifier.hasPrefix(hanukkahPrefix) }
            let now = Date()
            if ShabbatCore.hanukkahDay(at: now) == nil || !ShabbatCore.hanukkahEnabled {
                let delivered = await center.deliveredNotifications().filter { $0.request.identifier.hasPrefix(hanukkahPrefix) }
                if !Task.isCancelled {
                    center.removeDeliveredNotifications(withIdentifiers: delivered.map { $0.request.identifier })
                }
            }
            guard !Task.isCancelled else { return }
            if !permitted || !ShabbatCore.hanukkahEnabled {
                center.removePendingNotificationRequests(withIdentifiers: pending.map { $0.identifier })
                return
            }

            let location = ShabbatCore.hanukkahLocation()
            let language = ShabbatCore.language
            let desired = ShabbatCore.hanukkahSeasons(around: now).flatMap { $0 }.compactMap { day -> (ShabbatCore.HanukkahDay, Date)? in
                guard day.night <= 8, let time = day.time,
                      time > now.addingTimeInterval(2), time >= day.start, time < day.end else { return nil }
                return (day, time)
            }
            let ids = Set(desired.map { hanukkahPrefix + $0.0.date })
            center.removePendingNotificationRequests(withIdentifiers: pending.filter { !ids.contains($0.identifier) }.map { $0.identifier })
            let existing = Dictionary(uniqueKeysWithValues: pending.map { ($0.identifier, $0) })

            for (day, time) in desired {
                guard !Task.isCancelled, ShabbatCore.hanukkahEnabled,
                      ShabbatCore.hanukkahLocation().key == location.key else { return }
                let id = hanukkahPrefix + day.date
                let copy = hanukkahCopy(language: language, night: day.night)
                if let current = existing[id],
                   let trigger = current.trigger as? UNCalendarNotificationTrigger,
                   let next = trigger.nextTriggerDate(), abs(next.timeIntervalSince(time)) < 1,
                   current.content.title == copy.0, current.content.body == copy.1 { continue }
                let content = UNMutableNotificationContent()
                content.title = copy.0
                content.body = copy.1
                content.sound = .default
                // Encode a specific absolute instant so device time-zone changes
                // do not move a selected city's already scheduled candle time.
                var calendar = Calendar(identifier: .gregorian)
                calendar.timeZone = TimeZone(secondsFromGMT: 0)!
                var components = calendar.dateComponents([.year, .month, .day, .hour, .minute, .second], from: time)
                components.calendar = calendar
                components.timeZone = calendar.timeZone
                let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
                if let next = trigger.nextTriggerDate(), abs(next.timeIntervalSince(time)) < 1 {
                    try? await center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
                }
            }
        }
    }

    static func fillHanukkahCalendar(onChange: @escaping () -> Void) {
        let location = ShabbatCore.hanukkahLocation()
        let now = Date()
        let missing = ShabbatCore.hanukkahSeasons(around: now).filter { season in
            season.contains { $0.night <= 8 && $0.end > now && $0.time == nil }
        }
        guard !missing.isEmpty else { return }
        guard hanukkahFetchKey != location.key else { return }
        hanukkahFetchTask?.cancel()
        hanukkahFetchKey = location.key
        hanukkahFetchTask = Task { @MainActor in
            // Only four small windows are fetched, not entire calendar years.
            // 32 dated reminders + 2 existing Shabbat requests fit iOS's queue.
            let downloaded = await withTaskGroup(of: [String: Date].self) { group in
                for season in missing {
                    guard let first = season.first, let last = season.last else { continue }
                    group.addTask { await fetchHanukkahTimes(location, start: first.date, end: last.date) }
                }
                var aggregate: [String: Date] = [:]
                for await dates in group { aggregate.merge(dates, uniquingKeysWith: { _, newer in newer }) }
                return aggregate
            }
            guard !Task.isCancelled else { return }
            hanukkahFetchKey = nil
            hanukkahFetchTask = nil
            if !downloaded.isEmpty, ShabbatCore.mergeHanukkahTimes(downloaded, for: location) {
                refreshHanukkah()
                onChange()
            }
        }
    }

    private static func fetchHanukkahTimes(_ location: ShabbatCore.HanukkahLocation, start: String, end: String) async -> [String: Date] {
        var url = URLComponents(string: "https://www.hebcal.com/hebcal")!
        let params = [
            ("v", "1"), ("cfg", "json"), ("start", start), ("end", end),
            ("geo", "pos"), ("latitude", String(location.lat)), ("longitude", String(location.lon)),
            ("tzid", location.tz), ("i", location.isIsrael ? "on" : "off"),
            ("b", String(location.candleOffset)), ("M", "on"), ("c", "on"), ("maj", "on"),
            ("min", "on"), ("leyning", "off")
        ]
        url.queryItems = params.map { URLQueryItem(name: $0.0, value: $0.1) }
        guard let requestURL = url.url else { return [:] }
        let request = URLRequest(url: requestURL, timeoutInterval: 12)
        guard let (data, response) = try? await URLSession.shared.data(for: request),
              (response as? HTTPURLResponse)?.statusCode == 200,
              let output = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let items = output["items"] as? [[String: Any]] else { return [:] }
        let iso = ISO8601DateFormatter()
        var results: [String: Date] = [:]
        for item in items {
            guard (item["category"] as? String) == "holiday",
                  let link = item["link"] as? String,
                  let destination = URL(string: link),
                  ["hebcal.com", "www.hebcal.com"].contains(destination.host ?? ""),
                  destination.path.range(of: #"^/h/chanukah(?:-[0-9]{4})?$"#,
                                         options: .regularExpression) != nil,
                  let rawDate = item["date"] as? String,
                  let fire = iso.date(from: rawDate) else { continue }
            results[String(rawDate.prefix(10))] = fire
        }
        return results
    }

    private static func hanukkahCopy(language: String, night: Int) -> (String, String) {
        switch language {
        case "en": return ("Hanukkah · Night \(night)", "You can start lighting Hanukkah candles now.")
        case "fr": return ("Hanoucca · Soir \(night)", "Vous pouvez maintenant allumer les bougies de Hanoucca.")
        default:
            let ordinals = ["ראשון", "שני", "שלישי", "רביעי", "חמישי", "שישי", "שביעי", "שמיני"]
            return ("חנוכה · נר \(ordinals[night - 1])", "אפשר להתחיל להדליק נרות עכשיו")
        }
    }

    private static func erevCopy(event: String, time: String) -> (String, String) {
        switch ShabbatCore.language {
        case "en":
            return (
                "🕯️ \(event)",
                "\(event) begins today at \(time). About three hours remain — time to get ready ✨"
            )
        case "fr":
            return (
                "🕯️ \(event)",
                "\(event) commence aujourd’hui à \(time). Il reste environ trois heures pour se préparer ✨"
            )
        default:
            return (
                "🕯️ \(event)",
                "זמן כניסת \(event) היום בשעה \(time). נותרו כשלוש שעות — זמן להתארגן ✨"
            )
        }
    }

    private enum ExitEventKind {
        case shabbat
        case holiday
        case combined
    }

    private static func exitEventKind(_ event: String) -> ExitEventKind {
        let normalized = event
            .folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current)
            .lowercased()

        let isShabbat =
            normalized.contains("שבת") ||
            normalized.contains("shabbat") ||
            normalized.contains("chabbat")

        let isCombined = isShabbat && event.contains("+")
        if isCombined { return .combined }
        return isShabbat ? .shabbat : .holiday
    }

    private static func motzaeiCopy(event: String) -> (String, String) {
        switch (ShabbatCore.language, exitEventKind(event)) {
        case ("en", .shabbat):
            return (
                "⭐ Shabbat has ended",
                "Shabbat has ended. Shavua Tov!"
            )
        case ("en", .combined):
            return (
                "⭐ Shabbat and holiday have ended",
                "\(event) has ended. Wishing you a wonderful and blessed week!"
            )
        case ("en", .holiday):
            return (
                "⭐ \(event) has ended",
                "\(event) has ended."
            )

        case ("fr", .shabbat):
            return (
                "⭐ Fin du Chabbat",
                "Le Chabbat est terminé. Chavoua Tov !"
            )
        case ("fr", .combined):
            return (
                "⭐ Fin du Chabbat et de la fête",
                "\(event) est terminé. Nous vous souhaitons une excellente semaine !"
            )
        case ("fr", .holiday):
            return (
                "⭐ Fin de \(event)",
                "\(event) est terminé."
            )

        case (_, .shabbat):
            return (
                "⭐ צאת השבת",
                "השבת הסתיימה. שבוע טוב ומבורך!"
            )
        case (_, .combined):
            return (
                "⭐ צאת שבת והחג",
                "\(event) הסתיימו. שבוע טוב ומבורך!"
            )
        case (_, .holiday):
            return (
                "⭐ צאת \(event)",
                "\(event) הסתיים."
            )
        }
    }

    private static func schedule(
        id: String,
        title: String,
        body: String,
        at date: Date,
        timeZoneID: String
    ) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default

        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: timeZoneID) ?? .current
        var components = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        components.timeZone = calendar.timeZone

        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        UNUserNotificationCenter.current().add(
            UNNotificationRequest(identifier: id, content: content, trigger: trigger)
        )
    }

    static func enable(completion: @escaping (Bool) -> Void) {
        UNUserNotificationCenter.current().requestAuthorization(
            options: [.alert, .sound, .badge]
        ) { granted, _ in
            DispatchQueue.main.async {
                ShabbatCore.notifEnabled = granted
                if granted { refresh() }
                completion(granted)
            }
        }
    }

    static func disable() {
        ShabbatCore.notifEnabled = false
        disablePendingOnly()
    }
}

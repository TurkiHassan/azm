import Foundation
import UserNotifications

/// Local notifications, nothing from a server:
///  - a morning reminder on each training day that names the day's workout,
///  - a "rest is over" alert when the rest timer ends while the app is in the background.
@MainActor
final class Reminders: NSObject, UNUserNotificationCenterDelegate {
    static let shared = Reminders()
    private let center = UNUserNotificationCenter.current()
    private let dailyPrefix = "azm.daily."
    private let restID = "azm.rest"

    func install() { center.delegate = self }

    /// Asks once. Returns whether alerts are allowed.
    func requestPermission() async -> Bool {
        (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }

    /// The rest alert needs permission, and it was only ever asked for by the morning-reminder
    /// switch, so most people never granted it. Ask the first time a workout starts (iOS shows
    /// the prompt once; later calls do nothing).
    func askBeforeFirstRest() {
        guard !QA.flag("-nosave") else { return }
        Task {
            guard await center.notificationSettings().authorizationStatus == .notDetermined else { return }
            _ = await requestPermission()
        }
    }

    /// Rebuilds the weekly reminders from the current plan, time and language.
    func reschedule(_ store: AzmStore) {
        let ids = (1...7).map { dailyPrefix + "\($0)" }
        center.removePendingNotificationRequests(withIdentifiers: ids)
        guard store.remindersOn else { return }
        for (weekday, rid) in store.plan.schedule {
            guard let r = store.routine(rid) else { continue }
            let content = UNMutableNotificationContent()
            content.title = T("تمرين اليوم: \(r.title)", "Today: \(r.title)")
            content.body = T("\(r.slots.count) تمارين · نحو \(r.minutes) دقيقة. أوزانك جاهزة من آخر حصة.",
                             "\(r.slots.count) moves · about \(r.minutes) min. Your weights are ready from last time.")
            content.sound = .default
            content.threadIdentifier = "azm.daily"
            var when = DateComponents()
            when.weekday = weekday
            when.hour = store.reminderMinutes / 60
            when.minute = store.reminderMinutes % 60
            let request = UNNotificationRequest(identifier: dailyPrefix + "\(weekday)", content: content,
                                                trigger: UNCalendarNotificationTrigger(dateMatching: when, repeats: true))
            center.add(request)
        }
    }

    /// One alert at the end of a rest, replaced whenever the rest changes.
    func scheduleRestEnd(at date: Date?, next: String?) {
        center.removePendingNotificationRequests(withIdentifiers: [restID])
        guard let date, date.timeIntervalSinceNow > 1 else { return }
        let content = UNMutableNotificationContent()
        content.title = T("انتهت الاستراحة", "Rest is over")
        content.body = next.map { T("المجموعة التالية: \($0)", "Next set: \($0)") } ?? T("حان وقت المجموعة التالية", "Time for your next set")
        content.sound = .default
        content.interruptionLevel = .timeSensitive
        center.add(UNNotificationRequest(identifier: restID, content: content,
                                         trigger: UNTimeIntervalNotificationTrigger(timeInterval: date.timeIntervalSinceNow, repeats: false)))
    }

    /// True while the rest dock is on screen: it rings itself, so the banner would be a double.
    var restDockVisible = false

    // The rest alert is hidden only when the dock is showing; anywhere else in the app (Home,
    // a podcast, Settings) it shows as a banner. Morning reminders always show.
    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification) async
        -> UNNotificationPresentationOptions {
        guard notification.request.identifier == "azm.rest" else { return [.banner, .sound] }
        let docked = await MainActor.run { self.restDockVisible }
        return docked ? [] : [.banner, .sound]
    }
}

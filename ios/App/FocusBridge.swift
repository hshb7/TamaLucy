import ActivityKit
import UIKit
import UserNotifications
import WidgetKit

/// Everything the web app asks the iPhone to do (see src/native.ts).
@MainActor
final class FocusBridge {
    private weak var host: UIViewController?
    private let screenTime = ScreenTime()

    init(host: UIViewController) {
        self.host = host
    }

    func handle(_ cmd: String, _ body: [String: Any]) async -> Any {
        switch cmd {
        case "focus.start": return await startFocus(body)
        case "focus.end": return endFocus(done: body["reason"] as? String == "done")
        case "focus.broke": return takeBrokeAt()
        case "blocking.status": return screenTime.status()
        case "blocking.choose": return await screenTime.choose(from: host)
        case "widget.update": return updateWidget(body)
        case "haptic": haptic(body["style"] as? String ?? "light"); return true
        default:
            // a sign-in sheet, her calendar, her music, the fox's reminders
            if let r = await AuthSession.handle(cmd, body) { return r }
            if let r = await CalendarBridge.handle(cmd, body) { return r }
            if let r = await MusicBridge.handle(cmd, body) { return r }
            if let r = await Reminders.handle(cmd, body) { return r }
            return NSNull()
        }
    }

    // MARK: - focus sessions

    /// A session started (or its end moved): Dynamic Island, blocked apps, "time's up" notification.
    private func startFocus(_ body: [String: Any]) async -> Bool {
        guard let endsMs = (body["endsAt"] as? NSNumber)?.doubleValue,
              let startedMs = (body["startedAt"] as? NSNumber)?.doubleValue else { return false }
        let endsAt = Date(timeIntervalSince1970: endsMs / 1000)
        let startedAt = Date(timeIntervalSince1970: startedMs / 1000)
        guard endsAt > .now else { return false }
        let fox = body["fox"] as? String ?? "your fox"
        let label = body["label"] as? String ?? ""

        // the home screen widget (and the Screen Time extensions) read the session from the App Group
        FocusNow(startedAt: startedAt, endsAt: endsAt, label: label, fox: fox).save()
        WidgetCenter.shared.reloadAllTimelines()
        UIApplication.shared.isIdleTimerDisabled = true

        showInDynamicIsland(fox: fox, label: label, startedAt: startedAt, endsAt: endsAt)
        screenTime.block(until: endsAt)
        await scheduleTimesUp(fox: fox, at: endsAt)
        return true
    }

    /// The session is over (done, given up, or failed): unblock everything.
    private func endFocus(done: Bool) -> Bool {
        UIApplication.shared.isIdleTimerDisabled = false
        screenTime.unblock()
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [Shared.timesUpNotification])
        FocusNow.clear()
        WidgetCenter.shared.reloadAllTimelines()
        for activity in Activity<FocusAttributes>.activities {
            let state = FocusAttributes.ContentState(endsAt: activity.content.state.endsAt, done: done)
            // a finished session stays on the lock screen a little while; anything else goes right away
            let dismissal: ActivityUIDismissalPolicy = done ? .after(.now.addingTimeInterval(15 * 60)) : .immediate
            Task { await activity.end(ActivityContent(state: state, staleDate: nil), dismissalPolicy: dismissal) }
        }
        return true
    }

    /// When she tapped "use it anyway" on a blocked app (ms since 1970), or 0. Reading it clears it.
    private func takeBrokeAt() -> Double {
        let shared = Shared.defaults
        let at = shared.double(forKey: Shared.Key.brokeAt)
        shared.removeObject(forKey: Shared.Key.brokeAt)
        return at * 1000
    }

    // MARK: - Dynamic Island

    private func showInDynamicIsland(fox: String, label: String, startedAt: Date, endsAt: Date) {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        let content = ActivityContent(state: FocusAttributes.ContentState(endsAt: endsAt, done: false), staleDate: endsAt.addingTimeInterval(60))
        let activities = Activity<FocusAttributes>.activities
        if let same = activities.first(where: { $0.attributes.startedAt == startedAt }) {
            // same session, the end moved (the timer was paused)
            Task { await same.update(content) }
            return
        }
        for old in activities {
            Task { await old.end(nil, dismissalPolicy: .immediate) }
        }
        _ = try? Activity.request(
            attributes: FocusAttributes(foxName: fox, label: label, startedAt: startedAt),
            content: content,
            pushType: nil
        )
    }

    // MARK: - her home screen widget

    /// New words or pictures for the widget (her style, today's focus...): keep them and redraw it.
    private func updateWidget(_ body: [String: Any]) -> Bool {
        guard let card = body["card"] as? [String: Any], FoxCardStore.save(card) else { return false }
        WidgetCenter.shared.reloadAllTimelines()
        return true
    }

    // MARK: - little things

    private func scheduleTimesUp(fox: String, at date: Date) async {
        let center = UNUserNotificationCenter.current()
        _ = try? await center.requestAuthorization(options: [.alert, .sound])
        let content = UNMutableNotificationContent()
        content.title = "time’s up! \(fox) is so proud of you"
        content.body = "come back to \(fox) for your reward ✿"
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(1, date.timeIntervalSinceNow), repeats: false)
        center.removePendingNotificationRequests(withIdentifiers: [Shared.timesUpNotification])
        try? await center.add(UNNotificationRequest(identifier: Shared.timesUpNotification, content: content, trigger: trigger))
    }

    private func haptic(_ style: String) {
        switch style {
        case "success": UINotificationFeedbackGenerator().notificationOccurred(.success)
        case "warning": UINotificationFeedbackGenerator().notificationOccurred(.warning)
        default: UIImpactFeedbackGenerator(style: .light).impactOccurred()
        }
    }
}

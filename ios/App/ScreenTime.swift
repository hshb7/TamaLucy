// Blocking distracting apps with Apple's Screen Time. Only screen-time.yml builds it (the
// SCREEN_TIME flag); without it the web app hears "not available" and hides the option.
import UIKit

#if SCREEN_TIME
import DeviceActivity
import FamilyControls
import ManagedSettings
import SwiftUI

@MainActor
final class ScreenTime {
    private let store = ManagedSettingsStore(named: .focus)

    private func loadSelection() -> FamilyActivitySelection? {
        guard let data = Shared.defaults.data(forKey: Shared.Key.selection) else { return nil }
        return try? JSONDecoder().decode(FamilyActivitySelection.self, from: data)
    }

    private func saveSelection(_ selection: FamilyActivitySelection) {
        Shared.defaults.set(try? JSONEncoder().encode(selection), forKey: Shared.Key.selection)
    }

    private func count(_ s: FamilyActivitySelection?) -> Int {
        guard let s else { return 0 }
        return s.applicationTokens.count + s.categoryTokens.count + s.webDomainTokens.count
    }

    func status() -> [String: Any] {
        [
            "available": true,
            "authorized": AuthorizationCenter.shared.authorizationStatus == .approved,
            "count": count(loadSelection()),
        ]
    }

    /// Screen Time permission (Face ID / passcode, once), then Apple's app picker.
    func choose(from host: UIViewController?) async -> [String: Any] {
        if AuthorizationCenter.shared.authorizationStatus != .approved {
            do {
                try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
            } catch {
                return status()
            }
        }
        guard let host else { return status() }
        let picked: FamilyActivitySelection? = await withCheckedContinuation { done in
            let sheet = AppPickerSheet(selection: loadSelection() ?? FamilyActivitySelection()) { result in
                host.dismiss(animated: true)
                done.resume(returning: result)
            }
            let controller = UIHostingController(rootView: sheet)
            // it has to end with Cancel or Done, so the continuation always resumes
            controller.isModalInPresentation = true
            host.present(controller, animated: true)
        }
        if let picked { saveSelection(picked) }
        return status()
    }

    /// Lock the apps she chose until the session ends.
    func block(until endsAt: Date) {
        guard AuthorizationCenter.shared.authorizationStatus == .approved,
              let selection = loadSelection(), count(selection) > 0 else { return }
        store.shield.applications = selection.applicationTokens.isEmpty ? nil : selection.applicationTokens
        store.shield.applicationCategories = selection.categoryTokens.isEmpty ? nil : .specific(selection.categoryTokens)
        store.shield.webDomains = selection.webDomainTokens.isEmpty ? nil : selection.webDomainTokens
        store.shield.webDomainCategories = selection.categoryTokens.isEmpty ? nil : .specific(selection.categoryTokens)

        // Safety net: the monitor extension lifts the block when time's up, even if
        // TamaLucy was closed. Screen Time schedules last at least 15 minutes, so a
        // shorter session ends with the "warning" that fires `warning` before the end.
        let start = Date.now
        let end = max(endsAt, start.addingTimeInterval(15 * 60 + 30))
        let warningMinutes = Int(end.timeIntervalSince(endsAt) / 60)
        let calendar = Calendar.current
        let parts: Set<Calendar.Component> = [.year, .month, .day, .hour, .minute, .second]
        let schedule = DeviceActivitySchedule(
            intervalStart: calendar.dateComponents(parts, from: start),
            intervalEnd: calendar.dateComponents(parts, from: end),
            repeats: false,
            warningTime: warningMinutes > 0 ? DateComponents(minute: warningMinutes) : nil
        )
        let center = DeviceActivityCenter()
        center.stopMonitoring([.focus])
        try? center.startMonitoring(.focus, during: schedule)
    }

    /// Lift every block.
    func unblock() {
        store.clearAllSettings()
        DeviceActivityCenter().stopMonitoring([.focus])
    }
}

/// Apple's app picker, with Cancel and Done.
private struct AppPickerSheet: View {
    @State private var selection: FamilyActivitySelection
    let finish: (FamilyActivitySelection?) -> Void

    init(selection: FamilyActivitySelection, finish: @escaping (FamilyActivitySelection?) -> Void) {
        _selection = State(initialValue: selection)
        self.finish = finish
    }

    var body: some View {
        NavigationStack {
            FamilyActivityPicker(selection: $selection)
                .navigationTitle("apps to block while you focus")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Cancel") { finish(nil) } }
                    ToolbarItem(placement: .confirmationAction) { Button("Done") { finish(selection) } }
                }
        }
    }
}
#else
@MainActor
final class ScreenTime {
    func status() -> [String: Any] { ["available": false, "authorized": false, "count": 0] }
    func choose(from host: UIViewController?) async -> [String: Any] { status() }
    func block(until endsAt: Date) {}
    func unblock() {}
}
#endif

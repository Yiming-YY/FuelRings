import Foundation
import FuelRingsCore
import UserNotifications

@MainActor
final class QuotaNotificationManager {
    private let evaluator = QuotaAlertEvaluator()

    private var isRunningInAppBundle: Bool {
        Bundle.main.bundleURL.pathExtension == "app"
    }

    func requestAuthorizationIfNeeded() async -> Bool {
        guard isRunningInAppBundle else { return false }
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        switch settings.authorizationStatus {
        case .authorized, .provisional:
            return true
        case .denied:
            return false
        case .notDetermined:
            return (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
        @unknown default:
            return false
        }
    }

    func process(snapshot: QuotaSnapshot, settings: WidgetSettings) {
        let events = evaluator.evaluate(snapshot: snapshot, settings: settings, now: snapshot.fetchedAt)
        guard !events.isEmpty, isRunningInAppBundle else { return }

        Task { @MainActor in
            let center = UNUserNotificationCenter.current()
            let notifSettings = await center.notificationSettings()
            let allowed = (notifSettings.authorizationStatus == .authorized
                || notifSettings.authorizationStatus == .provisional)
            guard allowed else { return }

            for event in events {
                let content = UNMutableNotificationContent()
                content.title = event.title
                content.body = event.body
                content.sound = .default

                let request = UNNotificationRequest(
                    identifier: event.id,
                    content: content,
                    trigger: nil
                )
                try? await center.add(request)
            }
        }
    }
}

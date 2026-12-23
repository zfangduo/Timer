import Foundation
import UIKit
import UserNotifications

/// Routes notification taps into the app's deep-link handling.
final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    var openURL: ((URL) -> Void)? {
        didSet {
            if let pendingURL, let openURL {
                openURL(pendingURL)
                self.pendingURL = nil
            }
        }
    }

    private var pendingURL: URL?

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        return true
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse
    ) async {
        guard let raw = response.notification.request.content.userInfo["url"] as? String,
              let url = URL(string: raw) else { return }
        if let openURL {
            openURL(url)
        } else {
            pendingURL = url
        }
    }
}

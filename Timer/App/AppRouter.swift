import CoreKit
import Foundation
import Observation

/// App-level navigation state: the list → detail stack and app-wide sheets.
@Observable
final class AppRouter {
    /// The app's router, also reached by App Intents that open the app.
    static let shared = AppRouter()

    enum Sheet: Identifiable, Hashable {
        case newEvent(EventTemplate?)
        case editEvent(UUID)
        case paywall

        var id: Self { self }
    }

    var path: [UUID] = []
    var sheet: Sheet?

    func handle(_ url: URL) {
        guard let link = DeepLink(url: url) else { return }
        switch link {
        case .event(let id):
            sheet = nil
            path = [id]
        case .newEvent:
            sheet = .newEvent(nil)
        case .pro:
            sheet = .paywall
        }
    }

    /// Opens the editor, or the paywall once the free limit is reached.
    func presentNewEvent(canCreate: Bool, template: EventTemplate? = nil) {
        sheet = canCreate ? .newEvent(template) : .paywall
    }
}

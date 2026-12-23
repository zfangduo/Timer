import Foundation

/// URLs understood by the app, e.g. `milestone://event/<uuid>` from a widget tap.
public enum DeepLink: Equatable, Sendable {
    case event(UUID)
    case newEvent
    case pro

    public static let scheme = "milestone"

    public init?(url: URL) {
        guard url.scheme == Self.scheme else { return nil }
        let segments = url.pathComponents.filter { $0 != "/" }
        switch url.host() {
        case "event":
            guard let raw = segments.first, let id = UUID(uuidString: raw) else { return nil }
            self = .event(id)
        case "new":
            self = .newEvent
        case "pro":
            self = .pro
        default:
            return nil
        }
    }

    public var url: URL {
        let path = switch self {
        case .event(let id): "event/\(id.uuidString)"
        case .newEvent: "new"
        case .pro: "pro"
        }
        return URL(string: "\(Self.scheme)://\(path)")!
    }
}

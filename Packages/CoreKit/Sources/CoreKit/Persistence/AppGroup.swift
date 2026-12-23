import Foundation

/// Identifiers shared by the app and its widget extension.
public enum AppGroup {
    public static let identifier = "group.com.van.ownbmt.Timer"
    public static let cloudKitContainer = "iCloud.com.van.ownbmt.Timer"

    /// False for builds signed without the App Group entitlement.
    public static var isAvailable: Bool {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: identifier) != nil
    }

    /// Falls back to `.standard` when the App Group entitlement is missing (e.g. unsigned builds).
    public static var defaults: UserDefaults {
        isAvailable ? (UserDefaults(suiteName: identifier) ?? .standard) : .standard
    }
}

/// Free-tier limits and the Pro product.
public enum ProAccess {
    public static let lifetimeProductID = "com.van.ownbmt.Timer.lifetime"
    public static let freeEventLimit = 3
    public static let freeAccentCount = 3

    private static let unlockedKey = "pro.unlocked"

    /// Cached entitlement so the widget process can gate Pro styles without StoreKit.
    public static var isUnlocked: Bool {
        get { AppGroup.defaults.bool(forKey: unlockedKey) }
        set { AppGroup.defaults.set(newValue, forKey: unlockedKey) }
    }
}

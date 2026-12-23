import Foundation
import SwiftData

public enum SharedModelContainer {
    public static let schema = Schema([CountdownEvent.self, EventMemory.self])

    /// Builds the container shared by the app and widget through the App Group.
    ///
    /// Degrades instead of crashing: CloudKit → local App Group store → app-private store.
    /// The widget passes `cloudSync: false`; only the app process should mirror to iCloud.
    public static func make(cloudSync: Bool) -> ModelContainer {
        var candidates: [ModelConfiguration] = []
        // SwiftData traps rather than throws when the App Group entitlement is missing.
        if AppGroup.isAvailable {
            if cloudSync {
                candidates.append(ModelConfiguration(
                    schema: schema,
                    groupContainer: .identifier(AppGroup.identifier),
                    cloudKitDatabase: .private(AppGroup.cloudKitContainer)
                ))
            }
            candidates.append(ModelConfiguration(
                schema: schema,
                groupContainer: .identifier(AppGroup.identifier),
                cloudKitDatabase: .none
            ))
        }
        candidates.append(ModelConfiguration(
            schema: schema,
            groupContainer: .none,
            cloudKitDatabase: .none
        ))

        for configuration in candidates {
            if let container = try? ModelContainer(for: schema, configurations: configuration) {
                return container
            }
        }
        return inMemory()
    }

    public static func inMemory() -> ModelContainer {
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        do {
            return try ModelContainer(for: schema, configurations: configuration)
        } catch {
            fatalError("Unable to create an in-memory ModelContainer: \(error)")
        }
    }
}

import Foundation
import SwiftData

/// A note or photo attached to an event, shown on the detail timeline.
@Model
public final class EventMemory {
    public var id: UUID = UUID()
    public var text: String = ""
    @Attribute(.externalStorage) public var photo: Data?
    public var createdAt: Date = Date.now
    public var event: CountdownEvent?

    public init(text: String, photo: Data? = nil, createdAt: Date = .now) {
        self.id = UUID()
        self.text = text
        self.photo = photo
        self.createdAt = createdAt
    }
}

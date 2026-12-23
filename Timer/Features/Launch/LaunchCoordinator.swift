import Foundation
import Observation
import SwiftUI

/// Shared between the launch overlay and the home "Next up" card: the card reports where its
/// title and number sit, the overlay lands its copies exactly there, then hands over.
@MainActor
@Observable
final class LaunchCoordinator {
    enum Phase: Int, Comparable {
        /// Pixel-identical to the static `UILaunchScreen`.
        case still
        /// Coral and gold light blooms from under the Dynamic Island; the mark swells to 1.04×.
        case dawn
        /// The mark floats away and the number rolls up to today's count.
        case counting
        /// Title and number glide into the card while the backdrop dissolves.
        case landing
        case done

        static func < (lhs: Phase, rhs: Phase) -> Bool { lhs.rawValue < rhs.rawValue }
    }

    struct CardGeometry: Equatable {
        var eventID: UUID
        var title: CGRect
        var hero: CGRect
    }

    private(set) var phase: Phase = .still
    let snapshot: LaunchSnapshot?
    /// Window-space frames of the visible "Next up" card.
    var card: CardGeometry?

    init() {
        snapshot = LaunchSnapshot.load()
    }

    var isFinished: Bool { phase == .done }

    /// True while the overlay owns the title and number, so the card hides its own copies.
    func covers(_ eventID: UUID) -> Bool {
        phase != .done && snapshot?.eventID == eventID
    }

    /// The overlay can only land when the card on screen is the event it has been showing.
    var canLand: Bool {
        guard let snapshot, let card else { return false }
        return card.eventID == snapshot.eventID && !card.hero.isEmpty
    }

    func advance(to phase: Phase) {
        guard phase > self.phase else { return }
        self.phase = phase
    }
}

extension EnvironmentValues {
    @Entry var launchCoordinator: LaunchCoordinator?
}

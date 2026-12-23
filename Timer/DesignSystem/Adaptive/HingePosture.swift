import SwiftUI
import UIKit

/// Fold state of the device (iPhone Duo). `.unavailable` on devices without a hinge.
enum HingePosture: Equatable {
    case unavailable
    case closed
    case partiallyOpen
    case fullyOpen
}

extension EnvironmentValues {
    @Entry var hingePosture: HingePosture = .unavailable
}

extension View {
    /// Observes the hinge with `UIHingeInteraction` and publishes it as `\.hingePosture`.
    func tracksHingePosture() -> some View {
        modifier(HingePostureModifier())
    }
}

private struct HingePostureModifier: ViewModifier {
    @State private var posture = HingePosture.unavailable

    func body(content: Content) -> some View {
        content
            .environment(\.hingePosture, posture)
            .background {
                HingeInteractionView { newValue in
                    if posture != newValue {
                        withAnimation(Theme.Motion.standard) { posture = newValue }
                    }
                }
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
    }
}

private struct HingeInteractionView: UIViewRepresentable {
    let onChange: (HingePosture) -> Void

    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        view.isUserInteractionEnabled = false
        if #available(iOS 27.1, *) {
            view.addInteraction(UIHingeInteraction { _, update in
                onChange(HingePosture(update.hinge))
            })
        }
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {}
}

@available(iOS 27.1, *)
private extension HingePosture {
    init(_ hinge: UIHinge?) {
        guard let hinge else {
            self = .unavailable
            return
        }
        switch hinge.status {
        case .closed: self = .closed
        case .partiallyOpen: self = .partiallyOpen
        case .fullyOpen: self = .fullyOpen
        default: self = .unavailable
        }
    }
}

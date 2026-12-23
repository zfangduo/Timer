import SwiftUI

/// Press to 0.97 with a light tap, spring back on release. Shared by cards and buttons.
struct PressableCardStyle: ButtonStyle {
    var scale: CGFloat = 0.97

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? scale : 1)
            .animation(Theme.Motion.press, value: configuration.isPressed)
            .sensoryFeedback(.impact(flexibility: .soft, intensity: 0.6), trigger: configuration.isPressed) { _, isPressed in
                isPressed
            }
    }
}

extension ButtonStyle where Self == PressableCardStyle {
    static var pressable: PressableCardStyle { PressableCardStyle() }
}

import SwiftUI

enum LayoutMetrics {
    /// Width from which the app shows list and detail side by side (iPhone Duo unfolded, iPad).
    static let splitMinWidth: CGFloat = 700
    /// Readable width for detail content and sheets on wide screens.
    static let readableWidth: CGFloat = 560
    static let sidebarMinWidth: CGFloat = 340
    static let sidebarMaxWidth: CGFloat = 400
}

extension View {
    /// Caps content at a readable width and centres it.
    func readableWidth(_ width: CGFloat = LayoutMetrics.readableWidth) -> some View {
        frame(maxWidth: width)
            .frame(maxWidth: .infinity)
    }
}

extension EnvironmentValues {
    /// False when the detail is the root of a split view's detail column, where "Back" has nowhere to go.
    @Entry var detailShowsBackButton = true
}

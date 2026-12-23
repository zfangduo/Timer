import CoreKit
import SwiftData
import SwiftUI

/// Picks a stack on narrow screens and a split view on wide ones (iPhone Duo unfolded).
/// Both read `router.path`, so folding or unfolding keeps the open event.
struct RootView: View {
    @Environment(AppRouter.self) private var router
    @State private var isWide = false

    var body: some View {
        @Bindable var router = router

        Group {
            if isWide {
                SplitRootView()
            } else {
                StackRootView()
            }
        }
        .onGeometryChange(for: Bool.self) { proxy in
            proxy.size.width >= LayoutMetrics.splitMinWidth
        } action: { newValue in
            isWide = newValue
        }
        .tracksHingePosture()
        .tint(Palette.coral)
        .sheet(item: $router.sheet) { sheet in
            switch sheet {
            case .newEvent(let template):
                EventEditorView(mode: .create, template: template)
            case .editEvent(let id):
                EventEditorScreen(eventID: id)
            case .paywall:
                PaywallView()
            }
        }
    }
}

private struct StackRootView: View {
    @Environment(AppRouter.self) private var router
    @Namespace private var zoom

    var body: some View {
        @Bindable var router = router

        NavigationStack(path: $router.path) {
            EventListView(zoomNamespace: zoom)
                .navigationDestination(for: UUID.self) { id in
                    EventDetailScreen(eventID: id)
                        .zoomNavigationTransition(id: id, in: zoom)
                }
        }
    }
}

private struct SplitRootView: View {
    @Environment(AppRouter.self) private var router
    @Environment(\.hingePosture) private var hinge
    @State private var columnVisibility = NavigationSplitViewVisibility.all

    var body: some View {
        GeometryReader { proxy in
            NavigationSplitView(columnVisibility: $columnVisibility) {
                EventListView(selectedEventID: router.path.last) { id in
                    router.path = [id]
                }
                .navigationSplitViewColumnWidth(sidebarWidth(in: proxy))
            } detail: {
                NavigationStack {
                    if let id = router.path.last {
                        EventDetailScreen(eventID: id)
                            .id(id)
                    } else {
                        DetailPlaceholder()
                    }
                }
                .environment(\.detailShowsBackButton, false)
            }
            .navigationSplitViewStyle(.balanced)
        }
    }

    /// Half-open like a book, the columns meet exactly at the fold so nothing sits on the crease.
    private func sidebarWidth(in proxy: GeometryProxy) -> CGFloat {
        let insets = proxy.safeAreaInsets
        let fullWidth = proxy.size.width + insets.leading + insets.trailing
        if hinge == .partiallyOpen {
            return fullWidth / 2 - insets.leading
        }
        return min(LayoutMetrics.sidebarMaxWidth, max(LayoutMetrics.sidebarMinWidth, proxy.size.width * 0.42))
    }
}

private struct DetailPlaceholder: View {
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "hourglass")
                .font(.system(size: 44, weight: .light))
                .foregroundStyle(Palette.gold)
                .symbolEffect(.pulse, options: .repeating)
            Text("Pick a day to count")
                .font(.serifAccent(22))
                .foregroundStyle(Palette.ink)
            Text("Choose an event from the list.")
                .font(.supporting)
                .foregroundStyle(Palette.muted)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Palette.paper.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
    }
}

#Preview {
    RootView()
        .previewEnvironment()
}

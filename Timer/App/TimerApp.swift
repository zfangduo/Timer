//
//  TimerApp.swift
//  Timer
//
//  Created by Mac on 2026/12/23.
//

import CoreKit
import CoreSpotlight
import SwiftData
import SwiftUI
import WidgetKit

@main
struct TimerApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @Environment(\.scenePhase) private var scenePhase

    private let container: ModelContainer
    @State private var router = AppRouter.shared
    @State private var proStore = ProStore()
    @State private var eventService: EventService
    /// Lives for the process, so warm launches never replay the sequence.
    @State private var launch = LaunchCoordinator()

    init() {
        let container = SharedModelContainer.make(cloudSync: true)
        self.container = container
        SharedStore.register(container)
        #if DEBUG
        PreviewSupport.seedIfRequested(container.mainContext)
        #endif
        _eventService = State(initialValue: EventService(
            context: container.mainContext,
            notifications: NotificationScheduler()
        ))
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .overlay {
                    if !launch.isFinished {
                        LaunchOverlayView(coordinator: launch)
                    }
                }
                .environment(\.launchCoordinator, launch.isFinished ? nil : launch)
                .environment(router)
                .environment(proStore)
                .environment(eventService)
                .onOpenURL { router.handle($0) }
                .onContinueUserActivity(CSSearchableItemActionType) { activity in
                    // iOS 17 Spotlight results; iOS 18 goes through `OpenEventIntent`.
                    guard let raw = activity.userInfo?[CSSearchableItemActivityIdentifier] as? String,
                          let id = UUID(uuidString: raw) else { return }
                    router.handle(DeepLink.event(id).url)
                }
                .task {
                    appDelegate.openURL = { [router] in router.handle($0) }
                    #if DEBUG
                    if let url = PreviewSupport.launchURL { router.handle(url) }
                    if let id = PreviewSupport.launchEventID(in: container.mainContext) { router.path = [id] }
                    if let url = PreviewSupport.launchDeepLink { router.handle(url) }
                    await PreviewSupport.startLiveActivityIfRequested(in: container.mainContext)
                    #endif
                    await proStore.start()
                    await eventService.rescheduleAllReminders()
                    eventService.refreshSystemSurfaces()
                }
        }
        .modelContainer(container)
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .active:
                // The only moment a Live Activity can start without a push server.
                eventService.refreshSystemSurfaces()
            case .background:
                // Picks up edits that arrived through iCloud while the app was open.
                WidgetCenter.shared.reloadAllTimelines()
            default:
                break
            }
        }
    }
}

import SwiftUI
import WidgetKit

@main
struct TimerWidgetBundle: WidgetBundle {
    var body: some Widget {
        SingleEventWidget()
        UpNextWidget()
        AllDaysWidget()
        LockScreenWidget()
        MilestoneBadgeWidget()
        MilestoneLiveActivity()
        if #available(iOS 18.0, *) {
            RecordMomentControl()
            NewEventControl()
        }
    }
}

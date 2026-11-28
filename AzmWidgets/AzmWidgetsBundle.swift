import SwiftUI
import WidgetKit

@main
struct AzmWidgetsBundle: WidgetBundle {
    var body: some Widget {
        TodayWidget()
        SessionLiveActivity()
    }
}

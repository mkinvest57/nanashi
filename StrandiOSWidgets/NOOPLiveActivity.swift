import WidgetKit
import SwiftUI
import ActivityKit
import StrandDesign

/// Lock Screen and Island presentations of the active heart-rate stream.
@available(iOS 16.2, *)
struct NOOPLiveActivity: Widget {
    private func presentation(_ context: ActivityViewContext<NOOPActivityAttributes>) -> NanashiPulseData {
        let state = context.state
        return NanashiPulseData(
            bpm: state.bpm, recovery: state.recovery, effort: state.effort, isStale: context.isStale,
            samples: (state.recentPulse ?? []).map { (time: $0.receivedAt, bpm: $0.bpm) })
    }

    var body: some WidgetConfiguration {
        ActivityConfiguration(for: NOOPActivityAttributes.self) { context in
            NanashiPulseBanner(data: presentation(context))
                .activityBackgroundTint(NoopVisualStyle.invertedSurface)
                .activitySystemActionForegroundColor(NoopVisualStyle.onInverted)
                .widgetURL(LiveHeartRateActivityLink.url)
        } dynamicIsland: { context in
            let data = presentation(context)
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    NanashiPulseIslandLeading(data: data)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    NanashiPulseIslandTrailing(data: data)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    NanashiPulseIslandBottom(data: data)
                }
            } compactLeading: {
                NanashiPulseCompactIcon(data: data)
            } compactTrailing: {
                NanashiPulseCompactNumber(data: data)
            } minimal: {
                NanashiPulseCompactIcon(data: data)
            }
            .keylineTint(StrandPalette.liquidHeart)
            .widgetURL(LiveHeartRateActivityLink.url)
        }
    }
}

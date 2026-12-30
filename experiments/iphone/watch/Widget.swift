// The small family renders in the paired Watch Smart Stack. Hide old text
// if iOS stops giving the listening process time to refresh the activity.
import ActivityKit
import SwiftUI
import WidgetKit

private struct Card: View {
    let context: ActivityViewContext<Flight>
    var small = false
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Label(context.isStale ? "Updates paused" : context.state.status,
                  systemImage: context.state.status == "Question" ? "questionmark.bubble.fill" : "airplane")
                .font(.headline).lineLimit(1).minimumScaleFactor(0.75)
            if !context.isStale {
                if !context.state.project.isEmpty {
                    Text(context.state.project).font(.caption.bold()).foregroundStyle(.secondary).lineLimit(1)
                }
                if !context.state.headline.isEmpty {
                    Text(context.state.headline).font(.subheadline).lineLimit(small ? 1 : 2)
                }
            }
        }.frame(maxWidth: .infinity, alignment: .leading).padding(small ? 4 : 14)
    }
}

@available(iOSApplicationExtension 18.0, *)
private struct AdaptiveCard: View {
    @Environment(\.activityFamily) var family
    let context: ActivityViewContext<Flight>
    var body: some View { Card(context: context, small: family == .small) }
}

@main struct PeekPalWidget: Widget {
    var body: some WidgetConfiguration {
        if #available(iOSApplicationExtension 18.0, *) {
            return configuration.supplementalActivityFamilies([.small, .medium])
        } else {
            return configuration
        }
    }

    private var configuration: some WidgetConfiguration {
        ActivityConfiguration(for: Flight.self) { context in
            if #available(iOSApplicationExtension 18.0, *) {
                AdaptiveCard(context: context)
            } else {
                Card(context: context)
            }
        } dynamicIsland: { context in
            let icon = context.isStale ? "pause.fill" : context.state.status == "Question" ? "questionmark.bubble.fill" : "airplane"
            return DynamicIsland {
                DynamicIslandExpandedRegion(.center) { Card(context: context, small: true) }
            } compactLeading: { Image(systemName: icon) }
              compactTrailing: { Text(context.isStale ? "Paused" : context.state.status).font(.caption).lineLimit(1) }
              minimal: { Image(systemName: icon) }
        }
    }
}

import ActivityKit
import WidgetKit
import SwiftUI

struct MajorLiveLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: MajorLiveAttributes.self) { context in
            // Lock Screen / Notification Banner Card (Salatak Pro inspired obsidian card)
            let state = context.state
            VStack(spacing: 10) {
                HStack(alignment: .center, spacing: 12) {
                    Image(systemName: state.iconName)
                        .font(.system(size: 24, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                        .background(Circle().fill(Color.white.opacity(0.12)))

                    VStack(alignment: .leading, spacing: 2) {
                        Text(state.title)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.68))
                        Text(state.primaryValue)
                            .font(.system(size: 22, weight: .bold))
                            .foregroundStyle(.white)
                    }

                    Spacer()

                    VStack(alignment: .trailing, spacing: 2) {
                        if let target = state.targetDate, target > .now {
                            Text(timerInterval: .now...target, countsDown: true)
                                .font(.system(size: 20, weight: .bold, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(.white)
                        } else if !state.secondaryValue.isEmpty {
                            Text(state.secondaryValue)
                                .font(.system(size: 18, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                        }
                        Text(state.detailLine)
                            .font(.system(size: 11))
                            .foregroundStyle(.white.opacity(0.62))
                            .lineLimit(1)
                    }
                }

                if !state.miniItems.isEmpty {
                    Divider().overlay(Color.white.opacity(0.14))
                    HStack(spacing: 6) {
                        ForEach(state.miniItems) { item in
                            VStack(spacing: 2) {
                                Text(item.label)
                                    .font(.system(size: 9, weight: .semibold))
                                    .foregroundStyle(.white.opacity(0.62))
                                Text(item.value)
                                    .font(.system(size: 11, weight: .bold, design: .rounded))
                                    .foregroundStyle(.white)
                            }
                            .frame(maxWidth: .infinity)
                        }
                    }
                }
            }
            .padding(14)
            .environment(\.layoutDirection, state.isArabic ? .rightToLeft : .leftToRight)
            .activityBackgroundTint(Color(red: 0.05, green: 0.06, blue: 0.08))
            .activitySystemActionForegroundColor(.white)

        } dynamicIsland: { context in
            let state = context.state
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    HStack(spacing: 6) {
                        Image(systemName: state.iconName)
                            .foregroundStyle(.white)
                        Text(state.title)
                            .font(.caption.bold())
                            .foregroundStyle(.white.opacity(0.8))
                    }
                }
                DynamicIslandExpandedRegion(.trailing) {
                    if let target = state.targetDate, target > .now {
                        Text(timerInterval: .now...target, countsDown: true)
                            .font(.subheadline.bold())
                            .monospacedDigit()
                            .foregroundStyle(.white)
                    } else {
                        Text(state.secondaryValue)
                            .font(.subheadline.bold())
                            .foregroundStyle(.white)
                    }
                }
                DynamicIslandExpandedRegion(.center) {
                    Text(state.primaryValue)
                        .font(.title3.bold())
                        .foregroundStyle(.white)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text(state.detailLine)
                        .font(.caption2)
                        .foregroundStyle(.white.opacity(0.65))
                }
            } compactLeading: {
                Image(systemName: state.iconName)
                    .foregroundStyle(.white)
            } compactTrailing: {
                if let target = state.targetDate, target > .now {
                    Text(timerInterval: .now...target, countsDown: true)
                        .font(.caption2.bold())
                        .monospacedDigit()
                        .frame(maxWidth: 52)
                } else {
                    Text(state.primaryValue)
                        .font(.caption2.bold())
                        .lineLimit(1)
                }
            } minimal: {
                Image(systemName: state.iconName)
                    .foregroundStyle(.white)
            }
            .keylineTint(.white)
        }
    }
}

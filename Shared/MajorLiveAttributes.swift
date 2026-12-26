import Foundation
import ActivityKit

public struct MajorLiveAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        public var selectedTool: LiveTool
        public var isArabic: Bool
        public var title: String
        public var primaryValue: String
        public var secondaryValue: String
        public var detailLine: String
        public var iconName: String
        /// Optional future date so iOS renders a smooth live countdown timer natively
        public var targetDate: Date?
        /// Compact summary row (e.g., prayer times strip or weather metrics)
        public var miniItems: [MiniMetric]
        public var lastUpdated: Date

        public init(
            selectedTool: LiveTool,
            isArabic: Bool,
            title: String,
            primaryValue: String,
            secondaryValue: String,
            detailLine: String,
            iconName: String,
            targetDate: Date? = nil,
            miniItems: [MiniMetric] = [],
            lastUpdated: Date = .now
        ) {
            self.selectedTool = selectedTool
            self.isArabic = isArabic
            self.title = title
            self.primaryValue = primaryValue
            self.secondaryValue = secondaryValue
            self.detailLine = detailLine
            self.iconName = iconName
            self.targetDate = targetDate
            self.miniItems = miniItems
            self.lastUpdated = lastUpdated
        }
    }

    public struct MiniMetric: Codable, Hashable, Identifiable {
        public var id: String
        public var label: String
        public var value: String

        public init(id: String, label: String, value: String) {
            self.id = id
            self.label = label
            self.value = value
        }
    }

    public var appName: String

    public init(appName: String = "MAJOR LIVE") {
        self.appName = appName
    }
}

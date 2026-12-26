import Foundation
import ActivityKit

@MainActor
final class LiveActivityManager: ObservableObject {
    @Published var isActive: Bool = false
    @Published var statusMessage: String = ""

    private var currentActivity: Activity<MajorLiveAttributes>?

    init() {
        if let existing = Activity<MajorLiveAttributes>.activities.first {
            self.currentActivity = existing
            self.isActive = true
        }
    }

    func startOrUpdate(state: MajorLiveAttributes.ContentState) {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else {
            statusMessage = state.isArabic
                ? "الأنشطة المباشرة معطلة من إعدادات الآيفون"
                : "Live Activities are disabled in iPhone Settings"
            return
        }

        let content = ActivityContent(state: state, staleDate: Date().addingTimeInterval(60 * 15))

        if let existing = currentActivity ?? Activity<MajorLiveAttributes>.activities.first {
            Task {
                await existing.update(content)
                self.currentActivity = existing
                self.isActive = true
                self.statusMessage = state.isArabic ? "تم تحديث شاشة القفل" : "Lock Screen updated"
            }
            return
        }

        do {
            let attributes = MajorLiveAttributes(appName: "MAJOR LIVE")
            let activity = try Activity<MajorLiveAttributes>.request(
                attributes: attributes,
                content: content,
                pushType: nil
            )
            self.currentActivity = activity
            self.isActive = true
            self.statusMessage = state.isArabic ? "تم تفعيل شاشة القفل بنجاح" : "Live Activity started"
        } catch {
            self.statusMessage = error.localizedDescription
        }
    }

    func stop(isArabic: Bool) {
        Task {
            for activity in Activity<MajorLiveAttributes>.activities {
                await activity.end(nil, dismissalPolicy: .immediate)
            }
            self.currentActivity = nil
            self.isActive = false
            self.statusMessage = isArabic ? "تم إيقاف عرض شاشة القفل" : "Live Activity stopped"
        }
    }
}

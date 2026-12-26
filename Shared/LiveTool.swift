import Foundation

public enum LiveTool: String, CaseIterable, Identifiable, Codable, Hashable {
    case clock
    case prayer
    case weather
    case moon
    case worldClock
    case countdown
    case calendar

    public var id: String { rawValue }

    public func title(isArabic: Bool) -> String {
        switch self {
        case .clock:      return isArabic ? "الساعة والتاريخ" : "Clock & Date"
        case .prayer:     return isArabic ? "مواقيت الصلاة" : "Prayer Times"
        case .weather:    return isArabic ? "الطقس" : "Weather"
        case .moon:       return isArabic ? "القمر والفضاء" : "Moon & Space"
        case .worldClock: return isArabic ? "ساعة العالم" : "World Clock"
        case .countdown:  return isArabic ? "عداد الأحداث" : "Event Countdown"
        case .calendar:   return isArabic ? "التقويم الهجري والميلادي" : "Dual Calendar"
        }
    }

    public func shortTitle(isArabic: Bool) -> String {
        switch self {
        case .clock:      return isArabic ? "الساعة" : "Clock"
        case .prayer:     return isArabic ? "الصلاة" : "Prayer"
        case .weather:    return isArabic ? "الطقس" : "Weather"
        case .moon:       return isArabic ? "القمر" : "Moon"
        case .worldClock: return isArabic ? "العالم" : "World"
        case .countdown:  return isArabic ? "الأحداث" : "Events"
        case .calendar:   return isArabic ? "التقويم" : "Calendar"
        }
    }

    public var systemImage: String {
        switch self {
        case .clock:      return "clock.fill"
        case .prayer:     return "building.columns.fill"
        case .weather:    return "cloud.sun.fill"
        case .moon:       return "moon.stars.fill"
        case .worldClock: return "globe"
        case .countdown:  return "timer"
        case .calendar:   return "calendar"
        }
    }

    /// Tools available for Lock Screen Live Activity selection
    public static var lockScreenOptions: [LiveTool] {
        [.prayer, .clock, .weather, .moon, .worldClock, .countdown]
    }
}

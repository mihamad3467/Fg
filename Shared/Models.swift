import Foundation

// MARK: - Prayer Times
public enum PrayerCalculationMethod: Int, CaseIterable, Identifiable, Codable {
    case ummAlQura = 4
    case mwl = 3
    case egyptian = 5
    case isna = 2
    case karachi = 1

    public var id: Int { rawValue }

    public func label(isArabic: Bool) -> String {
        switch self {
        case .ummAlQura: return isArabic ? "أم القرى (مكة)" : "Umm Al-Qura (Makkah)"
        case .mwl:       return isArabic ? "رابطة العالم الإسلامي" : "Muslim World League"
        case .egyptian:  return isArabic ? "الهيئة المصرية" : "Egyptian Authority"
        case .isna:      return isArabic ? "أمريكا الشمالية (ISNA)" : "ISNA"
        case .karachi:   return isArabic ? "جامعة كراتشي" : "Karachi"
        }
    }
}

public struct PrayerEntry: Identifiable, Codable, Hashable {
    public var id: String
    public var nameAr: String
    public var nameEn: String
    public var date: Date
    public var isMainPrayer: Bool

    public func localizedName(isArabic: Bool) -> String {
        isArabic ? nameAr : nameEn
    }
}

public struct PrayerSchedule: Codable, Hashable {
    public var cityName: String
    public var hijriText: String
    public var gregorianText: String
    public var entries: [PrayerEntry]
    public var lastUpdated: Date
    public var isFromAPI: Bool

    public func nextPrayer(from now: Date = .now) -> PrayerEntry? {
        if let upcoming = entries.first(where: { $0.isMainPrayer && $0.date > now }) {
            return upcoming
        }
        // After Isha, next prayer is tomorrow's Fajr (+24h estimate)
        if let fajr = entries.first(where: { $0.id == "fajr" }) {
            return PrayerEntry(
                id: "fajr_next",
                nameAr: fajr.nameAr,
                nameEn: fajr.nameEn,
                date: Calendar.current.date(byAdding: .day, value: 1, to: fajr.date) ?? fajr.date.addingTimeInterval(86400),
                isMainPrayer: true
            )
        }
        return entries.first
    }
}

// MARK: - Weather
public struct HourlyWeather: Identifiable, Codable, Hashable {
    public var id: Date { time }
    public var time: Date
    public var temperature: Double
    public var weatherCode: Int
    public var precipProbability: Int
}

public struct DailyWeather: Identifiable, Codable, Hashable {
    public var id: Date { date }
    public var date: Date
    public var tempMax: Double
    public var tempMin: Double
    public var weatherCode: Int
    public var precipProbability: Int
}

public struct WeatherSnapshot: Codable, Hashable {
    public var cityName: String
    public var temperature: Double
    public var apparentTemperature: Double
    public var humidity: Int
    public var windSpeedKmh: Double
    public var pressureHpa: Double
    public var precipProbability: Int
    public var weatherCode: Int
    public var isDay: Bool
    public var hourly: [HourlyWeather]
    public var daily: [DailyWeather]
    public var lastUpdated: Date
}

// MARK: - Moon & Space
public struct MoonSnapshot: Codable, Hashable {
    public var phaseFraction: Double     // 0...1 (0 new, 0.5 full)
    public var illuminationPercent: Double
    public var ageDays: Double           // 0...29.53
    public var distanceKm: Int
    public var diameterKm: Int
    public var phaseNameAr: String
    public var phaseNameEn: String
    public var moonrise: Date?
    public var moonset: Date?
    public var lastUpdated: Date

    public func phaseName(isArabic: Bool) -> String {
        isArabic ? phaseNameAr : phaseNameEn
    }
}

// MARK: - World Clock
public struct WorldCity: Identifiable, Codable, Hashable {
    public var id: String
    public var nameAr: String
    public var nameEn: String
    public var timeZoneID: String
    public var flag: String

    public init(id: String? = nil, nameAr: String, nameEn: String, timeZoneID: String, flag: String) {
        self.id = id ?? timeZoneID
        self.nameAr = nameAr
        self.nameEn = nameEn
        self.timeZoneID = timeZoneID
        self.flag = flag
    }

    public func localizedName(isArabic: Bool) -> String {
        isArabic ? nameAr : nameEn
    }

    public var timeZone: TimeZone {
        TimeZone(identifier: timeZoneID) ?? .current
    }

    public static let defaults: [WorldCity] = [
        WorldCity(nameAr: "مكة المكرمة", nameEn: "Makkah", timeZoneID: "Asia/Riyadh", flag: "🇸🇦"),
        WorldCity(nameAr: "نيويورك", nameEn: "New York", timeZoneID: "America/New_York", flag: "🇺🇸"),
        WorldCity(nameAr: "لندن", nameEn: "London", timeZoneID: "Europe/London", flag: "🇬🇧"),
        WorldCity(nameAr: "طوكيو", nameEn: "Tokyo", timeZoneID: "Asia/Tokyo", flag: "🇯🇵"),
        WorldCity(nameAr: "دبي", nameEn: "Dubai", timeZoneID: "Asia/Dubai", flag: "🇦🇪"),
    ]

    public static let catalog: [WorldCity] = defaults + [
        WorldCity(nameAr: "الرياض", nameEn: "Riyadh", timeZoneID: "Asia/Riyadh", flag: "🇸🇦"),
        WorldCity(nameAr: "باريس", nameEn: "Paris", timeZoneID: "Europe/Paris", flag: "🇫🇷"),
        WorldCity(nameAr: "القاهرة", nameEn: "Cairo", timeZoneID: "Africa/Cairo", flag: "🇪🇬"),
        WorldCity(nameAr: "إسطنبول", nameEn: "Istanbul", timeZoneID: "Europe/Istanbul", flag: "🇹🇷"),
        WorldCity(nameAr: "الكويت", nameEn: "Kuwait", timeZoneID: "Asia/Kuwait", flag: "🇰🇼"),
        WorldCity(nameAr: "الدوحة", nameEn: "Doha", timeZoneID: "Asia/Qatar", flag: "🇶🇦"),
        WorldCity(nameAr: "سنغافورة", nameEn: "Singapore", timeZoneID: "Asia/Singapore", flag: "🇸🇬"),
        WorldCity(nameAr: "لوس أنجلوس", nameEn: "Los Angeles", timeZoneID: "America/Los_Angeles", flag: "🇺🇸"),
        WorldCity(nameAr: "سيدني", nameEn: "Sydney", timeZoneID: "Australia/Sydney", flag: "🇦🇺"),
    ]
}

// MARK: - Event Countdown
public struct CountdownEvent: Identifiable, Codable, Hashable {
    public var id: UUID
    public var titleAr: String
    public var titleEn: String
    public var targetDate: Date
    public var symbol: String

    public init(id: UUID = UUID(), titleAr: String, titleEn: String, targetDate: Date, symbol: String = "star.fill") {
        self.id = id
        self.titleAr = titleAr
        self.titleEn = titleEn
        self.targetDate = targetDate
        self.symbol = symbol
    }

    public func title(isArabic: Bool) -> String {
        isArabic ? titleAr : titleEn
    }

    public static func seededUpcomingEvents(from now: Date = .now) -> [CountdownEvent] {
        let hijri = Calendar(identifier: .islamicUmmAlQura)
        let greg = Calendar(identifier: .gregorian)
        let currentHijriYear = hijri.component(.year, from: now)

        func nextHijri(month: Int, day: Int) -> Date {
            var comps = DateComponents(year: currentHijriYear, month: month, day: day, hour: 0, minute: 0)
            if let d = hijri.date(from: comps), d > now { return d }
            comps.year = currentHijriYear + 1
            return hijri.date(from: comps) ?? now.addingTimeInterval(86400 * 30)
        }

        let year = greg.component(.year, from: now)
        var summer = DateComponents(year: year, month: 6, day: 21)
        var summerDate = greg.date(from: summer) ?? now.addingTimeInterval(86400 * 120)
        if summerDate <= now {
            summer.year = year + 1
            summerDate = greg.date(from: summer) ?? summerDate
        }

        return [
            CountdownEvent(titleAr: "رمضان المبارك", titleEn: "Ramadan", targetDate: nextHijri(month: 9, day: 1), symbol: "moon.fill"),
            CountdownEvent(titleAr: "عيد الفطر", titleEn: "Eid Al-Fitr", targetDate: nextHijri(month: 10, day: 1), symbol: "sun.and.horizon.fill"),
            CountdownEvent(titleAr: "عيد الأضحى", titleEn: "Eid Al-Adha", targetDate: nextHijri(month: 12, day: 10), symbol: "sparkles"),
            CountdownEvent(titleAr: "بداية الصيف", titleEn: "Summer Solstice", targetDate: summerDate, symbol: "calendar"),
        ].sorted(by: { $0.targetDate < $1.targetDate })
    }
}

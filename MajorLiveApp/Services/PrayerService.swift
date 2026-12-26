import Foundation
import CoreLocation

final class PrayerService {
    private let cacheKey = "cached_prayer_schedule_v1"

    private struct AladhanResponse: Decodable {
        struct DataBody: Decodable {
            struct Timings: Decodable {
                let Fajr: String
                let Sunrise: String
                let Dhuhr: String
                let Asr: String
                let Maghrib: String
                let Isha: String
            }
            struct DateInfo: Decodable {
                struct Hijri: Decodable {
                    let day: String
                    struct Month: Decodable { let ar: String; let en: String }
                    let month: Month
                    let year: String
                }
                struct Gregorian: Decodable { let date: String }
                let hijri: Hijri
                let gregorian: Gregorian
            }
            let timings: Timings
            let date: DateInfo
        }
        let data: DataBody
    }

    func fetchSchedule(
        coordinate: CLLocationCoordinate2D,
        cityName: String,
        method: PrayerCalculationMethod,
        isArabic: Bool
    ) async -> PrayerSchedule {
        let ts = Int(Date().timeIntervalSince1970)
        let urlStr = "https://api.aladhan.com/v1/timings/\(ts)?latitude=\(coordinate.latitude)&longitude=\(coordinate.longitude)&method=\(method.rawValue)"

        if let url = URL(string: urlStr) {
            do {
                var req = URLRequest(url: url, timeoutInterval: 10)
                req.cachePolicy = .reloadIgnoringLocalCacheData
                let (data, resp) = try await URLSession.shared.data(for: req)
                if let http = resp as? HTTPURLResponse, (200...299).contains(http.statusCode) {
                    let decoded = try JSONDecoder().decode(AladhanResponse.self, from: data)
                    let t = decoded.data.timings
                    let h = decoded.data.date.hijri
                    let hijriStr = "\(h.day) \(isArabic ? h.month.ar : h.month.en) \(h.year)"
                    let gregStr = decoded.data.date.gregorian.date

                    let entries: [PrayerEntry] = [
                        .init(id: "fajr",    nameAr: "الفجر",   nameEn: "Fajr",    date: parseTime(t.Fajr),    isMainPrayer: true),
                        .init(id: "sunrise", nameAr: "الشروق",  nameEn: "Sunrise", date: parseTime(t.Sunrise), isMainPrayer: false),
                        .init(id: "dhuhr",   nameAr: "الظهر",   nameEn: "Dhuhr",   date: parseTime(t.Dhuhr),   isMainPrayer: true),
                        .init(id: "asr",     nameAr: "العصر",   nameEn: "Asr",     date: parseTime(t.Asr),     isMainPrayer: true),
                        .init(id: "maghrib", nameAr: "المغرب",  nameEn: "Maghrib", date: parseTime(t.Maghrib), isMainPrayer: true),
                        .init(id: "isha",    nameAr: "العشاء",  nameEn: "Isha",    date: parseTime(t.Isha),    isMainPrayer: true),
                    ]
                    let sched = PrayerSchedule(
                        cityName: cityName,
                        hijriText: hijriStr,
                        gregorianText: gregStr,
                        entries: entries,
                        lastUpdated: .now,
                        isFromAPI: true
                    )
                    AppGroupStore.shared.save(sched, forKey: cacheKey)
                    return sched
                }
            } catch {
                // Fall back to cache or local astronomical calculation
            }
        }

        if let cached = AppGroupStore.shared.load(PrayerSchedule.self, forKey: cacheKey),
           Calendar.current.isDateInToday(cached.lastUpdated) {
            return cached
        }

        return localAstronomicalFallback(coordinate: coordinate, cityName: cityName, isArabic: isArabic)
    }

    private func parseTime(_ raw: String) -> Date {
        let clean = raw.components(separatedBy: " ").first ?? raw
        let parts = clean.split(separator: ":").compactMap { Int($0) }
        var comps = Calendar.current.dateComponents([.year, .month, .day], from: .now)
        comps.hour = parts.count > 0 ? parts[0] : 0
        comps.minute = parts.count > 1 ? parts[1] : 0
        comps.second = 0
        return Calendar.current.date(from: comps) ?? .now
    }

    /// Accurate offline solar calculation fallback (equation of time + declination)
    private func localAstronomicalFallback(coordinate: CLLocationCoordinate2D, cityName: String, isArabic: Bool) -> PrayerSchedule {
        let cal = Calendar.current
        let dayOfYear = Double(cal.ordinality(of: .day, in: .year, for: .now) ?? 1)
        let tzHours = Double(TimeZone.current.secondsFromGMT()) / 3600.0
        let lat = coordinate.latitude * .pi / 180.0
        let lon = coordinate.longitude

        let b = (2.0 * .pi / 365.0) * (dayOfYear - 81.0)
        let eqTimeMin = 9.87 * sin(2 * b) - 7.53 * cos(b) - 1.5 * sin(b)
        let decl = 23.45 * sin(b) * .pi / 180.0
        let solarNoon = 12.0 + tzHours - (lon / 15.0) - (eqTimeMin / 60.0)

        func hourAngle(altDeg: Double) -> Double {
            let alt = altDeg * .pi / 180.0
            let cosH = (sin(alt) - sin(lat) * sin(decl)) / (cos(lat) * cos(decl))
            return acos(max(-1.0, min(1.0, cosH))) * 180.0 / .pi / 15.0
        }

        let haSun = hourAngle(altDeg: -0.833)
        let haFajr = hourAngle(altDeg: -18.5)
        let asrAlt = atan(1.0 / (1.0 + tan(abs(lat - decl)))) * 180.0 / .pi
        let haAsr = hourAngle(altDeg: asrAlt)

        func dateAt(_ hours: Double) -> Date {
            let norm = (hours.truncatingRemainder(dividingBy: 24.0) + 24.0).truncatingRemainder(dividingBy: 24.0)
            let h = Int(norm)
            let m = Int((norm - Double(h)) * 60.0)
            var c = cal.dateComponents([.year, .month, .day], from: .now)
            c.hour = h; c.minute = m; c.second = 0
            return cal.date(from: c) ?? .now
        }

        let hijriFmt = DateFormatter()
        hijriFmt.calendar = Calendar(identifier: .islamicUmmAlQura)
        hijriFmt.locale = Locale(identifier: isArabic ? "ar" : "en")
        hijriFmt.dateFormat = "d MMMM yyyy"

        let gregFmt = DateFormatter()
        gregFmt.dateFormat = "dd-MM-yyyy"

        let entries: [PrayerEntry] = [
            .init(id: "fajr",    nameAr: "الفجر",   nameEn: "Fajr",    date: dateAt(solarNoon - haFajr), isMainPrayer: true),
            .init(id: "sunrise", nameAr: "الشروق",  nameEn: "Sunrise", date: dateAt(solarNoon - haSun),  isMainPrayer: false),
            .init(id: "dhuhr",   nameAr: "الظهر",   nameEn: "Dhuhr",   date: dateAt(solarNoon + 0.05),   isMainPrayer: true),
            .init(id: "asr",     nameAr: "العصر",   nameEn: "Asr",     date: dateAt(solarNoon + haAsr),  isMainPrayer: true),
            .init(id: "maghrib", nameAr: "المغرب",  nameEn: "Maghrib", date: dateAt(solarNoon + haSun),  isMainPrayer: true),
            .init(id: "isha",    nameAr: "العشاء",  nameEn: "Isha",    date: dateAt(solarNoon + haSun + 1.5), isMainPrayer: true),
        ]

        return PrayerSchedule(
            cityName: cityName,
            hijriText: hijriFmt.string(from: .now),
            gregorianText: gregFmt.string(from: .now),
            entries: entries,
            lastUpdated: .now,
            isFromAPI: false
        )
    }
}

import Foundation

final class MoonService {
    /// Reliable astronomical lunar phase & illumination calculator (synodic period 29.530588853 days)
    func calculate(for date: Date = .now) -> MoonSnapshot {
        let synodicMonth = 29.530588853
        // Known New Moon reference: 2000-01-06 18:14 UTC
        let refEpoch: TimeInterval = 947182440.0
        let daysSince = (date.timeIntervalSince1970 - refEpoch) / 86400.0
        var age = daysSince.truncatingRemainder(dividingBy: synodicMonth)
        if age < 0 { age += synodicMonth }

        let phase = age / synodicMonth
        let illumination = ((1.0 - cos(2.0 * .pi * phase)) / 2.0) * 100.0

        // Distance oscillates between perigee (~363,300 km) and apogee (~405,500 km)
        let anomalistic = 27.55455
        let meanAnom = 2.0 * .pi * (daysSince / anomalistic)
        let distance = Int(384400.0 - 21100.0 * cos(meanAnom))

        let (nameAr, nameEn) = phaseNames(fraction: phase)

        // Estimated moonrise/moonset shift (~50.5 min later each lunar day relative to 06:00 / 18:00)
        let startOfDay = Calendar.current.startOfDay(for: date)
        let riseHour = (6.0 + age * (24.0 / synodicMonth)).truncatingRemainder(dividingBy: 24.0)
        let setHour  = (18.0 + age * (24.0 / synodicMonth)).truncatingRemainder(dividingBy: 24.0)

        return MoonSnapshot(
            phaseFraction: phase,
            illuminationPercent: illumination,
            ageDays: age,
            distanceKm: distance,
            diameterKm: 3474,
            phaseNameAr: nameAr,
            phaseNameEn: nameEn,
            moonrise: startOfDay.addingTimeInterval(riseHour * 3600.0),
            moonset: startOfDay.addingTimeInterval(setHour * 3600.0),
            lastUpdated: date
        )
    }

    private func phaseNames(fraction: Double) -> (String, String) {
        switch fraction {
        case 0..<0.03, 0.97...1.0: return ("محاق", "New Moon")
        case 0.03..<0.22:          return ("هلال متزايد", "Waxing Crescent")
        case 0.22..<0.28:          return ("تربيع أول", "First Quarter")
        case 0.28..<0.47:          return ("أحدب متزايد", "Waxing Gibbous")
        case 0.47..<0.53:          return ("بدر كامل", "Full Moon")
        case 0.53..<0.72:          return ("أحدب متناقص", "Waning Gibbous")
        case 0.72..<0.78:          return ("تربيع أخير", "Last Quarter")
        default:                   return ("هلال متناقص", "Waning Crescent")
        }
    }
}

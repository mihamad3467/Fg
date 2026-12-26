import Foundation
import CoreLocation

final class WeatherService {
    private let cacheKey = "cached_weather_snapshot_v1"

    private struct OpenMeteoResponse: Decodable {
        struct Current: Decodable {
            let temperature_2m: Double
            let relative_humidity_2m: Int
            let apparent_temperature: Double
            let is_day: Int
            let weather_code: Int
            let surface_pressure: Double
            let wind_speed_10m: Double
        }
        struct Hourly: Decodable {
            let time: [String]
            let temperature_2m: [Double]
            let precipitation_probability: [Int]?
            let weather_code: [Int]
        }
        struct Daily: Decodable {
            let time: [String]
            let weather_code: [Int]
            let temperature_2m_max: [Double]
            let temperature_2m_min: [Double]
            let precipitation_probability_max: [Int]?
        }
        let current: Current
        let hourly: Hourly
        let daily: Daily
    }

    func fetchWeather(coordinate: CLLocationCoordinate2D, cityName: String) async throws -> WeatherSnapshot {
        let urlStr = "https://api.open-meteo.com/v1/forecast?latitude=\(coordinate.latitude)&longitude=\(coordinate.longitude)&current=temperature_2m,relative_humidity_2m,apparent_temperature,is_day,weather_code,surface_pressure,wind_speed_10m&hourly=temperature_2m,precipitation_probability,weather_code&daily=weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max&timezone=auto&forecast_days=7"

        guard let url = URL(string: urlStr) else {
            if let cached = loadCache() { return cached }
            throw URLError(.badURL)
        }

        do {
            var req = URLRequest(url: url, timeoutInterval: 10)
            req.cachePolicy = .reloadIgnoringLocalCacheData
            let (data, resp) = try await URLSession.shared.data(for: req)
            guard let http = resp as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                if let cached = loadCache() { return cached }
                throw URLError(.badServerResponse)
            }
            let d = try JSONDecoder().decode(OpenMeteoResponse.self, from: data)

            let hFmt = DateFormatter()
            hFmt.dateFormat = "yyyy-MM-dd'T'HH:mm"
            let dFmt = DateFormatter()
            dFmt.dateFormat = "yyyy-MM-dd"

            let now = Date()
            var hourly: [HourlyWeather] = []
            for i in 0..<min(d.hourly.time.count, 48) {
                guard let dt = hFmt.date(from: d.hourly.time[i]), dt >= now.addingTimeInterval(-1800) else { continue }
                hourly.append(HourlyWeather(
                    time: dt,
                    temperature: d.hourly.temperature_2m[i],
                    weatherCode: d.hourly.weather_code[i],
                    precipProbability: d.hourly.precipitation_probability?[safe: i] ?? 0
                ))
                if hourly.count >= 12 { break }
            }

            var daily: [DailyWeather] = []
            for i in 0..<min(d.daily.time.count, 7) {
                guard let dt = dFmt.date(from: d.daily.time[i]) else { continue }
                daily.append(DailyWeather(
                    date: dt,
                    tempMax: d.daily.temperature_2m_max[i],
                    tempMin: d.daily.temperature_2m_min[i],
                    weatherCode: d.daily.weather_code[i],
                    precipProbability: d.daily.precipitation_probability_max?[safe: i] ?? 0
                ))
            }

            let snap = WeatherSnapshot(
                cityName: cityName,
                temperature: d.current.temperature_2m,
                apparentTemperature: d.current.apparent_temperature,
                humidity: d.current.relative_humidity_2m,
                windSpeedKmh: d.current.wind_speed_10m,
                pressureHpa: d.current.surface_pressure,
                precipProbability: hourly.first?.precipProbability ?? 0,
                weatherCode: d.current.weather_code,
                isDay: d.current.is_day == 1,
                hourly: hourly,
                daily: daily,
                lastUpdated: .now
            )
            AppGroupStore.shared.save(snap, forKey: cacheKey)
            return snap
        } catch {
            if let cached = loadCache() { return cached }
            throw error
        }
    }

    func loadCache() -> WeatherSnapshot? {
        AppGroupStore.shared.load(WeatherSnapshot.self, forKey: cacheKey)
    }

    static func conditionText(code: Int, isArabic: Bool) -> String {
        switch code {
        case 0: return isArabic ? "سماء صافية" : "Clear Sky"
        case 1, 2: return isArabic ? "غائم جزئياً" : "Partly Cloudy"
        case 3: return isArabic ? "غائم" : "Overcast"
        case 45, 48: return isArabic ? "ضباب" : "Foggy"
        case 51, 53, 55: return isArabic ? "رذاذ" : "Drizzle"
        case 61, 63, 65: return isArabic ? "أمطار" : "Rain"
        case 71, 73, 75: return isArabic ? "ثلوج" : "Snow"
        case 80, 81, 82: return isArabic ? "زخات مطر" : "Rain Showers"
        case 95, 96, 99: return isArabic ? "عاصفة رعدية" : "Thunderstorm"
        default: return isArabic ? "متقلب" : "Variable"
        }
    }

    static func symbolName(code: Int, isDay: Bool) -> String {
        switch code {
        case 0: return isDay ? "sun.max.fill" : "moon.stars.fill"
        case 1, 2: return isDay ? "cloud.sun.fill" : "cloud.moon.fill"
        case 3: return "cloud.fill"
        case 45, 48: return "cloud.fog.fill"
        case 51...65, 80...82: return "cloud.rain.fill"
        case 71...75: return "cloud.snow.fill"
        case 95...99: return "cloud.bolt.rain.fill"
        default: return isDay ? "cloud.sun.fill" : "cloud.moon.fill"
        }
    }
}

private extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}

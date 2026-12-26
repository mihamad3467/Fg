import Foundation
import SwiftUI
import UserNotifications

@MainActor
final class AppViewModel: ObservableObject {
    // User Preferences (persisted via shared App Group)
    @Published var isArabic: Bool = true { didSet { persist() } }
    @Published var use24Hour: Bool = false { didSet { persist() } }
    @Published var clockScale: Double = 1.0 { didSet { persist() } }
    @Published var accentHex: String = "#E0E6F1" { didSet { persist() } }
    @Published var toolOrder: [LiveTool] = LiveTool.allCases { didSet { persist() } }
    @Published var hiddenTools: Set<LiveTool> = [] { didSet { persist() } }
    @Published var lockScreenTool: LiveTool = .prayer { didSet { persist(); syncLiveActivityIfRunning() } }
    @Published var prayerMethod: PrayerCalculationMethod = .ummAlQura { didSet { persist(); Task { await refreshAll() } } }
    @Published var notificationsEnabled: Bool = false { didSet { persist() } }
    @Published var lastOpenedPageIndex: Int = 0 { didSet { AppGroupStore.shared.defaults.set(lastOpenedPageIndex, forKey: "last_page_idx") } }

    // Navigation state (0 = Home Dashboard, 1..N = visible tools)
    @Published var activePage: Int = 0

    // Live Data State
    @Published var prayerSchedule: PrayerSchedule?
    @Published var weather: WeatherSnapshot?
    @Published var moon: MoonSnapshot = MoonService().calculate()
    @Published var worldCities: [WorldCity] = WorldCity.defaults { didSet { AppGroupStore.shared.save(worldCities, forKey: "world_cities") } }
    @Published var events: [CountdownEvent] = CountdownEvent.seededUpcomingEvents() { didSet { AppGroupStore.shared.save(events, forKey: "countdown_events") } }

    @Published var isLoading: Bool = false
    @Published var errorMessage: String?

    let locationService = LocationService()
    let liveActivity = LiveActivityManager()
    private let prayerService = PrayerService()
    private let weatherService = WeatherService()
    private let moonService = MoonService()

    var visibleTools: [LiveTool] {
        toolOrder.filter { !hiddenTools.contains($0) }
    }

    var accentColor: Color {
        Color(hex: accentHex)
    }

    init() {
        loadPreferences()
        locationService.onLocationUpdated = { [weak self] _ in
            Task { await self?.refreshAll() }
        }
        moon = moonService.calculate()
        weather = weatherService.loadCache()
        Task {
            locationService.requestPermissionAndLocate()
            await refreshAll()
        }
    }

    func refreshAll() async {
        isLoading = true
        errorMessage = nil
        let coord = locationService.coordinate
        let city = locationService.localizedCity(isArabic: isArabic)

        async let prayerTask = prayerService.fetchSchedule(
            coordinate: coord,
            cityName: city,
            method: prayerMethod,
            isArabic: isArabic
        )
        let fetchedPrayer = await prayerTask
        self.prayerSchedule = fetchedPrayer
        self.moon = moonService.calculate()

        do {
            let fetchedWeather = try await weatherService.fetchWeather(coordinate: coord, cityName: city)
            self.weather = fetchedWeather
        } catch {
            self.errorMessage = isArabic
                ? "تعذّر تحديث الطقس المباشر — تأكد من الاتصال بالإنترنت"
                : "Could not refresh live weather — check your connection"
        }

        isLoading = false
        syncLiveActivityIfRunning()
    }

    func requestNotifications(_ enable: Bool) {
        if enable {
            UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { [weak self] granted, _ in
                Task { @MainActor in
                    self?.notificationsEnabled = granted
                }
            }
        } else {
            notificationsEnabled = false
        }
    }

    func toggleToolVisibility(_ tool: LiveTool) {
        if hiddenTools.contains(tool) {
            hiddenTools.remove(tool)
        } else if visibleTools.count > 1 {
            hiddenTools.insert(tool)
        }
    }

    func moveTool(from source: IndexSet, to destination: Int) {
        toolOrder.move(fromOffsets: source, toOffset: destination)
    }

    func openTool(_ tool: LiveTool) {
        if let idx = visibleTools.firstIndex(of: tool) {
            withAnimation(.spring(response: 0.42, dampingFraction: 0.86)) {
                activePage = idx + 1
                lastOpenedPageIndex = activePage
            }
        }
    }

    func goHome() {
        withAnimation(.spring(response: 0.42, dampingFraction: 0.86)) {
            activePage = 0
            lastOpenedPageIndex = 0
        }
    }

    // MARK: - Live Activity Builder
    func buildLiveActivityState() -> MajorLiveAttributes.ContentState {
        let now = Date()
        let tf = DateFormatter()
        tf.dateFormat = use24Hour ? "HH:mm" : "h:mm a"

        switch lockScreenTool {
        case .prayer:
            let next = prayerSchedule?.nextPrayer(from: now)
            let name = next?.localizedName(isArabic: isArabic) ?? (isArabic ? "الصلاة القادمة" : "Next Prayer")
            let timeStr = next.map { tf.string(from: $0.date) } ?? "--:--"
            let minis = (prayerSchedule?.entries.filter { $0.isMainPrayer }.prefix(5) ?? []).map {
                MajorLiveAttributes.MiniMetric(id: $0.id, label: $0.localizedName(isArabic: isArabic), value: tf.string(from: $0.date))
            }
            return .init(
                selectedTool: .prayer,
                isArabic: isArabic,
                title: isArabic ? "الصلاة القادمة" : "Next Prayer",
                primaryValue: name,
                secondaryValue: timeStr,
                detailLine: prayerSchedule?.cityName ?? locationService.localizedCity(isArabic: isArabic),
                iconName: "building.columns.fill",
                targetDate: next?.date,
                miniItems: Array(minis),
                lastUpdated: now
            )

        case .clock:
            let clockFmt = DateFormatter()
            clockFmt.dateFormat = use24Hour ? "HH:mm" : "h:mm a"
            let dateFmt = DateFormatter()
            dateFmt.locale = Locale(identifier: isArabic ? "ar" : "en")
            dateFmt.dateStyle = .medium
            return .init(
                selectedTool: .clock,
                isArabic: isArabic,
                title: isArabic ? "الساعة المباشرة" : "Live Clock",
                primaryValue: clockFmt.string(from: now),
                secondaryValue: TimeZone.current.abbreviation() ?? "",
                detailLine: dateFmt.string(from: now),
                iconName: "clock.fill",
                targetDate: nil,
                miniItems: [],
                lastUpdated: now
            )

        case .weather:
            let temp = weather.map { "\(Int(round($0.temperature)))°" } ?? "--°"
            let cond = weather.map { WeatherService.conditionText(code: $0.weatherCode, isArabic: isArabic) } ?? (isArabic ? "جاري التحديث" : "Updating")
            let hum = weather.map { "\($0.humidity)%" } ?? "--%"
            let wind = weather.map { "\(Int(round($0.windSpeedKmh)))" } ?? "--"
            return .init(
                selectedTool: .weather,
                isArabic: isArabic,
                title: weather?.cityName ?? locationService.localizedCity(isArabic: isArabic),
                primaryValue: temp,
                secondaryValue: cond,
                detailLine: isArabic ? "الرطوبة \(hum) • الرياح \(wind) كم/س" : "Humidity \(hum) • Wind \(wind) km/h",
                iconName: weather.map { WeatherService.symbolName(code: $0.weatherCode, isDay: $0.isDay) } ?? "cloud.sun.fill",
                targetDate: nil,
                miniItems: [
                    .init(id: "h", label: isArabic ? "الرطوبة" : "Humidity", value: hum),
                    .init(id: "w", label: isArabic ? "الرياح" : "Wind", value: "\(wind) km/h"),
                ],
                lastUpdated: now
            )

        case .moon:
            let pct = String(format: "%.1f%%", moon.illuminationPercent)
            return .init(
                selectedTool: .moon,
                isArabic: isArabic,
                title: isArabic ? "القمر والفضاء" : "Moon & Space",
                primaryValue: pct,
                secondaryValue: moon.phaseName(isArabic: isArabic),
                detailLine: isArabic ? "عمر القمر \(String(format: "%.1f", moon.ageDays)) يوم" : "Age \(String(format: "%.1f", moon.ageDays))d",
                iconName: "moon.stars.fill",
                targetDate: nil,
                miniItems: [],
                lastUpdated: now
            )

        case .worldClock:
            let city = worldCities.first ?? WorldCity.defaults[0]
            let cf = DateFormatter()
            cf.timeZone = city.timeZone
            cf.dateFormat = use24Hour ? "HH:mm" : "h:mm a"
            return .init(
                selectedTool: .worldClock,
                isArabic: isArabic,
                title: city.localizedName(isArabic: isArabic),
                primaryValue: cf.string(from: now),
                secondaryValue: city.flag,
                detailLine: city.timeZoneID,
                iconName: "globe",
                targetDate: nil,
                miniItems: [],
                lastUpdated: now
            )

        default:
            let ev = events.first(where: { $0.targetDate > now }) ?? events.first
            let days = ev.map { max(0, Calendar.current.dateComponents([.day], from: now, to: $0.targetDate).day ?? 0) } ?? 0
            return .init(
                selectedTool: .countdown,
                isArabic: isArabic,
                title: ev?.title(isArabic: isArabic) ?? (isArabic ? "الحدث القادم" : "Next Event"),
                primaryValue: isArabic ? "\(days) يوم" : "\(days)d",
                secondaryValue: "",
                detailLine: isArabic ? "الوقت المتبقي" : "Time Remaining",
                iconName: ev?.symbol ?? "timer",
                targetDate: ev?.targetDate,
                miniItems: [],
                lastUpdated: now
            )
        }
    }

    func startLiveActivity() {
        liveActivity.startOrUpdate(state: buildLiveActivityState())
    }

    func stopLiveActivity() {
        liveActivity.stop(isArabic: isArabic)
    }

    func syncLiveActivityIfRunning() {
        if liveActivity.isActive {
            liveActivity.startOrUpdate(state: buildLiveActivityState())
        }
    }

    // MARK: - Persistence
    private func persist() {
        let d = AppGroupStore.shared.defaults
        d.set(isArabic, forKey: "pref_is_arabic")
        d.set(use24Hour, forKey: "pref_use_24h")
        d.set(clockScale, forKey: "pref_clock_scale")
        d.set(accentHex, forKey: "pref_accent_hex")
        d.set(lockScreenTool.rawValue, forKey: "pref_lock_tool")
        d.set(prayerMethod.rawValue, forKey: "pref_prayer_method")
        d.set(notificationsEnabled, forKey: "pref_notifs")
        AppGroupStore.shared.save(toolOrder, forKey: "pref_tool_order")
        AppGroupStore.shared.save(Array(hiddenTools), forKey: "pref_hidden_tools")
    }

    private func loadPreferences() {
        let d = AppGroupStore.shared.defaults
        if d.object(forKey: "pref_is_arabic") != nil { isArabic = d.bool(forKey: "pref_is_arabic") }
        if d.object(forKey: "pref_use_24h") != nil { use24Hour = d.bool(forKey: "pref_use_24h") }
        if d.object(forKey: "pref_clock_scale") != nil { clockScale = d.double(forKey: "pref_clock_scale") }
        if let hex = d.string(forKey: "pref_accent_hex") { accentHex = hex }
        if let raw = d.string(forKey: "pref_lock_tool"), let t = LiveTool(rawValue: raw) { lockScreenTool = t }
        if let m = PrayerCalculationMethod(rawValue: d.integer(forKey: "pref_prayer_method")) { prayerMethod = m }
        notificationsEnabled = d.bool(forKey: "pref_notifs")
        if let savedOrder = AppGroupStore.shared.load([LiveTool].self, forKey: "pref_tool_order"), !savedOrder.isEmpty {
            let missing = LiveTool.allCases.filter { !savedOrder.contains($0) }
            toolOrder = savedOrder + missing
        }
        if let savedHidden = AppGroupStore.shared.load([LiveTool].self, forKey: "pref_hidden_tools") {
            hiddenTools = Set(savedHidden)
        }
        if let cities = AppGroupStore.shared.load([WorldCity].self, forKey: "world_cities"), !cities.isEmpty {
            worldCities = cities
        }
        if let savedEvents = AppGroupStore.shared.load([CountdownEvent].self, forKey: "countdown_events"), !savedEvents.isEmpty {
            events = savedEvents
        }
        lastOpenedPageIndex = d.integer(forKey: "last_page_idx")
        activePage = min(lastOpenedPageIndex, visibleTools.count)
    }
}

extension Color {
    init(hex: String) {
        let h = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: h).scanHexInt64(&int)
        let r = Double((int >> 16) & 0xFF) / 255.0
        let g = Double((int >> 8) & 0xFF) / 255.0
        let b = Double(int & 0xFF) / 255.0
        self.init(red: r, green: g, blue: b)
    }
}

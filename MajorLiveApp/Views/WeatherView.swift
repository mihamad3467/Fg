import SwiftUI

struct WeatherView: View {
    @ObservedObject var vm: AppViewModel
    let onOpenSettings: () -> Void

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 16) {
                ToolHeader(
                    title: vm.weather?.cityName ?? LiveTool.weather.title(isArabic: vm.isArabic),
                    systemImage: LiveTool.weather.systemImage,
                    onBack: { vm.goHome() },
                    onSettings: onOpenSettings
                )

                if let err = vm.errorMessage {
                    OfflineBanner(message: err) { Task { await vm.refreshAll() } }
                }

                if let w = vm.weather {
                    // Hero Temperature
                    VStack(spacing: 8) {
                        HStack(alignment: .center, spacing: 18) {
                            Text("\(Int(round(w.temperature)))°")
                                .font(.system(size: 82, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                            Image(systemName: WeatherService.symbolName(code: w.weatherCode, isDay: w.isDay))
                                .font(.system(size: 56))
                                .symbolRenderingMode(.hierarchical)
                                .foregroundStyle(.white)
                        }
                        Text(WeatherService.conditionText(code: w.weatherCode, isArabic: vm.isArabic))
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.92))
                        if let today = w.daily.first {
                            Text("\(Int(round(today.tempMax)))° / \(Int(round(today.tempMin)))°")
                                .font(.system(size: 15, weight: .medium, design: .rounded))
                                .foregroundStyle(.white.opacity(0.65))
                        }
                    }
                    .padding(.vertical, 8)

                    // 4-Metric Glass Bar
                    GlassCard(cornerRadius: 22, padding: 14) {
                        HStack(spacing: 8) {
                            metricTile(icon: "thermometer.medium", label: vm.isArabic ? "الإحساس" : "Feels", val: "\(Int(round(w.apparentTemperature)))°")
                            metricTile(icon: "umbrella.fill", label: vm.isArabic ? "الأمطار" : "Rain", val: "\(w.precipProbability)%")
                            metricTile(icon: "wind", label: vm.isArabic ? "الرياح" : "Wind", val: "\(Int(round(w.windSpeedKmh)))")
                            metricTile(icon: "humidity.fill", label: vm.isArabic ? "الرطوبة" : "Humidity", val: "\(w.humidity)%")
                        }
                    }
                    .padding(.horizontal, 18)

                    // Pressure chip
                    GlassCard(cornerRadius: 16, padding: 12) {
                        HStack {
                            Image(systemName: "gauge.with.needle.fill").foregroundStyle(vm.accentColor)
                            Text(vm.isArabic ? "الضغط الجوي" : "Pressure")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(.white.opacity(0.85))
                            Spacer()
                            Text("\(Int(round(w.pressureHpa))) hPa")
                                .font(.system(size: 14, weight: .bold, design: .monospaced))
                                .foregroundStyle(.white)
                        }
                    }
                    .padding(.horizontal, 18)

                    // Hourly Forecast
                    GlassCard(cornerRadius: 22, padding: 16) {
                        VStack(alignment: .leading, spacing: 12) {
                            Label(vm.isArabic ? "الساعات القادمة" : "Hourly Forecast", systemImage: "clock.fill")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(.white.opacity(0.9))

                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 16) {
                                    ForEach(w.hourly) { item in
                                        let hf = DateFormatter()
                                        let _ = (hf.dateFormat = vm.use24Hour ? "HH:00" : "ha")
                                        VStack(spacing: 8) {
                                            Text(hf.string(from: item.time))
                                                .font(.system(size: 12, weight: .medium))
                                                .foregroundStyle(.white.opacity(0.65))
                                            Image(systemName: WeatherService.symbolName(code: item.weatherCode, isDay: true))
                                                .font(.system(size: 18))
                                                .foregroundStyle(.white)
                                            Text("\(Int(round(item.temperature)))°")
                                                .font(.system(size: 15, weight: .bold, design: .rounded))
                                                .foregroundStyle(.white)
                                            if item.precipProbability > 0 {
                                                Text("\(item.precipProbability)%")
                                                    .font(.system(size: 10, weight: .semibold))
                                                    .foregroundStyle(.cyan)
                                            }
                                        }
                                        .frame(width: 54)
                                    }
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 18)

                    // Daily Forecast
                    GlassCard(cornerRadius: 22, padding: 16) {
                        VStack(alignment: .leading, spacing: 12) {
                            Label(vm.isArabic ? "الأيام القادمة" : "7-Day Forecast", systemImage: "calendar")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(.white.opacity(0.9))

                            ForEach(w.daily) { day in
                                let df = DateFormatter()
                                let _ = {
                                    df.locale = Locale(identifier: vm.isArabic ? "ar" : "en")
                                    df.dateFormat = "EEEE"
                                }()
                                HStack {
                                    Text(df.string(from: day.date))
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundStyle(.white)
                                        .frame(width: 90, alignment: .leading)
                                    Image(systemName: WeatherService.symbolName(code: day.weatherCode, isDay: true))
                                        .foregroundStyle(.white.opacity(0.9))
                                    Spacer()
                                    Text("\(Int(round(day.tempMin)))° / \(Int(round(day.tempMax)))°")
                                        .font(.system(size: 14, weight: .bold, design: .rounded))
                                        .foregroundStyle(.white)
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 18)

                    Text("Open-Meteo API • \(w.lastUpdated.formatted(date: .omitted, time: .shortened))")
                        .font(.system(size: 11))
                        .foregroundStyle(.white.opacity(0.45))
                        .padding(.bottom, 22)
                } else {
                    VStack(spacing: 12) {
                        ProgressView().tint(.white)
                        Text(vm.isArabic ? "جاري جلب الطقس المباشر..." : "Fetching live weather...")
                            .font(.system(size: 14))
                            .foregroundStyle(.white.opacity(0.7))
                    }
                    .padding(.top, 90)
                }
            }
            .refreshable { await vm.refreshAll() }
        }
    }

    private func metricTile(icon: String, label: String, val: String) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 16))
                .foregroundStyle(vm.accentColor)
            Text(label)
                .font(.system(size: 11))
                .foregroundStyle(.white.opacity(0.6))
            Text(val)
                .font(.system(size: 15, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
        }
        .frame(maxWidth: .infinity)
    }
}

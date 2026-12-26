import SwiftUI

struct PrayerView: View {
    @ObservedObject var vm: AppViewModel
    let onOpenSettings: () -> Void

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1.0)) { context in
            let now = context.date
            let next = vm.prayerSchedule?.nextPrayer(from: now)
            let tf = DateFormatter()
            let _ = (tf.dateFormat = vm.use24Hour ? "HH:mm:ss" : "h:mm:ss")
            let shortTf = DateFormatter()
            let _ = (shortTf.dateFormat = vm.use24Hour ? "HH:mm" : "h:mm")

            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    // Header with City Pill
                    HStack {
                        Button { vm.goHome() } label: {
                            Image(systemName: "chevron.backward")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(.white)
                                .frame(width: 40, height: 40)
                                .background(Circle().fill(Color.white.opacity(0.08)))
                        }
                        Spacer()
                        Button {
                            vm.locationService.requestPermissionAndLocate()
                            Task { await vm.refreshAll() }
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "location.fill")
                                    .font(.system(size: 11))
                                Text(vm.prayerSchedule?.cityName ?? vm.locationService.localizedCity(isArabic: vm.isArabic))
                                    .font(.system(size: 13, weight: .semibold))
                            }
                            .foregroundStyle(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(Capsule().fill(Color.white.opacity(0.10)))
                            .overlay(Capsule().stroke(Color.white.opacity(0.16), lineWidth: 1))
                        }
                        Spacer()
                        Button(action: onOpenSettings) {
                            Image(systemName: "gearshape.fill")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(.white)
                                .frame(width: 40, height: 40)
                                .background(Circle().fill(Color.white.opacity(0.08)))
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 8)

                    // Huge live clock matching reference
                    VStack(spacing: 8) {
                        Text(tf.string(from: now))
                            .font(.system(size: 56 * min(vm.clockScale, 1.15), weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(.white)

                        if let s = vm.prayerSchedule {
                            Text(s.gregorianText)
                                .font(.system(size: 15, weight: .medium))
                                .foregroundStyle(.white.opacity(0.82))
                            Text(s.hijriText)
                                .font(.system(size: 14))
                                .foregroundStyle(.white.opacity(0.60))
                        }
                    }
                    .padding(.top, 10)

                    // Next Prayer Hero Card with Live Countdown
                    GlassCard(cornerRadius: 24, padding: 20) {
                        HStack(spacing: 16) {
                            VStack(alignment: .leading, spacing: 6) {
                                Text(vm.isArabic ? "الصلاة القادمة" : "Next Prayer")
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundStyle(.white.opacity(0.68))

                                Text(next?.localizedName(isArabic: vm.isArabic) ?? "--")
                                    .font(.system(size: 32, weight: .bold))
                                    .foregroundStyle(.white)

                                HStack(spacing: 6) {
                                    Image(systemName: "hourglass")
                                        .font(.system(size: 14))
                                        .foregroundStyle(vm.accentColor)
                                    Text(countdownString(from: now, to: next?.date))
                                        .font(.system(size: 24, weight: .semibold, design: .rounded))
                                        .monospacedDigit()
                                        .foregroundStyle(.white)
                                }
                            }
                            Spacer()
                            Image(systemName: "building.columns.fill")
                                .font(.system(size: 46))
                                .foregroundStyle(vm.accentColor.opacity(0.85))
                        }
                    }
                    .padding(.horizontal, 18)

                    // All Prayers Row Card
                    GlassCard(cornerRadius: 22, padding: 12) {
                        let items = vm.prayerSchedule?.entries ?? []
                        if items.isEmpty {
                            ProgressView().tint(.white).padding(20)
                        } else {
                            HStack(spacing: 6) {
                                ForEach(items) { entry in
                                    let isNext = (entry.id == next?.id)
                                    VStack(spacing: 8) {
                                        Image(systemName: prayerIcon(entry.id))
                                            .font(.system(size: 15))
                                            .foregroundStyle(isNext ? .black : .white.opacity(0.75))
                                        Text(entry.localizedName(isArabic: vm.isArabic))
                                            .font(.system(size: 11, weight: .bold))
                                            .foregroundStyle(isNext ? .black : .white.opacity(0.88))
                                            .lineLimit(1)
                                            .minimumScaleFactor(0.7)
                                        Text(shortTf.string(from: entry.date))
                                            .font(.system(size: 12, weight: .semibold, design: .rounded))
                                            .monospacedDigit()
                                            .foregroundStyle(isNext ? .black : .white.opacity(0.72))
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(
                                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                                            .fill(isNext ? Color.white : Color.white.opacity(0.04))
                                    )
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 18)

                    // Calculation source badge + Lock Screen quick trigger
                    HStack(spacing: 10) {
                        Button {
                            vm.lockScreenTool = .prayer
                            vm.startLiveActivity()
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "lock.iphone")
                                Text(vm.isArabic ? "عرض على شاشة القفل" : "Show on Lock Screen")
                                    .font(.system(size: 13, weight: .bold))
                            }
                            .foregroundStyle(.black)
                            .padding(.horizontal, 18)
                            .padding(.vertical, 12)
                            .background(Capsule().fill(Color.white))
                        }
                    }

                    Text(vm.prayerSchedule?.isFromAPI == true
                         ? (vm.isArabic ? "البيانات من Aladhan API • \(vm.prayerMethod.label(isArabic: true))" : "Source: Aladhan API • \(vm.prayerMethod.label(isArabic: false))")
                         : (vm.isArabic ? "حساب فلكي محلي (دون اتصال)" : "Offline astronomical calculation"))
                        .font(.system(size: 11))
                        .foregroundStyle(.white.opacity(0.45))
                        .padding(.bottom, 22)
                }
            }
        }
    }

    private func prayerIcon(_ id: String) -> String {
        switch id {
        case "fajr": return "sun.horizon.fill"
        case "sunrise": return "sunrise.fill"
        case "dhuhr": return "sun.max.fill"
        case "asr": return "sun.min.fill"
        case "maghrib": return "sunset.fill"
        default: return "moon.fill"
        }
    }

    private func countdownString(from now: Date, to target: Date?) -> String {
        guard let target else { return "--:--:--" }
        let secs = max(0, Int(target.timeIntervalSince(now)))
        let h = secs / 3600
        let m = (secs % 3600) / 60
        let s = secs % 60
        return String(format: "%d:%02d:%02d", h, m, s)
    }
}

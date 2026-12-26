import SwiftUI

struct HomeDashboardView: View {
    @ObservedObject var vm: AppViewModel
    let onOpenSettings: () -> Void

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1.0)) { context in
            let now = context.date
            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    // Top bar with Settings gear
                    HStack {
                        if vm.liveActivity.isActive {
                            HStack(spacing: 6) {
                                Circle().fill(.green).frame(width: 7, height: 7)
                                Text(vm.isArabic ? "شاشة القفل نشطة" : "Live Active")
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundStyle(.white.opacity(0.85))
                            }
                            .padding(.horizontal, 11)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(Color.green.opacity(0.14)))
                            .overlay(Capsule().stroke(Color.green.opacity(0.35), lineWidth: 1))
                        }
                        Spacer()
                        Button(action: onOpenSettings) {
                            Image(systemName: "gearshape.fill")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundStyle(.white.opacity(0.9))
                                .frame(width: 42, height: 42)
                                .background(Circle().fill(Color.white.opacity(0.08)))
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 8)

                    // Glowing Lunar Emblem + MAJOR LIVE Title
                    VStack(spacing: 10) {
                        ZStack {
                            Circle()
                                .fill(
                                    RadialGradient(
                                        colors: [Color.white.opacity(0.24), Color.white.opacity(0.04), .clear],
                                        center: .topLeading,
                                        startRadius: 10,
                                        endRadius: 82
                                    )
                                )
                                .frame(width: 128, height: 128)
                                .overlay(
                                    Circle()
                                        .stroke(Color.white.opacity(0.14), lineWidth: 1)
                                )
                            Image(systemName: "crown.fill")
                                .font(.system(size: 28))
                                .foregroundStyle(.white)
                                .shadow(color: .white.opacity(0.5), radius: 10)
                        }

                        Text("MAJOR LIVE")
                            .font(.system(size: 34, weight: .black, design: .default))
                            .italic()
                            .tracking(2.5)
                            .foregroundStyle(.white)
                            .shadow(color: .white.opacity(0.25), radius: 12)

                        Text("ALL IN ONE")
                            .font(.system(size: 12, weight: .semibold))
                            .tracking(5.5)
                            .foregroundStyle(.white.opacity(0.62))

                        GlassCard(cornerRadius: 20, padding: 10) {
                            HStack(spacing: 8) {
                                Image(systemName: "sparkles")
                                    .font(.system(size: 13))
                                    .foregroundStyle(vm.accentColor)
                                Text(vm.isArabic ? "كل ما تحتاجه في تطبيق واحد" : "All live information in one place")
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundStyle(.white.opacity(0.88))
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .padding(.horizontal, 24)
                        .padding(.top, 4)
                    }

                    if let err = vm.errorMessage {
                        OfflineBanner(message: err) {
                            Task { await vm.refreshAll() }
                        }
                    }

                    // Tool Cards Grid (live preview values)
                    LazyVGrid(columns: columns, spacing: 12) {
                        ForEach(vm.visibleTools) { tool in
                            Button {
                                vm.openTool(tool)
                            } label: {
                                GlassCard(cornerRadius: 20, padding: 12) {
                                    VStack(spacing: 9) {
                                        Image(systemName: tool.systemImage)
                                            .font(.system(size: 22, weight: .semibold))
                                            .foregroundStyle(vm.accentColor)
                                            .frame(height: 28)

                                        Text(tool.shortTitle(isArabic: vm.isArabic))
                                            .font(.system(size: 13, weight: .bold))
                                            .foregroundStyle(.white)
                                            .lineLimit(1)

                                        Text(previewValue(for: tool, now: now))
                                            .font(.system(size: 11, weight: .medium, design: .rounded))
                                            .foregroundStyle(.white.opacity(0.68))
                                            .lineLimit(1)
                                            .minimumScaleFactor(0.7)
                                    }
                                    .frame(maxWidth: .infinity, minHeight: 96)
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 18)

                    // Swipe Up Hint
                    VStack(spacing: 4) {
                        Image(systemName: "chevron.up")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(.white.opacity(0.45))
                        Text(vm.isArabic ? "اسحب للأعلى للتنقل بين الأدوات" : "Swipe up to browse tools")
                            .font(.system(size: 11))
                            .foregroundStyle(.white.opacity(0.42))
                    }
                    .padding(.top, 6)
                    .padding(.bottom, 24)
                }
            }
        }
    }

    private func previewValue(for tool: LiveTool, now: Date) -> String {
        let tf = DateFormatter()
        tf.dateFormat = vm.use24Hour ? "HH:mm" : "h:mm"
        switch tool {
        case .clock:
            return tf.string(from: now)
        case .prayer:
            return vm.prayerSchedule?.nextPrayer(from: now)?.localizedName(isArabic: vm.isArabic) ?? "--"
        case .weather:
            return vm.weather.map { "\(Int(round($0.temperature)))°" } ?? "--°"
        case .moon:
            return String(format: "%.0f%%", vm.moon.illuminationPercent)
        case .worldClock:
            return vm.isArabic ? "\(vm.worldCities.count) مدن" : "\(vm.worldCities.count) cities"
        case .countdown:
            if let ev = vm.events.first(where: { $0.targetDate > now }) {
                let d = max(0, Calendar.current.dateComponents([.day], from: now, to: ev.targetDate).day ?? 0)
                return vm.isArabic ? "\(d) يوم" : "\(d)d"
            }
            return "--"
        case .calendar:
            let hf = DateFormatter()
            hf.calendar = Calendar(identifier: .islamicUmmAlQura)
            hf.dateFormat = "d/M"
            return hf.string(from: now)
        }
    }
}

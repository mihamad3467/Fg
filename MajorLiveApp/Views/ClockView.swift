import SwiftUI

struct ClockView: View {
    @ObservedObject var vm: AppViewModel
    let onOpenSettings: () -> Void

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1.0)) { context in
            let now = context.date
            let timeFmt = DateFormatter()
            let _ = (timeFmt.dateFormat = vm.use24Hour ? "HH:mm:ss" : "h:mm:ss")
            let amPmFmt = DateFormatter()
            let _ = (amPmFmt.dateFormat = "a")

            let gregFmt = DateFormatter()
            let _ = {
                gregFmt.locale = Locale(identifier: vm.isArabic ? "ar" : "en")
                gregFmt.dateFormat = "EEEE، d MMMM yyyy"
            }()

            let hijriFmt = DateFormatter()
            let _ = {
                hijriFmt.calendar = Calendar(identifier: .islamicUmmAlQura)
                hijriFmt.locale = Locale(identifier: vm.isArabic ? "ar" : "en")
                hijriFmt.dateFormat = "d MMMM yyyy هـ"
            }()

            VStack(spacing: 22) {
                ToolHeader(
                    title: LiveTool.clock.title(isArabic: vm.isArabic),
                    systemImage: LiveTool.clock.systemImage,
                    onBack: { vm.goHome() },
                    onSettings: onOpenSettings
                )

                Spacer()

                // Live Clock Readout
                VStack(spacing: 12) {
                    Text(timeFmt.string(from: now))
                        .font(.system(size: 68 * vm.clockScale, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.white)
                        .shadow(color: vm.accentColor.opacity(0.32), radius: 18)
                        .minimumScaleFactor(0.6)
                        .lineLimit(1)

                    if !vm.use24Hour {
                        Text(amPmFmt.string(from: now))
                            .font(.system(size: 20, weight: .semibold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.65))
                    }

                    Text(gregFmt.string(from: now))
                        .font(.system(size: 18, weight: .medium))
                        .foregroundStyle(.white.opacity(0.92))

                    Text(hijriFmt.string(from: now))
                        .font(.system(size: 16, weight: .regular))
                        .foregroundStyle(vm.accentColor.opacity(0.85))
                }
                .padding(.horizontal, 16)

                // Format & Timezone Cards
                HStack(spacing: 12) {
                    GlassCard(cornerRadius: 18, padding: 14) {
                        VStack(spacing: 6) {
                            Image(systemName: "globe.americas.fill")
                                .foregroundStyle(.white.opacity(0.75))
                            Text(TimeZone.current.identifier)
                                .font(.system(size: 12, weight: .semibold, design: .monospaced))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                            Text(vm.isArabic ? "المنطقة الزمنية" : "Time Zone")
                                .font(.system(size: 11))
                                .foregroundStyle(.white.opacity(0.55))
                        }
                        .frame(maxWidth: .infinity)
                    }

                    Button {
                        vm.use24Hour.toggle()
                    } label: {
                        GlassCard(cornerRadius: 18, padding: 14) {
                            VStack(spacing: 6) {
                                Image(systemName: "clock.arrow.2.circlepath")
                                    .foregroundStyle(vm.accentColor)
                                Text(vm.use24Hour ? "24H" : "12H")
                                    .font(.system(size: 16, weight: .bold, design: .rounded))
                                    .foregroundStyle(.white)
                                Text(vm.isArabic ? "اضغط للتبديل" : "Tap to toggle")
                                    .font(.system(size: 11))
                                    .foregroundStyle(.white.opacity(0.55))
                            }
                            .frame(maxWidth: .infinity)
                        }
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 18)

                // Quick Font Scale Control
                GlassCard(cornerRadius: 18, padding: 14) {
                    VStack(spacing: 8) {
                        HStack {
                            Text(vm.isArabic ? "حجم أرقام الساعة" : "Digit Size")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(.white.opacity(0.85))
                            Spacer()
                            Text("\(Int(vm.clockScale * 100))%")
                                .font(.system(size: 12, design: .monospaced))
                                .foregroundStyle(.white.opacity(0.6))
                        }
                        Slider(value: $vm.clockScale, in: 0.8...1.3, step: 0.05)
                            .tint(vm.accentColor)
                    }
                }
                .padding(.horizontal, 18)

                Spacer()
            }
        }
    }
}

import SwiftUI

struct MoonView: View {
    @ObservedObject var vm: AppViewModel
    let onOpenSettings: () -> Void

    var body: some View {
        let m = vm.moon
        let tf = DateFormatter()
        let _ = (tf.dateFormat = vm.use24Hour ? "HH:mm" : "h:mm a")

        ScrollView(showsIndicators: false) {
            VStack(spacing: 18) {
                ToolHeader(
                    title: LiveTool.moon.title(isArabic: vm.isArabic),
                    systemImage: LiveTool.moon.systemImage,
                    onBack: { vm.goHome() },
                    onSettings: onOpenSettings
                )

                // Hero Moon Sphere + Illumination
                HStack(spacing: 22) {
                    LunarSphereView(phase: m.phaseFraction)
                        .frame(width: 156, height: 156)
                        .shadow(color: .white.opacity(0.18), radius: 24)

                    VStack(alignment: .leading, spacing: 8) {
                        Text(String(format: "%.1f%%", m.illuminationPercent))
                            .font(.system(size: 40, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                        Text(vm.isArabic ? "إضاءة القمر" : "Illumination")
                            .font(.system(size: 13))
                            .foregroundStyle(.white.opacity(0.65))

                        Divider().overlay(Color.white.opacity(0.15))

                        Text(vm.isArabic ? "الطور الحالي" : "Current Phase")
                            .font(.system(size: 12))
                            .foregroundStyle(.white.opacity(0.55))
                        Text(m.phaseName(isArabic: vm.isArabic))
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(vm.accentColor)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)

                // Moonrise / Moonset
                HStack(spacing: 12) {
                    GlassCard(cornerRadius: 20, padding: 16) {
                        VStack(spacing: 8) {
                            Image(systemName: "moonrise.fill")
                                .font(.system(size: 20))
                                .foregroundStyle(vm.accentColor)
                            Text(vm.isArabic ? "شروق القمر" : "Moonrise")
                                .font(.system(size: 12))
                                .foregroundStyle(.white.opacity(0.65))
                            Text(m.moonrise.map { tf.string(from: $0) } ?? "--:--")
                                .font(.system(size: 18, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                        }
                        .frame(maxWidth: .infinity)
                    }
                    GlassCard(cornerRadius: 20, padding: 16) {
                        VStack(spacing: 8) {
                            Image(systemName: "moonset.fill")
                                .font(.system(size: 20))
                                .foregroundStyle(vm.accentColor)
                            Text(vm.isArabic ? "غروب القمر" : "Moonset")
                                .font(.system(size: 12))
                                .foregroundStyle(.white.opacity(0.65))
                            Text(m.moonset.map { tf.string(from: $0) } ?? "--:--")
                                .font(.system(size: 18, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .padding(.horizontal, 18)

                // Astronomical Metrics
                GlassCard(cornerRadius: 22, padding: 18) {
                    VStack(alignment: .leading, spacing: 14) {
                        Text(vm.isArabic ? "معلومات فلكية" : "Astronomical Data")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(.white)

                        HStack(spacing: 10) {
                            astroTile(icon: "hourglass", label: vm.isArabic ? "عمر القمر" : "Age", val: String(format: "%.1f %@", m.ageDays, vm.isArabic ? "يوم" : "d"))
                            astroTile(icon: "circle.dashed", label: vm.isArabic ? "القطر" : "Diameter", val: "\(m.diameterKm) km")
                            astroTile(icon: "arrow.left.and.right", label: vm.isArabic ? "المسافة" : "Distance", val: "\(m.distanceKm.formatted()) km")
                        }
                    }
                }
                .padding(.horizontal, 18)

                Text(vm.isArabic ? "حساب فلكي مباشر وفق الدورة الاقترانية القمرية (29.53 يوم)" : "Calculated from the synodic lunar cycle (29.53 days)")
                    .font(.system(size: 11))
                    .foregroundStyle(.white.opacity(0.45))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)
                    .padding(.bottom, 22)
            }
        }
    }

    private func astroTile(icon: String, label: String, val: String) -> some View {
        VStack(spacing: 7) {
            Image(systemName: icon)
                .font(.system(size: 18))
                .foregroundStyle(vm.accentColor)
            Text(label)
                .font(.system(size: 11))
                .foregroundStyle(.white.opacity(0.6))
            Text(val)
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .minimumScaleFactor(0.75)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
    }
}

struct LunarSphereView: View {
    let phase: Double // 0 = New, 0.5 = Full

    var body: some View {
        ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [Color(hex: "#E8ECF2"), Color(hex: "#9DA5B4"), Color(hex: "#59606D")],
                        center: .center,
                        startRadius: 10,
                        endRadius: 85
                    )
                )
            // Subtle shadow overlay approximating the current phase terminator
            let offsetFactor = cos(phase * 2.0 * .pi)
            Circle()
                .fill(Color.black.opacity(0.90))
                .offset(x: CGFloat(offsetFactor) * 90.0)
                .mask(Circle())
            Circle()
                .stroke(Color.white.opacity(0.18), lineWidth: 1)
        }
    }
}

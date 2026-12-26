import SwiftUI

struct DualCalendarView: View {
    @ObservedObject var vm: AppViewModel
    let onOpenSettings: () -> Void

    var body: some View {
        let now = Date()
        let hijriCal = Calendar(identifier: .islamicUmmAlQura)
        let hijriFmt = DateFormatter()
        let _ = {
            hijriFmt.calendar = hijriCal
            hijriFmt.locale = Locale(identifier: vm.isArabic ? "ar" : "en")
            hijriFmt.dateFormat = "d MMMM yyyy هـ"
        }()
        let gregFmt = DateFormatter()
        let _ = {
            gregFmt.locale = Locale(identifier: vm.isArabic ? "ar" : "en")
            gregFmt.dateFormat = "EEEE، d MMMM yyyy"
        }()

        let gregDays = Array(1...(Calendar.current.range(of: .day, in: .month, for: now)?.count ?? 30))
        let todayDay = Calendar.current.component(.day, from: now)

        ScrollView(showsIndicators: false) {
            VStack(spacing: 16) {
                ToolHeader(
                    title: LiveTool.calendar.title(isArabic: vm.isArabic),
                    systemImage: LiveTool.calendar.systemImage,
                    onBack: { vm.goHome() },
                    onSettings: onOpenSettings
                )

                // Today Dual Date Card
                GlassCard(cornerRadius: 24, padding: 20) {
                    VStack(spacing: 10) {
                        Text(vm.isArabic ? "اليوم" : "Today")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.6))
                        Text(hijriFmt.string(from: now))
                            .font(.system(size: 24, weight: .bold))
                            .foregroundStyle(vm.accentColor)
                        Text(gregFmt.string(from: now))
                            .font(.system(size: 16, weight: .medium))
                            .foregroundStyle(.white.opacity(0.88))
                    }
                    .frame(maxWidth: .infinity)
                }
                .padding(.horizontal, 18)

                // Dual Month Grid
                GlassCard(cornerRadius: 22, padding: 14) {
                    let cols = Array(repeating: GridItem(.flexible(), spacing: 6), count: 7)
                    LazyVGrid(columns: cols, spacing: 8) {
                        ForEach(gregDays, id: \.self) { day in
                            let dateForDay = Calendar.current.date(bySetting: .day, value: day, of: now) ?? now
                            let hDay = hijriCal.component(.day, from: dateForDay)
                            let isToday = (day == todayDay)
                            VStack(spacing: 2) {
                                Text("\(day)")
                                    .font(.system(size: 14, weight: isToday ? .black : .semibold, design: .rounded))
                                    .foregroundStyle(isToday ? .black : .white)
                                Text("\(hDay)")
                                    .font(.system(size: 9, weight: .medium, design: .rounded))
                                    .foregroundStyle(isToday ? .black.opacity(0.75) : .white.opacity(0.5))
                            }
                            .frame(maxWidth: .infinity, minHeight: 42)
                            .background(
                                RoundedRectangle(cornerRadius: 10)
                                    .fill(isToday ? Color.white : Color.white.opacity(0.04))
                            )
                        }
                    }
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 24)
            }
        }
    }
}

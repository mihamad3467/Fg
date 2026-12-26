import SwiftUI

struct RootPagerView: View {
    @ObservedObject var vm: AppViewModel
    @State private var showSettings = false
    @GestureState private var dragOffset: CGFloat = 0

    var totalPages: Int { 1 + vm.visibleTools.count }

    var body: some View {
        GeometryReader { geo in
            let height = geo.size.height

            ZStack {
                LuxuryBackground()

                VStack(spacing: 0) {
                    HomeDashboardView(vm: vm) { showSettings = true }
                        .frame(width: geo.size.width, height: height)

                    ForEach(vm.visibleTools) { tool in
                        view(for: tool)
                            .frame(width: geo.size.width, height: height)
                    }
                }
                .offset(y: -CGFloat(vm.activePage) * height + dragOffset)
                .animation(.spring(response: 0.44, dampingFraction: 0.88), value: vm.activePage)
                .gesture(
                    DragGesture(minimumDistance: 28)
                        .updating($dragOffset) { value, state, _ in
                            // Vertical swipe only
                            guard abs(value.translation.height) > abs(value.translation.width) else { return }
                            state = value.translation.height * 0.35
                        }
                        .onEnded { value in
                            guard abs(value.translation.height) > abs(value.translation.width) else { return }
                            let threshold: CGFloat = 75
                            if value.translation.height < -threshold && vm.activePage < totalPages - 1 {
                                vm.activePage += 1
                                vm.lastOpenedPageIndex = vm.activePage
                            } else if value.translation.height > threshold && vm.activePage > 0 {
                                vm.activePage -= 1
                                vm.lastOpenedPageIndex = vm.activePage
                            }
                        }
                )

                // Subtle vertical page indicator dots on edge
                VStack(spacing: 6) {
                    ForEach(0..<totalPages, id: \.self) { idx in
                        Capsule()
                            .fill(idx == vm.activePage ? Color.white : Color.white.opacity(0.24))
                            .frame(width: 4, height: idx == vm.activePage ? 16 : 6)
                    }
                }
                .frame(maxWidth: .infinity, alignment: vm.isArabic ? .leading : .trailing)
                .padding(.horizontal, 8)
            }
        }
        .sheet(isPresented: $showSettings) {
            SettingsView(vm: vm)
        }
    }

    @ViewBuilder
    private func view(for tool: LiveTool) -> some View {
        switch tool {
        case .clock:      ClockView(vm: vm) { showSettings = true }
        case .prayer:     PrayerView(vm: vm) { showSettings = true }
        case .weather:    WeatherView(vm: vm) { showSettings = true }
        case .moon:       MoonView(vm: vm) { showSettings = true }
        case .worldClock: WorldClockView(vm: vm) { showSettings = true }
        case .countdown:  CountdownView(vm: vm) { showSettings = true }
        case .calendar:   DualCalendarView(vm: vm) { showSettings = true }
        }
    }
}

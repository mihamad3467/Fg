import SwiftUI

struct SettingsView: View {
    @ObservedObject var vm: AppViewModel
    @Environment(\.dismiss) private var dismiss

    private let swatches = ["#E0E6F1", "#38BDF8", "#34D399", "#FBBF24", "#F87171"]

    var body: some View {
        NavigationStack {
            Form {
                // MARK: - Lock Screen Live Activity (CORE FEATURE)
                Section {
                    Picker(vm.isArabic ? "أداة شاشة القفل" : "Lock Screen Module", selection: $vm.lockScreenTool) {
                        ForEach(LiveTool.lockScreenOptions) { tool in
                            Label(tool.title(isArabic: vm.isArabic), systemImage: tool.systemImage)
                                .tag(tool)
                        }
                    }

                    Button {
                        vm.startLiveActivity()
                    } label: {
                        Label(
                            vm.liveActivity.isActive
                                ? (vm.isArabic ? "تحديث شاشة القفل الآن" : "Update Live Activity")
                                : (vm.isArabic ? "تفعيل شاشة القفل (Live Activity)" : "Start Live Activity"),
                            systemImage: "lock.iphone"
                        )
                        .fontWeight(.bold)
                        .foregroundStyle(.green)
                    }

                    if vm.liveActivity.isActive {
                        Button(role: .destructive) {
                            vm.stopLiveActivity()
                        } label: {
                            Label(vm.isArabic ? "إيقاف شاشة القفل" : "Stop Live Activity", systemImage: "stop.circle.fill")
                        }
                    }

                    if !vm.liveActivity.statusMessage.isEmpty {
                        Text(vm.liveActivity.statusMessage)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Text(vm.isArabic
                         ? "ملاحظة: يستخدم iOS مؤقت النظام المباشر للعدادات التنازلية على شاشة القفل دون استهلاك البطارية؛ أما القيم التي لا تدعم التحديث بالثانية (مثل الطقس) فتتحدث عند فتح التطبيق أو طلب التحديث."
                         : "Note: iOS uses native system timers for live countdowns on the Lock Screen to preserve battery; periodic data (like weather) refreshes when opened or updated.")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                } header: {
                    Text(vm.isArabic ? "عرض شاشة القفل" : "Lock Screen Display")
                }

                // MARK: - Appearance & Language
                Section(vm.isArabic ? "المظهر واللغة" : "Appearance & Language") {
                    Toggle(vm.isArabic ? "اللغة العربية (RTL)" : "Arabic Language (RTL)", isOn: $vm.isArabic)
                    Toggle(vm.isArabic ? "نظام 24 ساعة" : "24-Hour Format", isOn: $vm.use24Hour)

                    VStack(alignment: .leading) {
                        Text(vm.isArabic ? "حجم أرقام الساعة" : "Clock Digit Size")
                        Slider(value: $vm.clockScale, in: 0.8...1.3, step: 0.05)
                    }

                    HStack(spacing: 14) {
                        Text(vm.isArabic ? "اللون المميز" : "Accent Color")
                        Spacer()
                        ForEach(swatches, id: \.self) { hex in
                            Circle()
                                .fill(Color(hex: hex))
                                .frame(width: 24, height: 24)
                                .overlay(
                                    Circle().stroke(Color.white, lineWidth: vm.accentHex == hex ? 2.5 : 0)
                                )
                                .onTapGesture { vm.accentHex = hex }
                        }
                    }
                }

                // MARK: - Tool Order & Visibility
                Section(vm.isArabic ? "ترتيب وإظهار الأدوات" : "Reorder & Visibility") {
                    ForEach(vm.toolOrder) { tool in
                        HStack {
                            Image(systemName: tool.systemImage)
                                .foregroundStyle(.secondary)
                                .frame(width: 24)
                            Text(tool.title(isArabic: vm.isArabic))
                            Spacer()
                            Toggle("", isOn: Binding(
                                get: { !vm.hiddenTools.contains(tool) },
                                set: { _ in vm.toggleToolVisibility(tool) }
                            ))
                            .labelsHidden()
                        }
                    }
                    .onMove(perform: vm.moveTool)
                }

                // MARK: - Prayer & Location
                Section(vm.isArabic ? "مواقيت الصلاة والموقع" : "Prayer & Location") {
                    Picker(vm.isArabic ? "طريقة الحساب" : "Calculation Method", selection: $vm.prayerMethod) {
                        ForEach(PrayerCalculationMethod.allCases) { m in
                            Text(m.label(isArabic: vm.isArabic)).tag(m)
                        }
                    }
                    Button {
                        vm.locationService.requestPermissionAndLocate()
                        Task { await vm.refreshAll() }
                    } label: {
                        Label(vm.isArabic ? "تحديث الموقع والبيانات الآن" : "Refresh Location & Data", systemImage: "arrow.clockwise")
                    }
                    Toggle(vm.isArabic ? "الإشعارات" : "Notifications", isOn: Binding(
                        get: { vm.notificationsEnabled },
                        set: { vm.requestNotifications($0) }
                    ))
                }
            }
            .environment(\.editMode, .constant(.active))
            .navigationTitle(vm.isArabic ? "الإعدادات" : "Settings")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(vm.isArabic ? "تم" : "Done") { dismiss() }
                }
            }
        }
        .environment(\.layoutDirection, vm.isArabic ? .rightToLeft : .leftToRight)
        .preferredColorScheme(.dark)
    }
}

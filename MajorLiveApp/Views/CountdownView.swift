import SwiftUI

struct CountdownView: View {
    @ObservedObject var vm: AppViewModel
    let onOpenSettings: () -> Void
    @State private var showAddEvent = false

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1.0)) { context in
            let now = context.date
            let sorted = vm.events.sorted(by: { $0.targetDate < $1.targetDate })
            let hero = sorted.first(where: { $0.targetDate > now }) ?? sorted.first

            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    ToolHeader(
                        title: LiveTool.countdown.title(isArabic: vm.isArabic),
                        systemImage: LiveTool.countdown.systemImage,
                        onBack: { vm.goHome() },
                        onSettings: onOpenSettings
                    )

                    if let ev = hero {
                        let c = Calendar.current.dateComponents([.day, .hour, .minute, .second], from: now, to: max(now, ev.targetDate))
                        GlassCard(cornerRadius: 24, padding: 22) {
                            VStack(spacing: 10) {
                                Image(systemName: ev.symbol)
                                    .font(.system(size: 32))
                                    .foregroundStyle(vm.accentColor)
                                Text(ev.title(isArabic: vm.isArabic))
                                    .font(.system(size: 24, weight: .bold))
                                    .foregroundStyle(.white)

                                HStack(spacing: 14) {
                                    timeUnit("\(c.day ?? 0)", vm.isArabic ? "يوم" : "D")
                                    timeUnit("\(c.hour ?? 0)", vm.isArabic ? "ساعة" : "H")
                                    timeUnit("\(c.minute ?? 0)", vm.isArabic ? "دقيقة" : "M")
                                    timeUnit("\(c.second ?? 0)", vm.isArabic ? "ثانية" : "S")
                                }
                                .padding(.top, 4)
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .padding(.horizontal, 18)
                    }

                    ForEach(sorted) { ev in
                        let days = max(0, Calendar.current.dateComponents([.day], from: now, to: ev.targetDate).day ?? 0)
                        GlassCard(cornerRadius: 18, padding: 14) {
                            HStack(spacing: 14) {
                                Image(systemName: ev.symbol)
                                    .font(.system(size: 20))
                                    .foregroundStyle(vm.accentColor)
                                    .frame(width: 34)
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(ev.title(isArabic: vm.isArabic))
                                        .font(.system(size: 16, weight: .bold))
                                        .foregroundStyle(.white)
                                    Text(ev.targetDate.formatted(date: .abbreviated, time: .shortened))
                                        .font(.system(size: 12))
                                        .foregroundStyle(.white.opacity(0.55))
                                }
                                Spacer()
                                Text(vm.isArabic ? "\(days) يوم" : "\(days)d")
                                    .font(.system(size: 16, weight: .bold, design: .rounded))
                                    .foregroundStyle(.white)
                            }
                        }
                        .padding(.horizontal, 18)
                        .contextMenu {
                            Button(role: .destructive) {
                                vm.events.removeAll { $0.id == ev.id }
                            } label: {
                                Label(vm.isArabic ? "حذف" : "Delete", systemImage: "trash")
                            }
                        }
                    }

                    Button {
                        showAddEvent = true
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "plus")
                            Text(vm.isArabic ? "إضافة حدث جديد" : "Add New Event")
                                .font(.system(size: 15, weight: .bold))
                        }
                        .foregroundStyle(.black)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(RoundedRectangle(cornerRadius: 18).fill(Color.white))
                    }
                    .padding(.horizontal, 18)
                    .padding(.bottom, 22)
                }
            }
            .sheet(isPresented: $showAddEvent) {
                AddEventSheet(vm: vm)
            }
        }
    }

    private func timeUnit(_ value: String, _ label: String) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(.white)
            Text(label)
                .font(.system(size: 11))
                .foregroundStyle(.white.opacity(0.6))
        }
        .frame(maxWidth: .infinity)
    }
}

struct AddEventSheet: View {
    @ObservedObject var vm: AppViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var date = Calendar.current.date(byAdding: .day, value: 30, to: .now) ?? .now
    @State private var symbol = "star.fill"
    private let icons = ["star.fill", "moon.fill", "sparkles", "airplane", "graduationcap.fill", "heart.fill", "calendar"]

    var body: some View {
        NavigationStack {
            Form {
                TextField(vm.isArabic ? "اسم الحدث" : "Event Name", text: $name)
                DatePicker(vm.isArabic ? "التاريخ والوقت" : "Date & Time", selection: $date)
                Picker(vm.isArabic ? "الأيقونة" : "Icon", selection: $symbol) {
                    ForEach(icons, id: \.self) { ic in
                        Label(ic, systemImage: ic).tag(ic)
                    }
                }
            }
            .navigationTitle(vm.isArabic ? "حدث جديد" : "New Event")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(vm.isArabic ? "إلغاء" : "Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(vm.isArabic ? "حفظ" : "Save") {
                        let trimmed = name.trimmingCharacters(in: .whitespaces)
                        if !trimmed.isEmpty {
                            vm.events.append(CountdownEvent(titleAr: trimmed, titleEn: trimmed, targetDate: date, symbol: symbol))
                        }
                        dismiss()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}

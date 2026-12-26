import SwiftUI

struct WorldClockView: View {
    @ObservedObject var vm: AppViewModel
    let onOpenSettings: () -> Void
    @State private var showAddSheet = false

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1.0)) { context in
            let now = context.date
            ScrollView(showsIndicators: false) {
                VStack(spacing: 14) {
                    ToolHeader(
                        title: LiveTool.worldClock.title(isArabic: vm.isArabic),
                        systemImage: LiveTool.worldClock.systemImage,
                        onBack: { vm.goHome() },
                        onSettings: onOpenSettings
                    )

                    ForEach(vm.worldCities) { city in
                        let tf = DateFormatter()
                        let _ = {
                            tf.timeZone = city.timeZone
                            tf.dateFormat = vm.use24Hour ? "HH:mm:ss" : "h:mm:ss a"
                        }()
                        let df = DateFormatter()
                        let _ = {
                            df.timeZone = city.timeZone
                            df.locale = Locale(identifier: vm.isArabic ? "ar" : "en")
                            df.dateFormat = "EEEE، d MMM"
                        }()
                        let diffHours = (city.timeZone.secondsFromGMT(for: now) - TimeZone.current.secondsFromGMT(for: now)) / 3600
                        let diffStr = diffHours == 0 ? "+0" : (diffHours > 0 ? "+\(diffHours)" : "\(diffHours)")

                        GlassCard(cornerRadius: 20, padding: 16) {
                            HStack(spacing: 14) {
                                Text(city.flag)
                                    .font(.system(size: 32))
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(city.localizedName(isArabic: vm.isArabic))
                                        .font(.system(size: 17, weight: .bold))
                                        .foregroundStyle(.white)
                                    Text("\(diffStr)h • \(df.string(from: now))")
                                        .font(.system(size: 12))
                                        .foregroundStyle(.white.opacity(0.6))
                                }
                                Spacer()
                                Text(tf.string(from: now))
                                    .font(.system(size: 20, weight: .bold, design: .rounded))
                                    .monospacedDigit()
                                    .foregroundStyle(.white)
                            }
                        }
                        .padding(.horizontal, 18)
                        .contextMenu {
                            Button(role: .destructive) {
                                vm.worldCities.removeAll { $0.id == city.id }
                            } label: {
                                Label(vm.isArabic ? "حذف المدينة" : "Remove City", systemImage: "trash")
                            }
                        }
                    }

                    Button {
                        showAddSheet = true
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "plus.circle.fill")
                            Text(vm.isArabic ? "إضافة أو إدارة المدن" : "Add / Manage Cities")
                                .font(.system(size: 15, weight: .bold))
                        }
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(RoundedRectangle(cornerRadius: 18).fill(Color.white.opacity(0.10)))
                        .overlay(RoundedRectangle(cornerRadius: 18).stroke(Color.white.opacity(0.18), lineWidth: 1))
                    }
                    .padding(.horizontal, 18)
                    .padding(.bottom, 22)
                }
            }
            .sheet(isPresented: $showAddSheet) {
                ManageCitiesSheet(vm: vm)
            }
        }
    }
}

struct ManageCitiesSheet: View {
    @ObservedObject var vm: AppViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                ForEach(WorldCity.catalog) { city in
                    let added = vm.worldCities.contains(where: { $0.id == city.id })
                    Button {
                        if added {
                            if vm.worldCities.count > 1 {
                                vm.worldCities.removeAll { $0.id == city.id }
                            }
                        } else {
                            vm.worldCities.append(city)
                        }
                    } label: {
                        HStack {
                            Text(city.flag)
                            VStack(alignment: .leading) {
                                Text(city.localizedName(isArabic: vm.isArabic))
                                    .foregroundStyle(.primary)
                                Text(city.timeZoneID)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: added ? "checkmark.circle.fill" : "plus.circle")
                                .foregroundStyle(added ? .green : .secondary)
                        }
                    }
                }
            }
            .navigationTitle(vm.isArabic ? "إدارة المدن" : "Manage Cities")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(vm.isArabic ? "تم" : "Done") { dismiss() }
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}

import SwiftUI

@main
struct MajorLiveApp: App {
    @StateObject private var vm = AppViewModel()

    var body: some Scene {
        WindowGroup {
            RootPagerView(vm: vm)
                .preferredColorScheme(.dark)
                .environment(\.layoutDirection, vm.isArabic ? .rightToLeft : .leftToRight)
        }
    }
}

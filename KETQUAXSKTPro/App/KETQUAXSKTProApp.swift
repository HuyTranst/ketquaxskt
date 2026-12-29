import SwiftUI

@main
struct KETQUAXSKTProApp: App {
    @StateObject private var viewModel = AppViewModel()

    var body: some Scene {
        WindowGroup {
            MainTabView(viewModel: viewModel)
                .tint(AppTheme.lotteryRed)
        }
    }
}

import SwiftUI

struct MainTabView: View {
    @ObservedObject var viewModel: AppViewModel
    @State private var scanButtonPressed = false

    var body: some View {
        ZStack(alignment: .bottom) {
            VStack(spacing: 0) {
                topNavigationBar

                Group {
                    switch viewModel.selectedTab {
                    case .home, .scan:
                        HomeView(viewModel: viewModel)
                    case .history:
                        HistoryView(viewModel: viewModel)
                    case .statistics:
                        StatisticsView(viewModel: viewModel)
                    case .news:
                        NewsView()
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }

            bottomTabBar
        }
        .ignoresSafeArea(.keyboard)
        .sheet(isPresented: $viewModel.showScannerSheet) {
            ScannerView(viewModel: viewModel)
        }
        .sheet(item: $viewModel.activeReport) { report in
            ResultDetailView(report: report)
        }
        .sheet(isPresented: $viewModel.showNotificationsSheet) {
            NotificationSettingsSheet(notificationManager: viewModel.notificationManager)
        }
        .sheet(isPresented: $viewModel.showSettingsSheet) {
            AppSettingsSheet(viewModel: viewModel)
        }
        .sheet(isPresented: $viewModel.showMenuSheet) {
            QuickMenuSheet(viewModel: viewModel)
        }
    }

    // MARK: - Thanh điều hướng phía trên
    private var topNavigationBar: some View {
        HStack(spacing: 12) {
            Button {
                viewModel.showMenuSheet = true
            } label: {
                Image(systemName: "line.3.horizontal")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(AppTheme.textPrimary)
            }

            HStack(spacing: 6) {
                Image(systemName: "ticket.fill")
                    .foregroundStyle(AppTheme.lotteryRed)
                Text("KETQUAXSKT")
                    .font(.headline.weight(.heavy))
                    .foregroundStyle(AppTheme.lotteryRed)
                Text("PRO")
                    .font(.caption2.weight(.black))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(AppTheme.lotteryRed)
                    .foregroundStyle(.white)
                    .clipShape(Capsule())
            }

            Spacer()

            Button {
                viewModel.showNotificationsSheet = true
            } label: {
                Image(systemName: "bell.badge")
                    .font(.title3)
                    .foregroundStyle(AppTheme.textPrimary)
            }

            Button {
                viewModel.showSettingsSheet = true
            } label: {
                Image(systemName: "gearshape.fill")
                    .font(.title3)
                    .foregroundStyle(AppTheme.textPrimary)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(AppTheme.surfaceCard)
        .shadow(color: Color.black.opacity(0.05), radius: 4, x: 0, y: 2)
    }

    // MARK: - Thanh điều hướng phía dưới 5 mục + nút Quét vé nổi ở giữa
    private var bottomTabBar: some View {
        ZStack(alignment: .top) {
            HStack {
                tabItemButton(tab: .home, title: "Trang chủ", icon: "house.fill")
                tabItemButton(tab: .history, title: "Lịch sử", icon: "clock.fill")
                Spacer().frame(width: 78)
                tabItemButton(tab: .statistics, title: "Thống kê", icon: "chart.bar.fill")
                tabItemButton(tab: .news, title: "Tin tức", icon: "newspaper.fill")
            }
            .padding(.horizontal, 8)
            .padding(.top, 10)
            .padding(.bottom, 16)
            .background(
                AppTheme.surfaceCard
                    .shadow(color: Color.black.opacity(0.08), radius: 10, x: 0, y: -3)
                    .ignoresSafeArea(edges: .bottom)
            )

            // Nút Quét vé nổi bật ở chính giữa
            Button {
                withAnimation(.spring(response: 0.25, dampingFraction: 0.6)) {
                    scanButtonPressed = true
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                        scanButtonPressed = false
                    }
                    viewModel.pendingTickets = []
                    viewModel.showScannerSheet = true
                }
            } label: {
                VStack(spacing: 3) {
                    ZStack {
                        Circle()
                            .fill(
                                LinearGradient(
                                    colors: [AppTheme.lotteryRed, AppTheme.lotteryRedDark],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 64, height: 64)
                            .shadow(color: AppTheme.lotteryRed.opacity(0.45), radius: 10, x: 0, y: 5)
                            .overlay(
                                Circle()
                                    .stroke(.white, lineWidth: 3)
                            )

                        Image(systemName: "qrcode.viewfinder")
                            .font(.system(size: 26, weight: .bold))
                            .foregroundStyle(.white)
                    }
                    Text("Quét vé")
                        .font(.caption2.bold())
                        .foregroundStyle(AppTheme.lotteryRed)
                }
                .scaleEffect(scanButtonPressed ? 0.9 : 1.0)
            }
            .offset(y: -22)
        }
    }

    private func tabItemButton(tab: MainTab, title: String, icon: String) -> some View {
        let isSelected = viewModel.selectedTab == tab
        return Button {
            withAnimation(.easeInOut(duration: 0.18)) {
                viewModel.selectedTab = tab
            }
        } label: {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 20))
                Text(title)
                    .font(.caption2.weight(isSelected ? .bold : .medium))
            }
            .foregroundStyle(isSelected ? AppTheme.lotteryRed : AppTheme.textSecondary)
            .frame(maxWidth: .infinity)
        }
    }
}

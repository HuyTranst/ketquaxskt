import SwiftUI
import PhotosUI

struct HomeView: View {
    @ObservedObject var viewModel: AppViewModel
    @State private var selectedPhotoItems: [PhotosPickerItem] = []

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                greetingHeader
                scanHeroCard
                quickStatsSection
                todayScheduleSection
                latestResultsSection
                recentTicketsSection
                homeNewsPreviewSection
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 100)
        }
        .background(AppTheme.surfaceBackground)
        .task {
            if viewModel.latestHomeResults.isEmpty {
                await viewModel.loadLatestHomeResults()
            }
        }
        .onChange(of: selectedPhotoItems) { _, newItems in
            guard !newItems.isEmpty else { return }
            Task {
                var images: [UIImage] = []
                for item in newItems {
                    if let data = try? await item.loadTransferable(type: Data.self),
                       let img = UIImage(data: data) {
                        images.append(img)
                    }
                }
                selectedPhotoItems = []
                if !images.isEmpty {
                    await viewModel.processImages(images)
                    viewModel.showScannerSheet = true
                }
            }
        }
    }

    private var greetingHeader: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Xin chào!")
                    .font(.title2.bold())
                    .foregroundStyle(AppTheme.textPrimary)
                Text("\(LotteryDateFormatter.vietnameseWeekday(for: Date())), \(LotteryDateFormatter.ddMMyyyy.string(from: Date()))")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.textSecondary)
            }
            Spacer()
            Toggle(isOn: $viewModel.quickScanMode) {
                Text("Quét nhanh")
                    .font(.caption.bold())
                    .foregroundStyle(AppTheme.lotteryRed)
            }
            .toggleStyle(.button)
            .tint(AppTheme.lotteryRed)
        }
    }

    private var scanHeroCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Dò vé số AI siêu chuẩn")
                        .font(.headline.bold())
                        .foregroundStyle(.white)
                    Text("Nhận dạng đa lớp • Đối chiếu độc lập KQXS.VN & Minh Ngọc")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.9))
                }
                Spacer()
                Image(systemName: "viewfinder.circle.fill")
                    .font(.system(size: 36))
                    .foregroundStyle(.white.opacity(0.95))
            }

            HStack(spacing: 12) {
                Button {
                    viewModel.pendingTickets = []
                    viewModel.showScannerSheet = true
                } label: {
                    Label("Chụp vé", systemImage: "camera.fill")
                        .font(.subheadline.bold())
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(.white)
                        .foregroundStyle(AppTheme.lotteryRed)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }

                PhotosPicker(
                    selection: $selectedPhotoItems,
                    maxSelectionCount: 10,
                    matching: .images
                ) {
                    Label("Chọn ảnh", systemImage: "photo.on.rectangle.angled")
                        .font(.subheadline.bold())
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Color.white.opacity(0.2))
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .stroke(Color.white.opacity(0.5), lineWidth: 1)
                        )
                }
            }
        }
        .padding(18)
        .background(
            LinearGradient(
                colors: [AppTheme.lotteryRed, AppTheme.lotteryRedDark],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .shadow(color: AppTheme.lotteryRed.opacity(0.3), radius: 12, x: 0, y: 6)
    }

    private var quickStatsSection: some View {
        let records = viewModel.historyStore.records
        return HStack(spacing: 10) {
            QuickStatBox(
                title: "Đã quét",
                value: "\(LotteryStatisticsCalculator.totalScanned(in: records))",
                icon: "doc.text.viewfinder",
                color: .blue
            )
            QuickStatBox(
                title: "Vé trúng",
                value: "\(LotteryStatisticsCalculator.wonCount(in: records))",
                icon: "trophy.fill",
                color: AppTheme.lotteryGreen
            )
            QuickStatBox(
                title: "Tiền thưởng",
                value: LotteryStatisticsCalculator.formatCurrency(
                    LotteryStatisticsCalculator.verifiedTotalPrize(in: records)
                ),
                icon: "banknote.fill",
                color: AppTheme.lotteryGold
            )
        }
    }

    private var todayScheduleSection: some View {
        let todayStations = LotterySchedule.stations(for: Date())
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("Lịch mở thưởng hôm nay", systemImage: "calendar.badge.clock")
                    .font(.headline)
                Spacer()
                Text(LotteryDateFormatter.vietnameseWeekday(for: Date()))
                    .font(.caption.bold())
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(AppTheme.lotteryRed.opacity(0.12))
                    .foregroundStyle(AppTheme.lotteryRed)
                    .clipShape(Capsule())
            }

            ForEach(LotteryRegion.allCases) { region in
                let list = todayStations.filter { $0.region == region }
                if !list.isEmpty {
                    HStack(alignment: .top) {
                        Text("\(region.rawValue) (\(region.drawHourDescription))")
                            .font(.caption.bold())
                            .foregroundStyle(AppTheme.textSecondary)
                            .frame(width: 125, alignment: .leading)
                        Text(list.map(\.name).joined(separator: " • "))
                            .font(.caption)
                            .foregroundStyle(AppTheme.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.vertical, 2)
                }
            }
        }
        .premiumCard()
    }

    private var latestResultsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("Kết quả xổ số mới nhất", systemImage: "list.number")
                    .font(.headline)
                Spacer()
                Button {
                    Task { await viewModel.loadLatestHomeResults() }
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.lotteryRed)
                }
            }

            if viewModel.isLoadingHomeResults {
                ProgressView("Đang tải kết quả mới nhất...")
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 12)
            } else if viewModel.latestHomeResults.isEmpty {
                Text("Chưa tải được kết quả mới nhất. Kéo xuống hoặc nhấn làm mới để cập nhật.")
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
            } else {
                ForEach(viewModel.latestHomeResults, id: \.stationId) { res in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("\(res.stationName) (\(res.region.rawValue))")
                                .font(.subheadline.bold())
                            Spacer()
                            Text(res.drawDateString)
                                .font(.caption)
                                .foregroundStyle(AppTheme.textSecondary)
                        }
                        HStack {
                            Text("ĐB:")
                                .font(.caption.bold())
                                .foregroundStyle(AppTheme.lotteryRed)
                            Text(res.numbers(for: .special).joined(separator: " - "))
                                .font(.headline.monospacedDigit().bold())
                                .foregroundStyle(AppTheme.lotteryRed)
                            Spacer()
                            Text("G1: \(res.numbers(for: .first).joined(separator: ", "))")
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(AppTheme.textSecondary)
                        }
                    }
                    .padding(10)
                    .background(AppTheme.surfaceBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                }
            }
        }
        .premiumCard()
    }

    private var recentTicketsSection: some View {
        let recent = Array(viewModel.historyStore.records.prefix(3))
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("Vé đã quét gần đây", systemImage: "clock.arrow.circlepath")
                    .font(.headline)
                Spacer()
                if !recent.isEmpty {
                    Button("Xem tất cả") {
                        viewModel.selectedTab = .history
                    }
                    .font(.caption.bold())
                    .foregroundStyle(AppTheme.lotteryRed)
                }
            }

            if recent.isEmpty {
                Text("Bạn chưa quét vé nào. Nhấn nút Quét vé ở giữa để bắt đầu!")
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
            } else {
                ForEach(recent) { rec in
                    Button {
                        Task { await viewModel.recheckHistoryRecord(rec) }
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("\(rec.ticket.station.name) • \(rec.ticket.drawDateFormatted)")
                                    .font(.subheadline.bold())
                                    .foregroundStyle(AppTheme.textPrimary)
                                Text("Số: \(rec.ticket.ticketNumber)")
                                    .font(.caption.monospacedDigit())
                                    .foregroundStyle(AppTheme.textSecondary)
                            }
                            Spacer()
                            Text(rec.status == .won ? "TRÚNG GIẢI" : rec.wonPrizeSummary)
                                .font(.caption.bold())
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(
                                    (rec.status == .won ? AppTheme.lotteryGreen : Color.gray).opacity(0.15)
                                )
                                .foregroundStyle(rec.status == .won ? AppTheme.lotteryGreen : .secondary)
                                .clipShape(Capsule())
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
        }
        .premiumCard()
    }

    private var homeNewsPreviewSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label("Tin tức & Lưu ý dò vé", systemImage: "newspaper.fill")
                    .font(.headline)
                Spacer()
                Button("Đọc thêm") {
                    viewModel.selectedTab = .news
                }
                .font(.caption.bold())
                .foregroundStyle(AppTheme.lotteryRed)
            }
            Text("• Vé số trúng thưởng có thời hạn lĩnh thưởng 30 ngày kể từ ngày xác định kết quả mở thưởng.")
                .font(.caption)
                .foregroundStyle(AppTheme.textSecondary)
            Text("• Luôn kiểm tra vé còn nguyên vẹn, không rách rời hay tẩy xóa và đối chiếu trên cả KQXS.VN & Minh Ngọc.")
                .font(.caption)
                .foregroundStyle(AppTheme.textSecondary)
        }
        .premiumCard()
    }
}

private struct QuickStatBox: View {
    let title: String
    let value: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Image(systemName: icon)
                .font(.subheadline)
                .foregroundStyle(color)
            Text(value)
                .font(.subheadline.bold())
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(title)
                .font(.caption2)
                .foregroundStyle(AppTheme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .premiumCard(padding: 12)
    }
}

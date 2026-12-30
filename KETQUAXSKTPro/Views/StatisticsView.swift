import SwiftUI
import Charts

struct StatisticsView: View {
    @ObservedObject var viewModel: AppViewModel
    @State private var periodTab: Int = 0 // 0: Tỉnh, 1: Tháng, 2: Năm

    var body: some View {
        let records = viewModel.historyStore.records
        let total = LotteryStatisticsCalculator.totalScanned(in: records)
        let won = LotteryStatisticsCalculator.wonCount(in: records)
        let lost = LotteryStatisticsCalculator.lostCount(in: records)
        let totalPrize = LotteryStatisticsCalculator.verifiedTotalPrize(in: records)

        ScrollView {
            VStack(spacing: 16) {
                // Tổng quan
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    StatSummaryTile(title: "Tổng vé đã quét", value: "\(total)", color: .blue, icon: "doc.text.viewfinder")
                    StatSummaryTile(title: "Số vé trúng", value: "\(won)", color: AppTheme.lotteryGreen, icon: "trophy.fill")
                    StatSummaryTile(title: "Không trúng", value: "\(lost)", color: .gray, icon: "xmark.circle")
                    StatSummaryTile(title: "Tổng tiền thưởng", value: LotteryStatisticsCalculator.formatCurrency(totalPrize), color: AppTheme.lotteryRed, icon: "banknote.fill")
                }

                // Biểu đồ trực quan theo tỉnh
                let provinceStats = LotteryStatisticsCalculator.statsByProvince(in: records)
                if !provinceStats.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Biểu đồ số vé theo đài")
                            .font(.headline)
                        if #available(iOS 16.0, *) {
                            Chart(provinceStats.prefix(7)) { item in
                                BarMark(
                                    x: .value("Đài", item.provinceName),
                                    y: .value("Số vé", item.totalScanned)
                                )
                                .foregroundStyle(AppTheme.lotteryRed.gradient)
                                .cornerRadius(6)
                            }
                            .frame(height: 190)
                        } else {
                            let maxVal = max(1, provinceStats.prefix(7).map(\.totalScanned).max() ?? 1)
                            ForEach(provinceStats.prefix(7)) { item in
                                HStack {
                                    Text(item.provinceName)
                                        .font(.caption)
                                        .frame(width: 90, alignment: .leading)
                                    GeometryReader { geo in
                                        RoundedRectangle(cornerRadius: 4)
                                            .fill(AppTheme.lotteryRed)
                                            .frame(width: max(8, geo.size.width * CGFloat(item.totalScanned) / CGFloat(maxVal)), height: 14)
                                    }
                                    .frame(height: 14)
                                    Text("\(item.totalScanned)")
                                        .font(.caption.bold())
                                }
                            }
                        }
                    }
                    .premiumCard()
                }

                // Phân tích chi tiết
                VStack(alignment: .leading, spacing: 12) {
                    Picker("Thống kê theo", selection: $periodTab) {
                        Text("Theo tỉnh").tag(0)
                        Text("Theo tháng").tag(1)
                        Text("Theo năm").tag(2)
                    }
                    .pickerStyle(.segmented)

                    if periodTab == 0 {
                        if provinceStats.isEmpty {
                            emptyStatsNotice
                        } else {
                            ForEach(provinceStats) { item in
                                StatRowItem(title: item.provinceName, scanned: item.totalScanned, won: item.wonCount, prize: item.totalPrizeAmount)
                            }
                        }
                    } else if periodTab == 1 {
                        let months = LotteryStatisticsCalculator.statsByMonth(in: records)
                        if months.isEmpty { emptyStatsNotice } else {
                            ForEach(months) { item in
                                StatRowItem(title: "Tháng \(item.label)", scanned: item.totalScanned, won: item.wonCount, prize: item.totalPrizeAmount)
                            }
                        }
                    } else {
                        let years = LotteryStatisticsCalculator.statsByYear(in: records)
                        if years.isEmpty { emptyStatsNotice } else {
                            ForEach(years) { item in
                                StatRowItem(title: "Năm \(item.label)", scanned: item.totalScanned, won: item.wonCount, prize: item.totalPrizeAmount)
                            }
                        }
                    }
                }
                .premiumCard()

                Text("Lưu ý: Màn hình này thống kê kết quả thực tế từ các vé bạn đã quét và đối chiếu, không phải công cụ dự đoán xổ số.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }
            .padding(16)
            .padding(.bottom, 80)
        }
        .background(AppTheme.surfaceBackground)
    }

    private var emptyStatsNotice: some View {
        Text("Chưa có dữ liệu thống kê. Hãy quét vé để hệ thống tổng hợp.")
            .font(.caption)
            .foregroundStyle(.secondary)
    }
}

private struct StatSummaryTile: View {
    let title: String
    let value: String
    let color: Color
    let icon: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(color)
            Text(value)
                .font(.headline.bold())
                .minimumScaleFactor(0.7)
                .lineLimit(1)
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .premiumCard()
    }
}

private struct StatRowItem: View {
    let title: String
    let scanned: Int
    let won: Int
    let prize: Int64

    var body: some View {
        VStack(spacing: 6) {
            HStack {
                Text(title).font(.subheadline.bold())
                Spacer()
                Text("\(scanned) vé • \(won) trúng")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            if prize > 0 {
                HStack {
                    Spacer()
                    Text("Thưởng: \(LotteryStatisticsCalculator.formatCurrency(prize))")
                        .font(.caption.bold())
                        .foregroundStyle(AppTheme.lotteryGreen)
                }
            }
            Divider()
        }
    }
}

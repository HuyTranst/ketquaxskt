import SwiftUI

/// Màn hình Kết quả dò vé - Đầy đủ 5 KHU VỰC và 2 nút kiểm chứng trực tiếp
struct ResultDetailView: View {
    let report: TicketCheckReport
    @Environment(\.dismiss) private var dismiss

    @State private var safariItem: IdentifiableURL?
    @State private var shareItems: [Any] = []
    @State private var showShareSheet = false

    var body: some View {
        CompatibleNavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    area1MainResultCard
                    area2DetailedComparisonTable
                    area3KQXSCard
                    area4MinhNgocCard
                    area5VerificationSummaryCard
                }
                .padding(16)
            }
            .background(AppTheme.surfaceBackground)
            .navigationTitle("Kết quả dò vé")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Đóng") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        if let img = ResultShareImageGenerator.renderImage(for: report) {
                            shareItems = [img]
                            showShareSheet = true
                        }
                    } label: {
                        Label("Chia sẻ", systemImage: "square.and.arrow.up")
                    }
                }
            }
            .sheet(item: $safariItem) { item in
                SafariWebView(url: item.url)
            }
            .sheet(isPresented: $showShareSheet) {
                ActivityShareSheet(items: shareItems)
            }
        }
    }

    // MARK: - KHU VỰC 1: KẾT QUẢ CHÍNH
    private var area1MainResultCard: some View {
        ZStack {
            VStack(spacing: 12) {
                if let imgData = report.ticket.imageData, let uiImg = UIImage(data: imgData) {
                    Image(uiImage: uiImg)
                        .resizable()
                        .scaledToFit()
                        .frame(maxHeight: 130)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }

                Text(report.status.rawValue)
                    .font(.title3.bold())
                    .multilineTextAlignment(.center)
                    .foregroundStyle(statusColor)

                HStack(spacing: 16) {
                    VStack {
                        Text("Đài xổ số")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(report.ticket.station.name)
                            .font(.subheadline.bold())
                    }
                    Divider().frame(height: 28)
                    VStack {
                        Text("Ngày mở thưởng")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(report.ticket.drawDateFormatted)
                            .font(.subheadline.bold())
                    }
                }

                Text(report.ticket.ticketNumber)
                    .font(.system(size: 32, weight: .heavy, design: .monospaced))
                    .tracking(4)
                    .foregroundStyle(AppTheme.textPrimary)
                    .padding(.vertical, 6)
                    .padding(.horizontal, 16)
                    .background(AppTheme.surfaceBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 12))

                if report.status == .won {
                    VStack(spacing: 4) {
                        Text("Trúng: \(report.wonTiers.map(\.tier.rawValue).joined(separator: " + "))")
                            .font(.headline)
                            .foregroundStyle(AppTheme.lotteryGreen)
                        Text("Tiền thưởng (\(report.ticketQuantity) vé): \(LotteryStatisticsCalculator.formatCurrency(report.totalPrizeAmount))")
                            .font(.title3.bold())
                            .foregroundStyle(AppTheme.lotteryRed)
                    }
                }

                Label(
                    report.verification.isFullyVerified
                        ? "Đã xác minh độc lập 2 nguồn"
                        : "Mức độ xác minh: Cần kiểm tra thêm",
                    systemImage: report.verification.isFullyVerified ? "checkmark.seal.fill" : "exclamationmark.shield.fill"
                )
                .font(.caption.bold())
                .foregroundStyle(report.verification.isFullyVerified ? AppTheme.lotteryGreen : .orange)
            }
            .frame(maxWidth: .infinity)
            .premiumCard()

            if report.status == .won {
                ConfettiBurstView()
            }
        }
    }

    // MARK: - KHU VỰC 2: BẢNG ĐỐI CHIẾU CHI TIẾT
    private var area2DetailedComparisonTable: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Bảng đối chiếu chi tiết (\(report.ticket.station.region.rawValue))")
                .font(.headline)

            if report.comparisonRows.isEmpty {
                Text("Chưa có bảng đối chiếu do chưa lấy đủ kết quả hợp lệ từ cả hai nguồn.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(report.comparisonRows) { row in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(row.tier.rawValue)
                                .font(.subheadline.bold())
                                .foregroundStyle(row.isWon ? AppTheme.lotteryGreen : AppTheme.textPrimary)
                            Text("(so \(row.compareDigitCount) số cuối)")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text(row.isWon ? "TRÚNG" : "Không trúng")
                                .font(.caption.bold())
                                .foregroundStyle(row.isWon ? AppTheme.lotteryGreen : .secondary)
                        }

                        FlowWinningNumbersView(
                            numbers: row.winningNumbers,
                            ticketNumber: row.ticketNumber,
                            compareDigits: row.compareDigitCount,
                            isWon: row.isWon
                        )

                        if let note = row.note {
                            Text(note)
                                .font(.caption2)
                                .foregroundStyle(AppTheme.lotteryGreen)
                        }
                        Divider()
                    }
                }
            }
        }
        .premiumCard()
    }

    // MARK: - KHU VỰC 3: KẾT QUẢ TỪ KQXS.VN
    private var area3KQXSCard: some View {
        SourceDetailCardView(
            title: "KẾT QUẢ TỪ KQXS.VN",
            stationName: report.ticket.station.name,
            dateString: report.ticket.drawDateFormatted,
            status: report.verification.kqxsStatus,
            result: report.verification.kqxsResult,
            region: report.ticket.station.region,
            buttonTitle: "[ KIỂM CHỨNG TRÊN KQXS.VN ]",
            onVerifyTap: { safariItem = IdentifiableURL(url: report.verification.kqxsURL) }
        )
    }

    // MARK: - KHU VỰC 4: KẾT QUẢ TỪ MINHNGOC.NET.VN
    private var area4MinhNgocCard: some View {
        SourceDetailCardView(
            title: "KẾT QUẢ TỪ MINHNGOC.NET.VN",
            stationName: report.ticket.station.name,
            dateString: report.ticket.drawDateFormatted,
            status: report.verification.minhNgocStatus,
            result: report.verification.minhNgocResult,
            region: report.ticket.station.region,
            buttonTitle: "[ KIỂM CHỨNG TRÊN MINH NGỌC ]",
            onVerifyTap: { safariItem = IdentifiableURL(url: report.verification.minhNgocURL) }
        )
    }

    // MARK: - KHU VỰC 5: TỔNG HỢP ĐỐI CHIẾU
    private var area5VerificationSummaryCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Tổng hợp đối chiếu hai nguồn")
                .font(.headline)

            SummaryRow(label: "KQXS.VN", value: report.verification.kqxsStatus.displayText, isOK: report.verification.kqxsStatus.isVerified)
            SummaryRow(label: "MINH NGỌC", value: report.verification.minhNgocStatus.displayText, isOK: report.verification.minhNgocStatus.isVerified)
            SummaryRow(label: "Hai nguồn trùng khớp", value: report.verification.sourcesMatch ? "Có" : "Không", isOK: report.verification.sourcesMatch)
            SummaryRow(
                label: "Kết quả cuối cùng",
                value: report.verification.isFullyVerified ? "Đã xác minh" : "Cần kiểm tra",
                isOK: report.verification.isFullyVerified
            )

            if !report.verification.mismatchDetails.isEmpty {
                ForEach(report.verification.mismatchDetails, id: \.self) { detail in
                    Text("• \(detail)")
                        .font(.caption)
                        .foregroundStyle(.orange)
                }
            }
        }
        .premiumCard()
    }

    private var statusColor: Color {
        switch report.status {
        case .won: return AppTheme.lotteryGreen
        case .lost: return .secondary
        case .noResult, .checking: return .blue
        case .sourceMismatch, .needsVerification: return .orange
        }
    }
}

private struct FlowWinningNumbersView: View {
    let numbers: [String]
    let ticketNumber: String
    let compareDigits: Int
    let isWon: Bool

    var body: some View {
        let ticketSuffix = String(ticketNumber.suffix(compareDigits))
        Text(numbers.map { num -> AttributedString in
            var attr = AttributedString(num + "  ")
            attr.font = .system(.subheadline, design: .monospaced)
            if String(num.suffix(compareDigits)) == ticketSuffix && isWon {
                attr.foregroundColor = AppTheme.lotteryGreen
                attr.font = .system(.subheadline, design: .monospaced).bold()
            } else {
                attr.foregroundColor = .primary
            }
            return attr
        }.reduce(AttributedString(), +))
    }
}

private struct SourceDetailCardView: View {
    let title: String
    let stationName: String
    let dateString: String
    let status: SourceFetchStatus
    let result: DrawResult?
    let region: LotteryRegion
    let buttonTitle: String
    let onVerifyTap: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(title)
                    .font(.headline)
                Spacer()
                Text(status.displayText)
                    .font(.caption.bold())
                    .foregroundStyle(status.isVerified ? AppTheme.lotteryGreen : .orange)
            }

            Text("Đài: \(stationName) • Ngày: \(dateString)")
                .font(.caption)
                .foregroundStyle(.secondary)

            if let res = result {
                ForEach(region.prizeTiersInOrder) { tier in
                    let nums = res.numbers(for: tier)
                    if !nums.isEmpty {
                        HStack(alignment: .top) {
                            Text(tier.rawValue)
                                .font(.caption.bold())
                                .frame(width: 82, alignment: .leading)
                            Text(nums.joined(separator: " - "))
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(tier == .special ? AppTheme.lotteryRed : .primary)
                        }
                    }
                }
                Text("Cập nhật lúc: \(res.fetchedAt.formatted(date: .omitted, time: .shortened))")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            Button(action: onVerifyTap) {
                Text(buttonTitle)
                    .font(.subheadline.bold())
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(AppTheme.lotteryRed.opacity(0.1))
                    .foregroundStyle(AppTheme.lotteryRed)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }
        }
        .premiumCard()
    }
}

private struct SummaryRow: View {
    let label: String
    let value: String
    let isOK: Bool

    var body: some View {
        HStack {
            Text(label)
                .font(.subheadline)
            Spacer()
            Text(value)
                .font(.subheadline.bold())
                .foregroundStyle(isOK ? AppTheme.lotteryGreen : .orange)
        }
    }
}

struct IdentifiableURL: Identifiable {
    let id = UUID()
    let url: URL
}

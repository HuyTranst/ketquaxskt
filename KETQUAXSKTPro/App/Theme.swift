import SwiftUI
import SafariServices
import UIKit

enum AppTheme {
    static let lotteryRed = Color(red: 211/255, green: 47/255, blue: 47/255)
    static let lotteryRedDark = Color(red: 168/255, green: 26/255, blue: 26/255)
    static let lotteryGold = Color(red: 245/255, green: 158/255, blue: 11/255)
    static let lotteryGreen = Color(red: 22/255, green: 163/255, blue: 74/255)
    static let surfaceBackground = Color(UIColor.systemGroupedBackground)
    static let surfaceCard = Color(UIColor.secondarySystemGroupedBackground)
    static let textPrimary = Color.primary
    static let textSecondary = Color.secondary
}

struct PremiumCardModifier: ViewModifier {
    var padding: CGFloat = 16
    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(AppTheme.surfaceCard)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 3)
    }
}

extension View {
    func premiumCard(padding: CGFloat = 16) -> some View {
        modifier(PremiumCardModifier(padding: padding))
    }
}

/// Trình duyệt trong ứng dụng dùng để kiểm chứng trực tiếp trên kqxs.vn và minhngoc.net.vn
struct SafariWebView: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> SFSafariViewController {
        let config = SFSafariViewController.Configuration()
        config.entersReaderIfAvailable = false
        let vc = SFSafariViewController(url: url, configuration: config)
        vc.preferredControlTintColor = UIColor(AppTheme.lotteryRed)
        return vc
    }

    func updateUIViewController(_ uiViewController: SFSafariViewController, context: Context) {}
}

/// Sheet chia sẻ ảnh/dữ liệu qua Zalo, Messenger, AirDrop hoặc Lưu ảnh
struct ActivityShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

/// Hiệu ứng pháo hoa nhẹ nhàng khi trúng thưởng
struct ConfettiBurstView: View {
    @State private var animate = false
    private let colors: [Color] = [AppTheme.lotteryRed, AppTheme.lotteryGold, .green, .orange, .pink]

    var body: some View {
        ZStack {
            ForEach(0..<18, id: \.self) { index in
                Circle()
                    .fill(colors[index % colors.count])
                    .frame(width: 8, height: 8)
                    .offset(
                        x: animate ? CGFloat.random(in: -140...140) : 0,
                        y: animate ? CGFloat.random(in: -90...70) : 0
                    )
                    .opacity(animate ? 0.0 : 0.9)
                    .scaleEffect(animate ? 1.2 : 0.4)
            }
        }
        .onAppear {
            withAnimation(.easeOut(duration: 1.6)) {
                animate = true
            }
        }
        .allowsHitTesting(false)
    }
}

/// Tạo ảnh thẻ kết quả đẹp để chia sẻ qua Zalo / Messenger
@MainActor
enum ResultShareImageGenerator {
    static func renderImage(for report: TicketCheckReport) -> UIImage? {
        let card = ShareableResultSnapshotView(report: report)
        let renderer = ImageRenderer(content: card)
        renderer.scale = 3.0
        return renderer.uiImage
    }
}

private struct ShareableResultSnapshotView: View {
    let report: TicketCheckReport

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("KETQUAXSKT PRO")
                    .font(.headline.bold())
                    .foregroundStyle(.white)
                Spacer()
                Text(report.ticket.drawDateFormatted)
                    .font(.subheadline.bold())
                    .foregroundStyle(.white.opacity(0.9))
            }
            .padding()
            .background(AppTheme.lotteryRed)

            VStack(alignment: .leading, spacing: 8) {
                Text(report.status.rawValue)
                    .font(.title3.bold())
                    .foregroundStyle(report.status == .won ? AppTheme.lotteryGreen : AppTheme.lotteryRed)

                Text("Đài: \(report.ticket.station.name) (\(report.ticket.station.region.rawValue))")
                    .font(.subheadline)
                Text("Số dự thưởng: \(report.ticket.ticketNumber)")
                    .font(.title2.monospacedDigit().bold())

                if report.totalPrizeAmount > 0 {
                    Text("Tổng thưởng: \(LotteryStatisticsCalculator.formatCurrency(report.totalPrizeAmount))")
                        .font(.headline)
                        .foregroundStyle(AppTheme.lotteryGreen)
                }

                Divider()
                HStack {
                    Text("KQXS.VN: \(report.verification.kqxsStatus.displayText)")
                    Spacer()
                    Text("Minh Ngọc: \(report.verification.minhNgocStatus.displayText)")
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
            .padding([.horizontal, .bottom])
        }
        .frame(width: 360)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

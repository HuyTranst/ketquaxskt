import SwiftUI
import SafariServices
import UIKit
import PhotosUI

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
        if #available(iOS 16.0, *) {
            let renderer = ImageRenderer(content: card)
            renderer.scale = 3.0
            return renderer.uiImage
        } else {
            let controller = UIHostingController(rootView: card)
            let targetSize = controller.sizeThatFits(in: CGSize(width: 360, height: 600))
            controller.view.bounds = CGRect(origin: .zero, size: targetSize)
            controller.view.backgroundColor = .clear
            let renderer = UIGraphicsImageRenderer(size: targetSize)
            return renderer.image { _ in
                controller.view.drawHierarchy(in: controller.view.bounds, afterScreenUpdates: true)
            }
        }
    }
}

/// Navigation container tương thích iOS 15, 16, 17+
struct CompatibleNavigationStack<Content: View>: View {
    @ViewBuilder let content: () -> Content

    var body: some View {
        if #available(iOS 16.0, *) {
            NavigationStack(root: content)
        } else {
            NavigationView(content: content)
                .navigationViewStyle(.stack)
        }
    }
}

/// Bộ chọn nhiều ảnh từ Thư viện / Zalo tương thích iOS 14.0+ (không bị giới hạn iOS 16+)
struct PhotoLibraryPicker: UIViewControllerRepresentable {
    var selectionLimit: Int = 10
    let onImagesPicked: ([UIImage]) -> Void
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> PHPickerViewController {
        var config = PHPickerConfiguration(photoLibrary: .shared())
        config.filter = .images
        config.selectionLimit = selectionLimit
        let picker = PHPickerViewController(configuration: config)
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: PHPickerViewController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    final class Coordinator: NSObject, PHPickerViewControllerDelegate {
        let parent: PhotoLibraryPicker

        init(parent: PhotoLibraryPicker) {
            self.parent = parent
        }

        func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
            parent.dismiss()
            guard !results.isEmpty else { return }

            let group = DispatchGroup()
            var loaded: [UIImage] = []
            let lock = NSLock()

            for res in results where res.itemProvider.canLoadObject(ofClass: UIImage.self) {
                group.enter()
                res.itemProvider.loadObject(ofClass: UIImage.self) { obj, _ in
                    if let img = obj as? UIImage {
                        lock.lock()
                        loaded.append(img)
                        lock.unlock()
                    }
                    group.leave()
                }
            }

            group.notify(queue: .main) {
                self.parent.onImagesPicked(loaded)
            }
        }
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

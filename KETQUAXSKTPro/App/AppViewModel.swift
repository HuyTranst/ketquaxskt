import Foundation
import UIKit
import SwiftUI

enum MainTab: Int, CaseIterable {
    case home = 0
    case history = 1
    case scan = 2
    case statistics = 3
    case news = 4
}

/// ViewModel trung tâm điều phối toàn bộ luồng quét vé, OCR, dò kết quả 2 nguồn và lưu lịch sử
@MainActor
final class AppViewModel: ObservableObject {
    @Published var selectedTab: MainTab = .home
    @Published var quickScanMode: Bool = false
    @Published var showScannerSheet: Bool = false
    @Published var showSettingsSheet: Bool = false
    @Published var showNotificationsSheet: Bool = false
    @Published var showMenuSheet: Bool = false

    // Trạng thái xử lý OCR & Dò vé
    @Published var isProcessingOCR: Bool = false
    @Published var isCheckingResults: Bool = false
    @Published var pendingTickets: [ScannedTicket] = []
    @Published var activeReport: TicketCheckReport?
    @Published var batchReports: [TicketCheckReport] = []

    // Dữ liệu trang chủ
    @Published var latestHomeResults: [DrawResult] = []
    @Published var isLoadingHomeResults: Bool = false

    // Tùy chọn AI API ngoài (không hardcode key)
    @AppStorage("external_ai_enabled") var externalAIEnabled: Bool = false
    @AppStorage("external_ai_api_key") var externalAIAPIKey: String = ""

    let historyStore: TicketHistoryStore
    let notificationManager: NotificationManager
    private let imageProcessor = ImageProcessor()
    private let aiRecognition = AIRecognition()
    private let ticketParser = TicketParser()
    private let matcher = LotteryMatcher()

    init(
        historyStore: TicketHistoryStore? = nil,
        notificationManager: NotificationManager? = nil
    ) {
        self.historyStore = historyStore ?? TicketHistoryStore()
        self.notificationManager = notificationManager ?? NotificationManager()
    }

    /// Xử lý một hoặc nhiều ảnh vé số từ Camera hoặc Thư viện (Zalo, Messenger...)
    func processImages(_ images: [UIImage], autoSplitMultipleTickets: Bool = true) async {
        guard !images.isEmpty else { return }
        isProcessingOCR = true
        defer { isProcessingOCR = false }

        var parsedList: [ScannedTicket] = []
        for img in images {
            let regions = autoSplitMultipleTickets
                ? await imageProcessor.detectMultipleTicketRegions(in: img)
                : [img]

            for ticketImg in regions {
                let bundle = await aiRecognition.recognizeTicket(from: ticketImg)
                let ticket = ticketParser.parse(bundle: bundle, originalImage: ticketImg)
                parsedList.append(ticket)
            }
        }

        pendingTickets = parsedList

        // Chế độ quét nhanh: tự động dò ngay nếu nhận dạng đạt độ tin cậy cao
        if quickScanMode, parsedList.count == 1, let first = parsedList.first, first.canAutoCheck {
            await checkSingleTicket(first, quantity: 1)
        }
    }

    /// Dò một vé sau khi người dùng đã xác nhận/chỉnh sửa
    func checkSingleTicket(_ ticket: ScannedTicket, quantity: Int = 1) async {
        isCheckingResults = true
        defer { isCheckingResults = false }

        var confirmedTicket = ticket
        confirmedTicket.isUserConfirmed = true

        let report = await matcher.checkTicket(confirmedTicket, ticketQuantity: quantity)
        activeReport = report
        historyStore.save(report: report)
    }

    /// Dò đồng loạt nhiều vé cùng lúc
    func checkBatchTickets(_ tickets: [ScannedTicket]) async {
        isCheckingResults = true
        defer { isCheckingResults = false }

        var reports: [TicketCheckReport] = []
        for var ticket in tickets {
            ticket.isUserConfirmed = true
            let report = await matcher.checkTicket(ticket, ticketQuantity: 1)
            reports.append(report)
            historyStore.save(report: report)
        }
        batchReports = reports
        if let first = reports.first {
            activeReport = first
        }
    }

    /// Dò lại một vé từ Lịch sử
    func recheckHistoryRecord(_ record: TicketHistoryRecord) async {
        await checkSingleTicket(record.ticket, quantity: 1)
    }

    /// Tải kết quả xổ số mới nhất cho Trang chủ
    func loadLatestHomeResults() async {
        guard !isLoadingHomeResults else { return }
        isLoadingHomeResults = true
        defer { isLoadingHomeResults = false }

        let kqxs = KQXSProvider()
        let today = Date()
        let stationsToday = Array(LotterySchedule.stations(for: today).prefix(3))
        var loaded: [DrawResult] = []

        for station in stationsToday {
            let res = await kqxs.fetchResult(station: station, date: today)
            if res.status.isVerified, let r = res.result,
               !loaded.contains(where: { $0.stationId == r.stationId && $0.drawDateString == r.drawDateString }) {
                loaded.append(r)
            } else if let yesterday = Calendar.current.date(byAdding: .day, value: -1, to: today) {
                let fallbackStations = LotterySchedule.stations(for: yesterday)
                if let st = fallbackStations.first(where: { st in
                    !loaded.contains(where: { $0.stationId == st.id })
                }) {
                    let yRes = await kqxs.fetchResult(station: st, date: yesterday)
                    if yRes.status.isVerified, let yr = yRes.result,
                       !loaded.contains(where: { $0.stationId == yr.stationId && $0.drawDateString == yr.drawDateString }) {
                        loaded.append(yr)
                    }
                }
            }
        }
        latestHomeResults = loaded
    }
}

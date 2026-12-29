import Foundation
import UserNotifications

/// Module quản lý nhắc lịch xổ số và thông báo kết quả
@MainActor
final class NotificationManager: ObservableObject {
    @Published var isAuthorized = false
    @Published var southReminderEnabled = false
    @Published var centralReminderEnabled = false
    @Published var northReminderEnabled = false

    func requestAuthorization() async -> Bool {
        let center = UNUserNotificationCenter.current()
        do {
            let granted = try await center.requestAuthorization(options: [.alert, .sound, .badge])
            isAuthorized = granted
            return granted
        } catch {
            return false
        }
    }

    func scheduleDailyDrawReminder(for region: LotteryRegion, enabled: Bool) async {
        let identifier = "draw_reminder_\(region.kqxsPathPrefix)"
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [identifier])

        guard enabled else { return }
        if !isAuthorized {
            let granted = await requestAuthorization()
            guard granted else { return }
        }

        var dateComponents = DateComponents()
        dateComponents.timeZone = TimeZone(identifier: "Asia/Ho_Chi_Minh")
        switch region {
        case .south:
            dateComponents.hour = 16
            dateComponents.minute = 35
        case .central:
            dateComponents.hour = 17
            dateComponents.minute = 35
        case .north:
            dateComponents.hour = 18
            dateComponents.minute = 35
        }

        let content = UNMutableNotificationContent()
        content.title = "Đã có kết quả Xổ số \(region.rawValue)"
        content.body = "Mở KETQUAXSKT PRO để quét và dò vé số hôm nay từ 2 nguồn KQXS.VN & Minh Ngọc."
        content.sound = .default

        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)
        let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
        try? await center.add(request)
    }

    func schedulePendingTicketReminder(unverifiedCount: Int) {
        guard unverifiedCount > 0 else { return }
        let content = UNMutableNotificationContent()
        content.title = "Bạn có \(unverifiedCount) vé chưa dò xong"
        content.body = "Nhấn để kiểm tra lại kết quả xổ số kiến thiết."
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 3600, repeats: false)
        let request = UNNotificationRequest(identifier: "pending_ticket_reminder", content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)
    }
}

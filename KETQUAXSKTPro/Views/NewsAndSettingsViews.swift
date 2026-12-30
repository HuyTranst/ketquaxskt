import SwiftUI

struct NewsView: View {
    private let articles: [(title: String, tag: String, summary: String)] = [
        (
            "Quy định thời hạn lĩnh thưởng vé số kiến thiết",
            "Pháp lý",
            "Vé trúng thưởng có giá trị lĩnh thưởng trong thời hạn 30 ngày kể từ ngày xác định kết quả mở thưởng. Quá thời hạn trên, vé không còn giá trị lĩnh thưởng."
        ),
        (
            "Cách phân biệt dãy số dự thưởng và số seri trên vé",
            "Hướng dẫn",
            "Dãy số dự thưởng luôn gồm 6 chữ số (Miền Nam, Miền Trung) hoặc 5 chữ số (Miền Bắc), in kích thước lớn. Mã seri/ký hiệu thường gồm chữ cái và số nhỏ hơn."
        ),
        (
            "Cơ cấu Giải Phụ Đặc biệt và Giải Khuyến khích",
            "Thể lệ",
            "Miền Nam & Miền Trung: Giải Phụ ĐB (50 triệu) trúng 5 số cuối Giải ĐB; Giải Khuyến khích (6 triệu) trùng số đầu và sai 1 số bất kỳ trong 5 số còn lại."
        ),
        (
            "Lưu ý bảo quản vé số khi trúng giải",
            "Kinh nghiệm",
            "Vé trúng thưởng phải còn nguyên hình, nguyên khổ, không rách rời, không chắp vá, không tẩy xóa, sửa chữa thông tin."
        )
    ]

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                ForEach(articles, id: \.title) { item in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(item.tag.uppercased())
                            .font(.caption2.bold())
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(AppTheme.lotteryRed.opacity(0.12))
                            .foregroundStyle(AppTheme.lotteryRed)
                            .clipShape(Capsule())
                        Text(item.title)
                            .font(.headline)
                        Text(item.summary)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .premiumCard()
                }
            }
            .padding(16)
            .padding(.bottom, 80)
        }
        .background(AppTheme.surfaceBackground)
    }
}

struct NotificationSettingsSheet: View {
    @ObservedObject var notificationManager: NotificationManager
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        CompatibleNavigationStack {
            Form {
                Section("Nhắc lịch mở thưởng hàng ngày") {
                    Toggle("Miền Nam (16:35)", isOn: $notificationManager.southReminderEnabled)
                        .onChange(of: notificationManager.southReminderEnabled) { val in
                            Task { await notificationManager.scheduleDailyDrawReminder(for: .south, enabled: val) }
                        }
                    Toggle("Miền Trung (17:35)", isOn: $notificationManager.centralReminderEnabled)
                        .onChange(of: notificationManager.centralReminderEnabled) { val in
                            Task { await notificationManager.scheduleDailyDrawReminder(for: .central, enabled: val) }
                        }
                    Toggle("Miền Bắc (18:35)", isOn: $notificationManager.northReminderEnabled)
                        .onChange(of: notificationManager.northReminderEnabled) { val in
                            Task { await notificationManager.scheduleDailyDrawReminder(for: .north, enabled: val) }
                        }
                }
                Section {
                    Button("Yêu cầu cấp quyền thông báo") {
                        Task { _ = await notificationManager.requestAuthorization() }
                    }
                }
            }
            .navigationTitle("Thông báo")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Xong") { dismiss() }
                }
            }
        }
    }
}

struct AppSettingsSheet: View {
    @ObservedObject var viewModel: AppViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        CompatibleNavigationStack {
            Form {
                Section("Chế độ quét") {
                    Toggle("Chế độ quét nhanh (tự dò khi tin cậy ≥ 85%)", isOn: $viewModel.quickScanMode)
                }

                Section {
                    Toggle("Bật AI API bên ngoài (tùy chọn)", isOn: $viewModel.externalAIEnabled)
                    if viewModel.externalAIEnabled {
                        SecureField("Nhập API Key của bạn", text: $viewModel.externalAIAPIKey)
                        Text("Lưu ý bảo mật: Khi bật tùy chọn này, ảnh vé có thể được gửi lên máy chủ AI bên ngoài để hỗ trợ nhận dạng. Mặc định ứng dụng xử lý hoàn toàn trên thiết bị bằng Apple Vision & Core ML.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                } header: {
                    Text("Nhận dạng AI")
                }

                Section("Nguồn dữ liệu đối chiếu") {
                    HStack { Text("Nguồn 1"); Spacer(); Text("https://www.kqxs.vn").foregroundStyle(.secondary) }
                    HStack { Text("Nguồn 2"); Spacer(); Text("https://www.minhngoc.net.vn").foregroundStyle(.secondary) }
                }

                Section("Thông tin ứng dụng") {
                    HStack { Text("Tên ứng dụng"); Spacer(); Text("KETQUAXSKT PRO").foregroundStyle(.secondary) }
                    HStack { Text("Bundle ID"); Spacer(); Text("com.huytranst.ketquaxskt").foregroundStyle(.secondary) }
                    HStack { Text("Phiên bản"); Spacer(); Text("1.0.0").foregroundStyle(.secondary) }
                }
            }
            .navigationTitle("Cài đặt")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Xong") { dismiss() }
                }
            }
        }
    }
}

struct QuickMenuSheet: View {
    @ObservedObject var viewModel: AppViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        CompatibleNavigationStack {
            List {
                Section("Danh sách các đài theo miền") {
                    ForEach(LotteryRegion.allCases) { region in
                        DisclosureGroup(region.rawValue) {
                            ForEach(LotterySchedule.allStations.filter { $0.region == region }) { st in
                                HStack {
                                    Text(st.name)
                                    Spacer()
                                    Text(st.code)
                                        .font(.caption.monospaced())
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                }
                Section("Tiện ích") {
                    Button("Mở Camera quét vé") {
                        dismiss()
                        viewModel.showScannerSheet = true
                    }
                    Button("Cài đặt nhắc lịch xổ số") {
                        dismiss()
                        viewModel.showNotificationsSheet = true
                    }
                }
            }
            .navigationTitle("Menu KETQUAXSKT PRO")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Đóng") { dismiss() }
                }
            }
        }
    }
}

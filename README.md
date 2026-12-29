# KETQUAXSKT PRO – Ứng dụng iOS AI Quét & Dò Vé Số Kiến Thiết

**KETQUAXSKT PRO** (`com.huytranst.ketquaxskt`) là ứng dụng iOS thuần (Swift / SwiftUI) chuyên dùng để quét vé số kiến thiết Việt Nam 3 miền (Miền Bắc, Miền Trung, Miền Nam), nhận dạng thông tin bằng AI/OCR đa lớp ngay trên thiết bị, tự động truy vấn và **đối chiếu độc lập từ hai nguồn** (`kqxs.vn` và `minhngoc.net.vn`) trước khi kết luận trúng thưởng.

---

## Tính năng nổi bật

- **Quét vé AI đa lớp & chống nhận dạng sai**:
  - Hỗ trợ chụp trực tiếp bằng Camera (`AVFoundation`), chụp liên tiếp nhiều vé, hoặc chọn nhiều ảnh từ Thư viện / ảnh tải về từ Zalo, Messenger.
  - Tự động phát hiện viền vé, căn chỉnh góc nghiêng (`VNDetectRectanglesRequest` + `CIPerspectiveCorrection`), tăng tương phản, lọc nhiễu hoa văn và phóng to vùng chứa số.
  - Chạy kiểm tra chéo 3–4 luồng Apple Vision OCR độc lập; đánh dấu chữ số nghi vấn và hiển thị mức độ tin cậy theo phần trăm (%).
  - Cho phép người dùng kiểm tra, sửa thủ công đài, ngày mở thưởng và dãy số trước khi dò.
- **Đối chiếu độc lập hai nguồn dữ liệu**:
  - Truy vấn song song từ `https://www.kqxs.vn` và `https://www.minhngoc.net.vn`.
  - Xác minh đúng ngày mở thưởng (chống lỗi trang web tự động fallback về ngày khác khi chưa có kết quả), đúng tỉnh/đài và so khớp từng hạng giải.
  - Tuyệt đối không báo trúng thưởng nếu hai nguồn không khớp hoặc chưa đủ dữ liệu xác minh.
- **Màn hình kết quả 5 khu vực chi tiết**:
  - Kết quả chính (kèm hiệu ứng chúc mừng khi trúng thưởng), bảng đối chiếu từng hạng giải theo đúng luật Miền Bắc / Miền Trung / Miền Nam, thẻ dữ liệu riêng cho KQXS.VN & Minh Ngọc kèm nút **[ KIỂM CHỨNG ]** mở đúng trang ngày & đài trong `SFSafariViewController`, và bảng tổng hợp đối chiếu.
- **Lịch sử, Thống kê & Tiện ích**:
  - Lưu trữ lịch sử quét cục bộ trên iPhone, tìm kiếm/lọc vé trúng, sao lưu & phục hồi tệp JSON.
  - Thống kê trực quan theo tỉnh, tháng, năm bằng Swift Charts.
  - Nhắc lịch mở thưởng hàng ngày và xuất ảnh kết quả để chia sẻ qua Zalo, Messenger.

---

## Kiến trúc mã nguồn

```text
KETQUAXSKTPro/
├── App/
│   ├── KETQUAXSKTProApp.swift
│   ├── AppViewModel.swift
│   └── Theme.swift
├── Models/
│   └── LotteryModels.swift
├── Modules/
│   ├── CameraScanner/          # AVFoundation camera, flash, chụp liên tiếp
│   ├── ImageProcessor/         # Phát hiện viền vé, chỉnh nghiêng, tăng nét, ROI crop
│   ├── AIRecognition/          # Apple Vision OCR đa luồng & kiểm tra chéo
│   ├── TicketParser/           # Phân tách ngày, đài, seri, số dự thưởng
│   ├── LotterySchedule/        # Cơ sở dữ liệu 3 miền & lịch mở thưởng
│   ├── LotteryResultProvider/  # Protocol chuẩn mở rộng nguồn dữ liệu
│   ├── KQXSProvider/           # Truy vấn & parser https://www.kqxs.vn
│   ├── MinhNgocProvider/       # Truy vấn & parser https://www.minhngoc.net.vn
│   ├── LotteryMatcher/         # Đối chiếu 2 nguồn & tính thưởng 3 miền
│   ├── TicketHistory/          # Lưu trữ cục bộ & sao lưu/phục hồi JSON
│   ├── Statistics/             # Thống kê theo tỉnh, tháng, năm
│   └── NotificationManager/    # Nhắc lịch mở thưởng UNUserNotificationCenter
└── Views/
    ├── MainTabView.swift
    ├── HomeView.swift
    ├── ScannerView.swift
    ├── ResultDetailView.swift
    ├── HistoryView.swift
    ├── StatisticsView.swift
    └── NewsAndSettingsViews.swift
```

---

## Build tự động bằng GitHub Actions

Mỗi lần push lên nhánh `main`, workflow [`.github/workflows/build-ipa.yml`](.github/workflows/build-ipa.yml) trên `macos-15` sẽ tự động:
1. Sinh `.xcodeproj` từ `project.yml` bằng `xcodegen`.
2. Chạy toàn bộ Unit Test (`KETQUAXSKTProTests`) trên iOS Simulator.
3. Build bản `Release` không cần chứng chỉ Apple Developer trả phí (`CODE_SIGNING_ALLOWED=NO`).
4. Đóng gói file `Build/KETQUAXSKTPro.ipa`, lưu log tại `Build/build.log` và `Build/test.log`, đồng thời upload lên GitHub Actions Artifacts.

---

## Hướng dẫn cài đặt IPA qua TrollStore

### 1. Kiểm tra khả năng tương thích
- **TrollStore** chỉ hỗ trợ các thiết bị iPhone chạy **iOS 14.0 beta 2 – 16.6.1**, **16.7 RC (20H18)** và **iOS 17.0** (tùy thuộc phương thức cài TrollStore cho từng dòng chip).
- Đối với các phiên bản iOS mới hơn (ví dụ iOS 17.1+ hoặc iOS 18+) chưa có lỗ hổng CoreTrust cho TrollStore, file IPA unsigned này cần được ký lại bằng **AltStore**, **SideStore**, hoặc **Sideloadly** với Apple ID cá nhân.

### 2. Các bước cài đặt trên thiết bị tương thích TrollStore
1. Tải file `Build/KETQUAXSKTPro.ipa` từ thư mục `Build/` của repository hoặc từ mục **Actions → Artifacts**.
2. Mở ứng dụng **Files (Tệp)** trên iPhone, tìm đến file `KETQUAXSKTPro.ipa`.
3. Nhấn giữ hoặc mở file → chọn **Chia sẻ (Share)** → chọn **TrollStore**.
4. Nhấn **Install** để cài đặt vĩnh viễn không cần gia hạn chứng chỉ 7 ngày.

### 3. Xử lý lỗi cài đặt thường gặp
- **Không thấy tùy chọn mở bằng TrollStore**: Hãy mở trực tiếp ứng dụng TrollStore → nhấn dấu `+` ở góc trên bên phải → chọn `Install IPA File` → trỏ tới `KETQUAXSKTPro.ipa`.
- **Lỗi `Error 175` / `CoreTrust` khi cài**: Phiên bản iOS trên máy không nằm trong danh sách hỗ trợ TrollStore hoặc chưa cài Persistence Helper đúng cách. Hãy kiểm tra lại phiên bản iOS hoặc dùng **Sideloadly / AltStore** để ký lại IPA.
- **Không mở được camera hoặc thư viện ảnh**: Vào **Cài đặt iPhone → KETQUAXSKT PRO** và cấp quyền Camera & Ảnh.

# KETQUAXSKT PRO – Hướng Dẫn Sử Dụng, Cài Đặt & Kiến Trúc (iOS & Android)

**KETQUAXSKT PRO** (`com.huytranst.ketquaxskt`) là ứng dụng đa nền tảng (**iOS Swift/SwiftUI** & **Android Kotlin/Jetpack Compose**) chuyên dùng để quét vé số kiến thiết Việt Nam 3 miền (Miền Bắc, Miền Trung, Miền Nam), nhận dạng bằng AI/OCR ngay trên thiết bị, tự động truy vấn và **đối chiếu độc lập hai nguồn** (`https://www.kqxs.vn` và `https://www.minhngoc.net.vn`) trước khi kết luận trúng thưởng.

---

## 1. Các tệp cài đặt trong thư mục `Build/`

- **iOS (TrollStore)**: `Build/KETQUAXSKTPro.ipa`
  - Build ở cấu hình `Release`, `MinimumOSVersion: 15.0` (tương thích iOS 15.0 trở lên), đã tích hợp `AppIcon` (`1024×1024`) và ký ad-hoc kèm DER entitlements (`LC_CODE_SIGNATURE`) để không bị văng khi mở trên TrollStore.
- **Android**: `Build/KETQUAXSKTPro.apk`
  - Build `Release` (ký sẵn để cài trực tiếp trên Android 7.0 / API 24 trở lên), tích hợp CameraX, ML Kit OCR, Custom Tabs và `ic_launcher`.
- **Log kiểm chứng**:
  - `Build/build.log` (log biên dịch iOS)
  - `Build/android-build.log` (log kiểm thử và biên dịch Android)

---

## 2. Hướng dẫn cài đặt

### A. Cài đặt trên iPhone qua TrollStore (`KETQUAXSKTPro.ipa`)
1. **Kiểm tra tương thích**: TrollStore hỗ trợ iOS **14.0 beta 2 – 16.6.1**, **16.7 RC (20H18)** và **17.0** (tùy thiết bị). Với iOS 17.1+ hoặc iOS 18+, cần ký lại IPA bằng AltStore / SideStore / Sideloadly với Apple ID cá nhân.
2. **Các bước cài đặt**:
   - Tải tệp `Build/KETQUAXSKTPro.ipa` từ repository hoặc từ GitHub Actions Artifacts.
   - Mở tệp bằng **Files (Tệp)** → chọn **Chia sẻ (Share)** → chọn **TrollStore** → nhấn **Install** (hoặc mở TrollStore → dấu `+` → `Install IPA File`).
3. **Cấp quyền khi sử dụng**: Cho phép quyền **Camera** và **Thư viện ảnh** khi ứng dụng yêu cầu để quét vé trực tiếp hoặc chọn ảnh từ Zalo/Messenger.

### B. Cài đặt trên Android (`KETQUAXSKTPro.apk`)
1. Tải tệp `Build/KETQUAXSKTPro.apk`.
2. Mở tệp `.apk` trên điện thoại Android, bật **Cho phép cài đặt từ nguồn này** nếu được hỏi và nhấn **Cài đặt**.
3. Cấp quyền **Camera** khi mở trình quét vé.

---

## 3. Hướng dẫn sử dụng ứng dụng

1. **Quét vé (Nút tròn đỏ ở chính giữa thanh điều hướng dưới)**:
   - Chụp trực tiếp một hoặc nhiều vé liên tiếp, hoặc chọn ảnh vé tải về từ Zalo/Messenger.
   - Ứng dụng tự động phát hiện viền vé, căn chỉnh góc nghiêng, tăng tương phản và đọc chéo nhiều luồng OCR.
2. **Kiểm tra & Xác nhận trước khi dò**:
   - Xem ảnh vé, độ tin cậy nhận dạng (%) và các cảnh báo chữ số nghi vấn (nếu có).
   - Có thể chỉnh sửa thủ công **Dãy số dự thưởng**, **Đài xổ số**, **Ngày mở thưởng** và **Số lượng vé** trước khi nhấn **Xác nhận & Dò vé ngay**.
3. **Màn hình Kết quả 5 khu vực**:
   - **Khu vực 1**: Kết quả chính (trúng/không trúng/cảnh báo), giải trúng, tiền thưởng, mức độ xác minh.
   - **Khu vực 2**: Bảng đối chiếu chi tiết từng giải theo đúng cơ cấu Miền Bắc (5 số, không Giải Tám) hoặc Miền Nam/Trung (6 số, có Giải Tám, Phụ ĐB, Khuyến khích).
   - **Khu vực 3 & 4**: Dữ liệu lấy từ `KQXS.VN` và `MINHNGOC.NET.VN` kèm nút **[ KIỂM CHỨNG TRÊN KQXS.VN ]** / **[ KIỂM CHỨNG TRÊN MINH NGỌC ]** mở đúng trang ngày & đài.
   - **Khu vực 5**: Tổng hợp đối chiếu 2 nguồn.
4. **Lịch sử & Thống kê**: Lưu cục bộ trên thiết bị, tìm kiếm/lọc vé trúng, sao lưu & phục hồi tệp JSON (iOS) và xem thống kê thực tế theo tỉnh/tháng/năm.

---

## 4. Kiến trúc mã nguồn

```text
ketquaxskt/
├── project.yml                    # Cấu hình XcodeGen cho iOS (KETQUAXSKTPro + Tests)
├── KETQUAXSKTPro/                 # Mã nguồn iOS (Swift / SwiftUI / Vision / AVFoundation)
│   ├── App/                       # AppEntry, AppViewModel, Theme
│   ├── Models/                    # LotteryModels
│   ├── Modules/                   # CameraScanner, ImageProcessor, AIRecognition, TicketParser,
│   │                              # LotterySchedule, KQXSProvider, MinhNgocProvider, LotteryMatcher,
│   │                              # TicketHistory, Statistics, NotificationManager
│   └── Views/                     # MainTabView, HomeView, ScannerView, ResultDetailView, HistoryView, ...
├── KETQUAXSKTProTests/            # Unit Tests iOS (OCR & LotteryMatcher)
├── Android/                       # Mã nguồn Android (Kotlin / Jetpack Compose / CameraX / ML Kit)
├── Build/                         # Đầu ra tự động: KETQUAXSKTPro.ipa, KETQUAXSKTPro.apk, logs
├── .github/workflows/build-ipa.yml# CI/CD build song song cả IPA và APK trên mỗi lần push
└── huongdan.md                    # Tài liệu hướng dẫn duy nhất của dự án
```

---

## 5. Tổng hợp các lỗi đã gặp và đã khắc phục triệt để

1. **Lỗi không tìm thấy `.app` khi đóng gói `.ipa` bằng `xcodebuild archive`**:
   - *Khắc phục*: Chuyển sang `xcodebuild build -derivedDataPath` để lấy trực tiếp `KETQUAXSKTPro.app` và đóng gói `Build/KETQUAXSKTPro.ipa`.
2. **Lỗi biên dịch Swift 6 / Xcode 26.6 (`@MainActor` default parameter trong `AppViewModel`)**:
   - *Khắc phục*: Chuyển tham số khởi tạo `historyStore` và `notificationManager` thành optional injection trong `AppViewModel.init`.
3. **Lỗi treo Apple Vision OCR trên iOS Simulator (`testVisionOCROnSynthesizedKienGiangTicketImage`)**:
   - *Khắc phục*: Chạy các luồng `VNRecognizeTextRequest` tuần tự trên queue chuyên biệt và bật `usesCPUOnly = true` khi chạy trên Simulator.
4. **Lỗi trùng ID trong `ForEach` ở `HomeView` khi fallback kết quả**:
   - *Khắc phục*: Loại bỏ trùng lặp theo `stationId + drawDateString` trong `AppViewModel.loadLatestHomeResults()`.
5. **Lỗi app văng ngay khi vừa mở trên iPhone (TrollStore)**:
   - *Nguyên nhân*: Binary thiếu chữ ký ad-hoc (`LC_CODE_SIGNATURE: False`) và `MinimumOSVersion` đặt `17.0` khiến máy iOS 15/16 bị crash khi khởi chạy.
   - *Khắc phục*: Hạ `deploymentTarget` xuống **iOS 15.0** (bổ sung wrapper tương thích `CompatibleNavigationStack`, `PhotoLibraryPicker`, fallback `Chart` cho iOS 15), đồng thời chạy `codesign --force --sign - --generate-entitlement-der` trước khi nén `.ipa`.
6. **Lỗi trang Minh Ngọc tự trả kết quả ngày cũ khi ngày cần dò chưa xổ**:
   - *Khắc phục*: `MinhNgocProvider` trích xuất ngày thực tế trong bảng kết quả và đối chiếu nghiêm ngặt với ngày cần dò; trả về `dateMismatch` nếu không khớp.
7. **Lỗi thiếu biểu tượng ứng dụng & nghẽn runner GitHub Actions (`Node.js 20`, `setup-java@v4`, tranh 2 macOS runner)**:
   - *Khắc phục*: Tạo `AppIcon.png` (`1024×1024` RGB) cho iOS và `ic_launcher.png` cho Android; nâng toàn bộ GitHub Actions lên `@v5` (hỗ trợ Node 24) và gộp còn 1 macOS runner duy nhất chạy song song với runner Ubuntu build APK.

---

## 6. Xử lý sự cố thường gặp khi cài đặt

- **TrollStore báo lỗi `Error 175` / `CoreTrust`**: Phiên bản iOS trên máy không nằm trong danh sách hỗ trợ TrollStore hoặc chưa cài Persistence Helper. Hãy dùng **Sideloadly / AltStore** để ký lại tệp `Build/KETQUAXSKTPro.ipa`.
- **Không mở được Camera hoặc Thư viện ảnh**: Vào **Cài đặt thiết bị → KETQUAXSKT PRO** và bật quyền Camera & Ảnh.
- **Android chặn cài đặt APK**: Bật tùy chọn **Cài đặt ứng dụng không xác định (Install unknown apps)** cho trình quản lý tệp hoặc trình duyệt đang dùng.

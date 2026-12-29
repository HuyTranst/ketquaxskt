import Foundation

/// Khu vực xổ số kiến thiết Việt Nam
enum LotteryRegion: String, Codable, CaseIterable, Identifiable {
    case south = "Miền Nam"
    case central = "Miền Trung"
    case north = "Miền Bắc"

    var id: String { rawValue }

    var expectedTicketDigitCount: Int {
        switch self {
        case .south, .central: return 6
        case .north: return 5
        }
    }

    var prizeTiersInOrder: [PrizeTier] {
        switch self {
        case .south, .central:
            return [.special, .first, .second, .third, .fourth, .fifth, .sixth, .seventh, .eighth]
        case .north:
            return [.special, .first, .second, .third, .fourth, .fifth, .sixth, .seventh]
        }
    }

    var kqxsPathPrefix: String {
        switch self {
        case .south: return "mien-nam"
        case .central: return "mien-trung"
        case .north: return "mien-bac"
        }
    }

    var minhNgocPathPrefix: String {
        switch self {
        case .south: return "mien-nam"
        case .central: return "mien-trung"
        case .north: return "mien-bac"
        }
    }

    var drawHourDescription: String {
        switch self {
        case .south: return "16:15"
        case .central: return "17:15"
        case .north: return "18:15"
        }
    }
}

/// Các hạng giải thưởng xổ số kiến thiết
enum PrizeTier: String, Codable, CaseIterable, Identifiable {
    case special = "Đặc biệt"
    case subSpecial = "Phụ Đặc biệt"
    case consolation = "Khuyến khích"
    case first = "Giải Nhất"
    case second = "Giải Nhì"
    case third = "Giải Ba"
    case fourth = "Giải Tư"
    case fifth = "Giải Năm"
    case sixth = "Giải Sáu"
    case seventh = "Giải Bảy"
    case eighth = "Giải Tám"

    var id: String { rawValue }

    /// Số chữ số cuối cần đối chiếu theo khu vực
    func compareDigitsCount(for region: LotteryRegion) -> Int {
        switch region {
        case .south, .central:
            switch self {
            case .special: return 6
            case .subSpecial, .consolation: return 6
            case .first, .second, .third, .fourth: return 5
            case .fifth, .sixth: return 4
            case .seventh: return 3
            case .eighth: return 2
            }
        case .north:
            switch self {
            case .special, .first, .second, .third: return 5
            case .subSpecial, .consolation: return 5
            case .fourth, .fifth: return 4
            case .sixth: return 3
            case .seventh: return 2
            case .eighth: return 0
            }
        }
    }

    /// Tiền thưởng chuẩn (VNĐ) cho mỗi vé mệnh giá 10.000đ
    func prizeAmount(for region: LotteryRegion) -> Int64 {
        switch region {
        case .south, .central:
            switch self {
            case .special: return 2_000_000_000
            case .subSpecial: return 50_000_000
            case .consolation: return 6_000_000
            case .first: return 30_000_000
            case .second: return 15_000_000
            case .third: return 10_000_000
            case .fourth: return 3_000_000
            case .fifth: return 1_000_000
            case .sixth: return 400_000
            case .seventh: return 200_000
            case .eighth: return 100_000
            }
        case .north:
            switch self {
            case .special: return 500_000_000
            case .subSpecial: return 25_000_000
            case .consolation: return 40_000
            case .first: return 10_000_000
            case .second: return 5_000_000
            case .third: return 1_000_000
            case .fourth: return 400_000
            case .fifth: return 200_000
            case .sixth: return 100_000
            case .seventh: return 40_000
            case .eighth: return 0
            }
        }
    }
}

/// Thông tin một đài xổ số kiến thiết
struct LotteryStation: Codable, Hashable, Identifiable {
    let id: String
    let name: String
    let fullName: String
    let code: String
    let region: LotteryRegion
    let kqxsSlug: String
    let minhNgocSlug: String
    /// Calendar weekday: 1 = Chủ Nhật, 2 = Thứ Hai, ..., 7 = Thứ Bảy
    let drawWeekdays: [Int]
    let keywords: [String]
}

/// Nguồn dữ liệu kết quả xổ số
enum ResultSourceType: String, Codable {
    case kqxs = "KQXS.VN"
    case minhNgoc = "MINHNGOC.NET.VN"
}

/// Trạng thái truy vấn từ một nguồn
enum SourceFetchStatus: Equatable {
    case verified
    case noDataYet
    case dateMismatch(expected: String, actual: String)
    case stationMismatch
    case networkError(String)

    var displayText: String {
        switch self {
        case .verified: return "Đã xác minh"
        case .noDataYet: return "Chưa có dữ liệu"
        case .dateMismatch(let expected, let actual):
            return "Lệch ngày (\(actual) ≠ \(expected))"
        case .stationMismatch:
            return "Không khớp đài"
        case .networkError(let msg):
            return "Lỗi kết nối: \(msg)"
        }
    }

    var isVerified: Bool {
        if case .verified = self { return true }
        return false
    }
}

/// Kết quả xổ số lấy được từ một nguồn
struct DrawResult: Codable, Equatable {
    let stationId: String
    let stationName: String
    let region: LotteryRegion
    let drawDateString: String // dd/MM/yyyy
    let source: ResultSourceType
    let prizes: [String: [String]] // PrizeTier.rawValue -> list numbers
    let specialSymbols: [String]
    let ticketTypeCode: String?
    let fetchedAt: Date
    let sourceURL: String

    func numbers(for tier: PrizeTier) -> [String] {
        prizes[tier.rawValue] ?? []
    }
}

/// Thông tin vé số đã quét & bóc tách
struct ScannedTicket: Identifiable, Codable, Equatable {
    let id: UUID
    var imageData: Data?
    var croppedNumberImageData: Data?
    var companyName: String
    var provinceName: String
    var station: LotteryStation
    var drawDate: Date
    var weekdayText: String
    var serialNumber: String
    var ticketNumber: String
    var denomination: Int
    var ticketType: String
    var ocrConfidence: Double // 0.0 ... 1.0
    var digitConfidences: [Double]
    var suspiciousDigitIndices: [Int]
    var isUserConfirmed: Bool
    var ocrCrossCheckNotes: [String]
    var createdAt: Date

    var drawDateFormatted: String {
        LotteryDateFormatter.ddMMyyyy.string(from: drawDate)
    }

    var canAutoCheck: Bool {
        let validLength = ticketNumber.count == station.region.expectedTicketDigitCount
        let allDigits = ticketNumber.allSatisfy(\.isNumber)
        return validLength && allDigits && (isUserConfirmed || (ocrConfidence >= 0.85 && suspiciousDigitIndices.isEmpty))
    }
}

/// Trạng thái dò vé tổng thể
enum TicketCheckStatus: String, Codable {
    case won = "CHÚC MỪNG – TRÚNG GIẢI"
    case lost = "RẤT TIẾC – KHÔNG TRÚNG"
    case noResult = "CHƯA CÓ KẾT QUẢ"
    case checking = "ĐANG ĐỐI CHIẾU"
    case sourceMismatch = "DỮ LIỆU HAI NGUỒN KHÔNG KHỚP"
    case needsVerification = "CẦN KIỂM TRA LẠI SỐ VÉ"
}

/// Chi tiết đối chiếu từng hạng giải
struct PrizeComparisonRow: Identifiable, Equatable {
    let id = UUID()
    let tier: PrizeTier
    let winningNumbers: [String]
    let ticketNumber: String
    let compareDigitCount: Int
    let matchedNumbers: [String]
    let isWon: Bool
    let prizeAmount: Int64
    let note: String?
}

/// Kết quả tổng hợp đối chiếu hai nguồn
struct DualSourceVerification {
    let kqxsStatus: SourceFetchStatus
    let minhNgocStatus: SourceFetchStatus
    let kqxsResult: DrawResult?
    let minhNgocResult: DrawResult?
    let sourcesMatch: Bool
    let mismatchDetails: [String]
    let kqxsURL: URL
    let minhNgocURL: URL
    let verifiedAt: Date

    var isFullyVerified: Bool {
        kqxsStatus.isVerified && minhNgocStatus.isVerified && sourcesMatch
    }
}

/// Báo cáo kết quả dò vé hoàn chỉnh
struct TicketCheckReport: Identifiable {
    let id = UUID()
    let ticket: ScannedTicket
    let status: TicketCheckStatus
    let comparisonRows: [PrizeComparisonRow]
    let wonTiers: [PrizeComparisonRow]
    let totalPrizeAmount: Int64
    let ticketQuantity: Int
    let verification: DualSourceVerification
}

/// Bản ghi lịch sử lưu cục bộ
struct TicketHistoryRecord: Identifiable, Codable {
    let id: UUID
    let ticket: ScannedTicket
    let status: TicketCheckStatus
    let wonPrizeSummary: String
    let totalPrizeAmount: Int64
    let kqxsResult: DrawResult?
    let minhNgocResult: DrawResult?
    let sourcesMatched: Bool
    let checkedAt: Date
}

enum LotteryDateFormatter {
    static let ddMMyyyy: DateFormatter = {
        let df = DateFormatter()
        df.locale = Locale(identifier: "vi_VN")
        df.timeZone = TimeZone(identifier: "Asia/Ho_Chi_Minh")
        df.dateFormat = "dd/MM/yyyy"
        return df
    }()

    static let ddMMyyyyDash: DateFormatter = {
        let df = DateFormatter()
        df.locale = Locale(identifier: "en_US_POSIX")
        df.timeZone = TimeZone(identifier: "Asia/Ho_Chi_Minh")
        df.dateFormat = "dd-MM-yyyy"
        return df
    }()

    static func vietnameseWeekday(for date: Date) -> String {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "Asia/Ho_Chi_Minh") ?? .current
        let weekday = cal.component(.weekday, from: date)
        switch weekday {
        case 1: return "Chủ Nhật"
        case 2: return "Thứ Hai"
        case 3: return "Thứ Ba"
        case 4: return "Thứ Tư"
        case 5: return "Thứ Năm"
        case 6: return "Thứ Sáu"
        case 7: return "Thứ Bảy"
        default: return ""
        }
    }
}

import Foundation

/// Cơ sở dữ liệu danh sách các đài và lịch mở thưởng Xổ số Kiến thiết 3 miền Việt Nam
enum LotterySchedule {
    static let allStations: [LotteryStation] = southStations + centralStations + northStations

    // MARK: - Miền Nam (21 đài)
    static let southStations: [LotteryStation] = [
        LotteryStation(
            id: "mn-hcm", name: "TP.HCM", fullName: "Công ty TNHH MTV Xổ số Kiến thiết TP. Hồ Chí Minh",
            code: "XSHCM", region: .south, kqxsSlug: "xo-so-ho-chi-minh", minhNgocSlug: "tp-hcm",
            drawWeekdays: [2, 7],
            keywords: ["tp.hcm", "tphcm", "ho chi minh", "sai gon", "xshcm", "tp hcm"]
        ),
        LotteryStation(
            id: "mn-dong-thap", name: "Đồng Tháp", fullName: "Công ty TNHH MTV Xổ số Kiến thiết Đồng Tháp",
            code: "XSDT", region: .south, kqxsSlug: "xo-so-dong-thap", minhNgocSlug: "dong-thap",
            drawWeekdays: [2],
            keywords: ["dong thap", "xsdt", "cao lanh"]
        ),
        LotteryStation(
            id: "mn-ca-mau", name: "Cà Mau", fullName: "Công ty TNHH MTV Xổ số Kiến thiết Cà Mau",
            code: "XSCM", region: .south, kqxsSlug: "xo-so-ca-mau", minhNgocSlug: "ca-mau",
            drawWeekdays: [2],
            keywords: ["ca mau", "xscm"]
        ),
        LotteryStation(
            id: "mn-ben-tre", name: "Bến Tre", fullName: "Công ty TNHH MTV Xổ số Kiến thiết Bến Tre",
            code: "XSBT", region: .south, kqxsSlug: "xo-so-ben-tre", minhNgocSlug: "ben-tre",
            drawWeekdays: [3],
            keywords: ["ben tre", "xsbt", "xsbtr"]
        ),
        LotteryStation(
            id: "mn-vung-tau", name: "Vũng Tàu", fullName: "Công ty TNHH MTV Xổ số Kiến thiết Bà Rịa - Vũng Tàu",
            code: "XSVT", region: .south, kqxsSlug: "xo-so-vung-tau", minhNgocSlug: "vung-tau",
            drawWeekdays: [3],
            keywords: ["vung tau", "ba ria", "xsvt", "brvt"]
        ),
        LotteryStation(
            id: "mn-bac-lieu", name: "Bạc Liêu", fullName: "Công ty TNHH MTV Xổ số Kiến thiết Bạc Liêu",
            code: "XSBL", region: .south, kqxsSlug: "xo-so-bac-lieu", minhNgocSlug: "bac-lieu",
            drawWeekdays: [3],
            keywords: ["bac lieu", "xsbl"]
        ),
        LotteryStation(
            id: "mn-dong-nai", name: "Đồng Nai", fullName: "Công ty TNHH MTV Xổ số Kiến thiết Đồng Nai",
            code: "XSDN", region: .south, kqxsSlug: "xo-so-dong-nai", minhNgocSlug: "dong-nai",
            drawWeekdays: [4],
            keywords: ["dong nai", "xsdn", "bien hoa"]
        ),
        LotteryStation(
            id: "mn-can-tho", name: "Cần Thơ", fullName: "Công ty TNHH MTV Xổ số Kiến thiết Cần Thơ",
            code: "XSCT", region: .south, kqxsSlug: "xo-so-can-tho", minhNgocSlug: "can-tho",
            drawWeekdays: [4],
            keywords: ["can tho", "xsct"]
        ),
        LotteryStation(
            id: "mn-soc-trang", name: "Sóc Trăng", fullName: "Công ty TNHH MTV Xổ số Kiến thiết Sóc Trăng",
            code: "XSST", region: .south, kqxsSlug: "xo-so-soc-trang", minhNgocSlug: "soc-trang",
            drawWeekdays: [4],
            keywords: ["soc trang", "xsst"]
        ),
        LotteryStation(
            id: "mn-tay-ninh", name: "Tây Ninh", fullName: "Công ty TNHH MTV Xổ số Kiến thiết Tây Ninh",
            code: "XSTN", region: .south, kqxsSlug: "xo-so-tay-ninh", minhNgocSlug: "tay-ninh",
            drawWeekdays: [5],
            keywords: ["tay ninh", "xstn"]
        ),
        LotteryStation(
            id: "mn-an-giang", name: "An Giang", fullName: "Công ty TNHH MTV Xổ số Kiến thiết An Giang",
            code: "XSAG", region: .south, kqxsSlug: "xo-so-an-giang", minhNgocSlug: "an-giang",
            drawWeekdays: [5],
            keywords: ["an giang", "xsag", "long xuyen"]
        ),
        LotteryStation(
            id: "mn-binh-thuan", name: "Bình Thuận", fullName: "Công ty TNHH MTV Xổ số Kiến thiết Bình Thuận",
            code: "XSBTH", region: .south, kqxsSlug: "xo-so-binh-thuan", minhNgocSlug: "binh-thuan",
            drawWeekdays: [5],
            keywords: ["binh thuan", "xsbth", "phan thiet"]
        ),
        LotteryStation(
            id: "mn-vinh-long", name: "Vĩnh Long", fullName: "Công ty TNHH MTV Xổ số Kiến thiết Vĩnh Long",
            code: "XSVL", region: .south, kqxsSlug: "xo-so-vinh-long", minhNgocSlug: "vinh-long",
            drawWeekdays: [6],
            keywords: ["vinh long", "xsvl"]
        ),
        LotteryStation(
            id: "mn-binh-duong", name: "Bình Dương", fullName: "Công ty TNHH MTV Xổ số Kiến thiết Bình Dương",
            code: "XSBD", region: .south, kqxsSlug: "xo-so-binh-duong", minhNgocSlug: "binh-duong",
            drawWeekdays: [6],
            keywords: ["binh duong", "xsbd", "thu dau mot"]
        ),
        LotteryStation(
            id: "mn-tra-vinh", name: "Trà Vinh", fullName: "Công ty TNHH MTV Xổ số Kiến thiết Trà Vinh",
            code: "XSTV", region: .south, kqxsSlug: "xo-so-tra-vinh", minhNgocSlug: "tra-vinh",
            drawWeekdays: [6],
            keywords: ["tra vinh", "xstv"]
        ),
        LotteryStation(
            id: "mn-long-an", name: "Long An", fullName: "Công ty TNHH MTV Xổ số Kiến thiết Long An",
            code: "XSLA", region: .south, kqxsSlug: "xo-so-long-an", minhNgocSlug: "long-an",
            drawWeekdays: [7],
            keywords: ["long an", "xsla", "tan an"]
        ),
        LotteryStation(
            id: "mn-binh-phuoc", name: "Bình Phước", fullName: "Công ty TNHH MTV Xổ số Kiến thiết Bình Phước",
            code: "XSBP", region: .south, kqxsSlug: "xo-so-binh-phuoc", minhNgocSlug: "binh-phuoc",
            drawWeekdays: [7],
            keywords: ["binh phuoc", "xsbp"]
        ),
        LotteryStation(
            id: "mn-hau-giang", name: "Hậu Giang", fullName: "Công ty TNHH MTV Xổ số Kiến thiết Hậu Giang",
            code: "XSHG", region: .south, kqxsSlug: "xo-so-hau-giang", minhNgocSlug: "hau-giang",
            drawWeekdays: [7],
            keywords: ["hau giang", "xshg", "vi thanh"]
        ),
        LotteryStation(
            id: "mn-tien-giang", name: "Tiền Giang", fullName: "Công ty TNHH MTV Xổ số Kiến thiết Tiền Giang",
            code: "XSTG", region: .south, kqxsSlug: "xo-so-tien-giang", minhNgocSlug: "tien-giang",
            drawWeekdays: [1],
            keywords: ["tien giang", "xstg", "my tho"]
        ),
        LotteryStation(
            id: "mn-kien-giang", name: "Kiên Giang", fullName: "Công ty TNHH MTV Xổ số Kiến thiết Kiên Giang",
            code: "XSKG", region: .south, kqxsSlug: "xo-so-kien-giang", minhNgocSlug: "kien-giang",
            drawWeekdays: [1],
            keywords: ["kien giang", "xskg", "rach gia", "kien giang-kg"]
        ),
        LotteryStation(
            id: "mn-da-lat", name: "Đà Lạt", fullName: "Công ty TNHH MTV Xổ số Kiến thiết Lâm Đồng (Đà Lạt)",
            code: "XSDL", region: .south, kqxsSlug: "xo-so-da-lat", minhNgocSlug: "da-lat",
            drawWeekdays: [1],
            keywords: ["da lat", "lam dong", "xsdl", "xsld"]
        )
    ]

    // MARK: - Miền Trung (14 đài)
    static let centralStations: [LotteryStation] = [
        LotteryStation(
            id: "mt-hue", name: "Thừa Thiên Huế", fullName: "Công ty TNHH MTV Xổ số Kiến thiết Thừa Thiên Huế",
            code: "XSTTH", region: .central, kqxsSlug: "xo-so-thua-thien-hue", minhNgocSlug: "thua-thien-hue",
            drawWeekdays: [2, 1],
            keywords: ["thua thien hue", "xstth", "hue"]
        ),
        LotteryStation(
            id: "mt-phu-yen", name: "Phú Yên", fullName: "Công ty TNHH MTV Xổ số Kiến thiết Phú Yên",
            code: "XSPY", region: .central, kqxsSlug: "xo-so-phu-yen", minhNgocSlug: "phu-yen",
            drawWeekdays: [2],
            keywords: ["phu yen", "xspy", "tuy hoa"]
        ),
        LotteryStation(
            id: "mt-dak-lak", name: "Đắk Lắk", fullName: "Công ty TNHH MTV Xổ số Kiến thiết Đắk Lắk",
            code: "XSDLK", region: .central, kqxsSlug: "xo-so-dak-lak", minhNgocSlug: "dak-lak",
            drawWeekdays: [3],
            keywords: ["dak lak", "dac lac", "daklak", "xsdlk", "buon ma thuot"]
        ),
        LotteryStation(
            id: "mt-quang-nam", name: "Quảng Nam", fullName: "Công ty TNHH MTV Xổ số Kiến thiết Quảng Nam",
            code: "XSQNM", region: .central, kqxsSlug: "xo-so-quang-nam", minhNgocSlug: "quang-nam",
            drawWeekdays: [3],
            keywords: ["quang nam", "xsqnm", "xsqna", "tam ky"]
        ),
        LotteryStation(
            id: "mt-da-nang", name: "Đà Nẵng", fullName: "Công ty TNHH MTV Xổ số Kiến thiết Đà Nẵng",
            code: "XSDNG", region: .central, kqxsSlug: "xo-so-da-nang", minhNgocSlug: "da-nang",
            drawWeekdays: [4, 7],
            keywords: ["da nang", "xsdng", "xsdna"]
        ),
        LotteryStation(
            id: "mt-khanh-hoa", name: "Khánh Hòa", fullName: "Công ty TNHH MTV Xổ số Kiến thiết Khánh Hòa",
            code: "XSKH", region: .central, kqxsSlug: "xo-so-khanh-hoa", minhNgocSlug: "khanh-hoa",
            drawWeekdays: [4, 1],
            keywords: ["khanh hoa", "xskh", "nha trang"]
        ),
        LotteryStation(
            id: "mt-binh-dinh", name: "Bình Định", fullName: "Công ty TNHH MTV Xổ số Kiến thiết Bình Định",
            code: "XSBDI", region: .central, kqxsSlug: "xo-so-binh-dinh", minhNgocSlug: "binh-dinh",
            drawWeekdays: [5],
            keywords: ["binh dinh", "xsbdi", "quy nhon"]
        ),
        LotteryStation(
            id: "mt-quang-tri", name: "Quảng Trị", fullName: "Công ty TNHH MTV Xổ số Kiến thiết Quảng Trị",
            code: "XSQT", region: .central, kqxsSlug: "xo-so-quang-tri", minhNgocSlug: "quang-tri",
            drawWeekdays: [5],
            keywords: ["quang tri", "xsqt", "dong ha"]
        ),
        LotteryStation(
            id: "mt-quang-binh", name: "Quảng Bình", fullName: "Công ty TNHH MTV Xổ số Kiến thiết Quảng Bình",
            code: "XSQB", region: .central, kqxsSlug: "xo-so-quang-binh", minhNgocSlug: "quang-binh",
            drawWeekdays: [5],
            keywords: ["quang binh", "xsqb", "dong hoi"]
        ),
        LotteryStation(
            id: "mt-gia-lai", name: "Gia Lai", fullName: "Công ty TNHH MTV Xổ số Kiến thiết Gia Lai",
            code: "XSGL", region: .central, kqxsSlug: "xo-so-gia-lai", minhNgocSlug: "gia-lai",
            drawWeekdays: [6],
            keywords: ["gia lai", "xsgl", "pleiku"]
        ),
        LotteryStation(
            id: "mt-ninh-thuan", name: "Ninh Thuận", fullName: "Công ty TNHH MTV Xổ số Kiến thiết Ninh Thuận",
            code: "XSNT", region: .central, kqxsSlug: "xo-so-ninh-thuan", minhNgocSlug: "ninh-thuan",
            drawWeekdays: [6],
            keywords: ["ninh thuan", "xsnt", "phan rang"]
        ),
        LotteryStation(
            id: "mt-quang-ngai", name: "Quảng Ngãi", fullName: "Công ty TNHH MTV Xổ số Kiến thiết Quảng Ngãi",
            code: "XSQNG", region: .central, kqxsSlug: "xo-so-quang-ngai", minhNgocSlug: "quang-ngai",
            drawWeekdays: [7],
            keywords: ["quang ngai", "xsqng"]
        ),
        LotteryStation(
            id: "mt-dak-nong", name: "Đắk Nông", fullName: "Công ty TNHH MTV Xổ số Kiến thiết Đắk Nông",
            code: "XSDNO", region: .central, kqxsSlug: "xo-so-dak-nong", minhNgocSlug: "dak-nong",
            drawWeekdays: [7],
            keywords: ["dak nong", "dac nong", "xsdno", "gia nghia"]
        ),
        LotteryStation(
            id: "mt-kon-tum", name: "Kon Tum", fullName: "Công ty TNHH MTV Xổ số Kiến thiết Kon Tum",
            code: "XSKT", region: .central, kqxsSlug: "xo-so-kon-tum", minhNgocSlug: "kon-tum",
            drawWeekdays: [1],
            keywords: ["kon tum", "kontum", "xskt"]
        )
    ]

    // MARK: - Miền Bắc
    static let northStations: [LotteryStation] = [
        LotteryStation(
            id: "mb-ha-noi", name: "Miền Bắc (Hà Nội)", fullName: "Xổ số Kiến thiết Thủ Đô (Miền Bắc)",
            code: "XSMB", region: .north, kqxsSlug: "mien-bac", minhNgocSlug: "mien-bac",
            drawWeekdays: [1, 2, 3, 4, 5, 6, 7],
            keywords: ["mien bac", "thu do", "ha noi", "xsmb", "xstd", "hai phong", "quang ninh", "bac ninh", "nam dinh", "thai binh"]
        )
    ]

    // MARK: - Query Helpers

    static func stations(for weekday: Int, region: LotteryRegion? = nil) -> [LotteryStation] {
        allStations.filter { station in
            let matchesDay = station.drawWeekdays.contains(weekday)
            let matchesRegion = region == nil || station.region == region
            return matchesDay && matchesRegion
        }
    }

    static func stations(for date: Date, region: LotteryRegion? = nil) -> [LotteryStation] {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "Asia/Ho_Chi_Minh") ?? .current
        let weekday = cal.component(.weekday, from: date)
        return stations(for: weekday, region: region)
    }

    static func isValidDrawDate(_ date: Date, for station: LotteryStation) -> Bool {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "Asia/Ho_Chi_Minh") ?? .current
        let weekday = cal.component(.weekday, from: date)
        return station.drawWeekdays.contains(weekday)
    }

    static func station(byId id: String) -> LotteryStation? {
        allStations.first { $0.id == id }
    }

    /// Chuẩn hóa chuỗi tiếng Việt để so khớp tên đài không dấu
    static func normalizeVietnamese(_ input: String) -> String {
        let lowered = input.lowercased()
            .replacingOccurrences(of: "đ", with: "d")
            .folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "vi_VN"))
        let cleaned = lowered.replacingOccurrences(of: #"[^a-z0-9\s\.]"#, with: " ", options: .regularExpression)
        return cleaned.replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression).trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Tìm đài xổ số phù hợp nhất từ văn bản OCR, ưu tiên đài có mở thưởng vào ngày (nếu xác định được ngày)
    static func findBestStation(from ocrText: String, drawDate: Date? = nil) -> (station: LotteryStation, confidence: Double)? {
        let normalized = normalizeVietnamese(ocrText)
        guard !normalized.isEmpty else { return nil }

        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "Asia/Ho_Chi_Minh") ?? .current
        let weekday = drawDate.map { cal.component(.weekday, from: $0) }

        var bestMatch: (LotteryStation, Double)?
        for station in allStations {
            var score = 0.0
            for kw in station.keywords {
                if normalized.contains(kw) {
                    // Keyword càng dài thì độ tin cậy càng cao
                    score = max(score, min(0.95, 0.55 + Double(kw.count) * 0.04))
                }
            }
            if score > 0 {
                if let wd = weekday, station.drawWeekdays.contains(wd) {
                    score = min(1.0, score + 0.15)
                }
                if bestMatch == nil || score > bestMatch!.1 {
                    bestMatch = (station, score)
                }
            }
        }
        return bestMatch
    }
}

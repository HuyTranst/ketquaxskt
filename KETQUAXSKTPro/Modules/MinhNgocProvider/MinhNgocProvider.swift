import Foundation

/// Nguồn 2: Truy vấn và phân tích kết quả xổ số từ https://www.minhngoc.net.vn
final class MinhNgocProvider: LotteryResultProvider {
    let sourceType: ResultSourceType = .minhNgoc

    func buildResultURL(station: LotteryStation, date: Date) -> URL {
        let dateParam = LotteryDateFormatter.ddMMyyyyDash.string(from: date)
        if station.region == .north {
            return URL(string: "https://www.minhngoc.net.vn/ket-qua-xo-so/mien-bac/\(dateParam).html")!
        }
        return URL(string: "https://www.minhngoc.net.vn/ket-qua-xo-so/\(station.region.minhNgocPathPrefix)/\(station.minhNgocSlug)/\(dateParam).html")!
    }

    func fetchResult(station: LotteryStation, date: Date) async -> (status: SourceFetchStatus, result: DrawResult?) {
        let url = buildResultURL(station: station, date: date)
        do {
            let html = try await HTMLParsingHelper.fetchHTML(from: url)
            return parseHTML(html, station: station, expectedDate: date, url: url)
        } catch {
            return (.networkError(error.localizedDescription), nil)
        }
    }

    func parseHTML(_ html: String, station: LotteryStation, expectedDate: Date, url: URL) -> (status: SourceFetchStatus, result: DrawResult?) {
        let expectedDateStr = LotteryDateFormatter.ddMMyyyy.string(from: expectedDate)

        // Tìm bảng chuẩn của Minh Ngọc: bkqtinh (MN/MT) hoặc bkqmienbac (MB)
        let tablePattern = station.region == .north
            ? #"<table[^>]*class="[^"]*bkqmienbac[^"]*"[^>]*>.*?</table>"#
            : #"<table[^>]*class="[^"]*bkqtinh[^"]*"[^>]*>.*?</table>"#

        guard let rawTable = HTMLParsingHelper.extractMatches(pattern: tablePattern, in: html).first else {
            return (.noDataYet, nil)
        }

        let cleanTable = HTMLParsingHelper.decodeHTMLEntities(rawTable)

        // QUAN TRỌNG: Minh Ngọc tự động fallback về ngày gần nhất nếu ngày truy vấn chưa có kết quả.
        // Phải xác minh ngày hiển thị trong bảng khớp tuyệt đối với expectedDateStr.
        if let actualDate = HTMLParsingHelper.firstGroup(pattern: #"(\d{2}/\d{2}/\d{4})"#, in: cleanTable) {
            if actualDate != expectedDateStr {
                return (.dateMismatch(expected: expectedDateStr, actual: actualDate), nil)
            }
        } else {
            // Kiểm tra thêm ở <title> nếu không thấy trong header bảng
            let titleRaw = HTMLParsingHelper.firstGroup(pattern: #"<title>(.*?)</title>"#, in: html) ?? ""
            if let titleDate = HTMLParsingHelper.firstGroup(pattern: #"(\d{2}/\d{2}/\d{4})"#, in: titleRaw),
               titleDate != expectedDateStr {
                return (.dateMismatch(expected: expectedDateStr, actual: titleDate), nil)
            }
        }

        var prizes: [String: [String]] = [:]
        var specialSymbols: [String] = []
        var ticketTypeCode: String?

        let rows = HTMLParsingHelper.extractMatches(pattern: #"<tr[^>]*>.*?</tr>"#, in: cleanTable)
        for row in rows {
            let plainRow = HTMLParsingHelper.stripHTMLTags(row)
            if ticketTypeCode == nil, let code = HTMLParsingHelper.firstGroup(pattern: #"Loại\s*vé\s*:\s*([A-Z0-9\-]+)"#, in: plainRow) {
                ticketTypeCode = code
            }
            if station.region == .north, plainRow.contains("Ký hiệu") || plainRow.contains("-") {
                let syms = HTMLParsingHelper.extractMatches(pattern: #"\b\d{1,2}[A-Z]{1,3}\b"#, in: plainRow)
                if !syms.isEmpty {
                    specialSymbols.append(contentsOf: syms)
                }
            }

            let cells = HTMLParsingHelper.extractMatches(pattern: #"<t[dh][^>]*>.*?</t[dh]>"#, in: row)
            let cleanCells = cells.map { HTMLParsingHelper.stripHTMLTags($0) }.filter { !$0.isEmpty }
            guard cleanCells.count >= 2 else { continue }

            if let tier = HTMLParsingHelper.mapPrizeTier(from: cleanCells[0]) {
                let numberText = cleanCells.dropFirst().joined(separator: " ")
                let nums = HTMLParsingHelper.extractMatches(pattern: #"\b\d{2,6}\b"#, in: numberText)
                if !nums.isEmpty {
                    prizes[tier.rawValue, default: []].append(contentsOf: nums)
                }
            }
        }

        guard let special = prizes[PrizeTier.special.rawValue], !special.isEmpty,
              prizes.count >= 7 else {
            return (.noDataYet, nil)
        }

        let drawResult = DrawResult(
            stationId: station.id,
            stationName: station.name,
            region: station.region,
            drawDateString: expectedDateStr,
            source: .minhNgoc,
            prizes: prizes,
            specialSymbols: specialSymbols,
            ticketTypeCode: ticketTypeCode,
            fetchedAt: Date(),
            sourceURL: url.absoluteString
        )
        return (.verified, drawResult)
    }
}

import Foundation

/// Nguồn 1: Truy vấn và phân tích kết quả xổ số từ https://www.kqxs.vn
final class KQXSProvider: LotteryResultProvider {
    let sourceType: ResultSourceType = .kqxs

    func buildResultURL(station: LotteryStation, date: Date) -> URL {
        let dateParam = LotteryDateFormatter.ddMMyyyyDash.string(from: date)
        if station.region == .north {
            return URL(string: "https://www.kqxs.vn/mien-bac?date=\(dateParam)")!
        }
        return URL(string: "https://www.kqxs.vn/\(station.region.kqxsPathPrefix)/\(station.kqxsSlug)?date=\(dateParam)")!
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

        // Kiểm tra tiêu đề trang để xác nhận đúng ngày & kiểm tra xem đã có Giải ĐB chưa
        let titleRaw = HTMLParsingHelper.firstGroup(pattern: #"<title>(.*?)</title>"#, in: html) ?? ""
        let titleClean = HTMLParsingHelper.decodeHTMLEntities(titleRaw)

        if let actualDateInTitle = HTMLParsingHelper.firstGroup(pattern: #"(\d{2}/\d{2}/\d{4})"#, in: titleClean),
           actualDateInTitle != expectedDateStr {
            return (.dateMismatch(expected: expectedDateStr, actual: actualDateInTitle), nil)
        }

        // Tìm bảng kết quả chứa "Đặc biệt" và "Giải nhất"
        let tables = HTMLParsingHelper.extractMatches(pattern: #"<table[^>]*>.*?</table>"#, in: html)
        var targetTable: String?
        for tbl in tables {
            let cleanTbl = HTMLParsingHelper.decodeHTMLEntities(tbl)
            if cleanTbl.localizedCaseInsensitiveContains("Đặc biệt") &&
                cleanTbl.localizedCaseInsensitiveContains("Giải nhất") {
                targetTable = cleanTbl
                break
            }
        }

        guard let tableHTML = targetTable else {
            return (.noDataYet, nil)
        }

        var prizes: [String: [String]] = [:]
        var specialSymbols: [String] = []
        var currentTier: PrizeTier?

        let rows = HTMLParsingHelper.extractMatches(pattern: #"<tr[^>]*>.*?</tr>"#, in: tableHTML)
        for row in rows {
            let cells = HTMLParsingHelper.extractMatches(pattern: #"<t[dh][^>]*>.*?</t[dh]>"#, in: row)
            let cleanCells = cells.map { HTMLParsingHelper.stripHTMLTags($0) }.filter { !$0.isEmpty }
            guard !cleanCells.isEmpty else { continue }

            // Kiểm tra dòng Mã ĐB (Miền Bắc)
            if cleanCells.first?.localizedCaseInsensitiveContains("Mã ĐB") == true {
                let symbols = cleanCells.dropFirst().flatMap {
                    HTMLParsingHelper.extractMatches(pattern: #"\b[0-9A-Z]{2,5}\b"#, in: $0)
                }
                specialSymbols.append(contentsOf: symbols)
                continue
            }

            if let tier = HTMLParsingHelper.mapPrizeTier(from: cleanCells[0]) {
                currentTier = tier
                let numberText = cleanCells.dropFirst().joined(separator: " ")
                let nums = HTMLParsingHelper.extractMatches(pattern: #"\b\d{2,6}\b"#, in: numberText)
                if !nums.isEmpty {
                    prizes[tier.rawValue, default: []].append(contentsOf: nums)
                }
            } else if let activeTier = currentTier {
                // Dòng tiếp theo của cùng một giải (ví dụ Giải tư có 2 dòng trên KQXS.vn)
                let numberText = cleanCells.joined(separator: " ")
                let nums = HTMLParsingHelper.extractMatches(pattern: #"\b\d{2,6}\b"#, in: numberText)
                if !nums.isEmpty {
                    prizes[activeTier.rawValue, default: []].append(contentsOf: nums)
                }
            }
        }

        // Phải có đủ giải Đặc biệt và ít nhất 7 hạng giải mới coi là kết quả hợp lệ
        guard let special = prizes[PrizeTier.special.rawValue], !special.isEmpty,
              prizes.count >= 7 else {
            return (.noDataYet, nil)
        }

        let drawResult = DrawResult(
            stationId: station.id,
            stationName: station.name,
            region: station.region,
            drawDateString: expectedDateStr,
            source: .kqxs,
            prizes: prizes,
            specialSymbols: specialSymbols,
            ticketTypeCode: nil,
            fetchedAt: Date(),
            sourceURL: url.absoluteString
        )
        return (.verified, drawResult)
    }
}

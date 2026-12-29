import Foundation

/// Giao thức chung cho mọi nguồn cung cấp kết quả xổ số (dễ dàng mở rộng thêm website mới)
protocol LotteryResultProvider {
    var sourceType: ResultSourceType { get }
    func buildResultURL(station: LotteryStation, date: Date) -> URL
    func fetchResult(station: LotteryStation, date: Date) async -> (status: SourceFetchStatus, result: DrawResult?)
    func parseHTML(_ html: String, station: LotteryStation, expectedDate: Date, url: URL) -> (status: SourceFetchStatus, result: DrawResult?)
}

/// Tiện ích xử lý HTML & decode thực thể tiếng Việt
enum HTMLParsingHelper {
    static func decodeHTMLEntities(_ input: String) -> String {
        let map: [String: String] = [
            "&agrave;": "à", "&aacute;": "á", "&acirc;": "â", "&atilde;": "ã",
            "&egrave;": "è", "&eacute;": "é", "&ecirc;": "ê",
            "&igrave;": "ì", "&iacute;": "í",
            "&ograve;": "ò", "&oacute;": "ó", "&ocirc;": "ô", "&otilde;": "õ",
            "&ugrave;": "ù", "&uacute;": "ú",
            "&yacute;": "ý",
            "&Agrave;": "À", "&Aacute;": "Á", "&Acirc;": "Â",
            "&Egrave;": "È", "&Eacute;": "É", "&Ecirc;": "Ê",
            "&Igrave;": "Ì", "&Iacute;": "Í",
            "&Ograve;": "Ò", "&Oacute;": "Ó", "&Ocirc;": "Ô",
            "&Ugrave;": "Ù", "&Uacute;": "Ú",
            "&nbsp;": " ", "&amp;": "&", "&raquo;": "»", "&ndash;": "-"
        ]
        var result = input
        for (entity, char) in map {
            result = result.replacingOccurrences(of: entity, with: char)
        }
        return result
    }

    static func stripHTMLTags(_ input: String) -> String {
        let noTags = input.replacingOccurrences(of: #"<[^>]+>"#, with: " ", options: .regularExpression)
        return decodeHTMLEntities(noTags)
            .replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func extractMatches(pattern: String, in text: String, options: NSRegularExpression.Options = [.caseInsensitive, .dotMatchesLineSeparators]) -> [String] {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: options) else { return [] }
        let ns = text as NSString
        return regex.matches(in: text, range: NSRange(location: 0, length: ns.length)).map {
            ns.substring(with: $0.range)
        }
    }

    static func firstGroup(pattern: String, in text: String, options: NSRegularExpression.Options = [.caseInsensitive, .dotMatchesLineSeparators]) -> String? {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: options) else { return nil }
        let ns = text as NSString
        guard let match = regex.firstMatch(in: text, range: NSRange(location: 0, length: ns.length)),
              match.numberOfRanges >= 2 else { return nil }
        return ns.substring(with: match.range(at: 1))
    }

    static func mapPrizeTier(from rawLabel: String) -> PrizeTier? {
        let norm = LotterySchedule.normalizeVietnamese(decodeHTMLEntities(rawLabel))
        if norm.contains("dac biet") || norm.contains("giai db") || norm == "db" { return .special }
        if norm.contains("nhat") || norm == "g1" || norm.contains("giai 1") { return .first }
        if norm.contains("nhi") || norm == "g2" || norm.contains("giai 2") { return .second }
        if norm.contains("ba") && !norm.contains("bay") || norm == "g3" || norm.contains("giai 3") { return .third }
        if norm.contains("tu") || norm == "g4" || norm.contains("giai 4") { return .fourth }
        if norm.contains("nam") || norm == "g5" || norm.contains("giai 5") { return .fifth }
        if norm.contains("sau") || norm == "g6" || norm.contains("giai 6") { return .sixth }
        if norm.contains("bay") || norm == "g7" || norm.contains("giai 7") { return .seventh }
        if norm.contains("tam") || norm == "g8" || norm.contains("giai 8") { return .eighth }
        return nil
    }

    static func fetchHTML(from url: URL) async throws -> String {
        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 18)
        request.setValue(
            "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1",
            forHTTPHeaderField: "User-Agent"
        )
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
        return String(data: data, encoding: .utf8) ?? String(decoding: data, as: UTF8.self)
    }
}

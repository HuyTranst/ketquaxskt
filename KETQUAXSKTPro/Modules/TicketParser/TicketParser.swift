import Foundation
import UIKit

/// Module bóc tách & kiểm tra chéo thông tin vé số kiến thiết từ kết quả OCR đa luồng
final class TicketParser {

    struct ParsedNumberCandidate {
        let digits: String
        let confidence: Double
        let boundingBox: CGRect
        let passName: String
        let score: Double
    }

    /// Bóc tách đầy đủ thông tin vé số từ bundle OCR, hỗ trợ kiểm tra chéo chống nhận dạng sai
    func parse(bundle: OCRRecognitionBundle, originalImage: UIImage? = nil) -> ScannedTicket {
        let allLines = bundle.primaryLines + bundle.contrastLines + bundle.binarizedLines
        let combinedText = bundle.allCombinedText

        // 1. Bóc tách ngày mở thưởng
        let (drawDate, dateConfidence, dateNotes) = extractDrawDate(from: allLines)

        // 2. Xác định đài xổ số & khu vực
        let stationMatch = LotterySchedule.findBestStation(from: combinedText, drawDate: drawDate)
        let station = stationMatch?.station ?? LotterySchedule.southStations.first(where: { $0.code == "XSKG" })!
        let stationConfidence = stationMatch?.confidence ?? 0.35

        // 3. Bóc tách mã seri / loại vé & mệnh giá
        let serial = extractSerialNumber(from: allLines)
        let ticketType = extractTicketType(from: allLines, region: station.region)
        let denomination = extractDenomination(from: combinedText)

        // 4. Nhận dạng & kiểm tra chéo dãy số dự thưởng (QUAN TRỌNG NHẤT)
        let expectedDigits = station.region.expectedTicketDigitCount
        let numberResult = extractAndCrossCheckTicketNumber(
            bundle: bundle,
            expectedDigitCount: expectedDigits,
            serialNumber: serial
        )

        var notes = dateNotes + numberResult.notes
        if stationMatch == nil {
            notes.append("Không nhận dạng rõ tên đài, vui lòng kiểm tra lại đài xổ số.")
        } else if let dt = drawDate, !LotterySchedule.isValidDrawDate(dt, for: station) {
            notes.append("Cảnh báo: Đài \(station.name) thường không mở thưởng vào \(LotteryDateFormatter.vietnameseWeekday(for: dt)). Vui lòng kiểm tra lại ngày hoặc đài.")
        }

        let resolvedDate = drawDate ?? Date()
        let overallConfidence = min(
            1.0,
            (numberResult.overallConfidence * 0.55) + (stationConfidence * 0.25) + (dateConfidence * 0.20)
        )

        let imageData = originalImage?.jpegData(compressionQuality: 0.85)
        let croppedData = bundle.croppedNumberImage?.jpegData(compressionQuality: 0.9)

        return ScannedTicket(
            id: UUID(),
            imageData: imageData,
            croppedNumberImageData: croppedData,
            companyName: station.fullName,
            provinceName: station.name,
            station: station,
            drawDate: resolvedDate,
            weekdayText: LotteryDateFormatter.vietnameseWeekday(for: resolvedDate),
            serialNumber: serial,
            ticketNumber: numberResult.ticketNumber,
            denomination: denomination,
            ticketType: ticketType,
            ocrConfidence: overallConfidence,
            digitConfidences: numberResult.digitConfidences,
            suspiciousDigitIndices: numberResult.suspiciousIndices,
            isUserConfirmed: false,
            ocrCrossCheckNotes: notes,
            createdAt: Date()
        )
    }

    /// Tiện ích parse nhanh từ văn bản thuần (phục vụ Unit Test hoặc dữ liệu đầu vào mô phỏng)
    func parseFromPlainLines(_ lines: [RecognizedTextLine]) -> ScannedTicket {
        let bundle = OCRRecognitionBundle(
            primaryLines: lines,
            contrastLines: lines,
            binarizedLines: [],
            croppedNumberLines: [],
            croppedNumberImage: nil,
            wasPerspectiveCorrected: false
        )
        return parse(bundle: bundle, originalImage: nil)
    }

    // MARK: - Extractors

    func extractDrawDate(from lines: [RecognizedTextLine]) -> (Date?, Double, [String]) {
        let fullText = lines.map(\.text).joined(separator: "\n")
        // Pattern 1: dd-MM-yyyy hoặc dd/MM/yyyy
        let patterns = [
            #"\b(0?[1-9]|[12]\d|3[01])[-/](0?[1-9]|1[0-2])[-/](20\d{2})\b"#,
            #"ngày\s*(0?[1-9]|[12]\d|3[01])\s*tháng\s*(0?[1-9]|1[0-2])\s*năm\s*(20\d{2})"#
        ]

        for pattern in patterns {
            if let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive) {
                let nsText = fullText as NSString
                let matches = regex.matches(in: fullText, range: NSRange(location: 0, length: nsText.length))
                for m in matches where m.numberOfRanges >= 4 {
                    let day = Int(nsText.substring(with: m.range(at: 1))) ?? 0
                    let month = Int(nsText.substring(with: m.range(at: 2))) ?? 0
                    let year = Int(nsText.substring(with: m.range(at: 3))) ?? 0
                    var comp = DateComponents()
                    comp.timeZone = TimeZone(identifier: "Asia/Ho_Chi_Minh")
                    comp.year = year
                    comp.month = month
                    comp.day = day
                    if let date = Calendar(identifier: .gregorian).date(from: comp) {
                        return (date, 0.95, [])
                    }
                }
            }
        }
        return (nil, 0.2, ["Không tìm thấy ngày mở thưởng rõ ràng trên vé, đang tạm dùng ngày hôm nay."])
    }

    func extractSerialNumber(from lines: [RecognizedTextLine]) -> String {
        let fullText = lines.map(\.text).joined(separator: "\n")
        // Ví dụ: "12K4", "Ký hiệu: 12K4", "Seri: 12345A"
        let patterns = [
            #"(?:loại\s*vé|ký\s*hiệu|seri|serial)\s*[:\-]?\s*([A-Z0-9\-]{2,12})"#,
            #"\b(\d{1,2}[A-Z]\d{1,2})\b"#
        ]
        for pattern in patterns {
            if let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive) {
                let ns = fullText as NSString
                if let match = regex.firstMatch(in: fullText, range: NSRange(location: 0, length: ns.length)),
                   match.numberOfRanges >= 2 {
                    let value = ns.substring(with: match.range(at: 1)).trimmingCharacters(in: .whitespaces)
                    if !value.isEmpty { return value.uppercased() }
                }
            }
        }
        return "Không rõ"
    }

    func extractTicketType(from lines: [RecognizedTextLine], region: LotteryRegion) -> String {
        let serial = extractSerialNumber(from: lines)
        if serial != "Không rõ" {
            return "Vé \(region.expectedTicketDigitCount) chữ số (\(serial))"
        }
        return "Vé kiến thiết \(region.expectedTicketDigitCount) chữ số"
    }

    func extractDenomination(from text: String) -> Int {
        let normalized = text.replacingOccurrences(of: ".", with: "").replacingOccurrences(of: ",", with: "")
        if normalized.contains("50000") { return 50_000 }
        if normalized.contains("20000") { return 20_000 }
        return 10_000
    }

    // MARK: - Cross-Check Ticket Number Recognition

    private func extractAndCrossCheckTicketNumber(
        bundle: OCRRecognitionBundle,
        expectedDigitCount: Int,
        serialNumber: String
    ) -> (ticketNumber: String, overallConfidence: Double, digitConfidences: [Double], suspiciousIndices: [Int], notes: [String]) {
        let candidatesPass1 = extractNumberCandidates(from: bundle.primaryLines, expectedLength: expectedDigitCount, serialNumber: serialNumber)
        let candidatesPass2 = extractNumberCandidates(from: bundle.contrastLines, expectedLength: expectedDigitCount, serialNumber: serialNumber)
        let candidatesPass3 = extractNumberCandidates(from: bundle.binarizedLines, expectedLength: expectedDigitCount, serialNumber: serialNumber)
        let candidatesROI = extractNumberCandidates(from: bundle.croppedNumberLines, expectedLength: expectedDigitCount, serialNumber: serialNumber)

        let bestPass1 = candidatesPass1.first
        let bestPass2 = candidatesPass2.first
        let bestPass3 = candidatesPass3.first
        let bestROI = candidatesROI.first

        let allBests = [bestROI, bestPass1, bestPass2, bestPass3].compactMap { $0 }
        guard let primaryBest = allBests.max(by: { $0.score < $1.score }) else {
            return ("", 0.0, [], [], ["Không phát hiện được dãy số dự thưởng \(expectedDigitCount) chữ số trên vé."])
        }

        // Kiểm tra chéo từng chữ số giữa các phương pháp OCR
        let finalChars = Array(primaryBest.digits)
        var digitConfs = Array(repeating: primaryBest.confidence, count: finalChars.count)
        var suspicious: [Int] = []
        var notes: [String] = []

        let otherReadings = allBests.map(\.digits).filter { $0.count == finalChars.count }
        for i in 0..<finalChars.count {
            let charsAtI = otherReadings.map { Array($0)[i] }
            let uniqueChars = Set(charsAtI)
            if uniqueChars.count > 1 {
                suspicious.append(i)
                digitConfs[i] = min(digitConfs[i], 0.55)
            } else if otherReadings.count >= 2 {
                digitConfs[i] = max(digitConfs[i], 0.92)
            }
        }

        if !suspicious.isEmpty {
            let positions = suspicious.map { "\($0 + 1)" }.joined(separator: ", ")
            notes.append("Các phương pháp OCR cho kết quả khác nhau ở vị trí chữ số thứ \(positions). Vui lòng kiểm tra lại.")
        }

        if finalChars.count != expectedDigitCount {
            notes.append("Số chữ số nhận dạng được (\(finalChars.count)) khác chuẩn khu vực (\(expectedDigitCount) chữ số).")
        }

        let avgConf = digitConfs.isEmpty ? 0.0 : digitConfs.reduce(0, +) / Double(digitConfs.count)
        if avgConf < 0.85 && suspicious.isEmpty {
            notes.append("Độ tin cậy nhận dạng chưa cao (\(Int(avgConf * 100))%), vui lòng đối chiếu lại với ảnh vé.")
        }

        return (String(finalChars), avgConf, digitConfs, suspicious, notes)
    }

    private func extractNumberCandidates(
        from lines: [RecognizedTextLine],
        expectedLength: Int,
        serialNumber: String
    ) -> [ParsedNumberCandidate] {
        var results: [ParsedNumberCandidate] = []
        let pattern = #"\b\d{\#(expectedLength)}\b"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }

        for line in lines {
            let trimmed = line.text.trimmingCharacters(in: .whitespacesAndNewlines)
            let lowered = LotterySchedule.normalizeVietnamese(trimmed)

            // Loại bỏ dòng chứa ngày tháng, số điện thoại, mệnh giá, giải thưởng
            if trimmed.contains("/") || trimmed.contains("-") ||
                lowered.contains("ngay") || lowered.contains("seri") ||
                lowered.contains("giai") || lowered.contains("10000") ||
                lowered.contains("000d") || lowered.contains("dt:") {
                continue
            }

            let compact = trimmed.replacingOccurrences(of: " ", with: "")
            let ns = compact as NSString
            let matches = regex.matches(in: compact, range: NSRange(location: 0, length: ns.length))
            for m in matches {
                let digits = ns.substring(with: m.range)
                if digits == serialNumber { continue }

                // Tính điểm dựa trên kích thước boundingBox (số dự thưởng luôn in lớn) + độ tin cậy OCR
                let sizeScore = Double(line.boundingBox.height) * 4.5
                let pureDigitsBonus = (compact == digits) ? 0.35 : 0.0
                let totalScore = line.confidence + sizeScore + pureDigitsBonus

                results.append(ParsedNumberCandidate(
                    digits: digits,
                    confidence: line.confidence,
                    boundingBox: line.boundingBox,
                    passName: line.passName,
                    score: totalScore
                ))
            }
        }

        return results.sorted { $0.score > $1.score }
    }
}

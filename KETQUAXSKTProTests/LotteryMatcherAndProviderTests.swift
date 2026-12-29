import XCTest
@testable import KETQUAXSKTPro

final class LotteryMatcherAndProviderTests: XCTestCase {

    private func makeDate(_ ddMMyyyy: String) -> Date {
        LotteryDateFormatter.ddMMyyyy.date(from: ddMMyyyy)!
    }

    func testMinhNgocFallbackDateDetectionPreventsWrongDateResult() {
        let provider = MinhNgocProvider()
        let station = LotterySchedule.station(byId: "mn-kien-giang")!
        let requestedDate = makeDate("31/12/2026")
        let fakeFallbackHTML = """
        <html><head><title>Kết quả xổ số Kiên Giang 27/12/2026 - Minh Ngọc™</title></head>
        <body>
        <table class="bkqtinh">
          <tr><td>Chủ nhật</td><td>Ngày: 27/12/2026</td><td>XSKG - Loại vé: 12K4</td></tr>
          <tr><td>Giải ĐB</td><td>554590</td></tr>
          <tr><td>Giải nhất</td><td>98667</td></tr>
          <tr><td>Giải nhì</td><td>59059</td></tr>
          <tr><td>Giải ba</td><td>53468 74944</td></tr>
          <tr><td>Giải tư</td><td>49967 51735 40703 35724 16170 04514 76960</td></tr>
          <tr><td>Giải năm</td><td>1176</td></tr>
          <tr><td>Giải sáu</td><td>1563 2835 7908</td></tr>
          <tr><td>Giải bảy</td><td>987</td></tr>
          <tr><td>Giải 8</td><td>88</td></tr>
        </table>
        </body></html>
        """
        let url = provider.buildResultURL(station: station, date: requestedDate)
        let parsed = provider.parseHTML(fakeFallbackHTML, station: station, expectedDate: requestedDate, url: url)

        if case .dateMismatch(let expected, let actual) = parsed.status {
            XCTAssertEqual(expected, "31/12/2026")
            XCTAssertEqual(actual, "27/12/2026")
        } else {
            XCTFail("Phải phát hiện lệch ngày khi Minh Ngọc fallback về ngày khác")
        }
        XCTAssertNil(parsed.result)
    }

    func testDualSourceMatchingAndPrizeCalculationSouthRegion() {
        let matcher = LotteryMatcher()
        let station = LotterySchedule.station(byId: "mn-kien-giang")!
        let date = makeDate("27/12/2026")

        let kqxsResult = DrawResult(
            stationId: station.id, stationName: station.name, region: .south,
            drawDateString: "27/12/2026", source: .kqxs,
            prizes: [
                PrizeTier.special.rawValue: ["554590"],
                PrizeTier.first.rawValue: ["98667"],
                PrizeTier.second.rawValue: ["59059"],
                PrizeTier.third.rawValue: ["74944", "53468"],
                PrizeTier.fourth.rawValue: ["76960", "04514", "16170", "35724", "40703", "51735", "49967"],
                PrizeTier.fifth.rawValue: ["1176"],
                PrizeTier.sixth.rawValue: ["7908", "2835", "1563"],
                PrizeTier.seventh.rawValue: ["987"],
                PrizeTier.eighth.rawValue: ["88"]
            ],
            specialSymbols: [], ticketTypeCode: nil, fetchedAt: Date(), sourceURL: "https://www.kqxs.vn"
        )

        // Minh Ngọc đảo thứ tự các số ở Giải ba và Giải tư -> vẫn phải khớp 100%!
        let mnResult = DrawResult(
            stationId: station.id, stationName: station.name, region: .south,
            drawDateString: "27/12/2026", source: .minhNgoc,
            prizes: [
                PrizeTier.special.rawValue: ["554590"],
                PrizeTier.first.rawValue: ["98667"],
                PrizeTier.second.rawValue: ["59059"],
                PrizeTier.third.rawValue: ["53468", "74944"],
                PrizeTier.fourth.rawValue: ["49967", "51735", "40703", "35724", "16170", "04514", "76960"],
                PrizeTier.fifth.rawValue: ["1176"],
                PrizeTier.sixth.rawValue: ["1563", "2835", "7908"],
                PrizeTier.seventh.rawValue: ["987"],
                PrizeTier.eighth.rawValue: ["88"]
            ],
            specialSymbols: [], ticketTypeCode: "12K4", fetchedAt: Date(), sourceURL: "https://www.minhngoc.net.vn"
        )

        func makeTicket(_ number: String) -> ScannedTicket {
            ScannedTicket(
                id: UUID(), imageData: nil, croppedNumberImageData: nil,
                companyName: station.fullName, provinceName: station.name, station: station,
                drawDate: date, weekdayText: "Chủ Nhật", serialNumber: "12K4",
                ticketNumber: number, denomination: 10_000, ticketType: "12K4",
                ocrConfidence: 0.99, digitConfidences: Array(repeating: 0.99, count: 6),
                suspiciousDigitIndices: [], isUserConfirmed: true, ocrCrossCheckNotes: [], createdAt: Date()
            )
        }

        // 1. Trúng Đặc biệt
        let specialReport = matcher.evaluateTicket(
            ticket: makeTicket("554590"),
            kqxsStatus: .verified, kqxsResult: kqxsResult,
            minhNgocStatus: .verified, minhNgocResult: mnResult,
            kqxsURL: URL(string: "https://www.kqxs.vn")!,
            minhNgocURL: URL(string: "https://www.minhngoc.net.vn")!
        )
        XCTAssertEqual(specialReport.status, .won)
        XCTAssertEqual(specialReport.totalPrizeAmount, 2_000_000_000)

        // 2. Trúng Phụ Đặc biệt (sai số đầu, trúng 5 số cuối)
        let subSpecialReport = matcher.evaluateTicket(
            ticket: makeTicket("154590"),
            kqxsStatus: .verified, kqxsResult: kqxsResult,
            minhNgocStatus: .verified, minhNgocResult: mnResult,
            kqxsURL: URL(string: "https://www.kqxs.vn")!,
            minhNgocURL: URL(string: "https://www.minhngoc.net.vn")!
        )
        XCTAssertEqual(subSpecialReport.status, .won)
        XCTAssertEqual(subSpecialReport.totalPrizeAmount, 50_000_000)

        // 3. Trúng Giải Tám (2 số cuối 88)
        let eighthReport = matcher.evaluateTicket(
            ticket: makeTicket("123488"),
            kqxsStatus: .verified, kqxsResult: kqxsResult,
            minhNgocStatus: .verified, minhNgocResult: mnResult,
            kqxsURL: URL(string: "https://www.kqxs.vn")!,
            minhNgocURL: URL(string: "https://www.minhngoc.net.vn")!
        )
        XCTAssertEqual(eighthReport.status, .won)
        XCTAssertEqual(eighthReport.totalPrizeAmount, 100_000)
    }

    func testSourceMismatchBlocksWinningClaim() {
        let matcher = LotteryMatcher()
        let station = LotterySchedule.station(byId: "mn-kien-giang")!
        let date = makeDate("27/12/2026")

        let r1 = DrawResult(
            stationId: station.id, stationName: station.name, region: .south,
            drawDateString: "27/12/2026", source: .kqxs,
            prizes: [PrizeTier.special.rawValue: ["554590"], PrizeTier.first.rawValue: ["98667"], PrizeTier.second.rawValue: ["59059"], PrizeTier.third.rawValue: ["74944"], PrizeTier.fourth.rawValue: ["76960"], PrizeTier.fifth.rawValue: ["1176"], PrizeTier.sixth.rawValue: ["7908"], PrizeTier.seventh.rawValue: ["987"], PrizeTier.eighth.rawValue: ["88"]],
            specialSymbols: [], ticketTypeCode: nil, fetchedAt: Date(), sourceURL: "https://www.kqxs.vn"
        )
        let r2 = DrawResult(
            stationId: station.id, stationName: station.name, region: .south,
            drawDateString: "27/12/2026", source: .minhNgoc,
            prizes: [PrizeTier.special.rawValue: ["554591"], PrizeTier.first.rawValue: ["98667"], PrizeTier.second.rawValue: ["59059"], PrizeTier.third.rawValue: ["74944"], PrizeTier.fourth.rawValue: ["76960"], PrizeTier.fifth.rawValue: ["1176"], PrizeTier.sixth.rawValue: ["7908"], PrizeTier.seventh.rawValue: ["987"], PrizeTier.eighth.rawValue: ["88"]],
            specialSymbols: [], ticketTypeCode: nil, fetchedAt: Date(), sourceURL: "https://www.minhngoc.net.vn"
        )

        let ticket = ScannedTicket(
            id: UUID(), imageData: nil, croppedNumberImageData: nil,
            companyName: station.fullName, provinceName: station.name, station: station,
            drawDate: date, weekdayText: "Chủ Nhật", serialNumber: "12K4",
            ticketNumber: "554590", denomination: 10_000, ticketType: "12K4",
            ocrConfidence: 0.99, digitConfidences: Array(repeating: 0.99, count: 6),
            suspiciousDigitIndices: [], isUserConfirmed: true, ocrCrossCheckNotes: [], createdAt: Date()
        )

        let report = matcher.evaluateTicket(
            ticket: ticket,
            kqxsStatus: .verified, kqxsResult: r1,
            minhNgocStatus: .verified, minhNgocResult: r2,
            kqxsURL: URL(string: "https://www.kqxs.vn")!,
            minhNgocURL: URL(string: "https://www.minhngoc.net.vn")!
        )

        XCTAssertEqual(report.status, .sourceMismatch)
        XCTAssertFalse(report.verification.sourcesMatch)
        XCTAssertEqual(report.totalPrizeAmount, 0)
    }
}

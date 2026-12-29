import XCTest
import UIKit
@testable import KETQUAXSKTPro

final class TicketParserAndOCRTests: XCTestCase {

    func testParseKienGiangTicketDistinguishesSerialAndDateFromTicketNumber() {
        let parser = TicketParser()
        let lines = [
            RecognizedTextLine(text: "CÔNG TY TNHH MTV XỔ SỐ KIẾN THIẾT KIÊN GIANG", confidence: 0.96, boundingBox: CGRect(x: 0.1, y: 0.85, width: 0.8, height: 0.04), passName: "Pass1"),
            RecognizedTextLine(text: "CHỦ NHẬT 27-12-2026", confidence: 0.95, boundingBox: CGRect(x: 0.2, y: 0.72, width: 0.6, height: 0.03), passName: "Pass1"),
            RecognizedTextLine(text: "Loại vé: 12K4", confidence: 0.94, boundingBox: CGRect(x: 0.1, y: 0.65, width: 0.3, height: 0.025), passName: "Pass1"),
            RecognizedTextLine(text: "10.000đ", confidence: 0.95, boundingBox: CGRect(x: 0.7, y: 0.65, width: 0.2, height: 0.03), passName: "Pass1"),
            // Số seri 6 chữ số nhưng nhỏ và có chữ Seri
            RecognizedTextLine(text: "Seri: 104922", confidence: 0.93, boundingBox: CGRect(x: 0.1, y: 0.50, width: 0.25, height: 0.02), passName: "Pass1"),
            // Dãy số dự thưởng in lớn nhất
            RecognizedTextLine(text: "554590", confidence: 0.98, boundingBox: CGRect(x: 0.25, y: 0.25, width: 0.5, height: 0.11), passName: "Pass1")
        ]

        let ticket = parser.parseFromPlainLines(lines)
        XCTAssertEqual(ticket.station.code, "XSKG")
        XCTAssertEqual(ticket.station.region, .south)
        XCTAssertEqual(ticket.drawDateFormatted, "27/12/2026")
        XCTAssertEqual(ticket.serialNumber, "12K4")
        XCTAssertEqual(ticket.ticketNumber, "554590")
        XCTAssertEqual(ticket.denomination, 10_000)
        XCTAssertTrue(ticket.suspiciousDigitIndices.isEmpty)
        XCTAssertTrue(ticket.canAutoCheck)
    }

    func testCrossCheckFlagsSuspiciousDigitWhenPassesDisagree() {
        let parser = TicketParser()
        let pass1 = [
            RecognizedTextLine(text: "XỔ SỐ KIẾN THIẾT KIÊN GIANG", confidence: 0.95, boundingBox: CGRect(x: 0.1, y: 0.85, width: 0.8, height: 0.04), passName: "Pass1"),
            RecognizedTextLine(text: "27-12-2026", confidence: 0.95, boundingBox: CGRect(x: 0.2, y: 0.72, width: 0.5, height: 0.03), passName: "Pass1"),
            RecognizedTextLine(text: "554590", confidence: 0.80, boundingBox: CGRect(x: 0.25, y: 0.25, width: 0.5, height: 0.11), passName: "Pass1")
        ]
        let pass2 = [
            RecognizedTextLine(text: "554580", confidence: 0.79, boundingBox: CGRect(x: 0.25, y: 0.25, width: 0.5, height: 0.11), passName: "Pass2")
        ]

        let bundle = OCRRecognitionBundle(
            primaryLines: pass1,
            contrastLines: pass2,
            binarizedLines: [],
            croppedNumberLines: [],
            croppedNumberImage: nil,
            wasPerspectiveCorrected: false
        )

        let ticket = parser.parse(bundle: bundle)
        XCTAssertTrue(ticket.suspiciousDigitIndices.contains(4)) // Vị trí số 9 vs 8
        XCTAssertFalse(ticket.ocrCrossCheckNotes.isEmpty)
    }

    func testVisionOCROnSynthesizedKienGiangTicketImage() async {
        let image = makeSyntheticKienGiangTicketImage(number: "554590", dateText: "27-12-2026")
        let ai = AIRecognition()
        let parser = TicketParser()

        let bundle = await ai.recognizeTicket(from: image)
        let ticket = parser.parse(bundle: bundle, originalImage: image)

        XCTAssertEqual(ticket.station.code, "XSKG")
        XCTAssertEqual(ticket.ticketNumber, "554590")
    }

    private func makeSyntheticKienGiangTicketImage(number: String, dateText: String) -> UIImage {
        let size = CGSize(width: 900, height: 500)
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { ctx in
            UIColor.white.setFill()
            ctx.fill(CGRect(origin: .zero, size: size))

            let titleAttr: [NSAttributedString.Key: Any] = [
                .font: UIFont.boldSystemFont(ofSize: 30),
                .foregroundColor: UIColor.systemRed
            ]
            "XỔ SỐ KIẾN THIẾT KIÊN GIANG".draw(at: CGPoint(x: 160, y: 40), withAttributes: titleAttr)

            let dateAttr: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 24),
                .foregroundColor: UIColor.black
            ]
            "CHỦ NHẬT \(dateText)   12K4   10.000Đ".draw(at: CGPoint(x: 180, y: 110), withAttributes: dateAttr)

            let numAttr: [NSAttributedString.Key: Any] = [
                .font: UIFont.monospacedDigitSystemFont(ofSize: 78, weight: .heavy),
                .foregroundColor: UIColor.black
            ]
            number.draw(at: CGPoint(x: 260, y: 260), withAttributes: numAttr)
        }
    }
}

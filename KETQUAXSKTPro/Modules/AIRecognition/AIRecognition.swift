import Foundation
import UIKit
import Vision

/// Một dòng/cụm văn bản nhận dạng được kèm vị trí và độ tin cậy
struct RecognizedTextLine: Equatable {
    let text: String
    let confidence: Double
    let boundingBox: CGRect
    let passName: String
}

/// Kết quả tổng hợp từ nhiều phương pháp OCR độc lập
struct OCRRecognitionBundle {
    let primaryLines: [RecognizedTextLine]
    let contrastLines: [RecognizedTextLine]
    let binarizedLines: [RecognizedTextLine]
    let croppedNumberLines: [RecognizedTextLine]
    let croppedNumberImage: UIImage?
    let wasPerspectiveCorrected: Bool

    var allCombinedText: String {
        let all = primaryLines + contrastLines + binarizedLines
        return all.map(\.text).joined(separator: "\n")
    }
}

/// Module AI Recognition kết hợp đa luồng Apple Vision OCR + Image Processing + Cross-Check
final class AIRecognition {
    private let imageProcessor = ImageProcessor()

    private let lotteryCustomWords: [String] = [
        "XỔ SỐ KIẾN THIẾT", "KIÊN GIANG", "TIỀN GIANG", "ĐÀ LẠT", "TP.HCM",
        "ĐỒNG THÁP", "CÀ MAU", "BẾN TRE", "VŨNG TÀU", "BẠC LIÊU",
        "ĐỒNG NAI", "CẦN THƠ", "SÓC TRĂNG", "TÂY NINH", "AN GIANG",
        "BÌNH THUẬN", "VĨNH LONG", "BÌNH DƯƠNG", "TRÀ VINH", "LONG AN",
        "BÌNH PHƯỚC", "HẬU GIANG", "KHÁNH HÒA", "ĐÀ NẴNG", "MIỀN BẮC",
        "THỦ ĐÔ", "CHỦ NHẬT", "THỨ HAI", "THỨ BA", "THỨ TƯ", "THỨ NĂM", "THỨ SÁU", "THỨ BẢY",
        "MỆNH GIÁ", "10.000Đ", "SERI", "LOẠI VÉ"
    ]

    private let visionQueue = DispatchQueue(label: "com.huytranst.ketquaxskt.vision", qos: .userInitiated)

    /// Chạy nhận dạng đa phương pháp trên ảnh vé số
    func recognizeTicket(from image: UIImage) async -> OCRRecognitionBundle {
        let processed = await imageProcessor.processTicketImage(image)

        let lines1 = await performVisionOCR(
            on: processed.perspectiveCorrectedImage,
            passName: "Vision-Accurate-Original",
            usesLanguageCorrection: true
        )
        let lines2 = await performVisionOCR(
            on: processed.enhancedContrastImage,
            passName: "Vision-Accurate-Contrast",
            usesLanguageCorrection: false
        )
        let lines3 = await performVisionOCR(
            on: processed.binarizedHighContrastImage,
            passName: "Vision-Accurate-Binarized",
            usesLanguageCorrection: false
        )

        // Tìm vùng nghi là dãy số dự thưởng lớn nhất để phóng to & đọc chéo độc lập
        var croppedImage: UIImage?
        var croppedLines: [RecognizedTextLine] = []
        if let candidateBox = findMainNumberCandidateBox(in: lines1 + lines2) {
            if let zoomed = imageProcessor.cropAndUpscaleRegion(
                from: processed.enhancedContrastImage,
                normalizedBox: candidateBox,
                padding: 0.035
            ) {
                croppedImage = zoomed
                croppedLines = await performVisionOCR(
                    on: zoomed,
                    passName: "Vision-ROI-Zoom",
                    usesLanguageCorrection: false
                )
            }
        }

        return OCRRecognitionBundle(
            primaryLines: lines1,
            contrastLines: lines2,
            binarizedLines: lines3,
            croppedNumberLines: croppedLines,
            croppedNumberImage: croppedImage,
            wasPerspectiveCorrected: processed.wasPerspectiveCorrected
        )
    }

    /// Nhận dạng văn bản bằng Apple Vision Framework
    func performVisionOCR(
        on image: UIImage,
        passName: String,
        usesLanguageCorrection: Bool
    ) async -> [RecognizedTextLine] {
        guard let cgImage = image.cgImage else { return [] }

        return await withCheckedContinuation { continuation in
            let request = VNRecognizeTextRequest { request, _ in
                guard let observations = request.results as? [VNRecognizedTextObservation] else {
                    continuation.resume(returning: [])
                    return
                }
                let lines: [RecognizedTextLine] = observations.compactMap { obs in
                    guard let top = obs.topCandidates(1).first else { return nil }
                    return RecognizedTextLine(
                        text: top.string.trimmingCharacters(in: .whitespacesAndNewlines),
                        confidence: Double(top.confidence),
                        boundingBox: obs.boundingBox,
                        passName: passName
                    )
                }
                continuation.resume(returning: lines)
            }

            request.recognitionLevel = .accurate
            request.recognitionLanguages = ["vi-VN", "en-US"]
            request.usesLanguageCorrection = usesLanguageCorrection
            request.customWords = lotteryCustomWords
            request.minimumTextHeight = 0.012
            #if targetEnvironment(simulator)
            request.usesCPUOnly = true
            #endif

            self.visionQueue.async {
                let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
                do {
                    try handler.perform([request])
                } catch {
                    continuation.resume(returning: [])
                }
            }
        }
    }

    /// Tìm boundingBox của cụm 5-6 chữ số có kích thước lớn nhất (ứng viên số dự thưởng)
    private func findMainNumberCandidateBox(in lines: [RecognizedTextLine]) -> CGRect? {
        let regex = try? NSRegularExpression(pattern: #"\b\d{5,6}\b"#)
        var best: (CGRect, CGFloat)?

        for line in lines {
            let clean = line.text.replacingOccurrences(of: " ", with: "")
            let range = NSRange(clean.startIndex..., in: clean)
            guard let match = regex?.firstMatch(in: clean, range: range),
                  match.range.length >= 5 else { continue }
            // Loại bỏ năm hoặc chuỗi có dấu gạch ngày tháng
            if line.text.contains("-") || line.text.contains("/") { continue }
            let areaScore = line.boundingBox.height * 2.0 + line.boundingBox.width * 0.3
            if best == nil || areaScore > best!.1 {
                best = (line.boundingBox, areaScore)
            }
        }
        return best?.0
    }
}

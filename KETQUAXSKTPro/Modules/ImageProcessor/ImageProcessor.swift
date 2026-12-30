import Foundation
import UIKit
import CoreImage
import CoreImage.CIFilterBuiltins
import Vision

/// Kết quả tiền xử lý ảnh vé số
struct ProcessedTicketImage {
    let originalImage: UIImage
    let perspectiveCorrectedImage: UIImage
    let enhancedContrastImage: UIImage
    let binarizedHighContrastImage: UIImage
    let wasPerspectiveCorrected: Bool
}

/// Module xử lý ảnh vé số: phát hiện viền, căn chỉnh góc nghiêng, khử nhiễu, tăng tương phản và cắt vùng số
final class ImageProcessor {
    private let ciContext = CIContext()

    /// Xử lý toàn diện một ảnh vé số (chụp thẳng, nghiêng, mờ, thiếu sáng)
    func processTicketImage(_ image: UIImage) async -> ProcessedTicketImage {
        let normalized = normalizeOrientation(image)
        let (corrected, didCorrect) = await detectAndCropTicket(from: normalized)
        let enhanced = enhanceForOCR(corrected)
        let binarized = binarizeHighContrast(corrected)

        return ProcessedTicketImage(
            originalImage: normalized,
            perspectiveCorrectedImage: corrected,
            enhancedContrastImage: enhanced,
            binarizedHighContrastImage: binarized,
            wasPerspectiveCorrected: didCorrect
        )
    }

    /// Phát hiện nhiều vùng vé số trong cùng một bức ảnh (hỗ trợ chụp nhiều vé cùng lúc)
    func detectMultipleTicketRegions(in image: UIImage) async -> [UIImage] {
        let normalized = normalizeOrientation(image)
        guard let cgImage = normalized.cgImage else { return [normalized] }

        return await withCheckedContinuation { continuation in
            let request = VNDetectRectanglesRequest { request, _ in
                guard let observations = request.results as? [VNRectangleObservation], !observations.isEmpty else {
                    continuation.resume(returning: [normalized])
                    return
                }
                let ciImage = CIImage(cgImage: cgImage)
                let crops: [UIImage] = observations.prefix(6).compactMap { obs in
                    self.perspectiveCrop(ciImage: ciImage, observation: obs)
                }
                continuation.resume(returning: crops.isEmpty ? [normalized] : crops)
            }
            request.maximumObservations = 6
            request.minimumAspectRatio = 0.25
            request.maximumAspectRatio = 1.0
            request.minimumSize = 0.15
            request.minimumConfidence = 0.55

            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            do {
                try handler.perform([request])
            } catch {
                continuation.resume(returning: [normalized])
            }
        }
    }

    /// Cắt và phóng to vùng chứa dãy số dự thưởng dựa trên boundingBox chuẩn hóa (Vision coordinate: gốc dưới-trái)
    func cropAndUpscaleRegion(from image: UIImage, normalizedBox: CGRect, padding: CGFloat = 0.04) -> UIImage? {
        guard let cgImage = image.cgImage else { return nil }
        let width = CGFloat(cgImage.width)
        let height = CGFloat(cgImage.height)

        let expanded = CGRect(
            x: max(0, normalizedBox.origin.x - padding),
            y: max(0, normalizedBox.origin.y - padding),
            width: min(1.0 - max(0, normalizedBox.origin.x - padding), normalizedBox.width + padding * 2),
            height: min(1.0 - max(0, normalizedBox.origin.y - padding), normalizedBox.height + padding * 2)
        )

        // Vision (0,0) ở dưới-trái -> CGImage (0,0) ở trên-trái
        let pixelRect = CGRect(
            x: expanded.origin.x * width,
            y: (1.0 - expanded.origin.y - expanded.height) * height,
            width: expanded.width * width,
            height: expanded.height * height
        ).integral

        guard pixelRect.width > 10, pixelRect.height > 10,
              let croppedCG = cgImage.cropping(to: pixelRect) else {
            return nil
        }

        let croppedCI = CIImage(cgImage: croppedCG)
        let scaleFilter = CIFilter.lanczosScaleTransform()
        scaleFilter.inputImage = croppedCI
        scaleFilter.scale = 2.5
        scaleFilter.aspectRatio = 1.0

        let sharpened = CIFilter.sharpenLuminance()
        sharpened.inputImage = scaleFilter.outputImage ?? croppedCI
        sharpened.sharpness = 0.65

        guard let outCI = sharpened.outputImage,
              let outCG = ciContext.createCGImage(outCI, from: outCI.extent) else {
            return UIImage(cgImage: croppedCG)
        }
        return UIImage(cgImage: outCG)
    }

    // MARK: - Private Image Processing Helpers

    private func detectAndCropTicket(from image: UIImage) async -> (UIImage, Bool) {
        guard let cgImage = image.cgImage else { return (image, false) }

        return await withCheckedContinuation { continuation in
            let request = VNDetectRectanglesRequest { request, _ in
                guard let obs = (request.results as? [VNRectangleObservation])?.first else {
                    continuation.resume(returning: (image, false))
                    return
                }
                let ciImage = CIImage(cgImage: cgImage)
                if let cropped = self.perspectiveCrop(ciImage: ciImage, observation: obs) {
                    continuation.resume(returning: (cropped, true))
                } else {
                    continuation.resume(returning: (image, false))
                }
            }
            request.maximumObservations = 1
            request.minimumAspectRatio = 0.25
            request.maximumAspectRatio = 1.0
            request.minimumSize = 0.2
            request.minimumConfidence = 0.6
            #if targetEnvironment(simulator)
            request.usesCPUOnly = true
            #endif

            DispatchQueue.global(qos: .userInitiated).async {
                let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
                do {
                    try handler.perform([request])
                } catch {
                    continuation.resume(returning: (image, false))
                }
            }
        }
    }

    private func perspectiveCrop(ciImage: CIImage, observation: VNRectangleObservation) -> UIImage? {
        let size = ciImage.extent.size
        func toPixel(_ p: CGPoint) -> CGPoint {
            CGPoint(x: p.x * size.width, y: p.y * size.height)
        }

        let filter = CIFilter.perspectiveCorrection()
        filter.inputImage = ciImage
        filter.topLeft = toPixel(observation.topLeft)
        filter.topRight = toPixel(observation.topRight)
        filter.bottomLeft = toPixel(observation.bottomLeft)
        filter.bottomRight = toPixel(observation.bottomRight)

        guard let output = filter.outputImage,
              let cg = ciContext.createCGImage(output, from: output.extent) else {
            return nil
        }
        return UIImage(cgImage: cg)
    }

    /// Tăng độ nét, cân bằng sáng và tương phản cho ảnh thiếu sáng hoặc mờ
    func enhanceForOCR(_ image: UIImage) -> UIImage {
        guard let cg = image.cgImage else { return image }
        let ci = CIImage(cgImage: cg)

        let exposure = CIFilter.exposureAdjust()
        exposure.inputImage = ci
        exposure.ev = 0.25

        let colorControls = CIFilter.colorControls()
        colorControls.inputImage = exposure.outputImage
        colorControls.contrast = 1.35
        colorControls.saturation = 0.85
        colorControls.brightness = 0.02

        let unsharp = CIFilter.unsharpMask()
        unsharp.inputImage = colorControls.outputImage
        unsharp.radius = 2.0
        unsharp.intensity = 0.75

        guard let out = unsharp.outputImage,
              let outCG = ciContext.createCGImage(out, from: out.extent) else {
            return image
        }
        return UIImage(cgImage: outCG)
    }

    /// Chuyển sang thang xám tương phản cao giúp tách số in khỏi hoa văn trang trí phức tạp
    func binarizeHighContrast(_ image: UIImage) -> UIImage {
        guard let cg = image.cgImage else { return image }
        let ci = CIImage(cgImage: cg)

        let noir = CIFilter.photoEffectNoir()
        noir.inputImage = ci

        let controls = CIFilter.colorControls()
        controls.inputImage = noir.outputImage
        controls.contrast = 1.85
        controls.brightness = 0.05

        let sharpen = CIFilter.sharpenLuminance()
        sharpen.inputImage = controls.outputImage
        sharpen.sharpness = 0.8

        guard let out = sharpen.outputImage,
              let outCG = ciContext.createCGImage(out, from: out.extent) else {
            return image
        }
        return UIImage(cgImage: outCG)
    }

    func normalizeOrientation(_ image: UIImage) -> UIImage {
        if image.imageOrientation == .up { return image }
        UIGraphicsBeginImageContextWithOptions(image.size, false, image.scale)
        image.draw(in: CGRect(origin: .zero, size: image.size))
        let normalized = UIGraphicsGetImageFromCurrentImageContext() ?? image
        UIGraphicsEndImageContext()
        return normalized
    }
}

import SwiftUI
import AVFoundation
import PhotosUI

struct ScannerView: View {
    @ObservedObject var viewModel: AppViewModel
    @StateObject private var camera = CameraScanner()
    @Environment(\.dismiss) private var dismiss

    @State private var photoPickerItems: [PhotosPickerItem] = []
    @State private var batchMode: Bool = false
    @State private var ticketQuantity: Int = 1

    var body: some View {
        NavigationStack {
            Group {
                if viewModel.isProcessingOCR {
                    processingView
                } else if !viewModel.pendingTickets.isEmpty {
                    TicketVerificationListView(
                        viewModel: viewModel,
                        ticketQuantity: $ticketQuantity,
                        onRescan: {
                            viewModel.pendingTickets = []
                            camera.capturedImages = []
                        }
                    )
                } else {
                    cameraCaptureView
                }
            }
            .navigationTitle(viewModel.pendingTickets.isEmpty ? "Quét vé số AI" : "Xác nhận thông tin vé")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Đóng") {
                        camera.stopSession()
                        dismiss()
                    }
                }
            }
            .onAppear {
                if viewModel.pendingTickets.isEmpty {
                    camera.checkPermissionAndConfigure()
                }
            }
            .onDisappear {
                camera.stopSession()
            }
            .onChange(of: photoPickerItems) { _, items in
                guard !items.isEmpty else { return }
                Task {
                    var imgs: [UIImage] = []
                    for item in items {
                        if let data = try? await item.loadTransferable(type: Data.self),
                           let uiImg = UIImage(data: data) {
                            imgs.append(uiImg)
                        }
                    }
                    photoPickerItems = []
                    if !imgs.isEmpty {
                        await viewModel.processImages(imgs)
                    }
                }
            }
        }
    }

    private var processingView: some View {
        VStack(spacing: 16) {
            ProgressView()
                .scaleEffect(1.4)
                .tint(AppTheme.lotteryRed)
            Text("AI đang căn chỉnh, lọc nhiễu & kiểm tra chéo chữ số...")
                .font(.headline)
                .multilineTextAlignment(.center)
            Text("Đang phân biệt dãy số dự thưởng với số seri, ngày tháng và hoa văn.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(32)
    }

    private var cameraCaptureView: some View {
        ZStack {
            if camera.permissionDenied {
                VStack(spacing: 14) {
                    Image(systemName: "camera.fill")
                        .font(.system(size: 48))
                        .foregroundStyle(AppTheme.lotteryRed)
                    Text("Chưa có quyền truy cập Camera")
                        .font(.headline)
                    Text("Bạn vẫn có thể chọn ảnh vé số từ Thư viện hoặc ảnh tải về từ Zalo, Messenger.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                    PhotosPicker(selection: $photoPickerItems, maxSelectionCount: 10, matching: .images) {
                        Label("Chọn ảnh từ Thư viện / Zalo", systemImage: "photo.on.rectangle")
                            .font(.headline)
                            .padding()
                            .frame(maxWidth: .infinity)
                            .background(AppTheme.lotteryRed)
                            .foregroundStyle(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                }
                .padding(24)
            } else {
                CameraPreviewLayerView(session: camera.session)
                    .ignoresSafeArea(edges: .bottom)

                // Khung căn chỉnh vé số
                VStack {
                    HStack {
                        Toggle("Chụp nhiều vé", isOn: $batchMode)
                            .toggleStyle(.button)
                            .tint(.orange)
                            .background(.ultraThinMaterial)
                            .clipShape(Capsule())
                        Spacer()
                        Button {
                            camera.toggleTorch()
                        } label: {
                            Image(systemName: camera.isTorchOn ? "bolt.fill" : "bolt.slash.fill")
                                .padding(10)
                                .background(.ultraThinMaterial)
                                .foregroundStyle(camera.isTorchOn ? .yellow : .white)
                                .clipShape(Circle())
                        }
                    }
                    .padding()

                    Spacer()

                    RoundedRectangle(cornerRadius: 16)
                        .stroke(style: StrokeStyle(lineWidth: 2.5, dash: [10, 6]))
                        .foregroundStyle(.white.opacity(0.9))
                        .frame(height: 210)
                        .padding(.horizontal, 24)
                        .overlay(
                            Text("Đặt vé số thẳng trong khung (hỗ trợ ảnh nghiêng & thiếu sáng)")
                                .font(.caption.bold())
                                .padding(.horizontal, 10)
                                .padding(.vertical, 4)
                                .background(.black.opacity(0.55))
                                .foregroundStyle(.white)
                                .clipShape(Capsule())
                                .offset(y: -120)
                        )

                    Spacer()

                    // Thanh điều khiển chụp / thư viện / xong
                    HStack(spacing: 28) {
                        PhotosPicker(selection: $photoPickerItems, maxSelectionCount: 10, matching: .images) {
                            VStack(spacing: 4) {
                                Image(systemName: "photo.on.rectangle.angled")
                                    .font(.title2)
                                Text("Thư viện")
                                    .font(.caption2)
                            }
                            .foregroundStyle(.white)
                        }

                        Button {
                            Task {
                                if let img = await camera.capturePhoto() {
                                    if !batchMode {
                                        await viewModel.processImages([img])
                                    }
                                }
                            }
                        } label: {
                            ZStack {
                                Circle()
                                    .fill(.white)
                                    .frame(width: 72, height: 72)
                                Circle()
                                    .stroke(AppTheme.lotteryRed, lineWidth: 4)
                                    .frame(width: 62, height: 62)
                            }
                        }

                        if !camera.capturedImages.isEmpty {
                            Button {
                                Task {
                                    await viewModel.processImages(camera.capturedImages)
                                }
                            } label: {
                                VStack(spacing: 4) {
                                    Text("Xong (\(camera.capturedImages.count))")
                                        .font(.caption.bold())
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 8)
                                        .background(AppTheme.lotteryGreen)
                                        .foregroundStyle(.white)
                                        .clipShape(Capsule())
                                }
                            }
                        } else {
                            Color.clear.frame(width: 50, height: 40)
                        }
                    }
                    .padding(.vertical, 20)
                    .frame(maxWidth: .infinity)
                    .background(.black.opacity(0.55))
                }
            }
        }
    }
}

private struct CameraPreviewLayerView: UIViewRepresentable {
    let session: AVCaptureSession

    func makeUIView(context: Context) -> PreviewUIView {
        let v = PreviewUIView()
        v.previewLayer.session = session
        v.previewLayer.videoGravity = .resizeAspectFill
        return v
    }

    func updateUIView(_ uiView: PreviewUIView, context: Context) {}

    final class PreviewUIView: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
        var previewLayer: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }
    }
}

/// Màn hình kiểm tra chéo & cho phép sửa thủ công trước khi dò (Chống nhận dạng sai)
private struct TicketVerificationListView: View {
    @ObservedObject var viewModel: AppViewModel
    @Binding var ticketQuantity: Int
    let onRescan: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                ForEach($viewModel.pendingTickets) { $ticket in
                    SingleTicketVerifyCard(ticket: $ticket)
                }

                if viewModel.pendingTickets.count == 1 {
                    Stepper("Số lượng vé giống nhau: \(ticketQuantity)", value: $ticketQuantity, in: 1...100)
                        .premiumCard()
                }

                VStack(spacing: 10) {
                    Button {
                        Task {
                            if viewModel.pendingTickets.count == 1, let first = viewModel.pendingTickets.first {
                                await viewModel.checkSingleTicket(first, quantity: ticketQuantity)
                            } else {
                                await viewModel.checkBatchTickets(viewModel.pendingTickets)
                            }
                            dismiss()
                        }
                    } label: {
                        HStack {
                            if viewModel.isCheckingResults {
                                ProgressView().tint(.white)
                            }
                            Text(viewModel.pendingTickets.count > 1 ? "Dò đồng loạt \(viewModel.pendingTickets.count) vé" : "Xác nhận & Dò vé ngay")
                                .font(.headline.bold())
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(AppTheme.lotteryRed)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .disabled(viewModel.isCheckingResults)

                    Button("Quét lại / Chọn ảnh khác", action: onRescan)
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.lotteryRed)
                }
            }
            .padding(16)
        }
        .background(AppTheme.surfaceBackground)
    }
}

private struct SingleTicketVerifyCard: View {
    @Binding var ticket: ScannedTicket

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Độ tin cậy AI: \(Int(ticket.ocrConfidence * 100))%")
                    .font(.caption.bold())
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background((ticket.ocrConfidence >= 0.85 ? AppTheme.lotteryGreen : AppTheme.lotteryGold).opacity(0.15))
                    .foregroundStyle(ticket.ocrConfidence >= 0.85 ? AppTheme.lotteryGreen : AppTheme.lotteryGold)
                    .clipShape(Capsule())
                Spacer()
                Text(ticket.station.region.rawValue)
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)
            }

            if let data = ticket.imageData, let uiImg = UIImage(data: data) {
                Image(uiImage: uiImg)
                    .resizable()
                    .scaledToFit()
                    .frame(maxHeight: 160)
                    .frame(maxWidth: .infinity)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }

            if let cropData = ticket.croppedNumberImageData, let cropImg = UIImage(data: cropData) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Vùng số dự thưởng đã phóng to:")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Image(uiImage: cropImg)
                        .resizable()
                        .scaledToFit()
                        .frame(maxHeight: 60)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                }
            }

            if !ticket.ocrCrossCheckNotes.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(ticket.ocrCrossCheckNotes, id: \.self) { note in
                        Label(note, systemImage: "exclamationmark.triangle.fill")
                            .font(.caption)
                            .foregroundStyle(.orange)
                    }
                }
                .padding(10)
                .background(Color.orange.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 10))
            }

            // Chỉnh sửa thủ công
            VStack(alignment: .leading, spacing: 8) {
                Text("Dãy số dự thưởng (\(ticket.station.region.expectedTicketDigitCount) chữ số):")
                    .font(.caption.bold())
                TextField("Nhập dãy số", text: $ticket.ticketNumber)
                    .keyboardType(.numberPad)
                    .font(.title2.monospacedDigit().bold())
                    .padding(10)
                    .background(AppTheme.surfaceBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 10))

                Picker("Đài xổ số", selection: $ticket.station) {
                    ForEach(LotterySchedule.allStations) { st in
                        Text("\(st.name) (\(st.region.rawValue))").tag(st)
                    }
                }
                .pickerStyle(.menu)

                DatePicker("Ngày mở thưởng", selection: $ticket.drawDate, displayedComponents: .date)
                    .environment(\.locale, Locale(identifier: "vi_VN"))

                HStack {
                    Text("Seri / Loại vé: \(ticket.serialNumber)")
                    Spacer()
                    Text("Mệnh giá: \(LotteryStatisticsCalculator.formatCurrency(Int64(ticket.denomination)))")
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
        }
        .premiumCard()
    }
}

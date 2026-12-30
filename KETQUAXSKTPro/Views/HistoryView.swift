import SwiftUI
import UniformTypeIdentifiers

struct HistoryView: View {
    @ObservedObject var viewModel: AppViewModel
    @State private var searchText = ""
    @State private var filterMode: HistoryFilterMode = .all
    @State private var selectedStationId: String? = nil
    @State private var showExporter = false
    @State private var showImporter = false
    @State private var backupDocument: BackupJSONDocument?
    @State private var alertMessage: String?

    var body: some View {
        let filtered = viewModel.historyStore.filteredRecords(
            searchText: searchText,
            filterMode: filterMode,
            selectedStationId: selectedStationId
        )

        VStack(spacing: 0) {
            // Thanh tìm kiếm & lọc
            VStack(spacing: 10) {
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(.secondary)
                    TextField("Tìm theo ngày, tỉnh hoặc số vé...", text: $searchText)
                        .textInputAutocapitalization(.never)
                    if !searchText.isEmpty {
                        Button { searchText = "" } label: {
                            Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                        }
                    }
                }
                .padding(10)
                .background(AppTheme.surfaceCard)
                .clipShape(RoundedRectangle(cornerRadius: 12))

                Picker("Lọc", selection: $filterMode) {
                    ForEach(HistoryFilterMode.allCases) { mode in
                        Text(mode.rawValue).tag(mode)
                    }
                }
                .pickerStyle(.segmented)

                HStack {
                    Text("Tổng: \(filtered.count) vé • Thưởng: \(LotteryStatisticsCalculator.formatCurrency(LotteryStatisticsCalculator.verifiedTotalPrize(in: filtered)))")
                        .font(.caption.bold())
                        .foregroundStyle(.secondary)
                    Spacer()
                    Menu {
                        Button("Sao lưu lịch sử (JSON)") {
                            if let data = try? viewModel.historyStore.exportBackupData() {
                                backupDocument = BackupJSONDocument(data: data)
                                showExporter = true
                            }
                        }
                        Button("Phục hồi từ tệp JSON") {
                            showImporter = true
                        }
                    } label: {
                        Label("Sao lưu", systemImage: "externaldrive.badge.icloud")
                            .font(.caption.bold())
                            .foregroundStyle(AppTheme.lotteryRed)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(AppTheme.surfaceBackground)

            if filtered.isEmpty {
                VStack(spacing: 12) {
                    Spacer()
                    Image(systemName: "doc.text.magnifyingglass")
                        .font(.system(size: 44))
                        .foregroundStyle(.secondary)
                    Text("Chưa có lịch sử phù hợp")
                        .font(.headline)
                    Text("Các vé số bạn đã quét và dò sẽ được tự động lưu tại đây.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                    Spacer()
                }
                .padding(32)
            } else {
                List {
                    ForEach(filtered) { rec in
                        Button {
                            Task { await viewModel.recheckHistoryRecord(rec) }
                        } label: {
                            HStack(spacing: 12) {
                                if let imgData = rec.ticket.imageData, let img = UIImage(data: imgData) {
                                    Image(uiImage: img)
                                        .resizable()
                                        .scaledToFill()
                                        .frame(width: 52, height: 52)
                                        .clipShape(RoundedRectangle(cornerRadius: 8))
                                } else {
                                    RoundedRectangle(cornerRadius: 8)
                                        .fill(AppTheme.lotteryRed.opacity(0.1))
                                        .frame(width: 52, height: 52)
                                        .overlay(
                                            Image(systemName: "ticket.fill")
                                                .foregroundStyle(AppTheme.lotteryRed)
                                        )
                                }

                                VStack(alignment: .leading, spacing: 4) {
                                    HStack {
                                        Text(rec.ticket.station.name)
                                            .font(.subheadline.bold())
                                        Text("• \(rec.ticket.drawDateFormatted)")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    Text(rec.ticket.ticketNumber)
                                        .font(.headline.monospacedDigit())
                                        .foregroundStyle(AppTheme.textPrimary)
                                    Text(rec.status == .won ? "Trúng: \(rec.wonPrizeSummary)" : rec.status.rawValue)
                                        .font(.caption)
                                        .foregroundStyle(rec.status == .won ? AppTheme.lotteryGreen : .secondary)
                                }
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.vertical, 4)
                        }
                        .swipeActions(edge: .trailing) {
                            Button(role: .destructive) {
                                viewModel.historyStore.delete(id: rec.id)
                            } label: {
                                Label("Xóa", systemImage: "trash")
                            }
                        }
                    }
                    Color.clear.frame(height: 80).listRowBackground(Color.clear)
                }
                .listStyle(.plain)
            }
        }
        .background(AppTheme.surfaceBackground)
        .fileExporter(
            isPresented: $showExporter,
            document: backupDocument,
            contentType: .json,
            defaultFilename: "ketquaxskt_backup"
        ) { _ in }
        .fileImporter(isPresented: $showImporter, allowedContentTypes: [.json]) { result in
            if case .success(let url) = result,
               url.startAccessingSecurityScopedResource() {
                defer { url.stopAccessingSecurityScopedResource() }
                if let data = try? Data(contentsOf: url),
                   let count = try? viewModel.historyStore.importBackupData(data, merge: true) {
                    alertMessage = "Đã phục hồi thêm \(count) vé từ bản sao lưu."
                } else {
                    alertMessage = "Tệp sao lưu không hợp lệ."
                }
            }
        }
        .alert("Thông báo", isPresented: Binding(get: { alertMessage != nil }, set: { if !$0 { alertMessage = nil } })) {
            Button("Đóng", role: .cancel) {}
        } message: {
            Text(alertMessage ?? "")
        }
    }
}

struct BackupJSONDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    var data: Data

    init(data: Data) {
        self.data = data
    }

    init(configuration: ReadConfiguration) throws {
        self.data = configuration.file.regularFileContents ?? Data()
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

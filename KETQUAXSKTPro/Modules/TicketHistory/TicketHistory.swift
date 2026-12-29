import Foundation

/// Module lưu trữ, tìm kiếm, lọc và sao lưu/phục hồi lịch sử quét vé cục bộ trên iPhone
@MainActor
final class TicketHistoryStore: ObservableObject {
    @Published private(set) var records: [TicketHistoryRecord] = []

    private let storageURL: URL

    init(fileURL: URL? = nil) {
        if let customURL = fileURL {
            self.storageURL = customURL
        } else {
            let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
            self.storageURL = docs.appendingPathComponent("ketquaxskt_history.json")
        }
        load()
    }

    func load() {
        guard FileManager.default.fileExists(atPath: storageURL.path) else {
            records = []
            return
        }
        do {
            let data = try Data(contentsOf: storageURL)
            let decoded = try JSONDecoder().decode([TicketHistoryRecord].self, from: data)
            records = decoded.sorted { $0.checkedAt > $1.checkedAt }
        } catch {
            records = []
        }
    }

    func save(report: TicketCheckReport) {
        let wonSummary = report.wonTiers.isEmpty
            ? "Không trúng"
            : report.wonTiers.map(\.tier.rawValue).joined(separator: ", ")

        let record = TicketHistoryRecord(
            id: report.ticket.id,
            ticket: report.ticket,
            status: report.status,
            wonPrizeSummary: wonSummary,
            totalPrizeAmount: report.totalPrizeAmount,
            kqxsResult: report.verification.kqxsResult,
            minhNgocResult: report.verification.minhNgocResult,
            sourcesMatched: report.verification.sourcesMatch,
            checkedAt: Date()
        )

        if let idx = records.firstIndex(where: { $0.id == record.id }) {
            records[idx] = record
        } else {
            records.insert(record, at: 0)
        }
        persist()
    }

    func delete(id: UUID) {
        records.removeAll { $0.id == id }
        persist()
    }

    func deleteAll() {
        records.removeAll()
        persist()
    }

    func filteredRecords(
        searchText: String,
        filterMode: HistoryFilterMode,
        selectedStationId: String? = nil
    ) -> [TicketHistoryRecord] {
        records.filter { rec in
            switch filterMode {
            case .all: break
            case .won: if rec.status != .won { return false }
            case .lost: if rec.status != .lost { return false }
            case .unverified:
                if rec.status == .won || rec.status == .lost { return false }
            }

            if let stId = selectedStationId, rec.ticket.station.id != stId {
                return false
            }

            if !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                let q = LotterySchedule.normalizeVietnamese(searchText)
                let hay = LotterySchedule.normalizeVietnamese(
                    "\(rec.ticket.station.name) \(rec.ticket.ticketNumber) \(rec.ticket.drawDateFormatted)"
                )
                return hay.contains(q)
            }
            return true
        }
    }

    /// Xuất dữ liệu sao lưu JSON
    func exportBackupData() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(records)
    }

    /// Phục hồi dữ liệu từ JSON sao lưu
    func importBackupData(_ data: Data, merge: Bool = true) throws -> Int {
        let imported = try JSONDecoder().decode([TicketHistoryRecord].self, from: data)
        if merge {
            let existingIds = Set(records.map(\.id))
            let newItems = imported.filter { !existingIds.contains($0.id) }
            records.append(contentsOf: newItems)
            records.sort { $0.checkedAt > $1.checkedAt }
            persist()
            return newItems.count
        } else {
            records = imported.sorted { $0.checkedAt > $1.checkedAt }
            persist()
            return imported.count
        }
    }

    private func persist() {
        do {
            let data = try JSONEncoder().encode(records)
            try data.write(to: storageURL, options: .atomic)
        } catch {}
    }
}

enum HistoryFilterMode: String, CaseIterable, Identifiable {
    case all = "Tất cả"
    case won = "Vé trúng"
    case lost = "Không trúng"
    case unverified = "Chờ kiểm tra"

    var id: String { rawValue }
}

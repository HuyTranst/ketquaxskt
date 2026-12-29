import Foundation

struct ProvinceStatItem: Identifiable {
    let id: String
    let provinceName: String
    let totalScanned: Int
    let wonCount: Int
    let totalPrizeAmount: Int64
}

struct PeriodStatItem: Identifiable {
    let id: String
    let label: String
    let totalScanned: Int
    let wonCount: Int
    let totalPrizeAmount: Int64
}

/// Module thống kê kết quả quét & dò vé (không dự đoán xổ số)
enum LotteryStatisticsCalculator {
    static func totalScanned(in records: [TicketHistoryRecord]) -> Int {
        records.count
    }

    static func wonCount(in records: [TicketHistoryRecord]) -> Int {
        records.filter { $0.status == .won }.count
    }

    static func lostCount(in records: [TicketHistoryRecord]) -> Int {
        records.filter { $0.status == .lost }.count
    }

    static func verifiedTotalPrize(in records: [TicketHistoryRecord]) -> Int64 {
        records
            .filter { $0.status == .won && $0.sourcesMatched }
            .reduce(0) { $0 + $1.totalPrizeAmount }
    }

    static func statsByProvince(in records: [TicketHistoryRecord]) -> [ProvinceStatItem] {
        let grouped = Dictionary(grouping: records) { $0.ticket.station.id }
        return grouped.map { key, items in
            let name = items.first?.ticket.station.name ?? key
            let won = items.filter { $0.status == .won }.count
            let prize = items.filter { $0.status == .won && $0.sourcesMatched }.reduce(Int64(0)) { $0 + $1.totalPrizeAmount }
            return ProvinceStatItem(
                id: key,
                provinceName: name,
                totalScanned: items.count,
                wonCount: won,
                totalPrizeAmount: prize
            )
        }.sorted { $0.totalScanned > $1.totalScanned }
    }

    static func statsByMonth(in records: [TicketHistoryRecord]) -> [PeriodStatItem] {
        let df = DateFormatter()
        df.dateFormat = "MM/yyyy"
        let grouped = Dictionary(grouping: records) { df.string(from: $0.ticket.drawDate) }
        return grouped.map { key, items in
            let won = items.filter { $0.status == .won }.count
            let prize = items.filter { $0.status == .won && $0.sourcesMatched }.reduce(Int64(0)) { $0 + $1.totalPrizeAmount }
            return PeriodStatItem(id: key, label: key, totalScanned: items.count, wonCount: won, totalPrizeAmount: prize)
        }.sorted { $0.label > $1.label }
    }

    static func statsByYear(in records: [TicketHistoryRecord]) -> [PeriodStatItem] {
        let df = DateFormatter()
        df.dateFormat = "yyyy"
        let grouped = Dictionary(grouping: records) { df.string(from: $0.ticket.drawDate) }
        return grouped.map { key, items in
            let won = items.filter { $0.status == .won }.count
            let prize = items.filter { $0.status == .won && $0.sourcesMatched }.reduce(Int64(0)) { $0 + $1.totalPrizeAmount }
            return PeriodStatItem(id: key, label: key, totalScanned: items.count, wonCount: won, totalPrizeAmount: prize)
        }.sorted { $0.label > $1.label }
    }

    static func formatCurrency(_ amount: Int64) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.groupingSeparator = "."
        let str = formatter.string(from: NSNumber(value: amount)) ?? "\(amount)"
        return "\(str) đ"
    }
}

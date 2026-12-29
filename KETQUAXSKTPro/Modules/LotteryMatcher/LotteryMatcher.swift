import Foundation

/// Module đối chiếu kết quả hai nguồn độc lập và dò vé số theo đúng quy tắc từng khu vực
final class LotteryMatcher {
    private let kqxsProvider: LotteryResultProvider
    private let minhNgocProvider: LotteryResultProvider

    init(
        kqxsProvider: LotteryResultProvider = KQXSProvider(),
        minhNgocProvider: LotteryResultProvider = MinhNgocProvider()
    ) {
        self.kqxsProvider = kqxsProvider
        self.minhNgocProvider = minhNgocProvider
    }

    /// Thực hiện truy vấn song song 2 nguồn, đối chiếu tính toàn vẹn và dò vé
    func checkTicket(_ ticket: ScannedTicket, ticketQuantity: Int = 1) async -> TicketCheckReport {
        let kqxsURL = kqxsProvider.buildResultURL(station: ticket.station, date: ticket.drawDate)
        let minhNgocURL = minhNgocProvider.buildResultURL(station: ticket.station, date: ticket.drawDate)

        // Nguyên tắc an toàn: Không dò khi dãy số chưa hợp lệ hoặc chưa xác minh khi độ tin cậy thấp
        let expectedLen = ticket.station.region.expectedTicketDigitCount
        guard ticket.ticketNumber.count == expectedLen,
              ticket.ticketNumber.allSatisfy(\.isNumber),
              ticket.canAutoCheck else {
            let emptyVerification = DualSourceVerification(
                kqxsStatus: .noDataYet,
                minhNgocStatus: .noDataYet,
                kqxsResult: nil,
                minhNgocResult: nil,
                sourcesMatch: false,
                mismatchDetails: ["Số vé chưa được xác nhận hoặc độ tin cậy OCR chưa đạt."],
                kqxsURL: kqxsURL,
                minhNgocURL: minhNgocURL,
                verifiedAt: Date()
            )
            return TicketCheckReport(
                ticket: ticket,
                status: .needsVerification,
                comparisonRows: [],
                wonTiers: [],
                totalPrizeAmount: 0,
                ticketQuantity: ticketQuantity,
                verification: emptyVerification
            )
        }

        async let kqxsFetch = kqxsProvider.fetchResult(station: ticket.station, date: ticket.drawDate)
        async let mnFetch = minhNgocProvider.fetchResult(station: ticket.station, date: ticket.drawDate)

        let (kqxsTuple, mnTuple) = await (kqxsFetch, mnFetch)
        return evaluateTicket(
            ticket: ticket,
            kqxsStatus: kqxsTuple.status,
            kqxsResult: kqxsTuple.result,
            minhNgocStatus: mnTuple.status,
            minhNgocResult: mnTuple.result,
            kqxsURL: kqxsURL,
            minhNgocURL: minhNgocURL,
            ticketQuantity: ticketQuantity
        )
    }

    /// Đánh giá kết quả đối chiếu (tách riêng để Unit Test có thể kiểm thử thuần túy không cần mạng)
    func evaluateTicket(
        ticket: ScannedTicket,
        kqxsStatus: SourceFetchStatus,
        kqxsResult: DrawResult?,
        minhNgocStatus: SourceFetchStatus,
        minhNgocResult: DrawResult?,
        kqxsURL: URL,
        minhNgocURL: URL,
        ticketQuantity: Int = 1
    ) -> TicketCheckReport {
        // Trường hợp một hoặc cả hai nguồn chưa có dữ liệu
        guard let r1 = kqxsResult, let r2 = minhNgocResult,
              kqxsStatus.isVerified, minhNgocStatus.isVerified else {
            let verification = DualSourceVerification(
                kqxsStatus: kqxsStatus,
                minhNgocStatus: minhNgocStatus,
                kqxsResult: kqxsResult,
                minhNgocResult: minhNgocResult,
                sourcesMatch: false,
                mismatchDetails: ["Chưa đủ dữ liệu xác minh từ cả hai nguồn."],
                kqxsURL: kqxsURL,
                minhNgocURL: minhNgocURL,
                verifiedAt: Date()
            )
            return TicketCheckReport(
                ticket: ticket,
                status: .noResult,
                comparisonRows: [],
                wonTiers: [],
                totalPrizeAmount: 0,
                ticketQuantity: ticketQuantity,
                verification: verification
            )
        }

        // So sánh từng giải giữa hai nguồn (dùng Set để tránh lệch do thứ tự hiển thị)
        let mismatches = compareTwoSources(r1, r2, region: ticket.station.region)
        let sourcesMatch = mismatches.isEmpty

        let verification = DualSourceVerification(
            kqxsStatus: kqxsStatus,
            minhNgocStatus: minhNgocStatus,
            kqxsResult: r1,
            minhNgocResult: r2,
            sourcesMatch: sourcesMatch,
            mismatchDetails: mismatches,
            kqxsURL: kqxsURL,
            minhNgocURL: minhNgocURL,
            verifiedAt: Date()
        )

        if !sourcesMatch {
            return TicketCheckReport(
                ticket: ticket,
                status: .sourceMismatch,
                comparisonRows: buildComparisonRows(ticketNumber: ticket.ticketNumber, result: r1, region: ticket.station.region),
                wonTiers: [],
                totalPrizeAmount: 0,
                ticketQuantity: ticketQuantity,
                verification: verification
            )
        }

        // Hai nguồn trùng khớp 100% -> tiến hành dò thưởng chính xác
        let rows = buildComparisonRows(ticketNumber: ticket.ticketNumber, result: r1, region: ticket.station.region)
        var wonRows = rows.filter { $0.isWon }

        // Kiểm tra Phụ Đặc biệt & Khuyến khích
        let bonusRows = checkBonusPrizes(ticketNumber: ticket.ticketNumber, result: r1, region: ticket.station.region, alreadyWonSpecial: wonRows.contains(where: { $0.tier == .special }))
        wonRows.append(contentsOf: bonusRows)

        let totalPerTicket = wonRows.reduce(Int64(0)) { $0 + $1.prizeAmount }
        let totalAmount = totalPerTicket * Int64(max(1, ticketQuantity))
        let finalStatus: TicketCheckStatus = wonRows.isEmpty ? .lost : .won

        return TicketCheckReport(
            ticket: ticket,
            status: finalStatus,
            comparisonRows: rows + bonusRows,
            wonTiers: wonRows,
            totalPrizeAmount: totalAmount,
            ticketQuantity: ticketQuantity,
            verification: verification
        )
    }

    func compareTwoSources(_ r1: DrawResult, _ r2: DrawResult, region: LotteryRegion) -> [String] {
        var diffs: [String] = []
        if r1.drawDateString != r2.drawDateString {
            diffs.append("Ngày mở thưởng khác nhau: \(r1.drawDateString) vs \(r2.drawDateString)")
        }
        for tier in region.prizeTiersInOrder {
            let set1 = Set(r1.numbers(for: tier))
            let set2 = Set(r2.numbers(for: tier))
            if set1 != set2 {
                diffs.append("\(tier.rawValue) không khớp giữa KQXS.vn và Minh Ngọc")
            }
        }
        return diffs
    }

    func buildComparisonRows(ticketNumber: String, result: DrawResult, region: LotteryRegion) -> [PrizeComparisonRow] {
        region.prizeTiersInOrder.map { tier in
            let winningNums = result.numbers(for: tier)
            let compareLen = tier.compareDigitsCount(for: region)
            let ticketSuffix = String(ticketNumber.suffix(compareLen))

            let matched = winningNums.filter { winNum in
                let winSuffix = String(winNum.suffix(compareLen))
                return !winSuffix.isEmpty && winSuffix == ticketSuffix
            }

            let isWon = !matched.isEmpty
            let prizeAmount = isWon ? tier.prizeAmount(for: region) * Int64(matched.count) : 0

            return PrizeComparisonRow(
                tier: tier,
                winningNumbers: winningNums,
                ticketNumber: ticketNumber,
                compareDigitCount: compareLen,
                matchedNumbers: matched,
                isWon: isWon,
                prizeAmount: prizeAmount,
                note: nil
            )
        }
    }

    /// Kiểm tra giải Phụ Đặc biệt và Giải Khuyến khích theo đúng thể lệ XSKT Việt Nam
    private func checkBonusPrizes(
        ticketNumber: String,
        result: DrawResult,
        region: LotteryRegion,
        alreadyWonSpecial: Bool
    ) -> [PrizeComparisonRow] {
        guard !alreadyWonSpecial,
              let specialNum = result.numbers(for: .special).first,
              ticketNumber.count == specialNum.count else {
            return []
        }

        var bonuses: [PrizeComparisonRow] = []
        let tChars = Array(ticketNumber)
        let sChars = Array(specialNum)

        switch region {
        case .south, .central:
            // Phụ Đặc biệt: Sai chữ số đầu tiên (index 0), trùng 5 chữ số cuối
            if tChars[0] != sChars[0] && Array(tChars.dropFirst()) == Array(sChars.dropFirst()) {
                bonuses.append(PrizeComparisonRow(
                    tier: .subSpecial,
                    winningNumbers: [specialNum],
                    ticketNumber: ticketNumber,
                    compareDigitCount: 5,
                    matchedNumbers: [specialNum],
                    isWon: true,
                    prizeAmount: PrizeTier.subSpecial.prizeAmount(for: region),
                    note: "Trúng 5 chữ số cuối so với Giải Đặc biệt"
                ))
            } else if tChars[0] == sChars[0] {
                // Khuyến khích: Trùng chữ số đầu tiên, sai đúng 1 chữ số trong 5 số còn lại
                let diffCount = (1..<tChars.count).filter { tChars[$0] != sChars[$0] }.count
                if diffCount == 1 {
                    bonuses.append(PrizeComparisonRow(
                        tier: .consolation,
                        winningNumbers: [specialNum],
                        ticketNumber: ticketNumber,
                        compareDigitCount: 5,
                        matchedNumbers: [specialNum],
                        isWon: true,
                        prizeAmount: PrizeTier.consolation.prizeAmount(for: region),
                        note: "Sai 1 chữ số bất kỳ ở 5 số cuối so với Giải Đặc biệt"
                    ))
                }
            }
        case .north:
            // Khuyến khích Miền Bắc: Trùng 2 số cuối Giải Đặc biệt
            if String(ticketNumber.suffix(2)) == String(specialNum.suffix(2)) {
                bonuses.append(PrizeComparisonRow(
                    tier: .consolation,
                    winningNumbers: [specialNum],
                    ticketNumber: ticketNumber,
                    compareDigitCount: 2,
                    matchedNumbers: [specialNum],
                    isWon: true,
                    prizeAmount: PrizeTier.consolation.prizeAmount(for: region),
                    note: "Trùng 2 chữ số cuối Giải Đặc biệt"
                ))
            }
        }
        return bonuses
    }
}

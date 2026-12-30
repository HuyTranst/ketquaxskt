package com.huytranst.ketquaxskt.domain

import com.huytranst.ketquaxskt.model.DrawResult
import com.huytranst.ketquaxskt.model.DualSourceVerification
import com.huytranst.ketquaxskt.model.LotteryRegion
import com.huytranst.ketquaxskt.model.PrizeComparisonRow
import com.huytranst.ketquaxskt.model.PrizeTier
import com.huytranst.ketquaxskt.model.ScannedTicket
import com.huytranst.ketquaxskt.model.SourceFetchStatus
import com.huytranst.ketquaxskt.model.TicketCheckReport
import com.huytranst.ketquaxskt.model.TicketCheckStatus
import com.huytranst.ketquaxskt.network.KQXSProvider
import com.huytranst.ketquaxskt.network.MinhNgocProvider
import kotlinx.coroutines.async
import kotlinx.coroutines.coroutineScope

class LotteryMatcher(
    private val kqxsProvider: KQXSProvider = KQXSProvider(),
    private val minhNgocProvider: MinhNgocProvider = MinhNgocProvider()
) {
    suspend fun checkTicket(ticket: ScannedTicket, quantity: Int = 1): TicketCheckReport = coroutineScope {
        val kqxsUrl = kqxsProvider.buildUrl(ticket.station, ticket.drawDate)
        val mnUrl = minhNgocProvider.buildUrl(ticket.station, ticket.drawDate)

        if (!ticket.canAutoCheck) {
            return@coroutineScope TicketCheckReport(
                ticket = ticket,
                status = TicketCheckStatus.NEEDS_VERIFICATION,
                comparisonRows = emptyList(),
                wonTiers = emptyList(),
                totalPrizeAmount = 0L,
                ticketQuantity = quantity,
                verification = DualSourceVerification(
                    kqxsStatus = SourceFetchStatus.NoDataYet,
                    minhNgocStatus = SourceFetchStatus.NoDataYet,
                    kqxsResult = null,
                    minhNgocResult = null,
                    sourcesMatch = false,
                    mismatchDetails = listOf("Số vé chưa được xác nhận hoặc độ tin cậy OCR chưa đạt."),
                    kqxsUrl = kqxsUrl,
                    minhNgocUrl = mnUrl
                )
            )
        }

        val d1 = async { kqxsProvider.fetchResult(ticket.station, ticket.drawDate) }
        val d2 = async { minhNgocProvider.fetchResult(ticket.station, ticket.drawDate) }
        val (r1Status, r1) = d1.await()
        val (r2Status, r2) = d2.await()

        evaluateTicket(ticket, r1Status, r1, r2Status, r2, kqxsUrl, mnUrl, quantity)
    }

    fun evaluateTicket(
        ticket: ScannedTicket,
        kqxsStatus: SourceFetchStatus,
        kqxsResult: DrawResult?,
        minhNgocStatus: SourceFetchStatus,
        minhNgocResult: DrawResult?,
        kqxsUrl: String,
        minhNgocUrl: String,
        quantity: Int = 1
    ): TicketCheckReport {
        if (kqxsResult == null || minhNgocResult == null || !kqxsStatus.isVerified || !minhNgocStatus.isVerified) {
            return TicketCheckReport(
                ticket = ticket,
                status = TicketCheckStatus.NO_RESULT,
                comparisonRows = emptyList(),
                wonTiers = emptyList(),
                totalPrizeAmount = 0L,
                ticketQuantity = quantity,
                verification = DualSourceVerification(
                    kqxsStatus, minhNgocStatus, kqxsResult, minhNgocResult,
                    sourcesMatch = false,
                    mismatchDetails = listOf("Chưa đủ dữ liệu xác minh từ cả hai nguồn."),
                    kqxsUrl = kqxsUrl, minhNgocUrl = minhNgocUrl
                )
            )
        }

        val region = ticket.station.region
        val mismatches = compareSources(kqxsResult, minhNgocResult, region)
        val verification = DualSourceVerification(
            kqxsStatus, minhNgocStatus, kqxsResult, minhNgocResult,
            sourcesMatch = mismatches.isEmpty(),
            mismatchDetails = mismatches,
            kqxsUrl = kqxsUrl, minhNgocUrl = minhNgocUrl
        )

        if (mismatches.isNotEmpty()) {
            return TicketCheckReport(
                ticket = ticket,
                status = TicketCheckStatus.SOURCE_MISMATCH,
                comparisonRows = buildRows(ticket.ticketNumber, kqxsResult, region),
                wonTiers = emptyList(),
                totalPrizeAmount = 0L,
                ticketQuantity = quantity,
                verification = verification
            )
        }

        val rows = buildRows(ticket.ticketNumber, kqxsResult, region)
        val won = rows.filter { it.isWon }.toMutableList()
        val bonuses = checkBonus(ticket.ticketNumber, kqxsResult, region, won.any { it.tier == PrizeTier.SPECIAL })
        won.addAll(bonuses)

        val total = won.sumOf { it.prizeAmount } * maxOf(1, quantity)
        return TicketCheckReport(
            ticket = ticket,
            status = if (won.isEmpty()) TicketCheckStatus.LOST else TicketCheckStatus.WON,
            comparisonRows = rows + bonuses,
            wonTiers = won,
            totalPrizeAmount = total,
            ticketQuantity = quantity,
            verification = verification
        )
    }

    private fun compareSources(r1: DrawResult, r2: DrawResult, region: LotteryRegion): List<String> {
        val diffs = mutableListOf<String>()
        if (r1.drawDateString != r2.drawDateString) {
            diffs.add("Ngày mở thưởng khác nhau: ${r1.drawDateString} vs ${r2.drawDateString}")
        }
        for (tier in region.prizeTiersInOrder) {
            if (r1.numbers(tier).toSet() != r2.numbers(tier).toSet()) {
                diffs.add("${tier.displayName} không khớp giữa KQXS.VN và Minh Ngọc")
            }
        }
        return diffs
    }

    private fun buildRows(ticketNum: String, result: DrawResult, region: LotteryRegion): List<PrizeComparisonRow> {
        return region.prizeTiersInOrder.map { tier ->
            val winNums = result.numbers(tier)
            val len = tier.compareDigitsCount(region)
            val suffix = ticketNum.takeLast(len)
            val matched = winNums.filter { it.takeLast(len) == suffix && suffix.isNotEmpty() }
            val isWon = matched.isNotEmpty()
            PrizeComparisonRow(
                tier = tier,
                winningNumbers = winNums,
                ticketNumber = ticketNum,
                compareDigitCount = len,
                matchedNumbers = matched,
                isWon = isWon,
                prizeAmount = if (isWon) tier.prizeAmount(region) * matched.size else 0L
            )
        }
    }

    private fun checkBonus(ticketNum: String, result: DrawResult, region: LotteryRegion, wonSpecial: Boolean): List<PrizeComparisonRow> {
        if (wonSpecial) return emptyList()
        val special = result.numbers(PrizeTier.SPECIAL).firstOrNull() ?: return emptyList()
        if (ticketNum.length != special.length) return emptyList()

        val list = mutableListOf<PrizeComparisonRow>()
        when (region) {
            LotteryRegion.SOUTH, LotteryRegion.CENTRAL -> {
                if (ticketNum[0] != special[0] && ticketNum.drop(1) == special.drop(1)) {
                    list.add(PrizeComparisonRow(PrizeTier.SUB_SPECIAL, listOf(special), ticketNum, 5, listOf(special), true, PrizeTier.SUB_SPECIAL.prizeAmount(region), "Trúng 5 số cuối Giải Đặc biệt"))
                } else if (ticketNum[0] == special[0]) {
                    val diffs = (1 until ticketNum.length).count { ticketNum[it] != special[it] }
                    if (diffs == 1) {
                        list.add(PrizeComparisonRow(PrizeTier.CONSOLATION, listOf(special), ticketNum, 5, listOf(special), true, PrizeTier.CONSOLATION.prizeAmount(region), "Sai 1 chữ số ở 5 số cuối Giải Đặc biệt"))
                    }
                }
            }
            LotteryRegion.NORTH -> {
                if (ticketNum.takeLast(2) == special.takeLast(2)) {
                    list.add(PrizeComparisonRow(PrizeTier.CONSOLATION, listOf(special), ticketNum, 2, listOf(special), true, PrizeTier.CONSOLATION.prizeAmount(region), "Trúng 2 số cuối Giải Đặc biệt"))
                }
            }
        }
        return list
    }
}

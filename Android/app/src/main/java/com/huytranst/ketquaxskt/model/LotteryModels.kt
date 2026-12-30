package com.huytranst.ketquaxskt.model

import android.graphics.Bitmap
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale
import java.util.TimeZone
import java.util.UUID

enum class LotteryRegion(
    val displayName: String,
    val expectedDigitCount: Int,
    val kqxsPrefix: String,
    val minhNgocPrefix: String,
    val drawHour: String
) {
    SOUTH("Miền Nam", 6, "mien-nam", "mien-nam", "16:15"),
    CENTRAL("Miền Trung", 6, "mien-trung", "mien-trung", "17:15"),
    NORTH("Miền Bắc", 5, "mien-bac", "mien-bac", "18:15");

    val prizeTiersInOrder: List<PrizeTier>
        get() = when (this) {
            SOUTH, CENTRAL -> listOf(
                PrizeTier.SPECIAL, PrizeTier.FIRST, PrizeTier.SECOND, PrizeTier.THIRD,
                PrizeTier.FOURTH, PrizeTier.FIFTH, PrizeTier.SIXTH, PrizeTier.SEVENTH, PrizeTier.EIGHTH
            )
            NORTH -> listOf(
                PrizeTier.SPECIAL, PrizeTier.FIRST, PrizeTier.SECOND, PrizeTier.THIRD,
                PrizeTier.FOURTH, PrizeTier.FIFTH, PrizeTier.SIXTH, PrizeTier.SEVENTH
            )
        }
}

enum class PrizeTier(val displayName: String) {
    SPECIAL("Đặc biệt"),
    SUB_SPECIAL("Phụ Đặc biệt"),
    CONSOLATION("Khuyến khích"),
    FIRST("Giải Nhất"),
    SECOND("Giải Nhì"),
    THIRD("Giải Ba"),
    FOURTH("Giải Tư"),
    FIFTH("Giải Năm"),
    SIXTH("Giải Sáu"),
    SEVENTH("Giải Bảy"),
    EIGHTH("Giải Tám");

    fun compareDigitsCount(region: LotteryRegion): Int = when (region) {
        LotteryRegion.SOUTH, LotteryRegion.CENTRAL -> when (this) {
            SPECIAL, SUB_SPECIAL, CONSOLATION -> 6
            FIRST, SECOND, THIRD, FOURTH -> 5
            FIFTH, SIXTH -> 4
            SEVENTH -> 3
            EIGHTH -> 2
        }
        LotteryRegion.NORTH -> when (this) {
            SPECIAL, FIRST, SECOND, THIRD, SUB_SPECIAL, CONSOLATION -> 5
            FOURTH, FIFTH -> 4
            SIXTH -> 3
            SEVENTH -> 2
            EIGHTH -> 0
        }
    }

    fun prizeAmount(region: LotteryRegion): Long = when (region) {
        LotteryRegion.SOUTH, LotteryRegion.CENTRAL -> when (this) {
            SPECIAL -> 2_000_000_000L
            SUB_SPECIAL -> 50_000_000L
            CONSOLATION -> 6_000_000L
            FIRST -> 30_000_000L
            SECOND -> 15_000_000L
            THIRD -> 10_000_000L
            FOURTH -> 3_000_000L
            FIFTH -> 1_000_000L
            SIXTH -> 400_000L
            SEVENTH -> 200_000L
            EIGHTH -> 100_000L
        }
        LotteryRegion.NORTH -> when (this) {
            SPECIAL -> 500_000_000L
            SUB_SPECIAL -> 25_000_000L
            CONSOLATION -> 40_000L
            FIRST -> 10_000_000L
            SECOND -> 5_000_000L
            THIRD -> 1_000_000L
            FOURTH -> 400_000L
            FIFTH -> 200_000L
            SIXTH -> 100_000L
            SEVENTH -> 40_000L
            EIGHTH -> 0L
        }
    }
}

data class LotteryStation(
    val id: String,
    val name: String,
    val fullName: String,
    val code: String,
    val region: LotteryRegion,
    val kqxsSlug: String,
    val minhNgocSlug: String,
    val drawWeekdays: List<Int>,
    val keywords: List<String>
)

enum class ResultSourceType(val displayName: String) {
    KQXS("KQXS.VN"),
    MINH_NGOC("MINHNGOC.NET.VN")
}

sealed class SourceFetchStatus {
    data object Verified : SourceFetchStatus()
    data object NoDataYet : SourceFetchStatus()
    data class DateMismatch(val expected: String, val actual: String) : SourceFetchStatus()
    data class NetworkError(val message: String) : SourceFetchStatus()

    val isVerified: Boolean get() = this is Verified

    val displayText: String
        get() = when (this) {
            is Verified -> "Đã xác minh"
            is NoDataYet -> "Chưa có dữ liệu"
            is DateMismatch -> "Lệch ngày ($actual ≠ $expected)"
            is NetworkError -> "Lỗi kết nối: $message"
        }
}

data class DrawResult(
    val stationId: String,
    val stationName: String,
    val region: LotteryRegion,
    val drawDateString: String,
    val source: ResultSourceType,
    val prizes: Map<PrizeTier, List<String>>,
    val specialSymbols: List<String> = emptyList(),
    val ticketTypeCode: String? = null,
    val fetchedAt: Date = Date(),
    val sourceUrl: String
) {
    fun numbers(tier: PrizeTier): List<String> = prizes[tier].orEmpty()
}

data class ScannedTicket(
    val id: String = UUID.randomUUID().toString(),
    val bitmap: Bitmap? = null,
    val station: LotteryStation,
    val drawDate: Date,
    val serialNumber: String,
    val ticketNumber: String,
    val denomination: Int = 10_000,
    val ocrConfidence: Double,
    val suspiciousDigitIndices: List<Int> = emptyList(),
    val isUserConfirmed: Boolean = false,
    val crossCheckNotes: List<String> = emptyList(),
    val createdAt: Date = Date()
) {
    val drawDateFormatted: String
        get() = LotteryDateHelper.formatSlash(drawDate)

    val canAutoCheck: Boolean
        get() = ticketNumber.length == station.region.expectedDigitCount &&
            ticketNumber.all { it.isDigit() } &&
            (isUserConfirmed || (ocrConfidence >= 0.85 && suspiciousDigitIndices.isEmpty()))
}

enum class TicketCheckStatus(val displayText: String) {
    WON("CHÚC MỪNG – TRÚNG GIẢI"),
    LOST("RẤT TIẾC – KHÔNG TRÚNG"),
    NO_RESULT("CHƯA CÓ KẾT QUẢ"),
    SOURCE_MISMATCH("DỮ LIỆU HAI NGUỒN KHÔNG KHỚP"),
    NEEDS_VERIFICATION("CẦN KIỂM TRA LẠI SỐ VÉ")
}

data class PrizeComparisonRow(
    val tier: PrizeTier,
    val winningNumbers: List<String>,
    val ticketNumber: String,
    val compareDigitCount: Int,
    val matchedNumbers: List<String>,
    val isWon: Boolean,
    val prizeAmount: Long,
    val note: String? = null
)

data class DualSourceVerification(
    val kqxsStatus: SourceFetchStatus,
    val minhNgocStatus: SourceFetchStatus,
    val kqxsResult: DrawResult?,
    val minhNgocResult: DrawResult?,
    val sourcesMatch: Boolean,
    val mismatchDetails: List<String>,
    val kqxsUrl: String,
    val minhNgocUrl: String,
    val verifiedAt: Date = Date()
) {
    val isFullyVerified: Boolean
        get() = kqxsStatus.isVerified && minhNgocStatus.isVerified && sourcesMatch
}

data class TicketCheckReport(
    val ticket: ScannedTicket,
    val status: TicketCheckStatus,
    val comparisonRows: List<PrizeComparisonRow>,
    val wonTiers: List<PrizeComparisonRow>,
    val totalPrizeAmount: Long,
    val ticketQuantity: Int,
    val verification: DualSourceVerification
)

data class TicketHistoryItem(
    val id: String,
    val stationId: String,
    val stationName: String,
    val regionName: String,
    val drawDateString: String,
    val ticketNumber: String,
    val serialNumber: String,
    val status: TicketCheckStatus,
    val wonPrizeSummary: String,
    val totalPrizeAmount: Long,
    val sourcesMatched: Boolean,
    val checkedAtMillis: Long
)

object LotteryDateHelper {
    private val vnTimeZone: TimeZone = TimeZone.getTimeZone("Asia/Ho_Chi_Minh")

    fun formatSlash(date: Date): String = SimpleDateFormat("dd/MM/yyyy", Locale.US).apply {
        timeZone = vnTimeZone
    }.format(date)

    fun formatDash(date: Date): String = SimpleDateFormat("dd-MM-yyyy", Locale.US).apply {
        timeZone = vnTimeZone
    }.format(date)

    fun parseSlash(text: String): Date? = SimpleDateFormat("dd/MM/yyyy", Locale.US).apply {
        timeZone = vnTimeZone
    }.parse(text)

    fun weekday(date: Date): Int = Calendar.getInstance(vnTimeZone).apply { time = date }.get(Calendar.DAY_OF_WEEK)

    fun vietnameseWeekday(date: Date): String = when (weekday(date)) {
        Calendar.SUNDAY -> "Chủ Nhật"
        Calendar.MONDAY -> "Thứ Hai"
        Calendar.TUESDAY -> "Thứ Ba"
        Calendar.WEDNESDAY -> "Thứ Tư"
        Calendar.THURSDAY -> "Thứ Năm"
        Calendar.FRIDAY -> "Thứ Sáu"
        Calendar.SATURDAY -> "Thứ Bảy"
        else -> ""
    }

    fun formatCurrency(amount: Long): String {
        return "%,d đ".format(Locale("vi", "VN"), amount).replace(',', '.')
    }
}

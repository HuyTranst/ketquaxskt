package com.huytranst.ketquaxskt

import com.huytranst.ketquaxskt.data.LotterySchedule
import com.huytranst.ketquaxskt.domain.LotteryMatcher
import com.huytranst.ketquaxskt.model.*
import com.huytranst.ketquaxskt.network.MinhNgocProvider
import com.huytranst.ketquaxskt.ocr.RecognizedLine
import com.huytranst.ketquaxskt.ocr.TicketParser
import org.junit.Assert.*
import org.junit.Test

class LotteryUnitTests {

    @Test
    fun parseKienGiangTicketDistinguishesSerialAndNumber() {
        val pass1 = listOf(
            RecognizedLine("CÔNG TY XSKT KIÊN GIANG", 40, "P1"),
            RecognizedLine("CHỦ NHẬT 27-12-2026", 30, "P1"),
            RecognizedLine("Loại vé: 12K4", 25, "P1"),
            RecognizedLine("Seri: 104922", 20, "P1"),
            RecognizedLine("554590", 110, "P1")
        )
        val ticket = TicketParser.parse(pass1, pass1)
        assertEquals("XSKG", ticket.station.code)
        assertEquals("27/12/2026", ticket.drawDateFormatted)
        assertEquals("12K4", ticket.serialNumber)
        assertEquals("554590", ticket.ticketNumber)
        assertTrue(ticket.suspiciousDigitIndices.isEmpty())
    }

    @Test
    fun parseFlagsSuspiciousDigitsWhenPassesDisagree() {
        val pass1 = listOf(
            RecognizedLine("XSKT KIÊN GIANG", 40, "P1"),
            RecognizedLine("27-12-2026", 30, "P1"),
            RecognizedLine("554590", 110, "P1")
        )
        val pass2 = listOf(
            RecognizedLine("554580", 110, "P2")
        )
        val ticket = TicketParser.parse(pass1, pass2)
        assertTrue(ticket.suspiciousDigitIndices.contains(4))
        assertTrue(ticket.crossCheckNotes.isNotEmpty())
    }

    @Test
    fun minhNgocFallbackDateDetectionPreventsWrongDate() {
        val provider = MinhNgocProvider()
        val station = LotterySchedule.stationById("mn-kien-giang")!!
        val requestedDate = LotteryDateHelper.parseSlash("31/12/2026")!!
        val html = """
            <table class="bkqtinh">
              <tr><td>Ngày: 27/12/2026</td></tr>
              <tr><td>Giải ĐB</td><td>554590</td></tr>
              <tr><td>Giải nhất</td><td>98667</td></tr>
              <tr><td>Giải nhì</td><td>59059</td></tr>
              <tr><td>Giải ba</td><td>53468 74944</td></tr>
              <tr><td>Giải tư</td><td>49967</td></tr>
              <tr><td>Giải năm</td><td>1176</td></tr>
              <tr><td>Giải sáu</td><td>1563</td></tr>
              <tr><td>Giải bảy</td><td>987</td></tr>
              <tr><td>Giải 8</td><td>88</td></tr>
            </table>
        """.trimIndent()
        val (status, result) = provider.parseHtml(html, station, requestedDate, "https://minhngoc.net.vn")
        assertTrue(status is SourceFetchStatus.DateMismatch)
        assertNull(result)
    }

    @Test
    fun dualSourceMatcherCalculatesSpecialAndSubSpecialCorrectly() {
        val matcher = LotteryMatcher()
        val station = LotterySchedule.stationById("mn-kien-giang")!!
        val date = LotteryDateHelper.parseSlash("27/12/2026")!!
        val prizes1 = mapOf(
            PrizeTier.SPECIAL to listOf("554590"),
            PrizeTier.FIRST to listOf("98667"),
            PrizeTier.SECOND to listOf("59059"),
            PrizeTier.THIRD to listOf("74944", "53468"),
            PrizeTier.FOURTH to listOf("76960"),
            PrizeTier.FIFTH to listOf("1176"),
            PrizeTier.SIXTH to listOf("7908"),
            PrizeTier.SEVENTH to listOf("987"),
            PrizeTier.EIGHTH to listOf("88")
        )
        val prizes2 = prizes1.toMutableMap().apply {
            put(PrizeTier.THIRD, listOf("53468", "74944"))
        }
        val r1 = DrawResult(station.id, station.name, LotteryRegion.SOUTH, "27/12/2026", ResultSourceType.KQXS, prizes1, sourceUrl = "https://kqxs.vn")
        val r2 = DrawResult(station.id, station.name, LotteryRegion.SOUTH, "27/12/2026", ResultSourceType.MINH_NGOC, prizes2, sourceUrl = "https://minhngoc.net.vn")

        val tSpecial = ScannedTicket(station = station, drawDate = date, serialNumber = "12K4", ticketNumber = "554590", ocrConfidence = 0.99, isUserConfirmed = true)
        val repSpecial = matcher.evaluateTicket(tSpecial, SourceFetchStatus.Verified, r1, SourceFetchStatus.Verified, r2, "https://kqxs.vn", "https://minhngoc.net.vn")
        assertEquals(TicketCheckStatus.WON, repSpecial.status)
        assertEquals(2_000_000_000L, repSpecial.totalPrizeAmount)

        val tSub = ScannedTicket(station = station, drawDate = date, serialNumber = "12K4", ticketNumber = "154590", ocrConfidence = 0.99, isUserConfirmed = true)
        val repSub = matcher.evaluateTicket(tSub, SourceFetchStatus.Verified, r1, SourceFetchStatus.Verified, r2, "https://kqxs.vn", "https://minhngoc.net.vn")
        assertEquals(TicketCheckStatus.WON, repSub.status)
        assertEquals(50_000_000L, repSub.totalPrizeAmount)
    }
}

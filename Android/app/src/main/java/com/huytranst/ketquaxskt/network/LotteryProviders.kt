package com.huytranst.ketquaxskt.network

import com.huytranst.ketquaxskt.data.LotterySchedule
import com.huytranst.ketquaxskt.model.DrawResult
import com.huytranst.ketquaxskt.model.LotteryDateHelper
import com.huytranst.ketquaxskt.model.LotteryRegion
import com.huytranst.ketquaxskt.model.LotteryStation
import com.huytranst.ketquaxskt.model.PrizeTier
import com.huytranst.ketquaxskt.model.ResultSourceType
import com.huytranst.ketquaxskt.model.SourceFetchStatus
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import java.net.HttpURLConnection
import java.net.URL
import java.util.Date

object HTMLHelper {
    private val entities = mapOf(
        "&agrave;" to "à", "&aacute;" to "á", "&acirc;" to "â", "&atilde;" to "ã",
        "&egrave;" to "è", "&eacute;" to "é", "&ecirc;" to "ê",
        "&igrave;" to "ì", "&iacute;" to "í",
        "&ograve;" to "ò", "&oacute;" to "ó", "&ocirc;" to "ô", "&otilde;" to "õ",
        "&ugrave;" to "ù", "&uacute;" to "ú", "&yacute;" to "ý",
        "&nbsp;" to " ", "&amp;" to "&", "&raquo;" to "»"
    )

    fun decode(input: String): String {
        var s = input
        for ((k, v) in entities) s = s.replace(k, v)
        return s
    }

    fun stripTags(input: String): String =
        decode(input.replace(Regex("<[^>]+>"), " ")).replace(Regex("\\s+"), " ").trim()

    fun mapTier(rawLabel: String): PrizeTier? {
        val norm = LotterySchedule.normalizeVietnamese(decode(rawLabel))
        return when {
            norm.contains("dac biet") || norm.contains("giai db") || norm == "db" -> PrizeTier.SPECIAL
            norm.contains("nhat") || norm == "g1" || norm == "giai 1" -> PrizeTier.FIRST
            norm.contains("nhi") || norm == "g2" || norm == "giai 2" -> PrizeTier.SECOND
            (norm.contains("ba") && !norm.contains("bay")) || norm == "g3" || norm == "giai 3" -> PrizeTier.THIRD
            norm.contains("tu") || norm == "g4" || norm == "giai 4" -> PrizeTier.FOURTH
            norm.contains("nam") || norm == "g5" || norm == "giai 5" -> PrizeTier.FIFTH
            norm.contains("sau") || norm == "g6" || norm == "giai 6" -> PrizeTier.SIXTH
            norm.contains("bay") || norm == "g7" || norm == "giai 7" -> PrizeTier.SEVENTH
            norm.contains("tam") || norm == "g8" || norm == "giai 8" -> PrizeTier.EIGHTH
            else -> null
        }
    }

    suspend fun fetchHtml(urlString: String): String = withContext(Dispatchers.IO) {
        val conn = (URL(urlString).openConnection() as HttpURLConnection).apply {
            connectTimeout = 15000
            readTimeout = 15000
            setRequestProperty("User-Agent", "Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 Mobile Safari/537.36")
        }
        conn.inputStream.bufferedReader(Charsets.UTF_8).use { it.readText() }
    }
}

class KQXSProvider {
    fun buildUrl(station: LotteryStation, date: Date): String {
        val d = LotteryDateHelper.formatDash(date)
        return if (station.region == LotteryRegion.NORTH) {
            "https://www.kqxs.vn/mien-bac?date=$d"
        } else {
            "https://www.kqxs.vn/${station.region.kqxsPrefix}/${station.kqxsSlug}?date=$d"
        }
    }

    suspend fun fetchResult(station: LotteryStation, date: Date): Pair<SourceFetchStatus, DrawResult?> {
        val url = buildUrl(station, date)
        return try {
            val html = HTMLHelper.fetchHtml(url)
            parseHtml(html, station, date, url)
        } catch (e: Exception) {
            SourceFetchStatus.NetworkError(e.localizedMessage ?: "HTTP Error") to null
        }
    }

    fun parseHtml(html: String, station: LotteryStation, expectedDate: Date, url: String): Pair<SourceFetchStatus, DrawResult?> {
        val expectedStr = LotteryDateHelper.formatSlash(expectedDate)
        val title = HTMLHelper.decode(Regex("<title>(.*?)</title>", setOf(RegexOption.IGNORE_CASE, RegexOption.DOT_MATCHES_ALL)).find(html)?.groupValues?.get(1) ?: "")
        val dateInTitle = Regex("(\\d{2}/\\d{2}/\\d{4})").find(title)?.groupValues?.get(1)
        if (dateInTitle != null && dateInTitle != expectedStr) {
            return SourceFetchStatus.DateMismatch(expectedStr, dateInTitle) to null
        }

        val table = Regex("<table[^>]*>.*?</table>", setOf(RegexOption.IGNORE_CASE, RegexOption.DOT_MATCHES_ALL))
            .findAll(html)
            .map { HTMLHelper.decode(it.value) }
            .firstOrNull { it.contains("Đặc biệt", ignoreCase = true) && it.contains("Giải nhất", ignoreCase = true) }
            ?: return SourceFetchStatus.NoDataYet to null

        val prizes = mutableMapOf<PrizeTier, MutableList<String>>()
        var activeTier: PrizeTier? = null
        val rows = Regex("<tr[^>]*>.*?</tr>", setOf(RegexOption.IGNORE_CASE, RegexOption.DOT_MATCHES_ALL)).findAll(table)
        for (row in rows) {
            val cells = Regex("<t[dh][^>]*>.*?</t[dh]>", setOf(RegexOption.IGNORE_CASE, RegexOption.DOT_MATCHES_ALL))
                .findAll(row.value)
                .map { HTMLHelper.stripTags(it.value) }
                .filter { it.isNotEmpty() }
                .toList()
            if (cells.isEmpty()) continue
            if (cells.first().contains("Mã ĐB", ignoreCase = true)) continue

            val tier = HTMLHelper.mapTier(cells.first())
            if (tier != null) {
                activeTier = tier
                val nums = Regex("\\b\\d{2,6}\\b").findAll(cells.drop(1).joinToString(" ")).map { it.value }.toList()
                if (nums.isNotEmpty()) prizes.getOrPut(tier) { mutableListOf() }.addAll(nums)
            } else if (activeTier != null) {
                val nums = Regex("\\b\\d{2,6}\\b").findAll(cells.joinToString(" ")).map { it.value }.toList()
                if (nums.isNotEmpty()) prizes.getOrPut(activeTier) { mutableListOf() }.addAll(nums)
            }
        }

        if (prizes[PrizeTier.SPECIAL].isNullOrEmpty() || prizes.size < 7) {
            return SourceFetchStatus.NoDataYet to null
        }

        return SourceFetchStatus.Verified to DrawResult(
            stationId = station.id,
            stationName = station.name,
            region = station.region,
            drawDateString = expectedStr,
            source = ResultSourceType.KQXS,
            prizes = prizes,
            sourceUrl = url
        )
    }
}

class MinhNgocProvider {
    fun buildUrl(station: LotteryStation, date: Date): String {
        val d = LotteryDateHelper.formatDash(date)
        return if (station.region == LotteryRegion.NORTH) {
            "https://www.minhngoc.net.vn/ket-qua-xo-so/mien-bac/$d.html"
        } else {
            "https://www.minhngoc.net.vn/ket-qua-xo-so/${station.region.minhNgocPrefix}/${station.minhNgocSlug}/$d.html"
        }
    }

    suspend fun fetchResult(station: LotteryStation, date: Date): Pair<SourceFetchStatus, DrawResult?> {
        val url = buildUrl(station, date)
        return try {
            val html = HTMLHelper.fetchHtml(url)
            parseHtml(html, station, date, url)
        } catch (e: Exception) {
            SourceFetchStatus.NetworkError(e.localizedMessage ?: "HTTP Error") to null
        }
    }

    fun parseHtml(html: String, station: LotteryStation, expectedDate: Date, url: String): Pair<SourceFetchStatus, DrawResult?> {
        val expectedStr = LotteryDateHelper.formatSlash(expectedDate)
        val tableClass = if (station.region == LotteryRegion.NORTH) "bkqmienbac" else "bkqtinh"
        val rawTable = Regex("<table[^>]*class=\"[^\"]*$tableClass[^\"]*\"[^>]*>.*?</table>", setOf(RegexOption.IGNORE_CASE, RegexOption.DOT_MATCHES_ALL))
            .find(html)?.value ?: return SourceFetchStatus.NoDataYet to null
        val cleanTable = HTMLHelper.decode(rawTable)

        val actualDate = Regex("(\\d{2}/\\d{2}/\\d{4})").find(cleanTable)?.groupValues?.get(1)
        if (actualDate != null && actualDate != expectedStr) {
            return SourceFetchStatus.DateMismatch(expectedStr, actualDate) to null
        }

        val prizes = mutableMapOf<PrizeTier, MutableList<String>>()
        val rows = Regex("<tr[^>]*>.*?</tr>", setOf(RegexOption.IGNORE_CASE, RegexOption.DOT_MATCHES_ALL)).findAll(cleanTable)
        for (row in rows) {
            val cells = Regex("<t[dh][^>]*>.*?</t[dh]>", setOf(RegexOption.IGNORE_CASE, RegexOption.DOT_MATCHES_ALL))
                .findAll(row.value)
                .map { HTMLHelper.stripTags(it.value) }
                .filter { it.isNotEmpty() }
                .toList()
            if (cells.size < 2) continue
            val tier = HTMLHelper.mapTier(cells.first()) ?: continue
            val nums = Regex("\\b\\d{2,6}\\b").findAll(cells.drop(1).joinToString(" ")).map { it.value }.toList()
            if (nums.isNotEmpty()) prizes.getOrPut(tier) { mutableListOf() }.addAll(nums)
        }

        if (prizes[PrizeTier.SPECIAL].isNullOrEmpty() || prizes.size < 7) {
            return SourceFetchStatus.NoDataYet to null
        }

        return SourceFetchStatus.Verified to DrawResult(
            stationId = station.id,
            stationName = station.name,
            region = station.region,
            drawDateString = expectedStr,
            source = ResultSourceType.MINH_NGOC,
            prizes = prizes,
            sourceUrl = url
        )
    }
}

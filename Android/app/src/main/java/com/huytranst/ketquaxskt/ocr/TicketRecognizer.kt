package com.huytranst.ketquaxskt.ocr

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.ColorMatrix
import android.graphics.ColorMatrixColorFilter
import android.graphics.Paint
import android.graphics.Rect
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import com.huytranst.ketquaxskt.data.LotterySchedule
import com.huytranst.ketquaxskt.model.LotteryDateHelper
import com.huytranst.ketquaxskt.model.ScannedTicket
import kotlinx.coroutines.tasks.await
import java.util.Calendar
import java.util.Date
import java.util.TimeZone

data class RecognizedLine(
    val text: String,
    val height: Int,
    val passName: String
)

object TicketImageEnhancer {
    fun enhanceContrast(src: Bitmap): Bitmap {
        val out = Bitmap.createBitmap(src.width, src.height, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(out)
        val cm = ColorMatrix().apply {
            setSaturation(0f)
            val contrast = 1.6f
            val translate = (-0.5f * contrast + 0.5f) * 255f
            postConcat(
                ColorMatrix(
                    floatArrayOf(
                        contrast, 0f, 0f, 0f, translate,
                        0f, contrast, 0f, 0f, translate,
                        0f, 0f, contrast, 0f, translate,
                        0f, 0f, 0f, 1f, 0f
                    )
                )
            )
        }
        val paint = Paint().apply { colorFilter = ColorMatrixColorFilter(cm) }
        canvas.drawBitmap(src, 0f, 0f, paint)
        return out
    }
}

class TicketRecognizer {
    private val recognizer = TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)

    suspend fun recognizeAndParse(bitmap: Bitmap): ScannedTicket {
        val pass1 = runMLKit(bitmap, "MLKit-Original")
        val enhanced = TicketImageEnhancer.enhanceContrast(bitmap)
        val pass2 = runMLKit(enhanced, "MLKit-Enhanced")
        return TicketParser.parse(pass1, pass2, bitmap)
    }

    private suspend fun runMLKit(bitmap: Bitmap, passName: String): List<RecognizedLine> {
        return try {
            val image = InputImage.fromBitmap(bitmap, 0)
            val visionText = recognizer.process(image).await()
            visionText.textBlocks.flatMap { block ->
                block.lines.map { line ->
                    val box: Rect? = line.boundingBox
                    RecognizedLine(
                        text = line.text.trim(),
                        height = box?.height() ?: 20,
                        passName = passName
                    )
                }
            }
        } catch (_: Exception) {
            emptyList()
        }
    }
}

object TicketParser {
    fun parse(pass1: List<RecognizedLine>, pass2: List<RecognizedLine>, bitmap: Bitmap? = null): ScannedTicket {
        val allLines = pass1 + pass2
        val combined = allLines.joinToString("\n") { it.text }

        val drawDate = extractDate(combined)
        val stationMatch = LotterySchedule.findBestStation(combined, drawDate)
        val station = stationMatch?.first ?: LotterySchedule.southStations.first { it.code == "XSKG" }
        val stationConf = stationMatch?.second ?: 0.35

        val serial = extractSerial(combined)
        val expectedLen = station.region.expectedDigitCount

        val best1 = findBestNumber(pass1, expectedLen, serial)
        val best2 = findBestNumber(pass2, expectedLen, serial)
        val primaryDigits = best1 ?: best2 ?: ""

        val suspicious = mutableListOf<Int>()
        val notes = mutableListOf<String>()
        if (best1 != null && best2 != null && best1.length == best2.length) {
            for (i in best1.indices) {
                if (best1[i] != best2[i]) suspicious.add(i)
            }
            if (suspicious.isNotEmpty()) {
                notes.add("Hai luồng OCR đọc khác nhau ở vị trí thứ ${suspicious.map { it + 1 }.joinToString(", ")}. Vui lòng kiểm tra lại.")
            }
        }
        if (primaryDigits.isEmpty()) {
            notes.add("Không nhận dạng được dãy số dự thưởng $expectedLen chữ số.")
        }
        if (stationMatch == null) {
            notes.add("Không nhận dạng rõ tên đài, vui lòng chọn đài thủ công.")
        } else if (drawDate != null && !LotterySchedule.isValidDrawDate(drawDate, station)) {
            notes.add("Cảnh báo: Đài ${station.name} thường không mở thưởng vào ${LotteryDateHelper.vietnameseWeekday(drawDate)}.")
        }

        val numConf = when {
            primaryDigits.length != expectedLen -> 0.2
            suspicious.isNotEmpty() -> 0.65
            best1 != null && best2 != null -> 0.96
            else -> 0.85
        }
        val dateConf = if (drawDate != null) 0.95 else 0.25
        val totalConf = minOf(1.0, numConf * 0.55 + stationConf * 0.25 + dateConf * 0.20)

        return ScannedTicket(
            bitmap = bitmap,
            station = station,
            drawDate = drawDate ?: Date(),
            serialNumber = serial,
            ticketNumber = primaryDigits,
            denomination = extractDenomination(combined),
            ocrConfidence = totalConf,
            suspiciousDigitIndices = suspicious,
            crossCheckNotes = notes
        )
    }

    fun extractDate(text: String): Date? {
        val regex = Regex("""\b(0?[1-9]|[12]\d|3[01])[-/](0?[1-9]|1[0-2])[-/](20\d{2})\b""")
        val m = regex.find(text) ?: return null
        val d = m.groupValues[1].toIntOrNull() ?: return null
        val mo = m.groupValues[2].toIntOrNull() ?: return null
        val y = m.groupValues[3].toIntOrNull() ?: return null
        return Calendar.getInstance(TimeZone.getTimeZone("Asia/Ho_Chi_Minh")).apply {
            set(y, mo - 1, d, 12, 0, 0)
            set(Calendar.MILLISECOND, 0)
        }.time
    }

    fun extractSerial(text: String): String {
        val regex = Regex("""\b(\d{1,2}[A-Z]\d{1,2})\b""", RegexOption.IGNORE_CASE)
        return regex.find(text)?.groupValues?.get(1)?.uppercase() ?: "Không rõ"
    }

    fun extractDenomination(text: String): Int {
        val compact = text.replace(".", "").replace(",", "")
        return when {
            compact.contains("50000") -> 50_000
            compact.contains("20000") -> 20_000
            else -> 10_000
        }
    }

    private fun findBestNumber(lines: List<RecognizedLine>, expectedLen: Int, serial: String): String? {
        val regex = Regex("""\b\d{$expectedLen}\b""")
        var best: Pair<String, Double>? = null
        for (line in lines) {
            val norm = LotterySchedule.normalizeVietnamese(line.text)
            if (line.text.contains("/") || line.text.contains("-") ||
                norm.contains("seri") || norm.contains("ngay") || norm.contains("10000")
            ) continue
            val compact = line.text.replace(" ", "")
            for (m in regex.findAll(compact)) {
                val digits = m.value
                if (digits == serial) continue
                val score = line.height.toDouble() + if (compact == digits) 50.0 else 0.0
                if (best == null || score > best.second) {
                    best = digits to score
                }
            }
        }
        return best?.first
    }
}

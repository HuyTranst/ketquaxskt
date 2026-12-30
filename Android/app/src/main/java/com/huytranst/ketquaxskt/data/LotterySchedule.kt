package com.huytranst.ketquaxskt.data

import com.huytranst.ketquaxskt.model.LotteryDateHelper
import com.huytranst.ketquaxskt.model.LotteryRegion
import com.huytranst.ketquaxskt.model.LotteryStation
import java.text.Normalizer
import java.util.Calendar
import java.util.Date

object LotterySchedule {
    val southStations = listOf(
        LotteryStation("mn-hcm", "TP.HCM", "Công ty XSKT TP. Hồ Chí Minh", "XSHCM", LotteryRegion.SOUTH, "xo-so-ho-chi-minh", "tp-hcm", listOf(Calendar.MONDAY, Calendar.SATURDAY), listOf("tp.hcm", "tphcm", "ho chi minh", "sai gon", "xshcm")),
        LotteryStation("mn-dong-thap", "Đồng Tháp", "Công ty XSKT Đồng Tháp", "XSDT", LotteryRegion.SOUTH, "xo-so-dong-thap", "dong-thap", listOf(Calendar.MONDAY), listOf("dong thap", "xsdt", "cao lanh")),
        LotteryStation("mn-ca-mau", "Cà Mau", "Công ty XSKT Cà Mau", "XSCM", LotteryRegion.SOUTH, "xo-so-ca-mau", "ca-mau", listOf(Calendar.MONDAY), listOf("ca mau", "xscm")),
        LotteryStation("mn-ben-tre", "Bến Tre", "Công ty XSKT Bến Tre", "XSBT", LotteryRegion.SOUTH, "xo-so-ben-tre", "ben-tre", listOf(Calendar.TUESDAY), listOf("ben tre", "xsbt")),
        LotteryStation("mn-vung-tau", "Vũng Tàu", "Công ty XSKT Bà Rịa - Vũng Tàu", "XSVT", LotteryRegion.SOUTH, "xo-so-vung-tau", "vung-tau", listOf(Calendar.TUESDAY), listOf("vung tau", "ba ria", "xsvt")),
        LotteryStation("mn-bac-lieu", "Bạc Liêu", "Công ty XSKT Bạc Liêu", "XSBL", LotteryRegion.SOUTH, "xo-so-bac-lieu", "bac-lieu", listOf(Calendar.TUESDAY), listOf("bac lieu", "xsbl")),
        LotteryStation("mn-dong-nai", "Đồng Nai", "Công ty XSKT Đồng Nai", "XSDN", LotteryRegion.SOUTH, "xo-so-dong-nai", "dong-nai", listOf(Calendar.WEDNESDAY), listOf("dong nai", "xsdn")),
        LotteryStation("mn-can-tho", "Cần Thơ", "Công ty XSKT Cần Thơ", "XSCT", LotteryRegion.SOUTH, "xo-so-can-tho", "can-tho", listOf(Calendar.WEDNESDAY), listOf("can tho", "xsct")),
        LotteryStation("mn-soc-trang", "Sóc Trăng", "Công ty XSKT Sóc Trăng", "XSST", LotteryRegion.SOUTH, "xo-so-soc-trang", "soc-trang", listOf(Calendar.WEDNESDAY), listOf("soc trang", "xsst")),
        LotteryStation("mn-tay-ninh", "Tây Ninh", "Công ty XSKT Tây Ninh", "XSTN", LotteryRegion.SOUTH, "xo-so-tay-ninh", "tay-ninh", listOf(Calendar.THURSDAY), listOf("tay ninh", "xstn")),
        LotteryStation("mn-an-giang", "An Giang", "Công ty XSKT An Giang", "XSAG", LotteryRegion.SOUTH, "xo-so-an-giang", "an-giang", listOf(Calendar.THURSDAY), listOf("an giang", "xsag")),
        LotteryStation("mn-binh-thuan", "Bình Thuận", "Công ty XSKT Bình Thuận", "XSBTH", LotteryRegion.SOUTH, "xo-so-binh-thuan", "binh-thuan", listOf(Calendar.THURSDAY), listOf("binh thuan", "xsbth")),
        LotteryStation("mn-vinh-long", "Vĩnh Long", "Công ty XSKT Vĩnh Long", "XSVL", LotteryRegion.SOUTH, "xo-so-vinh-long", "vinh-long", listOf(Calendar.FRIDAY), listOf("vinh long", "xsvl")),
        LotteryStation("mn-binh-duong", "Bình Dương", "Công ty XSKT Bình Dương", "XSBD", LotteryRegion.SOUTH, "xo-so-binh-duong", "binh-duong", listOf(Calendar.FRIDAY), listOf("binh duong", "xsbd")),
        LotteryStation("mn-tra-vinh", "Trà Vinh", "Công ty XSKT Trà Vinh", "XSTV", LotteryRegion.SOUTH, "xo-so-tra-vinh", "tra-vinh", listOf(Calendar.FRIDAY), listOf("tra vinh", "xstv")),
        LotteryStation("mn-long-an", "Long An", "Công ty XSKT Long An", "XSLA", LotteryRegion.SOUTH, "xo-so-long-an", "long-an", listOf(Calendar.SATURDAY), listOf("long an", "xsla")),
        LotteryStation("mn-binh-phuoc", "Bình Phước", "Công ty XSKT Bình Phước", "XSBP", LotteryRegion.SOUTH, "xo-so-binh-phuoc", "binh-phuoc", listOf(Calendar.SATURDAY), listOf("binh phuoc", "xsbp")),
        LotteryStation("mn-hau-giang", "Hậu Giang", "Công ty XSKT Hậu Giang", "XSHG", LotteryRegion.SOUTH, "xo-so-hau-giang", "hau-giang", listOf(Calendar.SATURDAY), listOf("hau giang", "xshg")),
        LotteryStation("mn-tien-giang", "Tiền Giang", "Công ty XSKT Tiền Giang", "XSTG", LotteryRegion.SOUTH, "xo-so-tien-giang", "tien-giang", listOf(Calendar.SUNDAY), listOf("tien giang", "xstg")),
        LotteryStation("mn-kien-giang", "Kiên Giang", "Công ty XSKT Kiên Giang", "XSKG", LotteryRegion.SOUTH, "xo-so-kien-giang", "kien-giang", listOf(Calendar.SUNDAY), listOf("kien giang", "xskg", "rach gia")),
        LotteryStation("mn-da-lat", "Đà Lạt", "Công ty XSKT Lâm Đồng (Đà Lạt)", "XSDL", LotteryRegion.SOUTH, "xo-so-da-lat", "da-lat", listOf(Calendar.SUNDAY), listOf("da lat", "lam dong", "xsdl"))
    )

    val centralStations = listOf(
        LotteryStation("mt-hue", "Thừa Thiên Huế", "Công ty XSKT Thừa Thiên Huế", "XSTTH", LotteryRegion.CENTRAL, "xo-so-thua-thien-hue", "thua-thien-hue", listOf(Calendar.MONDAY, Calendar.SUNDAY), listOf("thua thien hue", "xstth", "hue")),
        LotteryStation("mt-phu-yen", "Phú Yên", "Công ty XSKT Phú Yên", "XSPY", LotteryRegion.CENTRAL, "xo-so-phu-yen", "phu-yen", listOf(Calendar.MONDAY), listOf("phu yen", "xspy")),
        LotteryStation("mt-dak-lak", "Đắk Lắk", "Công ty XSKT Đắk Lắk", "XSDLK", LotteryRegion.CENTRAL, "xo-so-dak-lak", "dak-lak", listOf(Calendar.TUESDAY), listOf("dak lak", "dac lac", "xsdlk")),
        LotteryStation("mt-quang-nam", "Quảng Nam", "Công ty XSKT Quảng Nam", "XSQNM", LotteryRegion.CENTRAL, "xo-so-quang-nam", "quang-nam", listOf(Calendar.TUESDAY), listOf("quang nam", "xsqnm")),
        LotteryStation("mt-da-nang", "Đà Nẵng", "Công ty XSKT Đà Nẵng", "XSDNG", LotteryRegion.CENTRAL, "xo-so-da-nang", "da-nang", listOf(Calendar.WEDNESDAY, Calendar.SATURDAY), listOf("da nang", "xsdng")),
        LotteryStation("mt-khanh-hoa", "Khánh Hòa", "Công ty XSKT Khánh Hòa", "XSKH", LotteryRegion.CENTRAL, "xo-so-khanh-hoa", "khanh-hoa", listOf(Calendar.WEDNESDAY, Calendar.SUNDAY), listOf("khanh hoa", "xskh", "nha trang")),
        LotteryStation("mt-binh-dinh", "Bình Định", "Công ty XSKT Bình Định", "XSBDI", LotteryRegion.CENTRAL, "xo-so-binh-dinh", "binh-dinh", listOf(Calendar.THURSDAY), listOf("binh dinh", "xsbdi")),
        LotteryStation("mt-quang-tri", "Quảng Trị", "Công ty XSKT Quảng Trị", "XSQT", LotteryRegion.CENTRAL, "xo-so-quang-tri", "quang-tri", listOf(Calendar.THURSDAY), listOf("quang tri", "xsqt")),
        LotteryStation("mt-quang-binh", "Quảng Bình", "Công ty XSKT Quảng Bình", "XSQB", LotteryRegion.CENTRAL, "xo-so-quang-binh", "quang-binh", listOf(Calendar.THURSDAY), listOf("quang binh", "xsqb")),
        LotteryStation("mt-gia-lai", "Gia Lai", "Công ty XSKT Gia Lai", "XSGL", LotteryRegion.CENTRAL, "xo-so-gia-lai", "gia-lai", listOf(Calendar.FRIDAY), listOf("gia lai", "xsgl")),
        LotteryStation("mt-ninh-thuan", "Ninh Thuận", "Công ty XSKT Ninh Thuận", "XSNT", LotteryRegion.CENTRAL, "xo-so-ninh-thuan", "ninh-thuan", listOf(Calendar.FRIDAY), listOf("ninh thuan", "xsnt")),
        LotteryStation("mt-quang-ngai", "Quảng Ngãi", "Công ty XSKT Quảng Ngãi", "XSQNG", LotteryRegion.CENTRAL, "xo-so-quang-ngai", "quang-ngai", listOf(Calendar.SATURDAY), listOf("quang ngai", "xsqng")),
        LotteryStation("mt-dak-nong", "Đắk Nông", "Công ty XSKT Đắk Nông", "XSDNO", LotteryRegion.CENTRAL, "xo-so-dak-nong", "dak-nong", listOf(Calendar.SATURDAY), listOf("dak nong", "dac nong", "xsdno")),
        LotteryStation("mt-kon-tum", "Kon Tum", "Công ty XSKT Kon Tum", "XSKT", LotteryRegion.CENTRAL, "xo-so-kon-tum", "kon-tum", listOf(Calendar.SUNDAY), listOf("kon tum", "kontum", "xskt"))
    )

    val northStations = listOf(
        LotteryStation("mb-ha-noi", "Miền Bắc (Hà Nội)", "Xổ số Kiến thiết Thủ Đô (Miền Bắc)", "XSMB", LotteryRegion.NORTH, "mien-bac", "mien-bac", (1..7).toList(), listOf("mien bac", "thu do", "ha noi", "xsmb", "hai phong", "quang ninh", "bac ninh", "nam dinh", "thai binh"))
    )

    val allStations: List<LotteryStation> = southStations + centralStations + northStations

    fun stationsForDate(date: Date): List<LotteryStation> {
        val wd = LotteryDateHelper.weekday(date)
        return allStations.filter { it.drawWeekdays.contains(wd) }
    }

    fun isValidDrawDate(date: Date, station: LotteryStation): Boolean {
        return station.drawWeekdays.contains(LotteryDateHelper.weekday(date))
    }

    fun stationById(id: String): LotteryStation? = allStations.firstOrNull { it.id == id }

    fun normalizeVietnamese(input: String): String {
        val replaced = input.lowercase().replace('đ', 'd')
        val decomposed = Normalizer.normalize(replaced, Normalizer.Form.NFD)
        val noDiacritics = decomposed.replace(Regex("\\p{InCombiningDiacriticalMarks}+"), "")
        return noDiacritics.replace(Regex("[^a-z0-9\\s.]"), " ").replace(Regex("\\s+"), " ").trim()
    }

    fun findBestStation(ocrText: String, drawDate: Date? = null): Pair<LotteryStation, Double>? {
        val norm = normalizeVietnamese(ocrText)
        if (norm.isEmpty()) return null
        val wd = drawDate?.let { LotteryDateHelper.weekday(it) }
        var best: Pair<LotteryStation, Double>? = null
        for (st in allStations) {
            var score = 0.0
            for (kw in st.keywords) {
                if (norm.contains(kw)) {
                    score = maxOf(score, minOf(0.95, 0.55 + kw.length * 0.04))
                }
            }
            if (score > 0) {
                if (wd != null && st.drawWeekdays.contains(wd)) {
                    score = minOf(1.0, score + 0.15)
                }
                if (best == null || score > best.second) {
                    best = st to score
                }
            }
        }
        return best
    }
}

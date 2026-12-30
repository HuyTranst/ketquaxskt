package com.huytranst.ketquaxskt.data

import android.content.Context
import com.huytranst.ketquaxskt.model.TicketCheckReport
import com.huytranst.ketquaxskt.model.TicketCheckStatus
import com.huytranst.ketquaxskt.model.TicketHistoryItem
import org.json.JSONArray
import org.json.JSONObject
import java.io.File

class TicketHistoryRepository(context: Context) {
    private val file = File(context.filesDir, "ketquaxskt_history.json")

    fun loadAll(): List<TicketHistoryItem> {
        if (!file.exists()) return emptyList()
        return try {
            val arr = JSONArray(file.readText())
            (0 until arr.length()).map { idx ->
                val o = arr.getJSONObject(idx)
                TicketHistoryItem(
                    id = o.getString("id"),
                    stationId = o.getString("stationId"),
                    stationName = o.getString("stationName"),
                    regionName = o.getString("regionName"),
                    drawDateString = o.getString("drawDateString"),
                    ticketNumber = o.getString("ticketNumber"),
                    serialNumber = o.optString("serialNumber", "Không rõ"),
                    status = TicketCheckStatus.valueOf(o.getString("status")),
                    wonPrizeSummary = o.getString("wonPrizeSummary"),
                    totalPrizeAmount = o.getLong("totalPrizeAmount"),
                    sourcesMatched = o.getBoolean("sourcesMatched"),
                    checkedAtMillis = o.getLong("checkedAtMillis")
                )
            }.sortedByDescending { it.checkedAtMillis }
        } catch (_: Exception) {
            emptyList()
        }
    }

    fun save(report: TicketCheckReport): List<TicketHistoryItem> {
        val current = loadAll().toMutableList()
        val wonSummary = if (report.wonTiers.isEmpty()) "Không trúng" else report.wonTiers.joinToString(", ") { it.tier.displayName }
        val newItem = TicketHistoryItem(
            id = report.ticket.id,
            stationId = report.ticket.station.id,
            stationName = report.ticket.station.name,
            regionName = report.ticket.station.region.displayName,
            drawDateString = report.ticket.drawDateFormatted,
            ticketNumber = report.ticket.ticketNumber,
            serialNumber = report.ticket.serialNumber,
            status = report.status,
            wonPrizeSummary = wonSummary,
            totalPrizeAmount = report.totalPrizeAmount,
            sourcesMatched = report.verification.sourcesMatch,
            checkedAtMillis = System.currentTimeMillis()
        )
        current.removeAll { it.id == newItem.id }
        current.add(0, newItem)
        persist(current)
        return current
    }

    fun delete(id: String): List<TicketHistoryItem> {
        val updated = loadAll().filterNot { it.id == id }
        persist(updated)
        return updated
    }

    private fun persist(items: List<TicketHistoryItem>) {
        val arr = JSONArray()
        for (item in items) {
            arr.put(JSONObject().apply {
                put("id", item.id)
                put("stationId", item.stationId)
                put("stationName", item.stationName)
                put("regionName", item.regionName)
                put("drawDateString", item.drawDateString)
                put("ticketNumber", item.ticketNumber)
                put("serialNumber", item.serialNumber)
                put("status", item.status.name)
                put("wonPrizeSummary", item.wonPrizeSummary)
                put("totalPrizeAmount", item.totalPrizeAmount)
                put("sourcesMatched", item.sourcesMatched)
                put("checkedAtMillis", item.checkedAtMillis)
            })
        }
        file.writeText(arr.toString())
    }
}

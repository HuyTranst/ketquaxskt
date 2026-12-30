package com.huytranst.ketquaxskt

import android.graphics.Bitmap
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.huytranst.ketquaxskt.data.LotterySchedule
import com.huytranst.ketquaxskt.data.TicketHistoryRepository
import com.huytranst.ketquaxskt.domain.LotteryMatcher
import com.huytranst.ketquaxskt.model.*
import com.huytranst.ketquaxskt.ocr.TicketRecognizer
import com.huytranst.ketquaxskt.ui.*
import kotlinx.coroutines.launch
import java.util.Date

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val historyRepo = TicketHistoryRepository(applicationContext)
        setContent {
            MaterialTheme(colorScheme = lightColorScheme(primary = LotteryRed)) {
                MainAppScreen(historyRepo = historyRepo)
            }
        }
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun MainAppScreen(historyRepo: TicketHistoryRepository) {
    val scope = rememberCoroutineScope()
    val recognizer = remember { TicketRecognizer() }
    val matcher = remember { LotteryMatcher() }

    var selectedTab by remember { mutableIntStateOf(0) } // 0: Home, 1: History, 3: Stats, 4: News
    var showScanner by remember { mutableStateOf(false) }
    var isProcessingOCR by remember { mutableStateOf(false) }
    var isChecking by remember { mutableStateOf(false) }
    var pendingTicket by remember { mutableStateOf<ScannedTicket?>(null) }
    var activeReport by remember { mutableStateOf<TicketCheckReport?>(null) }
    var historyList by remember { mutableStateOf(historyRepo.loadAll()) }

    if (activeReport != null) {
        ResultDetailModal(report = activeReport!!, onClose = { activeReport = null })
        return
    }

    if (showScanner) {
        ScannerModal(
            pendingTicket = pendingTicket,
            isProcessingOCR = isProcessingOCR,
            isChecking = isChecking,
            onImageCaptured = { bmp: Bitmap ->
                scope.launch {
                    isProcessingOCR = true
                    pendingTicket = recognizer.recognizeAndParse(bmp)
                    isProcessingOCR = false
                }
            },
            onConfirmCheck = { confirmed, qty ->
                scope.launch {
                    isChecking = true
                    val rep = matcher.checkTicket(confirmed, qty)
                    historyList = historyRepo.save(rep)
                    isChecking = false
                    showScanner = false
                    pendingTicket = null
                    activeReport = rep
                }
            },
            onResetScan = { pendingTicket = null },
            onClose = { showScanner = false; pendingTicket = null }
        )
        return
    }

    Scaffold(
        topBar = {
            TopAppBar(
                title = {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Icon(Icons.Default.ConfirmationNumber, contentDescription = null, tint = LotteryRed)
                        Spacer(Modifier.width(8.dp))
                        Text("KETQUAXSKT PRO", fontWeight = FontWeight.ExtraBold, color = LotteryRed, fontSize = 18.sp)
                    }
                },
                actions = {
                    IconButton(onClick = { selectedTab = 4 }) { Icon(Icons.Default.Notifications, contentDescription = "Thông báo") }
                    IconButton(onClick = { selectedTab = 3 }) { Icon(Icons.Default.Settings, contentDescription = "Cài đặt") }
                }
            )
        },
        bottomBar = {
            Box(Modifier.fillMaxWidth()) {
                NavigationBar(containerColor = Color.White) {
                    NavigationBarItem(selected = selectedTab == 0, onClick = { selectedTab = 0 }, icon = { Icon(Icons.Default.Home, null) }, label = { Text("Trang chủ", fontSize = 10.sp) })
                    NavigationBarItem(selected = selectedTab == 1, onClick = { selectedTab = 1 }, icon = { Icon(Icons.Default.History, null) }, label = { Text("Lịch sử", fontSize = 10.sp) })
                    Spacer(Modifier.weight(1f))
                    NavigationBarItem(selected = selectedTab == 3, onClick = { selectedTab = 3 }, icon = { Icon(Icons.Default.BarChart, null) }, label = { Text("Thống kê", fontSize = 10.sp) })
                    NavigationBarItem(selected = selectedTab == 4, onClick = { selectedTab = 4 }, icon = { Icon(Icons.Default.Newspaper, null) }, label = { Text("Tin tức", fontSize = 10.sp) })
                }
                FloatingActionButton(
                    onClick = { pendingTicket = null; showScanner = true },
                    shape = CircleShape,
                    containerColor = LotteryRed,
                    contentColor = Color.White,
                    modifier = Modifier.align(Alignment.TopCenter).offset(y = (-16).dp).size(62.dp).shadow(8.dp, CircleShape)
                ) {
                    Icon(Icons.Default.QrCodeScanner, contentDescription = "Quét vé", modifier = Modifier.size(28.dp))
                }
            }
        }
    ) { padding ->
        Box(modifier = Modifier.fillMaxSize().padding(padding).background(Color(0xFFF5F5F7))) {
            when (selectedTab) {
                0 -> HomeTab(historyList, onOpenScan = { pendingTicket = null; showScanner = true })
                1 -> HistoryTab(historyList, onDelete = { id -> historyList = historyRepo.delete(id) })
                3 -> StatsTab(historyList)
                else -> NewsTab()
            }
        }
    }
}

@Composable
private fun HomeTab(history: List<TicketHistoryItem>, onOpenScan: () -> Unit) {
    val todayStations = remember { LotterySchedule.stationsForDate(Date()) }
    LazyColumn(contentPadding = PaddingValues(16.dp), verticalArrangement = Arrangement.spacedBy(14.dp)) {
        item {
            Text("Xin chào! ${LotteryDateHelper.vietnameseWeekday(Date())}, ${LotteryDateHelper.formatSlash(Date())}", fontWeight = FontWeight.Bold, fontSize = 16.sp)
        }
        item {
            Card(colors = CardDefaults.cardColors(containerColor = LotteryRed), shape = RoundedCornerShape(18.dp)) {
                Column(Modifier.padding(18.dp)) {
                    Text("Dò vé số AI siêu chuẩn", color = Color.White, fontWeight = FontWeight.Bold, fontSize = 18.sp)
                    Text("Đối chiếu độc lập KQXS.VN & Minh Ngọc", color = Color.White.copy(alpha = 0.9f), fontSize = 12.sp)
                    Spacer(Modifier.height(14.dp))
                    Button(onClick = onOpenScan, colors = ButtonDefaults.buttonColors(containerColor = Color.White, contentColor = LotteryRed), modifier = Modifier.fillMaxWidth()) {
                        Icon(Icons.Default.CameraAlt, null)
                        Spacer(Modifier.width(8.dp))
                        Text("Quét vé ngay (Camera / Thư viện)", fontWeight = FontWeight.Bold)
                    }
                }
            }
        }
        item {
            Card(Modifier.fillMaxWidth()) {
                Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
                    Text("Lịch mở thưởng hôm nay", fontWeight = FontWeight.Bold)
                    LotteryRegion.entries.forEach { region ->
                        val list = todayStations.filter { it.region == region }
                        if (list.isNotEmpty()) {
                            Text("${region.displayName} (${region.drawHour}): ${list.joinToString(" • ") { it.name }}", fontSize = 13.sp)
                        }
                    }
                }
            }
        }
        item {
            val won = history.count { it.status == TicketCheckStatus.WON }
            val prize = history.filter { it.status == TicketCheckStatus.WON && it.sourcesMatched }.sumOf { it.totalPrizeAmount }
            Card(Modifier.fillMaxWidth()) {
                Row(Modifier.padding(16.dp).fillMaxWidth(), horizontalArrangement = Arrangement.SpaceAround) {
                    Column(horizontalAlignment = Alignment.CenterHorizontally) {
                        Text("${history.size}", fontWeight = FontWeight.Bold, fontSize = 18.sp)
                        Text("Đã quét", fontSize = 12.sp, color = Color.Gray)
                    }
                    Column(horizontalAlignment = Alignment.CenterHorizontally) {
                        Text("$won", fontWeight = FontWeight.Bold, fontSize = 18.sp, color = LotteryGreen)
                        Text("Vé trúng", fontSize = 12.sp, color = Color.Gray)
                    }
                    Column(horizontalAlignment = Alignment.CenterHorizontally) {
                        Text(LotteryDateHelper.formatCurrency(prize), fontWeight = FontWeight.Bold, fontSize = 15.sp, color = LotteryRed)
                        Text("Tiền thưởng", fontSize = 12.sp, color = Color.Gray)
                    }
                }
            }
        }
    }
}

@Composable
private fun HistoryTab(history: List<TicketHistoryItem>, onDelete: (String) -> Unit) {
    if (history.isEmpty()) {
        Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
            Text("Chưa có vé nào được quét.", color = Color.Gray)
        }
    } else {
        LazyColumn(contentPadding = PaddingValues(16.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
            items(history, key = { it.id }) { item ->
                Card(Modifier.fillMaxWidth()) {
                    Row(Modifier.padding(14.dp).fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
                        Column {
                            Text("${item.stationName} • ${item.drawDateString}", fontWeight = FontWeight.Bold)
                            Text("Số: ${item.ticketNumber}", fontSize = 16.sp, fontWeight = FontWeight.SemiBold)
                            Text(item.wonPrizeSummary, fontSize = 12.sp, color = if (item.status == TicketCheckStatus.WON) LotteryGreen else Color.Gray)
                        }
                        IconButton(onClick = { onDelete(item.id) }) { Icon(Icons.Default.Delete, contentDescription = "Xóa", tint = Color.Gray) }
                    }
                }
            }
        }
    }
}

@Composable
private fun StatsTab(history: List<TicketHistoryItem>) {
    val total = history.size
    val won = history.count { it.status == TicketCheckStatus.WON }
    val prize = history.filter { it.status == TicketCheckStatus.WON && it.sourcesMatched }.sumOf { it.totalPrizeAmount }
    Column(Modifier.fillMaxSize().padding(16.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
        Card(Modifier.fillMaxWidth()) {
            Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
                Text("Thống kê kết quả dò vé", fontWeight = FontWeight.Bold, fontSize = 17.sp)
                Text("Tổng số vé đã quét: $total")
                Text("Số vé trúng giải: $won", color = LotteryGreen, fontWeight = FontWeight.Bold)
                Text("Tổng tiền trúng thưởng đã xác minh: ${LotteryDateHelper.formatCurrency(prize)}", color = LotteryRed, fontWeight = FontWeight.Bold)
            }
        }
        Card(Modifier.fillMaxWidth()) {
            Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(4.dp)) {
                Text("Thông tin ứng dụng", fontWeight = FontWeight.Bold)
                Text("KETQUAXSKT PRO • Android v1.0.0", fontSize = 13.sp)
                Text("Bundle / Package ID: com.huytranst.ketquaxskt", fontSize = 13.sp, color = Color.Gray)
            }
        }
    }
}

@Composable
private fun NewsTab() {
    val items = listOf(
        "Thời hạn lĩnh thưởng vé số kiến thiết là 30 ngày kể từ ngày mở thưởng.",
        "Luôn giữ vé nguyên vẹn, không rách rời, không tẩy xóa và đối chiếu cả KQXS.VN & Minh Ngọc.",
        "Miền Nam & Miền Trung sử dụng vé 6 chữ số; Miền Bắc sử dụng vé 5 chữ số."
    )
    LazyColumn(contentPadding = PaddingValues(16.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
        items(items) { msg ->
            Card(Modifier.fillMaxWidth()) {
                Text(msg, modifier = Modifier.padding(16.dp), fontSize = 14.sp)
            }
        }
    }
}

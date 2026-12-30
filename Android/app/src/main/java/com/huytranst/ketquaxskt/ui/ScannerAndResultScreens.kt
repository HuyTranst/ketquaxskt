package com.huytranst.ketquaxskt.ui

import android.Manifest
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.ImageDecoder
import android.net.Uri
import android.os.Build
import android.provider.MediaStore
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.browser.customtabs.CustomTabsIntent
import androidx.camera.core.CameraSelector
import androidx.camera.core.ImageCapture
import androidx.camera.core.ImageCaptureException
import androidx.camera.core.ImageProxy
import androidx.camera.core.Preview
import androidx.camera.lifecycle.ProcessCameraProvider
import androidx.camera.view.PreviewView
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.CameraAlt
import androidx.compose.material.icons.filled.Close
import androidx.compose.material.icons.filled.PhotoLibrary
import androidx.compose.material.icons.filled.Warning
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalLifecycleOwner
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.viewinterop.AndroidView
import androidx.core.content.ContextCompat
import com.huytranst.ketquaxskt.data.LotterySchedule
import com.huytranst.ketquaxskt.model.*
import java.util.Date

val LotteryRed = Color(0xFFD32F2F)
val LotteryGreen = Color(0xFF16A34A)
val LotteryGold = Color(0xFFF59E0B)

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun ScannerModal(
    pendingTicket: ScannedTicket?,
    isProcessingOCR: Boolean,
    isChecking: Boolean,
    onImageCaptured: (Bitmap) -> Unit,
    onConfirmCheck: (ScannedTicket, Int) -> Unit,
    onResetScan: () -> Unit,
    onClose: () -> Unit
) {
    val context = LocalContext.current
    var hasCameraPermission by remember {
        mutableStateOf(
            ContextCompat.checkSelfPermission(context, Manifest.permission.CAMERA) == PackageManager.PERMISSION_GRANTED
        )
    }
    val permissionLauncher = rememberLauncherForActivityResult(ActivityResultContracts.RequestPermission()) { granted ->
        hasCameraPermission = granted
    }
    val galleryLauncher = rememberLauncherForActivityResult(ActivityResultContracts.GetContent()) { uri: Uri? ->
        uri?.let {
            val bmp = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                ImageDecoder.decodeBitmap(ImageDecoder.createSource(context.contentResolver, it)) { decoder, _, _ ->
                    decoder.allocator = ImageDecoder.ALLOCATOR_SOFTWARE
                }
            } else {
                @Suppress("DEPRECATION")
                MediaStore.Images.Media.getBitmap(context.contentResolver, it)
            }
            onImageCaptured(bmp)
        }
    }

    LaunchedEffect(Unit) {
        if (!hasCameraPermission) {
            permissionLauncher.launch(Manifest.permission.CAMERA)
        }
    }

    Scaffold(
        topBar = {
            TopAppBar(
                title = { Text(if (pendingTicket == null) "Quét vé số AI" else "Xác nhận thông tin vé", fontWeight = FontWeight.Bold) },
                navigationIcon = {
                    IconButton(onClick = onClose) { Icon(Icons.Default.Close, contentDescription = "Đóng") }
                }
            )
        }
    ) { padding ->
        Box(modifier = Modifier.fillMaxSize().padding(padding)) {
            when {
                isProcessingOCR -> {
                    Column(
                        modifier = Modifier.fillMaxSize(),
                        verticalArrangement = Arrangement.Center,
                        horizontalAlignment = Alignment.CenterHorizontally
                    ) {
                        CircularProgressIndicator(color = LotteryRed)
                        Spacer(Modifier.height(16.dp))
                        Text("AI đang nhận dạng & kiểm tra chéo chữ số...", fontWeight = FontWeight.SemiBold)
                    }
                }
                pendingTicket != null -> {
                    VerifyTicketForm(
                        initial = pendingTicket,
                        isChecking = isChecking,
                        onConfirmCheck = onConfirmCheck,
                        onRescan = onResetScan
                    )
                }
                !hasCameraPermission -> {
                    Column(
                        modifier = Modifier.fillMaxSize().padding(24.dp),
                        verticalArrangement = Arrangement.Center,
                        horizontalAlignment = Alignment.CenterHorizontally
                    ) {
                        Text("Cần quyền Camera để chụp vé số", fontWeight = FontWeight.Bold)
                        Spacer(Modifier.height(12.dp))
                        Button(onClick = { galleryLauncher.launch("image/*") }, colors = ButtonDefaults.buttonColors(containerColor = LotteryRed)) {
                            Icon(Icons.Default.PhotoLibrary, contentDescription = null)
                            Spacer(Modifier.width(8.dp))
                            Text("Chọn ảnh từ Thư viện / Zalo")
                        }
                    }
                }
                else -> {
                    CameraPreviewCapture(
                        onBitmapReady = onImageCaptured,
                        onPickGallery = { galleryLauncher.launch("image/*") }
                    )
                }
            }
        }
    }
}

@Composable
private fun CameraPreviewCapture(onBitmapReady: (Bitmap) -> Unit, onPickGallery: () -> Unit) {
    val context = LocalContext.current
    val lifecycleOwner = LocalLifecycleOwner.current
    val imageCapture = remember { ImageCapture.Builder().setCaptureMode(ImageCapture.CAPTURE_MODE_MAXIMIZE_QUALITY).build() }

    Box(modifier = Modifier.fillMaxSize().background(Color.Black)) {
        AndroidView(
            modifier = Modifier.fillMaxSize(),
            factory = { ctx ->
                val previewView = PreviewView(ctx)
                val cameraProviderFuture = ProcessCameraProvider.getInstance(ctx)
                cameraProviderFuture.addListener({
                    val provider = cameraProviderFuture.get()
                    val preview = Preview.Builder().build().also { it.setSurfaceProvider(previewView.surfaceProvider) }
                    provider.unbindAll()
                    provider.bindToLifecycle(lifecycleOwner, CameraSelector.DEFAULT_BACK_CAMERA, preview, imageCapture)
                }, ContextCompat.getMainExecutor(ctx))
                previewView
            }
        )

        Row(
            modifier = Modifier.align(Alignment.BottomCenter).fillMaxWidth().background(Color.Black.copy(alpha = 0.55f)).padding(20.dp),
            horizontalArrangement = Arrangement.SpaceEvenly,
            verticalAlignment = Alignment.CenterVertically
        ) {
            IconButton(onClick = onPickGallery) {
                Icon(Icons.Default.PhotoLibrary, contentDescription = "Thư viện", tint = Color.White, modifier = Modifier.size(30.dp))
            }
            Button(
                onClick = {
                    imageCapture.takePicture(
                        ContextCompat.getMainExecutor(context),
                        object : ImageCapture.OnImageCapturedCallback() {
                            override fun onCaptureSuccess(image: ImageProxy) {
                                val bmp = image.toBitmap()
                                image.close()
                                onBitmapReady(bmp)
                            }
                            override fun onError(exception: ImageCaptureException) {}
                        }
                    )
                },
                shape = CircleShape,
                colors = ButtonDefaults.buttonColors(containerColor = LotteryRed),
                modifier = Modifier.size(72.dp)
            ) {
                Icon(Icons.Default.CameraAlt, contentDescription = "Chụp", tint = Color.White, modifier = Modifier.size(32.dp))
            }
            Spacer(Modifier.size(30.dp))
        }
    }
}

@Composable
private fun VerifyTicketForm(
    initial: ScannedTicket,
    isChecking: Boolean,
    onConfirmCheck: (ScannedTicket, Int) -> Unit,
    onRescan: () -> Unit
) {
    var ticketNum by remember { mutableStateOf(initial.ticketNumber) }
    var selectedStation by remember { mutableStateOf(initial.station) }
    var dateText by remember { mutableStateOf(initial.drawDateFormatted) }
    var quantity by remember { mutableIntStateOf(1) }
    var stationMenuExpanded by remember { mutableStateOf(false) }

    Column(modifier = Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(16.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
        Text("Độ tin cậy AI: ${(initial.ocrConfidence * 100).toInt()}%", fontWeight = FontWeight.Bold, color = if (initial.ocrConfidence >= 0.85) LotteryGreen else LotteryGold)

        initial.bitmap?.let { bmp ->
            Image(
                bitmap = bmp.asImageBitmap(),
                contentDescription = "Ảnh vé",
                modifier = Modifier.fillMaxWidth().height(160.dp).clip(RoundedCornerShape(12.dp))
            )
        }

        if (initial.crossCheckNotes.isNotEmpty()) {
            Card(colors = CardDefaults.cardColors(containerColor = Color(0xFFFFF3CD))) {
                Column(Modifier.padding(12.dp), verticalArrangement = Arrangement.spacedBy(4.dp)) {
                    initial.crossCheckNotes.forEach { note ->
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            Icon(Icons.Default.Warning, contentDescription = null, tint = LotteryGold, modifier = Modifier.size(16.dp))
                            Spacer(Modifier.width(6.dp))
                            Text(note, fontSize = 12.sp)
                        }
                    }
                }
            }
        }

        OutlinedTextField(
            value = ticketNum,
            onValueChange = { ticketNum = it.filter { ch -> ch.isDigit() }.take(6) },
            label = { Text("Dãy số dự thưởng (${selectedStation.region.expectedDigitCount} chữ số)") },
            keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Number),
            modifier = Modifier.fillMaxWidth()
        )

        Box {
            OutlinedButton(onClick = { stationMenuExpanded = true }, modifier = Modifier.fillMaxWidth()) {
                Text("Đài: ${selectedStation.name} (${selectedStation.region.displayName})")
            }
            DropdownMenu(expanded = stationMenuExpanded, onDismissRequest = { stationMenuExpanded = false }) {
                LotterySchedule.allStations.forEach { st ->
                    DropdownMenuItem(
                        text = { Text("${st.name} (${st.region.displayName})") },
                        onClick = {
                            selectedStation = st
                            stationMenuExpanded = false
                        }
                    )
                }
            }
        }

        OutlinedTextField(
            value = dateText,
            onValueChange = { dateText = it },
            label = { Text("Ngày mở thưởng (dd/MM/yyyy)") },
            modifier = Modifier.fillMaxWidth()
        )

        Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.SpaceBetween, modifier = Modifier.fillMaxWidth()) {
            Text("Số lượng vé: $quantity")
            Row {
                OutlinedButton(onClick = { if (quantity > 1) quantity-- }) { Text("-") }
                Spacer(Modifier.width(8.dp))
                OutlinedButton(onClick = { quantity++ }) { Text("+") }
            }
        }

        Button(
            onClick = {
                val parsedDate = LotteryDateHelper.parseSlash(dateText) ?: Date()
                val updated = initial.copy(
                    station = selectedStation,
                    drawDate = parsedDate,
                    ticketNumber = ticketNum,
                    isUserConfirmed = true
                )
                onConfirmCheck(updated, quantity)
            },
            enabled = !isChecking,
            colors = ButtonDefaults.buttonColors(containerColor = LotteryRed),
            modifier = Modifier.fillMaxWidth().height(50.dp)
        ) {
            if (isChecking) CircularProgressIndicator(color = Color.White, modifier = Modifier.size(20.dp))
            else Text("Xác nhận & Dò vé ngay", fontWeight = FontWeight.Bold)
        }

        TextButton(onClick = onRescan, modifier = Modifier.align(Alignment.CenterHorizontally)) {
            Text("Quét lại / Chọn ảnh khác", color = LotteryRed)
        }
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun ResultDetailModal(report: TicketCheckReport, onClose: () -> Unit) {
    val context = LocalContext.current
    fun openWeb(url: String) {
        CustomTabsIntent.Builder().build().launchUrl(context, Uri.parse(url))
    }

    Scaffold(
        topBar = {
            TopAppBar(
                title = { Text("Kết quả dò vé", fontWeight = FontWeight.Bold) },
                navigationIcon = { IconButton(onClick = onClose) { Icon(Icons.Default.Close, contentDescription = "Đóng") } }
            )
        }
    ) { padding ->
        Column(
            modifier = Modifier.fillMaxSize().padding(padding).verticalScroll(rememberScrollState()).padding(16.dp),
            verticalArrangement = Arrangement.spacedBy(14.dp)
        ) {
            // KHU VỰC 1: KẾT QUẢ CHÍNH
            Card(modifier = Modifier.fillMaxWidth()) {
                Column(Modifier.padding(16.dp), horizontalAlignment = Alignment.CenterHorizontally) {
                    Text(
                        report.status.displayText,
                        fontSize = 18.sp,
                        fontWeight = FontWeight.Bold,
                        color = if (report.status == TicketCheckStatus.WON) LotteryGreen else LotteryRed
                    )
                    Spacer(Modifier.height(6.dp))
                    Text("${report.ticket.station.name} • ${report.ticket.drawDateFormatted}", color = Color.Gray)
                    Spacer(Modifier.height(8.dp))
                    Text(report.ticket.ticketNumber, fontSize = 30.sp, fontWeight = FontWeight.ExtraBold, fontFamily = FontFamily.Monospace)
                    if (report.totalPrizeAmount > 0) {
                        Spacer(Modifier.height(6.dp))
                        Text(
                            "Thưởng (${report.ticketQuantity} vé): ${LotteryDateHelper.formatCurrency(report.totalPrizeAmount)}",
                            fontWeight = FontWeight.Bold,
                            color = LotteryGreen
                        )
                    }
                }
            }

            // KHU VỰC 2: BẢNG ĐỐI CHIẾU CHI TIẾT
            Card(modifier = Modifier.fillMaxWidth()) {
                Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
                    Text("Bảng đối chiếu chi tiết (${report.ticket.station.region.displayName})", fontWeight = FontWeight.Bold)
                    if (report.comparisonRows.isEmpty()) {
                        Text("Chưa có dữ liệu đối chiếu từ hai nguồn.", fontSize = 13.sp, color = Color.Gray)
                    } else {
                        report.comparisonRows.forEach { row ->
                            Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
                                Text("${row.tier.displayName} (${row.compareDigitCount} số)", fontWeight = if (row.isWon) FontWeight.Bold else FontWeight.Normal, fontSize = 13.sp)
                                Text(if (row.isWon) "TRÚNG" else "Không trúng", color = if (row.isWon) LotteryGreen else Color.Gray, fontWeight = FontWeight.Bold, fontSize = 12.sp)
                            }
                            Text(row.winningNumbers.joinToString(" - "), fontFamily = FontFamily.Monospace, fontSize = 13.sp)
                            HorizontalDivider()
                        }
                    }
                }
            }

            // KHU VỰC 3: KQXS.VN
            SourceCard(
                title = "KẾT QUẢ TỪ KQXS.VN",
                status = report.verification.kqxsStatus,
                result = report.verification.kqxsResult,
                buttonText = "[ KIỂM CHỨNG TRÊN KQXS.VN ]",
                onClick = { openWeb(report.verification.kqxsUrl) }
            )

            // KHU VỰC 4: MINH NGỌC
            SourceCard(
                title = "KẾT QUẢ TỪ MINHNGOC.NET.VN",
                status = report.verification.minhNgocStatus,
                result = report.verification.minhNgocResult,
                buttonText = "[ KIỂM CHỨNG TRÊN MINH NGỌC ]",
                onClick = { openWeb(report.verification.minhNgocUrl) }
            )

            // KHU VỰC 5: TỔNG HỢP ĐỐI CHIẾU
            Card(modifier = Modifier.fillMaxWidth()) {
                Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(4.dp)) {
                    Text("Tổng hợp đối chiếu", fontWeight = FontWeight.Bold)
                    Text("KQXS.VN: ${report.verification.kqxsStatus.displayText}", fontSize = 13.sp)
                    Text("MINH NGỌC: ${report.verification.minhNgocStatus.displayText}", fontSize = 13.sp)
                    Text("Hai nguồn trùng khớp: ${if (report.verification.sourcesMatch) "Có" else "Không"}", fontSize = 13.sp)
                    Text("Kết quả cuối cùng: ${if (report.verification.isFullyVerified) "Đã xác minh" else "Cần kiểm tra"}", fontWeight = FontWeight.Bold, color = if (report.verification.isFullyVerified) LotteryGreen else LotteryGold)
                }
            }
        }
    }
}

@Composable
private fun SourceCard(title: String, status: SourceFetchStatus, result: DrawResult?, buttonText: String, onClick: () -> Unit) {
    Card(modifier = Modifier.fillMaxWidth()) {
        Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
            Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
                Text(title, fontWeight = FontWeight.Bold)
                Text(status.displayText, fontSize = 12.sp, color = if (status.isVerified) LotteryGreen else LotteryGold)
            }
            result?.let { res ->
                Text("Giải ĐB: ${res.numbers(PrizeTier.SPECIAL).joinToString(" ")}", color = LotteryRed, fontWeight = FontWeight.Bold)
                Text("Giải Nhất: ${res.numbers(PrizeTier.FIRST).joinToString(" ")}", fontSize = 13.sp)
            }
            OutlinedButton(onClick = onClick, modifier = Modifier.fillMaxWidth()) {
                Text(buttonText, color = LotteryRed, fontWeight = FontWeight.Bold)
            }
        }
    }
}

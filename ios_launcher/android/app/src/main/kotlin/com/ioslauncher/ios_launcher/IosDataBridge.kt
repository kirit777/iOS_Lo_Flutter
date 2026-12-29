package com.ioslauncher.ios_launcher

import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.media.AudioManager
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.os.StatFs
import android.provider.AlarmClock
import android.provider.CallLog
import android.provider.ContactsContract
import android.provider.MediaStore
import android.provider.Telephony
import android.telephony.SmsManager
import android.view.KeyEvent
import java.io.File
import android.app.AppOpsManager
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.drawable.Drawable
import android.os.Process
import android.provider.Settings
import java.io.ByteArrayOutputStream

typealias DataRecord = HashMap<String, Any>

class IosDataBridge(private val context: Context) {
    private val dismissedRecents = HashMap<String, Long>()


    fun getDeviceInfo(): DataRecord {
        val info = DataRecord()
        val manufacturer = Build.MANUFACTURER.orEmpty()
        val model = Build.MODEL.orEmpty()
        val displayModel = if (model.lowercase().startsWith(manufacturer.lowercase())) {
            model
        } else {
            "$manufacturer $model".trim()
        }

        val stat = StatFs(Environment.getDataDirectory().path)
        val totalGb = (stat.blockCountLong * stat.blockSizeLong) / (1024.0 * 1024.0 * 1024.0)
        val availGb = (stat.availableBlocksLong * stat.blockSizeLong) / (1024.0 * 1024.0 * 1024.0)

        info["deviceName"] = displayModel.ifEmpty { "Android Phone" }
        info["androidVersion"] = Build.VERSION.RELEASE.orEmpty()
        info["sdkInt"] = Build.VERSION.SDK_INT
        info["totalStorageGb"] = Math.round(totalGb * 10.0) / 10.0
        info["availableStorageGb"] = Math.round(availGb * 10.0) / 10.0
        return info
    }

    fun dispatchMediaKey(action: String): Boolean {
        val code = when (action) {
            "play_pause" -> KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE
            "next" -> KeyEvent.KEYCODE_MEDIA_NEXT
            "previous" -> KeyEvent.KEYCODE_MEDIA_PREVIOUS
            else -> return false
        }
        return try {
            val audio = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
            audio.dispatchMediaKeyEvent(KeyEvent(KeyEvent.ACTION_DOWN, code))
            audio.dispatchMediaKeyEvent(KeyEvent(KeyEvent.ACTION_UP, code))
            true
        } catch (_: Exception) {
            false
        }
    }

    fun getContacts(limit: Int = 150): List<DataRecord> {
        val list = ArrayList<DataRecord>()
        val seen = HashSet<String>()
        try {
            val cursor = context.contentResolver.query(
                ContactsContract.CommonDataKinds.Phone.CONTENT_URI,
                arrayOf(
                    ContactsContract.CommonDataKinds.Phone.DISPLAY_NAME,
                    ContactsContract.CommonDataKinds.Phone.NUMBER
                ),
                null,
                null,
                ContactsContract.CommonDataKinds.Phone.DISPLAY_NAME + " ASC"
            ) ?: return list

            cursor.use { c ->
                val nameIdx = c.getColumnIndex(ContactsContract.CommonDataKinds.Phone.DISPLAY_NAME)
                val numIdx = c.getColumnIndex(ContactsContract.CommonDataKinds.Phone.NUMBER)
                while (c.moveToNext() && list.size < limit) {
                    val name = if (nameIdx >= 0) c.getString(nameIdx).orEmpty().trim() else ""
                    val num = if (numIdx >= 0) c.getString(numIdx).orEmpty().trim() else ""
                    if (num.isEmpty()) continue
                    val key = "$name|$num"
                    if (!seen.add(key)) continue
                    val rec = DataRecord()
                    rec["name"] = if (name.isNotEmpty()) name else num
                    rec["number"] = num
                    list.add(rec)
                }
            }
        } catch (_: Exception) {}
        return list
    }

    fun getCallLogs(limit: Int = 60): List<DataRecord> {
        val list = ArrayList<DataRecord>()
        try {
            val cursor = context.contentResolver.query(
                CallLog.Calls.CONTENT_URI,
                arrayOf(
                    CallLog.Calls.CACHED_NAME,
                    CallLog.Calls.NUMBER,
                    CallLog.Calls.TYPE,
                    CallLog.Calls.DATE,
                    CallLog.Calls.DURATION
                ),
                null,
                null,
                CallLog.Calls.DATE + " DESC"
            ) ?: return list

            cursor.use { c ->
                val nameIdx = c.getColumnIndex(CallLog.Calls.CACHED_NAME)
                val numIdx = c.getColumnIndex(CallLog.Calls.NUMBER)
                val typeIdx = c.getColumnIndex(CallLog.Calls.TYPE)
                val dateIdx = c.getColumnIndex(CallLog.Calls.DATE)
                val durIdx = c.getColumnIndex(CallLog.Calls.DURATION)

                while (c.moveToNext() && list.size < limit) {
                    val name = if (nameIdx >= 0) c.getString(nameIdx).orEmpty().trim() else ""
                    val number = if (numIdx >= 0) c.getString(numIdx).orEmpty().trim() else ""
                    val type = if (typeIdx >= 0) c.getInt(typeIdx) else CallLog.Calls.INCOMING_TYPE
                    val date = if (dateIdx >= 0) c.getLong(dateIdx) else 0L
                    val duration = if (durIdx >= 0) c.getLong(durIdx) else 0L
                    val typeLabel = when (type) {
                        CallLog.Calls.OUTGOING_TYPE -> "outgoing"
                        CallLog.Calls.MISSED_TYPE -> "missed"
                        else -> "incoming"
                    }
                    val rec = DataRecord()
                    rec["name"] = if (name.isNotEmpty()) name else number
                    rec["number"] = number
                    rec["type"] = typeLabel
                    rec["timestamp"] = date
                    rec["duration"] = duration
                    list.add(rec)
                }
            }
        } catch (_: Exception) {}
        return list
    }

    fun placePhoneCall(number: String, direct: Boolean): Boolean {
        val cleaned = number.trim()
        if (cleaned.isEmpty()) return false
        return try {
            val action = if (direct) Intent.ACTION_CALL else Intent.ACTION_DIAL
            val intent = Intent(action, Uri.parse("tel:${Uri.encode(cleaned)}")).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            context.startActivity(intent)
            true
        } catch (_: Exception) {
            try {
                val dial = Intent(Intent.ACTION_DIAL, Uri.parse("tel:${Uri.encode(cleaned)}")).apply {
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                context.startActivity(dial)
                true
            } catch (_: Exception) {
                false
            }
        }
    }

    fun getSmsMessages(limit: Int = 180): List<DataRecord> {
        val list = ArrayList<DataRecord>()
        try {
            val cursor = context.contentResolver.query(
                Telephony.Sms.CONTENT_URI,
                arrayOf(
                    Telephony.Sms._ID,
                    Telephony.Sms.ADDRESS,
                    Telephony.Sms.BODY,
                    Telephony.Sms.DATE,
                    Telephony.Sms.TYPE
                ),
                null,
                null,
                Telephony.Sms.DATE + " DESC"
            ) ?: return list

            cursor.use { c ->
                val idIdx = c.getColumnIndex(Telephony.Sms._ID)
                val addrIdx = c.getColumnIndex(Telephony.Sms.ADDRESS)
                val bodyIdx = c.getColumnIndex(Telephony.Sms.BODY)
                val dateIdx = c.getColumnIndex(Telephony.Sms.DATE)
                val typeIdx = c.getColumnIndex(Telephony.Sms.TYPE)

                while (c.moveToNext() && list.size < limit) {
                    val addr = if (addrIdx >= 0) c.getString(addrIdx).orEmpty().trim() else ""
                    val body = if (bodyIdx >= 0) c.getString(bodyIdx).orEmpty() else ""
                    if (addr.isEmpty() || body.isEmpty()) continue
                    val rec = DataRecord()
                    rec["id"] = if (idIdx >= 0) c.getString(idIdx).orEmpty() else ""
                    rec["address"] = addr
                    rec["body"] = body
                    rec["timestamp"] = if (dateIdx >= 0) c.getLong(dateIdx) else 0L
                    rec["isOutgoing"] = (if (typeIdx >= 0) c.getInt(typeIdx) else 1) == Telephony.Sms.MESSAGE_TYPE_SENT
                    list.add(rec)
                }
            }
        } catch (_: Exception) {}
        return list
    }

    fun sendSms(address: String, body: String): Boolean {
        val cleanAddr = address.trim()
        val cleanBody = body.trim()
        if (cleanAddr.isEmpty() || cleanBody.isEmpty()) return false
        return try {
            val smsManager = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                context.getSystemService(SmsManager::class.java)
            } else {
                @Suppress("DEPRECATION")
                SmsManager.getDefault()
            }
            smsManager.sendTextMessage(cleanAddr, null, cleanBody, null, null)
            true
        } catch (_: Exception) {
            try {
                val intent = Intent(Intent.ACTION_SENDTO, Uri.parse("smsto:${Uri.encode(cleanAddr)}")).apply {
                    putExtra("sms_body", cleanBody)
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                context.startActivity(intent)
                true
            } catch (_: Exception) {
                false
            }
        }
    }

    fun getDevicePhotos(limit: Int = 90): List<DataRecord> {
        val list = ArrayList<DataRecord>()
        try {
            val projection = arrayOf(
                MediaStore.Images.Media._ID,
                MediaStore.Images.Media.DISPLAY_NAME,
                MediaStore.Images.Media.DATA,
                MediaStore.Images.Media.DATE_MODIFIED,
                MediaStore.Images.Media.BUCKET_DISPLAY_NAME
            )
            val cursor = context.contentResolver.query(
                MediaStore.Images.Media.EXTERNAL_CONTENT_URI,
                projection,
                null,
                null,
                MediaStore.Images.Media.DATE_MODIFIED + " DESC"
            ) ?: return list

            cursor.use { c ->
                val idIdx = c.getColumnIndex(MediaStore.Images.Media._ID)
                val nameIdx = c.getColumnIndex(MediaStore.Images.Media.DISPLAY_NAME)
                val dataIdx = c.getColumnIndex(MediaStore.Images.Media.DATA)
                val dateIdx = c.getColumnIndex(MediaStore.Images.Media.DATE_MODIFIED)
                val bucketIdx = c.getColumnIndex(MediaStore.Images.Media.BUCKET_DISPLAY_NAME)

                while (c.moveToNext() && list.size < limit) {
                    val path = if (dataIdx >= 0) c.getString(dataIdx).orEmpty() else ""
                    if (path.isEmpty() || !File(path).exists()) continue
                    val rec = DataRecord()
                    rec["id"] = if (idIdx >= 0) c.getLong(idIdx).toString() else path
                    rec["name"] = if (nameIdx >= 0) c.getString(nameIdx).orEmpty() else "Photo"
                    rec["path"] = path
                    rec["timestamp"] = (if (dateIdx >= 0) c.getLong(dateIdx) else 0L) * 1000L
                    rec["album"] = if (bucketIdx >= 0) c.getString(bucketIdx).orEmpty() else "Recents"
                    list.add(rec)
                }
            }
        } catch (_: Exception) {}
        return list
    }

    fun savePhotoToGallery(filePath: String): Boolean {
        val sourceFile = File(filePath)
        if (!sourceFile.exists()) return false
        return try {
            val name = "IMG_${System.currentTimeMillis()}.jpg"
            val values = ContentValues().apply {
                put(MediaStore.Images.Media.DISPLAY_NAME, name)
                put(MediaStore.Images.Media.MIME_TYPE, "image/jpeg")
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    put(MediaStore.Images.Media.RELATIVE_PATH, Environment.DIRECTORY_DCIM + "/iOSSwitch")
                }
            }
            val uri = context.contentResolver.insert(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, values)
                ?: return false
            context.contentResolver.openOutputStream(uri)?.use { out ->
                sourceFile.inputStream().use { input ->
                    input.copyTo(out)
                }
            }
            true
        } catch (_: Exception) {
            false
        }
    }

    fun setSystemAlarm(hour: Int, minute: Int, label: String): Boolean {
        return try {
            val intent = Intent(AlarmClock.ACTION_SET_ALARM).apply {
                putExtra(AlarmClock.EXTRA_HOUR, hour)
                putExtra(AlarmClock.EXTRA_MINUTES, minute)
                putExtra(AlarmClock.EXTRA_MESSAGE, label.ifEmpty { "iOS Switch Alarm" })
                putExtra(AlarmClock.EXTRA_SKIP_UI, true)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            context.startActivity(intent)
            true
        } catch (_: Exception) {
            false
        }
    }

    fun hasUsageStatsPermission(): Boolean {
        return try {
            val appOps = context.getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
            val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                appOps.unsafeCheckOpNoThrow(
                    AppOpsManager.OPSTR_GET_USAGE_STATS,
                    Process.myUid(),
                    context.packageName
                )
            } else {
                @Suppress("DEPRECATION")
                appOps.checkOpNoThrow(
                    AppOpsManager.OPSTR_GET_USAGE_STATS,
                    Process.myUid(),
                    context.packageName
                )
            }
            mode == AppOpsManager.MODE_ALLOWED
        } catch (_: Exception) {
            false
        }
    }

    fun openUsageStatsSettings() {
        try {
            context.startActivity(
                Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS)
                    .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            )
        } catch (_: Exception) {
            context.startActivity(
                Intent(Settings.ACTION_SETTINGS)
                    .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            )
        }
    }

    fun openInternetPanel() {
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                context.startActivity(
                    Intent(Settings.Panel.ACTION_INTERNET_CONNECTIVITY)
                        .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                )
                return
            }
        } catch (_: Exception) {}
        try {
            context.startActivity(
                Intent(Settings.ACTION_WIFI_SETTINGS)
                    .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            )
        } catch (_: Exception) {}
    }

    fun dismissRecentApp(packageName: String) {
        dismissedRecents[packageName] = System.currentTimeMillis()
    }

    fun getRecentApps(limit: Int = 8): List<DataRecord> {
        val list = ArrayList<DataRecord>()
        if (!hasUsageStatsPermission()) return list
        try {
            val usm = context.getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
            val end = System.currentTimeMillis()
            val start = end - 1000L * 60L * 90L // Active session window (last 90 min)
            val events = usm.queryEvents(start, end)
            val event = UsageEvents.Event()
            val latestByPkg = HashMap<String, Long>()

            while (events.hasNextEvent()) {
                events.getNextEvent(event)
                val isForegroundEvent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    event.eventType == UsageEvents.Event.ACTIVITY_RESUMED
                } else {
                    @Suppress("DEPRECATION")
                    event.eventType == UsageEvents.Event.MOVE_TO_FOREGROUND
                }
                if (!isForegroundEvent) continue
                val pkg = event.packageName ?: continue
                if (pkg == context.packageName || pkg == "com.android.systemui") continue
                val prev = latestByPkg[pkg] ?: 0L
                if (event.timeStamp > prev) {
                    latestByPkg[pkg] = event.timeStamp
                }
            }

            val pm = context.packageManager
            val sorted = latestByPkg.entries.sortedByDescending { it.value }
            for (entry in sorted) {
                if (list.size >= limit) break
                val pkg = entry.key
                val dismissedAt = dismissedRecents[pkg] ?: 0L
                if (entry.value <= dismissedAt) continue
                if (pm.getLaunchIntentForPackage(pkg) == null) continue
                val appName = try {
                    val ai = pm.getApplicationInfo(pkg, 0)
                    pm.getApplicationLabel(ai).toString()
                } catch (_: Exception) {
                    continue
                }
                val iconBytes = try {
                    drawableToPng(pm.getApplicationIcon(pkg))
                } catch (_: Exception) {
                    ByteArray(0)
                }
                val rec = DataRecord()
                rec["name"] = appName
                rec["packageName"] = pkg
                rec["lastUsed"] = entry.value
                rec["icon"] = iconBytes
                list.add(rec)
            }
        } catch (_: Exception) {}
        return list
    }

    private fun drawableToPng(drawable: Drawable): ByteArray {
        val size = 128
        val bitmap = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        drawable.setBounds(0, 0, size, size)
        drawable.draw(canvas)
        val stream = ByteArrayOutputStream()
        bitmap.compress(Bitmap.CompressFormat.PNG, 88, stream)
        bitmap.recycle()
        return stream.toByteArray()
    }


    fun setSystemTimer(seconds: Int, label: String): Boolean {
        return try {
            val intent = Intent(AlarmClock.ACTION_SET_TIMER).apply {
                putExtra(AlarmClock.EXTRA_LENGTH, seconds.coerceAtLeast(1))
                putExtra(AlarmClock.EXTRA_MESSAGE, label.ifEmpty { "Voice Timer" })
                putExtra(AlarmClock.EXTRA_SKIP_UI, true)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            context.startActivity(intent)
            true
        } catch (_: Exception) {
            false
        }
    }

    fun openWebSearch(query: String, engine: String): Boolean {
        val clean = query.trim()
        if (clean.isEmpty()) return false
        val url = if (engine == "youtube") {
            "https://www.youtube.com/results?search_query=${Uri.encode(clean)}"
        } else {
            "https://www.google.com/search?q=${Uri.encode(clean)}"
        }
        return try {
            val intent = Intent(Intent.ACTION_VIEW, Uri.parse(url)).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            context.startActivity(intent)
            true
        } catch (_: Exception) {
            false
        }
    }

}

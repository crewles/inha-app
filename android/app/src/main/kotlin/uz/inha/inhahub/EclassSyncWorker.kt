package uz.inha.inhahub

import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Context
import android.content.SharedPreferences
import android.database.sqlite.SQLiteDatabase
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.work.Worker
import androidx.work.WorkerParameters
import org.json.JSONObject
import java.net.HttpCookie
import java.net.HttpURLConnection
import java.net.URL
import java.net.URLEncoder
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.TimeZone

private data class SyncSettings(
    val notificationsEnabled: Boolean = true,
    val notifyNewAssignments: Boolean = true,
    val notifyAssignmentUpdates: Boolean = true,
    val notifyGrades: Boolean = true,
    val notifyAttendance: Boolean = true,
    val bgSyncNewAssignments: Boolean = true,
    val bgSyncAssignmentUpdates: Boolean = true,
    val bgSyncGrades: Boolean = true,
    val bgSyncAttendance: Boolean = true,
    val isRu: Boolean = true
) {
    val checkNewAssignments: Boolean
        get() = notificationsEnabled && notifyNewAssignments && bgSyncNewAssignments
    val checkAssignmentUpdates: Boolean
        get() = notificationsEnabled && notifyAssignmentUpdates && bgSyncAssignmentUpdates
    val checkGrades: Boolean
        get() = notificationsEnabled && notifyGrades && bgSyncGrades
    val checkAttendance: Boolean
        get() = notificationsEnabled && notifyAttendance && bgSyncAttendance
    val hasAnyOnlineCheck: Boolean
        get() = checkNewAssignments ||
            checkAssignmentUpdates ||
            checkGrades ||
            checkAttendance
}

private data class AttendanceTotals(
    val attendance: Int,
    val absence: Int,
    val late: Int,
    val others: Int
) {
    val total: Int get() = attendance + absence + late + others
    fun signature(): String = "$attendance:$absence:$late:$others"
}

private data class WorkerDbSnapshot(
    val studentId: String,
    val eclassPassword: String,
    val apiToken: String,
    val settings: SyncSettings,
    val currentCourseNames: Map<String, String>,
    val knownAssignmentDueById: Map<String, Long>,
    val hiddenAssignmentIds: Set<String>,
    val knownGradesByCourse: Map<String, Map<String, String>>,
    val knownAttendanceByCourse: Map<String, AttendanceTotals>
)

class EclassSyncWorker(
    appContext: Context,
    workerParams: WorkerParameters
) : Worker(appContext, workerParams) {

    companion object {
        private const val BASE_URL = "https://eclass.inha.ac.kr"
        private const val USER_AGENT =
            "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36"
        private const val PREFS_NAME = "inha_bg_sync_prefs"
        private const val NOTIF_ID_NEW_ASSIGN = 3001
        private const val NOTIF_ID_ASSIGN_UPDATE = 3002
        private const val NOTIF_ID_GRADES = 3003
        private const val NOTIF_ID_ATTENDANCE = 3004
    }

    override fun doWork(): Result {
        val dbFile = applicationContext.getDatabasePath("inha_app.db")
        if (!dbFile.exists()) return Result.success()

        val snap = loadDbSnapshot(dbFile.absolutePath) ?: return Result.success()
        if (!snap.settings.hasAnyOnlineCheck) {
            WidgetUpdater.updateAll(applicationContext)
            return Result.success()
        }

        val prefs = applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val isRu = snap.settings.isRu

        if (snap.apiToken.isNotEmpty() &&
            (snap.settings.checkNewAssignments || snap.settings.checkAssignmentUpdates) &&
            snap.knownAssignmentDueById.isNotEmpty()
        ) {
            try {
                checkAssignments(snap, prefs, isRu)
            } catch (_: Exception) {
            }
        }

        if (snap.apiToken.isNotEmpty() &&
            snap.settings.checkGrades &&
            snap.knownGradesByCourse.isNotEmpty()
        ) {
            try {
                checkGrades(snap, prefs, isRu)
            } catch (_: Exception) {
            }
        }

        if (snap.studentId.isNotEmpty() &&
            snap.eclassPassword.isNotEmpty() &&
            snap.settings.checkAttendance &&
            snap.knownAttendanceByCourse.isNotEmpty()
        ) {
            try {
                checkAttendance(snap, prefs, isRu)
            } catch (_: Exception) {
            }
        }

        WidgetUpdater.updateAll(applicationContext)
        return Result.success()
    }

    private fun loadDbSnapshot(dbPath: String): WorkerDbSnapshot? {
        return try {
            val db = SQLiteDatabase.openDatabase(dbPath, null, SQLiteDatabase.OPEN_READONLY)
            db.use { sqlite ->
                var studentId = ""
                var password = ""
                var token = ""
                sqlite.rawQuery(
                    "SELECT student_id, eclass_password, eclass_token FROM credentials WHERE id = 1",
                    null
                ).use { c ->
                    if (c.moveToFirst()) {
                        studentId = c.getString(0) ?: ""
                        password = c.getString(1) ?: ""
                        token = c.getString(2) ?: ""
                    }
                }

                val settingsMap = HashMap<String, String>()
                try {
                    sqlite.rawQuery("SELECT key, value FROM settings", null).use { c ->
                        while (c.moveToNext()) {
                            val k = c.getString(0) ?: continue
                            val v = c.getString(1) ?: ""
                            settingsMap[k] = v
                        }
                    }
                } catch (_: Exception) {
                }

                val notifyAssignments = (settingsMap["notify_assignments"] ?: "true") == "true"
                val syncSettings = SyncSettings(
                    notificationsEnabled = (settingsMap["notifications_enabled"] ?: "true") == "true",
                    notifyNewAssignments = settingsMap["notify_new_assignments"]?.let { it == "true" }
                        ?: notifyAssignments,
                    notifyAssignmentUpdates = settingsMap["notify_assignment_updates"]?.let { it == "true" }
                        ?: notifyAssignments,
                    notifyGrades = (settingsMap["notify_grades"] ?: "true") == "true",
                    notifyAttendance = (settingsMap["notify_attendance"] ?: "true") == "true",
                    bgSyncNewAssignments = (settingsMap["bg_sync_new_assignments"] ?: "true") == "true",
                    bgSyncAssignmentUpdates = (settingsMap["bg_sync_assignment_updates"] ?: "true") == "true",
                    bgSyncGrades = (settingsMap["bg_sync_grades"] ?: "true") == "true",
                    bgSyncAttendance = (settingsMap["bg_sync_attendance"] ?: "true") == "true",
                    isRu = (settingsMap["language"] ?: "ru") == "ru"
                )

                val courseNames = LinkedHashMap<String, String>()
                sqlite.rawQuery(
                    "SELECT id, name FROM courses WHERE is_current = 1",
                    null
                ).use { c ->
                    while (c.moveToNext()) {
                        val cid = c.getString(0) ?: continue
                        val cname = c.getString(1) ?: cid
                        courseNames[cid] = cname
                    }
                }

                val assignmentDueMap = HashMap<String, Long>()
                sqlite.rawQuery("SELECT id, due_timestamp FROM assignments", null).use { c ->
                    while (c.moveToNext()) {
                        val aid = c.getString(0) ?: continue
                        val due = if (c.isNull(1)) 0L else c.getLong(1)
                        assignmentDueMap[aid] = due
                    }
                }

                val hiddenIds = HashSet<String>()
                try {
                    sqlite.rawQuery("SELECT assignment_id FROM hidden_assignments", null).use { c ->
                        while (c.moveToNext()) {
                            c.getString(0)?.let { hiddenIds.add(it) }
                        }
                    }
                } catch (_: Exception) {
                }

                val gradesByCourse = HashMap<String, MutableMap<String, String>>()
                try {
                    sqlite.rawQuery(
                        "SELECT course_id, name, value FROM grades WHERE item_type = 'item'",
                        null
                    ).use { c ->
                        while (c.moveToNext()) {
                            val cid = c.getString(0) ?: continue
                            val itemName = (c.getString(1) ?: "").trim().lowercase(Locale.ROOT)
                            val value = (c.getString(2) ?: "").trim()
                            if (itemName.isEmpty()) continue
                            gradesByCourse.getOrPut(cid) { HashMap() }[itemName] = value
                        }
                    }
                } catch (_: Exception) {
                }

                val attendanceByCourse = HashMap<String, AttendanceTotals>()
                try {
                    sqlite.rawQuery(
                        "SELECT course_id, attendance_count, absence_count, late_count, others_count FROM attendance",
                        null
                    ).use { c ->
                        while (c.moveToNext()) {
                            val cid = c.getString(0) ?: continue
                            val totals = AttendanceTotals(
                                attendance = c.getInt(1),
                                absence = c.getInt(2),
                                late = c.getInt(3),
                                others = c.getInt(4)
                            )
                            if (totals.total > 0) {
                                attendanceByCourse[cid] = totals
                            }
                        }
                    }
                } catch (_: Exception) {
                }

                WorkerDbSnapshot(
                    studentId = studentId,
                    eclassPassword = password,
                    apiToken = token,
                    settings = syncSettings,
                    currentCourseNames = courseNames,
                    knownAssignmentDueById = assignmentDueMap,
                    hiddenAssignmentIds = hiddenIds,
                    knownGradesByCourse = gradesByCourse,
                    knownAttendanceByCourse = attendanceByCourse
                )
            }
        } catch (_: Exception) {
            null
        }
    }

    private fun checkAssignments(
        snap: WorkerDbSnapshot,
        prefs: SharedPreferences,
        isRu: Boolean
    ) {
        val params = LinkedHashMap<String, String>()
        params["wstoken"] = snap.apiToken
        params["wsfunction"] = "mod_assign_get_assignments"
        params["moodlewsrestformat"] = "json"
        snap.currentCourseNames.keys.forEachIndexed { idx, cid ->
            params["courseids[$idx]"] = cid
        }

        val body = postWebService(params) ?: return
        val root = JSONObject(body)
        if (root.has("exception")) return
        val coursesArr = root.optJSONArray("courses") ?: return

        val alreadyNew = prefs.getStringSet("notified_assignment_ids", emptySet())
            ?.toHashSet() ?: HashSet()
        val prunedNew = alreadyNew.removeAll { snap.knownAssignmentDueById.containsKey(it) }

        val alreadyDue = prefs.getStringSet("notified_assignment_due_keys", emptySet())
            ?.toHashSet() ?: HashSet()
        val prunedDue = alreadyDue.removeAll { tokenKey ->
            val parts = tokenKey.split("::")
            if (parts.size < 3) return@removeAll true
            val assignKey = "${parts[0]}::${parts[1]}"
            val dueTs = parts[2].toLongOrNull() ?: return@removeAll true
            snap.knownAssignmentDueById[assignKey] == dueTs
        }

        val newItems = ArrayList<Pair<String, String>>()
        val newlyNotifiedNew = ArrayList<String>()

        val updatedItems = ArrayList<Pair<String, String>>()
        val newlyNotifiedUpdates = ArrayList<String>()

        for (i in 0 until coursesArr.length()) {
            val courseObj = coursesArr.getJSONObject(i)
            val cid = courseObj.optString("id")
            val cname = cleanCourseName(
                courseObj.optString("fullname", courseObj.optString("shortname"))
            )
            val assigns = courseObj.optJSONArray("assignments") ?: continue
            for (j in 0 until assigns.length()) {
                val a = assigns.getJSONObject(j)
                val aid = a.optInt("id", 0)
                if (aid <= 0) continue
                val aname = a.optString("name", "").trim()
                val duedate = a.optLong("duedate", 0L)
                val key = "$cid::$aid"
                if (snap.hiddenAssignmentIds.contains(key)) continue

                val cachedDue = snap.knownAssignmentDueById[key]
                if (cachedDue == null) {
                    if (snap.settings.checkNewAssignments && !alreadyNew.contains(key)) {
                        newItems.add(Pair(cname, aname))
                        newlyNotifiedNew.add(key)
                    }
                } else if (snap.settings.checkAssignmentUpdates &&
                    duedate > 0L &&
                    cachedDue != duedate
                ) {
                    val dueToken = "$key::$duedate"
                    if (!alreadyDue.contains(dueToken)) {
                        val formattedDue = formatDueTimestamp(duedate)
                        val detail = if (isRu) {
                            "$aname • Новый срок: $formattedDue"
                        } else {
                            "$aname • Due: $formattedDue"
                        }
                        updatedItems.add(Pair(cname, detail))
                        newlyNotifiedUpdates.add(dueToken)
                    }
                }
            }
        }

        if (newItems.isNotEmpty()) {
            val title = if (newItems.size == 1) {
                newItems[0].first
            } else if (isRu) {
                "Новые задания eClass (${newItems.size})"
            } else {
                "New eClass Assignments (${newItems.size})"
            }
            val text = if (newItems.size == 1) {
                newItems[0].second
            } else {
                newItems.take(3).joinToString(", ") { it.second }
            }
            showNotification(
                notificationId = NOTIF_ID_NEW_ASSIGN,
                channelId = "inha_updates",
                channelName = "Inha App Updates",
                title = title,
                body = text,
                tabIndex = 1
            )
            alreadyNew.addAll(newlyNotifiedNew)
        }

        if (updatedItems.isNotEmpty()) {
            val title = if (updatedItems.size == 1) {
                updatedItems[0].first
            } else if (isRu) {
                "Обновления заданий (${updatedItems.size})"
            } else {
                "Assignment Updates (${updatedItems.size})"
            }
            val text = if (updatedItems.size == 1) {
                updatedItems[0].second
            } else {
                updatedItems.take(3).joinToString(", ") { it.second }
            }
            showNotification(
                notificationId = NOTIF_ID_ASSIGN_UPDATE,
                channelId = "inha_assignment_updates",
                channelName = "Assignment Updates",
                title = title,
                body = text,
                tabIndex = 1
            )
            alreadyDue.addAll(newlyNotifiedUpdates)
        }

        if (prunedNew || newlyNotifiedNew.isNotEmpty() || prunedDue || newlyNotifiedUpdates.isNotEmpty()) {
            prefs.edit().apply {
                if (prunedNew || newlyNotifiedNew.isNotEmpty()) {
                    putStringSet("notified_assignment_ids", alreadyNew)
                }
                if (prunedDue || newlyNotifiedUpdates.isNotEmpty()) {
                    putStringSet("notified_assignment_due_keys", alreadyDue)
                }
                apply()
            }
        }
    }

    private fun checkGrades(
        snap: WorkerDbSnapshot,
        prefs: SharedPreferences,
        isRu: Boolean
    ) {
        val userId = resolveEclassUserId(snap.apiToken, snap.studentId, prefs) ?: return
        val alreadyGrades = prefs.getStringSet("notified_grade_keys", emptySet())
            ?.toHashSet() ?: HashSet()

        val pruned = alreadyGrades.removeAll { key ->
            val parts = key.split("::")
            if (parts.size < 3) return@removeAll true
            val cid = parts[0]
            val itemName = parts[1]
            val valStr = parts[2]
            snap.knownGradesByCourse[cid]?.get(itemName) == valStr
        }

        val alerts = ArrayList<Pair<String, String>>()
        val newlyNotified = ArrayList<String>()

        for ((cid, cachedMap) in snap.knownGradesByCourse) {
            if (cachedMap.isEmpty()) continue
            val params = mapOf(
                "wstoken" to snap.apiToken,
                "wsfunction" to "gradereport_user_get_grade_items",
                "moodlewsrestformat" to "json",
                "courseid" to cid,
                "userid" to userId.toString()
            )
            val body = try {
                postWebService(params)
            } catch (_: Exception) {
                null
            } ?: continue
            val root = try {
                JSONObject(body)
            } catch (_: Exception) {
                continue
            }
            if (root.has("exception")) continue
            val userGrades = root.optJSONArray("usergrades") ?: continue
            if (userGrades.length() == 0) continue
            val first = userGrades.optJSONObject(0) ?: continue
            val items = first.optJSONArray("gradeitems") ?: continue
            val courseName = snap.currentCourseNames[cid] ?: cid

            for (i in 0 until items.length()) {
                val item = items.optJSONObject(i) ?: continue
                val itemType = item.optString("itemtype", "")
                if (itemType == "course" || itemType == "category") continue
                val rawName = item.optString("itemname", "").trim()
                if (rawName.isEmpty()) continue
                val valStr = item.optString("gradeformatted", "").trim()
                if (valStr.isEmpty() || valStr == "-" || valStr == "—") continue

                val normName = rawName.lowercase(Locale.ROOT)
                val prevVal = cachedMap[normName]
                if (prevVal != valStr) {
                    val tokenKey = "$cid::$normName::$valStr"
                    if (!alreadyGrades.contains(tokenKey)) {
                        alerts.add(Pair(courseName, "$rawName: $valStr"))
                        newlyNotified.add(tokenKey)
                    }
                }
            }
        }

        if (alerts.isNotEmpty()) {
            val title = if (alerts.size == 1) {
                "${alerts[0].first} • ${if (isRu) "Новые оценки" else "New grades"}"
            } else if (isRu) {
                "Новые оценки (${alerts.size})"
            } else {
                "Grade Updates (${alerts.size})"
            }
            val text = if (alerts.size == 1) {
                alerts[0].second
            } else {
                alerts.take(3).joinToString(", ") { "${it.first}: ${it.second}" }
            }
            showNotification(
                notificationId = NOTIF_ID_GRADES,
                channelId = "inha_grades",
                channelName = "Grade Updates",
                title = title,
                body = text,
                tabIndex = 0
            )
            alreadyGrades.addAll(newlyNotified)
        }

        if (pruned || newlyNotified.isNotEmpty()) {
            prefs.edit().putStringSet("notified_grade_keys", alreadyGrades).apply()
        }
    }

    private fun checkAttendance(
        snap: WorkerDbSnapshot,
        prefs: SharedPreferences,
        isRu: Boolean
    ) {
        val sessionCookies = HashMap<String, String>()
        if (!loginWebSession(snap.studentId, snap.eclassPassword, sessionCookies)) {
            return
        }

        val alreadyAttendance = prefs.getStringSet("notified_attendance_keys", emptySet())
            ?.toHashSet() ?: HashSet()
        val pruned = alreadyAttendance.removeAll { key ->
            val parts = key.split("::")
            if (parts.size < 2) return@removeAll true
            val cid = parts[0]
            val sig = parts[1]
            snap.knownAttendanceByCourse[cid]?.signature() == sig
        }

        val alerts = ArrayList<Pair<String, String>>()
        val newlyNotified = ArrayList<String>()

        for ((cid, oldTotals) in snap.knownAttendanceByCourse) {
            val html = try {
                getWithCookies("$BASE_URL/local/ubattendance/my_status.php?id=$cid", sessionCookies)
            } catch (_: Exception) {
                null
            } ?: continue
            if (isLoginPageHtml(html)) continue
            val parsed = parseAttendanceTotals(html) ?: continue
            if (parsed.total == 0) continue

            if (parsed != oldTotals) {
                val sig = parsed.signature()
                val tokenKey = "$cid::$sig"
                if (!alreadyAttendance.contains(tokenKey)) {
                    val cname = snap.currentCourseNames[cid] ?: cid
                    val pct = ((parsed.attendance.toDouble() / parsed.total) * 100.0).toInt()
                    val deltas = ArrayList<String>()
                    val dPres = parsed.attendance - oldTotals.attendance
                    val dAbs = parsed.absence - oldTotals.absence
                    val dLate = parsed.late - oldTotals.late
                    val dOth = parsed.others - oldTotals.others
                    if (dPres > 0) deltas.add(if (isRu) "+$dPres присут." else "+$dPres present")
                    if (dAbs > 0) deltas.add(if (isRu) "+$dAbs пропуск" else "+$dAbs absent")
                    if (dLate > 0) deltas.add(if (isRu) "+$dLate опозд." else "+$dLate late")
                    if (dOth > 0) deltas.add(if (isRu) "+$dOth проч." else "+$dOth other")
                    val summary = if (deltas.isEmpty()) {
                        if (isRu) "Обновлена посещаемость" else "Attendance updated"
                    } else {
                        deltas.joinToString(", ")
                    }
                    val belowWarn = pct < 80
                    val pctText = if (belowWarn) {
                        if (isRu) "$pct% (ниже 80%!)" else "$pct% (below 80%!)"
                    } else {
                        "$pct%"
                    }
                    alerts.add(Pair(cname, "$summary • $pctText"))
                    newlyNotified.add(tokenKey)
                }
            }
        }

        if (alerts.isNotEmpty()) {
            val title = if (alerts.size == 1) {
                "${alerts[0].first} • ${if (isRu) "Посещаемость" else "Attendance"}"
            } else if (isRu) {
                "Обновления посещаемости (${alerts.size})"
            } else {
                "Attendance Updates (${alerts.size})"
            }
            val text = if (alerts.size == 1) {
                alerts[0].second
            } else {
                alerts.take(3).joinToString("; ") { "${it.first}: ${it.second}" }
            }
            showNotification(
                notificationId = NOTIF_ID_ATTENDANCE,
                channelId = "inha_attendance",
                channelName = "Attendance Updates",
                title = title,
                body = text,
                tabIndex = 0
            )
            alreadyAttendance.addAll(newlyNotified)
        }

        if (pruned || newlyNotified.isNotEmpty()) {
            prefs.edit().putStringSet("notified_attendance_keys", alreadyAttendance).apply()
        }
    }

    private fun resolveEclassUserId(
        apiToken: String,
        studentId: String,
        prefs: SharedPreferences
    ): Int? {
        val cachedFor = prefs.getString("eclass_user_id_student", null)
        val cachedId = prefs.getInt("eclass_user_id", -1)
        if (cachedFor == studentId && cachedId > 0) {
            return cachedId
        }
        val body = postWebService(
            mapOf(
                "wstoken" to apiToken,
                "wsfunction" to "core_webservice_get_site_info",
                "moodlewsrestformat" to "json"
            )
        ) ?: return null
        val root = JSONObject(body)
        val uid = root.optInt("userid", -1)
        if (uid <= 0) return null
        prefs.edit()
            .putString("eclass_user_id_student", studentId)
            .putInt("eclass_user_id", uid)
            .apply()
        return uid
    }

    private fun postWebService(params: Map<String, String>): String? {
        val encoded = params.entries.joinToString("&") { (k, v) ->
            "${URLEncoder.encode(k, "UTF-8")}=${URLEncoder.encode(v, "UTF-8")}"
        }
        val conn = (URL("$BASE_URL/webservice/rest/server.php").openConnection() as HttpURLConnection).apply {
            requestMethod = "POST"
            doOutput = true
            connectTimeout = 15000
            readTimeout = 20000
            setRequestProperty("User-Agent", USER_AGENT)
            setRequestProperty("Content-Type", "application/x-www-form-urlencoded")
        }
        return try {
            conn.outputStream.use { it.write(encoded.toByteArray(Charsets.UTF_8)) }
            if (conn.responseCode != 200) return null
            conn.inputStream.bufferedReader(Charsets.UTF_8).use { it.readText() }
        } finally {
            conn.disconnect()
        }
    }

    private fun loginWebSession(
        username: String,
        password: String,
        cookies: MutableMap<String, String>
    ): Boolean {
        val loginPageHtml = getWithCookies("$BASE_URL/login/index.php", cookies) ?: return false
        if (!isLoginPageHtml(loginPageHtml)) return true

        val formAction = extractLoginFormAction(loginPageHtml) ?: "$BASE_URL/login/index.php"
        val payload = LinkedHashMap<String, String>()
        val inputRegex = Regex("""<input\b[^>]*>""", RegexOption.IGNORE_CASE)
        for (match in inputRegex.findAll(loginPageHtml)) {
            val tag = match.value
            val name = extractAttr(tag, "name") ?: continue
            val type = (extractAttr(tag, "type") ?: "text").lowercase(Locale.ROOT)
            if (type == "hidden" || (type == "submit" && name == "loginbutton")) {
                payload[name] = extractAttr(tag, "value") ?: ""
            }
        }
        payload["username"] = username
        payload["password"] = password
        if (!payload.containsKey("loginbutton")) {
            payload["loginbutton"] = "Log in"
        }

        val respHtml = postWithCookies(formAction, payload, cookies) ?: return false
        return !isLoginPageHtml(respHtml)
    }

    private fun getWithCookies(urlStr: String, cookies: MutableMap<String, String>): String? {
        return requestWithCookies("GET", urlStr, null, cookies)
    }

    private fun postWithCookies(
        urlStr: String,
        form: Map<String, String>,
        cookies: MutableMap<String, String>
    ): String? {
        val encoded = form.entries.joinToString("&") { (k, v) ->
            "${URLEncoder.encode(k, "UTF-8")}=${URLEncoder.encode(v, "UTF-8")}"
        }
        return requestWithCookies("POST", urlStr, encoded, cookies)
    }

    private fun requestWithCookies(
        initialMethod: String,
        initialUrl: String,
        initialBody: String?,
        cookies: MutableMap<String, String>
    ): String? {
        var currentUrl = initialUrl
        var method = initialMethod
        var body = initialBody
        for (hop in 0 until 6) {
            val conn = (URL(currentUrl).openConnection() as HttpURLConnection).apply {
                instanceFollowRedirects = false
                requestMethod = method
                connectTimeout = 15000
                readTimeout = 20000
                setRequestProperty("User-Agent", USER_AGENT)
                if (cookies.isNotEmpty()) {
                    setRequestProperty(
                        "Cookie",
                        cookies.entries.joinToString("; ") { "${it.key}=${it.value}" }
                    )
                }
                if (method == "POST" && body != null) {
                    doOutput = true
                    setRequestProperty("Content-Type", "application/x-www-form-urlencoded")
                }
            }
            try {
                if (method == "POST" && body != null) {
                    conn.outputStream.use { it.write(body.toByteArray(Charsets.UTF_8)) }
                }
                val setCookies = conn.headerFields["Set-Cookie"] ?: conn.headerFields["set-cookie"]
                if (setCookies != null) {
                    for (header in setCookies) {
                        try {
                            for (c in HttpCookie.parse(header)) {
                                if (c.value.isNotEmpty()) {
                                    cookies[c.name] = c.value
                                }
                            }
                        } catch (_: Exception) {
                        }
                    }
                }
                val code = conn.responseCode
                if (code in 300..399) {
                    val location = conn.getHeaderField("Location") ?: return null
                    currentUrl = URL(URL(currentUrl), location).toString()
                    if (code == 301 || code == 302 || code == 303) {
                        method = "GET"
                        body = null
                    }
                    continue
                }
                if (code != 200) return null
                return conn.inputStream.bufferedReader(Charsets.UTF_8).use { it.readText() }
            } finally {
                conn.disconnect()
            }
        }
        return null
    }

    private fun isLoginPageHtml(html: String): Boolean {
        if (html.contains("loginerrormessage")) return true
        return html.contains("""name="username"""") && html.contains("""name="password"""")
    }

    private fun extractLoginFormAction(html: String): String? {
        val formMatch = Regex("""<form\b[^>]*>""", RegexOption.IGNORE_CASE).find(html) ?: return null
        val raw = extractAttr(formMatch.value, "action") ?: return null
        if (raw.isEmpty()) return null
        return try {
            URL(URL("$BASE_URL/login/index.php"), raw).toString()
        } catch (_: Exception) {
            null
        }
    }

    private fun extractAttr(tag: String, attrName: String): String? {
        val doubleQ = Regex("""\b$attrName\s*=\s*"([^"]*)"""", RegexOption.IGNORE_CASE).find(tag)
        if (doubleQ != null) return doubleQ.groupValues[1]
        val singleQ = Regex("""\b$attrName\s*=\s*'([^']*)'""", RegexOption.IGNORE_CASE).find(tag)
        return singleQ?.groupValues?.get(1)
    }

    private fun parseAttendanceTotals(html: String): AttendanceTotals? {
        val tfootMatch = Regex("""<tfoot\b[^>]*>([\s\S]*?)</tfoot>""", RegexOption.IGNORE_CASE)
            .find(html) ?: return null
        val tfootText = tfootMatch.groupValues[1]
            .replace(Regex("""<[^>]+>"""), " ")
            .replace("&nbsp;", " ")
            .replace("\u00A0", " ")
            .replace(Regex("""\s+"""), " ")
        return AttendanceTotals(
            attendance = extractInt(tfootText, listOf("Attendance", "출석", "Присут")),
            absence = extractInt(tfootText, listOf("Absence", "Absent", "결석", "Отсут")),
            late = extractInt(tfootText, listOf("Late", "지각", "Опозд")),
            others = extractInt(tfootText, listOf("Others", "Other", "기타", "Проч"))
        )
    }

    private fun extractInt(text: String, keys: List<String>): Int {
        for (key in keys) {
            val m = Regex("""$key\s*:\s*(\d+)""", RegexOption.IGNORE_CASE).find(text)
            if (m != null) {
                return m.groupValues[1].toIntOrNull() ?: 0
            }
        }
        return 0
    }

    private fun cleanCourseName(raw: String): String =
        raw.replace(Regex("\\[.*?\\]"), "").trim()

    private fun formatDueTimestamp(epochSec: Long): String {
        val sdf = SimpleDateFormat("dd.MM HH:mm", Locale.getDefault())
        sdf.timeZone = TimeZone.getTimeZone("Asia/Tashkent")
        return sdf.format(Date(epochSec * 1000L))
    }

    private fun showNotification(
        notificationId: Int,
        channelId: String,
        channelName: String,
        title: String,
        body: String,
        tabIndex: Int
    ) {
        val manager = applicationContext.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                channelId,
                channelName,
                NotificationManager.IMPORTANCE_HIGH
            )
            manager.createNotificationChannel(channel)
        }

        val notification = NotificationCompat.Builder(applicationContext, channelId)
            .setSmallIcon(R.drawable.ic_stat_inha)
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(NotificationCompat.BigTextStyle().bigText(body))
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setContentIntent(WidgetDbHelper.createOpenTabIntent(applicationContext, tabIndex, notificationId))
            .setAutoCancel(true)
            .build()

        manager.notify(notificationId, notification)
    }
}

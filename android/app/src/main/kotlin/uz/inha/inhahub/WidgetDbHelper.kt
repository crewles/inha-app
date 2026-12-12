package uz.inha.inhahub

import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.res.Configuration
import android.database.sqlite.SQLiteDatabase
import org.json.JSONArray
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale
import java.util.TimeZone

data class WidgetLesson(
    val days: List<String>,
    val start: String,
    val end: String,
    val subject: String,
    val teacher: String,
    val room: String,
    val classes: List<String>,
    val cardId: String = "",
    val signature: String = ""
)

private data class WidgetCustomization(
    val id: String,
    val type: String,
    val targetCardId: String?,
    val signature: String,
    val subject: String,
    val days: List<String>,
    val start: String,
    val end: String,
    val teachers: List<String>,
    val rooms: List<String>,
    val classes: List<String>,
    val hasFieldEdits: Boolean
)

data class WidgetDeadline(
    val name: String,
    val courseName: String,
    val due: String,
    val dueTs: Long
)

data class WidgetSnapshot(
    val isRu: Boolean,
    val group: String,
    val hasConfiguredSchedule: Boolean,
    val nextLesson: WidgetLesson?,
    val nextDayCode: String?,
    val minsUntilNext: Int?,
    val todayLessons: List<WidgetLesson>,
    val todayWeekdayIdx: Int,
    val gpa: String,
    val creditsAcquired: String,
    val creditsAttempted: String,
    val activeCourseCount: Int,
    val pendingDeadlines: List<WidgetDeadline>,
    val themeMode: String = "system"
)

object WidgetDbHelper {
    private val tashkentTz = TimeZone.getTimeZone("Asia/Tashkent")
    private val dayNames = listOf("Mon", "Tue", "Wed", "Thu", "Fri")
    private val roomSuffixRegex = Regex("\\s*\\(\\d+\\)\\s*$")

    fun themedContext(context: Context, themeMode: String): Context {
        val nightBit = when (themeMode) {
            "light" -> Configuration.UI_MODE_NIGHT_NO
            "dark" -> Configuration.UI_MODE_NIGHT_YES
            else -> return context
        }
        val config = Configuration(context.resources.configuration)
        config.uiMode = (config.uiMode and Configuration.UI_MODE_NIGHT_MASK.inv()) or nightBit
        return context.createConfigurationContext(config)
    }

    fun createOpenTabIntent(context: Context, tabIndex: Int, requestCode: Int): PendingIntent {
        val intent = Intent(context, MainActivity::class.java).apply {
            putExtra("open_tab", tabIndex)
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                Intent.FLAG_ACTIVITY_CLEAR_TOP or
                Intent.FLAG_ACTIVITY_SINGLE_TOP
        }
        return PendingIntent.getActivity(
            context,
            requestCode,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }

    fun loadSnapshot(context: Context): WidgetSnapshot {
        val dbFile = context.getDatabasePath("inha_app.db")
        val nowCal = Calendar.getInstance(tashkentTz)
        val todayIdx = when (nowCal.get(Calendar.DAY_OF_WEEK)) {
            Calendar.MONDAY -> 0
            Calendar.TUESDAY -> 1
            Calendar.WEDNESDAY -> 2
            Calendar.THURSDAY -> 3
            Calendar.FRIDAY -> 4
            Calendar.SATURDAY -> 5
            Calendar.SUNDAY -> 6
            else -> 0
        }

        if (!dbFile.exists()) {
            return WidgetSnapshot(
                isRu = true,
                group = "",
                hasConfiguredSchedule = false,
                nextLesson = null,
                nextDayCode = null,
                minsUntilNext = null,
                todayLessons = emptyList(),
                todayWeekdayIdx = todayIdx,
                gpa = "",
                creditsAcquired = "",
                creditsAttempted = "",
                activeCourseCount = 0,
                pendingDeadlines = emptyList()
            )
        }

        var isRu = true
        var group = ""
        var themeMode = "system"
        val allLessons = ArrayList<WidgetLesson>()
        val customizations = ArrayList<WidgetCustomization>()
        val hiddenIds = HashSet<String>()
        val deadlines = ArrayList<WidgetDeadline>()
        var gpa = ""
        var creditsAcq = ""
        var creditsAtt = ""
        var activeCourses = 0

        try {
            val db = SQLiteDatabase.openDatabase(
                dbFile.absolutePath,
                null,
                SQLiteDatabase.OPEN_READONLY
            )
            db.use { sqlite ->
                sqlite.rawQuery("SELECT key, value FROM settings", null).use { c ->
                    while (c.moveToNext()) {
                        val k = c.getString(0) ?: continue
                        val v = c.getString(1) ?: ""
                        when (k) {
                            "language" -> isRu = (v == "ru")
                            "timetable_group" -> group = v.trim()
                            "theme_mode" -> themeMode = v.trim().ifEmpty { "system" }
                        }
                    }
                }

                try {
                    sqlite.rawQuery("SELECT assignment_id FROM hidden_assignments", null).use { c ->
                        while (c.moveToNext()) {
                            c.getString(0)?.let { hiddenIds.add(it) }
                        }
                    }
                } catch (_: Exception) {
                }

                try {
                    sqlite.rawQuery(
                        "SELECT card_id, days_json, period_start, period_end, subject, teachers_json, classes_json, classrooms_json FROM timetable_entries",
                        null
                    ).use { c ->
                        while (c.moveToNext()) {
                            val cardId = c.getString(0) ?: ""
                            val days = sanitizeDays(parseStringList(c.getString(1)))
                            val start = c.getString(2) ?: ""
                            val end = c.getString(3) ?: ""
                            val subject = c.getString(4) ?: ""
                            val teachers = parseStringList(c.getString(5))
                            val classes = parseStringList(c.getString(6))
                            val rooms = parseStringList(c.getString(7))
                                .map { it.replace(roomSuffixRegex, "").trim() }
                                .filter { it.isNotEmpty() }
                            val sig = buildSignature(subject, classes, days, start, end)
                            allLessons.add(
                                WidgetLesson(
                                    days = days,
                                    start = start,
                                    end = end,
                                    subject = subject,
                                    teacher = teachers.joinToString(", "),
                                    room = rooms.joinToString(", "),
                                    classes = classes,
                                    cardId = cardId,
                                    signature = sig
                                )
                            )
                        }
                    }
                } catch (_: Exception) {
                }

                try {
                    sqlite.rawQuery(
                        "SELECT id, type, target_card_id, signature, subject, days_json, period_start, period_end, teachers_json, classrooms_json, classes_json, has_field_edits FROM timetable_customizations ORDER BY created_at ASC, id ASC",
                        null
                    ).use { c ->
                        while (c.moveToNext()) {
                            customizations.add(
                                WidgetCustomization(
                                    id = c.getString(0) ?: "",
                                    type = c.getString(1) ?: "",
                                    targetCardId = c.getString(2),
                                    signature = c.getString(3) ?: "",
                                    subject = c.getString(4) ?: "",
                                    days = sanitizeDays(parseStringList(c.getString(5))),
                                    start = c.getString(6) ?: "",
                                    end = c.getString(7) ?: "",
                                    teachers = parseStringList(c.getString(8)),
                                    rooms = parseStringList(c.getString(9))
                                        .map { it.replace(roomSuffixRegex, "").trim() }
                                        .filter { it.isNotEmpty() },
                                    classes = parseStringList(c.getString(10)),
                                    hasFieldEdits = c.getInt(11) == 1
                                )
                            )
                        }
                    }
                } catch (_: Exception) {
                }

                try {
                    val nowSecQuery = System.currentTimeMillis() / 1000L
                    sqlite.rawQuery(
                        """
                        SELECT a.id, a.name, a.course_name, a.due, a.due_timestamp, a.status, a.grade
                        FROM assignments a
                        WHERE NOT EXISTS (SELECT 1 FROM courses WHERE is_current = 1)
                           OR EXISTS (SELECT 1 FROM courses c WHERE c.id = a.course_id AND c.is_current = 1)
                        """.trimIndent(),
                        null
                    ).use { c ->
                        while (c.moveToNext()) {
                            val id = c.getString(0) ?: continue
                            if (hiddenIds.contains(id)) continue
                            val status = (c.getString(5) ?: "").trim().lowercase()
                            val grade = (c.getString(6) ?: "").trim()
                            val isDraft = status.contains("draft") ||
                                status.contains("черновик") ||
                                status.contains("임시 저장") ||
                                status.contains("초안")
                            val isNegative = status.contains("not submitted") ||
                                status.contains("no submission") ||
                                status.contains("не сдано") ||
                                status.contains("не отправлено") ||
                                status.contains("нет ответа") ||
                                status.contains("нет отправки") ||
                                status.contains("미제출") ||
                                status.contains("제출되지") ||
                                status.contains("제출 없음") ||
                                status.contains("제출안함")
                            val submitted = grade.isNotEmpty() ||
                                (!isDraft && !isNegative && (
                                    status.contains("submitted") ||
                                    status.contains("сдано") ||
                                    status.contains("отправлено") ||
                                    status.contains("graded") ||
                                    status.contains("оценено") ||
                                    status.contains("제출 완료") ||
                                    status.contains("제출완료") ||
                                    status.contains("제출됨") ||
                                    status.contains("채점 완료") ||
                                    status.contains("채점완료")
                                ))
                            if (submitted) continue
                            deadlines.add(
                                WidgetDeadline(
                                    name = c.getString(1) ?: "",
                                    courseName = c.getString(2) ?: "",
                                    due = c.getString(3) ?: "",
                                    dueTs = c.getLong(4)
                                )
                            )
                        }
                    }
                    deadlines.sortWith { a, b ->
                        val aUp = a.dueTs >= nowSecQuery
                        val bUp = b.dueTs >= nowSecQuery
                        val aGroup = when {
                            aUp -> 0
                            a.dueTs > 0 -> 1
                            else -> 2
                        }
                        val bGroup = when {
                            bUp -> 0
                            b.dueTs > 0 -> 1
                            else -> 2
                        }
                        if (aGroup != bGroup) {
                            aGroup.compareTo(bGroup)
                        } else when (aGroup) {
                            0 -> a.dueTs.compareTo(b.dueTs)
                            1 -> b.dueTs.compareTo(a.dueTs)
                            else -> a.name.compareTo(b.name)
                        }
                    }
                } catch (_: Exception) {
                }

                try {
                    sqlite.rawQuery("SELECT value FROM ins_meta WHERE key = 'gpa_info' LIMIT 1", null).use { c ->
                        if (c.moveToFirst()) {
                            val rawJson = c.getString(0) ?: "{}"
                            val obj = JSONObject(rawJson)
                            gpa = formatGpa(obj.optString("gpa", ""))
                            creditsAcq = formatCredits(obj.optString("credits_acquired", ""))
                            creditsAtt = formatCredits(obj.optString("credits_attempted", ""))
                        }
                    }
                } catch (_: Exception) {
                }

                try {
                    sqlite.rawQuery("SELECT COUNT(*) FROM courses WHERE is_current = 1", null).use { c ->
                        if (c.moveToFirst()) {
                            activeCourses = c.getInt(0)
                        }
                    }
                } catch (_: Exception) {
                }
            }
        } catch (_: Exception) {
        }

        val groupLessons = resolveEffectiveLessons(allLessons, group, customizations)
        val hasConfiguredSchedule = group.isNotEmpty() || customizations.isNotEmpty()

        val isWeekday = todayIdx in 0..4
        val todayCode = if (isWeekday) dayNames[todayIdx] else ""
        val todayLessons = if (isWeekday) {
            groupLessons.filter { it.days.contains(todayCode) }
                .sortedBy { parseMinutes(it.start) ?: Int.MAX_VALUE }
        } else {
            emptyList()
        }

        val (nextLesson, nextDayCode, minsUntil) = findNextLesson(groupLessons, nowCal)

        return WidgetSnapshot(
            isRu = isRu,
            group = group,
            hasConfiguredSchedule = hasConfiguredSchedule,
            nextLesson = nextLesson,
            nextDayCode = nextDayCode,
            minsUntilNext = minsUntil,
            todayLessons = todayLessons,
            todayWeekdayIdx = todayIdx,
            gpa = gpa,
            creditsAcquired = creditsAcq,
            creditsAttempted = creditsAtt,
            activeCourseCount = activeCourses,
            pendingDeadlines = deadlines,
            themeMode = themeMode
        )
    }

    private fun sanitizeDays(rawDays: List<String>): List<String> {
        val set = LinkedHashSet<String>()
        for (d in rawDays) {
            val clean = d.trim()
            if (dayNames.contains(clean)) {
                set.add(clean)
            }
        }
        return set.sortedBy { dayNames.indexOf(it) }
    }

    private fun buildSignature(
        subject: String,
        classes: List<String>,
        days: List<String>,
        start: String,
        end: String
    ): String {
        val subj = subject.trim().lowercase().replace(Regex("\\s+"), " ")
        val cls = classes.map { it.trim().lowercase() }.filter { it.isNotEmpty() }.sorted()
        val cleanDays = sanitizeDays(days)
        return "$subj|${cls.joinToString(",")}|${cleanDays.joinToString(",")}|${start.trim()}|${end.trim()}"
    }

    private fun matchesCustomization(c: WidgetCustomization, lesson: WidgetLesson): Boolean {
        if (!c.targetCardId.isNullOrEmpty() && c.targetCardId == lesson.cardId) {
            return true
        }
        return c.signature.isNotEmpty() && c.signature == lesson.signature
    }

    private fun resolveEffectiveLessons(
        allLessons: List<WidgetLesson>,
        group: String,
        customizations: List<WidgetCustomization>
    ): List<WidgetLesson> {
        val byCardId = HashMap<String, WidgetLesson>(allLessons.size)
        val bySignature = HashMap<String, WidgetLesson>(allLessons.size)
        for (l in allLessons) {
            if (l.cardId.isNotEmpty()) byCardId[l.cardId] = l
            if (l.signature.isNotEmpty() && !bySignature.containsKey(l.signature)) {
                bySignature[l.signature] = l
            }
        }

        val hides = customizations.filter { it.type == "hide" }
        val overrides = customizations.filter { it.type == "override" }
        val imports = customizations.filter { it.type == "import" }
        val customs = customizations.filter { it.type == "custom" }

        val groupLower = group.trim().lowercase()
        val baseLessons = if (groupLower.isEmpty()) {
            emptyList()
        } else {
            allLessons.filter { l -> l.classes.any { it.trim().lowercase() == groupLower } }
        }

        val result = ArrayList<WidgetLesson>()
        val activeCardIds = HashSet<String>()
        val activeSignatures = HashSet<String>()

        for (l in baseLessons) {
            if (hides.any { matchesCustomization(it, l) }) continue
            val ov = overrides.firstOrNull { matchesCustomization(it, l) }
            if (ov != null) {
                if (ov.days.isNotEmpty()) {
                    result.add(
                        WidgetLesson(
                            days = ov.days,
                            start = ov.start,
                            end = ov.end,
                            subject = ov.subject,
                            teacher = ov.teachers.joinToString(", "),
                            room = ov.rooms.joinToString(", "),
                            classes = l.classes,
                            cardId = l.cardId,
                            signature = l.signature
                        )
                    )
                    if (l.cardId.isNotEmpty()) activeCardIds.add(l.cardId)
                    if (l.signature.isNotEmpty()) activeSignatures.add(l.signature)
                }
            } else if (l.days.isNotEmpty()) {
                result.add(l)
                if (l.cardId.isNotEmpty()) activeCardIds.add(l.cardId)
                if (l.signature.isNotEmpty()) activeSignatures.add(l.signature)
            }
        }

        for (imp in imports) {
            val live = (!imp.targetCardId.isNullOrEmpty()).let { hasId ->
                if (hasId) byCardId[imp.targetCardId] else null
            } ?: if (imp.signature.isNotEmpty()) bySignature[imp.signature] else null

            val liveSig = live?.signature ?: imp.signature
            val isDuplicate = live != null &&
                ((live.cardId.isNotEmpty() && activeCardIds.contains(live.cardId)) ||
                    (liveSig.isNotEmpty() && activeSignatures.contains(liveSig)))

            if (isDuplicate) {
                if (imp.hasFieldEdits && imp.days.isNotEmpty() && live != null) {
                    val idx = result.indexOfFirst {
                        (live.cardId.isNotEmpty() && it.cardId == live.cardId) ||
                            (liveSig.isNotEmpty() && it.signature == liveSig)
                    }
                    if (idx >= 0) {
                        result[idx] = WidgetLesson(
                            days = imp.days,
                            start = imp.start,
                            end = imp.end,
                            subject = imp.subject,
                            teacher = imp.teachers.joinToString(", "),
                            room = imp.rooms.joinToString(", "),
                            classes = result[idx].classes,
                            cardId = live.cardId,
                            signature = liveSig
                        )
                    }
                }
                continue
            }

            if (live != null && !imp.hasFieldEdits) {
                if (live.days.isEmpty()) continue
                result.add(live)
                if (live.cardId.isNotEmpty()) activeCardIds.add(live.cardId)
                if (liveSig.isNotEmpty()) activeSignatures.add(liveSig)
            } else {
                if (imp.days.isEmpty()) continue
                val cid = live?.cardId ?: imp.targetCardId ?: imp.id
                result.add(
                    WidgetLesson(
                        days = imp.days,
                        start = imp.start,
                        end = imp.end,
                        subject = imp.subject,
                        teacher = imp.teachers.joinToString(", "),
                        room = imp.rooms.joinToString(", "),
                        classes = live?.classes ?: imp.classes,
                        cardId = cid,
                        signature = liveSig
                    )
                )
                if (cid.isNotEmpty()) activeCardIds.add(cid)
                if (liveSig.isNotEmpty()) activeSignatures.add(liveSig)
            }
        }

        for (c in customs) {
            if (c.days.isEmpty()) continue
            result.add(
                WidgetLesson(
                    days = c.days,
                    start = c.start,
                    end = c.end,
                    subject = c.subject,
                    teacher = c.teachers.joinToString(", "),
                    room = c.rooms.joinToString(", "),
                    classes = emptyList(),
                    cardId = c.id,
                    signature = ""
                )
            )
        }

        return result
    }

    private fun findNextLesson(
        groupLessons: List<WidgetLesson>,
        nowCal: Calendar
    ): Triple<WidgetLesson?, String?, Int?> {
        if (groupLessons.isEmpty()) return Triple(null, null, null)

        val nowMinutes = nowCal.get(Calendar.HOUR_OF_DAY) * 60 + nowCal.get(Calendar.MINUTE)
        val wd = nowCal.get(Calendar.DAY_OF_WEEK)
        if (wd in Calendar.MONDAY..Calendar.FRIDAY) {
            val todayCode = dayNames[wd - Calendar.MONDAY]
            val todayList = groupLessons.filter { it.days.contains(todayCode) }
                .sortedBy { parseMinutes(it.start) ?: Int.MAX_VALUE }
            for (l in todayList) {
                val startMins = parseMinutes(l.start) ?: continue
                if (startMins > nowMinutes) {
                    return Triple(l, todayCode, startMins - nowMinutes)
                }
            }
        }

        val probe = nowCal.clone() as Calendar
        for (delta in 1..7) {
            probe.add(Calendar.DAY_OF_YEAR, 1)
            val d = probe.get(Calendar.DAY_OF_WEEK)
            if (d in Calendar.MONDAY..Calendar.FRIDAY) {
                val code = dayNames[d - Calendar.MONDAY]
                val dayList = groupLessons.filter { it.days.contains(code) }
                    .sortedBy { parseMinutes(it.start) ?: Int.MAX_VALUE }
                if (dayList.isNotEmpty()) {
                    return Triple(dayList.first(), code, null)
                }
            }
        }
        return Triple(null, null, null)
    }

    private fun parseMinutes(hhmm: String): Int? {
        val parts = hhmm.split(":")
        if (parts.size != 2) return null
        val h = parts[0].toIntOrNull() ?: return null
        val m = parts[1].toIntOrNull() ?: return null
        return h * 60 + m
    }

    private fun parseStringList(raw: String?): List<String> {
        if (raw.isNullOrEmpty()) return emptyList()
        return try {
            val arr = JSONArray(raw)
            val out = ArrayList<String>(arr.length())
            for (i in 0 until arr.length()) {
                out.add(arr.optString(i, ""))
            }
            out
        } catch (_: Exception) {
            emptyList()
        }
    }

    private fun formatGpa(raw: String): String {
        val clean = raw.trim()
        if (clean.isEmpty()) return ""
        val num = clean.replace(',', '.').toDoubleOrNull() ?: return clean
        return String.format(Locale.US, "%.2f", num)
    }

    private fun formatCredits(raw: String): String {
        val clean = raw.trim()
        if (clean.isEmpty()) return ""
        val num = clean.replace(',', '.').toDoubleOrNull() ?: return clean
        return if (num == num.toLong().toDouble()) {
            num.toLong().toString()
        } else {
            String.format(Locale.US, "%.1f", num)
        }
    }

    fun formatClassesCount(count: Int, isRu: Boolean): String {
        if (!isRu) return if (count == 1) "1 class" else "$count classes"
        val m100 = count % 100
        val m10 = count % 10
        return when {
            m100 in 11..14 -> "$count пар"
            m10 == 1 -> "$count пара"
            m10 in 2..4 -> "$count пары"
            else -> "$count пар"
        }
    }

    fun formatCoursesCount(count: Int, isRu: Boolean): String {
        if (!isRu) return if (count == 1) "1 course" else "$count courses"
        val m100 = count % 100
        val m10 = count % 10
        return when {
            m100 in 11..14 -> "$count курсов"
            m10 == 1 -> "$count курс"
            m10 in 2..4 -> "$count курса"
            else -> "$count курсов"
        }
    }

    fun formatDueCount(count: Int, isRu: Boolean): String {
        if (count == 0) return if (isRu) "Готово" else "Done"
        return if (isRu) "$count активн." else "$count due"
    }

    fun formatShortDue(dueTs: Long, fallback: String, isRu: Boolean): String {
        if (dueTs <= 0L) return fallback
        val dueCal = Calendar.getInstance(tashkentTz).apply {
            timeInMillis = dueTs * 1000L
            set(Calendar.HOUR_OF_DAY, 0)
            set(Calendar.MINUTE, 0)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }
        val todayCal = Calendar.getInstance(tashkentTz).apply {
            set(Calendar.HOUR_OF_DAY, 0)
            set(Calendar.MINUTE, 0)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }
        val diffDays = ((dueCal.timeInMillis - todayCal.timeInMillis) / 86_400_000L).toInt()
        return when {
            diffDays == 0 -> if (isRu) "Сегодня" else "Today"
            diffDays == 1 -> if (isRu) "Завтра" else "Tomorrow"
            diffDays in 2..6 -> if (isRu) "${diffDays}д" else "${diffDays}d"
            else -> {
                val fmt = SimpleDateFormat(if (isRu) "dd.MM" else "MMM d", Locale.US)
                fmt.timeZone = tashkentTz
                fmt.format(Date(dueTs * 1000L))
            }
        }
    }
}

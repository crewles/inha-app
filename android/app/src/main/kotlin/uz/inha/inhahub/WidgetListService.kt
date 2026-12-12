package uz.inha.inhahub

import android.content.Context
import android.content.Intent
import android.view.View
import android.widget.RemoteViews
import android.widget.RemoteViewsService
import androidx.core.content.ContextCompat

class WidgetListService : RemoteViewsService() {
    override fun onGetViewFactory(intent: Intent): RemoteViewsFactory {
        val kind = intent.getStringExtra(EXTRA_KIND) ?: KIND_DEADLINES
        return Factory(applicationContext, kind)
    }

    private class Factory(
        private val context: Context,
        private val kind: String
    ) : RemoteViewsFactory {
        private var snap: WidgetSnapshot? = null

        override fun onCreate() {}

        override fun onDataSetChanged() {
            snap = WidgetDbHelper.loadSnapshot(context)
        }

        override fun onDestroy() {}

        override fun getCount(): Int {
            val current = snap ?: return 0
            return when (kind) {
                KIND_SCHEDULE -> current.todayLessons.size
                else -> current.pendingDeadlines.size
            }
        }

        override fun getViewAt(position: Int): RemoteViews {
            val current = snap ?: return RemoteViews(
                context.packageName,
                if (kind == KIND_SCHEDULE) R.layout.widget_schedule_item else R.layout.widget_deadline_item
            )
            val tc = WidgetDbHelper.themedContext(context, current.themeMode)
            return if (kind == KIND_SCHEDULE) {
                buildScheduleRow(tc, current, position)
            } else {
                buildDeadlineRow(tc, current, position)
            }
        }

        private fun buildDeadlineRow(
            tc: Context,
            current: WidgetSnapshot,
            position: Int
        ): RemoteViews {
            val views = RemoteViews(context.packageName, R.layout.widget_deadline_item)
            val item = current.pendingDeadlines.getOrNull(position) ?: return views
            views.setTextViewText(R.id.tv_title, item.name)
            views.setTextViewText(R.id.tv_course, item.courseName)
            views.setTextColor(R.id.tv_title, ContextCompat.getColor(tc, R.color.widget_on_surface))
            views.setTextColor(R.id.tv_course, ContextCompat.getColor(tc, R.color.widget_on_surface_variant))

            val nowSec = System.currentTimeMillis() / 1000L
            val diff = item.dueTs - nowSec
            val (dueText, barRes, pillRes, pillFg) = when {
                item.dueTs <= 0L -> Quad("—", R.drawable.widget_bar_normal, R.drawable.widget_due_pill_normal, R.color.widget_due_normal_fg)
                diff < 0 -> Quad(if (current.isRu) "Просрочено" else "Overdue", R.drawable.widget_bar_urgent, R.drawable.widget_due_pill_urgent, R.color.widget_due_urgent_fg)
                diff < 86400 -> Quad(if (current.isRu) "Сегодня" else "Today", R.drawable.widget_bar_urgent, R.drawable.widget_due_pill_urgent, R.color.widget_due_urgent_fg)
                diff < 3 * 86400 -> Quad("${diff / 86400}${if (current.isRu) "д" else "d"}", R.drawable.widget_bar_soon, R.drawable.widget_due_pill_soon, R.color.widget_due_soon_fg)
                else -> Quad(item.due, R.drawable.widget_bar_normal, R.drawable.widget_due_pill_normal, R.color.widget_due_normal_fg)
            }
            views.setImageViewResource(R.id.bar_status, barRes)
            views.setTextViewText(R.id.tv_due, dueText)
            views.setInt(R.id.tv_due, "setBackgroundResource", pillRes)
            views.setTextColor(R.id.tv_due, ContextCompat.getColor(tc, pillFg))
            views.setOnClickFillInIntent(R.id.row_container, Intent())
            return views
        }

        private fun buildScheduleRow(
            tc: Context,
            current: WidgetSnapshot,
            position: Int
        ): RemoteViews {
            val views = RemoteViews(context.packageName, R.layout.widget_schedule_item)
            val lesson = current.todayLessons.getOrNull(position) ?: return views
            views.setTextViewText(R.id.tv_start, lesson.start)
            views.setTextViewText(R.id.tv_end, lesson.end)
            views.setTextViewText(R.id.tv_subject, lesson.subject)
            views.setTextViewText(R.id.tv_teacher, lesson.teacher)
            views.setTextColor(R.id.tv_start, ContextCompat.getColor(tc, R.color.widget_on_surface))
            views.setTextColor(R.id.tv_end, ContextCompat.getColor(tc, R.color.widget_on_surface_variant))
            views.setTextColor(R.id.tv_subject, ContextCompat.getColor(tc, R.color.widget_on_surface))
            views.setTextColor(R.id.tv_teacher, ContextCompat.getColor(tc, R.color.widget_on_surface_variant))
            if (lesson.room.isNotEmpty()) {
                views.setViewVisibility(R.id.tv_room, View.VISIBLE)
                views.setTextViewText(R.id.tv_room, lesson.room)
                views.setTextColor(R.id.tv_room, ContextCompat.getColor(tc, R.color.widget_on_surface))
            } else {
                views.setViewVisibility(R.id.tv_room, View.GONE)
            }
            views.setOnClickFillInIntent(R.id.row_container, Intent())
            return views
        }

        override fun getLoadingView(): RemoteViews? = null
        override fun getViewTypeCount(): Int = 1
        override fun getItemId(position: Int): Long = position.toLong()
        override fun hasStableIds(): Boolean = false

        private data class Quad<A, B, C, D>(val first: A, val second: B, val third: C, val fourth: D)
    }

    companion object {
        const val EXTRA_KIND = "widget_list_kind"
        const val KIND_DEADLINES = "deadlines"
        const val KIND_SCHEDULE = "schedule"
    }
}

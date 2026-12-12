package uz.inha.inhahub

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.view.View
import android.widget.RemoteViews
import androidx.core.content.ContextCompat

class TodayScheduleWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        val snap = WidgetDbHelper.loadSnapshot(context)
        for (id in appWidgetIds) {
            appWidgetManager.updateAppWidget(id, buildViews(context, snap, id))
            appWidgetManager.notifyAppWidgetViewDataChanged(id, R.id.widget_list)
        }
    }

    companion object {
        private val ruDays = listOf(
            "Понедельник", "Вторник", "Среда", "Четверг", "Пятница", "Суббота", "Воскресенье"
        )
        private val enDays = listOf(
            "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"
        )

        fun updateAll(context: Context) {
            val mgr = AppWidgetManager.getInstance(context)
            val ids = mgr.getAppWidgetIds(ComponentName(context, TodayScheduleWidgetProvider::class.java))
            if (ids.isEmpty()) return
            val snap = WidgetDbHelper.loadSnapshot(context)
            for (id in ids) {
                mgr.updateAppWidget(id, buildViews(context, snap, id))
                mgr.notifyAppWidgetViewDataChanged(id, R.id.widget_list)
            }
        }

        private fun buildViews(context: Context, snap: WidgetSnapshot, appWidgetId: Int): RemoteViews {
            val tc = WidgetDbHelper.themedContext(context, snap.themeMode)
            val views = RemoteViews(context.packageName, R.layout.widget_today_schedule)
            val openPending = WidgetDbHelper.createOpenTabIntent(context, 0, 2002)
            views.setOnClickPendingIntent(R.id.widget_root, openPending)
            views.setPendingIntentTemplate(R.id.widget_list, openPending)

            val dayTitle = if (snap.isRu) {
                ruDays.getOrElse(snap.todayWeekdayIdx) { "Сегодня" }
            } else {
                enDays.getOrElse(snap.todayWeekdayIdx) { "Today" }
            }
            views.setTextViewText(R.id.tv_header, dayTitle)
            views.setTextColor(R.id.tv_header, ContextCompat.getColor(tc, R.color.widget_on_surface))

            if (snap.group.isNotEmpty()) {
                views.setViewVisibility(R.id.tv_group, View.VISIBLE)
                views.setTextViewText(R.id.tv_group, snap.group)
                views.setTextColor(R.id.tv_group, ContextCompat.getColor(tc, R.color.widget_on_surface_variant))
            } else {
                views.setViewVisibility(R.id.tv_group, View.GONE)
            }

            val lessons = snap.todayLessons
            views.setTextViewText(
                R.id.tv_count_pill,
                WidgetDbHelper.formatClassesCount(lessons.size, snap.isRu)
            )
            views.setTextColor(R.id.tv_count_pill, ContextCompat.getColor(tc, R.color.widget_on_primary_container))

            if (lessons.isEmpty()) {
                views.setViewVisibility(R.id.empty_container, View.VISIBLE)
                views.setViewVisibility(R.id.widget_list, View.GONE)
                views.setTextViewText(
                    R.id.tv_empty,
                    if (!snap.hasConfiguredSchedule) {
                        if (snap.isRu) "Группа не выбрана" else "No group selected"
                    } else {
                        if (snap.isRu) "Пар нет" else "No classes today"
                    }
                )
                views.setTextViewText(
                    R.id.tv_empty_sub,
                    if (!snap.hasConfiguredSchedule) {
                        if (snap.isRu) "Откройте расписание в приложении" else "Open timetable in app"
                    } else {
                        if (snap.isRu) "Отдыхайте — день свободен" else "Enjoy your free day"
                    }
                )
                views.setTextColor(R.id.tv_empty, ContextCompat.getColor(tc, R.color.widget_on_surface))
                views.setTextColor(R.id.tv_empty_sub, ContextCompat.getColor(tc, R.color.widget_on_surface_variant))
            } else {
                views.setViewVisibility(R.id.empty_container, View.GONE)
                views.setViewVisibility(R.id.widget_list, View.VISIBLE)

                val adapterIntent = Intent(context, WidgetListService::class.java).apply {
                    putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, appWidgetId)
                    putExtra(WidgetListService.EXTRA_KIND, WidgetListService.KIND_SCHEDULE)
                    data = Uri.parse(toUri(Intent.URI_INTENT_SCHEME))
                }
                views.setRemoteAdapter(R.id.widget_list, adapterIntent)
            }
            return views
        }
    }
}

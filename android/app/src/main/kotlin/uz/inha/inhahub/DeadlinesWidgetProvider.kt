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

class DeadlinesWidgetProvider : AppWidgetProvider() {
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
        fun updateAll(context: Context) {
            val mgr = AppWidgetManager.getInstance(context)
            val ids = mgr.getAppWidgetIds(ComponentName(context, DeadlinesWidgetProvider::class.java))
            if (ids.isEmpty()) return
            val snap = WidgetDbHelper.loadSnapshot(context)
            for (id in ids) {
                mgr.updateAppWidget(id, buildViews(context, snap, id))
                mgr.notifyAppWidgetViewDataChanged(id, R.id.widget_list)
            }
        }

        private fun buildViews(context: Context, snap: WidgetSnapshot, appWidgetId: Int): RemoteViews {
            val tc = WidgetDbHelper.themedContext(context, snap.themeMode)
            val views = RemoteViews(context.packageName, R.layout.widget_deadlines)
            val openPending = WidgetDbHelper.createOpenTabIntent(context, 1, 2003)
            views.setOnClickPendingIntent(R.id.widget_root, openPending)
            views.setPendingIntentTemplate(R.id.widget_list, openPending)

            views.setTextViewText(R.id.tv_header, if (snap.isRu) "Дедлайны" else "Deadlines")
            views.setTextColor(R.id.tv_header, ContextCompat.getColor(tc, R.color.widget_on_surface))

            val count = snap.pendingDeadlines.size
            if (count == 0) {
                views.setViewVisibility(R.id.tv_pending_pill, View.GONE)
                views.setViewVisibility(R.id.empty_container, View.VISIBLE)
                views.setViewVisibility(R.id.widget_list, View.GONE)
                views.setTextViewText(
                    R.id.tv_empty,
                    if (snap.isRu) "Всё сдано" else "All caught up"
                )
                views.setTextViewText(
                    R.id.tv_empty_sub,
                    if (snap.isRu) "Активных дедлайнов нет" else "No pending assignments"
                )
                views.setTextColor(R.id.tv_empty, ContextCompat.getColor(tc, R.color.widget_on_surface))
                views.setTextColor(R.id.tv_empty_sub, ContextCompat.getColor(tc, R.color.widget_on_surface_variant))
            } else {
                views.setViewVisibility(R.id.tv_pending_pill, View.VISIBLE)
                views.setTextViewText(
                    R.id.tv_pending_pill,
                    if (snap.isRu) "$count актив." else "$count due"
                )
                views.setTextColor(R.id.tv_pending_pill, ContextCompat.getColor(tc, R.color.widget_pill_error_fg))
                views.setViewVisibility(R.id.empty_container, View.GONE)
                views.setViewVisibility(R.id.widget_list, View.VISIBLE)

                val adapterIntent = Intent(context, WidgetListService::class.java).apply {
                    putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, appWidgetId)
                    putExtra(WidgetListService.EXTRA_KIND, WidgetListService.KIND_DEADLINES)
                    data = Uri.parse(toUri(Intent.URI_INTENT_SCHEME))
                }
                views.setRemoteAdapter(R.id.widget_list, adapterIntent)
            }
            return views
        }
    }
}

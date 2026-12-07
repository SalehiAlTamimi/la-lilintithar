package com.lalilintithar.app

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.net.Uri
import android.os.Bundle
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetPlugin
import es.antonborri.home_widget.HomeWidgetProvider
import org.json.JSONArray
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/**
 * Home-screen favorites. Renders the snapshot the Flutter app saves.
 * Relative times match `waitAgo` in lib/data/wait_store.dart.
 * This provider does not read Firestore.
 */
class FavoritesWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        for (id in appWidgetIds) {
            render(context, appWidgetManager, id, widgetData)
        }
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle,
    ) {
        render(context, appWidgetManager, appWidgetId, HomeWidgetPlugin.getData(context))
    }

    private fun render(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        widgetData: SharedPreferences,
    ) {
        val views = RemoteViews(context.packageName, R.layout.favorites_widget)
        views.setInt(R.id.widget_root, "setLayoutDirection", View.LAYOUT_DIRECTION_RTL)
        views.setOnClickPendingIntent(R.id.widget_root, launch(context, openUri()))

        val snapshot = widgetData.getString(SNAPSHOT_KEY, null)?.let { raw ->
            runCatching { JSONObject(raw) }.getOrNull()
        }
        val state = snapshot?.optString("state").orEmpty().ifEmpty { "missing" }
        val places = snapshot?.optJSONArray("places") ?: JSONArray()
        val showList = state == "ready" && places.length() > 0
        val options = appWidgetManager.getAppWidgetOptions(appWidgetId)
        val minWidth = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH)
        val minHeight = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT)
        val slots = when {
            minWidth in 1..199 -> 1
            minHeight >= 280 -> 5
            else -> 4
        }
        val shown = if (showList) minOf(slots, places.length()) else 0

        if (showList) {
            views.setViewVisibility(R.id.widget_message, View.GONE)
        } else {
            views.setViewVisibility(R.id.widget_message, View.VISIBLE)
            views.setTextViewText(
                R.id.widget_message,
                when (state) {
                    "signedOut" -> "سجّل الدخول لعرض مفضلاتك"
                    "empty", "ready" -> "لا توجد أماكن مفضلة بعد"
                    else -> "افتح التطبيق لتحديث المفضلات"
                },
            )
        }

        val now = System.currentTimeMillis()
        for (index in rows.indices) {
            val row = rows[index]
            if (index >= shown) {
                views.setViewVisibility(row.row, View.GONE)
                continue
            }
            val place = places.optJSONObject(index) ?: JSONObject()
            views.setViewVisibility(row.row, View.VISIBLE)
            views.setTextViewText(row.name, place.optString("title"))
            val label = place.optString("waitLabel")
            val updated = if (place.isNull("updatedAt")) 0L else place.optLong("updatedAt")
            val stale = updated > 0L && label.isNotEmpty() && now - updated > STALE_AFTER_MS
            views.setTextViewText(row.wait, if (label.isEmpty()) "لا يوجد تحديث" else label)
            views.setTextColor(row.wait, context.getColor(if (stale) R.color.widget_muted else R.color.widget_green_dark))
            val ago = if (updated <= 0L) "" else waitAgo(updated, now)
            views.setTextViewText(row.ago, if (stale && ago.isNotEmpty()) "$ago · قد لا يكون محدثاً" else ago)
            if (stale) views.setTextColor(row.ago, context.getColor(R.color.widget_muted))
            val id = place.optString("id")
            val uri = if (id.isEmpty()) openUri() else placeUri(id)
            views.setOnClickPendingIntent(row.row, launch(context, uri))
        }

        val extra = if (showList) places.length() - shown else 0
        if (extra > 0) {
            views.setViewVisibility(R.id.widget_more, View.VISIBLE)
            views.setTextViewText(R.id.widget_more, if (extra == 1) "ومكان آخر" else "و$extra غيرها")
        } else {
            views.setViewVisibility(R.id.widget_more, View.GONE)
        }

        val refreshedAt = snapshot?.optLong("refreshedAt") ?: 0L
        if (refreshedAt > 0L) {
            views.setViewVisibility(R.id.widget_footer, View.VISIBLE)
            views.setTextViewText(R.id.widget_footer, lastUpdatedLabel(refreshedAt))
        } else {
            views.setViewVisibility(R.id.widget_footer, View.GONE)
        }

        appWidgetManager.updateAppWidget(appWidgetId, views)
    }

    private fun launch(context: Context, uri: Uri): PendingIntent {
        return HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java, uri)
    }

    private data class Row(val row: Int, val name: Int, val wait: Int, val ago: Int)

    companion object {
        private const val SNAPSHOT_KEY = "favorites_snapshot"
        private const val STALE_AFTER_MS = 2L * 60L * 60L * 1000L

        private val rows = arrayOf(
            Row(R.id.place_row_0, R.id.place_name_0, R.id.place_wait_0, R.id.place_ago_0),
            Row(R.id.place_row_1, R.id.place_name_1, R.id.place_wait_1, R.id.place_ago_1),
            Row(R.id.place_row_2, R.id.place_name_2, R.id.place_wait_2, R.id.place_ago_2),
            Row(R.id.place_row_3, R.id.place_name_3, R.id.place_wait_3, R.id.place_ago_3),
            Row(R.id.place_row_4, R.id.place_name_4, R.id.place_wait_4, R.id.place_ago_4),
        )

        private fun openUri(): Uri = Uri.parse("lalilintithar://open?homeWidget=1")

        private fun placeUri(id: String): Uri =
            Uri.parse("lalilintithar://place?homeWidget=1&id=${Uri.encode(id)}")
    }
}

private fun waitAgo(updatedMillis: Long, nowMillis: Long): String {
    val minutes = ((nowMillis - updatedMillis) / 60000L).coerceAtLeast(0L).toInt()
    if (minutes < 1) return "قبل أقل من دقيقة"
    if (minutes < 60) return "قبل $minutes ${arabicUnit(minutes, "دقيقة", "دقيقتين", "دقائق", "دقيقة")}"
    val hours = minutes / 60
    if (hours < 24) return "قبل $hours ${arabicUnit(hours, "ساعة", "ساعتين", "ساعات", "ساعة")}"
    val days = hours / 24
    return "قبل $days ${arabicUnit(days, "يوم", "يومين", "أيام", "يوماً")}"
}

private fun arabicUnit(count: Int, one: String, two: String, few: String, many: String): String {
    if (count == 1) return one
    if (count == 2) return two
    if (count in 3..10) return few
    return many
}

private fun lastUpdatedLabel(millis: Long): String {
    val clock = SimpleDateFormat("h:mm a", Locale.US).format(Date(millis))
        .replace("AM", "ص")
        .replace("PM", "م")
    return "آخر تحديث $clock"
}

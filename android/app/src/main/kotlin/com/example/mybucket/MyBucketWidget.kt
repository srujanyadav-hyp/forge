package com.example.mybucket

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.net.Uri
import android.util.Log
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetBackgroundIntent
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider
import org.json.JSONArray
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.TimeZone

class MyBucketWidget : HomeWidgetProvider() {

    companion object {
        private const val TAG = "MyBucketWidget"
        private const val MAX_ROWS = 2
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        val action = intent.action
        Log.d(TAG, "onReceive action=$action")
        if (action == Intent.ACTION_DATE_CHANGED ||
            action == Intent.ACTION_TIMEZONE_CHANGED ||
            action == Intent.ACTION_TIME_CHANGED ||
            action == Intent.ACTION_BOOT_COMPLETED ||
            action == Intent.ACTION_LOCALE_CHANGED
        ) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(
                ComponentName(context, MyBucketWidget::class.java)
            )
            if (ids.isNotEmpty()) {
                val updateIntent = Intent(context, MyBucketWidget::class.java).apply {
                    setAction(AppWidgetManager.ACTION_APPWIDGET_UPDATE)
                    putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, ids)
                }
                context.sendBroadcast(updateIntent)
            }
        }
    }

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        val todayKey = currentDayKey()
        val rawJson = widgetData.getString("data_$todayKey", null)
        Log.d(
            TAG,
            "onUpdate ids=${appWidgetIds.toList()} todayKey=$todayKey jsonLen=${rawJson?.length ?: 0}"
        )

        appWidgetIds.forEach { widgetId ->
            try {
                val views = RemoteViews(context.packageName, R.layout.mybucket_widget)
                render(context, views, todayKey, rawJson)
                appWidgetManager.updateAppWidget(widgetId, views)
            } catch (e: Exception) {
                Log.e(TAG, "render failed for widgetId=$widgetId", e)
            }
        }
    }

    private fun render(
        context: Context,
        views: RemoteViews,
        todayKey: String,
        rawJson: String?
    ) {
        var done = 0
        var total = 0
        var percent = 0
        var streak = 0
        val tasks: MutableList<TaskRow> = mutableListOf()

        if (!rawJson.isNullOrEmpty()) {
            try {
                val obj = JSONObject(rawJson)
                done = obj.optInt("done", 0)
                total = obj.optInt("total", 0)
                percent = obj.optInt("percent", 0)
                streak = obj.optInt("streak", 0)
                val arr = obj.optJSONArray("tasks") ?: JSONArray()
                for (i in 0 until arr.length()) {
                    val t = arr.getJSONObject(i)
                    tasks.add(
                        TaskRow(
                            id = t.optString("id"),
                            title = t.optString("title"),
                            status = t.optString("status", "pending"),
                            time = t.optString("time", ""),
                            isAvoid = t.optBoolean("isAvoid", false)
                        )
                    )
                }
            } catch (e: Exception) {
                Log.e(TAG, "JSON parse failed", e)
            }
        }

        // ─── HERO ────────────────────────────────────────────────
        views.setTextViewText(R.id.widget_streak_num, streak.toString())
        views.setTextViewText(
            R.id.widget_streak_label,
            if (streak == 1) "DAY STREAK" else "DAY STREAK"
        )
        views.setTextViewText(R.id.widget_count, "$done/$total")
        views.setTextViewText(R.id.widget_count_label, "TODAY")

        views.setProgressBar(R.id.widget_progress, 100, percent, false)

        // ─── TASK ROWS ───────────────────────────────────────────
        // Show next pending tasks first; fall back to completed if no pending.
        val pending = tasks.filter { it.status != "done" }
        val completed = tasks.filter { it.status == "done" }
        val display = (pending + completed).take(MAX_ROWS)
        val hiddenCount = tasks.size - display.size

        val rowIds = intArrayOf(R.id.widget_row_1, R.id.widget_row_2)
        val circleIds = intArrayOf(R.id.widget_circle_1, R.id.widget_circle_2)
        val markIds = intArrayOf(R.id.widget_mark_1, R.id.widget_mark_2)
        val titleIds = intArrayOf(R.id.widget_task_1, R.id.widget_task_2)
        val timeIds = intArrayOf(R.id.widget_time_1, R.id.widget_time_2)

        for (i in 0 until MAX_ROWS) {
            if (i < display.size) {
                val row = display[i]
                views.setViewVisibility(rowIds[i], View.VISIBLE)
                views.setTextViewText(titleIds[i], row.title)
                views.setTextViewText(timeIds[i], row.time)
                views.setViewVisibility(
                    timeIds[i],
                    if (row.time.isEmpty()) View.GONE else View.VISIBLE
                )

                val (cardBg, circleDrawable, mark) = when {
                    row.status == "done" -> Triple(
                        R.drawable.widget_task_card_done,
                        R.drawable.widget_circle_done,
                        "✓"
                    )
                    row.status == "missed" && row.isAvoid -> Triple(
                        R.drawable.widget_task_card_avoid,
                        R.drawable.widget_circle_avoid,
                        "✕"
                    )
                    row.status == "missed" -> Triple(
                        R.drawable.widget_task_card_missed,
                        R.drawable.widget_circle_missed,
                        "✕"
                    )
                    row.isAvoid -> Triple(
                        R.drawable.widget_task_card_avoid,
                        R.drawable.widget_circle_avoid,
                        "✓"
                    )
                    else -> Triple(
                        R.drawable.widget_task_card,
                        R.drawable.widget_circle_pending,
                        ""
                    )
                }
                views.setInt(rowIds[i], "setBackgroundResource", cardBg)
                views.setImageViewResource(circleIds[i], circleDrawable)
                views.setTextViewText(markIds[i], mark)

                // For "done" rows, mute title color and strike-through.
                if (row.status == "done") {
                    views.setTextColor(titleIds[i], 0xFF9AA3B2.toInt())
                    // STRIKE_THRU_TEXT_FLAG (0x10) | ANTI_ALIAS_FLAG (0x01)
                    views.setInt(titleIds[i], "setPaintFlags", 0x11)
                } else {
                    views.setTextColor(titleIds[i], 0xFFF3F5FA.toInt())
                    views.setInt(titleIds[i], "setPaintFlags", 0x01)
                }

                val toggleUri = Uri.parse(
                    "mybucket://toggle?id=${Uri.encode(row.id)}&day=$todayKey"
                )
                val togglePending: PendingIntent =
                    HomeWidgetBackgroundIntent.getBroadcast(context, toggleUri)
                views.setOnClickPendingIntent(rowIds[i], togglePending)
            } else {
                views.setViewVisibility(rowIds[i], View.GONE)
            }
        }

        // ─── FOOTER ──────────────────────────────────────────────
        if (hiddenCount > 0) {
            views.setViewVisibility(R.id.widget_more, View.VISIBLE)
            views.setTextViewText(R.id.widget_more, "+ $hiddenCount more  →")
        } else {
            views.setViewVisibility(R.id.widget_more, View.GONE)
        }

        if (tasks.isEmpty()) {
            views.setViewVisibility(R.id.widget_empty, View.VISIBLE)
        } else {
            views.setViewVisibility(R.id.widget_empty, View.GONE)
        }

        // ─── TAP TARGETS ─────────────────────────────────────────
        val openIntent: PendingIntent = HomeWidgetLaunchIntent.getActivity(
            context,
            MainActivity::class.java,
            Uri.parse("mybucket://home")
        )
        // Tap on hero (streak + count) → open app.
        views.setOnClickPendingIntent(R.id.widget_hero, openIntent)
        // Tap on "+N more" → open app.
        views.setOnClickPendingIntent(R.id.widget_more, openIntent)
        // Tap on empty state → open app.
        views.setOnClickPendingIntent(R.id.widget_empty, openIntent)
    }

    private fun currentDayKey(): String {
        val fmt = SimpleDateFormat("yyyy-MM-dd", Locale.US)
        fmt.timeZone = TimeZone.getDefault()
        return fmt.format(Date())
    }

    private data class TaskRow(
        val id: String,
        val title: String,
        val status: String,
        val time: String,
        val isAvoid: Boolean
    )
}

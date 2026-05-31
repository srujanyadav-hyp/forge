package com.example.mybucket

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.graphics.BitmapFactory
import android.net.Uri
import android.util.Log
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider
import java.text.NumberFormat
import java.util.Locale

/**
 * Renders the "life in weeks" widget. The 4,680-dot grid is too dense to
 * paint with native RemoteViews, so the Flutter side renders it to a PNG
 * (path stored under `life_widget_image_path`) and we load that bitmap
 * into a single ImageView.
 */
class LifeWidget : HomeWidgetProvider() {

    companion object {
        private const val TAG = "LifeWidget"
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        val action = intent.action
        if (action == Intent.ACTION_DATE_CHANGED ||
            action == Intent.ACTION_TIMEZONE_CHANGED ||
            action == Intent.ACTION_TIME_CHANGED ||
            action == Intent.ACTION_BOOT_COMPLETED ||
            action == Intent.ACTION_LOCALE_CHANGED
        ) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(
                ComponentName(context, LifeWidget::class.java)
            )
            if (ids.isNotEmpty()) {
                val updateIntent = Intent(context, LifeWidget::class.java).apply {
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
        appWidgetIds.forEach { widgetId ->
            try {
                val views = RemoteViews(context.packageName, R.layout.forge_life_widget)
                render(context, views, widgetData)
                appWidgetManager.updateAppWidget(widgetId, views)
            } catch (e: Exception) {
                Log.e(TAG, "render failed for widgetId=$widgetId", e)
            }
        }
    }

    private fun render(
        context: Context,
        views: RemoteViews,
        widgetData: SharedPreferences
    ) {
        val hasBirthDate = widgetData.getBoolean("life_widget_has_birth_date", false)
        val weeksLived = widgetData.getInt("life_widget_weeks_lived", 0)
        val weeksRemaining = widgetData.getInt("life_widget_weeks_remaining", 0)
        val imagePath = widgetData.getString("life_widget_image_path", null)

        val fmt = NumberFormat.getInstance(Locale.getDefault())

        if (hasBirthDate) {
            views.setViewVisibility(R.id.life_widget_grid, View.VISIBLE)
            views.setViewVisibility(R.id.life_widget_empty, View.GONE)
            views.setTextViewText(R.id.life_widget_lived, fmt.format(weeksLived))
            views.setTextViewText(R.id.life_widget_remaining, fmt.format(weeksRemaining))

            if (imagePath != null) {
                try {
                    val bitmap = BitmapFactory.decodeFile(imagePath)
                    if (bitmap != null) {
                        views.setImageViewBitmap(R.id.life_widget_grid, bitmap)
                    }
                } catch (e: Exception) {
                    Log.e(TAG, "failed to load grid bitmap from $imagePath", e)
                }
            }
        } else {
            views.setViewVisibility(R.id.life_widget_grid, View.GONE)
            views.setViewVisibility(R.id.life_widget_empty, View.VISIBLE)
            views.setTextViewText(R.id.life_widget_lived, "—")
            views.setTextViewText(R.id.life_widget_remaining, "—")
        }

        // Tap anywhere on the widget → open app.
        val openIntent: PendingIntent = HomeWidgetLaunchIntent.getActivity(
            context,
            MainActivity::class.java,
            Uri.parse("mybucket://life")
        )
        views.setOnClickPendingIntent(R.id.life_widget_root, openIntent)
    }
}

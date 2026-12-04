package com.example.fitme

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.net.Uri
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/**
 * Home-screen widget: today's calories left, protein, and one-tap Scan / Chat.
 *
 * The app writes pre-formatted strings (see lib/core/launch/home_widget_sync.dart)
 * so this class only lays them out. If the saved day isn't today (the app
 * hasn't run since midnight), it shows a fresh day instead of yesterday's.
 */
class FitMeWidgetProvider : HomeWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val today = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())
        val fresh = widgetData.getString("date", null) == today
        val target = widgetData.getString("kcal_target", null)

        val left: String
        val line: String
        val protein: String
        val progress: Int
        if (target == null) {
            left = "—"
            line = "Open FitMe to set up"
            protein = ""
            progress = 0
        } else if (fresh) {
            left = widgetData.getString("kcal_left", "0") ?: "0"
            line = widgetData.getString("kcal_line", "") ?: ""
            protein = widgetData.getString("protein_line", "") ?: ""
            progress = widgetData.getString("progress", "0")?.toIntOrNull() ?: 0
        } else {
            left = target
            line = "0 / $target kcal"
            protein = widgetData.getString("protein_empty", "") ?: ""
            progress = 0
        }

        for (id in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.fitme_widget).apply {
                setTextViewText(R.id.widget_kcal_left, left)
                setTextViewText(R.id.widget_kcal_line, line)
                setTextViewText(R.id.widget_protein, protein)
                setProgressBar(R.id.widget_progress, 100, progress.coerceIn(0, 100), false)

                setOnClickPendingIntent(
                    R.id.widget_root,
                    launch(context, "home"),
                )
                setOnClickPendingIntent(
                    R.id.widget_scan,
                    launch(context, "scan"),
                )
                setOnClickPendingIntent(
                    R.id.widget_chat,
                    launch(context, "chat"),
                )
            }
            appWidgetManager.updateAppWidget(id, views)
        }
    }

    /**
     * Opens the app at fitme://<target>. Built here rather than with the
     * plugin's HomeWidgetLaunchIntent, which sets a background-start option
     * that Android 15 rejects when the PendingIntent is created, crashing the
     * widget. The action is the one the plugin listens for, so taps still
     * reach Dart through HomeWidget.widgetClicked.
     */
    private fun launch(context: Context, target: String): PendingIntent {
        val intent = Intent(context, MainActivity::class.java).apply {
            action = LAUNCH_ACTION
            data = Uri.parse("fitme://$target")
        }
        return PendingIntent.getActivity(
            context,
            target.hashCode(),
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    private companion object {
        const val LAUNCH_ACTION = "es.antonborri.home_widget.action.LAUNCH"
    }
}

package ru.kiwitext.app

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.graphics.BitmapFactory
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

abstract class BaseKiwiWidgetProvider : HomeWidgetProvider() {
    abstract val type: String

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        appWidgetIds.forEach { widgetId ->
            val views = RemoteViews(context.packageName, R.layout.kiwi_widget)
            val launch = HomeWidgetLaunchIntent.getActivity(
                context,
                MainActivity::class.java,
            )
            views.setOnClickPendingIntent(R.id.widget_container, launch)

            val imagePath = widgetData.getString("${type}_widget_image", null)
            val bitmap = imagePath?.let { BitmapFactory.decodeFile(it) }
            if (bitmap != null) {
                views.setImageViewBitmap(R.id.widget_image, bitmap)
                views.setViewVisibility(R.id.widget_image, View.VISIBLE)
                views.setViewVisibility(R.id.widget_fallback, View.GONE)
            } else {
                views.setViewVisibility(R.id.widget_image, View.GONE)
                views.setViewVisibility(R.id.widget_fallback, View.VISIBLE)
                views.setTextViewText(
                    R.id.widget_title,
                    widgetData.getString("${type}_widget_title", null) ?: "KiwiText",
                )
                views.setTextViewText(
                    R.id.widget_subtitle,
                    widgetData.getString("${type}_widget_subtitle", null)
                        ?: "Добавьте виджет в приложении",
                )
            }
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}

class NotesWidgetProvider : BaseKiwiWidgetProvider() {
    override val type = "notes"
}

class TextsWidgetProvider : BaseKiwiWidgetProvider() {
    override val type = "texts"
}

class RemindersWidgetProvider : BaseKiwiWidgetProvider() {
    override val type = "reminders"
}

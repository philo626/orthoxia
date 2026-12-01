package com.orthodox.app.orthodox_app

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews

class OrthodoxiaCompanionWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (appWidgetId in appWidgetIds) {
            updateSingleWidget(context, appWidgetManager, appWidgetId)
        }
    }

    companion object {
        const val PREFS_NAME = "orthodoxia_home_widget_v1"

        fun saveAndRefresh(
            context: Context,
            headline: String,
            arrowPrayer: String,
            streakLabel: String,
            verse: String,
            verseRef: String,
            milestone: String,
            progressPct: Int,
            copticBadge: String = "تقويم الكنيسة القبطية الأرثوذكسية ☦"
        ) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            prefs.edit()
                .putString("headline", headline)
                .putString("arrowPrayer", arrowPrayer)
                .putString("streakLabel", streakLabel)
                .putString("verse", verse)
                .putString("verseRef", verseRef)
                .putString("milestone", milestone)
                .putString("copticBadge", copticBadge)
                .putInt("progressPct", progressPct.coerceIn(0, 100))
                .apply()

            val manager = AppWidgetManager.getInstance(context)
            val component = ComponentName(context, OrthodoxiaCompanionWidgetProvider::class.java)
            val ids = manager.getAppWidgetIds(component)
            for (id in ids) {
                updateSingleWidget(context, manager, id)
            }
        }

        private fun updateSingleWidget(
            context: Context,
            appWidgetManager: AppWidgetManager,
            appWidgetId: Int
        ) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val headline = prefs.getString("headline", "وسط الدوشة... اطلب سلامه")
                ?: "وسط الدوشة... اطلب سلامه"
            val arrowPrayer = prefs.getString("arrowPrayer", "قول في سرك: يا رب املأ قلبي سلام")
                ?: "قول في سرك: يا رب املأ قلبي سلام"
            val streakLabel = prefs.getString("streakLabel", "ابدأ النهاردة")
                ?: "ابدأ النهاردة"
            val verse = prefs.getString(
                "verse",
                "«قريب هو الرب لكل الذين يدعونه بالحق» — صلاة سهمية في سرك توصله في ثانية"
            ) ?: "«قريب هو الرب لكل الذين يدعونه بالحق»"
            val verseRef = prefs.getString("verseRef", "مزمور ١٤٥ : ١٨") ?: "مزمور ١٤٥ : ١٨"
            val milestone = prefs.getString("milestone", "ابدأ أول يوم في نوتتك الروحية النهاردة")
                ?: "ابدأ أول يوم في نوتتك الروحية النهاردة"
            val copticBadge = prefs.getString("copticBadge", "تقويم الكنيسة القبطية الأرثوذكسية ☦")
                ?: "تقويم الكنيسة القبطية الأرثوذكسية ☦"
            val progressPct = prefs.getInt("progressPct", 14).coerceIn(5, 100)

            val views = RemoteViews(context.packageName, R.layout.orthodoxia_companion_widget)
            views.setTextViewText(R.id.widget_coptic_badge, copticBadge)
            views.setTextViewText(R.id.widget_headline, headline)
            views.setTextViewText(R.id.widget_arrow_prayer, arrowPrayer)
            views.setTextViewText(R.id.widget_streak_value, "$streakLabel 🔥")
            views.setTextViewText(R.id.widget_verse, verse)
            views.setTextViewText(R.id.widget_verse_ref, "— $verseRef —")
            views.setTextViewText(R.id.widget_milestone, milestone)
            views.setProgressBar(R.id.widget_progress, 100, progressPct, false)

            val launchIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val pendingIntent = PendingIntent.getActivity(
                context,
                appWidgetId,
                launchIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.widget_root, pendingIntent)

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}

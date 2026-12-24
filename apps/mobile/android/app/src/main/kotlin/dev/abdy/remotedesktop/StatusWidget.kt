package dev.abdy.remotedesktop

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.view.View
import android.widget.RemoteViews
import org.json.JSONException
import org.json.JSONObject

/**
 * Home-screen widget: state of the chosen PC and two macro buttons (FR-43).
 *
 * It has no connection of its own. The app stores what to show, already translated, and the
 * widget only draws it, so the text always says when the state was last known.
 */
class StatusWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        ids.forEach { manager.updateAppWidget(it, buildViews(context)) }
    }

    companion object {
        private const val PREFS = "status_widget"
        private const val KEY = "content"

        fun update(context: Context, content: String?) {
            val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            prefs.edit().apply { if (content == null) remove(KEY) else putString(KEY, content) }.apply()
            val manager = AppWidgetManager.getInstance(context)
            manager.updateAppWidget(ComponentName(context, StatusWidget::class.java), buildViews(context))
        }

        private fun buildViews(context: Context): RemoteViews {
            val views = RemoteViews(context.packageName, R.layout.status_widget)
            val content = read(context)
            if (content == null) {
                views.setOnClickPendingIntent(R.id.widget_root, action(context, 0, null, null))
                views.setInt(R.id.widget_dot, "setColorFilter", context.getColor(R.color.offline))
                return views
            }
            val hostId = content.optString("hostId")
            val online = content.optBoolean("online")
            views.setTextViewText(R.id.widget_title, content.optString("title"))
            views.setTextViewText(R.id.widget_status, content.optString("status"))
            views.setInt(
                R.id.widget_dot,
                "setColorFilter",
                context.getColor(if (online) R.color.accent else R.color.offline),
            )
            views.setOnClickPendingIntent(R.id.widget_root, action(context, 0, hostId, null))
            val macros = content.optJSONArray("macros")
            val count = macros?.length() ?: 0
            views.setViewVisibility(R.id.widget_actions, if (count > 0) View.VISIBLE else View.GONE)
            listOf(R.id.widget_macro_1, R.id.widget_macro_2).forEachIndexed { index, id ->
                val macro = macros?.optJSONObject(index)
                views.setViewVisibility(id, if (macro == null) View.INVISIBLE else View.VISIBLE)
                if (macro != null) {
                    views.setTextViewText(id, macro.optString("name"))
                    views.setOnClickPendingIntent(
                        id,
                        action(context, index + 1, hostId, macro.optString("id")),
                    )
                }
            }
            return views
        }

        private fun read(context: Context): JSONObject? {
            val text = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getString(KEY, null)
            return try {
                text?.let(::JSONObject)
            } catch (_: JSONException) {
                null
            }
        }

        private fun action(context: Context, slot: Int, hostId: String?, macroId: String?): PendingIntent {
            val intent = Intent(context, WidgetActionActivity::class.java)
                // Intents that differ only in extras would share one PendingIntent.
                .setData(Uri.fromParts("widget", "$slot", null))
                .putExtra(WidgetActionActivity.EXTRA_HOST, hostId)
                .putExtra(WidgetActionActivity.EXTRA_MACRO, macroId)
            return PendingIntent.getActivity(
                context,
                slot,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
        }
    }
}

package net.balkay.matematik

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver
import java.time.DateTimeException
import java.time.LocalDateTime
import java.time.ZoneId
import java.time.ZonedDateTime
import org.json.JSONArray
import org.json.JSONException

/**
 * Telefon açılınca ve uygulama güncellenince hatırlatmaları yeniden kurar. Eklentinin alıcısı, telefon kapalıyken
 * zamanı geçmiş olanları da kurar; Android bunları o anda, gece bile, üst üste gösterir. Geçmişler önce kayıttan
 * çıkarılır, gerisini eklenti yapar.
 */
class HatirlatmaAlicisi : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action !in EYLEMLER) return
        // Eklentinin kayıt yeri (FlutterLocalNotificationsPlugin.SCHEDULED_NOTIFICATIONS)
        val kayit = context.getSharedPreferences("scheduled_notifications", Context.MODE_PRIVATE)
        kayit.getString("scheduled_notifications", null)?.let {
            // Eklenti hemen ardından okur; apply() bellekte anında geçerlidir
            kayit.edit().putString("scheduled_notifications", gelecektekiler(it, ZonedDateTime.now())).apply()
        }
        ScheduledNotificationBootReceiver().onReceive(context, intent)
    }

    companion object {
        private val EYLEMLER = setOf(
            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_MY_PACKAGE_REPLACED,
            "android.intent.action.QUICKBOOT_POWERON",
            "com.htc.intent.action.QUICKBOOT_POWERON",
        )

        /** Zamanı okunamayan kayıt elenmez: eklentinin biçimi değişirse hatırlatmalar kaybolmasın */
        fun gelecektekiler(liste: String, simdi: ZonedDateTime): String = try {
            val eski = JSONArray(liste)
            val yeni = JSONArray()
            for (i in 0 until eski.length()) {
                val b = eski.getJSONObject(i)
                val zaman = try {
                    LocalDateTime.parse(b.getString("scheduledDateTime")).atZone(ZoneId.of(b.getString("timeZoneName")))
                } catch (_: DateTimeException) {
                    null
                } catch (_: JSONException) {
                    null
                }
                if (zaman == null || zaman.isAfter(simdi)) yeni.put(b)
            }
            yeni.toString()
        } catch (_: JSONException) {
            liste
        }
    }
}

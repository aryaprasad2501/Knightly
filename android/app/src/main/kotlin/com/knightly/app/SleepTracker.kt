package com.knightly.app

import android.Manifest
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import com.google.android.gms.location.ActivityRecognition
import com.google.android.gms.location.SleepSegmentEvent
import com.google.android.gms.location.SleepSegmentRequest
import org.json.JSONArray
import org.json.JSONObject

/// Automatic sleep detection with Google's Sleep API (Play services): Android
/// estimates when the person slept from the phone's motion and light sensors,
/// on the device. Segments arrive in [SleepReceiver] (also when Knightly is
/// closed) and wait in private SharedPreferences until the app imports them.
/// Nothing leaves the phone.
object SleepTracker {
    private const val PREFS = "knightly_sleep"
    private const val KEY_ENABLED = "enabled"
    private const val KEY_PENDING = "pending"
    private const val REQUEST_CODE = 7301

    private fun prefs(context: Context) = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    fun hasPermission(context: Context): Boolean =
        Build.VERSION.SDK_INT < Build.VERSION_CODES.Q ||
            context.checkSelfPermission(Manifest.permission.ACTIVITY_RECOGNITION) == PackageManager.PERMISSION_GRANTED

    fun isEnabled(context: Context): Boolean = prefs(context).getBoolean(KEY_ENABLED, false)

    private fun pendingIntent(context: Context): PendingIntent {
        var flags = PendingIntent.FLAG_UPDATE_CURRENT
        // The Sleep API fills the intent in, so it must be mutable (Android 12+).
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) flags = flags or PendingIntent.FLAG_MUTABLE
        return PendingIntent.getBroadcast(context, REQUEST_CODE, Intent(context, SleepReceiver::class.java), flags)
    }

    /// Starts (or renews) sleep updates; [done] gets null on success or a reason.
    fun start(context: Context, done: (String?) -> Unit) {
        if (!hasPermission(context)) return done("permission")
        try {
            ActivityRecognition.getClient(context)
                .requestSleepSegmentUpdates(pendingIntent(context), SleepSegmentRequest.getDefaultSleepSegmentRequest())
                .addOnSuccessListener {
                    prefs(context).edit().putBoolean(KEY_ENABLED, true).apply()
                    done(null)
                }
                .addOnFailureListener { done(it.message ?: "unavailable") }
        } catch (e: SecurityException) {
            done("permission")
        }
    }

    fun stop(context: Context) {
        prefs(context).edit().putBoolean(KEY_ENABLED, false).apply()
        try {
            ActivityRecognition.getClient(context).removeSleepSegmentUpdates(pendingIntent(context))
        } catch (_: Exception) {
            // Nothing registered.
        }
    }

    /// Keeps new segments until the app takes them.
    fun store(context: Context, events: List<SleepSegmentEvent>) {
        val p = prefs(context)
        val pending = JSONArray(p.getString(KEY_PENDING, "[]"))
        for (e in events) {
            pending.put(
                JSONObject()
                    .put("start", e.startTimeMillis)
                    .put("end", e.endTimeMillis)
                    .put("status", e.status),
            )
        }
        p.edit().putString(KEY_PENDING, pending.toString()).apply()
    }

    /// The waiting segments, removed from storage: [{start, end, status}].
    fun take(context: Context): List<Map<String, Any>> {
        val p = prefs(context)
        val pending = JSONArray(p.getString(KEY_PENDING, "[]"))
        p.edit().putString(KEY_PENDING, "[]").apply()
        return (0 until pending.length()).map { i ->
            val o = pending.getJSONObject(i)
            mapOf("start" to o.getLong("start"), "end" to o.getLong("end"), "status" to o.getInt("status"))
        }
    }
}

/// Receives sleep segments from Play services, and renews the request after
/// a restart (Android forgets it on reboot).
class SleepReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == Intent.ACTION_BOOT_COMPLETED) {
            if (SleepTracker.isEnabled(context)) SleepTracker.start(context) {}
            return
        }
        if (SleepSegmentEvent.hasEvents(intent)) {
            SleepTracker.store(context, SleepSegmentEvent.extractEvents(intent))
        }
    }
}

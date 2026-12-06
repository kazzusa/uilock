package com.example.uilock

import android.content.Context
import org.json.JSONArray
import java.time.Instant
import java.time.LocalDate
import java.time.LocalDateTime
import java.time.LocalTime
import java.time.ZoneId

data class NativeSession(
    val id: String,
    val name: String,
    val start: Int,
    val end: Int,
    val days: Set<Int>,
    val enabled: Boolean,
    val skipUntil: Long,
)

data class Occurrence(val session: NativeSession, val startMillis: Long, val endMillis: Long)

// The same rules are in lib/services/session_checker.dart. Change both together.
class SessionStore(context: Context) {
    private val prefs =
        context.applicationContext.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    fun save(json: String, warningMinutes: Int, armed: Boolean) {
        prefs.edit()
            .putString(KEY_SESSIONS, json)
            .putInt(KEY_WARNING, warningMinutes)
            .putBoolean(KEY_ARMED, armed)
            .apply()
    }

    val warningMinutes: Int get() = prefs.getInt(KEY_WARNING, 5)

    var lastActiveId: String?
        get() = prefs.getString(KEY_LAST_ID, null)
        private set(value) = prefs.edit().putString(KEY_LAST_ID, value).apply()

    var lastActiveName: String?
        get() = prefs.getString(KEY_LAST_NAME, null)
        private set(value) = prefs.edit().putString(KEY_LAST_NAME, value).apply()

    fun rememberActive(occurrence: Occurrence?) {
        lastActiveId = occurrence?.session?.id
        lastActiveName = occurrence?.session?.name
    }

    var lastWarnedStart: Long
        get() = prefs.getLong(KEY_WARNED, 0L)
        set(value) = prefs.edit().putLong(KEY_WARNED, value).apply()

    var normalLauncher: String?
        get() = prefs.getString(KEY_LAUNCHER, null)
        set(value) = prefs.edit().putString(KEY_LAUNCHER, value).apply()

    fun sessions(): List<NativeSession> {
        if (!prefs.getBoolean(KEY_ARMED, false)) return emptyList()
        val raw = prefs.getString(KEY_SESSIONS, null) ?: return emptyList()
        return try {
            val array = JSONArray(raw)
            List(array.length()) { i ->
                val o = array.getJSONObject(i)
                val days = o.getJSONArray("days")
                NativeSession(
                    id = o.getString("id"),
                    name = o.optString("name", "Session"),
                    start = o.getInt("start"),
                    end = o.getInt("end"),
                    days = (0 until days.length()).map { days.getInt(it) }.toSet(),
                    enabled = o.optBoolean("enabled", true),
                    skipUntil = o.optLong("skipUntil", 0L),
                )
            }
        } catch (e: Exception) {
            emptyList()
        }
    }

    fun activeAt(nowMillis: Long): Occurrence? {
        for (session in sessions()) {
            if (!session.enabled || nowMillis < session.skipUntil) continue
            for (occurrence in occurrences(session, nowMillis)) {
                if (nowMillis >= occurrence.startMillis && nowMillis < occurrence.endMillis) {
                    return occurrence
                }
            }
        }
        return null
    }

    fun nextStart(nowMillis: Long): Occurrence? =
        sessions()
            .filter { it.enabled }
            .flatMap { occurrences(it, nowMillis) }
            .filter { it.startMillis > nowMillis }
            .minByOrNull { it.startMillis }

    fun nextEventAt(nowMillis: Long): Long? {
        val warnMs = warningMinutes * 60_000L
        var best: Long? = null
        fun consider(t: Long) {
            if (t > nowMillis && (best == null || t < best!!)) best = t
        }
        for (session in sessions()) {
            if (!session.enabled) continue
            consider(session.skipUntil)
            for (o in occurrences(session, nowMillis)) {
                if (warnMs > 0) consider(o.startMillis - warnMs)
                consider(o.startMillis)
                consider(o.endMillis)
            }
        }
        return best
    }

    companion object {
        private const val PREFS = "uilock_sessions"
        private const val KEY_SESSIONS = "sessions"
        private const val KEY_WARNING = "warning_minutes"
        private const val KEY_ARMED = "armed"
        private const val KEY_LAST_ID = "last_active_id"
        private const val KEY_LAST_NAME = "last_active_name"
        private const val KEY_WARNED = "last_warned_start"
        private const val KEY_LAUNCHER = "normal_launcher"

        fun occurrences(session: NativeSession, nowMillis: Long): List<Occurrence> {
            if (session.start == session.end || session.days.isEmpty()) return emptyList()
            val zone = ZoneId.systemDefault()
            val today = Instant.ofEpochMilli(nowMillis).atZone(zone).toLocalDate()
            val length =
                if (session.end > session.start) session.end - session.start
                else session.end + 24 * 60 - session.start

            val result = ArrayList<Occurrence>()
            for (offset in -1L..7L) {
                val date: LocalDate = today.plusDays(offset)
                val day = date.dayOfWeek.value % 7
                if (day !in session.days) continue
                val start = LocalDateTime.of(
                    date, LocalTime.of(session.start / 60, session.start % 60)
                ).atZone(zone)
                val end = start.plusMinutes(length.toLong())
                result.add(
                    Occurrence(session, start.toInstant().toEpochMilli(), end.toInstant().toEpochMilli())
                )
            }
            return result
        }
    }
}

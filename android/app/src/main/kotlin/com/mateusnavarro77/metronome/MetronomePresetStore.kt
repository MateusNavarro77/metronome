package com.mateusnavarro77.metronome

import android.content.ContentValues
import android.content.Context
import android.database.Cursor
import android.database.sqlite.SQLiteDatabase
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.TimeZone

data class PresetRecord(
    val id: String,
    val name: String,
    val bpm: Int,
    val timeSignatureNumerator: Int,
    val timeSignatureDenominator: Int,
    val subdivision: String,
    val isAccentEnabled: Boolean,
    val isFavorite: Boolean,
    val note: String,
    val createdAt: String,
    val updatedAt: String,
) {
    val timeSignatureLabel: String
        get() = "$timeSignatureNumerator/$timeSignatureDenominator"
}

sealed interface PresetLookupResult {
    data class Found(val preset: PresetRecord) : PresetLookupResult
    data object NotFound : PresetLookupResult
    data class Ambiguous(val candidates: List<PresetRecord>) : PresetLookupResult
}

/**
 * Direct SQLite helper reading/writing `metronome.db` with the exact schema
 * defined in `lib/data/services/database/migrations/migration_v1.dart`.
 */
class MetronomePresetStore(private val context: Context) {

    private fun openOrCreateDatabase(): SQLiteDatabase {
        val dbFile = context.getDatabasePath(DATABASE_NAME)
        dbFile.parentFile?.mkdirs()
        val db = SQLiteDatabase.openOrCreateDatabase(dbFile, null)
        ensureSchema(db)
        return db
    }

    private fun ensureSchema(db: SQLiteDatabase) {
        db.execSQL("PRAGMA foreign_keys = ON")
        val version = db.version
        if (version >= DATABASE_VERSION) return

        db.beginTransaction()
        try {
            db.execSQL(
                """
                CREATE TABLE IF NOT EXISTS presets (
                    id TEXT PRIMARY KEY,
                    name TEXT NOT NULL,
                    bpm INTEGER NOT NULL,
                    time_signature_numerator INTEGER NOT NULL,
                    time_signature_denominator INTEGER NOT NULL,
                    subdivision TEXT NOT NULL,
                    is_accent_enabled INTEGER NOT NULL,
                    is_favorite INTEGER NOT NULL,
                    note TEXT NOT NULL,
                    created_at TEXT NOT NULL,
                    updated_at TEXT NOT NULL
                )
                """.trimIndent(),
            )
            db.execSQL(
                """
                CREATE TABLE IF NOT EXISTS setlists (
                    id TEXT PRIMARY KEY,
                    name TEXT NOT NULL,
                    position INTEGER NOT NULL,
                    created_at TEXT NOT NULL,
                    updated_at TEXT NOT NULL
                )
                """.trimIndent(),
            )
            db.execSQL(
                """
                CREATE TABLE IF NOT EXISTS setlist_presets (
                    id INTEGER PRIMARY KEY AUTOINCREMENT,
                    setlist_id TEXT NOT NULL,
                    preset_id TEXT NOT NULL,
                    position INTEGER NOT NULL,
                    FOREIGN KEY (setlist_id) REFERENCES setlists(id) ON DELETE CASCADE,
                    FOREIGN KEY (preset_id) REFERENCES presets(id) ON DELETE CASCADE
                )
                """.trimIndent(),
            )
            db.execSQL("CREATE INDEX IF NOT EXISTS idx_setlists_position ON setlists(position)")
            db.execSQL(
                "CREATE INDEX IF NOT EXISTS idx_setlist_presets_setlist_position " +
                    "ON setlist_presets(setlist_id, position)",
            )
            db.execSQL(
                "CREATE INDEX IF NOT EXISTS idx_setlist_presets_preset_id " +
                    "ON setlist_presets(preset_id)",
            )
            db.version = DATABASE_VERSION
            db.setTransactionSuccessful()
        } finally {
            db.endTransaction()
        }
    }

    fun listPresets(query: String? = null): List<PresetRecord> {
        val db = openOrCreateDatabase()
        return db.use { database ->
            val trimmed = query?.trim()?.lowercase(Locale.ROOT).orEmpty()
            val all = mutableListOf<PresetRecord>()
            database.query(
                TABLE_PRESETS,
                null,
                null,
                null,
                null,
                null,
                "is_favorite DESC, LOWER(name) ASC, created_at ASC, id ASC",
            ).use { cursor ->
                while (cursor.moveToNext()) {
                    val record = cursor.toPresetRecord()
                    if (trimmed.isEmpty() ||
                        record.name.lowercase(Locale.ROOT).contains(trimmed)
                    ) {
                        all.add(record)
                    }
                }
            }
            all
        }
    }

    fun findPresetByName(name: String): PresetLookupResult {
        val normalized = name.trim().lowercase(Locale.ROOT)
        if (normalized.isEmpty()) return PresetLookupResult.NotFound

        val presets = listPresets()
        val exactMatches = presets.filter {
            it.name.trim().lowercase(Locale.ROOT) == normalized
        }
        if (exactMatches.size == 1) {
            return PresetLookupResult.Found(exactMatches.first())
        }
        if (exactMatches.size > 1) {
            return PresetLookupResult.Ambiguous(exactMatches)
        }

        val partialMatches = presets.filter {
            it.name.lowercase(Locale.ROOT).contains(normalized)
        }
        return when (partialMatches.size) {
            0 -> PresetLookupResult.NotFound
            1 -> PresetLookupResult.Found(partialMatches.first())
            else -> PresetLookupResult.Ambiguous(partialMatches)
        }
    }

    fun createPreset(
        name: String,
        bpm: Int,
        timeSignatureNumerator: Int,
        timeSignatureDenominator: Int,
        subdivision: String,
        isAccentEnabled: Boolean,
        isFavorite: Boolean,
        note: String,
    ): PresetRecord {
        val db = openOrCreateDatabase()
        return db.use { database ->
            val nowMicros = System.currentTimeMillis() * 1000L
            val timestamp = iso8601UtcNow()
            val trimmedName = name.trim()
            val trimmedNote = note.trim()
            val id = "preset_${nowMicros}_af"

            val values = ContentValues().apply {
                put("id", id)
                put("name", trimmedName)
                put("bpm", bpm)
                put("time_signature_numerator", timeSignatureNumerator)
                put("time_signature_denominator", timeSignatureDenominator)
                put("subdivision", subdivision)
                put("is_accent_enabled", if (isAccentEnabled) 1 else 0)
                put("is_favorite", if (isFavorite) 1 else 0)
                put("note", trimmedNote)
                put("created_at", timestamp)
                put("updated_at", timestamp)
            }
            database.insertOrThrow(TABLE_PRESETS, null, values)

            PresetRecord(
                id = id,
                name = trimmedName,
                bpm = bpm,
                timeSignatureNumerator = timeSignatureNumerator,
                timeSignatureDenominator = timeSignatureDenominator,
                subdivision = subdivision,
                isAccentEnabled = isAccentEnabled,
                isFavorite = isFavorite,
                note = trimmedNote,
                createdAt = timestamp,
                updatedAt = timestamp,
            )
        }
    }

    private fun Cursor.toPresetRecord(): PresetRecord {
        val rawDenominator = getIntOrDefault("time_signature_denominator", 4)
        val denominator = when (rawDenominator) {
            2, 4, 8, 16 -> rawDenominator
            else -> 4
        }
        val rawSubdivision = getStringOrDefault("subdivision", "none")
        val subdivision = if (rawSubdivision in VALID_SUBDIVISIONS) rawSubdivision else "none"
        return PresetRecord(
            id = getStringOrDefault("id", ""),
            name = getStringOrDefault("name", ""),
            bpm = getIntOrDefault("bpm", 120).coerceIn(30, 300),
            timeSignatureNumerator = getIntOrDefault("time_signature_numerator", 4).coerceIn(1, 16),
            timeSignatureDenominator = denominator,
            subdivision = subdivision,
            isAccentEnabled = getIntOrDefault("is_accent_enabled", 1) != 0,
            isFavorite = getIntOrDefault("is_favorite", 0) != 0,
            note = getStringOrDefault("note", ""),
            createdAt = getStringOrDefault("created_at", ""),
            updatedAt = getStringOrDefault("updated_at", ""),
        )
    }

    private fun Cursor.getStringOrDefault(columnName: String, fallback: String): String {
        val idx = getColumnIndex(columnName)
        if (idx == -1 || isNull(idx)) return fallback
        return getString(idx)
    }

    private fun Cursor.getIntOrDefault(columnName: String, fallback: Int): Int {
        val idx = getColumnIndex(columnName)
        if (idx == -1 || isNull(idx)) return fallback
        return getInt(idx)
    }

    private fun iso8601UtcNow(): String {
        val formatter = SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss.SSS'Z'", Locale.US)
        formatter.timeZone = TimeZone.getTimeZone("UTC")
        return formatter.format(Date())
    }

    companion object {
        const val DATABASE_NAME = "metronome.db"
        const val DATABASE_VERSION = 1
        private const val TABLE_PRESETS = "presets"
        val VALID_SUBDIVISIONS = setOf("none", "eighth", "triplet", "sixteenth")
    }
}

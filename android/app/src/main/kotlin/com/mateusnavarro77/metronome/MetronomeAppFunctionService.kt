package com.mateusnavarro77.metronome

import androidx.annotation.RequiresApi
import androidx.appfunctions.AppFunctionDeclaration
import androidx.appfunctions.AppFunctionService
import androidx.appfunctions.AppFunctionServiceEntryPoint

/**
 * Exposes Metronome capabilities to on-device AI assistants such as Gemini via
 * Android AppFunctions (Android 16 / API 36+).
 */
@RequiresApi(36)
@AppFunctionServiceEntryPoint(
    serviceName = "GeneratedMetronomeAppFunctionService",
    appFunctionXmlFileName = "metronome_app_functions",
)
abstract class MetronomeAppFunctionService : AppFunctionService() {

    private val presetStore: MetronomePresetStore by lazy {
        MetronomePresetStore(applicationContext)
    }

    /**
     * Opens the Metronome screen and configures one or more tempo parameters.
     * Returns a validation error without opening the app if any argument is
     * invalid or out of range.
     *
     * @param bpm Target tempo in beats per minute. Must be between 30 and 300.
     * @param timeSignatureNumerator Beats per measure (1 to 16). Must be provided together with [timeSignatureDenominator].
     * @param timeSignatureDenominator Note value per beat (2, 4, 8, or 16). Must be provided together with [timeSignatureNumerator].
     * @param subdivision Beat subdivision: "none", "eighth", "triplet", or "sixteenth".
     * @param isAccentEnabled Whether to accent the first beat of each measure.
     * @param autoPlay If true, starts playback immediately after opening the app. Defaults to false.
     * @return Confirmation of applied parameters or a validation error.
     */
    @AppFunctionDeclaration(isDescribedByKDoc = true)
    suspend fun configureMetronome(
        bpm: Int? = null,
        timeSignatureNumerator: Int? = null,
        timeSignatureDenominator: Int? = null,
        subdivision: String? = null,
        isAccentEnabled: Boolean? = null,
        autoPlay: Boolean = false,
    ): MetronomeActionResult {
        if (bpm != null && bpm !in MIN_BPM..MAX_BPM) {
            return MetronomeActionResult(
                success = false,
                message = "Invalid BPM ($bpm). Please provide a value between $MIN_BPM and $MAX_BPM.",
            )
        }

        val hasNum = timeSignatureNumerator != null
        val hasDen = timeSignatureDenominator != null
        if (hasNum != hasDen) {
            return MetronomeActionResult(
                success = false,
                message = "Both timeSignatureNumerator and timeSignatureDenominator must be provided together.",
            )
        }
        if (hasNum && hasDen) {
            if (timeSignatureNumerator !in 1..16) {
                return MetronomeActionResult(
                    success = false,
                    message = "Invalid time signature numerator ($timeSignatureNumerator). Must be between 1 and 16.",
                )
            }
            if (timeSignatureDenominator !in VALID_DENOMINATORS) {
                return MetronomeActionResult(
                    success = false,
                    message = "Invalid time signature denominator ($timeSignatureDenominator). Must be one of: 2, 4, 8, 16.",
                )
            }
        }

        val normalizedSubdivision = subdivision?.trim()?.lowercase()
        if (normalizedSubdivision != null &&
            normalizedSubdivision !in MetronomePresetStore.VALID_SUBDIVISIONS
        ) {
            return MetronomeActionResult(
                success = false,
                message = "Invalid subdivision '$subdivision'. Must be one of: none, eighth, triplet, sixteenth.",
            )
        }

        val payload = mutableMapOf<String, Any?>(
            "type" to "configureMetronome",
            "autoPlay" to autoPlay,
        )
        bpm?.let { payload["bpm"] = it }
        if (hasNum && hasDen) {
            payload["timeSignatureNumerator"] = timeSignatureNumerator
            payload["timeSignatureDenominator"] = timeSignatureDenominator
        }
        normalizedSubdivision?.let { payload["subdivision"] = it }
        isAccentEnabled?.let { payload["isAccentEnabled"] = it }

        AppFunctionBridge.dispatchCommand(
            context = applicationContext,
            payload = payload,
            openActivity = true,
        )

        val timeSignatureLabel = if (hasNum && hasDen) {
            "$timeSignatureNumerator/$timeSignatureDenominator"
        } else {
            null
        }
        return MetronomeActionResult(
            success = true,
            message = if (autoPlay) {
                "Metronome configured and started."
            } else {
                "Metronome configured."
            },
            bpm = bpm,
            timeSignature = timeSignatureLabel,
            subdivision = normalizedSubdivision,
            isAccentEnabled = isAccentEnabled,
            isPlaying = if (autoPlay) true else null,
        )
    }

    /**
     * Opens the Metronome app on the Metronome tab and starts playback.
     *
     * @return Confirmation that playback was started.
     */
    @AppFunctionDeclaration(isDescribedByKDoc = true)
    suspend fun startMetronome(): MetronomeActionResult {
        AppFunctionBridge.dispatchCommand(
            context = applicationContext,
            payload = mapOf("type" to "startMetronome"),
            openActivity = true,
        )
        return MetronomeActionResult(
            success = true,
            message = "Metronome started.",
            isPlaying = true,
        )
    }

    /**
     * Stops metronome playback without opening the app UI when the app is
     * already running.
     *
     * @return Confirmation that playback was stopped or was not active.
     */
    @AppFunctionDeclaration(isDescribedByKDoc = true)
    suspend fun stopMetronome(): MetronomeActionResult {
        val delivered = AppFunctionBridge.dispatchCommand(
            context = applicationContext,
            payload = mapOf("type" to "stopMetronome"),
            openActivity = false,
        )
        return MetronomeActionResult(
            success = true,
            message = if (delivered) {
                "Metronome stopped."
            } else {
                "Metronome is not currently running."
            },
            isPlaying = false,
        )
    }

    /**
     * Lists saved metronome presets without opening the app UI.
     *
     * @param query Optional case-insensitive substring filter applied to preset names.
     * @return Saved presets sorted with favorites first, then alphabetically.
     */
    @AppFunctionDeclaration(isDescribedByKDoc = true)
    suspend fun listPresets(query: String? = null): PresetListResult {
        return try {
            val presets = presetStore.listPresets(query).map { record ->
                PresetSummary(
                    id = record.id,
                    name = record.name,
                    bpm = record.bpm,
                    timeSignature = record.timeSignatureLabel,
                    subdivision = record.subdivision,
                    isAccentEnabled = record.isAccentEnabled,
                    isFavorite = record.isFavorite,
                    note = record.note,
                )
            }
            val message = if (presets.isEmpty()) {
                if (query.isNullOrBlank()) {
                    "No presets found."
                } else {
                    "No presets found matching '${query.trim()}'."
                }
            } else {
                "Found ${presets.size} preset(s)."
            }
            PresetListResult(
                success = true,
                message = message,
                presets = presets,
            )
        } catch (e: Exception) {
            PresetListResult(
                success = false,
                message = "Failed to load presets: ${e.message ?: "unknown error"}.",
            )
        }
    }

    /**
     * Finds a saved preset by name and opens the Metronome screen with that
     * preset applied. Returns an error without opening the app if no preset
     * matches or returns candidate names if multiple presets match.
     *
     * @param presetName Name (or unique partial name) of the saved preset to apply.
     * @param autoPlay If true, starts playing immediately after applying the preset.
     * @return Result confirming the applied preset, or error/candidates if missing or ambiguous.
     */
    @AppFunctionDeclaration(isDescribedByKDoc = true)
    suspend fun applyPreset(
        presetName: String,
        autoPlay: Boolean = false,
    ): MetronomeActionResult {
        if (presetName.isBlank()) {
            return MetronomeActionResult(
                success = false,
                message = "Preset name cannot be empty.",
            )
        }

        val lookup = try {
            presetStore.findPresetByName(presetName)
        } catch (e: Exception) {
            return MetronomeActionResult(
                success = false,
                message = "Failed to search presets: ${e.message ?: "unknown error"}.",
            )
        }

        return when (lookup) {
            PresetLookupResult.NotFound -> MetronomeActionResult(
                success = false,
                message = "No preset found matching '${presetName.trim()}'.",
            )

            is PresetLookupResult.Ambiguous -> MetronomeActionResult(
                success = false,
                message = "Multiple presets match '${presetName.trim()}'. Please ask the user which one to apply.",
                candidatePresetNames = lookup.candidates.map { it.name },
            )

            is PresetLookupResult.Found -> {
                val preset = lookup.preset
                AppFunctionBridge.dispatchCommand(
                    context = applicationContext,
                    payload = mapOf(
                        "type" to "applyPreset",
                        "presetId" to preset.id,
                        "autoPlay" to autoPlay,
                    ),
                    openActivity = true,
                )
                MetronomeActionResult(
                    success = true,
                    message = if (autoPlay) {
                        "Applied preset '${preset.name}' and started playback."
                    } else {
                        "Applied preset '${preset.name}'."
                    },
                    bpm = preset.bpm,
                    timeSignature = preset.timeSignatureLabel,
                    subdivision = preset.subdivision,
                    isAccentEnabled = preset.isAccentEnabled,
                    isPlaying = if (autoPlay) true else null,
                    presetName = preset.name,
                )
            }
        }
    }

    /**
     * Creates and saves a new metronome preset in the local database without
     * opening the app UI unless [applyImmediately] is true.
     *
     * @param name Non-empty display name for the new preset.
     * @param bpm Tempo in beats per minute (30 to 300).
     * @param timeSignatureNumerator Beats per measure (1 to 16). Defaults to 4.
     * @param timeSignatureDenominator Note value per beat (2, 4, 8, or 16). Defaults to 4.
     * @param subdivision Beat subdivision ("none", "eighth", "triplet", or "sixteenth"). Defaults to "none".
     * @param isAccentEnabled Whether to accent beat 1. Defaults to true.
     * @param isFavorite Whether to mark the preset as favorite. Defaults to false.
     * @param note Optional user note attached to the preset. Defaults to empty string.
     * @param applyImmediately If true, opens the app and applies the new preset right away.
     * @param autoPlay If true (and [applyImmediately] is true), starts playback immediately.
     * @return Confirmation of the created preset or a validation error.
     */
    @AppFunctionDeclaration(isDescribedByKDoc = true)
    suspend fun createPreset(
        name: String,
        bpm: Int,
        timeSignatureNumerator: Int = 4,
        timeSignatureDenominator: Int = 4,
        subdivision: String? = null,
        isAccentEnabled: Boolean = true,
        isFavorite: Boolean = false,
        note: String? = null,
        applyImmediately: Boolean = false,
        autoPlay: Boolean = false,
    ): MetronomeActionResult {
        if (name.isBlank()) {
            return MetronomeActionResult(
                success = false,
                message = "Preset name cannot be empty.",
            )
        }
        if (bpm !in MIN_BPM..MAX_BPM) {
            return MetronomeActionResult(
                success = false,
                message = "Invalid BPM ($bpm). Please provide a value between $MIN_BPM and $MAX_BPM.",
            )
        }
        if (timeSignatureNumerator !in 1..16) {
            return MetronomeActionResult(
                success = false,
                message = "Invalid time signature numerator ($timeSignatureNumerator). Must be between 1 and 16.",
            )
        }
        if (timeSignatureDenominator !in VALID_DENOMINATORS) {
            return MetronomeActionResult(
                success = false,
                message = "Invalid time signature denominator ($timeSignatureDenominator). Must be one of: 2, 4, 8, 16.",
            )
        }
        val normalizedSubdivision = (subdivision ?: "none").trim().lowercase()
        if (normalizedSubdivision !in MetronomePresetStore.VALID_SUBDIVISIONS) {
            return MetronomeActionResult(
                success = false,
                message = "Invalid subdivision '$subdivision'. Must be one of: none, eighth, triplet, sixteenth.",
            )
        }

        val created = try {
            presetStore.createPreset(
                name = name,
                bpm = bpm,
                timeSignatureNumerator = timeSignatureNumerator,
                timeSignatureDenominator = timeSignatureDenominator,
                subdivision = normalizedSubdivision,
                isAccentEnabled = isAccentEnabled,
                isFavorite = isFavorite,
                note = note.orEmpty(),
            )
        } catch (e: Exception) {
            return MetronomeActionResult(
                success = false,
                message = "Failed to save preset: ${e.message ?: "unknown error"}.",
            )
        }

        if (applyImmediately) {
            AppFunctionBridge.dispatchCommand(
                context = applicationContext,
                payload = mapOf(
                    "type" to "applyPreset",
                    "presetId" to created.id,
                    "autoPlay" to autoPlay,
                ),
                openActivity = true,
            )
        } else {
            AppFunctionBridge.dispatchCommand(
                context = applicationContext,
                payload = mapOf("type" to "reloadPresets"),
                openActivity = false,
            )
        }

        return MetronomeActionResult(
            success = true,
            message = if (applyImmediately) {
                "Preset '${created.name}' created and applied."
            } else {
                "Preset '${created.name}' created."
            },
            bpm = created.bpm,
            timeSignature = created.timeSignatureLabel,
            subdivision = created.subdivision,
            isAccentEnabled = created.isAccentEnabled,
            isPlaying = if (applyImmediately && autoPlay) true else null,
            presetName = created.name,
        )
    }

    companion object {
        private const val MIN_BPM = 30
        private const val MAX_BPM = 300
        private val VALID_DENOMINATORS = setOf(2, 4, 8, 16)
    }
}

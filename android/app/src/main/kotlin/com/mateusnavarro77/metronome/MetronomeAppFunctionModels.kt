package com.mateusnavarro77.metronome

import androidx.appfunctions.AppFunctionSerializable

/**
 * Structured response returned by metronome control and preset actions.
 *
 * @property success Whether the requested operation succeeded.
 * @property message Human-readable status or validation error message.
 * @property bpm Applied or preset BPM (30 to 300), when applicable.
 * @property timeSignature Applied or preset time signature (e.g. "4/4"), when applicable.
 * @property subdivision Applied or preset subdivision ("none", "eighth", "triplet", "sixteenth").
 * @property isAccentEnabled Whether beat 1 accent is enabled, when applicable.
 * @property isPlaying Whether playback is running or requested to start, when applicable.
 * @property presetName Matched or created preset name, when applicable.
 * @property candidatePresetNames Matching preset names returned when a lookup is ambiguous.
 */
@AppFunctionSerializable(isDescribedByKDoc = true)
data class MetronomeActionResult(
    val success: Boolean,
    val message: String,
    val bpm: Int? = null,
    val timeSignature: String? = null,
    val subdivision: String? = null,
    val isAccentEnabled: Boolean? = null,
    val isPlaying: Boolean? = null,
    val presetName: String? = null,
    val candidatePresetNames: List<String> = emptyList(),
)

/**
 * Summary of a saved metronome preset.
 *
 * @property id Unique preset identifier.
 * @property name Display name of the preset.
 * @property bpm Tempo in beats per minute (30 to 300).
 * @property timeSignature Musical meter (e.g. "4/4", "6/8").
 * @property subdivision Beat subdivision ("none", "eighth", "triplet", "sixteenth").
 * @property isAccentEnabled Whether the downbeat accent is enabled.
 * @property isFavorite Whether the preset is marked as a favorite.
 * @property note Optional user note attached to the preset.
 */
@AppFunctionSerializable(isDescribedByKDoc = true)
data class PresetSummary(
    val id: String,
    val name: String,
    val bpm: Int,
    val timeSignature: String,
    val subdivision: String,
    val isAccentEnabled: Boolean,
    val isFavorite: Boolean,
    val note: String,
)

/**
 * Result returned when querying saved metronome presets.
 *
 * @property success Whether the query succeeded.
 * @property message Summary message describing how many presets were found.
 * @property presets Matching presets sorted with favorites first, then alphabetically.
 */
@AppFunctionSerializable(isDescribedByKDoc = true)
data class PresetListResult(
    val success: Boolean,
    val message: String,
    val presets: List<PresetSummary> = emptyList(),
)

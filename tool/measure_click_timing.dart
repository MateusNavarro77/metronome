// ignore_for_file: avoid_print

import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

/// Measures metronome click timing precision from a recorded PCM WAV file.
///
/// Record the metronome output via a wired/USB loopback or into a DAW, export
/// as an uncompressed WAV (16/24/32-bit PCM or 32-bit float), and run:
///
/// ```sh
/// fvm dart run tool/measure_click_timing.dart recording.wav --bpm 120
/// ```
///
/// Exit codes:
/// - `0`: All timing guarantees passed.
/// - `1`: One or more timing guarantees failed (jitter, drift, or missing/extra clicks).
/// - `64`: Invalid command-line arguments or unreadable WAV file.
void main(List<String> args) {
  final config = _parseArgs(args);
  if (config == null) {
    exitCode = 64;
    return;
  }

  final file = File(config.wavPath);
  if (!file.existsSync()) {
    stderr.writeln('Error: file not found: ${config.wavPath}');
    exitCode = 64;
    return;
  }

  final _WavData wav;
  try {
    wav = _decodeWav(file.readAsBytesSync());
  } on FormatException catch (e) {
    stderr.writeln('Error: unsupported or invalid WAV file: ${e.message}');
    exitCode = 64;
    return;
  }

  final report = _analyzeTiming(wav: wav, config: config);
  _printReport(report, config);
  exitCode = report.passed ? 0 : 1;
}

class _CliConfig {
  const _CliConfig({
    required this.wavPath,
    required this.bpm,
    required this.subdivision,
    required this.thresholdRatio,
    required this.maxJitterMs,
    required this.maxDriftMs,
  });

  final String wavPath;
  final double bpm;
  final int subdivision;
  final double thresholdRatio;
  final double maxJitterMs;
  final double maxDriftMs;
}

_CliConfig? _parseArgs(List<String> args) {
  if (args.isEmpty || args.contains('-h') || args.contains('--help')) {
    _printUsage();
    return null;
  }

  String? wavPath;
  double? bpm;
  var subdivision = 1;
  var thresholdRatio = 0.15;
  var maxJitterMs = 0.5;
  var maxDriftMs = 1.0;

  for (var i = 0; i < args.length; i++) {
    final arg = args[i];
    String nextValue(String flag) {
      if (i + 1 >= args.length) {
        throw FormatException('Missing value for $flag');
      }
      return args[++i];
    }

    try {
      switch (arg) {
        case '--bpm':
          bpm = double.parse(nextValue('--bpm'));
        case '--subdivision':
          subdivision = int.parse(nextValue('--subdivision'));
        case '--threshold':
          thresholdRatio = double.parse(nextValue('--threshold'));
        case '--max-jitter-ms':
          maxJitterMs = double.parse(nextValue('--max-jitter-ms'));
        case '--max-drift-ms':
          maxDriftMs = double.parse(nextValue('--max-drift-ms'));
        default:
          if (arg.startsWith('-')) {
            stderr.writeln('Unknown flag: $arg');
            _printUsage();
            return null;
          }
          wavPath ??= arg;
      }
    } on FormatException catch (e) {
      stderr.writeln('Invalid argument: ${e.message}');
      _printUsage();
      return null;
    }
  }

  if (wavPath == null || bpm == null || bpm <= 0 || subdivision < 1) {
    stderr.writeln(
      'Error: <wav_path> and --bpm <positive number> are required.',
    );
    _printUsage();
    return null;
  }
  if (thresholdRatio <= 0 || thresholdRatio >= 1) {
    stderr.writeln('Error: --threshold must be between 0.0 and 1.0.');
    return null;
  }

  return _CliConfig(
    wavPath: wavPath,
    bpm: bpm,
    subdivision: subdivision,
    thresholdRatio: thresholdRatio,
    maxJitterMs: maxJitterMs,
    maxDriftMs: maxDriftMs,
  );
}

void _printUsage() {
  print('''
Usage:
  fvm dart run tool/measure_click_timing.dart <wav_path> --bpm <BPM> [options]

Options:
  --bpm <number>          Target BPM (required, e.g. 120)
  --subdivision <int>     Pulses per beat: 1, 2, 3, or 4 (default: 1)
  --threshold <0..1>      Onset amplitude threshold relative to peak (default: 0.15)
  --max-jitter-ms <ms>    Pass/fail max single-interval deviation in ms (default: 0.5)
  --max-drift-ms <ms>     Pass/fail cumulative drift in ms (default: 1.0)
  -h, --help              Show this help message
''');
}

class _WavData {
  const _WavData({
    required this.sampleRate,
    required this.channels,
    required this.bitsPerSample,
    required this.monoAbsEnvelope,
  });

  final int sampleRate;
  final int channels;
  final int bitsPerSample;

  /// Peak absolute amplitude across channels per frame, normalized to `0..1`.
  final Float32List monoAbsEnvelope;
}

_WavData _decodeWav(Uint8List bytes) {
  if (bytes.length < 44) {
    throw const FormatException('File too small to be a WAV header.');
  }
  final data = ByteData.sublistView(bytes);
  String readAscii(int offset, int length) =>
      String.fromCharCodes(bytes.sublist(offset, offset + length));

  if (readAscii(0, 4) != 'RIFF' || readAscii(8, 4) != 'WAVE') {
    throw const FormatException('Missing RIFF/WAVE header.');
  }

  int? audioFormat;
  int? channels;
  int? sampleRate;
  int? bitsPerSample;
  int? dataOffset;
  int? dataLength;

  var offset = 12;
  while (offset + 8 <= bytes.length) {
    final chunkId = readAscii(offset, 4);
    final chunkSize = data.getUint32(offset + 4, Endian.little);
    final payloadOffset = offset + 8;

    if (chunkId == 'fmt ') {
      if (chunkSize < 16 || payloadOffset + 16 > bytes.length) {
        throw const FormatException('Truncated fmt chunk.');
      }
      audioFormat = data.getUint16(payloadOffset, Endian.little);
      channels = data.getUint16(payloadOffset + 2, Endian.little);
      sampleRate = data.getUint32(payloadOffset + 4, Endian.little);
      bitsPerSample = data.getUint16(payloadOffset + 14, Endian.little);
    } else if (chunkId == 'data') {
      dataOffset = payloadOffset;
      dataLength = math.min(chunkSize, bytes.length - payloadOffset);
    }

    offset = payloadOffset + chunkSize + (chunkSize.isOdd ? 1 : 0);
  }

  if (audioFormat == null ||
      channels == null ||
      sampleRate == null ||
      bitsPerSample == null ||
      dataOffset == null ||
      dataLength == null) {
    throw const FormatException('Missing fmt or data chunk.');
  }

  final isPcm = audioFormat == 1;
  final isFloat = audioFormat == 3;
  if (!isPcm && !isFloat) {
    throw FormatException(
      'Unsupported WAV format tag $audioFormat (expected 1=PCM or 3=IEEE float).',
    );
  }
  if (isFloat && bitsPerSample != 32) {
    throw FormatException('Unsupported IEEE float bit depth: $bitsPerSample.');
  }
  if (isPcm &&
      bitsPerSample != 16 &&
      bitsPerSample != 24 &&
      bitsPerSample != 32) {
    throw FormatException('Unsupported PCM bit depth: $bitsPerSample.');
  }

  final bytesPerSample = bitsPerSample ~/ 8;
  final frameSize = bytesPerSample * channels;
  final frameCount = dataLength ~/ frameSize;
  final envelope = Float32List(frameCount);

  for (var frame = 0; frame < frameCount; frame++) {
    var framePeak = 0.0;
    final frameBase = dataOffset + frame * frameSize;
    for (var ch = 0; ch < channels; ch++) {
      final sampleOffset = frameBase + ch * bytesPerSample;
      final double sample;
      if (isFloat) {
        sample = data.getFloat32(sampleOffset, Endian.little).abs();
      } else if (bitsPerSample == 16) {
        sample = data.getInt16(sampleOffset, Endian.little).abs() / 32768.0;
      } else if (bitsPerSample == 24) {
        final b0 = bytes[sampleOffset];
        final b1 = bytes[sampleOffset + 1];
        final b2 = bytes[sampleOffset + 2];
        var raw = b0 | (b1 << 8) | (b2 << 16);
        if ((raw & 0x800000) != 0) raw |= ~0xFFFFFF;
        sample = raw.abs() / 8388608.0;
      } else {
        sample =
            data.getInt32(sampleOffset, Endian.little).abs() / 2147483648.0;
      }
      if (sample > framePeak) framePeak = sample;
    }
    envelope[frame] = framePeak;
  }

  return _WavData(
    sampleRate: sampleRate,
    channels: channels,
    bitsPerSample: bitsPerSample,
    monoAbsEnvelope: envelope,
  );
}

class _TimingReport {
  const _TimingReport({
    required this.sampleRate,
    required this.durationSeconds,
    required this.expectedIntervalMs,
    required this.expectedIntervalSamples,
    required this.clickCount,
    required this.firstIntervalErrorMs,
    required this.firstIntervalErrorSamples,
    required this.meanIntervalMs,
    required this.stdDevMs,
    required this.stdDevSamples,
    required this.maxAbsDeviationMs,
    required this.maxAbsDeviationSamples,
    required this.cumulativeDriftMs,
    required this.cumulativeDriftSamples,
    required this.driftPpm,
    required this.missedClicks,
    required this.extraClicks,
    required this.passed,
    required this.failureReasons,
  });

  final int sampleRate;
  final double durationSeconds;
  final double expectedIntervalMs;
  final double expectedIntervalSamples;
  final int clickCount;
  final double firstIntervalErrorMs;
  final double firstIntervalErrorSamples;
  final double meanIntervalMs;
  final double stdDevMs;
  final double stdDevSamples;
  final double maxAbsDeviationMs;
  final double maxAbsDeviationSamples;
  final double cumulativeDriftMs;
  final double cumulativeDriftSamples;
  final double driftPpm;
  final int missedClicks;
  final int extraClicks;
  final bool passed;
  final List<String> failureReasons;
}

_TimingReport _analyzeTiming({
  required _WavData wav,
  required _CliConfig config,
}) {
  final samples = wav.monoAbsEnvelope;
  final sr = wav.sampleRate;
  final expectedIntervalMs = 60000.0 / (config.bpm * config.subdivision);
  final expectedIntervalSamples = sr * expectedIntervalMs / 1000.0;

  var globalPeak = 0.0;
  for (var i = 0; i < samples.length; i++) {
    if (samples[i] > globalPeak) globalPeak = samples[i];
  }

  final triggerLevel = globalPeak * config.thresholdRatio;
  final refractorySamples = (expectedIntervalSamples * 0.45).round();
  final onsets = <int>[];

  if (globalPeak > 0) {
    var i = 0;
    while (i < samples.length) {
      if (samples[i] >= triggerLevel) {
        onsets.add(i);
        i += refractorySamples;
      } else {
        i++;
      }
    }
  }

  final durationSeconds = samples.length / sr;
  if (onsets.length < 2) {
    return _TimingReport(
      sampleRate: sr,
      durationSeconds: durationSeconds,
      expectedIntervalMs: expectedIntervalMs,
      expectedIntervalSamples: expectedIntervalSamples,
      clickCount: onsets.length,
      firstIntervalErrorMs: 0,
      firstIntervalErrorSamples: 0,
      meanIntervalMs: 0,
      stdDevMs: 0,
      stdDevSamples: 0,
      maxAbsDeviationMs: 0,
      maxAbsDeviationSamples: 0,
      cumulativeDriftMs: 0,
      cumulativeDriftSamples: 0,
      driftPpm: 0,
      missedClicks: 0,
      extraClicks: 0,
      passed: false,
      failureReasons: [
        'Detected fewer than 2 clicks (${onsets.length}); check --threshold or recording level.',
      ],
    );
  }

  var missedClicks = 0;
  var extraClicks = 0;
  final intervalsSamples = <double>[];

  for (var i = 1; i < onsets.length; i++) {
    final delta = (onsets[i] - onsets[i - 1]).toDouble();
    intervalsSamples.add(delta);
    if (delta > expectedIntervalSamples * 1.5) {
      missedClicks += (delta / expectedIntervalSamples).round() - 1;
    } else if (delta < expectedIntervalSamples * 0.55) {
      extraClicks++;
    }
  }

  final firstIntervalErrorSamples =
      intervalsSamples.first - expectedIntervalSamples;
  final firstIntervalErrorMs = firstIntervalErrorSamples * 1000.0 / sr;

  final meanSamples =
      intervalsSamples.reduce((a, b) => a + b) / intervalsSamples.length;
  final meanIntervalMs = meanSamples * 1000.0 / sr;

  var sumSq = 0.0;
  var maxAbsDevSamples = 0.0;
  for (final delta in intervalsSamples) {
    final diffFromMean = delta - meanSamples;
    sumSq += diffFromMean * diffFromMean;
    final devFromExpected = (delta - expectedIntervalSamples).abs();
    if (devFromExpected > maxAbsDevSamples) {
      maxAbsDevSamples = devFromExpected;
    }
  }

  final stdDevSamples = math.sqrt(sumSq / intervalsSamples.length);
  final stdDevMs = stdDevSamples * 1000.0 / sr;
  final maxAbsDeviationMs = maxAbsDevSamples * 1000.0 / sr;

  final totalExpectedIntervals = intervalsSamples.length + missedClicks;
  final actualSpanSamples = (onsets.last - onsets.first).toDouble();
  final expectedSpanSamples = totalExpectedIntervals * expectedIntervalSamples;
  final cumulativeDriftSamples = actualSpanSamples - expectedSpanSamples;
  final cumulativeDriftMs = cumulativeDriftSamples * 1000.0 / sr;
  final driftPpm = expectedSpanSamples > 0
      ? (cumulativeDriftSamples / expectedSpanSamples) * 1e6
      : 0.0;

  final failures = <String>[];
  if (missedClicks > 0) {
    failures.add('Detected $missedClicks missed click(s).');
  }
  if (extraClicks > 0) {
    failures.add('Detected $extraClicks extra/bunched click(s).');
  }
  if (maxAbsDeviationMs > config.maxJitterMs) {
    failures.add(
      'Max interval deviation ${maxAbsDeviationMs.toStringAsFixed(3)} ms '
      'exceeds threshold ${config.maxJitterMs.toStringAsFixed(3)} ms.',
    );
  }
  if (cumulativeDriftMs.abs() > config.maxDriftMs) {
    failures.add(
      'Cumulative drift ${cumulativeDriftMs.toStringAsFixed(3)} ms '
      'exceeds threshold ${config.maxDriftMs.toStringAsFixed(3)} ms.',
    );
  }

  return _TimingReport(
    sampleRate: sr,
    durationSeconds: durationSeconds,
    expectedIntervalMs: expectedIntervalMs,
    expectedIntervalSamples: expectedIntervalSamples,
    clickCount: onsets.length,
    firstIntervalErrorMs: firstIntervalErrorMs,
    firstIntervalErrorSamples: firstIntervalErrorSamples,
    meanIntervalMs: meanIntervalMs,
    stdDevMs: stdDevMs,
    stdDevSamples: stdDevSamples,
    maxAbsDeviationMs: maxAbsDeviationMs,
    maxAbsDeviationSamples: maxAbsDevSamples,
    cumulativeDriftMs: cumulativeDriftMs,
    cumulativeDriftSamples: cumulativeDriftSamples,
    driftPpm: driftPpm,
    missedClicks: missedClicks,
    extraClicks: extraClicks,
    passed: failures.isEmpty,
    failureReasons: failures,
  );
}

void _printReport(_TimingReport r, _CliConfig config) {
  print('=== Metronome Timing Measurement ===');
  print('File:              ${config.wavPath}');
  print(
    'Format:            ${r.sampleRate} Hz, '
    '${r.durationSeconds.toStringAsFixed(2)} s',
  );
  print(
    'Target:            ${config.bpm} BPM '
    '(subdivision ${config.subdivision}x -> '
    '${r.expectedIntervalMs.toStringAsFixed(4)} ms / '
    '${r.expectedIntervalSamples.toStringAsFixed(2)} samples)',
  );
  print('Clicks detected:   ${r.clickCount}');
  print(
    'First interval:    ${_signed(r.firstIntervalErrorMs)} ms '
    '(${_signed(r.firstIntervalErrorSamples)} samples)',
  );
  print(
    'Mean interval:     ${r.meanIntervalMs.toStringAsFixed(4)} ms '
    '(std-dev ${r.stdDevMs.toStringAsFixed(4)} ms / '
    '${r.stdDevSamples.toStringAsFixed(2)} samples)',
  );
  print(
    'Max deviation:     ${r.maxAbsDeviationMs.toStringAsFixed(4)} ms '
    '(${r.maxAbsDeviationSamples.toStringAsFixed(2)} samples) '
    '[limit: ${config.maxJitterMs} ms]',
  );
  print(
    'Cumulative drift:  ${_signed(r.cumulativeDriftMs)} ms '
    '(${_signed(r.cumulativeDriftSamples)} samples, '
    '${_signed(r.driftPpm)} ppm) '
    '[limit: +/-${config.maxDriftMs} ms]',
  );
  print('Missed / extra:    ${r.missedClicks} missed, ${r.extraClicks} extra');
  print('Result:            ${r.passed ? 'PASS' : 'FAIL'}');
  for (final reason in r.failureReasons) {
    print('  - $reason');
  }
}

String _signed(double value) {
  final prefix = value >= 0 ? '+' : '';
  return '$prefix${value.toStringAsFixed(3)}';
}

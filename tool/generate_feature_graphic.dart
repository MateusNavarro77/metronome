import 'dart:io';

import 'generate_logo.dart';

/// Generates localized Play Store feature graphics (1024x500) matching the
/// Material 3 Expressive minimalist metronome logo.
///
/// Usage:
///   fvm dart run tool/generate_feature_graphic.dart
Future<void> main() async {
  await runBrandAssetGenerator(target: 'feature');
  stdout.writeln('Updated featureGraphic.png for en-US and pt-BR.');
}

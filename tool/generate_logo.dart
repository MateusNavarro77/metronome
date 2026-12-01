import 'dart:io';

/// Generates the Material 3 Expressive minimalist metronome logo and applies
/// it across Android, iOS, macOS, Web, Windows, Fastlane, and README assets
/// using Flutter's `dart:ui` canvas directly (no ImageMagick required).
///
/// Usage:
///   fvm dart run tool/generate_logo.dart
Future<void> main(List<String> args) async {
  await runBrandAssetGenerator(target: 'logos');
  stdout.writeln(
    'Applied new Material 3 Expressive metronome logo across all platforms.',
  );
}

/// Invokes Flutter's headless test engine on an ephemeral runner inside
/// `.dart_tool/` so `tool/` remains free of `flutter_test` dev-dependency
/// imports during `flutter analyze`.
Future<void> runBrandAssetGenerator({required String target}) async {
  final dartBin = File(Platform.resolvedExecutable);
  final siblingFlutter = File('${dartBin.parent.path}/flutter');
  final flutterCmd = siblingFlutter.existsSync()
      ? siblingFlutter.path
      : 'flutter';

  final runnerFile = File('.dart_tool/metronome_brand_asset_gen_test.dart');
  await runnerFile.parent.create(recursive: true);

  final call = switch (target) {
    'logos' => 'await generateAllLogos();',
    'feature' => 'await generateAllFeatureGraphics();',
    _ => 'await generateAllLogos(); await generateAllFeatureGraphics();',
  };

  await runnerFile.writeAsString('''
import 'package:flutter_test/flutter_test.dart';
import '../tool/brand_asset_renderer.dart';

void main() {
  testWidgets('generate brand assets', (tester) async {
    await tester.runAsync(() async {
      $call
    });
  });
}
''');

  try {
    final result = await Process.run(flutterCmd, [
      'test',
      '--no-pub',
      runnerFile.path,
    ], runInShell: Platform.isWindows);
    if (result.exitCode != 0) {
      stderr
        ..write(result.stdout)
        ..write(result.stderr);
      throw ProcessException(
        flutterCmd,
        ['test', '--no-pub', runnerFile.path],
        'Asset generation failed.',
        result.exitCode,
      );
    }
  } finally {
    if (await runnerFile.exists()) {
      await runnerFile.delete();
    }
  }
}

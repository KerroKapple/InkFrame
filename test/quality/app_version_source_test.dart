import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:inkframe/core/di/package_info.dart';

void main() {
  test('平台包信息只在 package_info.dart 读取一次', () {
    final reads = <String>[];
    for (final file in Directory('lib').listSync(recursive: true)) {
      if (file is! File || !file.path.endsWith('.dart')) continue;
      final matches = 'PackageInfo.fromPlatform'.allMatches(
        file.readAsStringSync(),
      );
      for (final _ in matches) {
        reads.add(file.path.replaceAll(r'\', '/'));
      }
    }
    expect(reads, ['lib/core/di/package_info.dart']);
  });

  test('启动时通过 readAppPackageInfo 读取崩溃报告版本', () {
    final bootstrap = File('lib/main.dart').readAsStringSync();
    expect(bootstrap.contains('readAppPackageInfo'), isTrue);
  });

  final release = File('.github/workflows/release.yml').readAsLinesSync();
  for (final platform in ['macos', 'windows']) {
    test('$platform 发布构建传入完整版本号', () {
      final build = release.singleWhere(
        (line) => line.trimLeft().startsWith('run: flutter build $platform '),
      );
      final name = platform == 'macos' ? r'$BUILD_NAME' : r'$env:BUILD_NAME';
      expect(build, contains('--dart-define=$kBuildNameDefine="$name"'));
    });
  }

  test('仅在 Release 不存在时生成发布说明', () {
    expect(
      release.any((line) => line.contains('generate_release_notes: true')),
      isFalse,
    );
    final setting = release.singleWhere(
      (line) => line.trimLeft().startsWith('generate_release_notes:'),
    );
    expect(setting, contains("steps.existing.outputs.exists != 'true'"));
  });
}

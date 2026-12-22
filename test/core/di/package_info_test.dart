import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inkframe/core/di/package_info.dart';
import 'package:inkframe/core/models/semver.dart';
import 'package:package_info_plus/package_info_plus.dart';

void main() {
  final platform = PackageInfo(
    appName: 'InkFrame',
    packageName: 'com.example.inkframe',
    version: '0.1.0.12',
    buildNumber: '7',
    buildSignature: 'signature',
    installerStore: 'store',
    installTime: DateTime.utc(2026, 1, 1),
    updateTime: DateTime.utc(2026, 1, 2),
  );

  test('构建版本去掉首尾空白后只替换 version', () {
    final info = withBuildName(platform, ' 0.1.0-alpha.12 ');
    expect(info.version, '0.1.0-alpha.12');
    expect(info.appName, platform.appName);
    expect(info.packageName, platform.packageName);
    expect(info.buildNumber, platform.buildNumber);
    expect(info.buildSignature, platform.buildSignature);
    expect(info.installerStore, platform.installerStore);
    expect(info.installTime, platform.installTime);
    expect(info.updateTime, platform.updateTime);
  });

  test('构建版本为空或全是空白时返回原对象', () {
    expect(withBuildName(platform, ''), same(platform));
    expect(withBuildName(platform, ' \t '), same(platform));
  });

  group('packageInfoProvider', () {
    setUp(() {
      PackageInfo.setMockInitialValues(
        appName: platform.appName,
        packageName: platform.packageName,
        version: platform.version,
        buildNumber: platform.buildNumber,
        buildSignature: platform.buildSignature,
      );
    });

    test('更新检查能解析 macOS 发布包的预发布版本', () async {
      final container = ProviderContainer(
        overrides: [
          definedBuildNameProvider.overrideWithValue('0.1.0-alpha.12'),
        ],
      );
      addTearDown(container.dispose);

      final info = await container.read(packageInfoProvider.future);
      expect(info.version, '0.1.0-alpha.12');
      expect(SemVer.tryParse(info.version), isNotNull);
      expect(info.buildNumber, '7');
    });

    test('未指定构建版本时沿用平台版本', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final info = await container.read(packageInfoProvider.future);
      expect(info.version, '0.1.0.12');
    });
  });
}

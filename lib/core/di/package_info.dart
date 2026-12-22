import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

// 应用版本号只从这里拿：状态栏、关于页、检查更新、诊断包、项目包 manifest、崩溃文件。
//
// Apple 平台上 Flutter 会去掉 build-name 里的非数字（0.1.0-alpha.12 → CFBundleShortVersionString
// 0.1.0.12），平台读到的版本 SemVer 解析不了，检查更新会失败。所以 release.yml 构建时另传
// --dart-define=INKFRAME_BUILD_NAME=<tag 去掉 v>，有它就用它；flutter run / test 不传，仍是平台版本。

/// release.yml 传版本名用的 dart-define 键（test/quality/app_version_source_test.dart 拿它核对 release.yml）。
const String kBuildNameDefine = 'INKFRAME_BUILD_NAME';

/// 构建时传入的版本名，没传为空串；测试里覆盖它来模拟发布包。
final definedBuildNameProvider = Provider<String>(
  (ref) => const String.fromEnvironment(kBuildNameDefine),
  name: 'definedBuildNameProvider',
);

/// 构建时版本名去掉首尾空白后非空，就只换掉 version、其余字段照抄；否则原样返回同一个对象。
PackageInfo withBuildName(PackageInfo platform, String defined) {
  final version = defined.trim();
  if (version.isEmpty) return platform;
  return PackageInfo(
    appName: platform.appName,
    packageName: platform.packageName,
    version: version,
    buildNumber: platform.buildNumber,
    buildSignature: platform.buildSignature,
    installerStore: platform.installerStore,
    installTime: platform.installTime,
    updateTime: platform.updateTime,
  );
}

/// 读平台信息再套 [withBuildName]。main 的崩溃报告器与 [packageInfoProvider] 共用，别处不直接读平台。
Future<PackageInfo> readAppPackageInfo({
  String defined = const String.fromEnvironment(kBuildNameDefine),
}) async {
  return withBuildName(await PackageInfo.fromPlatform(), defined);
}

/// app-scoped：读一次。
final packageInfoProvider = FutureProvider<PackageInfo>((ref) {
  return readAppPackageInfo(defined: ref.watch(definedBuildNameProvider));
}, name: 'packageInfoProvider');

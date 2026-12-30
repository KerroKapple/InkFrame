import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inkframe/l10n/generated/app_localizations.dart';

// 输入口的叫法（PRD canvas-inputs IN-4.4）：检查器、产物检查器、视频卡摘要、连线、画廊、新建菜单都读这组词。
void main() {
  test('IN-4.4 中文界面的输入口叫「首帧 / 尾帧 / 参考图」', () {
    final zh = lookupAppLocalizations(const Locale('zh'));
    expect(zh.inspectorRoleFirstFrame, '首帧');
    expect(zh.inspectorRoleLastFrame, '尾帧');
    expect(zh.inspectorRoleReference, '参考图');
  });

  test('IN-4.4 新建菜单对输入口的叫法与检查器相同', () {
    for (final locale in const [Locale('en'), Locale('zh')]) {
      final l = lookupAppLocalizations(locale);
      expect(l.canvasCreateMenuAsFirstFrame, contains(l.inspectorRoleFirstFrame), reason: '$locale');
      expect(l.canvasCreateMenuAsLastFrame, contains(l.inspectorRoleLastFrame), reason: '$locale');
      expect(l.canvasCreateMenuAsReference, contains(l.inspectorRoleReference), reason: '$locale');
    }
  });

  test('IN-4.4 中文文案里不再出现旧叫法「起始帧 / 结束帧 / 参考帧」', () {
    final arb = jsonDecode(File('lib/l10n/app_zh.arb').readAsStringSync()) as Map<String, Object?>;
    final stale = <String>[
      for (final entry in arb.entries)
        if (!entry.key.startsWith('@') &&
            entry.value is String &&
            RegExp('起始帧|结束帧|参考帧').hasMatch(entry.value! as String))
          entry.key,
    ];
    expect(stale, isEmpty);
  });

  test('画布连线上的参考标签仍写「参考」：文本卡连过来的线也走参考口，写「参考图」就错了', () {
    expect(lookupAppLocalizations(const Locale('zh')).canvasEdgeLabelReference, '参考');
  });
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inkframe/features/shell/widgets/close_app_dialog.dart';

import '../../_harness/test_app.dart';

void main() {
  testWidgets('没有可用的导航器时允许退出', (tester) async {
    expect(await confirmAppClose(null, 1), isTrue);
    const child = SizedBox.shrink();
    await tester.pumpWidget(child);
    final context = tester.element(find.byWidget(child));
    expect(await confirmAppClose(context, 1), isTrue);
  });

  testWidgets('显示损失数量和扣费提醒，只有明确确认才关闭', (tester) async {
    const home = Scaffold();
    await pumpInkApp(tester, home);
    Future<bool> ask(int count) =>
        confirmAppClose(tester.element(find.byWidget(home)), count);
    for (final key in [LogicalKeyboardKey.enter, LogicalKeyboardKey.escape]) {
      final answer = ask(2);
      await tester.pumpAndSettle();
      expect(find.textContaining('2 generations'), findsOneWidget);
      expect(find.textContaining('already been charged'), findsOneWidget);
      await tester.sendKeyEvent(key);
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(await answer, isFalse);
    }
    for (final label in ['Keep open', 'Close anyway']) {
      final answer = ask(1);
      await tester.pumpAndSettle();
      expect(find.textContaining('1 generation.'), findsOneWidget);
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      expect(await answer, label == 'Close anyway');
    }
  });
}

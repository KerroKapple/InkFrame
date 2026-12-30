import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inkframe/core/di/file_resolver.dart';
import 'package:inkframe/features/canvas/models/canvas_edge.dart';
import 'package:inkframe/features/canvas/models/canvas_node.dart';
import 'package:inkframe/features/canvas/providers/canvas_compact_cards.dart';
import 'package:inkframe/features/canvas/widgets/node_card.dart';
import 'package:inkframe/features/generation/models/job_state.dart';
import 'package:inkframe/features/generation/providers/jobs_registry.dart';
import 'package:inkframe/l10n/generated/app_localizations.dart';
import 'package:inkframe/theme/tokens.dart';

import '../../../_harness/fake_canvas.dart';
import '../../../_harness/test_app.dart';

class _Compact extends CanvasCompactCards {
  @override
  bool build(String canvasId) => true;
}

Future<ProviderContainer> _pump(
  WidgetTester tester, {
  List<EdgeRole> roles = const [EdgeRole.reference],
  bool draft = false,
  bool compact = false,
  String providerId = 'model',
  Locale locale = const Locale('en'),
}) async {
  await pumpInkApp(
    tester,
    Scaffold(
      body: Center(
        child: NodeCard(
          node: CanvasNode(
            id: 'A',
            label: 'A',
            type: CanvasNodeType.image,
            canvasId: 'c1',
            typeConfig: {'provider_id': providerId, if (!draft) 'prompt': 'a cat'},
          ),
          selected: false,
          onTap: () {},
          onDragEnd: (_) {},
          unusedInputRoles: roles,
        ),
      ),
    ),
    overrides: [
      fileResolverServiceProvider.overrideWithValue(StubFileResolver()),
      if (compact) canvasCompactCardsProvider.overrideWith(_Compact.new),
    ],
    locale: locale,
  );
  await tester.pumpAndSettle();
  return ProviderScope.containerOf(tester.element(find.byType(NodeCard)));
}

void main() {
  final l = lookupAppLocalizations(const Locale('en'));
  final marker = find.byKey(NodeCard.inputUnusedKey);

  testWidgets('IN-2.11 状态行用强调色列出未使用的输入口，悬停显示全文', (tester) async {
    await _pump(tester, roles: [EdgeRole.lastFrame, EdgeRole.reference]);
    final message =
        '${l.inspectorInputUnused} · ${l.inspectorRoleLastFrame} · ${l.inspectorRoleReference}';
    final text = tester.widget<Text>(marker);
    expect(text.data, message);
    expect(text.style?.color, InkColors.dark().accent);
    expect(text.maxLines, 1);
    expect(text.overflow, TextOverflow.ellipsis);
    final tooltip = tester.widget<Tooltip>(
      find.ancestor(of: marker, matching: find.byType(Tooltip)),
    );
    expect(tooltip.message, message);
    expect(tooltip.excludeFromSemantics, isTrue);
    expect(tester.widget<Text>(find.text('!')).style?.color, InkColors.dark().accent);
    expect(
      find.ancestor(of: find.text('!'), matching: find.byType(ExcludeSemantics)),
      findsWidgets,
    );
    expect(find.text(l.nodeStatusReady), findsNothing);
    expect(find.text('model'), findsOneWidget);
  });

  testWidgets('IN-2.11 没有未使用的输入口时保留就绪和草稿，不显示提示', (tester) async {
    for (final draft in [false, true]) {
      await _pump(tester, roles: const [], draft: draft);
      expect(find.text(draft ? l.nodeStatusDraft : l.nodeStatusReady), findsOneWidget);
      expect(marker, findsNothing);
      expect(find.byType(Tooltip), findsNothing);
    }
  });

  testWidgets('IN-2.11 排队和生成进度优先，任务结束后恢复标记', (tester) async {
    final container = await _pump(tester);
    final jobs = container.read(jobsRegistryProvider.notifier);
    expect(marker, findsOneWidget);
    jobs.upsert(const JobState.queued(
      jobId: 'j1',
      providerId: 'model',
      canvasId: 'c1',
      sourceNodeId: 'A',
    ));
    await tester.pump();
    expect(find.text(l.canvasRenderQueueStatusQueued), findsOneWidget);
    expect(marker, findsNothing);

    jobs.upsert(const JobState.running(
      jobId: 'j1',
      providerId: 'model',
      canvasId: 'c1',
      sourceNodeId: 'A',
      progress: 0.5,
    ));
    await tester.pump();
    expect(find.text(l.inspectorStatusRunningWithProgress(50)), findsOneWidget);
    expect(marker, findsNothing);

    jobs.upsert(const JobState.succeeded(
      jobId: 'j1',
      providerId: 'model',
      canvasId: 'c1',
      sourceNodeId: 'A',
      artifactPath: 'images/cat.png',
    ));
    await tester.pump();
    expect(marker, findsOneWidget);
  });

  testWidgets('IN-2.11 模型名很长时让位给标记：「此模型不使用」排最前、整句看得见', (tester) async {
    const longId = 'custom:openrouter-sdxl-turbo';
    final zh = lookupAppLocalizations(const Locale('zh'));
    await _pump(tester, providerId: longId, locale: const Locale('zh'));
    expect(tester.widget<Text>(marker).data, startsWith(zh.inspectorInputUnused));
    // 按实际渲染量：标记分到的宽度放得下整句「此模型不使用」。
    final paragraph = tester.renderObject<RenderParagraph>(marker);
    final phrase = TextPainter(
      text: TextSpan(text: zh.inspectorInputUnused, style: (paragraph.text as TextSpan).style),
      textDirection: paragraph.textDirection,
      textScaler: paragraph.textScaler,
      locale: paragraph.locale,
      maxLines: 1,
    )..layout();
    addTearDown(phrase.dispose);
    expect(paragraph.size.width, greaterThanOrEqualTo(phrase.width));
    expect(find.text(longId), findsOneWidget);
  });

  testWidgets('IN-2.11 缩小后仍显示未使用标记', (tester) async {
    await _pump(tester, compact: true, draft: true);
    expect(find.byKey(NodeCard.compactGlyphKey), findsOneWidget);
    expect(marker, findsOneWidget);
    expect(find.text(l.nodeStatusDraft), findsNothing);
  });
}

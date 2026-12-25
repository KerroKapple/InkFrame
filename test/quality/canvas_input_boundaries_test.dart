import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

Iterable<File> _sources(String directory) => Directory(directory)
    .listSync(recursive: true)
    .whereType<File>()
    .where((file) => file.path.endsWith('.dart'));

String _path(File file) => file.path.replaceAll(r'\', '/');

// 去掉注释，保留行号和字符串里的斜杠。
String _code(String source) => source.replaceAllMapped(
  RegExp(r'''('[^'\n]*'|"[^"\n]*")|//[^\n]*|/\*[\s\S]*?\*/'''),
  (match) => match[1] ?? match[0]!.replaceAll(RegExp(r'[^\n]'), ' '),
);

Iterable<String> _graphViolations(String path, String source) sync* {
  final code = _code(source);
  final directives = RegExp(r'\b(?:import|export|part)\s+[^;]+;');
  final uris = RegExp(r'''['"]([^'"]+)['"]''');
  for (final directive in directives.allMatches(code)) {
    for (final match in uris.allMatches(directive[0]!)) {
      final uri = match[1]!;
      // 只信任 Dart SDK 和同目录下也受检查的图代码。
      if (uri.startsWith('dart:') && !uri.startsWith('dart:ui')) continue;
      final local = uri.replaceFirst(RegExp(r'^package:inkframe/'), '/lib/');
      final target = Uri.parse('/$path').resolve(local);
      if (target.toString().startsWith('/lib/core/graph/')) continue;
      final line = '\n'.allMatches(code.substring(0, directive.start + match.start)).length + 1;
      yield '$path:$line  $uri';
    }
  }
}

// 每个例外只放行一次，文件内新增同样的语句也要报错。
const _allowed = {
  // 任务结束后回读该任务自己的产物路径。
  'lib/features/generation/generation_job_tracker.dart': "for (final key in ['image_url', 'video_url']) {",
  // 批量转正写入主图。
  'lib/features/generation/providers/batch_results_controller.dart': "'image_url': url,",
  // 画布节点转成解析器的输入。
  'lib/features/canvas/util/node_artifacts.dart': 'imageUrl: node.imageUrl,',
};

Iterable<String> _imageViolations(String path, String source) sync* {
  final image = RegExp(r'\b(?:image_url|imageUrl)\b', caseSensitive: false);
  var allowed = _allowed[path];
  for (final (index, line) in _code(source).split('\n').indexed) {
    if (!image.hasMatch(line)) continue;
    if (line.trim() == allowed) {
      allowed = null;
      continue;
    }
    yield '$path:${index + 1}  ${line.trim()}';
  }
}

void main() {
  test('ADR-0016 图解析只依赖纯 Dart', () {
    final files = _sources('lib/core/graph').toList();
    expect(files, isNotEmpty);
    expect([
      for (final file in files) ..._graphViolations(_path(file), file.readAsStringSync()),
    ], isEmpty);
  });

  test('ADR-0016 生成和画布输入只通过解析器取图', () {
    final files = [
      ..._sources('lib/features/generation'),
      File('lib/features/canvas/util/node_artifacts.dart'),
      File('lib/features/canvas/util/canvas_inputs.dart'),
      File('lib/features/canvas/providers/node_inputs.dart'),
      File('lib/features/canvas/util/generate_gate.dart'),
    ];
    expect([
      for (final file in files) ..._imageViolations(_path(file), file.readAsStringSync()),
    ], isEmpty);
  });

  test('检查跨行依赖、直接读路径和重复例外，报告文件与行号', () {
    const graph = 'lib/core/graph/probe.dart';
    for (final uri in [
      'dart:ui',
      'package:flutter/widgets.dart',
      'package:flutter_riverpod/flutter_riverpod.dart',
      '../errors/ink_error.dart',
      'package:inkframe/core/errors/ink_error.dart',
    ]) {
      expect(_graphViolations(graph, "import\n  '$uri';").single, startsWith('$graph:2 '));
    }
    const tracker = 'lib/features/generation/generation_job_tracker.dart';
    final allowed = _allowed[tracker]!;
    final issues = _imageViolations(tracker, [
      allowed,
      allowed,
      'final path = node.typeConfig["image_url"];',
      'final other = source?.imageUrl;',
    ].join('\n')).toList();
    expect(issues, hasLength(3));
    for (final (index, issue) in issues.indexed) {
      expect(issue, startsWith('$tracker:${index + 2} '));
    }
  });
}

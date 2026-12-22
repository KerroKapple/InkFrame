import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inkframe/features/canvas/util/canvas_pan.dart';

const Size _stage = Size(1000, 800);
const Size _view = Size(400, 300);
const double _margin = 100;

Offset _t(Matrix4 m) => Offset(m.storage[12], m.storage[13]);

Matrix4 _pan(Matrix4 from, Offset d) =>
    panCameraBy(current: from, delta: d, stage: _stage, viewport: _view, boundaryMargin: _margin);

void main() {
  test('范围内按屏幕位移平移，缩放不变', () {
    final Matrix4 m = Matrix4.diagonal3Values(2, 2, 1)..setTranslationRaw(-50, -60, 0);
    final Matrix4 next = _pan(m, const Offset(30, -20));
    expect(_t(next), const Offset(-20, -80));
    expect(next.storage[0], 2);
  });

  test('拖过舞台外扩边界就停在边界上（与 InteractiveViewer 同一道边界）', () {
    final Matrix4 m = Matrix4.identity()..setTranslationRaw(80, -680, 0);
    // 左上：tx ≤ margin·s = 100；右下：ty ≥ 300 − (800 + 100) = −600 以外不再往外。
    expect(_t(_pan(m, const Offset(50, 0))), const Offset(100, -680));
    expect(_t(_pan(Matrix4.identity()..setTranslationRaw(0, -590, 0), const Offset(0, -50))), const Offset(0, -600));
    expect(_t(_pan(Matrix4.identity()..setTranslationRaw(0, 0, 0), const Offset(-2000, 0))).dx, 400 - 1100);
  });

  test('已经在界外：往回拖照常，再往外不动', () {
    final Matrix4 m = Matrix4.identity()..setTranslationRaw(300, 0, 0);
    expect(_t(_pan(m, const Offset(20, 0))).dx, 300);
    expect(_t(_pan(m, const Offset(-20, 0))).dx, 280);
    // 右下方向同理：已在下界 −700 之外，不被拉回下界。
    final Matrix4 far = Matrix4.identity()..setTranslationRaw(-900, 0, 0);
    expect(_t(_pan(far, const Offset(-20, 0))).dx, -900);
    expect(_t(_pan(far, const Offset(20, 0))).dx, -880);
  });

  test('视口还没上报尺寸时不夹', () {
    final Matrix4 next = panCameraBy(
      current: Matrix4.identity(),
      delta: const Offset(5000, 0),
      stage: _stage,
      viewport: Size.zero,
      boundaryMargin: _margin,
    );
    expect(_t(next).dx, 5000);
  });
}

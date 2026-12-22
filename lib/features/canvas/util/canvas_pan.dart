// 左键拖空白平移的相机换算：纯函数，与 InteractiveViewer 自己的平移用同一道边界。
//
// InteractiveViewer 只在它自己的手势里夹边界：舞台四周外扩 [boundaryMargin] 之后，视口不能拖出这个范围。
// 这里自己挪相机，不夹的话能拖进虚空，下次滚轮缩放时 InteractiveViewer 再一把夹回来，画面会跳。
// 只拦「再往外」：别的路径（定位、框选贴边）已经把相机放到界外时，往回拖照常，不硬拉回来。
import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'canvas_zoom.dart';

/// 把 [current] 平移屏幕位移 [delta]（缩放不变），夹在舞台 + [boundaryMargin] 的范围里。
/// 某个方向上范围比视口还窄时，那个方向不夹。
Matrix4 panCameraBy({
  required Matrix4 current,
  required Offset delta,
  required Size stage,
  required Size viewport,
  required double boundaryMargin,
}) {
  final double s = scaleOf(current);
  final double tx = current.storage[12];
  final double ty = current.storage[13];
  double axis(double from, double d, double view, double extent) {
    final double next = from + d;
    final double max = boundaryMargin * s;
    final double min = view - (extent + boundaryMargin) * s;
    if (viewport.isEmpty || min > max) return next;
    if (d > 0 && next > max) return math.max(from, max);
    if (d < 0 && next < min) return math.min(from, min);
    return next;
  }

  final double dx = axis(tx, delta.dx, viewport.width, stage.width) - tx;
  final double dy = axis(ty, delta.dy, viewport.height, stage.height) - ty;
  return Matrix4.translationValues(dx, dy, 0)..multiply(current);
}

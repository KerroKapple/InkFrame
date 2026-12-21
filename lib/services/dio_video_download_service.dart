// DioVideoDownloadService：基于 dio 的 VideoDownloadService 实现。
//
// 流式落盘（dio.download），不整文件缓冲内存。
// 失败路径统一抛 VideoDownloadError：非 https / 非 2xx / 空体 /
// 文本型 content-type（疑似错误页）/ 超大小上限。
// 上层 JobQueueService 负责把异常翻译成 DownloadError / LocalIOError。

import 'dart:io';

import 'package:dio/dio.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

import '../core/interfaces/video_download_service.dart';

class DioVideoDownloadService implements VideoDownloadService {
  DioVideoDownloadService(this._dio, {int maxBytes = kDefaultMaxBytes})
      : _maxBytes = maxBytes;

  /// 单个视频下载上限（2 GiB）——超过视为异常响应而非合法素材。
  static const int kDefaultMaxBytes = 2 * 1024 * 1024 * 1024;

  final Dio _dio;
  final int _maxBytes;

  @override
  Future<File> download({
    required String url,
    required File destination,
  }) async {
    final uri = Uri.tryParse(url);
    if (uri == null || uri.scheme != 'https') {
      throw VideoDownloadError(url: url, httpStatus: -1);
    }
    await destination.parent.create(recursive: true);
    // 同一目标可能有两次下载交错完成，各自只清理自己的文件。
    final name = '${const Uuid().v4()}$kDownloadPartialSuffix';
    final partial = File(p.join(destination.parent.path, name));
    await partial.create(exclusive: true);
    try {
      await _downloadChecked(url, partial);
      await partial.rename(destination.path);
      return destination;
    } finally {
      await _deleteIfExists(partial);
    }
  }

  Future<void> _downloadChecked(String url, File partial) async {
    final cancelToken = CancelToken();
    final Response<dynamic> response;
    try {
      response = await _dio.download(
        url,
        partial.path,
        cancelToken: cancelToken,
        options: Options(
          validateStatus: (s) => s != null && s ~/ 100 == 2,
        ),
        onReceiveProgress: (received, total) {
          // 边收边卡上限：声明的 total 或已收字节超限立即取消。
          if (received > _maxBytes || total > _maxBytes) {
            cancelToken.cancel();
          }
        },
      );
    } on DioException catch (e) {
      throw VideoDownloadError(
        url: url,
        httpStatus: e.response?.statusCode ?? -1,
      );
    }
    final status = response.statusCode ?? -1;
    final contentType = (response.headers.value(Headers.contentTypeHeader) ??
            '')
        .split(';')
        .first
        .trim()
        .toLowerCase();
    final length = partial.existsSync() ? partial.lengthSync() : 0;
    // 空体 / 文本型响应（多为伪装成 2xx 的错误页）/ 超限兜底。
    if (status ~/ 100 != 2 ||
        length == 0 ||
        length > _maxBytes ||
        contentType.startsWith('text/') ||
        contentType.endsWith('json') ||
        contentType.endsWith('xml')) {
      throw VideoDownloadError(url: url, httpStatus: status);
    }
  }

  /// Windows 上取消下载后 dio 的文件句柄释放有延迟，删除需短暂重试。
  Future<void> _deleteIfExists(File f) async {
    for (var i = 0; i < 5; i++) {
      try {
        if (f.existsSync()) f.deleteSync();
        return;
      } on FileSystemException {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
    }
  }
}

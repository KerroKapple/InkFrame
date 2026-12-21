import 'package:flutter_test/flutter_test.dart';
import 'package:inkframe/core/errors/ink_error.dart';

void main() {
  group('InkErrorCode wire values', () {
    test('18 codes have stable wire values', () {
      expect(InkErrorCode.values.length, 18);
      expect(InkErrorCode.unresolvedInput.wire, 'unresolved_input');
      expect(InkErrorCode.modelRefusal.wire, 'model_refusal');
      expect(InkErrorCode.outputTruncated.wire, 'output_truncated');
      expect(InkErrorCode.invalidKey.wire, 'invalid_key');
      expect(InkErrorCode.insufficientBalance.wire, 'insufficient_balance');
      expect(InkErrorCode.contentPolicy.wire, 'content_policy');
      expect(InkErrorCode.invalidParameter.wire, 'invalid_parameter');
      expect(InkErrorCode.networkTimeout.wire, 'network_timeout');
      expect(InkErrorCode.networkOffline.wire, 'network_offline');
      expect(InkErrorCode.providerServer.wire, 'provider_5xx');
      expect(InkErrorCode.providerBusy.wire, 'provider_busy');
      expect(InkErrorCode.providerInvalidResponse.wire,
          'provider_invalid_response');
      expect(InkErrorCode.pollTimeout.wire, 'poll_timeout');
      expect(InkErrorCode.downloadFailed.wire, 'download_failed');
      expect(InkErrorCode.localIOError.wire, 'local_io_error');
      expect(InkErrorCode.cancelledByUser.wire, 'cancelled_by_user');
      expect(InkErrorCode.cancelledOnExit.wire, 'cancelled_on_exit');
      expect(InkErrorCode.unknown.wire, 'unknown');
    });

    test('fromWire round-trips all codes', () {
      for (final c in InkErrorCode.values) {
        expect(InkErrorCode.fromWire(c.wire), c);
      }
    });

    test('fromWire falls back to unknown on garbage', () {
      expect(InkErrorCode.fromWire('not_a_real_code'), InkErrorCode.unknown);
      // 未知 wire 串不得抛异常（GAP-4：batch slot errorCode 可读化的容错前提）。
      expect(InkErrorCode.fromWire('bogus_wire'), InkErrorCode.unknown);
      expect(() => InkErrorCode.fromWire('bogus_wire'), returnsNormally);
      expect(InkErrorCode.fromWire(''), InkErrorCode.unknown);
    });
  });

  group('retryable whitelist matches PRD §10.6', () {
    const retryableCodes = <InkErrorCode>{
      InkErrorCode.networkTimeout,
      InkErrorCode.networkOffline,
      InkErrorCode.providerServer,
      InkErrorCode.providerBusy,
      InkErrorCode.downloadFailed,
    };

    test('only the 5 whitelisted codes are retryable', () {
      for (final c in InkErrorCode.values) {
        final err = c == InkErrorCode.downloadFailed
            ? const DownloadError()
            : c == InkErrorCode.localIOError
                ? const LocalIOError()
                : c == InkErrorCode.cancelledByUser
                    ? const CancelledError.byUser()
                    : c == InkErrorCode.cancelledOnExit
                        ? const CancelledError.onExit()
                        : c == InkErrorCode.modelRefusal
                            ? const RefusalError()
                            : c == InkErrorCode.unresolvedInput
                            ? const UnresolvedInputError()
                            : c == InkErrorCode.unknown
                            ? const UnknownError(cause: 'boom')
                            : c == InkErrorCode.networkTimeout ||
                                    c == InkErrorCode.networkOffline
                                ? NetworkError(code: c)
                                : ProviderError(code: c);
        expect(err.retryable, retryableCodes.contains(c), reason: 'code=$c');
      }
    });
  });

  group('messageKey resolution', () {
    test('every code resolves to an ARB key', () {
      for (final c in InkErrorCode.values) {
        final err = c == InkErrorCode.downloadFailed
            ? const DownloadError()
            : c == InkErrorCode.localIOError
                ? const LocalIOError()
                : c == InkErrorCode.cancelledByUser
                    ? const CancelledError.byUser()
                    : c == InkErrorCode.cancelledOnExit
                        ? const CancelledError.onExit()
                        : c == InkErrorCode.modelRefusal
                            ? const RefusalError()
                            : c == InkErrorCode.unresolvedInput
                            ? const UnresolvedInputError()
                            : c == InkErrorCode.unknown
                            ? const UnknownError(cause: 'x')
                            : c == InkErrorCode.networkTimeout ||
                                    c == InkErrorCode.networkOffline
                                ? NetworkError(code: c)
                                : ProviderError(code: c);
        expect(err.messageKey, isNotEmpty);
        expect(err.messageKey.startsWith('error'), isTrue);
      }
    });
  });

  group('subclass assertions', () {
    test('NetworkError rejects non-network code', () {
      expect(
        () => NetworkError(code: InkErrorCode.invalidKey),
        throwsA(isA<AssertionError>()),
      );
    });

    test('ProviderError rejects network code', () {
      expect(
        () => ProviderError(code: InkErrorCode.networkTimeout),
        throwsA(isA<AssertionError>()),
      );
    });
  });

  group('non-const constructor bodies', () {
    // const 实例由编译期 canonicalize，构造器 body 不计入运行时 coverage。
    // 这里以非 const 形式调用，确保构造器分支被运行时计入。
    test('runtime instantiation hits each subclass body', () {
      // 传非 const extra map 阻断 prefer_const_constructors lint —— 同时确保
      // 构造器以 runtime 形式调用，body 行计入 coverage。
      final extra = <String, Object?>{'runtime': true};
      expect(UnresolvedInputError(extra: extra).code, InkErrorCode.unresolvedInput);
      expect(DownloadError(extra: extra).code, InkErrorCode.downloadFailed);
      expect(LocalIOError(extra: extra).code, InkErrorCode.localIOError);
      expect(
        CancelledError.byUser(extra: extra).code,
        InkErrorCode.cancelledByUser,
      );
      expect(
        CancelledError.onExit(extra: extra).code,
        InkErrorCode.cancelledOnExit,
      );
      expect(UnknownError(cause: Exception('x')).code, InkErrorCode.unknown);
    });
  });

  group('RefusalError', () {
    test('固定 modelRefusal、不可重试，category 进日志', () {
      const err = RefusalError(category: 'cyber');
      expect(err.code, InkErrorCode.modelRefusal);
      expect(err.retryable, isFalse);
      expect(err.messageKey, 'errorModelRefusal');
      expect(err.toLogJson()['category'], 'cyber');
    });

    test('outputTruncated 归 ProviderError、不可重试', () {
      const err = ProviderError(code: InkErrorCode.outputTruncated);
      expect(err.retryable, isFalse);
      expect(err.messageKey, 'errorOutputTruncated');
    });
  });

  group('toLogJson', () {
    test('serializes wire code + retryable + extra', () {
      const err = NetworkError(
        code: InkErrorCode.networkTimeout,
        extra: <String, Object?>{'host': 'api.klingai.com'},
      );
      final json = err.toLogJson();
      expect(json['code'], 'network_timeout');
      expect(json['retryable'], true);
      expect(json['extra'], <String, Object?>{'host': 'api.klingai.com'});
    });
  });
}

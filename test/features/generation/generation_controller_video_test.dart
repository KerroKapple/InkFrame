// GenerationController video 分支测试：
//   - video config 节点提交 → resultNode.type == 'video'
//   - 无 data edge → task.mode == textToVideo
//   - 有 reference data edge → task.mode == imageToVideo
//   - duration_ms / camera 从 typeConfig 映射到 GenerationTask

import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inkframe/core/constants/secure_storage_keys.dart';
import 'package:inkframe/core/di/providers.dart';
import 'package:inkframe/core/di/repositories.dart';
import 'package:inkframe/core/errors/ink_error.dart';
import 'package:inkframe/core/graph/input_resolver.dart';
import 'package:inkframe/core/interfaces/canvas_repository.dart';
import 'package:inkframe/core/interfaces/edge_repository.dart';
import 'package:inkframe/core/interfaces/file_resolver_service.dart';
import 'package:inkframe/core/interfaces/job_queue_service.dart';
import 'package:inkframe/core/interfaces/job_repository.dart';
import 'package:inkframe/core/interfaces/node_repository.dart';
import 'package:inkframe/core/interfaces/secure_storage_service.dart';
import 'package:inkframe/core/interfaces/style_lane_repository.dart';
import 'package:inkframe/core/logging/logger_service.dart';
import 'package:inkframe/core/models/app_preferences.dart';
import 'package:inkframe/core/models/generation_task.dart';
import 'package:inkframe/core/models/job_status.dart';
import 'package:inkframe/core/models/provider_capabilities.dart';
import 'package:inkframe/features/canvas/models/commands/delete_edge_command.dart';
import 'package:inkframe/features/canvas/models/commands/delete_nodes_command.dart';
import 'package:inkframe/features/canvas/providers/canvas_edges_controller.dart';
import 'package:inkframe/features/canvas/providers/canvas_history_controller.dart';
import 'package:inkframe/features/canvas/providers/canvas_nodes_controller.dart';
import 'package:inkframe/features/canvas/providers/node_inputs.dart';
import 'package:inkframe/features/canvas/util/generate_gate.dart';
import 'package:inkframe/features/generation/generation_controller.dart';
import 'package:inkframe/features/generation/models/job_state.dart';
import 'package:inkframe/features/generation/providers/jobs_registry.dart';
import 'package:inkframe/providers/provider_registry.dart';
import 'package:inkframe/services/file_preferences_service.dart';

import '../../_harness/fake_batch_result.dart';
import '../../_harness/fake_character.dart';
import '../../_harness/fake_providers.dart';
import '../../_harness/fake_unit_of_work.dart';
import '../../helpers/recording_logger.dart';

// ---- fakes ------------------------------------------------------------

class _FakeNodeRepo implements NodeRepository {
  final Map<String, Map<String, Object?>> rows = {};
  final List<Map<String, Object?>> creates = [];
  final _deleted = <String, Map<String, Object?>>{};
  int _idSeq = 0;

  @override
  Future<String> create({
    required String canvasId,
    required String type,
    required String nodeRole,
    String label = '',
    String? sourceNodeId,
    String? laneId,
    double positionX = 0,
    double positionY = 0,
    double width = 240,
    double height = 240,
    int zIndex = 0,
    Map<String, Object?> typeConfig = const <String, Object?>{},
  }) async {
    final id = 'n${++_idSeq}';
    creates.add({
      'id': id,
      'canvas_id': canvasId,
      'type': type,
      'node_role': nodeRole,
      'source_node_id': sourceNodeId,
    });
    rows[id] = {
      'id': id,
      'canvas_id': canvasId,
      'type': type,
      'node_role': nodeRole,
      'source_node_id': sourceNodeId,
      'type_config': typeConfig,
    };
    return id;
  }

  @override
  Future<Map<String, Object?>?> findById(String id) async => rows[id];
  @override
  Future<int> softDelete(String id) async {
    final row = rows.remove(id);
    if (row == null) return 0;
    _deleted[id] = row;
    return 1;
  }

  @override
  Future<List<Map<String, Object?>>> listByCanvas(String canvasId) async =>
      rows.values.where((r) => r['canvas_id'] == canvasId).toList();
  @override
  Future<List<Map<String, Object?>>> listOrphanResults(String canvasId) async =>
      [];
  @override
  Future<int> softDeleteEmptyOrphanResults() async => 0;

  @override
  Future<List<String>> listAllMediaUrls() async => const <String>[];
  @override
  Future<int> update(String id, Map<String, Object?> patch) async => 0;
  @override
  Future<int> patchTypeConfig(String id, Map<String, Object?> patch) async =>
      0;
  @override
  Future<int> restore(String id) async {
    final row = _deleted.remove(id);
    if (row == null) return 0;
    rows[id] = row;
    return 1;
  }
  @override
  Future<int> hardDelete(String id) async => 0;
}

class _FakeJobRepo implements JobRepository {
  final List<Map<String, Object?>> creates = [];

  @override
  Future<String> create({
    required String canvasId,
    required String sourceNodeId,
    String? resultNodeId,
    required String providerId,
    required String jobType,
    required String fullPrompt,
    required String userPrompt,
    Map<String, Object?> parameters = const <String, Object?>{},
    int batchSize = 1,
    int maxRetries = 3,
    DateTime? timeoutAt,
  }) async {
    final id = 'j${creates.length + 1}';
    creates.add({
      'id': id,
      'canvas_id': canvasId,
      'source_node_id': sourceNodeId,
      'result_node_id': resultNodeId,
      'provider_id': providerId,
      'job_type': jobType,
      'parameters': parameters,
    });
    return id;
  }

  @override
  Future<int> update(String id, Map<String, Object?> patch) async => 0;
  @override
  Future<int> transitionStatus({
    required String id,
    required List<String> fromStatuses,
    required String toStatus,
    Map<String, Object?> extra = const <String, Object?>{},
  }) async => 0;
  @override
  Future<int> purgeExpired({required Duration retention}) async => 0;
  @override
  Future<int> purgePerCanvasCap({required int cap}) async => 0;
  @override
  Future<List<ResumableJob>> listResumable() async => const [];

  @override
  Future<int> bulkTransition({
    List<String> excludeJobIds = const [],
    required List<String> fromStatuses,
    required String toStatus,
    Map<String, Object?> extra = const <String, Object?>{},
  }) async =>
      0;
  @override
  Future<int> hardDelete(String id) async => 0;
}

class _FakeSecure implements SecureStorageService {
  final Map<String, String> _data = {};
  @override
  Future<void> store(String k, String v) async => _data[k] = v;
  @override
  Future<String?> retrieve(String k) async => _data[k];
  @override
  Future<void> delete(String k) async => _data.remove(k);
  @override
  Future<bool> exists(String k) async => _data.containsKey(k);
}

class _FakeHandle implements JobHandle {
  _FakeHandle(this._jobId, this._statuses, this._done);
  final String _jobId;
  final List<JobStatus> _statuses;
  final Future<JobStatus> _done;
  @override
  String get jobId => _jobId;
  @override
  Stream<JobStatus> get status => Stream<JobStatus>.fromIterable(_statuses);
  @override
  Future<JobStatus> get done => _done;
}

class _FakeJobQueue implements JobQueueService {
  JobStatus finalStatus = const JobStatus.success(remoteUrls: []);
  Completer<JobStatus>? manualDone;
  GenerationTask? lastTask;
  @override
  Future<void> init() async {}
  @override
  List<ResumedJob> resume() => const [];
  @override
  int get lostOnExitCount => 0;
  @override
  Future<JobHandle> submit(GenerationTask task) async {
    lastTask = task;
    return _FakeHandle(
      task.jobId,
      const [JobStatus.inProgress(progress: 0.4)],
      manualDone?.future ?? Future<JobStatus>.microtask(() => finalStatus),
    );
  }
  @override
  Future<void> cancel(String jobId) async {}
  @override
  void dispose() {}
}

class _RecordingRegistry extends JobsRegistry {
  final List<JobState> events = [];
  @override
  void upsert(JobState job) {
    events.add(job);
  }
}

class _FakeEdgeRepo implements EdgeRepository {
  final List<Map<String, Object?>> rows = [];
  final deleted = <String>{};
  Iterable<Map<String, Object?>> get live => rows.where((r) => !deleted.contains(r['id']));

  @override
  Future<List<Map<String, Object?>>> listIncoming(String targetNodeId) async =>
      live.where((r) => r['target_node_id'] == targetNodeId).toList();
  @override
  Future<String> create({
    required String canvasId,
    required String sourceNodeId,
    required String targetNodeId,
    required String edgeType,
    String role = 'reference',
    int sortOrder = 0,
  }) =>
      throw UnimplementedError();
  @override
  Future<Map<String, Object?>?> findById(String id) async => null;
  @override
  Future<List<Map<String, Object?>>> listByCanvas(String c) async =>
      live.where((r) => r['canvas_id'] == c).toList();
  @override
  Future<List<Map<String, Object?>>> listOutgoing(String s) async =>
      live.where((r) => r['source_node_id'] == s).toList();
  @override
  Future<int> update(String id, Map<String, Object?> patch) async => 0;
  @override
  Future<int> softDelete(String id) async => deleted.add(id) ? 1 : 0;
  @override
  Future<int> restore(String id) async => deleted.remove(id) ? 1 : 0;
  @override
  Future<int> hardDelete(String id) async => 0;
}

class _FakeCanvasRepo implements CanvasRepository {
  @override
  Future<List<Map<String, Object?>>> listTrashedByProject(String projectId) async =>
      const <Map<String, Object?>>[];

  @override
  Future<Map<String, Object?>?> findById(String id) async => null;
  @override
  Future<String> create({required String projectId, required String name, String baseStylePrefix = '', String baseStyleSuffix = ''}) async => '';
  @override
  Future<List<Map<String, Object?>>> listByProject(String projectId) async => [];
  @override
  Future<List<Map<String, Object?>>> listByProjects(List<String> projectIds) async => [];
  @override
  Future<int> update(String id, Map<String, Object?> patch) async => 0;
  @override
  Future<int> softDelete(String id) async => 0;
  @override
  Future<int> restore(String id) async => 0;
  @override
  Future<int> hardDelete(String id) async => 0;
}

class _FakeLaneRepo implements StyleLaneRepository {
  @override
  Future<Map<String, Object?>?> findById(String id) async => null;
  @override
  Future<String> create({required String canvasId, String label = '', String stylePrompt = '', int sortOrder = 0, String? tintColor, double size = 400.0}) async => '';
  @override
  Future<List<Map<String, Object?>>> listByCanvas(String canvasId) async => [];
  @override
  Future<int> update(String id, Map<String, Object?> patch) async => 0;
  @override
  Future<int> softDelete(String id) async => 0;
  @override
  Future<int> restore(String id) async => 0;
  @override
  Future<int> hardDelete(String id) async => 0;
}

class _FakeResolver implements FileResolverService {
  @override
  File resolveInProject({
    required String projectId,
    required String relativePath,
  }) =>
      throw UnimplementedError();

  @override
  Directory canvasRoot({required String projectId, required String canvasId}) =>
      Directory.systemTemp;
  @override
  File resolve({
    required String projectId,
    required String canvasId,
    required String relativePath,
  }) =>
      File('/fake/$projectId/$canvasId/$relativePath');
  @override
  String toRelative({
    required String projectId,
    required String canvasId,
    required File source,
  }) =>
      source.path;
}

// ---- tests ------------------------------------------------------------

void main() {
  const providerId = 'wanx-t2v';
  late _FakeNodeRepo nodes;
  late _FakeEdgeRepo edges;
  late _FakeJobRepo jobs;
  late _FakeSecure secure;
  late _FakeJobQueue queue;
  late ProviderRegistry registry;
  late _FakeResolver resolver;
  late _FakeCanvasRepo canvasRepo;
  late _FakeLaneRepo laneRepo;
  late _RecordingRegistry jobsRegistry;

  GenerationController buildCtrl({
    FakeCharacterRepo? characters,
    FakeCharacterAssetService? characterAssets,
    LoggerService? logger,
    String? lastVideo,
  }) =>
      GenerationController(
        logger: logger,
        preferences: InMemoryPreferencesService(AppPreferences(lastVideoProviderId: lastVideo)),
        nodes: nodes,
        edges: edges,
        jobs: jobs,
        secure: secure,
        queue: queue,
        registry: registry,
        resolver: resolver,
        canvas: canvasRepo,
        lanes: laneRepo,
        characters: characters ?? FakeCharacterRepo(),
        characterAssets: characterAssets ?? FakeCharacterAssetService(),
        batchResults: FakeBatchResultRepo(),
        uow: FakeUnitOfWork(FakeRepositoryScope(nodes: nodes, jobs: jobs)),
        jobsRegistry: jobsRegistry,
      );

  setUp(() {
    nodes = _FakeNodeRepo();
    edges = _FakeEdgeRepo();
    resolver = _FakeResolver();
    jobs = _FakeJobRepo();
    secure = _FakeSecure();
    queue = _FakeJobQueue();
    registry = CachingProviderRegistry({
      providerId: () => FakeProvider(
        capabilities: fakeVideoCapabilities(id: providerId, maxRefImages: 3),
      ),
    });
    canvasRepo = _FakeCanvasRepo();
    laneRepo = _FakeLaneRepo();
    jobsRegistry = _RecordingRegistry();
  });

  Future<String> seedVideoConfigNode({
    String prompt = 'a flying cat',
    int? durationMs,
    String? camera,
    List<String>? characterIds,
  }) async {
    const id = 'cfgV';
    final typeConfig = <String, Object?>{
      'prompt': prompt,
      'provider_id': providerId,
    };
    if (durationMs != null) typeConfig['duration_ms'] = durationMs;
    if (camera != null) typeConfig['camera'] = camera;
    if (characterIds != null) typeConfig['character_ids'] = characterIds;
    nodes.rows[id] = {
      'id': id,
      'canvas_id': 'cvx',
      'project_id': 'proj-1',
      'type': 'video',
      'node_role': 'config',
      'type_config': typeConfig,
    };
    return id;
  }

  void seedRefImageNode({required String id, required String imageUrl}) {
    nodes.rows[id] = {
      'id': id,
      'canvas_id': 'cvx',
      'project_id': 'proj-1',
      'type': 'image',
      'node_role': 'result',
      'type_config': <String, Object?>{'image_url': imageUrl},
    };
  }

  void seedDataEdge({
    required String sourceId,
    required String targetId,
    String role = 'reference',
  }) {
    edges.rows.add({
      'id': 'e_${edges.rows.length + 1}',
      'canvas_id': 'cvx',
      'source_node_id': sourceId,
      'target_node_id': targetId,
      'edge_type': 'data',
      'role': role,
    });
  }

  // ---- CH-1 视频角色注入（M4 E5）----------------------------------------
  test(
    'CH-1 视频角色注入：maxRefImages>0 即注入(不检查 modes) + mode==imageToVideo',
    () async {
      // r2v/omni 风格 caps：modes 故意**只含 textToVideo**——钉死「video 分支
      // 不得检查 modes」的卡面禁令：注入照常发生、下游也不校验 mode∈modes。
      registry = CachingProviderRegistry({
        providerId: () => FakeProvider(
          capabilities: fakeVideoCapabilities(
            id: providerId,
            modes: const <GenerationMode>[GenerationMode.textToVideo],
            maxRefImages: 3,
          ),
        ),
      });
      final characters = FakeCharacterRepo(<String, Map<String, Object?>>{
        'char-1': <String, Object?>{
          'id': 'char-1',
          'project_id': 'proj-1',
          'name': 'Hero',
          'reference_image_paths': <String>['characters/hero-0.png'],
        },
      });
      final cfg = await seedVideoConfigNode(
        durationMs: 5000,
        characterIds: <String>['char-1'],
      );
      await secure.store(SecureStorageKeys.providerApiKey(providerId), 'sk');

      await buildCtrl(
        characters: characters,
        characterAssets: FakeCharacterAssetService(),
      ).submitFromConfigNode(cfg);

      final task = queue.lastTask!;
      expect(
        task.refImagePaths,
        contains('/abs/proj-1/characters/hero-0.png'),
        reason: '角色图注入 video 任务',
      );
      expect(task.mode, GenerationMode.imageToVideo,
          reason: '注入后沿现推断逻辑 → imageToVideo');
      // 落库参数与 image 对位用例对称（评审 N3①）。
      final params = jobs.creates.first['parameters'] as Map<String, Object?>;
      expect(
        params['ref_image_paths'],
        contains('/abs/proj-1/characters/hero-0.png'),
      );
    },
  );

  test(
    'CH-2 残留②：边连 + 角色合计超 maxRefImages → 落一条 warn（截断顺序不变）',
    () async {
      registry = CachingProviderRegistry({
        providerId: () => FakeProvider(
          capabilities: fakeVideoCapabilities(
            id: providerId,
            modes: const <GenerationMode>[GenerationMode.imageToVideo],
            maxRefImages: 2,
          ),
        ),
      });
      final characters = FakeCharacterRepo(<String, Map<String, Object?>>{
        'char-1': <String, Object?>{
          'id': 'char-1',
          'project_id': 'proj-1',
          'name': 'Hero',
          'reference_image_paths': <String>[
            'characters/hero-0.png',
            'characters/hero-1.png',
          ],
        },
      });
      seedRefImageNode(id: 'imgRef', imageUrl: 'images/ref.png');
      final cfg = await seedVideoConfigNode(
        durationMs: 5000,
        characterIds: <String>['char-1'],
      );
      seedDataEdge(sourceId: 'imgRef', targetId: cfg);
      await secure.store(SecureStorageKeys.providerApiKey(providerId), 'sk');
      final RecordingLogger logger = RecordingLogger();

      await buildCtrl(
        characters: characters,
        characterAssets: FakeCharacterAssetService(),
        logger: logger,
      ).submitFromConfigNode(cfg);

      // 1 条边连参考图 + 角色 2 张 = 3 > 上限 2。
      expect(
        queue.lastTask!.refImagePaths,
        hasLength(3),
        reason: '截断仍归 provider 的 take()——这里不改顺序，只留线索（见 ref_image_budget 头注）',
      );
      final List<LogRecord> warns = logger
          .byLevel(InkLogLevel.warn)
          .where((LogRecord r) => r.msg.contains('exceed provider limit'))
          .toList();
      expect(warns, hasLength(1), reason: '超限必须留下日志线索，否则事后只看到"少了几张图"');
      expect(warns.single.extra?['limit'], 2);
      expect(warns.single.extra?['requested'], 3);
      expect(warns.single.extra?['from_edges'], 1);
    },
  );

  test('未超限 → 不落超限 warn（不许见谁都喊）', () async {
    registry = CachingProviderRegistry({
      providerId: () => FakeProvider(
        capabilities: fakeVideoCapabilities(
          id: providerId,
          modes: const <GenerationMode>[GenerationMode.imageToVideo],
          maxRefImages: 3,
        ),
      ),
    });
    final characters = FakeCharacterRepo(<String, Map<String, Object?>>{
      'char-1': <String, Object?>{
        'id': 'char-1',
        'project_id': 'proj-1',
        'reference_image_paths': <String>['characters/hero-0.png'],
      },
    });
    final cfg = await seedVideoConfigNode(
      durationMs: 5000,
      characterIds: <String>['char-1'],
    );
    await secure.store(SecureStorageKeys.providerApiKey(providerId), 'sk');
    final RecordingLogger logger = RecordingLogger();

    await buildCtrl(
      characters: characters,
      characterAssets: FakeCharacterAssetService(),
      logger: logger,
    ).submitFromConfigNode(cfg);

    expect(
      logger
          .byLevel(InkLogLevel.warn)
          .where((LogRecord r) => r.msg.contains('exceed provider limit')),
      isEmpty,
    );
  });

  test('CH-1 i2v 风格（maxRefImages=0）→ 零注入，mode 保持 textToVideo', () async {
    registry = CachingProviderRegistry({
      providerId: () => FakeProvider(
        capabilities: fakeVideoCapabilities(
          id: providerId,
          modes: const <GenerationMode>[
            GenerationMode.textToVideo,
            GenerationMode.imageToVideo,
          ],
        ),
      ),
    });
    final characters = FakeCharacterRepo(<String, Map<String, Object?>>{
      'char-1': <String, Object?>{
        'id': 'char-1',
        'project_id': 'proj-1',
        'reference_image_paths': <String>['characters/hero-0.png'],
      },
    });
    final cfg = await seedVideoConfigNode(
      durationMs: 5000,
      characterIds: <String>['char-1'],
    );
    await secure.store(SecureStorageKeys.providerApiKey(providerId), 'sk');

    await buildCtrl(
      characters: characters,
      characterAssets: FakeCharacterAssetService(),
    ).submitFromConfigNode(cfg);

    final task = queue.lastTask!;
    expect(task.refImagePaths, isEmpty, reason: 'maxRefImages=0 零注入');
    expect(task.mode, GenerationMode.textToVideo);
  });

  test('video config + 无 data edge → resultNode.type=video + mode=textToVideo',
      () async {
    registry = CachingProviderRegistry({
      providerId: () => FakeProvider(capabilities: fakeVideoCapabilities(id: providerId)),
    });
    final cfg = await seedVideoConfigNode(
      durationMs: 5000,
      camera: 'pushIn',
    );
    await secure.store(
      SecureStorageKeys.providerApiKey(providerId),
      'sk-test',
    );

    await buildCtrl().submitFromConfigNode(cfg);

    // 预创建 result 节点 type 必须是 video
    expect(nodes.creates, hasLength(1));
    expect(nodes.creates.first['type'], 'video');
    expect(nodes.creates.first['node_role'], 'result');

    // job_type 透传 video
    expect(jobs.creates, hasLength(1));
    expect(jobs.creates.first['job_type'], 'video');

    // task.mode / durationSeconds / camera
    final task = queue.lastTask!;
    expect(task.mode, GenerationMode.textToVideo);
    expect(task.durationSeconds, 5);
    // P3：provider 不声明 supportedCameras ⇒ 运镜只进提示词、不下发参数。
    expect(task.camera, isNull);
    expect(task.prompt, startsWith('dolly in, '));
  });

  test('P3：provider 声明支持该运镜 → 参数下发 + 提示词也注入', () async {
    registry = CachingProviderRegistry({
      providerId: () => FakeProvider(
        capabilities: fakeVideoCapabilities(id: providerId, supportedCameras: const <CameraMovement>[CameraMovement.pushIn]),
      ),
    });
    final cfg = await seedVideoConfigNode(durationMs: 5000, camera: 'pushIn');
    await secure.store(SecureStorageKeys.providerApiKey(providerId), 'sk-test');

    await buildCtrl().submitFromConfigNode(cfg);

    final task = queue.lastTask!;
    expect(task.camera, CameraMovement.pushIn);
    expect(task.prompt, startsWith('dolly in, '));
  });

  test('P3：provider 支持别的运镜、不支持这个 → 不下发', () async {
    registry = CachingProviderRegistry({
      providerId: () => FakeProvider(
        capabilities: fakeVideoCapabilities(id: providerId, supportedCameras: const <CameraMovement>[CameraMovement.static_]),
      ),
    });
    final cfg = await seedVideoConfigNode(camera: 'orbit');
    await secure.store(SecureStorageKeys.providerApiKey(providerId), 'sk-test');

    await buildCtrl().submitFromConfigNode(cfg);
    expect(queue.lastTask!.camera, isNull);
    expect(queue.lastTask!.prompt, startsWith('arc shot, '));
  });

  test('video config + reference data edge → mode=imageToVideo', () async {
    final cfg = await seedVideoConfigNode(durationMs: 10000);
    await secure.store(
      SecureStorageKeys.providerApiKey(providerId),
      'sk-test',
    );
    seedRefImageNode(id: 'img1', imageUrl: 'images/a.png');
    seedDataEdge(sourceId: 'img1', targetId: cfg);

    await buildCtrl().submitFromConfigNode(cfg);

    final task = queue.lastTask!;
    expect(task.mode, GenerationMode.imageToVideo);
    expect(task.refImagePaths, hasLength(1));
    expect(task.durationSeconds, 10);
    // 未提供 camera → null
    expect(task.camera, isNull);
  });

  /// 注册带首/尾帧能力位的 fake video provider（帧能力校验经 registry.get 读取）。
  void useVideoProvider({bool first = false, bool last = false}) {
    registry = CachingProviderRegistry({
      providerId: () => FakeProvider(
        capabilities: fakeVideoCapabilities(
          id: providerId,
          modes: const <GenerationMode>[
            GenerationMode.textToVideo,
            GenerationMode.imageToVideo,
          ],
          supportsFirstFrame: first,
          supportsLastFrame: last,
        ),
      ),
    });
  }

  List<Object?> snapshotSources() {
    final result = nodes.rows[nodes.creates.single['id']]!;
    final config = result['type_config']! as Map<String, Object?>;
    return (config['gen_inputs']! as Map<String, Object?>)['sources']! as List<Object?>;
  }

  void seedTake(int number) {
    final id = 'take$number';
    seedRefImageNode(id: id, imageUrl: 'images/$id.png');
    nodes.rows[id]!
      ..['source_node_id'] = 'A'
      ..['created_at'] = DateTime.utc(2026, 1, number);
  }

  group('首尾帧解析', () {
    late String cfg;

    setUp(() async {
      useVideoProvider(first: true, last: true);
      cfg = await seedVideoConfigNode();
      await secure.store(SecureStorageKeys.providerApiKey(providerId), 'sk');
      nodes.rows['A'] = {
        'id': 'A',
        'canvas_id': 'cvx',
        'type': 'image',
        'node_role': 'config',
      };
    });

    final nodeList = canvasNodesControllerProvider('cvx');
    final edgeList = canvasEdgesControllerProvider('cvx');

    Future<ProviderContainer> canvasWithFirstFrame(String source) async {
      seedTake(1);
      seedTake(2);
      seedDataEdge(sourceId: source, targetId: cfg, role: 'first_frame');
      final c = ProviderContainer(overrides: [
        nodeRepositoryProvider.overrideWith((ref) async => nodes),
        edgeRepositoryProvider.overrideWith((ref) async => edges),
        unitOfWorkProvider.overrideWith(
          (ref) async => FakeUnitOfWork(FakeRepositoryScope(nodes: nodes, edges: edges)),
        ),
        providerCapabilitiesListProvider.overrideWithValue(registry.listCapabilities()),
      ]);
      addTearDown(c.dispose);
      c.listen(nodeList, (_, _) {});
      c.listen(edgeList, (_, _) {});
      await c.read(nodeList.future);
      await c.read(edgeList.future);
      return c;
    }

    test('IN-1.3 配置首帧回落到剩下的图，撤销后仍用原图，删除配置才报来源已删', () async {
      final c = await canvasWithFirstFrame('A');
      final ctrl = c.read(nodeList.notifier);
      final target = c.read(nodeList).requireValue.singleWhere((n) => n.id == cfg);
      final inputs = nodeInputsProvider(target);
      final original = Map.of(edges.rows.single);

      final config = await ctrl.removeNode('A');
      await c.read(edgeList.future);
      expect((c.read(inputs).rows.single.resolution as UnresolvedInput).reason,
          UnresolvedReason.sourceMissing);
      await expectLater(buildCtrl().submitFromConfigNode(cfg), throwsA(isA<UnresolvedInputError>()));
      expect(jobs.creates, isEmpty);
      expect(nodes.creates, isEmpty);
      expect(queue.lastTask, isNull);
      await ctrl.restore(config!);

      final take = await ctrl.removeNode('take2');
      await c.read(edgeList.future);
      expect(edges.deleted, isEmpty);
      expect((c.read(inputs).rows.single.resolution as ResolvedImage).resolvedResultId, 'take1');
      await buildCtrl().submitFromConfigNode(cfg);
      expect(queue.lastTask!.firstFramePath, endsWith('images/take1.png'));
      expect(snapshotSources().single, containsPair('resolved_result_id', 'take1'));

      await ctrl.restore(take!);
      await c.read(edgeList.future);
      expect((c.read(inputs).rows.single.resolution as ResolvedImage).resolvedResultId, 'take2');
      expect(edges.rows.single, original);
      expect(edges.deleted, isEmpty);
    });

    test('IN-1.3 IN-2.5 删除直连首帧阻断提交，移除可撤销，撤销删图后仍用同一张', () async {
      final c = await canvasWithFirstFrame('take1');
      final history = c.read(canvasHistoryControllerProvider('cvx').notifier);
      final target = c.read(nodeList).requireValue.singleWhere((n) => n.id == cfg);
      final inputs = nodeInputsProvider(target);
      final original = c.read(edgeList).requireValue.single;
      final deletion = await c.read(nodeList.notifier).removeNode('take1');
      history.record(DeleteNodesCommand([deletion!]));

      await c.read(edgeList.future);
      final missing = c.read(inputs);
      expect(missing.rows.single.source, isNull);
      expect((missing.rows.single.resolution as UnresolvedInput).reason,
          UnresolvedReason.sourceMissing);
      expect(missing.blockReason(promptEmpty: false, hasApiKey: true),
          GenerateBlockReason.unresolvedInput);
      await expectLater(buildCtrl().submitFromConfigNode(cfg), throwsA(isA<UnresolvedInputError>()));
      expect(nodes.creates, isEmpty);
      expect(jobs.creates, isEmpty);
      expect(queue.lastTask, isNull);

      final removed = await c.read(edgeList.notifier).removeEdge(original.id);
      history.record(DeleteEdgeCommand(removed!));
      expect(c.read(inputs).blockReason(promptEmpty: false, hasApiKey: true), isNull);
      expect((await history.undo()).status, CanvasUndoStatus.done);
      expect(c.read(inputs).rows.single.edge, original);
      expect((await history.undo()).status, CanvasUndoStatus.done);
      expect((await history.redo()).status, CanvasUndoStatus.done);
      await c.read(edgeList.future);
      expect(c.read(inputs).blockReason(promptEmpty: false, hasApiKey: true),
          GenerateBlockReason.unresolvedInput);
      expect((await history.undo()).status, CanvasUndoStatus.done);
      expect(await c.read(edgeList.future), [original]);

      await buildCtrl().submitFromConfigNode(cfg);
      expect(queue.lastTask!.mode, GenerationMode.imageToVideo);
      expect(queue.lastTask!.firstFramePath, endsWith('images/take1.png'));
      expect(snapshotSources().single, containsPair('resolved_result_id', 'take1'));
    });

    void seedVideoSource() {
      nodes.rows['B'] = {
        'id': 'B',
        'canvas_id': 'cvx',
        'type': 'video',
        'node_role': 'config',
        'type_config': {'pinned_result_id': 'clipB'},
      };
      nodes.rows['clipB'] = {
        'id': 'clipB',
        'canvas_id': 'cvx',
        'type': 'video',
        'node_role': 'result',
        'source_node_id': 'B',
        'type_config': {'video_url': 'videos/b.mp4'},
      };
    }

    for (final sourceId in ['B', 'clipB']) {
      test('IN-1.4 删除视频来源（配置 / 产物）保留首帧连线，输入行标来源已删除并拦住提交；撤销回到删除前，重做再保留 ($sourceId)', () async {
        seedVideoSource();
        final c = await canvasWithFirstFrame(sourceId);
        final history = c.read(canvasHistoryControllerProvider('cvx').notifier);
        final target = c.read(nodeList).requireValue.singleWhere((n) => n.id == cfg);
        final inputs = nodeInputsProvider(target);
        final original = c.read(edgeList).requireValue.single;

        Future<void> expectInput(UnresolvedReason reason) async {
          expect(await c.read(edgeList.future), [original]);
          expect(edges.deleted, isEmpty);
          final row = c.read(inputs).rows.single;
          expect(row.edge, original);
          expect((row.resolution as UnresolvedInput).reason, reason);
          if (reason == UnresolvedReason.sourceMissing) {
            expect(row.source, isNull);
          } else {
            expect(row.source, c.read(nodeList).requireValue.singleWhere((n) => n.id == sourceId));
          }
        }

        await expectInput(UnresolvedReason.video);
        final deletion = await c.read(nodeList.notifier).removeNode(sourceId);
        expect(deletion!.edgeIds, isEmpty);
        history.record(DeleteNodesCommand([deletion]));

        await expectInput(UnresolvedReason.sourceMissing);
        expect(c.read(inputs).blockReason(promptEmpty: false, hasApiKey: true),
            GenerateBlockReason.unresolvedInput);
        await expectLater(
          buildCtrl().submitFromConfigNode(cfg),
          throwsA(isA<UnresolvedInputError>().having(
            (e) => e.extra['reason'],
            'reason',
            'sourceMissing',
          )),
        );
        expect(jobs.creates, isEmpty);
        expect(nodes.creates, isEmpty);
        expect(queue.lastTask, isNull);

        expect((await history.undo()).status, CanvasUndoStatus.done);
        await expectInput(UnresolvedReason.video);
        expect((await history.redo()).status, CanvasUndoStatus.done);
        await expectInput(UnresolvedReason.sourceMissing);
      });
    }

    Future<void> checkRestoreOrders(String sourceId) async {
      final c = await canvasWithFirstFrame(sourceId);
      final ctrl = c.read(nodeList.notifier);
      final original = c.read(edgeList).requireValue.single;
      for (final sourceFirst in [true, false]) {
        for (final restoreSourceFirst in [true, false]) {
          final first = await ctrl.removeNode(sourceFirst ? sourceId : cfg);
          expect(await c.read(edgeList.future), sourceFirst ? [original] : isEmpty);
          final second = await ctrl.removeNode(sourceFirst ? cfg : sourceId);
          expect(await c.read(edgeList.future), isEmpty);
          final source = (sourceFirst ? first : second)!;
          final target = (sourceFirst ? second : first)!;
          expect(source.edgeIds, isEmpty);
          expect(target.edgeIds, [original.id]);

          await ctrl.restore(restoreSourceFirst ? source : target);
          expect(await c.read(edgeList.future), restoreSourceFirst ? isEmpty : [original]);
          await ctrl.restore(restoreSourceFirst ? target : source);
          expect(await c.read(edgeList.future), [original]);
        }
      }
    }

    test('IN-1.3 两端分别删除，任意顺序复原都只有原来的输入', () => checkRestoreOrders('take1'));

    test('IN-1.4 视频来源和目标分别删除，任意顺序复原都只有原来的输入', () async {
      seedVideoSource();
      await checkRestoreOrders('clipB');
    });

    test('IN-2.1 未存模型的首帧视频跳过文生视频模型', () async {
      (nodes.rows[cfg]!['type_config']! as Map<String, Object?>).remove('provider_id');
      registry = CachingProviderRegistry({
        providerId: () => FakeProvider(capabilities: fakeVideoCapabilities(id: providerId)),
        'frames': () => FakeProvider(
          capabilities: fakeVideoCapabilities(
            id: 'frames',
            modes: const [GenerationMode.imageToVideo],
            supportsFirstFrame: true,
          ),
        ),
      });
      await secure.store(SecureStorageKeys.providerApiKey('frames'), 'sk');
      seedTake(1);
      seedDataEdge(sourceId: 'A', targetId: cfg, role: 'first_frame');
      await buildCtrl(lastVideo: providerId).submitFromConfigNode(cfg);
      expect(queue.lastTask!.providerId, 'frames');
      expect(queue.lastTask!.firstFramePath, endsWith('images/take1.png'));
      expect(queue.lastTask!.mode, GenerationMode.imageToVideo);
    });

    test('未存模型时优先用上次的可用视频模型', () async {
      (nodes.rows[cfg]!['type_config']! as Map<String, Object?>).remove('provider_id');
      registry = CachingProviderRegistry({
        'other': () => FakeProvider(capabilities: fakeVideoCapabilities(id: 'other')),
        providerId: () => FakeProvider(capabilities: fakeVideoCapabilities(id: providerId)),
      });
      await buildCtrl(lastVideo: providerId).submitFromConfigNode(cfg);
      expect(queue.lastTask!.providerId, providerId);
    });

    test('IN-2.3 首帧没有成片且缺 Key 时优先报输入错误', () async {
      await secure.delete(SecureStorageKeys.providerApiKey(providerId));
      seedDataEdge(sourceId: 'A', targetId: cfg, role: 'first_frame');
      await expectLater(buildCtrl().submitFromConfigNode(cfg), throwsA(isA<UnresolvedInputError>()));
      expect(jobs.creates, isEmpty);
      expect(nodes.creates, isEmpty);
      expect(queue.lastTask, isNull);
    });

    test('IN-2.1 IN-2.6 IN-3.1 首帧跟随最新图，提交后新图不改变请求和快照', () async {
      seedTake(2);
      seedTake(1);
      seedDataEdge(sourceId: 'A', targetId: cfg, role: 'first_frame');
      final done = Completer<JobStatus>();
      queue.manualDone = done;

      await buildCtrl().submitFromConfigNode(cfg);
      seedTake(3);
      done.complete(const JobStatus.success(remoteUrls: []));
      await pumpEventQueue();

      final task = queue.lastTask!;
      expect(task.mode, GenerationMode.imageToVideo);
      expect(task.firstFramePath, '/fake/proj-1/cvx/images/take2.png');
      expect(jobs.creates.single['parameters'], containsPair('first_frame_path', task.firstFramePath));
      expect(snapshotSources(), [
        {
          'role': 'first_frame',
          'source_node_id': 'A',
          'resolved_result_id': 'take2',
          'resolved_path': 'canvases/cvx/images/take2.png',
        },
      ]);
    });

    for (final pinned in [true, false]) {
      test(pinned ? 'IN-2.2 配置取固定图' : 'IN-2.5 产物不跟随新图', () async {
        seedTake(1);
        seedTake(2);
        if (pinned) nodes.rows['A']!['type_config'] = {'pinned_result_id': 'take1'};
        final source = pinned ? 'A' : 'take1';
        seedDataEdge(sourceId: source, targetId: cfg, role: 'first_frame');

        await buildCtrl().submitFromConfigNode(cfg);

        expect(queue.lastTask!.firstFramePath, endsWith('images/take1.png'));
        expect(snapshotSources().single, containsPair('source_node_id', source));
        expect(snapshotSources().single, containsPair('resolved_result_id', 'take1'));
      });
    }

    for (final role in ['first_frame', 'last_frame']) {
      test('IN-2.3 $role 没有成片时不提交', () async {
        seedDataEdge(sourceId: 'A', targetId: cfg, role: role);

        await expectLater(
          buildCtrl().submitFromConfigNode(cfg),
          throwsA(isA<InkError>().having((e) => e.code, 'code', InkErrorCode.unresolvedInput)),
        );
        expect(nodes.creates, isEmpty);
        expect(jobs.creates, isEmpty);
        expect(queue.lastTask, isNull);
      });
    }
  });

  test('video config + first_frame data edge → mode=imageToVideo', () async {
    useVideoProvider(first: true);
    final cfg = await seedVideoConfigNode();
    await secure.store(
      SecureStorageKeys.providerApiKey(providerId),
      'sk-test',
    );
    seedRefImageNode(id: 'ff', imageUrl: 'images/first.png');
    seedDataEdge(sourceId: 'ff', targetId: cfg, role: 'first_frame');

    await buildCtrl().submitFromConfigNode(cfg);

    final task = queue.lastTask!;
    expect(task.mode, GenerationMode.imageToVideo);
    expect(task.firstFramePath, contains('images/first.png'));
  });

  // 同一个 config 节点上两条 first_frame 入边：`GenerationTask.firstFramePath`
  // 只有一个值装得下，另一条的图必然被丢掉。写侧（CanvasEdgesController 的单选
  // 约束）之后这只剩存量数据这一个来源，但**丢掉用户明确指定的图不能无声无息**
  // ——这正是本仓反复出现的那一类：界面上两条都写着「首帧」，发出去只有一张。
  test('两条 first_frame 入边 → 用序上的第一条 + 落一条点名两边的 warn', () async {
    useVideoProvider(first: true);
    final cfg = await seedVideoConfigNode();
    await secure.store(SecureStorageKeys.providerApiKey(providerId), 'sk-test');
    seedRefImageNode(id: 'ffA', imageUrl: 'images/a.png');
    seedRefImageNode(id: 'ffB', imageUrl: 'images/b.png');
    seedDataEdge(sourceId: 'ffA', targetId: cfg, role: 'first_frame');
    seedDataEdge(sourceId: 'ffB', targetId: cfg, role: 'first_frame');
    final RecordingLogger logger = RecordingLogger();

    await buildCtrl(logger: logger).submitFromConfigNode(cfg);

    expect(
      queue.lastTask!.firstFramePath,
      contains('images/a.png'),
      reason: '用哪一条由 listIncoming 的序决定（真库侧的 ORDER BY 由 '
          'repository_sql_templates_test 钉死）——不能在两次运行之间漂',
    );
    final List<LogRecord> warns = logger
        .byLevel(InkLogLevel.warn)
        .where((LogRecord r) => r.msg.contains('duplicate first_frame'))
        .toList();
    expect(warns, hasLength(1), reason: '丢图必须留痕，否则事后只看到"发出去的图不对"');
    expect(warns.single.extra?['used_source_node_id'], 'ffA');
    expect(warns.single.extra?['dropped_source_node_id'], 'ffB');
  });

  test('只有一条 first_frame → 不落重复 warn（不许见谁都喊）', () async {
    useVideoProvider(first: true);
    final cfg = await seedVideoConfigNode();
    await secure.store(SecureStorageKeys.providerApiKey(providerId), 'sk-test');
    seedRefImageNode(id: 'ff', imageUrl: 'images/first.png');
    seedRefImageNode(id: 'ref', imageUrl: 'images/ref.png');
    seedDataEdge(sourceId: 'ff', targetId: cfg, role: 'first_frame');
    seedDataEdge(sourceId: 'ref', targetId: cfg); // reference，不是单选的
    final RecordingLogger logger = RecordingLogger();

    await buildCtrl(logger: logger).submitFromConfigNode(cfg);

    expect(
      logger
          .byLevel(InkLogLevel.warn)
          .where((LogRecord r) => r.msg.contains('duplicate'))
          .toList(),
      isEmpty,
      reason: '两张参考图是合法的；单选只约束首 / 尾帧',
    );
  });

  for (final role in ['first_frame', 'last_frame', 'reference']) {
    test('不支持 $role 时忽略该图，不影响模式和快照', () async {
      useVideoProvider();
      final cfg = await seedVideoConfigNode();
      await secure.store(SecureStorageKeys.providerApiKey(providerId), 'sk');
      seedRefImageNode(id: 'img', imageUrl: 'images/unused.png');
      seedDataEdge(sourceId: 'img', targetId: cfg, role: role);
      final logger = RecordingLogger();

      await buildCtrl(logger: logger).submitFromConfigNode(cfg);

      final task = queue.lastTask!;
      expect(task.mode, GenerationMode.textToVideo);
      expect(task.firstFramePath, isNull);
      expect(task.lastFramePath, isNull);
      expect(task.refImagePaths, isEmpty);
      expect(snapshotSources(), isEmpty);
      final warn = logger.byModule('generation.inputs').single;
      expect(warn.extra, {'source_node_id': 'img', 'role': role, 'provider_id': providerId});
    });
  }

  test('首尾帧全支持 + 双边 → firstFramePath/lastFramePath 都注入', () async {
    useVideoProvider(first: true, last: true);
    final cfg = await seedVideoConfigNode();
    await secure.store(
      SecureStorageKeys.providerApiKey(providerId),
      'sk-test',
    );
    seedRefImageNode(id: 'ff', imageUrl: 'images/first.png');
    seedRefImageNode(id: 'lf', imageUrl: 'images/last.png');
    seedDataEdge(sourceId: 'ff', targetId: cfg, role: 'first_frame');
    seedDataEdge(sourceId: 'lf', targetId: cfg, role: 'last_frame');

    await buildCtrl().submitFromConfigNode(cfg);

    final task = queue.lastTask!;
    expect(task.mode, GenerationMode.imageToVideo);
    expect(task.firstFramePath, contains('images/first.png'));
    expect(task.lastFramePath, contains('images/last.png'));
  });

  test('非 image/video type → InvalidGenerationConfigError', () async {
    nodes.rows['bad'] = {
      'id': 'bad',
      'canvas_id': 'cvx',
      'project_id': 'proj-1',
      'type': 'text',
      'node_role': 'config',
      'type_config': <String, Object?>{'prompt': 'x', 'provider_id': providerId},
    };

    expect(
      () => buildCtrl().submitFromConfigNode('bad'),
      throwsA(isA<InvalidGenerationConfigError>()),
    );
    expect(nodes.creates, isEmpty);
  });
}

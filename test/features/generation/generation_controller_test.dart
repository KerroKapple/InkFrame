// GenerationController 单测 —— 全 fake，不启 PG / 真 Provider。
//
// 覆盖：
//   - 参数校验（找不到 config / 非 config / 空 prompt / Provider 未注册）
//   - API Key 缺失
//   - 成功路径：预创建 result 节点 + jobs.create + queue.submit + 等 done
//   - 失败路径：JobHandle.done = failure → result 节点 softDelete
//   - 异常路径：jobs.create 抛错 → result 节点 softDelete + rethrow

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:inkframe/core/constants/secure_storage_keys.dart';
import 'package:inkframe/core/errors/ink_error.dart';
import 'package:inkframe/core/interfaces/canvas_repository.dart';
import 'package:inkframe/core/interfaces/edge_repository.dart';
import 'package:inkframe/core/interfaces/file_resolver_service.dart';
import 'package:inkframe/core/interfaces/job_queue_service.dart';
import 'package:inkframe/core/interfaces/job_repository.dart';
import 'package:inkframe/core/interfaces/node_repository.dart';
import 'package:inkframe/core/interfaces/secure_storage_service.dart';
import 'package:inkframe/core/interfaces/style_lane_repository.dart';
import 'package:inkframe/core/models/generation_task.dart';
import 'package:inkframe/core/models/job_status.dart';
import 'package:inkframe/core/models/provider_capabilities.dart';
import 'package:inkframe/core/paths/app_paths.dart';
import 'package:inkframe/features/canvas/models/canvas_node.dart'
    show kNodeCardSize, kResultColumnGap, kResultRowGap;
import 'package:inkframe/features/generation/generation_controller.dart';
import 'package:inkframe/features/generation/models/job_state.dart';
import 'package:inkframe/features/generation/providers/jobs_registry.dart';
import 'package:inkframe/core/logging/logger_service.dart';
import 'package:inkframe/providers/provider_registry.dart';
import 'package:inkframe/services/file_resolver_service.dart';
import 'package:inkframe/services/job_queue_service.dart';

import '../../helpers/recording_logger.dart';
import '../../_harness/fake_batch_result.dart';
import '../../_harness/fake_character.dart';
import '../../_harness/fake_providers.dart';
import '../../_harness/fake_repositories.dart';
import '../../_harness/fake_unit_of_work.dart';

// ---- fakes ------------------------------------------------------------

class _FakeNodeRepo implements NodeRepository {
  final Map<String, Map<String, Object?>> rows = {};
  final List<Map<String, Object?>> creates = [];
  final List<String> softDeleted = [];
  int _idSeq = 0;

  int canvasReads = 0;
  final lookups = <String>[];
  bool findThrows = false;
  bool listThrows = false;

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
      'lane_id': laneId,
      'position_x': positionX,
      'position_y': positionY,
      // 快照（gen_inputs）必须随 create 一起写——patchTypeConfig 在这个 fake 里是空操作，
      // 断言读这里就钉住了「同一事务、随建行带上」。
      'type_config': typeConfig,
    });
    rows[id] = {
      'id': id,
      'canvas_id': canvasId,
      'type': type,
      'node_role': nodeRole,
      'source_node_id': sourceNodeId,
      'lane_id': laneId,
      'position_x': positionX,
      'position_y': positionY,
      'type_config': typeConfig,
    };
    return id;
  }

  @override
  Future<Map<String, Object?>?> findById(String id) async {
    lookups.add(id);
    if (findThrows) throw const LocalIOError();
    return rows[id];
  }
  @override
  Future<int> softDelete(String id) async {
    softDeleted.add(id);
    rows.remove(id);
    return 1;
  }

  /// 产物落点要数 config 名下现存产物：按画布过滤现存行（软删的行已从 rows 移除）。
  @override
  Future<List<Map<String, Object?>>> listByCanvas(String canvasId) async {
    canvasReads++;
    if (listThrows) throw const LocalIOError();
    return rows.values.where((r) => r['canvas_id'] == canvasId).toList();
  }

  // 未使用接口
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
  Future<int> patchTypeConfig(String id, Map<String, Object?> patch) async => 0;
  @override
  Future<int> restore(String id) async => 0;
  @override
  Future<int> hardDelete(String id) async => 0;
}

class _FakeJobRepo implements JobRepository {
  final List<Map<String, Object?>> creates = [];
  final List<String> hardDeleted = [];
  bool createThrows = false;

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
    if (createThrows) throw const LocalIOError();
    final id = 'j${creates.length + 1}';
    creates.add({
      'id': id,
      'canvas_id': canvasId,
      'source_node_id': sourceNodeId,
      'result_node_id': resultNodeId,
      'provider_id': providerId,
      'full_prompt': fullPrompt,
      'parameters': parameters,
      'batch_size': batchSize,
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
  }) async => 0;
  @override
  Future<int> hardDelete(String id) async {
    hardDeleted.add(id);
    return 1;
  }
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
  _FakeHandle(this._jobId, this._statuses, this._doneFactory);
  final String _jobId;
  final List<JobStatus> _statuses;
  final Future<JobStatus> Function() _doneFactory;
  @override
  String get jobId => _jobId;
  @override
  Stream<JobStatus> get status => Stream<JobStatus>.fromIterable(_statuses);
  @override
  Future<JobStatus> get done => _doneFactory();
}

class _FakeJobQueue implements JobQueueService {
  _FakeJobQueue(this.finalStatus);
  JobStatus finalStatus;
  GenerationTask? lastTask;
  bool submitThrows = false;

  /// 置非空则 done 由测试手动完成（模拟提交后、终态前的中间窗口）。
  Completer<JobStatus>? manualDone;

  @override
  Future<void> init() async {}
  @override
  List<ResumedJob> resume() => const [];
  @override
  int get lostOnExitCount => 0;
  @override
  Future<JobHandle> submit(GenerationTask task) async {
    if (submitThrows) throw StateError('submit boom');
    lastTask = task;
    return _FakeHandle(
      task.jobId,
      const [JobStatus.inProgress(progress: 0.4)],
      // done 默认延后一个 microtask 完成，保证 status 流先 emit，再到终态——
      // 避免 fire-and-forget 下 JobRunning 事件因竞态丢失。
      () =>
          manualDone?.future ?? Future<JobStatus>.microtask(() => finalStatus),
    );
  }

  @override
  Future<void> cancel(String jobId) async {}
  @override
  void dispose() {}
}

/// 记录所有 upsert 事件的 JobsRegistry——单测断言状态机推进序列。
///
/// Notifier 未挂到 ProviderContainer 时 `super.upsert` 会因 state 未初始化抛错，
/// 故仅记录 events，不调 super。
class _RecordingRegistry extends JobsRegistry {
  final List<JobState> events = [];
  final firstTerminal = Completer<JobState>();

  @override
  void upsert(JobState job) {
    events.add(job);
    if (job.isTerminal && !firstTerminal.isCompleted) firstTerminal.complete(job);
  }
}

class _FakeEdgeRepo implements EdgeRepository {
  final List<Map<String, Object?>> rows = [];
  bool listThrows = false;
  int incomingReads = 0;

  @override
  Future<List<Map<String, Object?>>> listIncoming(String targetNodeId) async {
    incomingReads++;
    if (listThrows) throw const LocalIOError();
    return rows.where((r) => r['target_node_id'] == targetNodeId).toList();
  }

  @override
  Future<String> create({
    required String canvasId,
    required String sourceNodeId,
    required String targetNodeId,
    required String edgeType,
    String role = 'reference',
    int sortOrder = 0,
  }) async {
    final id = 'e${rows.length + 1}';
    rows.add({
      'id': id,
      'canvas_id': canvasId,
      'source_node_id': sourceNodeId,
      'target_node_id': targetNodeId,
      'edge_type': edgeType,
      'role': role,
    });
    return id;
  }

  @override
  Future<Map<String, Object?>?> findById(String id) async => null;
  @override
  Future<List<Map<String, Object?>>> listByCanvas(String c) async => [];
  @override
  Future<List<Map<String, Object?>>> listOutgoing(String s) async => [];
  @override
  Future<int> update(String id, Map<String, Object?> patch) async => 0;
  @override
  Future<int> softDelete(String id) async => 0;
  @override
  Future<int> restore(String id) async => 0;
  @override
  Future<int> hardDelete(String id) async => 0;
}

class _FakeCanvasRepo implements CanvasRepository {
  @override
  Future<List<Map<String, Object?>>> listTrashedByProject(String projectId) async =>
      const <Map<String, Object?>>[];

  /// 画布底稿风格前 / 后缀；两者都 null 时 findById 照旧返回 null。
  String? prefix;
  String? suffix;
  @override
  Future<Map<String, Object?>?> findById(String id) async {
    if (prefix == null && suffix == null) return null;
    return <String, Object?>{
      'base_style_prefix': prefix ?? '',
      'base_style_suffix': suffix ?? '',
    };
  }
  @override
  Future<String> create({
    required String projectId,
    required String name,
    String baseStylePrefix = '',
    String baseStyleSuffix = '',
  }) async => '';
  @override
  Future<List<Map<String, Object?>>> listByProject(String projectId) async =>
      [];
  @override
  Future<List<Map<String, Object?>>> listByProjects(
    List<String> projectIds,
  ) async => [];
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
  /// 泳道 id → 风格提示词；命中才返回行。
  final Map<String, String> stylePrompts = {};
  @override
  Future<Map<String, Object?>?> findById(String id) async {
    final sp = stylePrompts[id];
    if (sp == null) return null;
    return <String, Object?>{'style_prompt': sp};
  }
  @override
  Future<String> create({
    required String canvasId,
    String label = '',
    String stylePrompt = '',
    int sortOrder = 0,
    String? tintColor,
    double size = 400.0,
  }) async => '';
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
  }) {
    if (relativePath.startsWith('../')) throw PathSecurityError('invalid path');
    return File('/fake/$projectId/$canvasId/$relativePath');
  }
  @override
  String toRelative({
    required String projectId,
    required String canvasId,
    required File source,
  }) => source.path;
}

// ---- tests ------------------------------------------------------------

void main() {
  const providerId = 'gemini-image';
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
  late RecordingLogger logger;
  late FakeCharacterRepo characters;
  late FakeCharacterAssetService characterAssets;
  late FakeBatchResultRepo batchResults;

  GenerationController buildCtrl() => GenerationController(
    nodes: nodes,
    edges: edges,
    jobs: jobs,
    secure: secure,
    queue: queue,
    registry: registry,
    resolver: resolver,
    canvas: canvasRepo,
    lanes: laneRepo,
    characters: characters,
    characterAssets: characterAssets,
    batchResults: batchResults,
    uow: FakeUnitOfWork(
      FakeRepositoryScope(nodes: nodes, jobs: jobs, batchResults: batchResults),
    ),
    jobsRegistry: jobsRegistry,
    logger: logger,
  );

  void useCapableProvider({int maxRefImages = 4}) {
    registry = CachingProviderRegistry({
      providerId: () => FakeProvider(
        capabilities: fakeImageCapabilities(
          id: providerId,
          modes: const <GenerationMode>[
            GenerationMode.textToImage,
            GenerationMode.imageToImage,
          ],
          maxRefImages: maxRefImages,
        ),
      ),
    });
  }

  setUp(() {
    nodes = _FakeNodeRepo();
    edges = _FakeEdgeRepo();
    resolver = _FakeResolver();
    jobs = _FakeJobRepo();
    secure = _FakeSecure();
    queue = _FakeJobQueue(const JobStatus.success(remoteUrls: []));
    useCapableProvider();
    canvasRepo = _FakeCanvasRepo();
    laneRepo = _FakeLaneRepo();
    jobsRegistry = _RecordingRegistry();
    logger = RecordingLogger();
    characters = FakeCharacterRepo();
    characterAssets = FakeCharacterAssetService();
    batchResults = FakeBatchResultRepo();
  });

  Future<String> seedConfigNode({
    String prompt = 'a cat',
    String? providerIdOverride,
    String? projectId = 'proj-1',
  }) async {
    const id = 'cfg1';
    final typeConfig = <String, Object?>{'prompt': prompt};
    if (providerIdOverride != null) {
      typeConfig['provider_id'] = providerIdOverride;
    }
    nodes.rows[id] = {
      'id': id,
      'canvas_id': 'cvx',
      'project_id': projectId,
      'type': 'image',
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

  test('IN-1.2 IN-3.1 未固定的图像配置生成 take 3 后连线不变，落盘保留提交时的来源', () async {
    final root = await Directory.systemTemp.createTemp('inkframe-take-');
    addTearDown(() => root.delete(recursive: true));
    final files = DefaultFileResolverService(DefaultAppPaths.forRoot(root));
    final store = InMemoryNodeRepository();
    final links = InMemoryEdgeRepository();
    final image = await store.create(
      canvasId: 'cvx',
      type: 'image',
      nodeRole: 'config',
      typeConfig: const {'prompt': 'harbor', 'provider_id': providerId},
    );
    await store.update(image, {'project_id': 'proj-1'});
    Future<String> take(int number) => store.create(
      canvasId: 'cvx',
      type: 'image',
      nodeRole: 'result',
      sourceNodeId: image,
      typeConfig: {'image_url': 'images/$number.png'},
    );
    final first = await take(1);
    await take(2);
    final video = await store.create(canvasId: 'cvx', type: 'video', nodeRole: 'config');
    Future<String> connect(String source, String target, String role) => links.create(
      canvasId: 'cvx',
      sourceNodeId: source,
      targetNodeId: target,
      edgeType: 'data',
      role: role,
    );
    await connect(image, video, 'first_frame');
    await links.softDelete(await connect(image, video, 'last_frame'));
    // 用旧图做参考，确保新产物有非空快照。
    await connect(first, image, 'reference');
    final before = links.rows.map((id, row) => MapEntry(id, Map.of(row)));
    final response = Completer<JobStatus>();
    final provider = FakeProvider(
      capabilities: fakeImageCapabilities(
        id: providerId,
        modes: const [GenerationMode.textToImage, GenerationMode.imageToImage],
        maxRefImages: 1,
      ),
      onPoll: (_) => response.future,
    );
    final providers = CachingProviderRegistry({providerId: () => provider});
    final jobQueue = InMemoryJobQueueService(
      registry: providers,
      fileResolver: files,
      nodeRepo: store,
    );
    addTearDown(jobQueue.dispose);
    await secure.store(SecureStorageKeys.providerApiKey(providerId), 'sk');
    final controller = GenerationController(
      nodes: store,
      edges: links,
      jobs: jobs,
      secure: secure,
      queue: jobQueue,
      registry: providers,
      resolver: files,
      canvas: canvasRepo,
      lanes: laneRepo,
      characters: characters,
      characterAssets: characterAssets,
      batchResults: batchResults,
      uow: FakeUnitOfWork(FakeRepositoryScope(nodes: store, edges: links, jobs: jobs)),
      jobsRegistry: jobsRegistry,
    );

    final jobId = await controller.submitFromConfigNode(image);
    final result = jobs.creates.single['result_node_id']! as String;
    Map<String, Object?> config(String id) => store.rows[id]!['type_config']! as Map<String, Object?>;
    Object? sources() => (config(result)['gen_inputs']! as Map<String, Object?>)['sources'];
    final expected = [
      {
        'role': 'reference',
        'source_node_id': first,
        'resolved_result_id': first,
        'resolved_path': 'canvases/cvx/images/1.png',
      },
    ];
    expect(sources(), expected);
    expect(config(result)['image_url'], isNull);
    final bytes = Uint8List.fromList([1, 2, 3]);
    response.complete(JobStatus.success(remoteUrls: const [], inlineBytes: [bytes]));

    final terminal = await jobsRegistry.firstTerminal.future;
    expect(terminal, isA<JobSucceeded>());
    expect(store.rows[result]!['source_node_id'], image);
    expect(store.rows.values.where((row) => row['source_node_id'] == image), hasLength(3));
    final path = 'images/$jobId-0.png';
    expect(config(result)['image_url'], path);
    final file = files.resolve(projectId: 'proj-1', canvasId: 'cvx', relativePath: path);
    expect(await file.readAsBytes(), bytes);
    expect(sources(), expected);
    expect(config(image)['pinned_result_id'], isNull);
    expect(links.rows, before);
  });

  // ---- M2 角色一致性注入 ----------------------------------------------
  Future<String> seedConfigNodeWithCharacters({
    required List<String> characterIds,
  }) async {
    const id = 'cfgC';
    nodes.rows[id] = {
      'id': id,
      'canvas_id': 'cvx',
      'project_id': 'proj-1',
      'type': 'image',
      'node_role': 'config',
      'type_config': <String, Object?>{
        'prompt': 'a cat',
        'provider_id': providerId,
        'character_ids': characterIds,
      },
    };
    return id;
  }

  test(
    '角色一致性：provider 支持参考图 → 角色图并入 refImagePaths + mode 翻 imageToImage + 落盘参数带上',
    () async {
      useCapableProvider();
      characters = FakeCharacterRepo(<String, Map<String, Object?>>{
        'char-1': <String, Object?>{
          'id': 'char-1',
          'project_id': 'proj-1',
          'name': 'Hero',
          'reference_image_paths': <String>['characters/hero-0.png'],
        },
      });
      final cfg = await seedConfigNodeWithCharacters(characterIds: ['char-1']);
      await secure.store(SecureStorageKeys.providerApiKey(providerId), 'sk');

      await buildCtrl().submitFromConfigNode(cfg);

      const expectedAbs = '/abs/proj-1/characters/hero-0.png';
      expect(queue.lastTask?.refImagePaths, contains(expectedAbs));
      expect(queue.lastTask?.mode, GenerationMode.imageToImage);
      final params = jobs.creates.first['parameters'] as Map<String, Object?>;
      expect(params['ref_image_paths'], contains(expectedAbs));
    },
  );

  // ---- P4：以该种子重跑 ----------------------------------------------------

  test('P4 seedOverride：这一次用指定 seed，且不写回节点', () async {
    useCapableProvider();
    final cfg = await seedConfigNodeWithCharacters(characterIds: const <String>[]);
    (nodes.rows[cfg]!['type_config']! as Map<String, Object?>)['seed'] = 111;
    await secure.store(SecureStorageKeys.providerApiKey(providerId), 'sk');

    await buildCtrl().submitFromConfigNode(cfg, seedOverride: 42);

    final params = jobs.creates.first['parameters']! as Map<String, Object?>;
    expect(params['seed'], 42);
    expect(
      (nodes.rows[cfg]!['type_config']! as Map<String, Object?>)['seed'],
      111,
      reason: '用户自己填的 seed 不能被重跑覆盖掉',
    );
  });

  test('P4 seedOverride 缺省 → 沿用节点上的 seed', () async {
    useCapableProvider();
    final cfg = await seedConfigNodeWithCharacters(characterIds: const <String>[]);
    (nodes.rows[cfg]!['type_config']! as Map<String, Object?>)['seed'] = 111;
    await secure.store(SecureStorageKeys.providerApiKey(providerId), 'sk');

    await buildCtrl().submitFromConfigNode(cfg);

    expect((jobs.creates.first['parameters']! as Map<String, Object?>)['seed'], 111);
  });

  // ---- P4：角色 description 与参考图同一道门 --------------------------------

  test('P4 角色描述：provider 支持参考图 → description 进 fullPrompt（在用户提示词之前）', () async {
    useCapableProvider();
    characters = FakeCharacterRepo(<String, Map<String, Object?>>{
      'char-1': <String, Object?>{
        'id': 'char-1',
        'project_id': 'proj-1',
        'name': 'Hero',
        'description': '中年男性，粗布行囊',
        'reference_image_paths': <String>['characters/hero-0.png'],
      },
    });
    final cfg = await seedConfigNodeWithCharacters(characterIds: ['char-1']);
    await secure.store(SecureStorageKeys.providerApiKey(providerId), 'sk');

    await buildCtrl().submitFromConfigNode(cfg);

    final String full = jobs.creates.first['full_prompt']! as String;
    expect(full, contains('中年男性，粗布行囊'));
    expect(
      full.indexOf('中年男性，粗布行囊') < full.indexOf('a cat'),
      isTrue,
      reason: '描述是带进来的上下文，排在用户这一次写的话之前',
    );
    expect(queue.lastTask!.prompt, full, reason: '下发给 provider 的就是这条');
  });

  test('P4 角色描述：多角色按 character_ids 顺序，整体排在连线文本之后、用户提示词之前', () async {
    // 顺序是注入契约的一部分：描述是「这个人一直长这样」的补充，属于随上下文带进来
    // 的文本，既不能盖过用户这一次写的话，也不该插到连线文本前面。既有三例只断言
    // 「描述在用户提示词之前」，两个角色互换、或描述与连线文本对调都测不出来。
    useCapableProvider();
    characters = FakeCharacterRepo(<String, Map<String, Object?>>{
      'char-1': <String, Object?>{
        'id': 'char-1',
        'project_id': 'proj-1',
        'name': 'Hero',
        'description': 'DESC-A',
        'reference_image_paths': <String>['characters/a-0.png'],
      },
      'char-2': <String, Object?>{
        'id': 'char-2',
        'project_id': 'proj-1',
        'name': 'Boy',
        'description': 'DESC-B',
        'reference_image_paths': <String>['characters/b-0.png'],
      },
    });
    final cfg = await seedConfigNodeWithCharacters(
      characterIds: <String>['char-1', 'char-2'],
    );
    nodes.rows['txt1'] = <String, Object?>{
      'id': 'txt1',
      'canvas_id': 'cvx',
      'project_id': 'proj-1',
      'type': 'text',
      'node_role': 'config',
      'type_config': <String, Object?>{'text': 'TEXT-T'},
    };
    seedDataEdge(sourceId: 'txt1', targetId: cfg);
    await secure.store(SecureStorageKeys.providerApiKey(providerId), 'sk');

    await buildCtrl().submitFromConfigNode(cfg);

    final String full = jobs.creates.first['full_prompt']! as String;
    final int t = full.indexOf('TEXT-T');
    final int a = full.indexOf('DESC-A');
    final int b = full.indexOf('DESC-B');
    final int user = full.indexOf('a cat');
    expect(<int>[t, a, b, user], everyElement(greaterThanOrEqualTo(0)),
        reason: '四段都要在提示词里');
    expect(t < a, isTrue, reason: '连线文本在角色描述之前');
    expect(a < b, isTrue, reason: '多角色按 character_ids 的顺序，不是库里的顺序');
    expect(b < user, isTrue, reason: '所有带进来的上下文都排在用户这一次写的话之前');
  });

  test('P4 角色描述：provider maxRefImages=0 → 图注不进去，描述也不单独注', () async {
    useCapableProvider(maxRefImages: 0);
    characters = FakeCharacterRepo(<String, Map<String, Object?>>{
      'char-1': <String, Object?>{
        'id': 'char-1',
        'project_id': 'proj-1',
        'description': '中年男性，粗布行囊',
        'reference_image_paths': <String>['characters/hero-0.png'],
      },
    });
    final cfg = await seedConfigNodeWithCharacters(characterIds: ['char-1']);
    await secure.store(SecureStorageKeys.providerApiKey(providerId), 'sk');

    await buildCtrl().submitFromConfigNode(cfg);

    expect(jobs.creates.first['full_prompt'], isNot(contains('中年男性')));
  });

  test('P4 角色描述：description 为空 → 提示词不变', () async {
    useCapableProvider();
    characters = FakeCharacterRepo(<String, Map<String, Object?>>{
      'char-1': <String, Object?>{
        'id': 'char-1',
        'project_id': 'proj-1',
        'description': '   ',
        'reference_image_paths': <String>['characters/hero-0.png'],
      },
    });
    final cfg = await seedConfigNodeWithCharacters(characterIds: ['char-1']);
    await secure.store(SecureStorageKeys.providerApiKey(providerId), 'sk');

    await buildCtrl().submitFromConfigNode(cfg);

    expect(jobs.creates.first['full_prompt'], 'a cat', reason: '空白描述不进提示词');
  });

  test('角色一致性：provider maxRefImages=0 → 不注入，保持 textToImage', () async {
    useCapableProvider(maxRefImages: 0);
    characters = FakeCharacterRepo(<String, Map<String, Object?>>{
      'char-1': <String, Object?>{
        'id': 'char-1',
        'project_id': 'proj-1',
        'reference_image_paths': <String>['characters/hero-0.png'],
      },
    });
    final cfg = await seedConfigNodeWithCharacters(characterIds: ['char-1']);
    await secure.store(SecureStorageKeys.providerApiKey(providerId), 'sk');

    await buildCtrl().submitFromConfigNode(cfg);

    expect(queue.lastTask?.refImagePaths, isEmpty);
    expect(queue.lastTask?.mode, GenerationMode.textToImage);
  });

  test('角色一致性：角色资产文件缺失 → 跳过（不注入）', () async {
    useCapableProvider();
    characters = FakeCharacterRepo(<String, Map<String, Object?>>{
      'char-1': <String, Object?>{
        'id': 'char-1',
        'project_id': 'proj-1',
        'reference_image_paths': <String>['characters/hero-0.png'],
      },
    });
    characterAssets = FakeCharacterAssetService(existing: <String>{});
    final cfg = await seedConfigNodeWithCharacters(characterIds: ['char-1']);
    await secure.store(SecureStorageKeys.providerApiKey(providerId), 'sk');

    await buildCtrl().submitFromConfigNode(cfg);

    expect(queue.lastTask?.refImagePaths, isEmpty);
    expect(queue.lastTask?.mode, GenerationMode.textToImage);
  });

  test('角色一致性：多个角色的参考图按序并入', () async {
    useCapableProvider();
    characters = FakeCharacterRepo(<String, Map<String, Object?>>{
      'char-1': <String, Object?>{
        'id': 'char-1',
        'project_id': 'proj-1',
        'reference_image_paths': <String>['characters/a.png'],
      },
      'char-2': <String, Object?>{
        'id': 'char-2',
        'project_id': 'proj-1',
        'reference_image_paths': <String>['characters/b.png'],
      },
    });
    final cfg = await seedConfigNodeWithCharacters(
      characterIds: ['char-1', 'char-2'],
    );
    await secure.store(SecureStorageKeys.providerApiKey(providerId), 'sk');

    await buildCtrl().submitFromConfigNode(cfg);

    expect(
      queue.lastTask?.refImagePaths,
      containsAll(<String>[
        '/abs/proj-1/characters/a.png',
        '/abs/proj-1/characters/b.png',
      ]),
    );
  });

  test('角色一致性：provider maxRefImages>0 但无 imageToImage 模式 → 不注入', () async {
    registry = CachingProviderRegistry({
      providerId: () => FakeProvider(
        capabilities: fakeImageCapabilities(
          id: providerId,
          modes: const <GenerationMode>[GenerationMode.textToImage],
          maxRefImages: 4,
        ),
      ),
    });
    characters = FakeCharacterRepo(<String, Map<String, Object?>>{
      'char-1': <String, Object?>{
        'id': 'char-1',
        'project_id': 'proj-1',
        'reference_image_paths': <String>['characters/a.png'],
      },
    });
    final cfg = await seedConfigNodeWithCharacters(characterIds: ['char-1']);
    await secure.store(SecureStorageKeys.providerApiKey(providerId), 'sk');

    await buildCtrl().submitFromConfigNode(cfg);

    expect(queue.lastTask?.refImagePaths, isEmpty);
    expect(queue.lastTask?.mode, GenerationMode.textToImage);
  });

  test(
    '成功路径（fire-and-forget）：立即返回 jobId，后台推进 queued→running→succeeded',
    () async {
      final cfg = await seedConfigNode();
      await secure.store(
        SecureStorageKeys.providerApiKey(providerId),
        'sk-test',
      );

      final jobId = await buildCtrl().submitFromConfigNode(cfg);

      // 同步契约：提交即返回非空 jobId + result 节点已预创建。
      expect(jobId, isNotEmpty);
      expect(nodes.creates, hasLength(1));
      expect(nodes.creates.first['node_role'], 'result');
      expect(nodes.creates.first['source_node_id'], cfg);
      expect(jobs.creates, hasLength(1));
      expect(jobs.creates.first['result_node_id'], nodes.creates.first['id']);
      expect(queue.lastTask?.prompt, 'a cat');

      // 等待后台跟踪完成。
      await pumpEventQueue();

      final types = jobsRegistry.events.map((e) => e.runtimeType).toList();
      expect(types.first, JobQueued);
      expect(types, contains(JobRunning));
      expect(types.last, JobSucceeded);
      expect(nodes.softDeleted, isEmpty);
    },
  );

  test('图像节点未存模型时用候选第一项', () async {
    const first = 'other-image';
    registry = CachingProviderRegistry({
      first: () => FakeProvider(capabilities: fakeImageCapabilities(id: first)),
      providerId: () => FakeProvider(capabilities: fakeImageCapabilities(id: providerId)),
    });
    final cfg = await seedConfigNode();
    await secure.store(
      SecureStorageKeys.providerApiKey(first),
      'sk-test',
    );

    await buildCtrl().submitFromConfigNode(cfg);

    expect(jobs.creates.first['provider_id'], first);
    expect(queue.lastTask?.providerId, first);
  });

  test('config 节点不存在 → InvalidGenerationConfigError', () async {
    expect(
      () => buildCtrl().submitFromConfigNode('missing'),
      throwsA(isA<InvalidGenerationConfigError>()),
    );
  });

  test('节点存在但不是 config → InvalidGenerationConfigError', () async {
    nodes.rows['r1'] = {
      'id': 'r1',
      'canvas_id': 'cvx',
      'type': 'image',
      'node_role': 'result',
      'type_config': const <String, Object?>{'prompt': 'x'},
    };
    expect(
      () => buildCtrl().submitFromConfigNode('r1'),
      throwsA(isA<InvalidGenerationConfigError>()),
    );
  });

  test('prompt 空 → InvalidGenerationConfigError', () async {
    final cfg = await seedConfigNode(prompt: '   ');
    await secure.store(SecureStorageKeys.providerApiKey(providerId), 'sk');
    expect(
      () => buildCtrl().submitFromConfigNode(cfg),
      throwsA(isA<InvalidGenerationConfigError>()),
    );
    expect(nodes.creates, isEmpty, reason: '参数校验失败，不该创 result 节点');
  });

  test('未注册 Provider → ProviderNotRegisteredError', () async {
    final cfg = await seedConfigNode(providerIdOverride: 'nope');
    expect(
      () => buildCtrl().submitFromConfigNode(cfg),
      throwsA(isA<ProviderNotRegisteredError>()),
    );
    expect(nodes.creates, isEmpty);
  });

  test('API Key 未配置 → MissingApiKeyError，不创 result', () async {
    final cfg = await seedConfigNode();
    expect(
      () => buildCtrl().submitFromConfigNode(cfg),
      throwsA(isA<MissingApiKeyError>()),
    );
    expect(nodes.creates, isEmpty);
  });

  test(
    'Provider 失败（done = failure）→ 末态 JobFailed + result 节点 softDelete',
    () async {
      final cfg = await seedConfigNode();
      await secure.store(SecureStorageKeys.providerApiKey(providerId), 'sk');
      queue.finalStatus = const JobStatus.failure(
        error: ProviderError(code: InkErrorCode.providerServer),
      );

      await buildCtrl().submitFromConfigNode(cfg);
      await pumpEventQueue();

      expect(jobsRegistry.events.last, isA<JobFailed>());
      expect(nodes.softDeleted, contains(nodes.creates.first['id']));
    },
  );

  for (final urlKey in ['image_url', 'video_url']) {
    for (final cancel in [false, true]) {
      test('已有 $urlKey 时保留节点，取消=$cancel', () async {
        final cfg = await seedConfigNode();
        await secure.store(SecureStorageKeys.providerApiKey(providerId), 'sk');
        final done = Completer<JobStatus>();
        queue.manualDone = done;
        await buildCtrl().submitFromConfigNode(cfg);
        final id = nodes.creates.first['id'] as String;
        nodes.rows[id]!['type_config'] = {'image_url': '', urlKey: 'saved'};
        done.complete(JobStatus.failure(
          error: cancel
              ? const CancelledError.byUser()
              : const ProviderError(code: InkErrorCode.invalidParameter),
        ));
        await pumpEventQueue();
        expect(nodes.softDeleted, isEmpty);
        expect(jobsRegistry.events.last, cancel ? isA<JobCancelled>() : isA<JobFailed>());
      });
    }
  }

  test('退出暂停不删除结果节点，也不发布终态卡片', () async {
    final cfg = await seedConfigNode();
    await secure.store(SecureStorageKeys.providerApiKey(providerId), 'sk');
    queue.finalStatus = const JobStatus.failure(error: CancelledError.onExit());

    await buildCtrl().submitFromConfigNode(cfg);
    await pumpEventQueue();

    expect(jobsRegistry.events.last.isActive, isTrue);
    expect(nodes.softDeleted, isEmpty);
  });

  test(
    '用户取消（done = failure，error 为 CancelledError.byUser）→ 末态 JobCancelled + softDelete',
    () async {
      final cfg = await seedConfigNode();
      await secure.store(SecureStorageKeys.providerApiKey(providerId), 'sk');
      queue.finalStatus = const JobStatus.failure(
        error: CancelledError.byUser(),
      );

      await buildCtrl().submitFromConfigNode(cfg);
      await pumpEventQueue();

      expect(jobsRegistry.events.last, isA<JobCancelled>());
      expect(nodes.softDeleted, contains(nodes.creates.first['id']));
    },
  );

  test('jobs.create 抛错 → 创建事务回滚，submit 未触达，rethrow', () async {
    final cfg = await seedConfigNode();
    await secure.store(SecureStorageKeys.providerApiKey(providerId), 'sk');
    jobs.createThrows = true;

    await expectLater(
      buildCtrl().submitFromConfigNode(cfg),
      throwsA(isA<LocalIOError>()),
    );
    // 事务回滚由真 PG 保证；此处断言 submit 阶段未触达（无 task）。
    expect(queue.lastTask, isNull);
  });

  test('queue.submit 失败 → 清孤儿 result + job（补偿）后 rethrow', () async {
    final cfg = await seedConfigNode();
    await secure.store(SecureStorageKeys.providerApiKey(providerId), 'sk');
    queue.submitThrows = true;

    await expectLater(
      buildCtrl().submitFromConfigNode(cfg),
      throwsA(isA<StateError>()),
    );
    expect(nodes.softDeleted, contains(nodes.creates.first['id']));
    expect(jobs.hardDeleted, contains(jobs.creates.first['id']));
  });

  group('logger 注入点（FIX-016 / ME-21）', () {
    test('job 终态失败 → ERROR 日志（module=generation.controller）', () async {
      final cfg = await seedConfigNode();
      await secure.store(SecureStorageKeys.providerApiKey(providerId), 'sk');
      queue.finalStatus = const JobStatus.failure(
        error: ProviderError(code: InkErrorCode.providerServer),
      );

      await buildCtrl().submitFromConfigNode(cfg);
      await pumpEventQueue();

      final errors = logger.byLevel(InkLogLevel.error);
      expect(errors, isNotEmpty);
      expect(errors.first.module, 'generation.controller');
      expect(
        errors.first.extra?['error_code'],
        InkErrorCode.providerServer.wire,
      );
    });

    test(
      '创建事务失败 → ERROR 日志（module=generation.controller）后照常 rethrow',
      () async {
        final cfg = await seedConfigNode();
        await secure.store(SecureStorageKeys.providerApiKey(providerId), 'sk');
        jobs.createThrows = true;

        await expectLater(
          buildCtrl().submitFromConfigNode(cfg),
          throwsA(isA<LocalIOError>()),
        );
        expect(
          logger
              .byLevel(InkLogLevel.error)
              .where((r) => r.module == 'generation.controller'),
          isNotEmpty,
        );
      },
    );

    test('成功提交 → INFO 日志带 job_id / provider_id', () async {
      final cfg = await seedConfigNode();
      await secure.store(SecureStorageKeys.providerApiKey(providerId), 'sk');

      final jobId = await buildCtrl().submitFromConfigNode(cfg);
      await pumpEventQueue();

      final infos = logger.byLevel(InkLogLevel.info);
      expect(
        infos.where(
          (r) =>
              r.module == 'generation.controller' &&
              r.extra?['job_id'] == jobId &&
              r.extra?['provider_id'] == providerId,
        ),
        isNotEmpty,
      );
    });
  });

  group('config 参数抬升（seed / negative_prompt / batch_size / sourceNodeId）', () {
    Future<String> seedParamNode(Map<String, Object?> extra) async {
      const id = 'cfgp';
      nodes.rows[id] = {
        'id': id,
        'canvas_id': 'cvx',
        'project_id': 'proj-1',
        'type': 'image',
        'node_role': 'config',
        'type_config': <String, Object?>{
          'prompt': 'a cat',
          'provider_id': providerId,
          ...extra,
        },
      };
      return id;
    }

    test(
      'seed / negative_prompt / batch_size 抬进 GenerationTask + jobs.create',
      () async {
        final cfg = await seedParamNode(<String, Object?>{
          'seed': 42,
          'negative_prompt': 'blurry, low quality',
          'batch_size': 3,
        });
        await secure.store(SecureStorageKeys.providerApiKey(providerId), 'sk');

        await buildCtrl().submitFromConfigNode(cfg);

        final task = queue.lastTask!;
        expect(task.seed, 42);
        expect(task.negativePrompt, 'blurry, low quality');
        expect(task.batchSize, 3);

        final created = jobs.creates.first;
        expect(created['batch_size'], 3);
        final params = created['parameters']! as Map<String, Object?>;
        expect(params['seed'], 42);
        expect(params['negative_prompt'], 'blurry, low quality');
        expect(params['batch_size'], 3);
      },
    );

    test('缺省时 seed=null / negativePrompt=null / batchSize=1', () async {
      final cfg = await seedConfigNode();
      await secure.store(SecureStorageKeys.providerApiKey(providerId), 'sk');

      await buildCtrl().submitFromConfigNode(cfg);

      final task = queue.lastTask!;
      expect(task.seed, isNull);
      expect(task.negativePrompt, isNull);
      expect(task.batchSize, 1);
    });

    test('negative_prompt 全空白视为未设置（null）', () async {
      final cfg = await seedParamNode(<String, Object?>{
        'negative_prompt': '   ',
      });
      await secure.store(SecureStorageKeys.providerApiKey(providerId), 'sk');

      await buildCtrl().submitFromConfigNode(cfg);

      expect(queue.lastTask!.negativePrompt, isNull);
    });

    test('JobState 事件携带 sourceNodeId = configNodeId', () async {
      final cfg = await seedConfigNode();
      await secure.store(SecureStorageKeys.providerApiKey(providerId), 'sk');

      await buildCtrl().submitFromConfigNode(cfg);
      await pumpEventQueue();

      expect(jobsRegistry.events, isNotEmpty);
      expect(
        jobsRegistry.events.every((e) => e.sourceNodeId == cfg),
        isTrue,
        reason: 'queued→running→succeeded 全程应带发起节点 id',
      );
    });

    // 画廊脏标记要按项目分，前提是 registry 的条目知道自己属于哪个项目。
    // projectId 与 GenerationTask 同源（都取自 config 节点行的 project_id，
    // 读路径 JOIN canvases 带出），不另查一次。
    test('JobState 事件全程携带 config 节点所在项目的 projectId', () async {
      final cfg = await seedConfigNode();
      await secure.store(SecureStorageKeys.providerApiKey(providerId), 'sk');

      await buildCtrl().submitFromConfigNode(cfg);
      await pumpEventQueue();

      expect(jobsRegistry.events, isNotEmpty);
      expect(
        jobsRegistry.events.every((e) => e.projectId == 'proj-1'),
        isTrue,
        reason: 'queued→running→succeeded 全程应带项目 id，'
            '否则画廊只能当全局脏标记用',
      );
    });

    // 不编一个假的出来：行里没有 project_id 就如实为 null，由下游
    // （galleryDirtyProvider）决定怎么兜——那里退回旧的全局语义。
    test('config 节点行没有 project_id → JobState.projectId 为 null', () async {
      final cfg = await seedConfigNode(projectId: null);
      await secure.store(SecureStorageKeys.providerApiKey(providerId), 'sk');

      await buildCtrl().submitFromConfigNode(cfg);
      await pumpEventQueue();

      expect(jobsRegistry.events, isNotEmpty);
      expect(
        jobsRegistry.events.every((e) => e.projectId == null),
        isTrue,
        reason: '拿不到就是拿不到，不许回填一个猜的项目 id',
      );
    });
  });

  // 原来预建 result 节点不给坐标 ⇒ 仓储默认 (0,0)：每个成片都落在世界原点叠成一摞，
  // 还正压在示例 config 卡上。现在排在 config 卡右侧一列，第 k 个往下错开 k 格，
  // 并与 config 同道（泳道内外两套坐标只在缩放 = 1 时重合，不同道一缩放就错开）。
  group('产物落点（成片不再全叠在世界原点）', () {
    const double column = 100.0 + 224 + 64; // config.x + 卡宽 + 列距

    Future<String> seedPlacedConfig({String? laneId}) async {
      final cfg = await seedConfigNode();
      nodes.rows[cfg]!
        ..['position_x'] = 100.0
        ..['position_y'] = 50.0
        ..['lane_id'] = laneId;
      await secure.store(SecureStorageKeys.providerApiKey(providerId), 'sk');
      return cfg;
    }

    /// [slot] 非空：产物停在 config（100, 50）右侧那一列的第 slot 格上（生成时预建的落点）。
    void seedResult(String id, {required String source, String canvas = 'cvx', int? slot}) {
      nodes.rows[id] = <String, Object?>{
        'id': id,
        'canvas_id': canvas,
        'type': 'image',
        'node_role': 'result',
        'source_node_id': source,
        'type_config': const <String, Object?>{},
        if (slot != null) 'position_x': column,
        if (slot != null) 'position_y': 50.0 + slot * (kNodeCardSize.height + kResultRowGap),
      };
    }

    test('名下还没有产物：落在 config 卡右侧、顶对齐，并与 config 同道', () async {
      final cfg = await seedPlacedConfig(laneId: 'lane-2');

      await buildCtrl().submitFromConfigNode(cfg);

      final created = nodes.creates.single;
      expect(created['position_x'], column);
      expect(
        created['position_x'],
        100.0 + kNodeCardSize.width + kResultColumnGap,
        reason: '与卡宽 / 列距常量同源',
      );
      expect(created['position_y'], 50.0);
      expect(created['lane_id'], 'lane-2', reason: '同道才同一套坐标，缩放时不和 config 错开');
    });

    test('config 不在泳道里 → 产物也不进泳道', () async {
      final cfg = await seedPlacedConfig();

      await buildCtrl().submitFromConfigNode(cfg);

      expect(nodes.creates.single['lane_id'], isNull);
    });

    test('前两格都有现存产物 → 新产物排第 3 格；别的 config / 别的画布的产物不算', () async {
      final cfg = await seedPlacedConfig();
      seedResult('r-a', source: cfg, slot: 0);
      seedResult('r-b', source: cfg, slot: 1);
      seedResult('r-other-config', source: 'cfg-other', slot: 2);
      seedResult('r-other-canvas', source: cfg, canvas: 'cvy', slot: 2);

      await buildCtrl().submitFromConfigNode(cfg);

      final created = nodes.creates.single;
      expect(created['position_x'], column, reason: '同一列');
      expect(
        created['position_y'],
        50.0 + 2 * (kNodeCardSize.height + kResultRowGap),
      );
    });

    test('删掉中间那一张后再生成：新产物补进空出来的格，不叠在最后一张上', () async {
      final cfg = await seedPlacedConfig();
      // 原来第 0、1、2 格各一张，第 0 格那张删了（软删的行不在 rows 里）。
      seedResult('r-1', source: cfg, slot: 1);
      seedResult('r-2', source: cfg, slot: 2);

      await buildCtrl().submitFromConfigNode(cfg);

      expect(nodes.creates.single['position_y'], 50.0,
          reason: '原来按现存数量取第 2 格，正好叠在 r-2 上');
    });

    test('连着生成两次：第二个产物排到第一个下面一格', () async {
      final cfg = await seedPlacedConfig();

      await buildCtrl().submitFromConfigNode(cfg);
      await buildCtrl().submitFromConfigNode(cfg);

      expect(nodes.creates, hasLength(2));
      expect(nodes.creates[0]['position_y'], 50.0);
      expect(
        nodes.creates[1]['position_y'],
        50.0 + kNodeCardSize.height + kResultRowGap,
      );
    });

    for (final (operation, sources) in const [
      ('findById', <String>[]),
      ('listIncoming', <String>[]),
      ('listByCanvas', ['img']),
      ('listByCanvas', ['img', 'other']),
    ]) {
      test('IN-2.8 $operation 失败时记录来源 $sources 并阻断生成', () async {
        final cfg = await seedPlacedConfig();
        nodes.findThrows = operation == 'findById';
        nodes.listThrows = operation == 'listByCanvas';
        edges.listThrows = operation == 'listIncoming';
        for (final source in sources) {
          seedDataEdge(sourceId: source, targetId: cfg);
        }

        await expectLater(buildCtrl().submitFromConfigNode(cfg), throwsA(isA<LocalIOError>()));

        expect(nodes.creates, isEmpty);
        expect(jobs.creates, isEmpty);
        expect(queue.lastTask, isNull);
        final extra = logger.byLevel(InkLogLevel.warn).single.extra!;
        expect(extra['source_node_ids'], isA<List<String>>());
        expect(extra, {
          'config_node_id': cfg,
          'source_node_ids': sources,
          'operation': operation,
          'reason': InkErrorCode.localIOError.wire,
        });
      });
    }
  });

  group('批量 slot 预建（M2 生产侧）', () {
    Future<String> seedBatchNode(int batchSize) async {
      const id = 'cfgb';
      nodes.rows[id] = {
        'id': id,
        'canvas_id': 'cvx',
        'project_id': 'proj-1',
        'type': 'image',
        'node_role': 'config',
        'type_config': <String, Object?>{
          'prompt': 'a cat',
          'provider_id': providerId,
          'batch_size': batchSize,
        },
      };
      return id;
    }

    test('batch_size=3 → 事务内预建 3 个 generating slot 占位行', () async {
      final cfg = await seedBatchNode(3);
      await secure.store(SecureStorageKeys.providerApiKey(providerId), 'sk');

      await buildCtrl().submitFromConfigNode(cfg);

      final resultNodeId = nodes.creates.first['id'];
      final jobId = jobs.creates.first['id'];
      final slots = batchResults.rows.values.toList()
        ..sort(
          (a, b) =>
              (a['slot_index'] as int).compareTo(b['slot_index'] as int),
        );
      expect(slots, hasLength(3));
      for (var i = 0; i < 3; i++) {
        expect(slots[i]['node_id'], resultNodeId);
        expect(slots[i]['job_id'], jobId);
        expect(slots[i]['slot_index'], i);
        expect(slots[i]['status'], 'generating');
      }
    });

    test('batch_size=1（缺省）→ 不建 slot 行', () async {
      final cfg = await seedConfigNode();
      await secure.store(SecureStorageKeys.providerApiKey(providerId), 'sk');

      await buildCtrl().submitFromConfigNode(cfg);

      expect(batchResults.rows, isEmpty);
    });

    test('JobState 事件全程携带 resultNodeId', () async {
      final cfg = await seedBatchNode(2);
      await secure.store(SecureStorageKeys.providerApiKey(providerId), 'sk');

      await buildCtrl().submitFromConfigNode(cfg);
      await pumpEventQueue();

      final resultNodeId = nodes.creates.first['id'];
      expect(jobsRegistry.events, isNotEmpty);
      expect(
        jobsRegistry.events.every((e) => e.resultNodeId == resultNodeId),
        isTrue,
        reason: 'queued→running→succeeded 全程应带 result 节点 id',
      );
    });

    test('video 节点 batch_size=2 → 强制 1，不建 slot 行', () async {
      nodes.rows['cfgv'] = {
        'id': 'cfgv',
        'canvas_id': 'cvx',
        'project_id': 'proj-1',
        'type': 'video',
        'node_role': 'config',
        'type_config': <String, Object?>{
          'prompt': 'a cat',
          'provider_id': providerId,
          'batch_size': 2,
        },
      };
      await secure.store(SecureStorageKeys.providerApiKey(providerId), 'sk');

      await buildCtrl().submitFromConfigNode('cfgv');

      expect(queue.lastTask!.batchSize, 1);
      expect(jobs.creates.first['batch_size'], 1);
      final params = jobs.creates.first['parameters']! as Map<String, Object?>;
      expect(params.containsKey('batch_size'), isFalse);
      expect(batchResults.rows, isEmpty);
    });
  });

  group('批量取消保留语义（已成功 slot 的结果节点不软删）', () {
    Future<String> seedBatchNode(int batchSize) async {
      const id = 'cfgk';
      nodes.rows[id] = {
        'id': id,
        'canvas_id': 'cvx',
        'project_id': 'proj-1',
        'type': 'image',
        'node_role': 'config',
        'type_config': <String, Object?>{
          'prompt': 'a cat',
          'provider_id': providerId,
          'batch_size': batchSize,
        },
      };
      return id;
    }

    test('部分成功后取消 → 结果节点保留 + success slot 在 + 末态 JobCancelled', () async {
      final cfg = await seedBatchNode(3);
      await secure.store(SecureStorageKeys.providerApiKey(providerId), 'sk');
      final done = Completer<JobStatus>();
      queue.manualDone = done;

      await buildCtrl().submitFromConfigNode(cfg);
      final resultNodeId = nodes.creates.first['id'] as String;

      // 终态到达前一张已成功落 slot。
      final slot0 = await batchResults.findBySlot(resultNodeId, 0);
      await batchResults.update(slot0!['id'] as String, {'status': 'success'});

      done.complete(
        const JobStatus.failure(error: CancelledError.byUser()),
      );
      await pumpEventQueue();

      expect(jobsRegistry.events.last, isA<JobCancelled>());
      expect(
        nodes.softDeleted,
        isNot(contains(resultNodeId)),
        reason: '有 success slot：结果节点必须保留',
      );
      final kept = await batchResults.findBySlot(resultNodeId, 0);
      expect(kept!['status'], 'success');
    });

    test('0 成功取消 → 结果节点照旧软删', () async {
      final cfg = await seedBatchNode(3);
      await secure.store(SecureStorageKeys.providerApiKey(providerId), 'sk');
      final done = Completer<JobStatus>();
      queue.manualDone = done;

      await buildCtrl().submitFromConfigNode(cfg);
      final resultNodeId = nodes.creates.first['id'] as String;

      done.complete(
        const JobStatus.failure(error: CancelledError.byUser()),
      );
      await pumpEventQueue();

      expect(jobsRegistry.events.last, isA<JobCancelled>());
      expect(nodes.softDeleted, contains(resultNodeId));
    });
  });

  group('data edge → refImagePaths', () {
    test(
      '多条 reference data edge 聚合为 refImagePaths + mode=imageToImage',
      () async {
        final cfg = await seedConfigNode();
        await secure.store(SecureStorageKeys.providerApiKey(providerId), 'sk');
        seedRefImageNode(id: 'img1', imageUrl: 'images/a.png');
        seedRefImageNode(id: 'img2', imageUrl: 'images/b.png');
        seedDataEdge(sourceId: 'img1', targetId: cfg);
        seedDataEdge(sourceId: 'img2', targetId: cfg);

        await buildCtrl().submitFromConfigNode(cfg);
        final task = queue.lastTask!;
        expect(task.mode, GenerationMode.imageToImage);
        expect(task.refImagePaths, hasLength(2));
        expect(task.refImagePaths.first, contains('/proj-1/cvx/images/'));
      },
    );

    test('first_frame / last_frame role 分流到独立字段', () async {
      // 帧能力校验（B2）：分流断言需要 provider 声明首/尾帧能力位。
      registry = CachingProviderRegistry({
        providerId: () => FakeProvider(
          capabilities: fakeImageCapabilities(
            id: providerId,
            modes: const <GenerationMode>[
              GenerationMode.textToImage,
              GenerationMode.imageToImage,
            ],
            maxRefImages: 4,
            supportsFirstFrame: true,
            supportsLastFrame: true,
          ),
        ),
      });
      final cfg = await seedConfigNode();
      await secure.store(SecureStorageKeys.providerApiKey(providerId), 'sk');
      seedRefImageNode(id: 'ff', imageUrl: 'images/first.png');
      seedRefImageNode(id: 'lf', imageUrl: 'images/last.png');
      seedRefImageNode(id: 'r1', imageUrl: 'images/ref.png');
      seedDataEdge(sourceId: 'ff', targetId: cfg, role: 'first_frame');
      seedDataEdge(sourceId: 'lf', targetId: cfg, role: 'last_frame');
      seedDataEdge(sourceId: 'r1', targetId: cfg);

      await buildCtrl().submitFromConfigNode(cfg);
      final task = queue.lastTask!;
      expect(task.firstFramePath, contains('images/first.png'));
      expect(task.lastFramePath, contains('images/last.png'));
      expect(task.refImagePaths, hasLength(1));
      expect(task.refImagePaths.first, contains('images/ref.png'));
    });

    for (final source in ['config', 'missing', 'empty', 'video', 'unsafe', 'noProject']) {
      test('IN-2.4 参考图不可用时整批不提交（$source）', () async {
        final cfg = await seedConfigNode(projectId: source == 'noProject' ? null : 'proj-1');
        (nodes.rows[cfg]!['type_config']! as Map<String, Object?>)['batch_size'] = 3;
        await secure.store(SecureStorageKeys.providerApiKey(providerId), 'sk');
        if (source != 'noProject') {
          seedRefImageNode(id: 'ok', imageUrl: 'images/ok.png');
          seedDataEdge(sourceId: 'ok', targetId: cfg);
        }
        if (source != 'missing') {
          nodes.rows[source] = {
            'id': source,
            'canvas_id': 'cvx',
            'type': source == 'video' ? 'video' : 'image',
            'node_role': source == 'config' ? 'config' : 'result',
            'type_config': <String, Object?>{
              if (source == 'video') 'video_url': 'videos/v.mp4',
              if (source == 'unsafe') 'image_url': '../escape.png',
              if (source == 'noProject') 'image_url': 'images/a.png',
            },
          };
        }
        seedDataEdge(sourceId: source, targetId: cfg);

        await expectLater(
          buildCtrl().submitFromConfigNode(cfg),
          throwsA(isA<InkError>().having((e) => e.code, 'code', InkErrorCode.unresolvedInput)),
        );
        expect(nodes.creates, isEmpty);
        expect(jobs.creates, isEmpty);
        expect(batchResults.rows, isEmpty);
        expect(queue.lastTask, isNull);
      });
    }

    test('不支持参考图时忽略缺失的源，仍合并文本', () async {
      useCapableProvider(maxRefImages: 0);
      final cfg = await seedConfigNode();
      await secure.store(SecureStorageKeys.providerApiKey(providerId), 'sk');
      nodes.rows['txt'] = {
        'id': 'txt',
        'canvas_id': 'cvx',
        'type': 'text',
        'node_role': 'config',
        'label': 'fog',
      };
      seedDataEdge(sourceId: 'missing', targetId: cfg);
      seedDataEdge(sourceId: 'txt', targetId: cfg);

      await buildCtrl().submitFromConfigNode(cfg);

      expect(queue.lastTask!.mode, GenerationMode.textToImage);
      expect(queue.lastTask!.prompt, 'fog, a cat');
      expect(queue.lastTask!.refImagePaths, isEmpty);
      expect(nodes.lookups, isNot(contains('txt')));
    });

    test('narrative / generation_source edge 不参与 refImages', () async {
      final cfg = await seedConfigNode();
      await secure.store(SecureStorageKeys.providerApiKey(providerId), 'sk');
      seedRefImageNode(id: 'img1', imageUrl: 'images/a.png');
      // narrative 不该被消费
      edges.rows.add({
        'id': 'e1',
        'canvas_id': 'cvx',
        'source_node_id': 'img1',
        'target_node_id': cfg,
        'edge_type': 'narrative',
        'role': 'reference',
      });

      await buildCtrl().submitFromConfigNode(cfg);
      expect(queue.lastTask!.refImagePaths, isEmpty);
      expect(queue.lastTask!.mode, GenerationMode.textToImage);
    });
  });

  // 每次生成把这次用到的输入写进 result 节点 type_config.gen_inputs——过期标记 / 下游连线跟随的
  // 数据底座。断言一律读 nodes.creates.first['type_config']：快照必须在建 result 行那一刻
  // 就带上（与 job 行同一个事务）；fake 的 patchTypeConfig 是空操作，事后补写测得出来。
  group('gen_inputs 快照', () {
    Map<String, Object?> snapshotOfFirstResult() {
      final Map<String, Object?> tc = nodes.creates.first['type_config']! as Map<String, Object?>;
      return tc['gen_inputs']! as Map<String, Object?>;
    }

    test('result 节点 type_config 带 gen_inputs：提示词 / provider / 分辨率 / 画幅 / 底稿风格 / 泳道风格', () async {
      final cfg = await seedConfigNode();
      nodes.rows[cfg]!['lane_id'] = 'lane-1';
      canvasRepo.prefix = 'cinematic';
      canvasRepo.suffix = '8k';
      laneRepo.stylePrompts['lane-1'] = 'warm light';
      await secure.store(SecureStorageKeys.providerApiKey(providerId), 'sk');

      await buildCtrl().submitFromConfigNode(cfg);

      final Map<String, Object?> tc = nodes.creates.first['type_config']! as Map<String, Object?>;
      expect(tc.keys, <String>['gen_inputs'], reason: '新建的 result 只带快照一个键，产物 url 由 persister 之后合并写');
      final Map<String, Object?> gi = snapshotOfFirstResult();
      expect(gi['prompt'], 'a cat');
      expect(gi['provider_id'], providerId);
      expect(gi['resolution'], 'p1080');
      expect(gi['aspect_ratio'], 'r1x1');
      expect(gi['base_style_prefix'], 'cinematic');
      expect(gi['base_style_suffix'], '8k');
      expect(gi['lane_style'], 'warm light');
      expect(gi.containsKey('seed'), isFalse, reason: '节点没设种子 = 随机，不写');
      expect(gi.containsKey('ignore_lane_style'), isFalse);
      expect(gi['character_ids'], isEmpty);
      expect(gi['sources'], isEmpty);
      // 风格读一次、两处同源：发出去的提示词用的就是快照里记的这几段。
      final String full = jobs.creates.first['full_prompt']! as String;
      expect(full, startsWith('cinematic'));
      expect(full, contains('warm light'));
      expect(full, endsWith('8k'));
    });

    test('ignore_lane_style：快照 lane_style 为空串并带标记', () async {
      final cfg = await seedConfigNode();
      nodes.rows[cfg]!['lane_id'] = 'lane-1';
      (nodes.rows[cfg]!['type_config']! as Map<String, Object?>)['ignore_lane_style'] = true;
      laneRepo.stylePrompts['lane-1'] = 'warm light';
      await secure.store(SecureStorageKeys.providerApiKey(providerId), 'sk');

      await buildCtrl().submitFromConfigNode(cfg);

      final Map<String, Object?> gi = snapshotOfFirstResult();
      expect(gi['lane_style'], '');
      expect(gi['ignore_lane_style'], isTrue);
      expect(jobs.creates.first['full_prompt'], isNot(contains('warm light')));
    });

    test('seedOverride 记进快照并带 seed_override: true，节点 seed 不变；没有 override 时不写 seed_override', () async {
      useCapableProvider();
      final cfg = await seedConfigNodeWithCharacters(characterIds: const <String>[]);
      (nodes.rows[cfg]!['type_config']! as Map<String, Object?>)['seed'] = 111;
      await secure.store(SecureStorageKeys.providerApiKey(providerId), 'sk');

      await buildCtrl().submitFromConfigNode(cfg, seedOverride: 42);

      final Map<String, Object?> overridden = snapshotOfFirstResult();
      expect(overridden['seed'], 42, reason: '记的是这次实际用的种子，不是节点上的');
      expect(overridden['seed_override'], isTrue);
      expect((nodes.rows[cfg]!['type_config']! as Map<String, Object?>)['seed'], 111);

      await buildCtrl().submitFromConfigNode(cfg);

      final Map<String, Object?> plain = (nodes.creates[1]['type_config']! as Map<String, Object?>)['gen_inputs']!
          as Map<String, Object?>;
      expect(plain['seed'], 111);
      expect(plain.containsKey('seed_override'), isFalse, reason: '种子来自节点设置时不写标记');
    });

    test('配置参考图占用配额，超限图不进快照，文本按连线时间合并', () async {
      useCapableProvider(maxRefImages: 1);
      final cfg = await seedConfigNode();
      await secure.store(SecureStorageKeys.providerApiKey(providerId), 'sk');
      nodes.rows['A'] = {
        'id': 'A',
        'canvas_id': 'cvx',
        'type': 'image',
        'node_role': 'config',
      };
      seedRefImageNode(id: 'take', imageUrl: 'images/take.png');
      nodes.rows['take']!['source_node_id'] = 'A';
      seedRefImageNode(id: 'extra', imageUrl: 'images/extra.png');
      seedDataEdge(sourceId: 'A', targetId: cfg);
      seedDataEdge(sourceId: 'extra', targetId: cfg);
      for (final day in [2, 1]) {
        final id = 'txt$day';
        nodes.rows[id] = {
          'id': id,
          'canvas_id': 'cvx',
          'type': 'text',
          'node_role': 'config',
          'type_config': {'text': '  day $day  '},
        };
        seedDataEdge(sourceId: id, targetId: cfg);
        edges.rows.last['created_at'] = DateTime.utc(2026, 1, day);
      }

      await buildCtrl().submitFromConfigNode(cfg);

      final task = queue.lastTask!;
      expect(task.mode, GenerationMode.imageToImage);
      expect(task.refImagePaths.first, endsWith('images/take.png'));
      expect(task.prompt, 'day 1, day 2, a cat');
      expect(logger.byLevel(InkLogLevel.warn).single.extra, containsPair('requested', 2));
      expect(snapshotOfFirstResult()['sources'], [
        {
          'role': 'reference',
          'source_node_id': 'A',
          'resolved_result_id': 'take',
          'resolved_path': 'canvases/cvx/images/take.png',
        },
        {'node_id': 'txt2', 'role': 'reference', 'text': 'day 2'},
        {'node_id': 'txt1', 'role': 'reference', 'text': 'day 1'},
      ]);
    });

    test('IN-3.1 自引用和孤立产物钉住自身，文本回落到标签，未使用的口不进快照', () async {
      useCapableProvider();
      final cfg = await seedConfigNodeWithCharacters(characterIds: const <String>[]);
      seedRefImageNode(id: 'img1', imageUrl: 'images/a.png');
      nodes.rows['img1']!['source_node_id'] = cfg;
      seedRefImageNode(id: 'img2', imageUrl: 'images/b.png');
      nodes.rows['img2']!['source_node_id'] = 'deleted';
      // 正文为空时取标签。
      nodes.rows['txt1'] = <String, Object?>{
        'id': 'txt1',
        'canvas_id': 'cvx',
        'project_id': 'proj-1',
        'type': 'text',
        'node_role': 'config',
        'label': 'with fog',
        'type_config': <String, Object?>{'text': '  '},
      };
      seedDataEdge(sourceId: 'img1', targetId: cfg);
      seedDataEdge(sourceId: 'txt1', targetId: cfg);
      seedDataEdge(sourceId: 'img2', targetId: cfg);
      seedDataEdge(sourceId: 'ghost', targetId: cfg, role: 'last_frame');
      // narrative 边不是输入，不进 sources。
      edges.rows.add(<String, Object?>{
        'id': 'e_narr',
        'canvas_id': 'cvx',
        'source_node_id': 'img1',
        'target_node_id': cfg,
        'edge_type': 'narrative',
        'role': 'reference',
      });
      await secure.store(SecureStorageKeys.providerApiKey(providerId), 'sk');

      await buildCtrl().submitFromConfigNode(cfg);

      expect(queue.lastTask!.refImagePaths, [
        '/fake/proj-1/cvx/images/a.png',
        '/fake/proj-1/cvx/images/b.png',
      ]);
      expect(queue.lastTask!.prompt, 'with fog, a cat');
      expect(snapshotOfFirstResult()['sources'], <Map<String, Object?>>[
        {
          'source_node_id': 'img1',
          'role': 'reference',
          'resolved_result_id': 'img1',
          'resolved_path': 'canvases/cvx/images/a.png',
        },
        {'node_id': 'txt1', 'role': 'reference', 'text': 'with fog'},
        {
          'source_node_id': 'img2',
          'role': 'reference',
          'resolved_result_id': 'img2',
          'resolved_path': 'canvases/cvx/images/b.png',
        },
      ]);
      expect(nodes.canvasReads, 1);
      expect(edges.incomingReads, 1);
      expect(nodes.lookups, isNot(contains(anyOf('img1', 'img2', 'txt1', 'ghost'))));
    });

    test('挂载角色 character_ids 原序进快照', () async {
      useCapableProvider();
      characters = FakeCharacterRepo(<String, Map<String, Object?>>{
        'char-1': <String, Object?>{
          'id': 'char-1',
          'project_id': 'proj-1',
          'name': 'Hero',
          'reference_image_paths': <String>['characters/a-0.png'],
        },
        'char-2': <String, Object?>{
          'id': 'char-2',
          'project_id': 'proj-1',
          'name': 'Boy',
          'reference_image_paths': <String>['characters/b-0.png'],
        },
      });
      final cfg = await seedConfigNodeWithCharacters(characterIds: <String>['char-2', 'char-1']);
      await secure.store(SecureStorageKeys.providerApiKey(providerId), 'sk');

      await buildCtrl().submitFromConfigNode(cfg);

      expect(snapshotOfFirstResult()['character_ids'], <String>['char-2', 'char-1']);
    });

    test('批量：result 容器带一份快照，不记 batch_size', () async {
      final cfg = await seedConfigNode();
      (nodes.rows[cfg]!['type_config']! as Map<String, Object?>)['batch_size'] = 3;
      await secure.store(SecureStorageKeys.providerApiKey(providerId), 'sk');

      await buildCtrl().submitFromConfigNode(cfg);

      expect(nodes.creates, hasLength(1), reason: 'slot 是 batch_results 行，不是节点');
      expect(snapshotOfFirstResult().containsKey('batch_size'), isFalse);
    });
  });
}

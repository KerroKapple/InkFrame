// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appTitle => 'InkFrame';

  @override
  String get commonCancel => '取消';

  @override
  String get errorInvalidKey => 'API Key 无效，请到「设置 → API Keys」更新。';

  @override
  String get errorInsufficientBalance => '服务商账户余额不足。';

  @override
  String get errorContentPolicy => '提示词未通过服务商内容审核，请调整提示词后重试。';

  @override
  String get errorInvalidParameter => '服务商拒绝了部分生成设置，请调整分辨率、宽高比或时长后重试。';

  @override
  String get errorUnresolvedInput => '请先在上游节点生成图片，或移除这条连线。';

  @override
  String get errorUnresolvedInputVideo => '上游是视频，这里要接图片：换成图片，或移除这条连线。';

  @override
  String get errorUnresolvedInputDeleted => '来源已删除：移除这条连线，或撤销删除找回原来的卡。';

  @override
  String get errorNetworkTimeout => '网络超时，请稍后重试。';

  @override
  String get errorNetworkOffline => '无法连接到服务商，请检查网络后重试。';

  @override
  String get errorProviderServer => '服务商服务暂不可用，请稍后重试。';

  @override
  String get errorProviderBusy => '服务商繁忙，请稍后重试。';

  @override
  String get errorProviderInvalidResponse => '服务商返回了无效或空的结果。';

  @override
  String get errorPollTimeout => '生成任务超时未完成。';

  @override
  String get errorModelRefusal => 'Claude 拒绝了这次请求。换个说法再试。';

  @override
  String get errorOutputTruncated => 'Claude 的回复超出输出上限被截断了。把任务拆小一点再试。';

  @override
  String get errorDownloadFailed => '生成结果下载失败，请检查网络后重试。';

  @override
  String get errorRemoteResultPending => '这次没能取回生成结果。下次启动应用时会再试一次。';

  @override
  String get errorLocalIO => '本地磁盘 I/O 错误，请检查空间与权限。';

  @override
  String get errorCancelled => '已取消。';

  @override
  String get errorCancelledOnExit => '应用退出，已取消任务。';

  @override
  String get errorUnknown => '未知错误。';

  @override
  String get canvasNodeDefaultLabel => '新节点';

  @override
  String get canvasNodeImageType => '图片';

  @override
  String get canvasNodeTextType => '文本';

  @override
  String get canvasNodeVideoType => '视频';

  @override
  String get canvasNodeShotType => '镜头';

  @override
  String get canvasLoadFailed => '加载画布失败';

  @override
  String get canvasSampleProjectName => '示例项目';

  @override
  String get canvasSampleCanvasName => '画布 1';

  @override
  String get canvasSampleLaneLabel => '水墨风格';

  @override
  String get canvasSampleNodeLabel => '第一个镜头';

  @override
  String get canvasSampleNodePrompt => '拂晓的雾江上一叶孤舟，远山隐入雾霭';

  @override
  String get canvasSampleSecondNodeLabel => '第二个镜头';

  @override
  String get canvasSampleSecondNodePrompt => '戴斗笠的旅人立于崖边小径，俯瞰云海间蜿蜒的江流';

  @override
  String get inspectorTitle => '配置';

  @override
  String get inspectorPromptLabel => '提示词';

  @override
  String get inspectorPromptHint => '描述你想生成的画面…';

  @override
  String get inspectorProviderLabel => '服务商';

  @override
  String get inspectorResolutionLabel => '分辨率';

  @override
  String get inspectorAspectRatioLabel => '宽高比';

  @override
  String get inspectorSeedLabel => '种子';

  @override
  String get inspectorTextContentLabel => '正文';

  @override
  String get inspectorTextContentHint => '写下正文——连到的节点生成时会把它并进提示词…';

  @override
  String get inspectorResultDimensionsLabel => '尺寸';

  @override
  String get inspectorResultLocateSource => '定位来源节点';

  @override
  String get inspectorResultPlay => '播放';

  @override
  String inspectorResultFrom(String name) {
    return '来自 $name';
  }

  @override
  String inspectorResultDeleted(String source) {
    return '$source（已删除）';
  }

  @override
  String inspectorResultImageChanged(String source) {
    return '$source（图片已更换）';
  }

  @override
  String get inspectorSeedHint => '随机';

  @override
  String get inspectorNegativePromptLabel => '负向提示词';

  @override
  String get inspectorNegativePromptHint => '要避免的内容';

  @override
  String get inspectorBatchLabel => '数量';

  @override
  String get inspectorGenerate => '生成';

  @override
  String get inspectorGenerateDisabledEmptyPrompt => '请先填写提示词';

  @override
  String get inspectorGenerateDisabledNoKey => '请在设置中配置 API Key';

  @override
  String get inspectorStatusSubmitting => '提交中…';

  @override
  String get inspectorStatusRunning => '生成中…';

  @override
  String inspectorStatusRunningWithProgress(int percent) {
    return '生成中… $percent%';
  }

  @override
  String get inspectorStatusErrorTitle => '生成失败';

  @override
  String get inspectorRetry => '重试';

  @override
  String get inspectorAutoSaveRetrying => '保存失败，正在重试…';

  @override
  String inspectorAutoSaveFailed(String reason) {
    return '更改未保存：$reason';
  }

  @override
  String get settingsTitle => '设置';

  @override
  String get settingsApiKeysSection => 'API 密钥';

  @override
  String get settingsApiKeysHint =>
      'Key 存入 macOS 钥匙串 / Windows 凭据管理器，不进数据库、不随项目导出。';

  @override
  String get settingsApiKeyPlaceholder => 'sk-...';

  @override
  String get settingsApiKeySave => '保存';

  @override
  String get settingsApiKeyClear => '清除';

  @override
  String get settingsApiKeySet => '已配置';

  @override
  String get settingsApiKeyNotSet => '未配置';

  @override
  String get settingsApiKeySaved => '已保存';

  @override
  String get settingsApiKeySavedUnverified =>
      '已保存。暂时无法验证 Key（网络或服务暂不可用），首次生成时会实际校验。';

  @override
  String get settingsApiKeyRejectedInvalid => '服务商判定该 Key 无效，未保存。';

  @override
  String get settingsApiKeyRejectedQuota =>
      '该 Key 本身能通过鉴权，但账户余额不足，未保存。请去充值——换一把 Key 不解决问题。';

  @override
  String get settingsApiKeyRejectedPolicy => '服务商以内容策略为由拦下了这次校验，该 Key 未保存。';

  @override
  String get settingsApiKeyCleared => '已清除';

  @override
  String get settingsCustomProvidersSection => '自定义服务商';

  @override
  String get settingsCustomProvidersHint =>
      'OpenAI 兼容端点，存于 custom_providers.json；API Key 仍在安全存储。更改重启后生效。';

  @override
  String get settingsCustomProvidersEmpty => '暂无自定义服务商';

  @override
  String get settingsCustomProvidersAdd => '添加自定义 Provider';

  @override
  String get settingsCustomProvidersRestartNotice => '更改已保存——重启 InkFrame 后生效';

  @override
  String get settingsCustomProviderAddTitle => '添加自定义服务商';

  @override
  String get settingsCustomProviderEditTitle => '编辑自定义服务商';

  @override
  String get settingsCustomProviderFieldId => 'ID';

  @override
  String get settingsCustomProviderFieldDisplayName => '显示名';

  @override
  String get settingsCustomProviderFieldTemplate => '协议模板';

  @override
  String get settingsCustomProviderFieldBaseUrl => 'Base URL';

  @override
  String get settingsCustomProviderFieldModelId => '模型 ID';

  @override
  String get settingsCustomProviderSave => '保存';

  @override
  String get settingsCustomProviderErrorRequired => '必填';

  @override
  String get settingsCustomProviderErrorInvalidId => '仅限字母、数字、- 与 _，且以字母或数字开头';

  @override
  String get settingsCustomProviderErrorDuplicateId => '该 ID 已被占用';

  @override
  String get settingsCustomProviderErrorReservedId => '与内置服务商冲突';

  @override
  String get settingsCustomProviderErrorInvalidBaseUrl =>
      '须为绝对 http(s) 地址，不含 query、fragment 或账号信息';

  @override
  String get settingsCustomProviderDeleteTitle => '删除服务商？';

  @override
  String settingsCustomProviderDeleteBody(String name) {
    return '「$name」将从配置文件移除；安全存储中的 API Key 不会删除。';
  }

  @override
  String get settingsCustomProviderDeleteConfirm => '删除';

  @override
  String get settingsCustomProviderSaveFailed =>
      '保存失败。若 custom_providers.json 已损坏，请修复或删除后重试。';

  @override
  String get settingsCustomProviderLoadFailed =>
      '读取 custom_providers.json 失败。若文件已损坏，请修复或删除后重试。';

  @override
  String get settingsThemeSection => '主题';

  @override
  String get settingsCanvasSection => '画布外观';

  @override
  String get settingsCanvasEdgeColor => '连线颜色';

  @override
  String get settingsCanvasCardColor => '卡片颜色';

  @override
  String get settingsCanvasColorDefault => '主题默认';

  @override
  String get settingsThemeDark => '深色';

  @override
  String get settingsThemeLight => '浅色';

  @override
  String get settingsThemeHighContrast => '高对比度';

  @override
  String get settingsThemeTextScale => '字号缩放';

  @override
  String get settingsLanguageSection => '语言';

  @override
  String get settingsLanguageEn => 'English';

  @override
  String get settingsLanguageZh => '中文';

  @override
  String get settingsStorageSection => '存储';

  @override
  String get settingsStorageReadOnlyHint => '本版本数据库目录固定，暂不支持迁移。';

  @override
  String get settingsStorageDatabasePathLabel => '数据库目录';

  @override
  String get settingsStorageCopyPath => '复制路径';

  @override
  String get settingsStoragePathCopied => '路径已复制到剪贴板';

  @override
  String get settingsBackupSection => '备份与还原';

  @override
  String get settingsBackupHint => '本地数据库每日自动冷备，保留 7 份。还原只替换数据库——磁盘上的媒体文件不回滚。';

  @override
  String get settingsBackupNow => '立即备份';

  @override
  String get settingsBackupDone => '已创建备份';

  @override
  String get settingsBackupNoBinaries => '未找到内置 PostgreSQL 工具——请重新安装 InkFrame';

  @override
  String get settingsBackupFailed => '备份失败——详情见日志目录';

  @override
  String get settingsBackupTimedOut => '备份耗时过长，已中止——可能是数据库很大或磁盘较慢，立刻重试多半还会超时';

  @override
  String get settingsBackupsEmpty => '暂无备份';

  @override
  String settingsBackupMetaLine(String size, DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat(
      'yyyy-MM-dd HH:mm',
      localeName,
    );
    final String dateString = dateDateFormat.format(date);

    return '$size · $dateString';
  }

  @override
  String get settingsBackupKindDaily => '每日';

  @override
  String get settingsBackupKindManual => '手动';

  @override
  String get settingsBackupKindPreRestore => '还原前';

  @override
  String get settingsRestore => '还原';

  @override
  String get restoreConfirmTitle => '从备份还原？';

  @override
  String restoreConfirmBody(String file, DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat(
      'yyyy-MM-dd HH:mm',
      localeName,
    );
    final String dateString = dateDateFormat.format(date);

    return '用「$file」（$dateString）替换当前数据？还原前会尽量先备份一次；进行中的生成任务会被取消，完成后将回到工作室。磁盘上的媒体文件不回滚。';
  }

  @override
  String get restoreDone => '还原完成';

  @override
  String get restoreFailed => '还原失败——你的数据未被改动';

  @override
  String get restoreFailedTimedOut =>
      '还原耗时过长，已中止——你的数据未被改动。可能是备份很大或磁盘较慢，立刻重试多半还会超时';

  @override
  String get restoreFailedCorrupt => '备份文件校验未通过';

  @override
  String get restoreFailedVersionNewer => '该备份来自更高版本的 InkFrame';

  @override
  String get restoreAbortedPreBackup => '安全备份失败——已取消还原';

  @override
  String get restoreInProgress => '正在还原…';

  @override
  String get startupErrorRestoreLatest => '从最近备份还原';

  @override
  String get startupErrorDbAuthFailed =>
      '无法登录本地数据库：本机保存的数据库口令对不上。通常是系统凭据被清除，或这个数据目录来自另一台电脑。你的数据仍在磁盘上。';

  @override
  String get startupErrorDbNewerThanApp =>
      '这个数据库由更新版本的 InkFrame 创建，当前版本打不开。为保护你的数据，旧版本不会改动新版本的数据库。请安装最新版本的 InkFrame。';

  @override
  String get startupErrorDbMigrationFailed =>
      '数据库结构升级失败。失败的那一步已回滚，你的数据完好。请把日志目录里的日志发给开发者。';

  @override
  String get settingsDiagnosticsSection => '诊断';

  @override
  String get settingsDiagnosticsHint => '日志与配置用于问题反馈——不含任何 API Key。';

  @override
  String get settingsOpenLogDir => '打开日志目录';

  @override
  String get settingsExportDiagnostics => '导出诊断包…';

  @override
  String get settingsDiagnosticsExported => '诊断包已导出';

  @override
  String get settingsDiagnosticsExportFailed => '导出失败——详情见日志目录';

  @override
  String get settingsAboutSection => '关于';

  @override
  String get settingsAboutAppNameLabel => '应用';

  @override
  String get settingsAboutVersionLabel => '版本';

  @override
  String get settingsAboutSecureStorageLabel => '安全存储';

  @override
  String get settingsAboutSecureStorageProbing => '检测中…';

  @override
  String settingsAboutSecureStorageAvailable(String backend) {
    return '可用（$backend）';
  }

  @override
  String settingsAboutSecureStorageUnavailable(String reason) {
    return '不可用：$reason';
  }

  @override
  String get settingsAboutFfmpegLabel => '视频导出（ffmpeg）';

  @override
  String get settingsAboutFfmpegProbing => '检测中…';

  @override
  String settingsAboutFfmpegAvailable(String path) {
    return '可用（$path）';
  }

  @override
  String get settingsAboutFfmpegAvailableOnPath => '可用（在 PATH 上找到）';

  @override
  String get settingsAboutFfmpegMissingWindows =>
      '未检测到——视频导出不可用。可通过 winget 安装（winget install ffmpeg），或用 INKFRAME_FFMPEG 环境变量指定路径';

  @override
  String get settingsAboutFfmpegMissingMac =>
      '未检测到——视频导出不可用。可通过 Homebrew 安装（brew install ffmpeg），或用 INKFRAME_FFMPEG 环境变量指定路径';

  @override
  String get settingsAboutLicensesButton => '开源许可';

  @override
  String get settingsAboutLegalese =>
      'InkFrame 以 MIT 许可发布。随附组件各自遵循其原许可：libmpv 与 FFmpeg（LGPL-2.1）、PostgreSQL（PostgreSQL License），以及 JetBrains Mono 字体（SIL OFL 1.1）。';

  @override
  String get settingsAboutUpdateCheckButton => '检查更新';

  @override
  String get settingsAboutUpdateChecking => '正在检查更新…';

  @override
  String get settingsAboutUpdateUpToDate => '已是最新版本';

  @override
  String settingsAboutUpdateAvailable(String version) {
    return '发现新版本 $version';
  }

  @override
  String get settingsAboutUpdateViewRelease => '查看发布页';

  @override
  String get settingsAboutUpdateCheckFailed => '检查更新失败';

  @override
  String get settingsAboutUpdateOpenFailed => '无法打开发布页';

  @override
  String get settingsAboutUpdateAutoCheckLabel => '启动时自动检查更新';

  @override
  String get shellKeepLastCanvasTitle => '启动时打开上次的画布';

  @override
  String get shellKeepLastCanvasSubtitle =>
      '启动 InkFrame 时自动打开上次编辑的画布。关闭只是这次不回去，记录仍然保留——重新打开即可回到同一张画布。';

  @override
  String get generationMissingKey => 'API Key 未配置';

  @override
  String generationInvalidConfig(String reason) {
    return '配置无效：$reason';
  }

  @override
  String get generationProviderNotRegistered => '服务商未注册';

  @override
  String get resultNodePending => '等待生成';

  @override
  String get nodeStatusReady => '已就绪';

  @override
  String get nodeStatusDraft => '待填写';

  @override
  String get nodeStatusDone => '完成';

  @override
  String get nodeStatusPending => '等待中';

  @override
  String get resultNodeImageMissing => '图片文件缺失';

  @override
  String get linkModeStart => '连线';

  @override
  String get linkModeHint => '点击目标节点建立连线，点空白取消';

  @override
  String get linkCreated => '连线已创建';

  @override
  String get linkAlreadyExists => '连线已存在';

  @override
  String get linkSelfNotAllowed => '不能连到自己';

  @override
  String get linkCreateFailed => '连线创建失败';

  @override
  String get nodeDelete => '删除节点';

  @override
  String get nodeDeleted => '节点已删除';

  @override
  String nodesDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已删除 $count 个节点',
    );
    return '$_temp0';
  }

  @override
  String get nodeDeleteFailed => '节点删除失败';

  @override
  String get edgeDeleteFailed => '连线删除失败';

  @override
  String get nodeMoveFailed => '节点移动失败';

  @override
  String canvasNodeJoinedLane(String lane) {
    return '已移入泳道「$lane」';
  }

  @override
  String canvasNodeLeftLane(String lane) {
    return '已移出泳道「$lane」';
  }

  @override
  String get edgeDeleted => '连线已删除';

  @override
  String get undoFailed => '撤销失败';

  @override
  String get inspectorInputsLabel => '输入';

  @override
  String get inspectorInputsEmpty => '无输入连线';

  @override
  String get inspectorInputNoImage => '上游还没有成片';

  @override
  String get inspectorInputVideo => '上游是视频';

  @override
  String get inspectorInputDeleted => '来源已删除';

  @override
  String get inspectorInputUnused => '此模型不使用';

  @override
  String get inspectorRoleReference => '参考图';

  @override
  String get inspectorRoleFirstFrame => '首帧';

  @override
  String get inspectorRoleLastFrame => '尾帧';

  @override
  String get canvasEdgeLabelReference => '参考';

  @override
  String get inspectorRemoveInput => '移除输入';

  @override
  String inspectorInputsLabelCounted(int count, int max) {
    return '输入（$count/$max）';
  }

  @override
  String inspectorInputsOverLimit(int max) {
    return '超出服务商上限（$max），多余参考图将被忽略';
  }

  @override
  String get inspectorPresetsSaveFailed => '预设保存失败';

  @override
  String get inspectorCharactersImportFailed => '角色导入失败';

  @override
  String get inspectorCharactersLabel => '角色';

  @override
  String get inspectorCharactersEmpty => '还没有角色';

  @override
  String get inspectorCharactersUnsupported => '当前模型不使用参考图，角色不会生效';

  @override
  String inspectorCharactersOverLimit(int requested, int max, String names) {
    return '参考图超出上限（$requested/$max），以下角色不会被完整使用：$names';
  }

  @override
  String get inspectorCharactersSaveFromReference => '把参考图存为角色';

  @override
  String inspectorCharactersSaveFromReferenceHint(String source) {
    return '把「$source」的图存成新角色';
  }

  @override
  String get inspectorCharactersSaveFromReferenceDisabled => '先把一个图片节点连到本节点';

  @override
  String get inspectorCharactersImportFile => '从文件导入图片';

  @override
  String get inspectorCharactersDialogTitle => '新建角色';

  @override
  String get inspectorCharactersNameHint => '角色名称';

  @override
  String get inspectorCharactersSave => '保存';

  @override
  String get inspectorPresetsLabel => '提示词预设';

  @override
  String get inspectorPresetsEmpty => '还没有预设';

  @override
  String get inspectorPresetsSaveCurrent => '存为预设';

  @override
  String get inspectorPresetsDialogTitle => '新建预设';

  @override
  String get inspectorPresetsNameHint => '预设名称';

  @override
  String get batchResultsLabel => '批量结果';

  @override
  String get inspectorShotNotesLabel => '镜头备注';

  @override
  String get inspectorShotNotesHint => '描述这个镜头（机位、动作、氛围）…';

  @override
  String get inspectorShotGenerateImage => '用备注生成图片';

  @override
  String get inspectorShotGenerateVideo => '用备注生成视频';

  @override
  String get inspectorShotLinkFailed => '图片节点已创建，连线失败';

  @override
  String get inspectorShotDurationLabel => '预期时长';

  @override
  String get inspectorShotCameraLabel => '预期运镜';

  @override
  String get inspectorShotParamUnset => '未设置';

  @override
  String get inspectorShotParamHint => '这里记的是意图——真正能不能做到，由生成时选的 provider 决定。';

  @override
  String get sequencePreviewTitle => '序列预览';

  @override
  String get sequencePreviewDisabledTooltip => '用叙事连线把镜头串起来后即可预览序列';

  @override
  String get sequencePreviewEmpty => '暂时没有可预览的内容';

  @override
  String get sequencePreviewNoArtifact => '尚未生成';

  @override
  String sequencePreviewShotCounter(int index, int total) {
    return '第 $index / $total 镜';
  }

  @override
  String get sequencePreviewPrevious => '上一镜';

  @override
  String get sequencePreviewNext => '下一镜';

  @override
  String get sequencePreviewReplay => '从头播放';

  @override
  String get sequencePreviewMissingFile => '文件已丢失';

  @override
  String get canvasAddImageNode => '添加图片节点';

  @override
  String get canvasAddVideoNode => '添加视频节点';

  @override
  String get canvasAddShotNode => '添加镜头节点';

  @override
  String get canvasAddNodeFailed => '添加节点失败';

  @override
  String get inspectorVideoPromptLabel => '视频提示词';

  @override
  String get inspectorVideoDurationLabel => '时长（秒）';

  @override
  String inspectorVideoDurationOption(int seconds) {
    return '$seconds 秒';
  }

  @override
  String get inspectorVideoCameraLabel => '运镜';

  @override
  String get cameraStatic => '固定';

  @override
  String get cameraPushIn => '推镜';

  @override
  String get cameraPullOut => '拉镜';

  @override
  String get cameraPanLeft => '左摇';

  @override
  String get cameraPanRight => '右摇';

  @override
  String get cameraTiltUp => '上摇';

  @override
  String get cameraTiltDown => '下摇';

  @override
  String get cameraTruckLeft => '左移';

  @override
  String get cameraTruckRight => '右移';

  @override
  String get cameraTracking => '跟拍';

  @override
  String get cameraPedestalUp => '升';

  @override
  String get cameraPedestalDown => '降';

  @override
  String get cameraOrbit => '环绕';

  @override
  String get inspectorShotSizeLabel => '景别';

  @override
  String get inspectorCameraAngleLabel => '机位角度';

  @override
  String get inspectorMotionStrengthLabel => '运镜幅度';

  @override
  String get inspectorFocalLengthLabel => '焦段';

  @override
  String get inspectorShotLanguageUnset => '未设';

  @override
  String get shotSizeExtremeLongShot => '远景 ELS';

  @override
  String get shotSizeLongShot => '全景 LS';

  @override
  String get shotSizeMediumShot => '中景 MS';

  @override
  String get shotSizeMediumCloseUp => '近景 MCU';

  @override
  String get shotSizeCloseUp => '特写 CU';

  @override
  String get shotSizeExtremeCloseUp => '大特写 ECU';

  @override
  String get cameraAngleEyeLevel => '平视 Eye Level';

  @override
  String get cameraAngleHigh => '俯拍 High';

  @override
  String get cameraAngleLow => '仰拍 Low';

  @override
  String get cameraAngleBirdsEye => '鸟瞰 Bird\'s Eye';

  @override
  String get cameraAngleDutch => '荷兰角 Dutch';

  @override
  String focalLengthMm(int mm) {
    return '${mm}mm';
  }

  @override
  String get galleryParamShotLanguage => '镜头语言';

  @override
  String get inspectorVideoModeAuto => '生成模式：根据输入自动识别';

  @override
  String get inspectorVideoGenerateDisabledEmptyPrompt => '请先填写提示词';

  @override
  String get inspectorVideoGenerateDisabledNoKey => '请在设置中配置 API Key';

  @override
  String get inspectorVideoGenerate => '生成视频';

  @override
  String get lightboxClose => '关闭';

  @override
  String get lightboxPlayPause => '播放 / 暂停';

  @override
  String get studioDefaultName => '我的工作室';

  @override
  String get studioRecentProjects => '最近项目';

  @override
  String get studioNewProject => '新建项目';

  @override
  String get studioLibrary => '项目库';

  @override
  String get studioLibraryProjects => '项目';

  @override
  String get studioEmptyTitle => '还没有项目';

  @override
  String get studioEmptySubtitle => '新建一个项目，开始你的分镜创作。';

  @override
  String get studioErrorTitle => '项目列表加载失败';

  @override
  String get studioErrorRetry => '重试';

  @override
  String get studioOpenSettings => '打开设置';

  @override
  String get studioNewProjectDialogTitle => '新建项目';

  @override
  String get studioNewProjectNameLabel => '项目名';

  @override
  String get studioNewProjectNameHint => '如：日落劫案';

  @override
  String get studioNewProjectErrorEmpty => '请填写项目名';

  @override
  String get studioNewProjectErrorTooLong => '项目名不超过 60 个字符';

  @override
  String get studioNewProjectErrorDuplicate => '已存在同名项目';

  @override
  String get studioNewProjectFailed => '项目创建失败';

  @override
  String get studioCreate => '创建';

  @override
  String get studioRenameProject => '重命名项目';

  @override
  String get studioRename => '重命名';

  @override
  String get studioRenameFailed => '重命名项目失败';

  @override
  String get studioDeleteProject => '删除项目';

  @override
  String get studioDelete => '删除';

  @override
  String get studioDeleteConfirmTitle => '删除项目？';

  @override
  String get studioDeleteConfirmBody => '该项目及其画布将移出你的项目库。';

  @override
  String get studioDeleteFailed => '删除项目失败';

  @override
  String get studioManageCanvases => '管理画布';

  @override
  String get studioExportProject => '导出项目…';

  @override
  String get studioExportProjectDone => '项目已导出';

  @override
  String get studioExportProjectFailed => '导出项目失败';

  @override
  String get studioImportProject => '导入项目…';

  @override
  String get importInProgress => '正在导入…';

  @override
  String get importDone => '项目已导入';

  @override
  String get importFailedFormat => '不是 InkFrame 项目包';

  @override
  String get importFailedVersionNewer => '该项目包来自更高版本的 InkFrame';

  @override
  String get importFailedCorrupt => '项目包校验未通过';

  @override
  String get importFailed => '导入失败';

  @override
  String get studioTrash => '回收站';

  @override
  String get studioTrashEmpty => '回收站是空的';

  @override
  String get studioRestore => '恢复';

  @override
  String studioTrashDeletedAt(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat(
      'yyyy-MM-dd HH:mm',
      localeName,
    );
    final String dateString = dateDateFormat.format(date);

    return '删除于 $dateString';
  }

  @override
  String get studioRestoreFailed => '恢复失败';

  @override
  String get studioRenameCanvas => '重命名画布';

  @override
  String get studioRenameCanvasFailed => '重命名画布失败';

  @override
  String get studioCanvasDeleteConfirmTitle => '删除画布？';

  @override
  String get studioCanvasDeleteConfirmBody => '该画布将从项目中移除。';

  @override
  String get studioDeleteCanvasFailed => '删除画布失败';

  @override
  String get studioNoCanvases => '该项目暂无画布';

  @override
  String get commonClose => '关闭';

  @override
  String get commonUndo => '撤销';

  @override
  String get studioProjectMenuTooltip => '项目操作';

  @override
  String studioProjectMetaLine(DateTime date, int count) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMM(localeName);
    final String dateString = dateDateFormat.format(date);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个画布',
    );
    return '$dateString · $_temp0';
  }

  @override
  String get canvasDefaultName => '未命名画布';

  @override
  String get studioOpenCanvasFailed => '打开画布失败';

  @override
  String get studioNoKeyBannerText => '尚未配置任何 API Key，生成功能不可用。';

  @override
  String get studioNoKeyBannerAction => '前往设置';

  @override
  String get studioCreateSampleProject => '创建示例项目';

  @override
  String get studioCreateSampleFailed => '创建示例项目失败';

  @override
  String get onboardingTitle => '欢迎使用 InkFrame';

  @override
  String get onboardingTabWelcome => '欢迎';

  @override
  String get onboardingTabKeys => '配置密钥';

  @override
  String get onboardingTabFirstProject => '首个项目';

  @override
  String get onboardingSkip => '跳过';

  @override
  String get onboardingNext => '下一步';

  @override
  String get onboardingStartEmpty => '从空白开始';

  @override
  String get onboardingFooterHint => '以上都可以之后在设置里随时调整。';

  @override
  String get onboardingKeysTitle => '配置一个 API Key';

  @override
  String get onboardingKeysBody =>
      'InkFrame 使用你自己的 API 密钥（BYOK），不加价。先配一个就能开始，其余随时在设置里补。';

  @override
  String get onboardingKeyLabel => 'API Key';

  @override
  String get onboardingKeyVerify => '验证';

  @override
  String onboardingKeyVerified(String store) {
    return '验证通过 · 已写入$store';
  }

  @override
  String onboardingProviderComingSoon(String name) {
    return '$name（待支持）';
  }

  @override
  String get onboardingProviderGemini => 'Google Gemini';

  @override
  String get onboardingProviderGeminiNote => '全球可用，最快验证闭环';

  @override
  String get onboardingProviderFal => 'fal.ai';

  @override
  String get onboardingProviderFalNote => '图像与视频一站，模型最全';

  @override
  String get onboardingProviderDashscope => 'DashScope（阿里）';

  @override
  String get onboardingProviderDashscopeNote => '国内直连，Kling 与 Wanx';

  @override
  String get onboardingRegionGlobal => '全球';

  @override
  String get onboardingRegionChina => '中国';

  @override
  String get onboardingStepSampleTitle => '开始创作';

  @override
  String get onboardingStepSampleBody => '创建一个示例项目快速了解画布，也可以从空白工作室开始。';

  @override
  String get canvasEmptyTitle => '当前画布为空';

  @override
  String get canvasEmptySubtitle => '添加第一个节点，开始分镜。';

  @override
  String get canvasEmptyAddImage => '添加图片节点';

  @override
  String get canvasEmptyAddVideo => '添加视频节点';

  @override
  String get canvasEmptyAddShot => '添加镜头节点';

  @override
  String canvasSelectionCount(int count) {
    return '已选 $count 个';
  }

  @override
  String get canvasRenderQueueStatusQueued => '排队中';

  @override
  String get canvasRenderQueueCancel => '取消任务';

  @override
  String get windowMinimize => '最小化';

  @override
  String get windowMaximize => '最大化';

  @override
  String get windowClose => '关闭';

  @override
  String get closeAppTitle => '关闭 InkFrame？';

  @override
  String closeAppWarning(int count) {
    return '现在关闭会丢失 $count 个生成任务，服务商可能已经扣费。';
  }

  @override
  String get closeAppKeepOpen => '保持打开';

  @override
  String get closeAppAnyway => '仍然关闭';

  @override
  String get laneAdd => '添加泳道';

  @override
  String get laneNewTitle => '新建泳道';

  @override
  String get laneEditTitle => '编辑泳道';

  @override
  String get laneNameLabel => '名称';

  @override
  String get laneNameHint => '泳道名称';

  @override
  String get laneStyleLabel => '风格提示词';

  @override
  String get laneStyleHint => '如：温暖的黄昏光线、烛光';

  @override
  String get laneTintLabel => '底色';

  @override
  String get laneTintAuto => '自动';

  @override
  String get laneDialogSave => '保存';

  @override
  String get laneDialogCancel => '取消';

  @override
  String get laneDirectionToggle => '切换泳道方向';

  @override
  String get laneDirectionUnavailable => '泳道方向读取失败——重新打开画布前不能切换';

  @override
  String get laneUntitled => '未命名泳道';

  @override
  String get laneCreateFailed => '创建泳道失败';

  @override
  String get laneUpdateFailed => '更新泳道失败';

  @override
  String get laneDeleteFailed => '删除泳道失败';

  @override
  String get laneCollapse => '折叠泳道';

  @override
  String get laneExpand => '展开泳道';

  @override
  String get laneCollapsedTag => '已折叠';

  @override
  String laneInherits(String lane) {
    return '继承 $lane';
  }

  @override
  String get laneStyleNote => '道内节点生成时自动前置此段。提示词为模型合约，保持英文。';

  @override
  String laneTintAutoHit(String keywords, String hex) {
    return '「自动」时按提示词推断，当前命中「$keywords」→ $hex。';
  }

  @override
  String get laneTintAutoMiss => '「自动」时按提示词推断，当前未命中词表，不绘底色。';

  @override
  String get lanePreviewLabel => '预览';

  @override
  String get laneDialogThicknessNote => '厚度不在此处调，拖分界线改';

  @override
  String get laneDirectionHorizontal => '横向';

  @override
  String get laneDirectionVertical => '竖向';

  @override
  String get inspectorPromptPreviewLabel => '最终提示词预览';

  @override
  String get inspectorIgnoreLaneStyle => '忽略泳道风格';

  @override
  String get baseStyleEditTooltip => '基底风格';

  @override
  String get baseStyleEditTitle => '项目基底风格';

  @override
  String get baseStylePrefixLabel => '前缀（加在每条提示词最前）';

  @override
  String get baseStylePrefixHint => '如：电影感画面';

  @override
  String get baseStyleSuffixLabel => '后缀（加在每条提示词最后）';

  @override
  String get baseStyleSuffixHint => '如：8k，高细节';

  @override
  String get baseStylePresetsLabel => '快速预设';

  @override
  String get baseStylePresetCinematic => '真人电影';

  @override
  String get baseStylePresetAnime => '日漫';

  @override
  String get baseStylePresetGhibli => '吉卜力';

  @override
  String get baseStylePresetCyberpunk => '赛博朋克';

  @override
  String get baseStylePresetInkwash => '水墨';

  @override
  String get baseStylePresetPhoto => '写实摄影';

  @override
  String get baseStylePreset3d => '3D 动画';

  @override
  String get baseStyleUpdateFailed => '更新基底风格失败';

  @override
  String get commonRetry => '重试';

  @override
  String get galleryEntryLabel => '画廊';

  @override
  String get galleryEmptyTitle => '还没有生成内容';

  @override
  String get galleryEmptySubtitle => '该项目画布上生成的图片和视频会显示在这里。';

  @override
  String get galleryLoadFailed => '画廊加载失败';

  @override
  String get galleryFilterAll => '全部';

  @override
  String get galleryFilterCanvasAll => '全部画布';

  @override
  String get gallerySearchHint => '搜索画布名…';

  @override
  String get galleryFilterClear => '清除筛选';

  @override
  String get galleryFilterNoMatches => '没有符合当前筛选的产物';

  @override
  String get gallerySaveAsCharacter => '存为角色';

  @override
  String get gallerySavedAsCharacter => '已存为角色';

  @override
  String get galleryKindImage => '图像';

  @override
  String get galleryKindVideo => '视频';

  @override
  String get galleryFilterActiveChip => '筛选生效中';

  @override
  String galleryItemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个产物',
      zero: '没有产物',
    );
    return '$_temp0';
  }

  @override
  String get exportVideoLabel => '导出视频';

  @override
  String get exportVideoReadyTooltip => '按叙事链顺序把画布上的视频镜头拼成一个 mp4';

  @override
  String get exportVideoNoResultsTooltip => '画布上还没有视频生成结果';

  @override
  String get exportVideoNoProjectTooltip => '没有项目上下文——请从 Studio 重新打开这个画布';

  @override
  String get exportVideoDialogTitle => '导出视频';

  @override
  String get exportVideoDialogHint =>
      '选中的视频将按列表顺序拼接。同一镜重跑的旧 take 也会列出，默认只勾每镜当前的那一条。';

  @override
  String get exportVideoOutputNameLabel => '输出文件名（可选）';

  @override
  String get exportVideoOutputNameHint => '留空使用时间戳默认名';

  @override
  String get exportVideoInvalidName =>
      '文件名不能包含 \\ / : * ? \" < > | 字符、「..」、控制字符或系统保留名';

  @override
  String get exportVideoOverwriteWarning => '同名文件已存在，导出将覆盖它。';

  @override
  String get exportVideoCancelExport => '取消导出';

  @override
  String get exportVideoOlderTake => '旧 take';

  @override
  String get exportVideoAlternateTake => '本镜备选';

  @override
  String get exportVideoMoveUp => '上移';

  @override
  String get exportVideoMoveDown => '下移';

  @override
  String get exportVideoStart => '导出';

  @override
  String exportVideoSuccess(String path) {
    return '已导出到 $path';
  }

  @override
  String get exportVideoCopyPath => '复制路径';

  @override
  String get exportVideoPathCopied => '路径已复制到剪贴板';

  @override
  String get exportVideoFfmpegMissing =>
      '未检测到 ffmpeg——安装后重试（可用 INKFRAME_FFMPEG 环境变量指定路径）';

  @override
  String exportVideoOutputReplaceFailed(String name) {
    return '无法覆盖同名视频——它可能正在播放器里打开着。渲染好的视频已保存为 $name：关掉占用它的程序后重新导出，或自己把它改名为 .mp4。';
  }

  @override
  String get startupErrorTitle => 'InkFrame 无法启动';

  @override
  String get startupErrorBody => '内嵌数据库启动或升级失败。磁盘上的项目数据安全无损。请查看下方日志后重试。';

  @override
  String get startupErrorLogPathLabel => '日志目录';

  @override
  String get startupErrorOpenLogDir => '打开日志目录';

  @override
  String get commandPaletteTooltip => '命令面板';

  @override
  String get commandPaletteEntryPlaceholder => '搜索项目、节点、产物…';

  @override
  String get commandPaletteSearchHint => '输入命令…';

  @override
  String get commandPaletteNoResults => '没有匹配的命令';

  @override
  String get commandBackToStudio => '返回工作室';

  @override
  String get canvasAddImportScript => '导入剧本…';

  @override
  String get canvasEmptyImportScript => '导入剧本';

  @override
  String get scriptImportTitle => '导入剧本';

  @override
  String get scriptImportHint => '把剧本粘进来。每一镜变成一个镜头节点，按顺序串成一条链。';

  @override
  String get scriptImportStrategyLabel => '拆分方式';

  @override
  String get scriptImportStrategyBlankLine => '空行分段';

  @override
  String get scriptImportStrategyPerLine => '每行一镜';

  @override
  String get scriptImportPreviewLabel => '预览';

  @override
  String get scriptImportPreviewEmpty => '还没有可导入的内容。';

  @override
  String scriptImportShotCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 镜',
    );
    return '$_temp0';
  }

  @override
  String scriptImportConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '创建 $count 个镜头',
      zero: '创建镜头',
    );
    return '$_temp0';
  }

  @override
  String scriptImportDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已添加 $count 镜到画布',
    );
    return '$_temp0';
  }

  @override
  String get scriptImportFailed => '剧本导入失败，画布未做改动。';

  @override
  String get scriptImportStrategyAi => 'AI 拆分';

  @override
  String get scriptImportAiNeedsKey =>
      '在「设置 › API 密钥」里填好 Claude Key 后可用 AI 拆分。';

  @override
  String get scriptImportAiIntro => 'Claude 读剧本，给出每镜的景别、运镜与时长。点「创建镜头」之前不会改动画布。';

  @override
  String get scriptImportAiStart => '开始拆分';

  @override
  String get scriptImportAiRunning => '正在拆分剧本…';

  @override
  String get scriptImportAiStop => '停止';

  @override
  String get scriptImportAiRetry => '重试';

  @override
  String scriptImportAiFailed(String reason) {
    return '拆分失败：$reason';
  }

  @override
  String get scriptImportAiStale => '文字已修改，需重新拆分。';

  @override
  String get scriptImportAiResplit => '重新拆分';

  @override
  String get scriptImportAiFeedbackHint => '哪里要改？（可不填）';

  @override
  String get scriptImportAiSettingLabel => '识别出的语言与设定';

  @override
  String get scriptImportAiLanguage => '语言';

  @override
  String get scriptImportAiEra => '时代';

  @override
  String get scriptImportAiRegion => '地域';

  @override
  String get scriptImportAiCulture => '文化';

  @override
  String get scriptImportAiArtStyle => '美术风格';

  @override
  String scriptImportAiUsage(int tokens, String cost) {
    final intl.NumberFormat tokensNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String tokensString = tokensNumberFormat.format(tokens);

    return '$tokensString token · 约 $cost';
  }

  @override
  String get inspectorGroupModel => '模型';

  @override
  String get inspectorGroupKeyframes => '关键帧';

  @override
  String get inspectorGroupCamera => '镜头运动';

  @override
  String get inspectorGroupShot => '镜头';

  @override
  String get inspectorEstimatedCostLabel => '预估费用';

  @override
  String get inspectorCameraUnsupported => '该供应商不支持运镜控制';

  @override
  String renderQueueConcurrency(int count) {
    return '并发 $count';
  }

  @override
  String get renderQueueLocate => '定位';

  @override
  String get canvasToolSelect => '选择';

  @override
  String get canvasToolPan => '平移';

  @override
  String get canvasToolLink => '连线';

  @override
  String get canvasToolTextNode => '文本节点';

  @override
  String get canvasToolImageNode => '图像节点';

  @override
  String get canvasToolVideoNode => '视频节点';

  @override
  String get canvasToolLane => '泳道';

  @override
  String get canvasToolShotNode => '镜头节点';

  @override
  String get canvasToolMore => '更多';

  @override
  String get canvasToolPanHoldSpace => '按住空格';

  @override
  String get canvasCreateMenuSearchHint => '直接打字搜索…';

  @override
  String get canvasCreateMenuNoMatch => '没有匹配的操作';

  @override
  String get canvasCreateMenuAsFirstFrame => '当首帧 · 新建视频配置';

  @override
  String get canvasCreateMenuAsLastFrame => '当尾帧 · 新建视频配置';

  @override
  String get canvasCreateMenuAsReference => '当参考图 · 新建图像配置';

  @override
  String get canvasCreateMenuNextShot => '下一镜（叙事）';

  @override
  String get canvasCreateMenuImageConfig => '图像配置';

  @override
  String get canvasCreateMenuVideoConfig => '视频配置';

  @override
  String get canvasCreateMenuText => '文本';

  @override
  String get canvasCreateMenuShot => '镜头';

  @override
  String get canvasCreateMenuLane => '泳道';

  @override
  String get canvasBlankMenuNew => '新建…';

  @override
  String get canvasBlankMenuSelectAll => '全选';

  @override
  String get canvasBlankMenuFitView => '适应视图';

  @override
  String get canvasNodeMenuGenerate => '生成';

  @override
  String get canvasNodeMenuDuplicate => '复制一份';

  @override
  String get canvasNodeMenuSaveAsCharacter => '存为角色';

  @override
  String get canvasNodeMenuAddToLane => '加入泳道';

  @override
  String get canvasNodeMenuRemoveFromLane => '移出泳道';

  @override
  String get canvasNodeMenuLocateInSequence => '在序列中定位';

  @override
  String get canvasNodeMenuDelete => '删除';

  @override
  String canvasNodeCopyName(String name) {
    return '$name 副本';
  }

  @override
  String get leftRailOutline => '大纲';

  @override
  String get leftRailAssets => '素材';

  @override
  String get leftRailCharacters => '角色';

  @override
  String get leftRailShortcuts => '快捷键';

  @override
  String get leftRailCollapse => '收起侧栏';

  @override
  String get leftRailExpand => '展开侧栏';

  @override
  String get leftRailSwitchCanvas => '切换画布';

  @override
  String get leftRailOutlineFilterHint => '筛选镜头、节点…';

  @override
  String get leftRailOutlineEmpty => '画布上还没有配置节点';

  @override
  String get leftRailGroupNoLane => '未分泳道';

  @override
  String get leftRailGroupNotInSequence => '未入链';

  @override
  String leftRailGroupShotCount(int count) {
    return '$count 镜';
  }

  @override
  String get leftRailTypeImageConfig => '图像配置';

  @override
  String get leftRailTypeVideoConfig => '视频配置';

  @override
  String get leftRailTypeShot => '镜头';

  @override
  String get leftRailStatusReady => '就绪';

  @override
  String get leftRailStatusDraft => '草稿';

  @override
  String get leftRailArtifactImage => '成片 · 图像';

  @override
  String get leftRailArtifactVideo => '成片 · 视频';

  @override
  String leftRailArtifactCount(String label, int count) {
    return '$label · 共 $count 个';
  }

  @override
  String get leftRailAssetsThisCanvas => '本画布';

  @override
  String get leftRailAssetsWholeProject => '项目全部';

  @override
  String leftRailAssetsKindAll(int count) {
    return '全部 $count';
  }

  @override
  String leftRailAssetsKindImage(int count) {
    return '图片 $count';
  }

  @override
  String leftRailAssetsKindVideo(int count) {
    return '视频 $count';
  }

  @override
  String leftRailAssetFinal(String name) {
    return '$name · 成片';
  }

  @override
  String leftRailAssetTake(String name, int take) {
    return '$name · take $take';
  }

  @override
  String get leftRailAssetsOpenGallery => '在画廊中打开全部 ›';

  @override
  String get leftRailAssetsEmpty => '还没有生成的素材';

  @override
  String get leftRailAssetsNoProject => '打开一个项目后显示素材';

  @override
  String get leftRailCharactersNoProject => '打开一个项目后管理角色';

  @override
  String get leftRailCharacterFilterHint => '搜索角色…';

  @override
  String get canvasZoomFit => '适应';

  @override
  String get canvasZoomIn => '放大';

  @override
  String get canvasZoomOut => '缩小';

  @override
  String get promptBarBaseStyle => '基底风格';

  @override
  String get promptBarAttached => '已附加';

  @override
  String promptBarChars(int count) {
    return '$count 字';
  }

  @override
  String get inspectorTabProperties => '属性';

  @override
  String get inspectorTabHistory => '历史';

  @override
  String inspectorHistoryHeading(String name) {
    return '$name 的全部 take';
  }

  @override
  String inspectorHistoryTake(int number) {
    return 'take $number';
  }

  @override
  String get inspectorHistoryFinal => '成片';

  @override
  String inspectorHistorySeed(int seed) {
    return '种子 $seed';
  }

  @override
  String get inspectorHistoryInUse => '在用';

  @override
  String get inspectorHistoryEmpty => '还没有生成过';

  @override
  String get inspectorHintFollowsSelection => '参数随选中节点切换';

  @override
  String taskCapsuleRunning(int count) {
    return '生成中 $count';
  }

  @override
  String taskCapsuleQueued(int count) {
    return '排队 $count';
  }

  @override
  String taskCapsuleTotal(int count) {
    return '任务 $count';
  }

  @override
  String taskCapsuleFailed(int count) {
    return '失败 $count';
  }

  @override
  String get taskPopoverTitle => '任务';

  @override
  String get renderQueueClearDone => '清除已完成';

  @override
  String get renderQueueStatusRunning => '生成中';

  @override
  String get renderQueueStatusDone => '完成';

  @override
  String get renderQueueStatusFailed => '失败';

  @override
  String get renderQueueStatusCancelled => '已取消';

  @override
  String statusBarNodesEdges(int nodes, int edges) {
    return '$nodes 节点 · $edges 边';
  }

  @override
  String statusBarSelected(int count) {
    return '选中 $count';
  }

  @override
  String statusBarStorage(String path) {
    return '存储 $path';
  }

  @override
  String statusBarProjects(int count) {
    return '$count 个项目';
  }

  @override
  String get shellActionViewInSequence => '在序列中查看';

  @override
  String get shellActionExportVideo => '导出视频';

  @override
  String get shellMenuFile => '文件';

  @override
  String get shellMenuEdit => '编辑';

  @override
  String get shellMenuCanvas => '画布';

  @override
  String get shellMenuNode => '节点';

  @override
  String get shellMenuWindow => '窗口';

  @override
  String get shellMenuHelp => '帮助';

  @override
  String get shellTabStudio => '工作室';

  @override
  String get shellTabCanvas => '画布';

  @override
  String get shellTabSequence => '序列';

  @override
  String get shellTabGallery => '画廊';

  @override
  String get shellTabExport => '导出';

  @override
  String get shellBreadcrumbNoProject => '未选择项目';

  @override
  String get shellCloseOverlay => '关闭';

  @override
  String get shellGoToStudio => '去工作室';

  @override
  String get shellCanvasEmptyTitle => '还没有打开画布';

  @override
  String get shellCanvasEmptyBody => '去工作室选一个画布，它就会在这里打开。';

  @override
  String get shellSequenceEmptyBody => '先打开一个画布，就能在这里预览它的叙事链。';

  @override
  String get shellExportEmptyBody => '先打开一个画布，就能在这里导出它的视频结果。';

  @override
  String get galleryFilterGroupScope => '范围';

  @override
  String get galleryFilterGroupType => '类型';

  @override
  String get galleryFilterGroupModel => '模型';

  @override
  String get galleryFilterGroupMark => '标记';

  @override
  String get galleryFilterAllInProject => '本项目全部';

  @override
  String get galleryMarkCurrentLine => '当前线';

  @override
  String get galleryMarkInSequence => '已入序列';

  @override
  String get galleryThumbMedium => '中';

  @override
  String get galleryThumbLarge => '大';

  @override
  String get galleryThumbXLarge => '特大';

  @override
  String get galleryPanelInfo => '信息';

  @override
  String get galleryPanelLineage => '血缘';

  @override
  String get galleryGroupParams => '生成参数';

  @override
  String get galleryGroupPrompt => '提示词';

  @override
  String get galleryParamProvider => '服务商';

  @override
  String get galleryParamDuration => '片长';

  @override
  String get galleryParamCamera => '运镜方式';

  @override
  String get galleryParamKeyframes => '关键帧';

  @override
  String get galleryParamPrompt => '最终提示词';

  @override
  String get galleryParamBaseStyle => '基底风格';

  @override
  String galleryKeyframeRef(String role, String source) {
    return '$role ← $source';
  }

  @override
  String get galleryLineageTitle => '血缘 · 当前线';

  @override
  String get galleryLineageShotText => '镜头文本';

  @override
  String galleryLineageChosenOf(int count) {
    return '从 $count 个结果中选定';
  }

  @override
  String galleryLineageBranches(int count) {
    return '+$count 分支';
  }

  @override
  String get galleryLineageCurrent => '当前项';

  @override
  String galleryLineageInSequence(String index) {
    return '已入序列 $index';
  }

  @override
  String get galleryLocateInCanvas => '在画布中定位';

  @override
  String get galleryBreadcrumbAll => '全部产物';

  @override
  String galleryCounts(int images, int videos) {
    return '$images 图 · $videos 视频';
  }

  @override
  String galleryItemsShort(int count) {
    return '$count 项';
  }

  @override
  String statusBarGallery(int count, int selected) {
    return '$count 项 · 已选 $selected';
  }

  @override
  String get statusBarGalleryHint => '空格预览 · ↑↓ 切换 · 双击放大';

  @override
  String get galleryTimeJustNow => '刚刚';

  @override
  String galleryTimeMinutesAgo(int count) {
    return '$count 分钟前';
  }

  @override
  String galleryTimeHoursAgo(int count) {
    return '$count 小时前';
  }

  @override
  String galleryTimeDaysAgo(int count) {
    return '$count 天前';
  }

  @override
  String gallerySourceLine(String canvas, String time) {
    return '$canvas · $time';
  }

  @override
  String get galleryNoSelection => '选中一个产物查看信息';

  @override
  String get studioLibraryHeading => '库';

  @override
  String get studioLibraryAllProjects => '全部项目';

  @override
  String get studioSettings => '设置';

  @override
  String studioNoKeyBannerHint(String store) {
    return 'Key 存入$store，不进数据库。';
  }

  @override
  String get studioNoKeyBannerDismiss => '关闭';

  @override
  String get studioSortRecent => '排序：最近修改';

  @override
  String get studioViewGrid => '网格';

  @override
  String get studioResumeLabel => '上次离开时';

  @override
  String studioResumeName(String project, String canvas) {
    return '$project · $canvas';
  }

  @override
  String get studioResumeAction => '继续创作';

  @override
  String studioCardCanvasBadge(int count) {
    return '$count 画布';
  }

  @override
  String studioCardRendering(int count) {
    return '$count 节点在渲染';
  }

  @override
  String studioCardMeta(String time, String rendering) {
    return '$time · $rendering';
  }

  @override
  String get studioNewProjectHintBlank => '空白';

  @override
  String get studioNewProjectHintSample => '短剧示例';

  @override
  String get studioImportPackage => '导入项目包';

  @override
  String statusBarProjectsCanvases(int projects, int canvases) {
    return '$projects 项目 · $canvases 画布';
  }

  @override
  String get statusBarKeyMissing => '未配置 Key';

  @override
  String get statusBarKeyConfigured => '已配置 Key';

  @override
  String get commandPaletteGroupShots => '镜头 · 当前画布';

  @override
  String get commandPaletteGroupArtifacts => '产物';

  @override
  String get commandPaletteGroupActions => '动作';

  @override
  String commandPaletteResultCount(int count) {
    return '$count 条结果';
  }

  @override
  String get commandPaletteHintMove => '↑↓ 移动';

  @override
  String get commandPaletteHintOpen => '↵ 打开';

  @override
  String commandPaletteHintLocate(String key) {
    return '$key 在画布中定位';
  }

  @override
  String get commandPaletteHintClose => 'Esc 关闭';

  @override
  String commandPaletteShotPath(String project, String canvas, String type) {
    return '$project › $canvas › $type';
  }

  @override
  String get sequenceMonitorTitle => '节目监视器';

  @override
  String get sequenceChainTab => '叙事链';

  @override
  String sequenceUnchained(int count) {
    return '未入链 · $count';
  }

  @override
  String get sequenceColumnShot => '镜头';

  @override
  String get sequenceColumnDuration => '片长';

  @override
  String get sequenceColumnArtifact => '产物';

  @override
  String get sequenceArtifactVideo => '视频';

  @override
  String get sequenceArtifactImage => '图像';

  @override
  String get sequenceArtifactMissing => '缺失';

  @override
  String get sequenceChainNote => '顺序即画布上的 narrative 边——改顺序要回画布改连线，这份清单是只读的。';

  @override
  String get sequenceDeliveryTab => '交付';

  @override
  String get sequenceDeliveryTargets => '目标软件';

  @override
  String get sequenceTargetResolve => 'Resolve';

  @override
  String get sequenceTargetPremiere => 'Premiere';

  @override
  String get sequenceTargetFinalCut => 'Final Cut';

  @override
  String get sequenceTargetJianying => '剪映';

  @override
  String get deliveryTabClips => '片段';

  @override
  String get deliveryTabHistory => '历史';

  @override
  String get deliveryNoProject => '请先打开一个项目';

  @override
  String get deliveryTargetHint => '默认 EDL CMX3600（PRD P1），FCPXML 待支持。';

  @override
  String get deliveryPendingFcpxml => 'FCPXML 待支持';

  @override
  String get deliveryPendingJianying => '剪映草稿待支持';

  @override
  String get deliveryGroupProject => '工程文件';

  @override
  String get deliveryGroupMedia => '媒体';

  @override
  String get deliveryGroupMarkers => '标记与元数据';

  @override
  String get deliveryRowFormat => '格式';

  @override
  String get deliveryRowFps => '帧率';

  @override
  String get deliveryRowTcStart => '时间码起点';

  @override
  String get deliveryRowTracks => '轨道';

  @override
  String get deliveryRowNaming => '命名';

  @override
  String get deliveryRowTranscode => '转码';

  @override
  String get deliveryRowRelativePaths => '相对路径';

  @override
  String get deliveryRowSceneMarkers => '场次 → 标记';

  @override
  String get deliveryRowShotLanguage => '镜头语言';

  @override
  String get deliveryRowPlaceholders => '占位镜头';

  @override
  String get deliveryFormatEdlCmx3600 => 'EDL CMX3600';

  @override
  String get deliveryFormatPending => '—';

  @override
  String get deliveryFpsValue => '24 fps · 取自序列';

  @override
  String get deliveryTracksValue => 'V1 视频';

  @override
  String get deliveryNamingValue => '[序号3位]_[镜头名].mp4';

  @override
  String get deliveryTranscodeValue => '保持源 · 不重编码';

  @override
  String get deliveryPlaceholderValue => '导出为空隙 + 标记';

  @override
  String get deliveryRelativePathsOn => '开启（随文件夹搬迁）';

  @override
  String get deliveryRelativePathsOff => '关闭（写绝对路径）';

  @override
  String get deliverySceneMarkersOn => '导入为时间线标记';

  @override
  String get deliverySceneMarkersOff => '不导出标记';

  @override
  String get deliveryShotLanguageOn => '写入片段备注（景别·运镜）';

  @override
  String get deliveryShotLanguageOff => '不写入片段备注';

  @override
  String get deliveryTcInvalid => '时间码格式应为 HH:MM:SS:FF';

  @override
  String get deliveryPreflightTitle => '交付前检查';

  @override
  String deliveryPreflightPending(int count) {
    return '$count 项待处理';
  }

  @override
  String get deliveryPreflightReady => '可交付';

  @override
  String deliveryCheckFrameRate(int count) {
    return '$count 镜按 24 fps 统一处理';
  }

  @override
  String deliveryCheckFrameSizeOk(String ratio) {
    return '画幅一致 $ratio';
  }

  @override
  String deliveryCheckFrameSizeOkUnknown(String ratio, int count) {
    return '画幅一致 $ratio（$count 镜未记录宽高）';
  }

  @override
  String get deliveryCheckFrameSizeUnknown => '画幅未记录（抽帧没写宽高），不作一致性判定';

  @override
  String deliveryCheckFrameSizeMixed(String ratios) {
    return '画幅不一致 $ratios，剪辑软件里会出黑边';
  }

  @override
  String deliveryCheckMissingNone(int count) {
    return '$count 镜都有视频产物';
  }

  @override
  String deliveryCheckMissingItem(String index, String name, String duration) {
    return '$index $name 无视频产物，将导出为 $duration 空隙并加标记';
  }

  @override
  String deliveryCheckMissingMore(int count) {
    return '另有 $count 个';
  }

  @override
  String deliveryCheckProjectOk(String name) {
    return '项目上下文 $name';
  }

  @override
  String get deliveryCheckProjectMissing => '没有项目上下文，请先打开一个项目';

  @override
  String get deliveryCheckOutputOk => '输出目录可写';

  @override
  String get deliveryCheckOutputBlocked => '输出目录不可写';

  @override
  String get deliveryOutputLabel => '输出';

  @override
  String get deliveryIncludeLabel => '包含';

  @override
  String deliveryIncludeSummary(int count, String ext) {
    return '$count mp4 · 1 $ext · metadata.json';
  }

  @override
  String deliveryActionLabel(String target) {
    return '交付到 $target';
  }

  @override
  String deliveryActionProgress(int done, int total) {
    return '交付中 $done/$total';
  }

  @override
  String get deliveryActionRunning => '交付中';

  @override
  String get deliveryActionEmpty => '序列里还没有镜';

  @override
  String deliveryResultSuccess(String dir) {
    return '已交付到 $dir';
  }

  @override
  String get deliveryOpenFolder => '打开文件夹';

  @override
  String get deliveryCopyPath => '复制路径';

  @override
  String get deliveryRetry => '重试';

  @override
  String get deliveryResultDismiss => '关闭';

  @override
  String get sequenceTitle => '序列';

  @override
  String get sequenceTotal => '总长 ';

  @override
  String sequenceCountSummary(int shots, int placeholders) {
    return '$shots 镜 · $placeholders 占位';
  }

  @override
  String get sequenceMarkerTrack => '标记';

  @override
  String get sequenceTrackV1 => 'V1';

  @override
  String sequenceTrackV1Meta(int count) {
    return '视频 · $count';
  }

  @override
  String get shellActionLocateInCanvas => '回到画布定位';

  @override
  String get shellActionExportMp4 => '导出 mp4';

  @override
  String statusBarSequence(String project, int count) {
    return '$project · 叙事链 · $count 镜';
  }

  @override
  String get settingsNavGeneral => '常规';

  @override
  String get settingsNavNodeLayout => '节点布局';

  @override
  String get settingsColumnProvider => 'Provider';

  @override
  String get settingsColumnKey => 'Key';

  @override
  String get settingsColumnStatus => '状态';

  @override
  String settingsFooterNote(String store) {
    return '改动即时生效并写入$store';
  }

  @override
  String get settingsFooterNoteLive => '改动即时生效';

  @override
  String get settingsFooterNoteReadOnly => '本页只读';

  @override
  String get settingsDone => '完成';

  @override
  String get settingsEscHint => 'Esc';

  @override
  String get settingsCloseTooltip => '关闭设置';

  @override
  String commandPaletteSequenceSegment(String index) {
    return '序列 $index';
  }

  @override
  String commandPaletteArtifactPath(String kind, String provider) {
    return '画廊 › $kind › $provider';
  }

  @override
  String batchSlotCount(int count) {
    return '$count slot';
  }

  @override
  String get batchCompare => '对比';

  @override
  String get batchBadgeChosen => '已选';

  @override
  String get batchStateGenerating => '生成中';

  @override
  String get batchActionPromote => '转正';

  @override
  String get batchActionCurrent => '当前';

  @override
  String get batchActionRerun => '重跑';

  @override
  String get batchActionCancel => '取消';

  @override
  String get batchRerunFailed => '重跑失败 slot';

  @override
  String get batchPromoteHint => '转正即把该 slot 写为节点产物；其余 slot 保留在画廊，可随时改选。';

  @override
  String batchOverlayTitle(String node) {
    return '批量结果 · $node';
  }

  @override
  String get batchCurrentArtifact => '当前产物';

  @override
  String get batchSetArtifact => '设为产物';

  @override
  String get batchRerunThisSlot => '重跑此 slot';

  @override
  String batchGeneratingPercent(int percent) {
    return '生成中 $percent%';
  }

  @override
  String get batchModeSideBySide => '并排';

  @override
  String get batchModeStacked => '叠加对比';

  @override
  String get batchModeStackedUnavailable => '叠加对比暂未实现';

  @override
  String get batchOverlayHint => '←→ 切换 · ↵ 转正 · ⎘ 以该种子重跑';

  @override
  String get batchDone => '完成';

  @override
  String get batchRerunWithSeed => '以该种子重跑';

  @override
  String get batchRerunWithSeedUnavailable => '这一格没有记录种子';

  @override
  String get batchCancelWholeBatch => '取消整批';

  @override
  String batchSlotBadge(int index) {
    return 'slot #$index';
  }

  @override
  String get batchRerunWholeBatchHint => '重跑一次就是整批重来，新图落在新节点上；单格没法单独重跑。';

  @override
  String get batchOpenCompare => '打开足尺对比';

  @override
  String get characterLibraryHint => '项目级 · 跨画布复用';

  @override
  String characterRefAndUsage(int refs, int usages) {
    return '$refs 张参考图 · $usages 处引用';
  }

  @override
  String characterRefAndUsageNone(int refs) {
    return '$refs 张参考图 · 未引用';
  }

  @override
  String get characterNew => '新建角色';

  @override
  String get characterMenuEdit => '编辑';

  @override
  String get characterMenuRename => '改名';

  @override
  String get characterMenuDelete => '删除';

  @override
  String get characterLibraryEmpty => '还没有角色 · 从节点结果「存为角色」开始';

  @override
  String get characterDeleteTitle => '删除角色？';

  @override
  String characterDeleteBody(String name) {
    return '「$name」将从角色库消失、不再注入生成。参考图文件保留在磁盘上，但应用内无法恢复。';
  }

  @override
  String get characterRenameTitle => '重命名角色';

  @override
  String get characterEditTitle => '编辑角色';

  @override
  String get characterFieldName => '名称';

  @override
  String get characterFieldDescription => '描述';

  @override
  String get characterFieldReferences => '参考图';

  @override
  String get characterFieldReferencedBy => '被引用';

  @override
  String get characterReferencesHint => '顺序即注入次序 · 拖动重排';

  @override
  String characterReferencesCount(int count, int max) {
    return '$count / $max';
  }

  @override
  String get characterReferenceAdd => '添加';

  @override
  String get characterReferenceRemove => '删除参考图';

  @override
  String get characterReferenceLimitReached => '参考图已达上限';

  @override
  String get characterDescriptionHint => '描述随参考图一同注入提示词，用来补图片传达不了的细节。';

  @override
  String get characterStorageHint => '存在 characters/ 下的项目相对路径，随项目包一同导出。';

  @override
  String characterEditFootnote(int count) {
    return '改动影响 $count 个引用节点的后续生成';
  }

  @override
  String get characterEditFootnoteNone => '还没有节点引用它';

  @override
  String get characterManage => '管理';

  @override
  String get characterSave => '保存';

  @override
  String get characterNoReferences => '还没有参考图';

  @override
  String get settingsNavShortcuts => '快捷键';

  @override
  String get settingsNavPerformance => '性能';

  @override
  String get settingsNavNetwork => '网络';

  @override
  String get settingsShortcutsNote => '本版键位固定，不支持自定义；这一页列的就是实际生效的绑定。';

  @override
  String get settingsColumnAction => '动作';

  @override
  String get settingsColumnShortcut => '快捷键';

  @override
  String get settingsShortcutCommandPalette => '命令面板';

  @override
  String get settingsShortcutOverlayDismiss => '关闭浮层';

  @override
  String get settingsShortcutCanvasDelete => '删除选中节点';

  @override
  String get settingsShortcutCanvasEscape => '逐层退出（菜单 · 输入框 · 工具 · 选中）';

  @override
  String get settingsShortcutCanvasSelectAll => '全选节点';

  @override
  String get settingsShortcutCanvasZoomIn => '放大';

  @override
  String get settingsShortcutCanvasZoomOut => '缩小';

  @override
  String get settingsShortcutCanvasZoomReset => '复位 100%';

  @override
  String get settingsShortcutCanvasSelectTool => '选择工具';

  @override
  String get settingsShortcutCanvasPanTool => '平移工具开 / 关';

  @override
  String get settingsShortcutCanvasHoldPan => '按住时临时平移';

  @override
  String get settingsShortcutCanvasAddImageNode => '新建图像节点';

  @override
  String get settingsShortcutCanvasAddVideoNode => '新建视频节点';

  @override
  String get settingsShortcutCanvasAddTextNode => '新建文本节点';

  @override
  String get settingsShortcutCanvasAddLane => '新建泳道';

  @override
  String get settingsShortcutCanvasToggleLink => '开始 / 退出连线';

  @override
  String get settingsShortcutCanvasToggleLeftRail => '展开 / 收起画布左栏';

  @override
  String get settingsShortcutCanvasOpenCreateMenu => '新建…';

  @override
  String get settingsShortcutCanvasDuplicate => '复制一份';

  @override
  String get settingsShortcutCanvasGenerate => '运行选中';

  @override
  String get settingsShortcutCanvasFitAll => '适应全部';

  @override
  String get settingsShortcutCanvasFitSelection => '适应选中';

  @override
  String get settingsPerformanceConcurrencyTitle => '并发与配额';

  @override
  String get settingsPerformanceGlobalLimit => '全局并发上限';

  @override
  String get settingsPerformanceImageCache => '图像缓存上限';

  @override
  String settingsPerformanceMegabytes(int mb) {
    return '$mb MB';
  }

  @override
  String get settingsPerformanceDispatchNote =>
      '实际可调度数 = min(全局剩余槽位, 该 Provider 剩余槽位)。';

  @override
  String get settingsPerformanceReadOnlyNote => '并发与配额来自内置能力表，本版不可调。';

  @override
  String get settingsPerformanceProvidersTitle => '各 Provider 上限';

  @override
  String get settingsColumnConcurrency => '并发';

  @override
  String get settingsColumnQps => 'QPS';

  @override
  String get settingsNetworkEnvTitle => '代理环境变量';

  @override
  String get settingsNetworkEnvNote =>
      '代理只在进程启动时从环境变量读取——改完要重启应用才生效。本机地址（localhost / 127.x）恒直连；代理串里的凭据不会显示。';

  @override
  String get settingsNetworkUnset => '未设置';

  @override
  String get settingsNetworkDisabled => '空串 — 显式禁用该档';

  @override
  String get settingsNetworkEffectiveLabel => '当前状态（https 请求）';

  @override
  String get settingsNetworkDirect => '直连';

  @override
  String settingsNetworkViaProxy(String target) {
    return '经 $target';
  }

  @override
  String onboardingFooterSettingsLinkTo(String page) {
    return '打开设置 › $page';
  }

  @override
  String get settingsApiKeyPlaceholderGemini => 'AIza...';

  @override
  String get settingsApiKeyPlaceholderGeneric => '粘贴 API Key';

  @override
  String get settingsApiKeyPlaceholderClaude => 'sk-ant-...';

  @override
  String get settingsApiKeyClaudeNote => 'AI 导演（分镜、提示词、审图），不用于出图出片';

  @override
  String get secureStoreNameMac => 'macOS 钥匙串';

  @override
  String get secureStoreNameWindows => 'Windows 凭据管理器';

  @override
  String get studioTrashFooterNote => '恢复即时生效；回收站里的项目仍保留全部文件。';

  @override
  String get studioTrashColumnName => '项目';

  @override
  String get toastDismiss => '关闭通知';

  @override
  String get toastRegion => '通知';

  @override
  String toastMore(int count) {
    return '还有 $count 条 · 查看全部';
  }

  @override
  String get notificationsOpen => '通知';

  @override
  String get notificationsOpenUnread => '通知，有未读';

  @override
  String get notificationsOpenUnreadFailure => '通知，有未读的失败';

  @override
  String get notificationsTitle => '通知';

  @override
  String get notificationsEmpty => '还没有通知';

  @override
  String get notificationsClear => '清空';

  @override
  String get notificationsSession => '本次会话';

  @override
  String get notificationsJustNow => '刚刚';

  @override
  String notificationsMinutesAgo(int minutes) {
    return '$minutes 分钟前';
  }

  @override
  String jobNotifySucceeded(String name) {
    return '$name 已生成';
  }

  @override
  String get jobNotifySucceededGeneric => '生成完成';

  @override
  String jobNotifyFailed(String name) {
    return '$name 生成失败';
  }

  @override
  String get jobNotifyFailedGeneric => '生成失败';

  @override
  String get toastActionView => '查看';

  @override
  String get settingsNotificationsSection => '通知';

  @override
  String get settingsNotificationSound => '提示音';

  @override
  String get settingsNotificationSoundInkframe => 'InkFrame 默认';

  @override
  String get settingsNotificationSoundSystem => '系统提示音';

  @override
  String get settingsNotificationSoundCustom => '自定义…';

  @override
  String get settingsNotificationSoundOff => '关闭';

  @override
  String get settingsNotificationSoundPreview => '试听';

  @override
  String get settingsNotificationSoundInkframeHint =>
      '短促的双音提示，只在后台的事情做完时响（生成、导出），你自己刚做的操作不响。';

  @override
  String get settingsNotificationSoundSystemHint =>
      '播放系统的通知声音；换声音、调音量都在系统声音设置里。';

  @override
  String get settingsNotificationSoundCustomHint =>
      '支持 WAV / MP3 / OGG / M4A，不超过 2 MB，只播前 4 秒。文件会复制进数据目录，原文件挪走也没关系。';

  @override
  String get settingsNotificationSoundChooseFile => '选择文件…';

  @override
  String get settingsNotificationSoundReplaceFile => '更换…';

  @override
  String get settingsNotificationSoundNoFile => '还没选文件';

  @override
  String get settingsNotificationSoundTooLarge => '文件超过 2 MB，换一个小一点的。';

  @override
  String get settingsNotificationSoundImportFailed => '这个文件用不了。';

  @override
  String get settingsNotificationSoundFileType => '音频';

  @override
  String get settingsNotificationDwell => '停留时长';

  @override
  String get settingsNotificationDwellStandard => '标准';

  @override
  String get settingsNotificationDwellLong => '加长';

  @override
  String get settingsNotificationDwellNever => '不自动关闭';

  @override
  String durationSeconds(int seconds) {
    return '$seconds 秒';
  }

  @override
  String durationEstimated(String duration) {
    return '~$duration';
  }

  @override
  String get appActionRedo => '重做';

  @override
  String get appActionCut => '剪切';

  @override
  String get appActionCopy => '复制';

  @override
  String get appActionPaste => '粘贴';

  @override
  String get appActionFind => '查找…';

  @override
  String get appActionImportMedia => '导入媒体…';

  @override
  String get appActionNewNote => '便签';

  @override
  String get appActionWrapInLane => '包成泳道';

  @override
  String get appActionFocusNotifications => '通知';

  @override
  String get appActionCommandPalette => '命令面板…';

  @override
  String get appActionReasonComingSoon => '即将推出';

  @override
  String get appActionReasonOpenCanvas => '先打开一个画布';

  @override
  String get appActionReasonSelectNodes => '先选中节点';

  @override
  String get appActionReasonSelectOneConfig => '选中一个配置节点才能生成';

  @override
  String get appActionReasonSelectOneImage => '选中一张图像产物';

  @override
  String get appActionReasonNotInLane => '选中的节点不在泳道里';

  @override
  String get appActionReasonNotInSequence => '选中的节点不在序列里';

  @override
  String get appActionReasonNoVideo => '还没有可导出的视频';

  @override
  String get appActionReasonNoProject => '先打开一个项目';

  @override
  String get appActionReasonSelectOneNode => '只选中一个节点';

  @override
  String canvasCapsuleZoom(int percent) {
    return '缩放 $percent%';
  }

  @override
  String get appActionReasonNoConfigSelected => '产物不能复制，请选中配置节点';

  @override
  String costApprox(String amount) {
    return '约 $amount';
  }

  @override
  String get costUnknown => '价格未知';

  @override
  String costUnknownMore(int count) {
    return '另 $count 个价格未知';
  }

  @override
  String get costBreakdownTitle => '预计';

  @override
  String get costBreakdownDisclaimer => '以服务商账单为准';

  @override
  String costFormulaPerCall(String unit) {
    return '每次 $unit';
  }

  @override
  String costFormulaBatch(String unit, int count, String total) {
    return '批量 $unit × $count = $total';
  }

  @override
  String costFormulaPerSecond(String rate) {
    return '$rate / 秒（1080p）';
  }

  @override
  String costFormulaPerSecondScaled(String rate, String multiplier) {
    return '$rate / 秒（1080p）× $multiplier';
  }

  @override
  String costFormulaPerChar(String perK, String perImage, int count) {
    return '每千字 $perK + 每张 $perImage × $count';
  }

  @override
  String get costUnknownCustom => '自定义接口没有价目';

  @override
  String get costUnknownProvider => '找不到这个服务商';

  @override
  String get costUnknownDuration => '未设时长';

  @override
  String get laneDissolve => '解散泳道（节点留下）';

  @override
  String laneDissolved(String name) {
    return '已解散泳道「$name」';
  }

  @override
  String get laneDissolveFailed => '解散泳道失败';

  @override
  String laneDeletedWithContents(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已删除泳道「$name」和 $count 个节点',
      zero: '已删除泳道「$name」',
    );
    return '$_temp0';
  }

  @override
  String laneDeleteRunningTitle(String name) {
    return '删除泳道「$name」和其中的节点？';
  }

  @override
  String laneDeleteRunningBody(int count) {
    return '$count 个任务正在生成，删除会一并取消，取消的任务撤销不回来。';
  }

  @override
  String get laneDeleteRunningConfirm => '删除并取消任务';

  @override
  String get nodeStatusImported => '导入';

  @override
  String nodeStatusImporting(int percent) {
    return '复制中 $percent%';
  }

  @override
  String canvasHistoryUndoStep(String step) {
    return '撤销 $step';
  }

  @override
  String canvasHistoryRedoStep(String step) {
    return '重做 $step';
  }

  @override
  String canvasHistoryUndone(String step) {
    return '已撤销 · $step';
  }

  @override
  String canvasHistoryRedone(String step) {
    return '已重做 · $step';
  }

  @override
  String get canvasUndoStepGone => '这一步已无法撤销';

  @override
  String get canvasHistoryNothingToUndo => '没有可撤销的操作';

  @override
  String get canvasHistoryNothingToRedo => '没有可重做的操作';

  @override
  String get settingsShortcutCanvasUndo => '撤销';

  @override
  String get settingsShortcutCanvasRedo => '重做';

  @override
  String canvasCommandDeleteNodes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '删除 $count 个节点',
    );
    return '$_temp0';
  }

  @override
  String get canvasCommandDeleteEdge => '删除连线';

  @override
  String canvasCommandMoveNodes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '移动 $count 个节点',
    );
    return '$_temp0';
  }

  @override
  String canvasCommandMoveIntoLane(String lane) {
    return '移入泳道「$lane」';
  }

  @override
  String canvasCommandMoveOutOfLane(String lane) {
    return '移出泳道「$lane」';
  }

  @override
  String canvasMarqueeCount(int count) {
    return '已选 $count';
  }

  @override
  String get referenceBlockNoSelection => '先选中一镜的图像或视频配置';

  @override
  String get referenceBlockNotConfig => '选中这一镜的图像或视频配置';

  @override
  String referenceBlockProviderNoRefs(String provider) {
    return '$provider 不支持参考图，换一个模型再试';
  }

  @override
  String referenceBlockBudgetFull(int max) {
    return '参考图已满 $max / $max';
  }

  @override
  String get referenceAlreadyAttached => '已经是这张';

  @override
  String get referenceTargetGone => '目标已不在画布上';

  @override
  String get referenceImportFailed => '这张参考图导入失败';

  @override
  String get referenceAttachFailed => '参考图连线失败';

  @override
  String get assetsScopeReference => '参考库';

  @override
  String referenceCategoryPose(int count) {
    return '姿势 $count';
  }

  @override
  String referenceCategoryPortrait(int count) {
    return '人像 $count';
  }

  @override
  String referenceCategoryCostume(int count) {
    return '服装 $count';
  }

  @override
  String get referenceAngleAll => '全部视角';

  @override
  String get referenceSearchHint => '搜索：站姿、回眸、短发…';

  @override
  String get referencePickFolder => '选择参考库文件夹';

  @override
  String get referenceChangeFolder => '换文件夹';

  @override
  String get referenceEmptyNoFolder => '选一个已下载的参考库文件夹（ai-pose-gallery-zh）。';

  @override
  String get referenceEmptyNotFound => '这个文件夹里没找到参考库。';

  @override
  String referenceMenuAttachPose(String node) {
    return '当姿势参考 → $node';
  }

  @override
  String referenceMenuAttachPortrait(String node) {
    return '当长相参考 → $node';
  }

  @override
  String referenceMenuAttachCostume(String node) {
    return '当服装参考 → $node';
  }

  @override
  String get referenceMenuPlace => '只放进画布';

  @override
  String get referenceMenuSaveCharacter => '存为角色';

  @override
  String get takeSetCurrent => '设为当前';

  @override
  String get takeCurrentBadge => '当前';

  @override
  String get takePinnedBadge => '固定';

  @override
  String get takeNotAdopted => '未采用';

  @override
  String takeCardCaption(int number, int total) {
    return 'take $number / $total';
  }

  @override
  String takeCardCaptionCurrent(int number, int total) {
    return 'take $number / $total · 当前';
  }

  @override
  String takeCardCaptionNotAdopted(int number, int total) {
    return 'take $number / $total · 未采用';
  }

  @override
  String canvasCommandSetCurrentTake(int number) {
    return '设为当前 · take $number';
  }

  @override
  String jobNotifyStillCurrentTake(int number) {
    return '当前仍是 take $number';
  }
}

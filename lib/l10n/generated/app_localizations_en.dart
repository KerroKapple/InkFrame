// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'InkFrame';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get errorInvalidKey =>
      'API key was rejected by the provider. Update it in Settings → API Keys.';

  @override
  String get errorInsufficientBalance =>
      'Provider account has insufficient balance.';

  @override
  String get errorContentPolicy =>
      'The provider\'s content policy rejected this prompt. Adjust the prompt and try again.';

  @override
  String get errorInvalidParameter =>
      'The provider rejected some generation settings. Adjust resolution, aspect ratio or duration and retry.';

  @override
  String get errorUnresolvedInput =>
      'Generate an image on the connected node or remove the connection.';

  @override
  String get errorUnresolvedInputVideo =>
      'The upstream card is a video, and this input needs an image. Connect an image or remove this connection.';

  @override
  String get errorUnresolvedInputDeleted =>
      'The source was deleted. Remove this connection, or undo the deletion to get the card back.';

  @override
  String get errorNetworkTimeout => 'Network timed out. Please retry.';

  @override
  String get errorNetworkOffline =>
      'Couldn\'t reach the provider. Check your network connection, then retry.';

  @override
  String get errorProviderServer =>
      'The provider service is unavailable. Please retry.';

  @override
  String get errorProviderBusy => 'The provider is busy. Please retry shortly.';

  @override
  String get errorProviderInvalidResponse =>
      'The provider returned an invalid or empty result.';

  @override
  String get errorPollTimeout =>
      'Generation did not complete within the time limit.';

  @override
  String get errorModelRefusal =>
      'Claude declined this request. Rephrase it and try again.';

  @override
  String get errorOutputTruncated =>
      'Claude\'s reply hit the output limit and was cut off. Try again with a shorter task.';

  @override
  String get errorDownloadFailed =>
      'The generated file couldn\'t be downloaded. Check your connection and retry.';

  @override
  String get errorRemoteResultPending =>
      'We could not fetch the result this time. We will try again the next time the app starts.';

  @override
  String get errorLocalIO =>
      'Local disk I/O error. Check space and permissions.';

  @override
  String get errorCancelled => 'Cancelled.';

  @override
  String get errorCancelledOnExit =>
      'Cancelled because the application is exiting.';

  @override
  String get errorUnknown => 'An unknown error occurred.';

  @override
  String get canvasNodeDefaultLabel => 'New Node';

  @override
  String get canvasNodeImageType => 'Image';

  @override
  String get canvasNodeTextType => 'Text';

  @override
  String get canvasNodeVideoType => 'Video';

  @override
  String get canvasNodeShotType => 'Shot';

  @override
  String get canvasLoadFailed => 'Failed to load canvas';

  @override
  String get canvasSampleProjectName => 'Sample Project';

  @override
  String get canvasSampleCanvasName => 'Canvas 1';

  @override
  String get canvasSampleLaneLabel => 'Ink Style';

  @override
  String get canvasSampleNodeLabel => 'First Shot';

  @override
  String get canvasSampleNodePrompt =>
      'A lone boat drifting on a misty river at dawn, distant mountains fading into the fog';

  @override
  String get canvasSampleSecondNodeLabel => 'Second Shot';

  @override
  String get canvasSampleSecondNodePrompt =>
      'A lone traveler in a straw hat on a cliff path, overlooking a river winding through a sea of clouds';

  @override
  String get inspectorTitle => 'Config';

  @override
  String get inspectorPromptLabel => 'Prompt';

  @override
  String get inspectorPromptHint => 'Describe the image you want…';

  @override
  String get inspectorProviderLabel => 'Provider';

  @override
  String get inspectorResolutionLabel => 'Resolution';

  @override
  String get inspectorAspectRatioLabel => 'Aspect ratio';

  @override
  String get inspectorSeedLabel => 'Seed';

  @override
  String get inspectorTextContentLabel => 'Content';

  @override
  String get inspectorTextContentHint =>
      'Write the text that connected nodes will add to their prompt…';

  @override
  String get inspectorResultDimensionsLabel => 'Dimensions';

  @override
  String get inspectorResultLocateSource => 'Locate source node';

  @override
  String get inspectorResultPlay => 'Play';

  @override
  String inspectorResultFrom(String name) {
    return 'from $name';
  }

  @override
  String inspectorResultDeleted(String source) {
    return '$source (deleted)';
  }

  @override
  String inspectorResultImageChanged(String source) {
    return '$source (image changed)';
  }

  @override
  String get inspectorSeedHint => 'Random';

  @override
  String get inspectorNegativePromptLabel => 'Negative prompt';

  @override
  String get inspectorNegativePromptHint => 'What to avoid';

  @override
  String get inspectorBatchLabel => 'Batch size';

  @override
  String get inspectorGenerate => 'Generate';

  @override
  String get inspectorGenerateDisabledEmptyPrompt => 'Write a prompt first';

  @override
  String get inspectorGenerateDisabledNoKey => 'Configure API key in Settings';

  @override
  String get inspectorStatusSubmitting => 'Submitting…';

  @override
  String get inspectorStatusRunning => 'Generating…';

  @override
  String inspectorStatusRunningWithProgress(int percent) {
    return 'Generating… $percent%';
  }

  @override
  String get inspectorStatusErrorTitle => 'Generation failed';

  @override
  String get inspectorRetry => 'Retry';

  @override
  String get inspectorAutoSaveRetrying => 'Couldn\'t save — retrying…';

  @override
  String inspectorAutoSaveFailed(String reason) {
    return 'Changes not saved: $reason';
  }

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsApiKeysSection => 'API keys';

  @override
  String get settingsApiKeysHint =>
      'Keys live in the macOS Keychain / Windows Credential Manager — never in the database, never exported with a project.';

  @override
  String get settingsApiKeyPlaceholder => 'sk-...';

  @override
  String get settingsApiKeySave => 'Save';

  @override
  String get settingsApiKeyClear => 'Clear';

  @override
  String get settingsApiKeySet => 'Set';

  @override
  String get settingsApiKeyNotSet => 'Not set';

  @override
  String get settingsApiKeySaved => 'Saved';

  @override
  String get settingsApiKeySavedUnverified =>
      'Saved. The key couldn\'t be verified right now (network or service issue) — it will be checked on first use.';

  @override
  String get settingsApiKeyRejectedInvalid =>
      'The provider rejected this key as invalid. It was not saved.';

  @override
  String get settingsApiKeyRejectedQuota =>
      'The key is accepted but the account balance is insufficient. It was not saved — top up the account; replacing the key will not help.';

  @override
  String get settingsApiKeyRejectedPolicy =>
      'The provider blocked the check on content-policy grounds. The key was not saved.';

  @override
  String get settingsApiKeyCleared => 'Cleared';

  @override
  String get settingsCustomProvidersSection => 'Custom Providers';

  @override
  String get settingsCustomProvidersHint =>
      'OpenAI-compatible endpoints, stored in custom_providers.json. API keys stay in secure storage. Changes take effect after restart.';

  @override
  String get settingsCustomProvidersEmpty => 'No custom providers yet';

  @override
  String get settingsCustomProvidersAdd => 'Add custom provider…';

  @override
  String get settingsCustomProvidersRestartNotice =>
      'Changes saved — restart InkFrame to apply';

  @override
  String get settingsCustomProviderAddTitle => 'Add custom provider';

  @override
  String get settingsCustomProviderEditTitle => 'Edit custom provider';

  @override
  String get settingsCustomProviderFieldId => 'ID';

  @override
  String get settingsCustomProviderFieldDisplayName => 'Display name';

  @override
  String get settingsCustomProviderFieldTemplate => 'Template';

  @override
  String get settingsCustomProviderFieldBaseUrl => 'Base URL';

  @override
  String get settingsCustomProviderFieldModelId => 'Model ID';

  @override
  String get settingsCustomProviderSave => 'Save';

  @override
  String get settingsCustomProviderErrorRequired => 'Required';

  @override
  String get settingsCustomProviderErrorInvalidId =>
      'Letters, digits, - and _ only; must start with a letter or digit';

  @override
  String get settingsCustomProviderErrorDuplicateId =>
      'This ID is already in use';

  @override
  String get settingsCustomProviderErrorReservedId =>
      'Conflicts with a built-in provider';

  @override
  String get settingsCustomProviderErrorInvalidBaseUrl =>
      'Absolute http(s) URL without query, fragment or credentials';

  @override
  String get settingsCustomProviderDeleteTitle => 'Delete provider?';

  @override
  String settingsCustomProviderDeleteBody(String name) {
    return '\"$name\" will be removed from the config file. Its API key in secure storage is not deleted.';
  }

  @override
  String get settingsCustomProviderDeleteConfirm => 'Delete';

  @override
  String get settingsCustomProviderSaveFailed =>
      'Couldn\'t save. If custom_providers.json is corrupted, fix or remove it and retry.';

  @override
  String get settingsCustomProviderLoadFailed =>
      'Couldn\'t read custom_providers.json. If it\'s corrupted, fix or remove it and retry.';

  @override
  String get settingsThemeSection => 'Theme';

  @override
  String get settingsCanvasSection => 'Canvas';

  @override
  String get settingsCanvasEdgeColor => 'Connection line color';

  @override
  String get settingsCanvasCardColor => 'Card color';

  @override
  String get settingsCanvasColorDefault => 'Theme default';

  @override
  String get settingsThemeDark => 'Dark';

  @override
  String get settingsThemeLight => 'Light';

  @override
  String get settingsThemeHighContrast => 'High contrast';

  @override
  String get settingsThemeTextScale => 'Text size';

  @override
  String get settingsLanguageSection => 'Language';

  @override
  String get settingsLanguageEn => 'English';

  @override
  String get settingsLanguageZh => '中文';

  @override
  String get settingsStorageSection => 'Storage';

  @override
  String get settingsStorageReadOnlyHint =>
      'Database location is fixed in this release. Changing it requires a migration not yet implemented.';

  @override
  String get settingsStorageDatabasePathLabel => 'Database directory';

  @override
  String get settingsStorageCopyPath => 'Copy path';

  @override
  String get settingsStoragePathCopied => 'Path copied to clipboard';

  @override
  String get settingsBackupSection => 'Backups & restore';

  @override
  String get settingsBackupHint =>
      'Daily cold backups of your local database — the last 7 are kept. Restore replaces the database only — media files on disk stay as-is.';

  @override
  String get settingsBackupNow => 'Back up now';

  @override
  String get settingsBackupDone => 'Backup created';

  @override
  String get settingsBackupNoBinaries =>
      'Bundled PostgreSQL tools not found — reinstall InkFrame to restore them';

  @override
  String get settingsBackupFailed =>
      'Backup failed — see the log folder for details';

  @override
  String get settingsBackupTimedOut =>
      'Backup took too long and was stopped — your database may be very large or the disk slow, so retrying right away will likely time out again';

  @override
  String get settingsBackupsEmpty => 'No backups yet';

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
  String get settingsBackupKindDaily => 'Daily';

  @override
  String get settingsBackupKindManual => 'Manual';

  @override
  String get settingsBackupKindPreRestore => 'Pre-restore';

  @override
  String get settingsRestore => 'Restore';

  @override
  String get restoreConfirmTitle => 'Restore from backup?';

  @override
  String restoreConfirmBody(String file, DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat(
      'yyyy-MM-dd HH:mm',
      localeName,
    );
    final String dateString = dateDateFormat.format(date);

    return 'Replace current data with \"$file\" ($dateString)? We\'ll try to create a safety backup first. Running generations will be cancelled, and you\'ll be returned to the home screen. Media files on disk are not rolled back.';
  }

  @override
  String get restoreDone => 'Restore complete';

  @override
  String get restoreFailed => 'Restore failed — your data was not changed';

  @override
  String get restoreFailedTimedOut =>
      'Restore took too long and was stopped — your data was not changed. The backup may be very large or the disk slow, so retrying right away will likely time out again';

  @override
  String get restoreFailedCorrupt => 'Backup file failed verification';

  @override
  String get restoreFailedVersionNewer =>
      'This backup was made by a newer version of InkFrame';

  @override
  String get restoreAbortedPreBackup =>
      'Safety backup failed — restore cancelled';

  @override
  String get restoreInProgress => 'Restoring…';

  @override
  String get startupErrorRestoreLatest => 'Restore latest backup';

  @override
  String get startupErrorDbAuthFailed =>
      'Couldn\'t sign in to the local database: the saved database password doesn\'t match. This usually means the system credential store was cleared, or this data folder came from another computer. Your data is still on disk.';

  @override
  String get startupErrorDbNewerThanApp =>
      'This database was created by a newer version of InkFrame, and this version can\'t open it. To protect your data, older versions never modify a newer database. Please install the latest InkFrame.';

  @override
  String get startupErrorDbMigrationFailed =>
      'Updating the database structure failed. The failed step was rolled back, so your data is intact. Please send the logs in the log folder to the developers.';

  @override
  String get settingsDiagnosticsSection => 'Diagnostics';

  @override
  String get settingsDiagnosticsHint =>
      'Logs and configuration for bug reports — API keys are never included.';

  @override
  String get settingsOpenLogDir => 'Open log folder';

  @override
  String get settingsExportDiagnostics => 'Export diagnostics…';

  @override
  String get settingsDiagnosticsExported => 'Diagnostics exported';

  @override
  String get settingsDiagnosticsExportFailed =>
      'Export failed — see the log folder for details';

  @override
  String get settingsAboutSection => 'About';

  @override
  String get settingsAboutAppNameLabel => 'Application';

  @override
  String get settingsAboutVersionLabel => 'Version';

  @override
  String get settingsAboutSecureStorageLabel => 'Secure storage';

  @override
  String get settingsAboutSecureStorageProbing => 'Checking…';

  @override
  String settingsAboutSecureStorageAvailable(String backend) {
    return 'Available ($backend)';
  }

  @override
  String settingsAboutSecureStorageUnavailable(String reason) {
    return 'Unavailable: $reason';
  }

  @override
  String get settingsAboutFfmpegLabel => 'Video export (ffmpeg)';

  @override
  String get settingsAboutFfmpegProbing => 'Checking…';

  @override
  String settingsAboutFfmpegAvailable(String path) {
    return 'Available ($path)';
  }

  @override
  String get settingsAboutFfmpegAvailableOnPath => 'Available (found on PATH)';

  @override
  String get settingsAboutFfmpegMissingWindows =>
      'Not found — video export is disabled. Install via winget (winget install ffmpeg), or set the INKFRAME_FFMPEG environment variable to a custom location';

  @override
  String get settingsAboutFfmpegMissingMac =>
      'Not found — video export is disabled. Install via Homebrew (brew install ffmpeg), or set the INKFRAME_FFMPEG environment variable to a custom location';

  @override
  String get settingsAboutLicensesButton => 'Open-source licenses';

  @override
  String get settingsAboutLegalese =>
      'InkFrame is released under the MIT license. Bundled components keep their own licenses: libmpv and FFmpeg (LGPL-2.1), PostgreSQL (PostgreSQL License), and the JetBrains Mono font (SIL OFL 1.1).';

  @override
  String get settingsAboutUpdateCheckButton => 'Check for updates';

  @override
  String get settingsAboutUpdateChecking => 'Checking for updates…';

  @override
  String get settingsAboutUpdateUpToDate => 'You\'re on the latest version';

  @override
  String settingsAboutUpdateAvailable(String version) {
    return 'New version $version available';
  }

  @override
  String get settingsAboutUpdateViewRelease => 'View release';

  @override
  String get settingsAboutUpdateCheckFailed => 'Couldn\'t check for updates';

  @override
  String get settingsAboutUpdateOpenFailed => 'Couldn\'t open the release page';

  @override
  String get settingsAboutUpdateAutoCheckLabel =>
      'Check for updates at startup';

  @override
  String get shellKeepLastCanvasTitle => 'Open last canvas on startup';

  @override
  String get shellKeepLastCanvasSubtitle =>
      'Reopen the canvas you were last working on when InkFrame starts. Turning this off keeps the record — switch it back on to return to the same canvas.';

  @override
  String get generationMissingKey => 'API key is missing';

  @override
  String generationInvalidConfig(String reason) {
    return 'Invalid configuration: $reason';
  }

  @override
  String get generationProviderNotRegistered => 'Provider not registered';

  @override
  String get resultNodePending => 'Waiting for generation';

  @override
  String get nodeStatusReady => 'Ready';

  @override
  String get nodeStatusDraft => 'Draft';

  @override
  String get nodeStatusDone => 'Done';

  @override
  String get nodeStatusPending => 'Pending';

  @override
  String get resultNodeImageMissing => 'Image file missing';

  @override
  String get linkModeStart => 'Start link';

  @override
  String get linkModeHint =>
      'Tap a target node to link, or tap empty space to cancel';

  @override
  String get linkCreated => 'Link created';

  @override
  String get linkAlreadyExists => 'Link already exists';

  @override
  String get linkSelfNotAllowed => 'Cannot link a node to itself';

  @override
  String get linkCreateFailed => 'Failed to create link';

  @override
  String get nodeDelete => 'Delete node';

  @override
  String get nodeDeleted => 'Node deleted';

  @override
  String nodesDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nodes deleted',
      one: '$count node deleted',
    );
    return '$_temp0';
  }

  @override
  String get nodeDeleteFailed => 'Failed to delete node';

  @override
  String get edgeDeleteFailed => 'Failed to delete link';

  @override
  String get nodeMoveFailed => 'Failed to move node';

  @override
  String canvasNodeJoinedLane(String lane) {
    return 'Moved into lane “$lane”';
  }

  @override
  String canvasNodeLeftLane(String lane) {
    return 'Moved out of lane “$lane”';
  }

  @override
  String get edgeDeleted => 'Link deleted';

  @override
  String get undoFailed => 'Couldn\'t undo';

  @override
  String get inspectorInputsLabel => 'Inputs';

  @override
  String get inspectorInputsEmpty => 'No input connections';

  @override
  String get inspectorInputNoImage => 'No finished image yet';

  @override
  String get inspectorInputVideo => 'Source is a video';

  @override
  String get inspectorInputDeleted => 'Source deleted';

  @override
  String get inspectorInputUnused => 'Not used by this model';

  @override
  String get inspectorRoleReference => 'Reference';

  @override
  String get inspectorRoleFirstFrame => 'First frame';

  @override
  String get inspectorRoleLastFrame => 'Last frame';

  @override
  String get canvasEdgeLabelReference => 'Reference';

  @override
  String get inspectorRemoveInput => 'Remove input';

  @override
  String inspectorInputsLabelCounted(int count, int max) {
    return 'Inputs ($count/$max)';
  }

  @override
  String inspectorInputsOverLimit(int max) {
    return 'Exceeds provider limit ($max); extra reference images are ignored';
  }

  @override
  String get inspectorPresetsSaveFailed => 'Failed to save preset';

  @override
  String get inspectorCharactersImportFailed => 'Failed to import character';

  @override
  String get inspectorCharactersLabel => 'Characters';

  @override
  String get inspectorCharactersEmpty => 'No characters yet';

  @override
  String get inspectorCharactersUnsupported =>
      'This model ignores reference images';

  @override
  String inspectorCharactersOverLimit(int requested, int max, String names) {
    return 'Reference images over limit ($requested/$max); these characters won\'t be fully used: $names';
  }

  @override
  String get inspectorCharactersSaveFromReference =>
      'Save reference as character';

  @override
  String inspectorCharactersSaveFromReferenceHint(String source) {
    return 'Saves the image from “$source” as a new character';
  }

  @override
  String get inspectorCharactersSaveFromReferenceDisabled =>
      'Connect an image node to this node first';

  @override
  String get inspectorCharactersImportFile => 'Import image file';

  @override
  String get inspectorCharactersDialogTitle => 'New character';

  @override
  String get inspectorCharactersNameHint => 'Character name';

  @override
  String get inspectorCharactersSave => 'Save';

  @override
  String get inspectorPresetsLabel => 'Prompt presets';

  @override
  String get inspectorPresetsEmpty => 'No presets yet';

  @override
  String get inspectorPresetsSaveCurrent => 'Save current as preset';

  @override
  String get inspectorPresetsDialogTitle => 'New preset';

  @override
  String get inspectorPresetsNameHint => 'Preset name';

  @override
  String get batchResultsLabel => 'Batch results';

  @override
  String get inspectorShotNotesLabel => 'Shot notes';

  @override
  String get inspectorShotNotesHint =>
      'Describe this shot (camera, action, mood)…';

  @override
  String get inspectorShotGenerateImage => 'Generate image from notes';

  @override
  String get inspectorShotGenerateVideo => 'Generate video from notes';

  @override
  String get inspectorShotLinkFailed => 'Image node added, but linking failed';

  @override
  String get inspectorShotDurationLabel => 'Intended duration';

  @override
  String get inspectorShotCameraLabel => 'Intended camera movement';

  @override
  String get inspectorShotParamUnset => 'Not set';

  @override
  String get inspectorShotParamHint =>
      'Recorded as intent — the provider you pick when generating decides what is actually supported.';

  @override
  String get sequencePreviewTitle => 'Sequence preview';

  @override
  String get sequencePreviewDisabledTooltip =>
      'Link shots with narrative edges to preview a sequence';

  @override
  String get sequencePreviewEmpty => 'Nothing to preview yet';

  @override
  String get sequencePreviewNoArtifact => 'Not generated yet';

  @override
  String sequencePreviewShotCounter(int index, int total) {
    return 'Shot $index of $total';
  }

  @override
  String get sequencePreviewPrevious => 'Previous shot';

  @override
  String get sequencePreviewNext => 'Next shot';

  @override
  String get sequencePreviewReplay => 'Replay from the start';

  @override
  String get sequencePreviewMissingFile => 'File is missing';

  @override
  String get canvasAddImageNode => 'Add image node';

  @override
  String get canvasAddVideoNode => 'Add video node';

  @override
  String get canvasAddShotNode => 'Add shot node';

  @override
  String get canvasAddNodeFailed => 'Failed to add node';

  @override
  String get inspectorVideoPromptLabel => 'Video prompt';

  @override
  String get inspectorVideoDurationLabel => 'Duration (seconds)';

  @override
  String inspectorVideoDurationOption(int seconds) {
    return '${seconds}s';
  }

  @override
  String get inspectorVideoCameraLabel => 'Camera movement';

  @override
  String get cameraStatic => 'Static';

  @override
  String get cameraPushIn => 'Dolly in';

  @override
  String get cameraPullOut => 'Dolly out';

  @override
  String get cameraPanLeft => 'Pan left';

  @override
  String get cameraPanRight => 'Pan right';

  @override
  String get cameraTiltUp => 'Tilt up';

  @override
  String get cameraTiltDown => 'Tilt down';

  @override
  String get cameraTruckLeft => 'Truck left';

  @override
  String get cameraTruckRight => 'Truck right';

  @override
  String get cameraTracking => 'Tracking';

  @override
  String get cameraPedestalUp => 'Pedestal up';

  @override
  String get cameraPedestalDown => 'Pedestal down';

  @override
  String get cameraOrbit => 'Arc';

  @override
  String get inspectorShotSizeLabel => 'Shot size';

  @override
  String get inspectorCameraAngleLabel => 'Camera angle';

  @override
  String get inspectorMotionStrengthLabel => 'Motion strength';

  @override
  String get inspectorFocalLengthLabel => 'Focal length';

  @override
  String get inspectorShotLanguageUnset => 'Not set';

  @override
  String get shotSizeExtremeLongShot => 'Extreme long shot ELS';

  @override
  String get shotSizeLongShot => 'Long shot LS';

  @override
  String get shotSizeMediumShot => 'Medium shot MS';

  @override
  String get shotSizeMediumCloseUp => 'Medium close-up MCU';

  @override
  String get shotSizeCloseUp => 'Close-up CU';

  @override
  String get shotSizeExtremeCloseUp => 'Extreme close-up ECU';

  @override
  String get cameraAngleEyeLevel => 'Eye level';

  @override
  String get cameraAngleHigh => 'High angle';

  @override
  String get cameraAngleLow => 'Low angle';

  @override
  String get cameraAngleBirdsEye => 'Bird\'s eye';

  @override
  String get cameraAngleDutch => 'Dutch angle';

  @override
  String focalLengthMm(int mm) {
    return '${mm}mm';
  }

  @override
  String get galleryParamShotLanguage => 'Shot language';

  @override
  String get inspectorVideoModeAuto => 'Mode: auto-detected from inputs';

  @override
  String get inspectorVideoGenerateDisabledEmptyPrompt =>
      'Write a prompt first';

  @override
  String get inspectorVideoGenerateDisabledNoKey =>
      'Configure API key in Settings';

  @override
  String get inspectorVideoGenerate => 'Generate video';

  @override
  String get lightboxClose => 'Close';

  @override
  String get lightboxPlayPause => 'Play / Pause';

  @override
  String get studioDefaultName => 'My Studio';

  @override
  String get studioRecentProjects => 'Recent Projects';

  @override
  String get studioNewProject => 'New Project';

  @override
  String get studioLibrary => 'LIBRARY';

  @override
  String get studioLibraryProjects => 'Projects';

  @override
  String get studioEmptyTitle => 'No projects yet';

  @override
  String get studioEmptySubtitle =>
      'Create your first project to start building storyboards.';

  @override
  String get studioErrorTitle => 'Failed to load projects';

  @override
  String get studioErrorRetry => 'Retry';

  @override
  String get studioOpenSettings => 'Open settings';

  @override
  String get studioNewProjectDialogTitle => 'Create new project';

  @override
  String get studioNewProjectNameLabel => 'Project name';

  @override
  String get studioNewProjectNameHint => 'e.g. Sunset Heist';

  @override
  String get studioNewProjectErrorEmpty => 'Project name is required';

  @override
  String get studioNewProjectErrorTooLong =>
      'Project name must be 60 characters or fewer';

  @override
  String get studioNewProjectErrorDuplicate =>
      'A project with this name already exists';

  @override
  String get studioNewProjectFailed => 'Failed to create project';

  @override
  String get studioCreate => 'Create';

  @override
  String get studioRenameProject => 'Rename project';

  @override
  String get studioRename => 'Rename';

  @override
  String get studioRenameFailed => 'Failed to rename project';

  @override
  String get studioDeleteProject => 'Delete project';

  @override
  String get studioDelete => 'Delete';

  @override
  String get studioDeleteConfirmTitle => 'Delete project?';

  @override
  String get studioDeleteConfirmBody =>
      'The project and its canvases will be moved out of your library.';

  @override
  String get studioDeleteFailed => 'Failed to delete project';

  @override
  String get studioManageCanvases => 'Manage canvases';

  @override
  String get studioExportProject => 'Export project…';

  @override
  String get studioExportProjectDone => 'Project exported';

  @override
  String get studioExportProjectFailed => 'Failed to export project';

  @override
  String get studioImportProject => 'Import project…';

  @override
  String get importInProgress => 'Importing…';

  @override
  String get importDone => 'Project imported';

  @override
  String get importFailedFormat => 'Not an InkFrame project archive';

  @override
  String get importFailedVersionNewer =>
      'This archive was made by a newer version of InkFrame';

  @override
  String get importFailedCorrupt => 'Archive failed verification';

  @override
  String get importFailed => 'Import failed';

  @override
  String get studioTrash => 'Trash';

  @override
  String get studioTrashEmpty => 'Trash is empty';

  @override
  String get studioRestore => 'Restore';

  @override
  String studioTrashDeletedAt(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat(
      'yyyy-MM-dd HH:mm',
      localeName,
    );
    final String dateString = dateDateFormat.format(date);

    return 'Deleted $dateString';
  }

  @override
  String get studioRestoreFailed => 'Couldn\'t restore';

  @override
  String get studioRenameCanvas => 'Rename canvas';

  @override
  String get studioRenameCanvasFailed => 'Failed to rename canvas';

  @override
  String get studioCanvasDeleteConfirmTitle => 'Delete canvas?';

  @override
  String get studioCanvasDeleteConfirmBody =>
      'The canvas will be removed from this project.';

  @override
  String get studioDeleteCanvasFailed => 'Failed to delete canvas';

  @override
  String get studioNoCanvases => 'No canvases in this project';

  @override
  String get commonClose => 'Close';

  @override
  String get commonUndo => 'Undo';

  @override
  String get studioProjectMenuTooltip => 'Project options';

  @override
  String studioProjectMetaLine(DateTime date, int count) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMM(localeName);
    final String dateString = dateDateFormat.format(date);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canvases',
      one: '1 canvas',
    );
    return '$dateString · $_temp0';
  }

  @override
  String get canvasDefaultName => 'Untitled Canvas';

  @override
  String get studioOpenCanvasFailed => 'Couldn\'t open canvas';

  @override
  String get studioNoKeyBannerText =>
      'No provider API key configured — generation needs one.';

  @override
  String get studioNoKeyBannerAction => 'Configure in Settings';

  @override
  String get studioCreateSampleProject => 'Create sample project';

  @override
  String get studioCreateSampleFailed => 'Couldn\'t create sample project';

  @override
  String get onboardingTitle => 'Welcome to InkFrame';

  @override
  String get onboardingTabWelcome => 'Welcome';

  @override
  String get onboardingTabKeys => 'Set up a key';

  @override
  String get onboardingTabFirstProject => 'First project';

  @override
  String get onboardingSkip => 'Skip';

  @override
  String get onboardingNext => 'Next';

  @override
  String get onboardingStartEmpty => 'Start empty';

  @override
  String get onboardingFooterHint =>
      'All of this can be changed later in Settings.';

  @override
  String get onboardingKeysTitle => 'Set up one API key';

  @override
  String get onboardingKeysBody =>
      'InkFrame uses your own API keys (BYOK) at no markup. One key is enough to get started — add the rest any time in Settings.';

  @override
  String get onboardingKeyLabel => 'API Key';

  @override
  String get onboardingKeyVerify => 'Verify';

  @override
  String onboardingKeyVerified(String store) {
    return 'Verified · written to $store';
  }

  @override
  String onboardingProviderComingSoon(String name) {
    return '$name (coming soon)';
  }

  @override
  String get onboardingProviderGemini => 'Google Gemini';

  @override
  String get onboardingProviderGeminiNote =>
      'Available worldwide, fastest way to a verified key';

  @override
  String get onboardingProviderFal => 'fal.ai';

  @override
  String get onboardingProviderFalNote =>
      'Images and video in one place, widest model range';

  @override
  String get onboardingProviderDashscope => 'DashScope (Alibaba)';

  @override
  String get onboardingProviderDashscopeNote =>
      'Direct access inside mainland China, Kling and Wanx';

  @override
  String get onboardingRegionGlobal => 'Global';

  @override
  String get onboardingRegionChina => 'China';

  @override
  String get onboardingStepSampleTitle => 'Start creating';

  @override
  String get onboardingStepSampleBody =>
      'Create a sample project to explore the canvas, or start from an empty Studio.';

  @override
  String get canvasEmptyTitle => 'This canvas is empty';

  @override
  String get canvasEmptySubtitle =>
      'Add your first node to start storyboarding.';

  @override
  String get canvasEmptyAddImage => 'Add image node';

  @override
  String get canvasEmptyAddVideo => 'Add video node';

  @override
  String get canvasEmptyAddShot => 'Add shot node';

  @override
  String canvasSelectionCount(int count) {
    return '$count selected';
  }

  @override
  String get canvasRenderQueueStatusQueued => 'Queued';

  @override
  String get canvasRenderQueueCancel => 'Cancel job';

  @override
  String get windowMinimize => 'Minimize';

  @override
  String get windowMaximize => 'Maximize';

  @override
  String get windowClose => 'Close';

  @override
  String get closeAppTitle => 'Close InkFrame?';

  @override
  String closeAppWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count generations',
      one: '1 generation',
    );
    return 'You will lose $_temp0. You may have already been charged.';
  }

  @override
  String get closeAppKeepOpen => 'Keep open';

  @override
  String get closeAppAnyway => 'Close anyway';

  @override
  String get laneAdd => 'Add lane';

  @override
  String get laneNewTitle => 'New lane';

  @override
  String get laneEditTitle => 'Edit lane';

  @override
  String get laneNameLabel => 'Name';

  @override
  String get laneNameHint => 'Lane name';

  @override
  String get laneStyleLabel => 'Style prompt';

  @override
  String get laneStyleHint => 'e.g. warm sunset lighting, candlelit';

  @override
  String get laneTintLabel => 'Tint';

  @override
  String get laneTintAuto => 'Auto';

  @override
  String get laneDialogSave => 'Save';

  @override
  String get laneDialogCancel => 'Cancel';

  @override
  String get laneDirectionToggle => 'Toggle lane direction';

  @override
  String get laneDirectionUnavailable =>
      'Couldn\'t read the lane direction — switching is off until the canvas reloads';

  @override
  String get laneUntitled => 'Untitled lane';

  @override
  String get laneCreateFailed => 'Failed to create lane';

  @override
  String get laneUpdateFailed => 'Failed to update lane';

  @override
  String get laneDeleteFailed => 'Failed to delete lane';

  @override
  String get laneCollapse => 'Collapse lane';

  @override
  String get laneExpand => 'Expand lane';

  @override
  String get laneCollapsedTag => 'Collapsed';

  @override
  String laneInherits(String lane) {
    return 'Inherits $lane';
  }

  @override
  String get laneStyleNote =>
      'Prepended automatically when nodes in this lane generate. Prompts are the model contract — keep them in English.';

  @override
  String laneTintAutoHit(String keywords, String hex) {
    return 'Auto picks from the prompt — matched “$keywords” → $hex.';
  }

  @override
  String get laneTintAutoMiss =>
      'Auto picks from the prompt — no keyword matched, no tint is drawn.';

  @override
  String get lanePreviewLabel => 'Preview';

  @override
  String get laneDialogThicknessNote =>
      'Thickness is not set here — drag the divider.';

  @override
  String get laneDirectionHorizontal => 'Horizontal';

  @override
  String get laneDirectionVertical => 'Vertical';

  @override
  String get inspectorPromptPreviewLabel => 'Final prompt preview';

  @override
  String get inspectorIgnoreLaneStyle => 'Ignore lane style';

  @override
  String get baseStyleEditTooltip => 'Base style';

  @override
  String get baseStyleEditTitle => 'Project base style';

  @override
  String get baseStylePrefixLabel => 'Prefix (prepended to every prompt)';

  @override
  String get baseStylePrefixHint => 'e.g. cinematic film still';

  @override
  String get baseStyleSuffixLabel => 'Suffix (appended to every prompt)';

  @override
  String get baseStyleSuffixHint => 'e.g. 8k, highly detailed';

  @override
  String get baseStylePresetsLabel => 'Presets';

  @override
  String get baseStylePresetCinematic => 'Cinematic';

  @override
  String get baseStylePresetAnime => 'Anime';

  @override
  String get baseStylePresetGhibli => 'Ghibli';

  @override
  String get baseStylePresetCyberpunk => 'Cyberpunk';

  @override
  String get baseStylePresetInkwash => 'Ink wash';

  @override
  String get baseStylePresetPhoto => 'Photographic';

  @override
  String get baseStylePreset3d => '3D animation';

  @override
  String get baseStyleUpdateFailed => 'Failed to update base style';

  @override
  String get commonRetry => 'Retry';

  @override
  String get galleryEntryLabel => 'Gallery';

  @override
  String get galleryEmptyTitle => 'No generated assets yet';

  @override
  String get galleryEmptySubtitle =>
      'Images and videos generated on this project\'s canvases will appear here.';

  @override
  String get galleryLoadFailed => 'Failed to load gallery';

  @override
  String get galleryFilterAll => 'All';

  @override
  String get galleryFilterCanvasAll => 'All canvases';

  @override
  String get gallerySearchHint => 'Search canvas name…';

  @override
  String get galleryFilterClear => 'Clear filters';

  @override
  String get galleryFilterNoMatches => 'No results match the current filters';

  @override
  String get gallerySaveAsCharacter => 'Save as character';

  @override
  String get gallerySavedAsCharacter => 'Character saved';

  @override
  String get galleryKindImage => 'Image';

  @override
  String get galleryKindVideo => 'Video';

  @override
  String get galleryFilterActiveChip => 'Filters active';

  @override
  String galleryItemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count assets',
      one: '1 asset',
      zero: 'No assets',
    );
    return '$_temp0';
  }

  @override
  String get exportVideoLabel => 'Export video';

  @override
  String get exportVideoReadyTooltip =>
      'Join the video shots on this canvas into one mp4, in narrative-chain order';

  @override
  String get exportVideoNoResultsTooltip =>
      'No video results on this canvas yet';

  @override
  String get exportVideoNoProjectTooltip =>
      'No project context — reopen this canvas from Studio';

  @override
  String get exportVideoDialogTitle => 'Export video';

  @override
  String get exportVideoDialogHint =>
      'Selected clips are joined in list order. Re-runs of the same shot are listed too — only the current take of each is selected.';

  @override
  String get exportVideoOutputNameLabel => 'Output file name (optional)';

  @override
  String get exportVideoOutputNameHint => 'Leave empty for a timestamped name';

  @override
  String get exportVideoInvalidName =>
      'File name cannot contain \\ / : * ? \" < > |, \'..\', control characters, or reserved device names';

  @override
  String get exportVideoOverwriteWarning =>
      'A file with this name already exists — exporting will overwrite it.';

  @override
  String get exportVideoCancelExport => 'Cancel export';

  @override
  String get exportVideoOlderTake => 'Earlier take';

  @override
  String get exportVideoAlternateTake => 'Alternate for this shot';

  @override
  String get exportVideoMoveUp => 'Move up';

  @override
  String get exportVideoMoveDown => 'Move down';

  @override
  String get exportVideoStart => 'Export';

  @override
  String exportVideoSuccess(String path) {
    return 'Exported to $path';
  }

  @override
  String get exportVideoCopyPath => 'Copy path';

  @override
  String get exportVideoPathCopied => 'Path copied to clipboard';

  @override
  String get exportVideoFfmpegMissing =>
      'ffmpeg not found — install it and retry (set the INKFRAME_FFMPEG environment variable to use a custom location)';

  @override
  String exportVideoOutputReplaceFailed(String name) {
    return 'Couldn\'t replace the existing video — it may be open in a video player. Your render is safe as $name: close that app and export again, or rename it to .mp4 yourself.';
  }

  @override
  String get startupErrorTitle => 'InkFrame couldn\'t start';

  @override
  String get startupErrorBody =>
      'The embedded database failed to start or upgrade. Your projects on disk are safe. Review the logs below, then retry.';

  @override
  String get startupErrorLogPathLabel => 'Log directory';

  @override
  String get startupErrorOpenLogDir => 'Open log directory';

  @override
  String get commandPaletteTooltip => 'Command palette';

  @override
  String get commandPaletteEntryPlaceholder =>
      'Search projects, nodes, outputs…';

  @override
  String get commandPaletteSearchHint => 'Type a command…';

  @override
  String get commandPaletteNoResults => 'No matching commands';

  @override
  String get commandBackToStudio => 'Back to Studio';

  @override
  String get canvasAddImportScript => 'Import script…';

  @override
  String get canvasEmptyImportScript => 'Import script';

  @override
  String get scriptImportTitle => 'Import script';

  @override
  String get scriptImportHint =>
      'Paste your script. Each shot becomes a node, chained in order.';

  @override
  String get scriptImportStrategyLabel => 'Split by';

  @override
  String get scriptImportStrategyBlankLine => 'Blank line';

  @override
  String get scriptImportStrategyPerLine => 'Every line';

  @override
  String get scriptImportPreviewLabel => 'Preview';

  @override
  String get scriptImportPreviewEmpty => 'Nothing to import yet.';

  @override
  String scriptImportShotCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count shots',
      one: '1 shot',
    );
    return '$_temp0';
  }

  @override
  String scriptImportConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Create $count shots',
      one: 'Create 1 shot',
      zero: 'Create shots',
    );
    return '$_temp0';
  }

  @override
  String scriptImportDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count shots added to the canvas',
      one: '1 shot added to the canvas',
    );
    return '$_temp0';
  }

  @override
  String get scriptImportFailed =>
      'Couldn\'t import the script. Nothing was added to the canvas.';

  @override
  String get scriptImportStrategyAi => 'AI split';

  @override
  String get scriptImportAiNeedsKey =>
      'Add a Claude API key in Settings › API keys to use AI split.';

  @override
  String get scriptImportAiIntro =>
      'Claude reads the script and proposes shots with framing, camera move and duration. Nothing is added to the canvas until you create the shots.';

  @override
  String get scriptImportAiStart => 'Start split';

  @override
  String get scriptImportAiRunning => 'Splitting the script…';

  @override
  String get scriptImportAiStop => 'Stop';

  @override
  String get scriptImportAiRetry => 'Try again';

  @override
  String scriptImportAiFailed(String reason) {
    return 'Split failed: $reason';
  }

  @override
  String get scriptImportAiStale =>
      'The script changed after this split. Split again to create shots.';

  @override
  String get scriptImportAiResplit => 'Split again';

  @override
  String get scriptImportAiFeedbackHint => 'What should change? (optional)';

  @override
  String get scriptImportAiSettingLabel => 'Detected language and setting';

  @override
  String get scriptImportAiLanguage => 'Language';

  @override
  String get scriptImportAiEra => 'Era';

  @override
  String get scriptImportAiRegion => 'Region';

  @override
  String get scriptImportAiCulture => 'Culture';

  @override
  String get scriptImportAiArtStyle => 'Art style';

  @override
  String scriptImportAiUsage(int tokens, String cost) {
    final intl.NumberFormat tokensNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String tokensString = tokensNumberFormat.format(tokens);

    return '$tokensString tokens · about $cost';
  }

  @override
  String get inspectorGroupModel => 'Model';

  @override
  String get inspectorGroupKeyframes => 'Keyframes';

  @override
  String get inspectorGroupCamera => 'Camera';

  @override
  String get inspectorGroupShot => 'Shot';

  @override
  String get inspectorEstimatedCostLabel => 'Est. cost';

  @override
  String get inspectorCameraUnsupported =>
      'This provider has no camera-movement control';

  @override
  String renderQueueConcurrency(int count) {
    return 'Concurrency $count';
  }

  @override
  String get renderQueueLocate => 'Locate';

  @override
  String get canvasToolSelect => 'Select';

  @override
  String get canvasToolPan => 'Pan';

  @override
  String get canvasToolLink => 'Link';

  @override
  String get canvasToolTextNode => 'Text node';

  @override
  String get canvasToolImageNode => 'Image node';

  @override
  String get canvasToolVideoNode => 'Video node';

  @override
  String get canvasToolLane => 'Lane';

  @override
  String get canvasToolShotNode => 'Shot node';

  @override
  String get canvasToolMore => 'More';

  @override
  String get canvasToolPanHoldSpace => 'hold Space';

  @override
  String get canvasCreateMenuSearchHint => 'Type to search…';

  @override
  String get canvasCreateMenuNoMatch => 'No matching actions';

  @override
  String get canvasCreateMenuAsFirstFrame => 'First frame · New video';

  @override
  String get canvasCreateMenuAsLastFrame => 'Last frame · New video';

  @override
  String get canvasCreateMenuAsReference => 'Reference · New image';

  @override
  String get canvasCreateMenuNextShot => 'Next shot (narrative)';

  @override
  String get canvasCreateMenuImageConfig => 'Image config';

  @override
  String get canvasCreateMenuVideoConfig => 'Video config';

  @override
  String get canvasCreateMenuText => 'Text';

  @override
  String get canvasCreateMenuShot => 'Shot';

  @override
  String get canvasCreateMenuLane => 'Lane';

  @override
  String get canvasBlankMenuNew => 'New…';

  @override
  String get canvasBlankMenuSelectAll => 'Select all';

  @override
  String get canvasBlankMenuFitView => 'Fit view';

  @override
  String get canvasNodeMenuGenerate => 'Generate';

  @override
  String get canvasNodeMenuDuplicate => 'Duplicate';

  @override
  String get canvasNodeMenuSaveAsCharacter => 'Save as character';

  @override
  String get canvasNodeMenuAddToLane => 'Add to lane';

  @override
  String get canvasNodeMenuRemoveFromLane => 'Remove from lane';

  @override
  String get canvasNodeMenuLocateInSequence => 'Locate in sequence';

  @override
  String get canvasNodeMenuDelete => 'Delete';

  @override
  String canvasNodeCopyName(String name) {
    return '$name copy';
  }

  @override
  String get leftRailOutline => 'Outline';

  @override
  String get leftRailAssets => 'Assets';

  @override
  String get leftRailCharacters => 'Characters';

  @override
  String get leftRailShortcuts => 'Keyboard shortcuts';

  @override
  String get leftRailCollapse => 'Collapse sidebar';

  @override
  String get leftRailExpand => 'Expand sidebar';

  @override
  String get leftRailSwitchCanvas => 'Switch canvas';

  @override
  String get leftRailOutlineFilterHint => 'Filter shots, nodes…';

  @override
  String get leftRailOutlineEmpty => 'No config nodes on this canvas yet';

  @override
  String get leftRailGroupNoLane => 'No lane';

  @override
  String get leftRailGroupNotInSequence => 'Not in sequence';

  @override
  String leftRailGroupShotCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count shots',
      one: '1 shot',
    );
    return '$_temp0';
  }

  @override
  String get leftRailTypeImageConfig => 'Image config';

  @override
  String get leftRailTypeVideoConfig => 'Video config';

  @override
  String get leftRailTypeShot => 'Shot';

  @override
  String get leftRailStatusReady => 'Ready';

  @override
  String get leftRailStatusDraft => 'Draft';

  @override
  String get leftRailArtifactImage => 'Final · image';

  @override
  String get leftRailArtifactVideo => 'Final · video';

  @override
  String leftRailArtifactCount(String label, int count) {
    return '$label · $count in all';
  }

  @override
  String get leftRailAssetsThisCanvas => 'This canvas';

  @override
  String get leftRailAssetsWholeProject => 'Whole project';

  @override
  String leftRailAssetsKindAll(int count) {
    return 'All $count';
  }

  @override
  String leftRailAssetsKindImage(int count) {
    return 'Images $count';
  }

  @override
  String leftRailAssetsKindVideo(int count) {
    return 'Videos $count';
  }

  @override
  String leftRailAssetFinal(String name) {
    return '$name · final';
  }

  @override
  String leftRailAssetTake(String name, int take) {
    return '$name · take $take';
  }

  @override
  String get leftRailAssetsOpenGallery => 'Open all in Gallery ›';

  @override
  String get leftRailAssetsEmpty => 'No generated assets yet';

  @override
  String get leftRailAssetsNoProject => 'Open a project to see its assets';

  @override
  String get leftRailCharactersNoProject =>
      'Open a project to manage its characters';

  @override
  String get leftRailCharacterFilterHint => 'Search characters…';

  @override
  String get canvasZoomFit => 'Fit';

  @override
  String get canvasZoomIn => 'Zoom in';

  @override
  String get canvasZoomOut => 'Zoom out';

  @override
  String get promptBarBaseStyle => 'Base style';

  @override
  String get promptBarAttached => 'Attached';

  @override
  String promptBarChars(int count) {
    return '$count chars';
  }

  @override
  String get inspectorTabProperties => 'Properties';

  @override
  String get inspectorTabHistory => 'History';

  @override
  String inspectorHistoryHeading(String name) {
    return 'All takes of $name';
  }

  @override
  String inspectorHistoryTake(int number) {
    return 'Take $number';
  }

  @override
  String get inspectorHistoryFinal => 'Final';

  @override
  String inspectorHistorySeed(int seed) {
    return 'Seed $seed';
  }

  @override
  String get inspectorHistoryInUse => 'In use';

  @override
  String get inspectorHistoryEmpty => 'Nothing generated yet';

  @override
  String get inspectorHintFollowsSelection =>
      'Parameters follow the selected node';

  @override
  String taskCapsuleRunning(int count) {
    return 'Generating $count';
  }

  @override
  String taskCapsuleQueued(int count) {
    return 'Queued $count';
  }

  @override
  String taskCapsuleTotal(int count) {
    return 'Tasks $count';
  }

  @override
  String taskCapsuleFailed(int count) {
    return 'Failed $count';
  }

  @override
  String get taskPopoverTitle => 'Tasks';

  @override
  String get renderQueueClearDone => 'Clear finished';

  @override
  String get renderQueueStatusRunning => 'Generating';

  @override
  String get renderQueueStatusDone => 'Done';

  @override
  String get renderQueueStatusFailed => 'Failed';

  @override
  String get renderQueueStatusCancelled => 'Cancelled';

  @override
  String statusBarNodesEdges(int nodes, int edges) {
    return '$nodes nodes · $edges edges';
  }

  @override
  String statusBarSelected(int count) {
    return '$count selected';
  }

  @override
  String statusBarStorage(String path) {
    return 'Storage $path';
  }

  @override
  String statusBarProjects(int count) {
    return '$count projects';
  }

  @override
  String get shellActionViewInSequence => 'View in sequence';

  @override
  String get shellActionExportVideo => 'Export video';

  @override
  String get shellMenuFile => 'File';

  @override
  String get shellMenuEdit => 'Edit';

  @override
  String get shellMenuCanvas => 'Canvas';

  @override
  String get shellMenuNode => 'Node';

  @override
  String get shellMenuWindow => 'Window';

  @override
  String get shellMenuHelp => 'Help';

  @override
  String get shellTabStudio => 'Studio';

  @override
  String get shellTabCanvas => 'Canvas';

  @override
  String get shellTabSequence => 'Sequence';

  @override
  String get shellTabGallery => 'Gallery';

  @override
  String get shellTabExport => 'Export';

  @override
  String get shellBreadcrumbNoProject => 'No project';

  @override
  String get shellCloseOverlay => 'Close';

  @override
  String get shellGoToStudio => 'Go to Studio';

  @override
  String get shellCanvasEmptyTitle => 'No canvas open';

  @override
  String get shellCanvasEmptyBody =>
      'Pick a canvas in Studio and it opens right here.';

  @override
  String get shellSequenceEmptyBody =>
      'Open a canvas first, then preview its narrative chain here.';

  @override
  String get shellExportEmptyBody =>
      'Open a canvas first, then export its video results here.';

  @override
  String get galleryFilterGroupScope => 'Scope';

  @override
  String get galleryFilterGroupType => 'Type';

  @override
  String get galleryFilterGroupModel => 'Model';

  @override
  String get galleryFilterGroupMark => 'Marks';

  @override
  String get galleryFilterAllInProject => 'All in project';

  @override
  String get galleryMarkCurrentLine => 'Current line';

  @override
  String get galleryMarkInSequence => 'In sequence';

  @override
  String get galleryThumbMedium => 'M';

  @override
  String get galleryThumbLarge => 'L';

  @override
  String get galleryThumbXLarge => 'XL';

  @override
  String get galleryPanelInfo => 'Info';

  @override
  String get galleryPanelLineage => 'Lineage';

  @override
  String get galleryGroupParams => 'Generation parameters';

  @override
  String get galleryGroupPrompt => 'Prompt';

  @override
  String get galleryParamProvider => 'Provider';

  @override
  String get galleryParamDuration => 'Duration';

  @override
  String get galleryParamCamera => 'Camera';

  @override
  String get galleryParamKeyframes => 'Keyframes';

  @override
  String get galleryParamPrompt => 'Final prompt';

  @override
  String get galleryParamBaseStyle => 'Base style';

  @override
  String galleryKeyframeRef(String role, String source) {
    return '$role ← $source';
  }

  @override
  String get galleryLineageTitle => 'Lineage · current line';

  @override
  String get galleryLineageShotText => 'Shot text';

  @override
  String galleryLineageChosenOf(int count) {
    return 'chosen from $count results';
  }

  @override
  String galleryLineageBranches(int count) {
    return '+$count branches';
  }

  @override
  String get galleryLineageCurrent => 'Current item';

  @override
  String galleryLineageInSequence(String index) {
    return 'in sequence $index';
  }

  @override
  String get galleryLocateInCanvas => 'Locate in canvas';

  @override
  String get galleryBreadcrumbAll => 'All assets';

  @override
  String galleryCounts(int images, int videos) {
    return '$images images · $videos videos';
  }

  @override
  String galleryItemsShort(int count) {
    return '$count items';
  }

  @override
  String statusBarGallery(int count, int selected) {
    return '$count items · $selected selected';
  }

  @override
  String get statusBarGalleryHint =>
      'Space to preview · ↑↓ to switch · double-click to enlarge';

  @override
  String get galleryTimeJustNow => 'just now';

  @override
  String galleryTimeMinutesAgo(int count) {
    return '$count min ago';
  }

  @override
  String galleryTimeHoursAgo(int count) {
    return '$count h ago';
  }

  @override
  String galleryTimeDaysAgo(int count) {
    return '$count d ago';
  }

  @override
  String gallerySourceLine(String canvas, String time) {
    return '$canvas · $time';
  }

  @override
  String get galleryNoSelection => 'Select an asset to see its details';

  @override
  String get studioLibraryHeading => 'Library';

  @override
  String get studioLibraryAllProjects => 'All projects';

  @override
  String get studioSettings => 'Settings';

  @override
  String studioNoKeyBannerHint(String store) {
    return 'Keys go to $store, never the database.';
  }

  @override
  String get studioNoKeyBannerDismiss => 'Dismiss';

  @override
  String get studioSortRecent => 'Sort: recently modified';

  @override
  String get studioViewGrid => 'Grid';

  @override
  String get studioResumeLabel => 'Last time';

  @override
  String studioResumeName(String project, String canvas) {
    return '$project · $canvas';
  }

  @override
  String get studioResumeAction => 'Continue';

  @override
  String studioCardCanvasBadge(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canvases',
      one: '1 canvas',
    );
    return '$_temp0';
  }

  @override
  String studioCardRendering(int count) {
    return '$count nodes rendering';
  }

  @override
  String studioCardMeta(String time, String rendering) {
    return '$time · $rendering';
  }

  @override
  String get studioNewProjectHintBlank => 'Blank';

  @override
  String get studioNewProjectHintSample => 'Sample';

  @override
  String get studioImportPackage => 'Import package';

  @override
  String statusBarProjectsCanvases(int projects, int canvases) {
    return '$projects projects · $canvases canvases';
  }

  @override
  String get statusBarKeyMissing => 'No key configured';

  @override
  String get statusBarKeyConfigured => 'Key configured';

  @override
  String get commandPaletteGroupShots => 'Shots · current canvas';

  @override
  String get commandPaletteGroupArtifacts => 'Artifacts';

  @override
  String get commandPaletteGroupActions => 'Actions';

  @override
  String commandPaletteResultCount(int count) {
    return '$count results';
  }

  @override
  String get commandPaletteHintMove => '↑↓ move';

  @override
  String get commandPaletteHintOpen => '↵ open';

  @override
  String commandPaletteHintLocate(String key) {
    return '$key locate in canvas';
  }

  @override
  String get commandPaletteHintClose => 'Esc close';

  @override
  String commandPaletteShotPath(String project, String canvas, String type) {
    return '$project › $canvas › $type';
  }

  @override
  String get sequenceMonitorTitle => 'Program monitor';

  @override
  String get sequenceChainTab => 'Narrative chain';

  @override
  String sequenceUnchained(int count) {
    return 'Unchained · $count';
  }

  @override
  String get sequenceColumnShot => 'Shot';

  @override
  String get sequenceColumnDuration => 'Length';

  @override
  String get sequenceColumnArtifact => 'Output';

  @override
  String get sequenceArtifactVideo => 'Video';

  @override
  String get sequenceArtifactImage => 'Image';

  @override
  String get sequenceArtifactMissing => 'Missing';

  @override
  String get sequenceChainNote =>
      'Order is the narrative edges on the canvas — change the links there; this list is read-only.';

  @override
  String get sequenceDeliveryTab => 'Delivery';

  @override
  String get sequenceDeliveryTargets => 'Target software';

  @override
  String get sequenceTargetResolve => 'Resolve';

  @override
  String get sequenceTargetPremiere => 'Premiere';

  @override
  String get sequenceTargetFinalCut => 'Final Cut';

  @override
  String get sequenceTargetJianying => 'Jianying';

  @override
  String get deliveryTabClips => 'Clips';

  @override
  String get deliveryTabHistory => 'History';

  @override
  String get deliveryNoProject => 'Open a project first';

  @override
  String get deliveryTargetHint =>
      'EDL CMX3600 by default (PRD P1); FCPXML is pending.';

  @override
  String get deliveryPendingFcpxml => 'FCPXML support is pending';

  @override
  String get deliveryPendingJianying => 'Jianying draft support is pending';

  @override
  String get deliveryGroupProject => 'Project file';

  @override
  String get deliveryGroupMedia => 'Media';

  @override
  String get deliveryGroupMarkers => 'Markers & metadata';

  @override
  String get deliveryRowFormat => 'Format';

  @override
  String get deliveryRowFps => 'Frame rate';

  @override
  String get deliveryRowTcStart => 'Timecode start';

  @override
  String get deliveryRowTracks => 'Tracks';

  @override
  String get deliveryRowNaming => 'Naming';

  @override
  String get deliveryRowTranscode => 'Transcode';

  @override
  String get deliveryRowRelativePaths => 'Relative paths';

  @override
  String get deliveryRowSceneMarkers => 'Scenes → markers';

  @override
  String get deliveryRowShotLanguage => 'Shot language';

  @override
  String get deliveryRowPlaceholders => 'Placeholder shots';

  @override
  String get deliveryFormatEdlCmx3600 => 'EDL CMX3600';

  @override
  String get deliveryFormatPending => '—';

  @override
  String get deliveryFpsValue => '24 fps · from the sequence';

  @override
  String get deliveryTracksValue => 'V1 video';

  @override
  String get deliveryNamingValue => '[index3]_[shot].mp4';

  @override
  String get deliveryTranscodeValue => 'Keep source · no re-encode';

  @override
  String get deliveryPlaceholderValue => 'Exported as gap + marker';

  @override
  String get deliveryRelativePathsOn => 'On (folder stays portable)';

  @override
  String get deliveryRelativePathsOff => 'Off (absolute paths)';

  @override
  String get deliverySceneMarkersOn => 'Imported as timeline markers';

  @override
  String get deliverySceneMarkersOff => 'No markers exported';

  @override
  String get deliveryShotLanguageOn =>
      'Written to clip comments (size · motion)';

  @override
  String get deliveryShotLanguageOff => 'Not written to clip comments';

  @override
  String get deliveryTcInvalid => 'Timecode must be HH:MM:SS:FF';

  @override
  String get deliveryPreflightTitle => 'Pre-delivery checks';

  @override
  String deliveryPreflightPending(int count) {
    return '$count to resolve';
  }

  @override
  String get deliveryPreflightReady => 'Ready to deliver';

  @override
  String deliveryCheckFrameRate(int count) {
    return '$count shots handled at a uniform 24 fps';
  }

  @override
  String deliveryCheckFrameSizeOk(String ratio) {
    return 'Frame size consistent · $ratio';
  }

  @override
  String deliveryCheckFrameSizeOkUnknown(String ratio, int count) {
    return 'Frame size consistent · $ratio ($count shots without recorded size)';
  }

  @override
  String get deliveryCheckFrameSizeUnknown =>
      'Frame size not recorded (the probe wrote no dimensions) — not checked';

  @override
  String deliveryCheckFrameSizeMixed(String ratios) {
    return 'Mixed frame sizes $ratios — your editor will letterbox them';
  }

  @override
  String deliveryCheckMissingNone(int count) {
    return 'All $count shots have a video artifact';
  }

  @override
  String deliveryCheckMissingItem(String index, String name, String duration) {
    return '$index $name has no video artifact — exported as a $duration gap with a marker';
  }

  @override
  String deliveryCheckMissingMore(int count) {
    return '$count more';
  }

  @override
  String deliveryCheckProjectOk(String name) {
    return 'Project context · $name';
  }

  @override
  String get deliveryCheckProjectMissing =>
      'No project context — open a project first';

  @override
  String get deliveryCheckOutputOk => 'Output folder is writable';

  @override
  String get deliveryCheckOutputBlocked => 'Output folder is not writable';

  @override
  String get deliveryOutputLabel => 'Output';

  @override
  String get deliveryIncludeLabel => 'Includes';

  @override
  String deliveryIncludeSummary(int count, String ext) {
    return '$count mp4 · 1 $ext · metadata.json';
  }

  @override
  String deliveryActionLabel(String target) {
    return 'Deliver to $target';
  }

  @override
  String deliveryActionProgress(int done, int total) {
    return 'Delivering $done/$total';
  }

  @override
  String get deliveryActionRunning => 'Delivering';

  @override
  String get deliveryActionEmpty => 'No shots in the sequence yet';

  @override
  String deliveryResultSuccess(String dir) {
    return 'Delivered to $dir';
  }

  @override
  String get deliveryOpenFolder => 'Open folder';

  @override
  String get deliveryCopyPath => 'Copy path';

  @override
  String get deliveryRetry => 'Retry';

  @override
  String get deliveryResultDismiss => 'Dismiss';

  @override
  String get sequenceTitle => 'Sequence';

  @override
  String get sequenceTotal => 'Total ';

  @override
  String sequenceCountSummary(int shots, int placeholders) {
    return '$shots shots · $placeholders placeholder';
  }

  @override
  String get sequenceMarkerTrack => 'Markers';

  @override
  String get sequenceTrackV1 => 'V1';

  @override
  String sequenceTrackV1Meta(int count) {
    return 'Video · $count';
  }

  @override
  String get shellActionLocateInCanvas => 'Locate in canvas';

  @override
  String get shellActionExportMp4 => 'Export mp4';

  @override
  String statusBarSequence(String project, int count) {
    return '$project · Narrative chain · $count shots';
  }

  @override
  String get settingsNavGeneral => 'General';

  @override
  String get settingsNavNodeLayout => 'Node layout';

  @override
  String get settingsColumnProvider => 'Provider';

  @override
  String get settingsColumnKey => 'Key';

  @override
  String get settingsColumnStatus => 'Status';

  @override
  String settingsFooterNote(String store) {
    return 'Changes apply immediately and are written to $store';
  }

  @override
  String get settingsFooterNoteLive => 'Changes apply immediately';

  @override
  String get settingsFooterNoteReadOnly => 'This page is read-only';

  @override
  String get settingsDone => 'Done';

  @override
  String get settingsEscHint => 'Esc';

  @override
  String get settingsCloseTooltip => 'Close settings';

  @override
  String commandPaletteSequenceSegment(String index) {
    return 'Sequence $index';
  }

  @override
  String commandPaletteArtifactPath(String kind, String provider) {
    return 'Gallery › $kind › $provider';
  }

  @override
  String batchSlotCount(int count) {
    return '$count slot';
  }

  @override
  String get batchCompare => 'Compare';

  @override
  String get batchBadgeChosen => 'Chosen';

  @override
  String get batchStateGenerating => 'Generating';

  @override
  String get batchActionPromote => 'Promote';

  @override
  String get batchActionCurrent => 'Current';

  @override
  String get batchActionRerun => 'Rerun';

  @override
  String get batchActionCancel => 'Cancel';

  @override
  String get batchRerunFailed => 'Rerun failed slots';

  @override
  String get batchPromoteHint =>
      'Promoting writes that slot to the node\'s artifact; the others stay in the gallery and you can switch any time.';

  @override
  String batchOverlayTitle(String node) {
    return 'Batch results · $node';
  }

  @override
  String get batchCurrentArtifact => 'Current artifact';

  @override
  String get batchSetArtifact => 'Set as artifact';

  @override
  String get batchRerunThisSlot => 'Rerun this slot';

  @override
  String batchGeneratingPercent(int percent) {
    return 'Generating $percent%';
  }

  @override
  String get batchModeSideBySide => 'Side by side';

  @override
  String get batchModeStacked => 'Overlay';

  @override
  String get batchModeStackedUnavailable =>
      'Overlay comparison is not implemented';

  @override
  String get batchOverlayHint =>
      '←→ switch · ↵ promote · ⎘ rerun with this seed';

  @override
  String get batchDone => 'Done';

  @override
  String get batchRerunWithSeed => 'Rerun with this seed';

  @override
  String get batchRerunWithSeedUnavailable => 'No seed recorded for this slot';

  @override
  String get batchCancelWholeBatch => 'Cancel the whole batch';

  @override
  String batchSlotBadge(int index) {
    return 'slot #$index';
  }

  @override
  String get batchRerunWholeBatchHint =>
      'One rerun re-runs the whole batch and the new images land on a new node; a single slot cannot be re-run on its own.';

  @override
  String get batchOpenCompare => 'Open full-size comparison';

  @override
  String get characterLibraryHint => 'Project-wide · reused across canvases';

  @override
  String characterRefAndUsage(int refs, int usages) {
    String _temp0 = intl.Intl.pluralLogic(
      refs,
      locale: localeName,
      other: '$refs reference images',
      one: '1 reference image',
    );
    String _temp1 = intl.Intl.pluralLogic(
      usages,
      locale: localeName,
      other: '$usages uses',
      one: '1 use',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String characterRefAndUsageNone(int refs) {
    String _temp0 = intl.Intl.pluralLogic(
      refs,
      locale: localeName,
      other: '$refs reference images',
      one: '1 reference image',
      zero: 'No reference images',
    );
    return '$_temp0 · unused';
  }

  @override
  String get characterNew => 'New character';

  @override
  String get characterMenuEdit => 'Edit';

  @override
  String get characterMenuRename => 'Rename';

  @override
  String get characterMenuDelete => 'Delete';

  @override
  String get characterLibraryEmpty =>
      'No characters yet · start from “Save as character” on a node result';

  @override
  String get characterDeleteTitle => 'Delete character?';

  @override
  String characterDeleteBody(String name) {
    return '“$name” disappears from the library and stops being injected into generation. Its reference image files stay on disk, but the app has no way to bring it back.';
  }

  @override
  String get characterRenameTitle => 'Rename character';

  @override
  String get characterEditTitle => 'Edit character';

  @override
  String get characterFieldName => 'Name';

  @override
  String get characterFieldDescription => 'Description';

  @override
  String get characterFieldReferences => 'Reference images';

  @override
  String get characterFieldReferencedBy => 'Referenced by';

  @override
  String get characterReferencesHint =>
      'Order is injection order · drag to reorder';

  @override
  String characterReferencesCount(int count, int max) {
    return '$count / $max';
  }

  @override
  String get characterReferenceAdd => 'Add';

  @override
  String get characterReferenceRemove => 'Remove reference image';

  @override
  String get characterReferenceLimitReached => 'Reference image limit reached';

  @override
  String get characterDescriptionHint =>
      'The description is injected into the prompt along with the reference images — for the details a picture cannot carry.';

  @override
  String get characterStorageHint =>
      'Stored under characters/ as a project-relative path, and exported with the project package.';

  @override
  String characterEditFootnote(int count) {
    return 'Changes affect future generations of $count referencing nodes';
  }

  @override
  String get characterEditFootnoteNone => 'Not referenced by any node yet';

  @override
  String get characterManage => 'Manage';

  @override
  String get characterSave => 'Save';

  @override
  String get characterNoReferences => 'No reference images yet';

  @override
  String get settingsNavShortcuts => 'Shortcuts';

  @override
  String get settingsNavPerformance => 'Performance';

  @override
  String get settingsNavNetwork => 'Network';

  @override
  String get settingsShortcutsNote =>
      'Key bindings are fixed in this version — this page lists what is actually bound.';

  @override
  String get settingsColumnAction => 'Action';

  @override
  String get settingsColumnShortcut => 'Shortcut';

  @override
  String get settingsShortcutCommandPalette => 'Command palette';

  @override
  String get settingsShortcutOverlayDismiss => 'Close overlay';

  @override
  String get settingsShortcutCanvasDelete => 'Delete selected nodes';

  @override
  String get settingsShortcutCanvasEscape =>
      'Back out one step (menu · text field · tool · selection)';

  @override
  String get settingsShortcutCanvasSelectAll => 'Select all nodes';

  @override
  String get settingsShortcutCanvasZoomIn => 'Zoom in';

  @override
  String get settingsShortcutCanvasZoomOut => 'Zoom out';

  @override
  String get settingsShortcutCanvasZoomReset => 'Reset to 100%';

  @override
  String get settingsShortcutCanvasSelectTool => 'Select tool';

  @override
  String get settingsShortcutCanvasPanTool => 'Pan tool on / off';

  @override
  String get settingsShortcutCanvasHoldPan => 'Pan while held';

  @override
  String get settingsShortcutCanvasAddImageNode => 'New image node';

  @override
  String get settingsShortcutCanvasAddVideoNode => 'New video node';

  @override
  String get settingsShortcutCanvasAddTextNode => 'New text node';

  @override
  String get settingsShortcutCanvasAddLane => 'New lane';

  @override
  String get settingsShortcutCanvasToggleLink => 'Start / stop linking';

  @override
  String get settingsShortcutCanvasToggleLeftRail =>
      'Show / hide the canvas left sidebar';

  @override
  String get settingsShortcutCanvasOpenCreateMenu => 'New…';

  @override
  String get settingsShortcutCanvasDuplicate => 'Duplicate';

  @override
  String get settingsShortcutCanvasGenerate => 'Run selected';

  @override
  String get settingsShortcutCanvasFitAll => 'Fit all';

  @override
  String get settingsShortcutCanvasFitSelection => 'Fit selection';

  @override
  String get settingsPerformanceConcurrencyTitle => 'Concurrency and quota';

  @override
  String get settingsPerformanceGlobalLimit => 'Global concurrent jobs';

  @override
  String get settingsPerformanceImageCache => 'Image cache limit';

  @override
  String settingsPerformanceMegabytes(int mb) {
    return '$mb MB';
  }

  @override
  String get settingsPerformanceDispatchNote =>
      'Jobs actually dispatched = min(free global slots, free slots for that provider).';

  @override
  String get settingsPerformanceReadOnlyNote =>
      'These limits come from the built-in capability table and cannot be changed in this version.';

  @override
  String get settingsPerformanceProvidersTitle => 'Per-provider limits';

  @override
  String get settingsColumnConcurrency => 'Jobs';

  @override
  String get settingsColumnQps => 'QPS';

  @override
  String get settingsNetworkEnvTitle => 'Proxy environment variables';

  @override
  String get settingsNetworkEnvNote =>
      'Proxies are read from the environment at process start — restart the app after changing them. Loopback addresses (localhost / 127.x) always connect directly, and credentials inside a proxy URL are never shown.';

  @override
  String get settingsNetworkUnset => 'not set';

  @override
  String get settingsNetworkDisabled => 'empty — proxy disabled';

  @override
  String get settingsNetworkEffectiveLabel => 'Current state (https requests)';

  @override
  String get settingsNetworkDirect => 'Direct connection';

  @override
  String settingsNetworkViaProxy(String target) {
    return 'Via $target';
  }

  @override
  String onboardingFooterSettingsLinkTo(String page) {
    return 'Open Settings › $page';
  }

  @override
  String get settingsApiKeyPlaceholderGemini => 'AIza...';

  @override
  String get settingsApiKeyPlaceholderGeneric => 'Paste your API key';

  @override
  String get settingsApiKeyPlaceholderClaude => 'sk-ant-...';

  @override
  String get settingsApiKeyClaudeNote =>
      'AI director (storyboards, prompts, image review) — not used for image or video generation';

  @override
  String get secureStoreNameMac => 'the macOS Keychain';

  @override
  String get secureStoreNameWindows => 'Windows Credential Manager';

  @override
  String get studioTrashFooterNote =>
      'Restoring takes effect immediately; trashed projects keep all their files.';

  @override
  String get studioTrashColumnName => 'Project';

  @override
  String get toastDismiss => 'Dismiss notification';

  @override
  String get toastRegion => 'Notifications';

  @override
  String toastMore(int count) {
    return '$count more · View all';
  }

  @override
  String get notificationsOpen => 'Notifications';

  @override
  String get notificationsOpenUnread => 'Notifications, unread';

  @override
  String get notificationsOpenUnreadFailure => 'Notifications, unread failures';

  @override
  String get notificationsTitle => 'Notifications';

  @override
  String get notificationsEmpty => 'No notifications yet';

  @override
  String get notificationsClear => 'Clear';

  @override
  String get notificationsSession => 'This session';

  @override
  String get notificationsJustNow => 'Just now';

  @override
  String notificationsMinutesAgo(int minutes) {
    return '$minutes min ago';
  }

  @override
  String jobNotifySucceeded(String name) {
    return '$name is ready';
  }

  @override
  String get jobNotifySucceededGeneric => 'Generation finished';

  @override
  String jobNotifyFailed(String name) {
    return '$name failed';
  }

  @override
  String get jobNotifyFailedGeneric => 'Generation failed';

  @override
  String get toastActionView => 'View';

  @override
  String get settingsNotificationsSection => 'Notifications';

  @override
  String get settingsNotificationSound => 'Sound';

  @override
  String get settingsNotificationSoundInkframe => 'InkFrame default';

  @override
  String get settingsNotificationSoundSystem => 'System sound';

  @override
  String get settingsNotificationSoundCustom => 'Custom…';

  @override
  String get settingsNotificationSoundOff => 'Off';

  @override
  String get settingsNotificationSoundPreview => 'Preview';

  @override
  String get settingsNotificationSoundInkframeHint =>
      'A short two-note chime, played only when something finishes in the background (a generation, an export) — never for things you just did yourself.';

  @override
  String get settingsNotificationSoundSystemHint =>
      'Plays your system notification sound. Pick a different sound or change the volume in the system sound settings.';

  @override
  String get settingsNotificationSoundCustomHint =>
      'WAV, MP3, OGG or M4A up to 2 MB. Only the first 4 seconds play. The file is copied into InkFrame\'s data folder, so moving the original is fine.';

  @override
  String get settingsNotificationSoundChooseFile => 'Choose file…';

  @override
  String get settingsNotificationSoundReplaceFile => 'Replace…';

  @override
  String get settingsNotificationSoundNoFile => 'No file chosen';

  @override
  String get settingsNotificationSoundTooLarge =>
      'That file is larger than 2 MB.';

  @override
  String get settingsNotificationSoundImportFailed =>
      'Couldn\'t use that file.';

  @override
  String get settingsNotificationSoundFileType => 'Audio';

  @override
  String get settingsNotificationDwell => 'Keep on screen';

  @override
  String get settingsNotificationDwellStandard => 'Standard';

  @override
  String get settingsNotificationDwellLong => 'Longer';

  @override
  String get settingsNotificationDwellNever => 'Until dismissed';

  @override
  String durationSeconds(int seconds) {
    return '${seconds}s';
  }

  @override
  String durationEstimated(String duration) {
    return '~$duration';
  }

  @override
  String get appActionRedo => 'Redo';

  @override
  String get appActionCut => 'Cut';

  @override
  String get appActionCopy => 'Copy';

  @override
  String get appActionPaste => 'Paste';

  @override
  String get appActionFind => 'Find…';

  @override
  String get appActionImportMedia => 'Import media…';

  @override
  String get appActionNewNote => 'Note';

  @override
  String get appActionWrapInLane => 'Wrap in lane';

  @override
  String get appActionFocusNotifications => 'Notifications';

  @override
  String get appActionCommandPalette => 'Command palette…';

  @override
  String get appActionReasonComingSoon => 'Coming soon';

  @override
  String get appActionReasonOpenCanvas => 'Open a canvas first';

  @override
  String get appActionReasonSelectNodes => 'Select nodes first';

  @override
  String get appActionReasonSelectOneConfig =>
      'Select one config node to generate';

  @override
  String get appActionReasonSelectOneImage => 'Select one image result';

  @override
  String get appActionReasonNotInLane => 'The selection isn\'t in a lane';

  @override
  String get appActionReasonNotInSequence =>
      'The selection isn\'t in the sequence';

  @override
  String get appActionReasonNoVideo => 'No video to export yet';

  @override
  String get appActionReasonNoProject => 'Open a project first';

  @override
  String get appActionReasonSelectOneNode => 'Select exactly one node';

  @override
  String canvasCapsuleZoom(int percent) {
    return 'Zoom $percent%';
  }

  @override
  String get appActionReasonNoConfigSelected =>
      'Results can\'t be duplicated — select a config node';

  @override
  String costApprox(String amount) {
    return '≈ $amount';
  }

  @override
  String get costUnknown => 'Price unknown';

  @override
  String costUnknownMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more with unknown price',
      one: '1 more with unknown price',
    );
    return '$_temp0';
  }

  @override
  String get costBreakdownTitle => 'Estimate';

  @override
  String get costBreakdownDisclaimer => 'Your provider\'s bill is final';

  @override
  String costFormulaPerCall(String unit) {
    return '$unit per run';
  }

  @override
  String costFormulaBatch(String unit, int count, String total) {
    return 'Batch $unit × $count = $total';
  }

  @override
  String costFormulaPerSecond(String rate) {
    return '$rate / s (1080p)';
  }

  @override
  String costFormulaPerSecondScaled(String rate, String multiplier) {
    return '$rate / s (1080p) × $multiplier';
  }

  @override
  String costFormulaPerChar(String perK, String perImage, int count) {
    return '$perK / 1K chars + $perImage × $count images';
  }

  @override
  String get costUnknownCustom => 'Custom endpoints have no price list';

  @override
  String get costUnknownProvider => 'This provider is no longer available';

  @override
  String get costUnknownDuration => 'Duration not set';

  @override
  String get laneDissolve => 'Dissolve lane (keep nodes)';

  @override
  String laneDissolved(String name) {
    return 'Lane “$name” dissolved';
  }

  @override
  String get laneDissolveFailed => 'Failed to dissolve lane';

  @override
  String laneDeletedWithContents(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Lane “$name” and $count nodes deleted',
      one: 'Lane “$name” and 1 node deleted',
      zero: 'Lane “$name” deleted',
    );
    return '$_temp0';
  }

  @override
  String laneDeleteRunningTitle(String name) {
    return 'Delete lane “$name” and its nodes?';
  }

  @override
  String laneDeleteRunningBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count jobs in this lane are still generating. Deleting cancels them, and cancelled jobs can\'t be undone.',
      one:
          '1 job in this lane is still generating. Deleting cancels it, and a cancelled job can\'t be undone.',
    );
    return '$_temp0';
  }

  @override
  String get laneDeleteRunningConfirm => 'Delete and cancel jobs';

  @override
  String get nodeStatusImported => 'Imported';

  @override
  String nodeStatusImporting(int percent) {
    return 'Copying $percent%';
  }

  @override
  String canvasHistoryUndoStep(String step) {
    return 'Undo $step';
  }

  @override
  String canvasHistoryRedoStep(String step) {
    return 'Redo $step';
  }

  @override
  String canvasHistoryUndone(String step) {
    return 'Undone · $step';
  }

  @override
  String canvasHistoryRedone(String step) {
    return 'Redone · $step';
  }

  @override
  String get canvasUndoStepGone => 'This step can no longer be undone';

  @override
  String get canvasHistoryNothingToUndo => 'Nothing to undo';

  @override
  String get canvasHistoryNothingToRedo => 'Nothing to redo';

  @override
  String get settingsShortcutCanvasUndo => 'Undo';

  @override
  String get settingsShortcutCanvasRedo => 'Redo';

  @override
  String canvasCommandDeleteNodes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Delete $count nodes',
      one: 'Delete $count node',
    );
    return '$_temp0';
  }

  @override
  String get canvasCommandDeleteEdge => 'Delete link';

  @override
  String canvasCommandMoveNodes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Move $count nodes',
      one: 'Move $count node',
    );
    return '$_temp0';
  }

  @override
  String canvasCommandMoveIntoLane(String lane) {
    return 'Move into lane “$lane”';
  }

  @override
  String canvasCommandMoveOutOfLane(String lane) {
    return 'Move out of lane “$lane”';
  }

  @override
  String canvasMarqueeCount(int count) {
    return '$count selected';
  }

  @override
  String get referenceBlockNoSelection =>
      'Select one image or video config first';

  @override
  String get referenceBlockNotConfig =>
      'Select this shot\'s image or video config';

  @override
  String referenceBlockProviderNoRefs(String provider) {
    return '$provider doesn\'t take reference images — switch model';
  }

  @override
  String referenceBlockBudgetFull(int max) {
    return 'Reference images full ($max/$max)';
  }

  @override
  String get referenceAlreadyAttached => 'Already using this one';

  @override
  String get referenceTargetGone => 'That node is no longer on the canvas';

  @override
  String get referenceImportFailed => 'Couldn\'t import this reference image';

  @override
  String get referenceAttachFailed => 'Couldn\'t connect the reference';

  @override
  String get assetsScopeReference => 'Reference';

  @override
  String referenceCategoryPose(int count) {
    return 'Poses $count';
  }

  @override
  String referenceCategoryPortrait(int count) {
    return 'Portraits $count';
  }

  @override
  String referenceCategoryCostume(int count) {
    return 'Costumes $count';
  }

  @override
  String get referenceAngleAll => 'All angles';

  @override
  String get referenceSearchHint => 'Search poses, hairstyles, outfits…';

  @override
  String get referencePickFolder => 'Choose reference folder';

  @override
  String get referenceChangeFolder => 'Change folder';

  @override
  String get referenceEmptyNoFolder =>
      'Point InkFrame at a downloaded reference library (ai-pose-gallery-zh).';

  @override
  String get referenceEmptyNotFound =>
      'No reference library found in this folder.';

  @override
  String referenceMenuAttachPose(String node) {
    return 'Use as pose reference → $node';
  }

  @override
  String referenceMenuAttachPortrait(String node) {
    return 'Use as face reference → $node';
  }

  @override
  String referenceMenuAttachCostume(String node) {
    return 'Use as outfit reference → $node';
  }

  @override
  String get referenceMenuPlace => 'Place on canvas';

  @override
  String get referenceMenuSaveCharacter => 'Save as character';

  @override
  String get takeSetCurrent => 'Set as current';

  @override
  String get takeCurrentBadge => 'Current';

  @override
  String get takePinnedBadge => 'Pinned';

  @override
  String get takeNotAdopted => 'Not used';

  @override
  String takeCardCaption(int number, int total) {
    return 'take $number / $total';
  }

  @override
  String takeCardCaptionCurrent(int number, int total) {
    return 'take $number / $total · current';
  }

  @override
  String takeCardCaptionNotAdopted(int number, int total) {
    return 'take $number / $total · not used';
  }

  @override
  String canvasCommandSetCurrentTake(int number) {
    return 'Set as current · take $number';
  }

  @override
  String jobNotifyStillCurrentTake(int number) {
    return 'Current is still take $number';
  }
}

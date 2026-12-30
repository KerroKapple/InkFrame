import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('zh'),
  ];

  /// Application display name
  ///
  /// In en, this message translates to:
  /// **'InkFrame'**
  String get appTitle;

  /// No description provided for @commonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// No description provided for @errorInvalidKey.
  ///
  /// In en, this message translates to:
  /// **'API key was rejected by the provider. Update it in Settings → API Keys.'**
  String get errorInvalidKey;

  /// No description provided for @errorInsufficientBalance.
  ///
  /// In en, this message translates to:
  /// **'Provider account has insufficient balance.'**
  String get errorInsufficientBalance;

  /// No description provided for @errorContentPolicy.
  ///
  /// In en, this message translates to:
  /// **'The provider\'s content policy rejected this prompt. Adjust the prompt and try again.'**
  String get errorContentPolicy;

  /// No description provided for @errorInvalidParameter.
  ///
  /// In en, this message translates to:
  /// **'The provider rejected some generation settings. Adjust resolution, aspect ratio or duration and retry.'**
  String get errorInvalidParameter;

  /// No description provided for @errorUnresolvedInput.
  ///
  /// In en, this message translates to:
  /// **'Generate an image on the connected node or remove the connection.'**
  String get errorUnresolvedInput;

  /// No description provided for @errorUnresolvedInputVideo.
  ///
  /// In en, this message translates to:
  /// **'The upstream card is a video, and this input needs an image. Connect an image or remove this connection.'**
  String get errorUnresolvedInputVideo;

  /// No description provided for @errorUnresolvedInputDeleted.
  ///
  /// In en, this message translates to:
  /// **'The source was deleted. Remove this connection, or undo the deletion to get the card back.'**
  String get errorUnresolvedInputDeleted;

  /// No description provided for @errorNetworkTimeout.
  ///
  /// In en, this message translates to:
  /// **'Network timed out. Please retry.'**
  String get errorNetworkTimeout;

  /// No description provided for @errorNetworkOffline.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t reach the provider. Check your network connection, then retry.'**
  String get errorNetworkOffline;

  /// No description provided for @errorProviderServer.
  ///
  /// In en, this message translates to:
  /// **'The provider service is unavailable. Please retry.'**
  String get errorProviderServer;

  /// No description provided for @errorProviderBusy.
  ///
  /// In en, this message translates to:
  /// **'The provider is busy. Please retry shortly.'**
  String get errorProviderBusy;

  /// No description provided for @errorProviderInvalidResponse.
  ///
  /// In en, this message translates to:
  /// **'The provider returned an invalid or empty result.'**
  String get errorProviderInvalidResponse;

  /// No description provided for @errorPollTimeout.
  ///
  /// In en, this message translates to:
  /// **'Generation did not complete within the time limit.'**
  String get errorPollTimeout;

  /// No description provided for @errorModelRefusal.
  ///
  /// In en, this message translates to:
  /// **'Claude declined this request. Rephrase it and try again.'**
  String get errorModelRefusal;

  /// No description provided for @errorOutputTruncated.
  ///
  /// In en, this message translates to:
  /// **'Claude\'s reply hit the output limit and was cut off. Try again with a shorter task.'**
  String get errorOutputTruncated;

  /// No description provided for @errorDownloadFailed.
  ///
  /// In en, this message translates to:
  /// **'The generated file couldn\'t be downloaded. Check your connection and retry.'**
  String get errorDownloadFailed;

  /// No description provided for @errorRemoteResultPending.
  ///
  /// In en, this message translates to:
  /// **'We could not fetch the result this time. We will try again the next time the app starts.'**
  String get errorRemoteResultPending;

  /// No description provided for @errorLocalIO.
  ///
  /// In en, this message translates to:
  /// **'Local disk I/O error. Check space and permissions.'**
  String get errorLocalIO;

  /// No description provided for @errorCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled.'**
  String get errorCancelled;

  /// No description provided for @errorCancelledOnExit.
  ///
  /// In en, this message translates to:
  /// **'Cancelled because the application is exiting.'**
  String get errorCancelledOnExit;

  /// No description provided for @errorUnknown.
  ///
  /// In en, this message translates to:
  /// **'An unknown error occurred.'**
  String get errorUnknown;

  /// No description provided for @canvasNodeDefaultLabel.
  ///
  /// In en, this message translates to:
  /// **'New Node'**
  String get canvasNodeDefaultLabel;

  /// No description provided for @canvasNodeImageType.
  ///
  /// In en, this message translates to:
  /// **'Image'**
  String get canvasNodeImageType;

  /// No description provided for @canvasNodeTextType.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get canvasNodeTextType;

  /// No description provided for @canvasNodeVideoType.
  ///
  /// In en, this message translates to:
  /// **'Video'**
  String get canvasNodeVideoType;

  /// No description provided for @canvasNodeShotType.
  ///
  /// In en, this message translates to:
  /// **'Shot'**
  String get canvasNodeShotType;

  /// No description provided for @canvasLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to load canvas'**
  String get canvasLoadFailed;

  /// No description provided for @canvasSampleProjectName.
  ///
  /// In en, this message translates to:
  /// **'Sample Project'**
  String get canvasSampleProjectName;

  /// No description provided for @canvasSampleCanvasName.
  ///
  /// In en, this message translates to:
  /// **'Canvas 1'**
  String get canvasSampleCanvasName;

  /// No description provided for @canvasSampleLaneLabel.
  ///
  /// In en, this message translates to:
  /// **'Ink Style'**
  String get canvasSampleLaneLabel;

  /// No description provided for @canvasSampleNodeLabel.
  ///
  /// In en, this message translates to:
  /// **'First Shot'**
  String get canvasSampleNodeLabel;

  /// No description provided for @canvasSampleNodePrompt.
  ///
  /// In en, this message translates to:
  /// **'A lone boat drifting on a misty river at dawn, distant mountains fading into the fog'**
  String get canvasSampleNodePrompt;

  /// No description provided for @canvasSampleSecondNodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Second Shot'**
  String get canvasSampleSecondNodeLabel;

  /// No description provided for @canvasSampleSecondNodePrompt.
  ///
  /// In en, this message translates to:
  /// **'A lone traveler in a straw hat on a cliff path, overlooking a river winding through a sea of clouds'**
  String get canvasSampleSecondNodePrompt;

  /// No description provided for @inspectorTitle.
  ///
  /// In en, this message translates to:
  /// **'Config'**
  String get inspectorTitle;

  /// No description provided for @inspectorPromptLabel.
  ///
  /// In en, this message translates to:
  /// **'Prompt'**
  String get inspectorPromptLabel;

  /// No description provided for @inspectorPromptHint.
  ///
  /// In en, this message translates to:
  /// **'Describe the image you want…'**
  String get inspectorPromptHint;

  /// No description provided for @inspectorProviderLabel.
  ///
  /// In en, this message translates to:
  /// **'Provider'**
  String get inspectorProviderLabel;

  /// No description provided for @inspectorResolutionLabel.
  ///
  /// In en, this message translates to:
  /// **'Resolution'**
  String get inspectorResolutionLabel;

  /// No description provided for @inspectorAspectRatioLabel.
  ///
  /// In en, this message translates to:
  /// **'Aspect ratio'**
  String get inspectorAspectRatioLabel;

  /// No description provided for @inspectorSeedLabel.
  ///
  /// In en, this message translates to:
  /// **'Seed'**
  String get inspectorSeedLabel;

  /// No description provided for @inspectorTextContentLabel.
  ///
  /// In en, this message translates to:
  /// **'Content'**
  String get inspectorTextContentLabel;

  /// No description provided for @inspectorTextContentHint.
  ///
  /// In en, this message translates to:
  /// **'Write the text that connected nodes will add to their prompt…'**
  String get inspectorTextContentHint;

  /// No description provided for @inspectorResultDimensionsLabel.
  ///
  /// In en, this message translates to:
  /// **'Dimensions'**
  String get inspectorResultDimensionsLabel;

  /// No description provided for @inspectorResultLocateSource.
  ///
  /// In en, this message translates to:
  /// **'Locate source node'**
  String get inspectorResultLocateSource;

  /// No description provided for @inspectorResultPlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get inspectorResultPlay;

  /// No description provided for @inspectorResultFrom.
  ///
  /// In en, this message translates to:
  /// **'from {name}'**
  String inspectorResultFrom(String name);

  /// No description provided for @inspectorResultDeleted.
  ///
  /// In en, this message translates to:
  /// **'{source} (deleted)'**
  String inspectorResultDeleted(String source);

  /// No description provided for @inspectorResultImageChanged.
  ///
  /// In en, this message translates to:
  /// **'{source} (image changed)'**
  String inspectorResultImageChanged(String source);

  /// No description provided for @inspectorSeedHint.
  ///
  /// In en, this message translates to:
  /// **'Random'**
  String get inspectorSeedHint;

  /// No description provided for @inspectorNegativePromptLabel.
  ///
  /// In en, this message translates to:
  /// **'Negative prompt'**
  String get inspectorNegativePromptLabel;

  /// No description provided for @inspectorNegativePromptHint.
  ///
  /// In en, this message translates to:
  /// **'What to avoid'**
  String get inspectorNegativePromptHint;

  /// No description provided for @inspectorBatchLabel.
  ///
  /// In en, this message translates to:
  /// **'Batch size'**
  String get inspectorBatchLabel;

  /// No description provided for @inspectorGenerate.
  ///
  /// In en, this message translates to:
  /// **'Generate'**
  String get inspectorGenerate;

  /// No description provided for @inspectorGenerateDisabledEmptyPrompt.
  ///
  /// In en, this message translates to:
  /// **'Write a prompt first'**
  String get inspectorGenerateDisabledEmptyPrompt;

  /// No description provided for @inspectorGenerateDisabledNoKey.
  ///
  /// In en, this message translates to:
  /// **'Configure API key in Settings'**
  String get inspectorGenerateDisabledNoKey;

  /// No description provided for @inspectorStatusSubmitting.
  ///
  /// In en, this message translates to:
  /// **'Submitting…'**
  String get inspectorStatusSubmitting;

  /// No description provided for @inspectorStatusRunning.
  ///
  /// In en, this message translates to:
  /// **'Generating…'**
  String get inspectorStatusRunning;

  /// No description provided for @inspectorStatusRunningWithProgress.
  ///
  /// In en, this message translates to:
  /// **'Generating… {percent}%'**
  String inspectorStatusRunningWithProgress(int percent);

  /// No description provided for @inspectorStatusErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Generation failed'**
  String get inspectorStatusErrorTitle;

  /// No description provided for @inspectorRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get inspectorRetry;

  /// No description provided for @inspectorAutoSaveRetrying.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save — retrying…'**
  String get inspectorAutoSaveRetrying;

  /// No description provided for @inspectorAutoSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Changes not saved: {reason}'**
  String inspectorAutoSaveFailed(String reason);

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsApiKeysSection.
  ///
  /// In en, this message translates to:
  /// **'API keys'**
  String get settingsApiKeysSection;

  /// No description provided for @settingsApiKeysHint.
  ///
  /// In en, this message translates to:
  /// **'Keys live in the macOS Keychain / Windows Credential Manager — never in the database, never exported with a project.'**
  String get settingsApiKeysHint;

  /// No description provided for @settingsApiKeyPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'sk-...'**
  String get settingsApiKeyPlaceholder;

  /// No description provided for @settingsApiKeySave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get settingsApiKeySave;

  /// No description provided for @settingsApiKeyClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get settingsApiKeyClear;

  /// No description provided for @settingsApiKeySet.
  ///
  /// In en, this message translates to:
  /// **'Set'**
  String get settingsApiKeySet;

  /// No description provided for @settingsApiKeyNotSet.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get settingsApiKeyNotSet;

  /// No description provided for @settingsApiKeySaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get settingsApiKeySaved;

  /// No description provided for @settingsApiKeySavedUnverified.
  ///
  /// In en, this message translates to:
  /// **'Saved. The key couldn\'t be verified right now (network or service issue) — it will be checked on first use.'**
  String get settingsApiKeySavedUnverified;

  /// No description provided for @settingsApiKeyRejectedInvalid.
  ///
  /// In en, this message translates to:
  /// **'The provider rejected this key as invalid. It was not saved.'**
  String get settingsApiKeyRejectedInvalid;

  /// No description provided for @settingsApiKeyRejectedQuota.
  ///
  /// In en, this message translates to:
  /// **'The key is accepted but the account balance is insufficient. It was not saved — top up the account; replacing the key will not help.'**
  String get settingsApiKeyRejectedQuota;

  /// No description provided for @settingsApiKeyRejectedPolicy.
  ///
  /// In en, this message translates to:
  /// **'The provider blocked the check on content-policy grounds. The key was not saved.'**
  String get settingsApiKeyRejectedPolicy;

  /// No description provided for @settingsApiKeyCleared.
  ///
  /// In en, this message translates to:
  /// **'Cleared'**
  String get settingsApiKeyCleared;

  /// No description provided for @settingsCustomProvidersSection.
  ///
  /// In en, this message translates to:
  /// **'Custom Providers'**
  String get settingsCustomProvidersSection;

  /// No description provided for @settingsCustomProvidersHint.
  ///
  /// In en, this message translates to:
  /// **'OpenAI-compatible endpoints, stored in custom_providers.json. API keys stay in secure storage. Changes take effect after restart.'**
  String get settingsCustomProvidersHint;

  /// No description provided for @settingsCustomProvidersEmpty.
  ///
  /// In en, this message translates to:
  /// **'No custom providers yet'**
  String get settingsCustomProvidersEmpty;

  /// No description provided for @settingsCustomProvidersAdd.
  ///
  /// In en, this message translates to:
  /// **'Add custom provider…'**
  String get settingsCustomProvidersAdd;

  /// No description provided for @settingsCustomProvidersRestartNotice.
  ///
  /// In en, this message translates to:
  /// **'Changes saved — restart InkFrame to apply'**
  String get settingsCustomProvidersRestartNotice;

  /// No description provided for @settingsCustomProviderAddTitle.
  ///
  /// In en, this message translates to:
  /// **'Add custom provider'**
  String get settingsCustomProviderAddTitle;

  /// No description provided for @settingsCustomProviderEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit custom provider'**
  String get settingsCustomProviderEditTitle;

  /// No description provided for @settingsCustomProviderFieldId.
  ///
  /// In en, this message translates to:
  /// **'ID'**
  String get settingsCustomProviderFieldId;

  /// No description provided for @settingsCustomProviderFieldDisplayName.
  ///
  /// In en, this message translates to:
  /// **'Display name'**
  String get settingsCustomProviderFieldDisplayName;

  /// No description provided for @settingsCustomProviderFieldTemplate.
  ///
  /// In en, this message translates to:
  /// **'Template'**
  String get settingsCustomProviderFieldTemplate;

  /// No description provided for @settingsCustomProviderFieldBaseUrl.
  ///
  /// In en, this message translates to:
  /// **'Base URL'**
  String get settingsCustomProviderFieldBaseUrl;

  /// No description provided for @settingsCustomProviderFieldModelId.
  ///
  /// In en, this message translates to:
  /// **'Model ID'**
  String get settingsCustomProviderFieldModelId;

  /// No description provided for @settingsCustomProviderSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get settingsCustomProviderSave;

  /// No description provided for @settingsCustomProviderErrorRequired.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get settingsCustomProviderErrorRequired;

  /// No description provided for @settingsCustomProviderErrorInvalidId.
  ///
  /// In en, this message translates to:
  /// **'Letters, digits, - and _ only; must start with a letter or digit'**
  String get settingsCustomProviderErrorInvalidId;

  /// No description provided for @settingsCustomProviderErrorDuplicateId.
  ///
  /// In en, this message translates to:
  /// **'This ID is already in use'**
  String get settingsCustomProviderErrorDuplicateId;

  /// No description provided for @settingsCustomProviderErrorReservedId.
  ///
  /// In en, this message translates to:
  /// **'Conflicts with a built-in provider'**
  String get settingsCustomProviderErrorReservedId;

  /// No description provided for @settingsCustomProviderErrorInvalidBaseUrl.
  ///
  /// In en, this message translates to:
  /// **'Absolute http(s) URL without query, fragment or credentials'**
  String get settingsCustomProviderErrorInvalidBaseUrl;

  /// No description provided for @settingsCustomProviderDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete provider?'**
  String get settingsCustomProviderDeleteTitle;

  /// No description provided for @settingsCustomProviderDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'\"{name}\" will be removed from the config file. Its API key in secure storage is not deleted.'**
  String settingsCustomProviderDeleteBody(String name);

  /// No description provided for @settingsCustomProviderDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get settingsCustomProviderDeleteConfirm;

  /// No description provided for @settingsCustomProviderSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save. If custom_providers.json is corrupted, fix or remove it and retry.'**
  String get settingsCustomProviderSaveFailed;

  /// No description provided for @settingsCustomProviderLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t read custom_providers.json. If it\'s corrupted, fix or remove it and retry.'**
  String get settingsCustomProviderLoadFailed;

  /// No description provided for @settingsThemeSection.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get settingsThemeSection;

  /// No description provided for @settingsCanvasSection.
  ///
  /// In en, this message translates to:
  /// **'Canvas'**
  String get settingsCanvasSection;

  /// No description provided for @settingsCanvasEdgeColor.
  ///
  /// In en, this message translates to:
  /// **'Connection line color'**
  String get settingsCanvasEdgeColor;

  /// No description provided for @settingsCanvasCardColor.
  ///
  /// In en, this message translates to:
  /// **'Card color'**
  String get settingsCanvasCardColor;

  /// No description provided for @settingsCanvasColorDefault.
  ///
  /// In en, this message translates to:
  /// **'Theme default'**
  String get settingsCanvasColorDefault;

  /// No description provided for @settingsThemeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get settingsThemeDark;

  /// No description provided for @settingsThemeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get settingsThemeLight;

  /// No description provided for @settingsThemeHighContrast.
  ///
  /// In en, this message translates to:
  /// **'High contrast'**
  String get settingsThemeHighContrast;

  /// No description provided for @settingsThemeTextScale.
  ///
  /// In en, this message translates to:
  /// **'Text size'**
  String get settingsThemeTextScale;

  /// No description provided for @settingsLanguageSection.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguageSection;

  /// No description provided for @settingsLanguageEn.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get settingsLanguageEn;

  /// No description provided for @settingsLanguageZh.
  ///
  /// In en, this message translates to:
  /// **'中文'**
  String get settingsLanguageZh;

  /// No description provided for @settingsStorageSection.
  ///
  /// In en, this message translates to:
  /// **'Storage'**
  String get settingsStorageSection;

  /// No description provided for @settingsStorageReadOnlyHint.
  ///
  /// In en, this message translates to:
  /// **'Database location is fixed in this release. Changing it requires a migration not yet implemented.'**
  String get settingsStorageReadOnlyHint;

  /// No description provided for @settingsStorageDatabasePathLabel.
  ///
  /// In en, this message translates to:
  /// **'Database directory'**
  String get settingsStorageDatabasePathLabel;

  /// No description provided for @settingsStorageCopyPath.
  ///
  /// In en, this message translates to:
  /// **'Copy path'**
  String get settingsStorageCopyPath;

  /// No description provided for @settingsStoragePathCopied.
  ///
  /// In en, this message translates to:
  /// **'Path copied to clipboard'**
  String get settingsStoragePathCopied;

  /// No description provided for @settingsBackupSection.
  ///
  /// In en, this message translates to:
  /// **'Backups & restore'**
  String get settingsBackupSection;

  /// No description provided for @settingsBackupHint.
  ///
  /// In en, this message translates to:
  /// **'Daily cold backups of your local database — the last 7 are kept. Restore replaces the database only — media files on disk stay as-is.'**
  String get settingsBackupHint;

  /// No description provided for @settingsBackupNow.
  ///
  /// In en, this message translates to:
  /// **'Back up now'**
  String get settingsBackupNow;

  /// No description provided for @settingsBackupDone.
  ///
  /// In en, this message translates to:
  /// **'Backup created'**
  String get settingsBackupDone;

  /// No description provided for @settingsBackupNoBinaries.
  ///
  /// In en, this message translates to:
  /// **'Bundled PostgreSQL tools not found — reinstall InkFrame to restore them'**
  String get settingsBackupNoBinaries;

  /// No description provided for @settingsBackupFailed.
  ///
  /// In en, this message translates to:
  /// **'Backup failed — see the log folder for details'**
  String get settingsBackupFailed;

  /// No description provided for @settingsBackupTimedOut.
  ///
  /// In en, this message translates to:
  /// **'Backup took too long and was stopped — your database may be very large or the disk slow, so retrying right away will likely time out again'**
  String get settingsBackupTimedOut;

  /// No description provided for @settingsBackupsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No backups yet'**
  String get settingsBackupsEmpty;

  /// Backup list row meta: human size + localized timestamp
  ///
  /// In en, this message translates to:
  /// **'{size} · {date}'**
  String settingsBackupMetaLine(String size, DateTime date);

  /// No description provided for @settingsBackupKindDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get settingsBackupKindDaily;

  /// No description provided for @settingsBackupKindManual.
  ///
  /// In en, this message translates to:
  /// **'Manual'**
  String get settingsBackupKindManual;

  /// No description provided for @settingsBackupKindPreRestore.
  ///
  /// In en, this message translates to:
  /// **'Pre-restore'**
  String get settingsBackupKindPreRestore;

  /// No description provided for @settingsRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get settingsRestore;

  /// No description provided for @restoreConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Restore from backup?'**
  String get restoreConfirmTitle;

  /// No description provided for @restoreConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Replace current data with \"{file}\" ({date})? We\'ll try to create a safety backup first. Running generations will be cancelled, and you\'ll be returned to the home screen. Media files on disk are not rolled back.'**
  String restoreConfirmBody(String file, DateTime date);

  /// No description provided for @restoreDone.
  ///
  /// In en, this message translates to:
  /// **'Restore complete'**
  String get restoreDone;

  /// No description provided for @restoreFailed.
  ///
  /// In en, this message translates to:
  /// **'Restore failed — your data was not changed'**
  String get restoreFailed;

  /// No description provided for @restoreFailedTimedOut.
  ///
  /// In en, this message translates to:
  /// **'Restore took too long and was stopped — your data was not changed. The backup may be very large or the disk slow, so retrying right away will likely time out again'**
  String get restoreFailedTimedOut;

  /// No description provided for @restoreFailedCorrupt.
  ///
  /// In en, this message translates to:
  /// **'Backup file failed verification'**
  String get restoreFailedCorrupt;

  /// No description provided for @restoreFailedVersionNewer.
  ///
  /// In en, this message translates to:
  /// **'This backup was made by a newer version of InkFrame'**
  String get restoreFailedVersionNewer;

  /// No description provided for @restoreAbortedPreBackup.
  ///
  /// In en, this message translates to:
  /// **'Safety backup failed — restore cancelled'**
  String get restoreAbortedPreBackup;

  /// No description provided for @restoreInProgress.
  ///
  /// In en, this message translates to:
  /// **'Restoring…'**
  String get restoreInProgress;

  /// No description provided for @startupErrorRestoreLatest.
  ///
  /// In en, this message translates to:
  /// **'Restore latest backup'**
  String get startupErrorRestoreLatest;

  /// No description provided for @startupErrorDbAuthFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t sign in to the local database: the saved database password doesn\'t match. This usually means the system credential store was cleared, or this data folder came from another computer. Your data is still on disk.'**
  String get startupErrorDbAuthFailed;

  /// No description provided for @startupErrorDbNewerThanApp.
  ///
  /// In en, this message translates to:
  /// **'This database was created by a newer version of InkFrame, and this version can\'t open it. To protect your data, older versions never modify a newer database. Please install the latest InkFrame.'**
  String get startupErrorDbNewerThanApp;

  /// No description provided for @startupErrorDbMigrationFailed.
  ///
  /// In en, this message translates to:
  /// **'Updating the database structure failed. The failed step was rolled back, so your data is intact. Please send the logs in the log folder to the developers.'**
  String get startupErrorDbMigrationFailed;

  /// No description provided for @settingsDiagnosticsSection.
  ///
  /// In en, this message translates to:
  /// **'Diagnostics'**
  String get settingsDiagnosticsSection;

  /// No description provided for @settingsDiagnosticsHint.
  ///
  /// In en, this message translates to:
  /// **'Logs and configuration for bug reports — API keys are never included.'**
  String get settingsDiagnosticsHint;

  /// No description provided for @settingsOpenLogDir.
  ///
  /// In en, this message translates to:
  /// **'Open log folder'**
  String get settingsOpenLogDir;

  /// No description provided for @settingsExportDiagnostics.
  ///
  /// In en, this message translates to:
  /// **'Export diagnostics…'**
  String get settingsExportDiagnostics;

  /// No description provided for @settingsDiagnosticsExported.
  ///
  /// In en, this message translates to:
  /// **'Diagnostics exported'**
  String get settingsDiagnosticsExported;

  /// No description provided for @settingsDiagnosticsExportFailed.
  ///
  /// In en, this message translates to:
  /// **'Export failed — see the log folder for details'**
  String get settingsDiagnosticsExportFailed;

  /// No description provided for @settingsAboutSection.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get settingsAboutSection;

  /// No description provided for @settingsAboutAppNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Application'**
  String get settingsAboutAppNameLabel;

  /// No description provided for @settingsAboutVersionLabel.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get settingsAboutVersionLabel;

  /// No description provided for @settingsAboutSecureStorageLabel.
  ///
  /// In en, this message translates to:
  /// **'Secure storage'**
  String get settingsAboutSecureStorageLabel;

  /// No description provided for @settingsAboutSecureStorageProbing.
  ///
  /// In en, this message translates to:
  /// **'Checking…'**
  String get settingsAboutSecureStorageProbing;

  /// No description provided for @settingsAboutSecureStorageAvailable.
  ///
  /// In en, this message translates to:
  /// **'Available ({backend})'**
  String settingsAboutSecureStorageAvailable(String backend);

  /// No description provided for @settingsAboutSecureStorageUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Unavailable: {reason}'**
  String settingsAboutSecureStorageUnavailable(String reason);

  /// No description provided for @settingsAboutFfmpegLabel.
  ///
  /// In en, this message translates to:
  /// **'Video export (ffmpeg)'**
  String get settingsAboutFfmpegLabel;

  /// No description provided for @settingsAboutFfmpegProbing.
  ///
  /// In en, this message translates to:
  /// **'Checking…'**
  String get settingsAboutFfmpegProbing;

  /// No description provided for @settingsAboutFfmpegAvailable.
  ///
  /// In en, this message translates to:
  /// **'Available ({path})'**
  String settingsAboutFfmpegAvailable(String path);

  /// No description provided for @settingsAboutFfmpegAvailableOnPath.
  ///
  /// In en, this message translates to:
  /// **'Available (found on PATH)'**
  String get settingsAboutFfmpegAvailableOnPath;

  /// No description provided for @settingsAboutFfmpegMissingWindows.
  ///
  /// In en, this message translates to:
  /// **'Not found — video export is disabled. Install via winget (winget install ffmpeg), or set the INKFRAME_FFMPEG environment variable to a custom location'**
  String get settingsAboutFfmpegMissingWindows;

  /// No description provided for @settingsAboutFfmpegMissingMac.
  ///
  /// In en, this message translates to:
  /// **'Not found — video export is disabled. Install via Homebrew (brew install ffmpeg), or set the INKFRAME_FFMPEG environment variable to a custom location'**
  String get settingsAboutFfmpegMissingMac;

  /// No description provided for @settingsAboutLicensesButton.
  ///
  /// In en, this message translates to:
  /// **'Open-source licenses'**
  String get settingsAboutLicensesButton;

  /// No description provided for @settingsAboutLegalese.
  ///
  /// In en, this message translates to:
  /// **'InkFrame is released under the MIT license. Bundled components keep their own licenses: libmpv and FFmpeg (LGPL-2.1), PostgreSQL (PostgreSQL License), and the JetBrains Mono font (SIL OFL 1.1).'**
  String get settingsAboutLegalese;

  /// No description provided for @settingsAboutUpdateCheckButton.
  ///
  /// In en, this message translates to:
  /// **'Check for updates'**
  String get settingsAboutUpdateCheckButton;

  /// No description provided for @settingsAboutUpdateChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking for updates…'**
  String get settingsAboutUpdateChecking;

  /// No description provided for @settingsAboutUpdateUpToDate.
  ///
  /// In en, this message translates to:
  /// **'You\'re on the latest version'**
  String get settingsAboutUpdateUpToDate;

  /// No description provided for @settingsAboutUpdateAvailable.
  ///
  /// In en, this message translates to:
  /// **'New version {version} available'**
  String settingsAboutUpdateAvailable(String version);

  /// No description provided for @settingsAboutUpdateViewRelease.
  ///
  /// In en, this message translates to:
  /// **'View release'**
  String get settingsAboutUpdateViewRelease;

  /// No description provided for @settingsAboutUpdateCheckFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t check for updates'**
  String get settingsAboutUpdateCheckFailed;

  /// No description provided for @settingsAboutUpdateOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open the release page'**
  String get settingsAboutUpdateOpenFailed;

  /// No description provided for @settingsAboutUpdateAutoCheckLabel.
  ///
  /// In en, this message translates to:
  /// **'Check for updates at startup'**
  String get settingsAboutUpdateAutoCheckLabel;

  /// No description provided for @shellKeepLastCanvasTitle.
  ///
  /// In en, this message translates to:
  /// **'Open last canvas on startup'**
  String get shellKeepLastCanvasTitle;

  /// No description provided for @shellKeepLastCanvasSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Reopen the canvas you were last working on when InkFrame starts. Turning this off keeps the record — switch it back on to return to the same canvas.'**
  String get shellKeepLastCanvasSubtitle;

  /// No description provided for @generationMissingKey.
  ///
  /// In en, this message translates to:
  /// **'API key is missing'**
  String get generationMissingKey;

  /// No description provided for @generationInvalidConfig.
  ///
  /// In en, this message translates to:
  /// **'Invalid configuration: {reason}'**
  String generationInvalidConfig(String reason);

  /// No description provided for @generationProviderNotRegistered.
  ///
  /// In en, this message translates to:
  /// **'Provider not registered'**
  String get generationProviderNotRegistered;

  /// No description provided for @resultNodePending.
  ///
  /// In en, this message translates to:
  /// **'Waiting for generation'**
  String get resultNodePending;

  /// No description provided for @nodeStatusReady.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get nodeStatusReady;

  /// No description provided for @nodeStatusDraft.
  ///
  /// In en, this message translates to:
  /// **'Draft'**
  String get nodeStatusDraft;

  /// No description provided for @nodeStatusDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get nodeStatusDone;

  /// No description provided for @nodeStatusPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get nodeStatusPending;

  /// No description provided for @resultNodeImageMissing.
  ///
  /// In en, this message translates to:
  /// **'Image file missing'**
  String get resultNodeImageMissing;

  /// No description provided for @linkModeStart.
  ///
  /// In en, this message translates to:
  /// **'Start link'**
  String get linkModeStart;

  /// No description provided for @linkModeHint.
  ///
  /// In en, this message translates to:
  /// **'Tap a target node to link, or tap empty space to cancel'**
  String get linkModeHint;

  /// No description provided for @linkCreated.
  ///
  /// In en, this message translates to:
  /// **'Link created'**
  String get linkCreated;

  /// No description provided for @linkAlreadyExists.
  ///
  /// In en, this message translates to:
  /// **'Link already exists'**
  String get linkAlreadyExists;

  /// No description provided for @linkSelfNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'Cannot link a node to itself'**
  String get linkSelfNotAllowed;

  /// No description provided for @linkCreateFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to create link'**
  String get linkCreateFailed;

  /// No description provided for @nodeDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete node'**
  String get nodeDelete;

  /// No description provided for @nodeDeleted.
  ///
  /// In en, this message translates to:
  /// **'Node deleted'**
  String get nodeDeleted;

  /// No description provided for @nodesDeleted.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} node deleted} other{{count} nodes deleted}}'**
  String nodesDeleted(int count);

  /// No description provided for @nodeDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to delete node'**
  String get nodeDeleteFailed;

  /// No description provided for @edgeDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to delete link'**
  String get edgeDeleteFailed;

  /// No description provided for @nodeMoveFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to move node'**
  String get nodeMoveFailed;

  /// No description provided for @canvasNodeJoinedLane.
  ///
  /// In en, this message translates to:
  /// **'Moved into lane “{lane}”'**
  String canvasNodeJoinedLane(String lane);

  /// No description provided for @canvasNodeLeftLane.
  ///
  /// In en, this message translates to:
  /// **'Moved out of lane “{lane}”'**
  String canvasNodeLeftLane(String lane);

  /// No description provided for @edgeDeleted.
  ///
  /// In en, this message translates to:
  /// **'Link deleted'**
  String get edgeDeleted;

  /// No description provided for @undoFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t undo'**
  String get undoFailed;

  /// No description provided for @inspectorInputsLabel.
  ///
  /// In en, this message translates to:
  /// **'Inputs'**
  String get inspectorInputsLabel;

  /// No description provided for @inspectorInputsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No input connections'**
  String get inspectorInputsEmpty;

  /// No description provided for @inspectorInputNoImage.
  ///
  /// In en, this message translates to:
  /// **'No finished image yet'**
  String get inspectorInputNoImage;

  /// No description provided for @inspectorInputVideo.
  ///
  /// In en, this message translates to:
  /// **'Source is a video'**
  String get inspectorInputVideo;

  /// No description provided for @inspectorInputDeleted.
  ///
  /// In en, this message translates to:
  /// **'Source deleted'**
  String get inspectorInputDeleted;

  /// No description provided for @inspectorInputUnused.
  ///
  /// In en, this message translates to:
  /// **'Not used by this model'**
  String get inspectorInputUnused;

  /// No description provided for @inspectorRoleReference.
  ///
  /// In en, this message translates to:
  /// **'Reference'**
  String get inspectorRoleReference;

  /// No description provided for @inspectorRoleFirstFrame.
  ///
  /// In en, this message translates to:
  /// **'First frame'**
  String get inspectorRoleFirstFrame;

  /// No description provided for @inspectorRoleLastFrame.
  ///
  /// In en, this message translates to:
  /// **'Last frame'**
  String get inspectorRoleLastFrame;

  /// No description provided for @canvasEdgeLabelReference.
  ///
  /// In en, this message translates to:
  /// **'Reference'**
  String get canvasEdgeLabelReference;

  /// No description provided for @inspectorRemoveInput.
  ///
  /// In en, this message translates to:
  /// **'Remove input'**
  String get inspectorRemoveInput;

  /// No description provided for @inspectorInputsLabelCounted.
  ///
  /// In en, this message translates to:
  /// **'Inputs ({count}/{max})'**
  String inspectorInputsLabelCounted(int count, int max);

  /// No description provided for @inspectorInputsOverLimit.
  ///
  /// In en, this message translates to:
  /// **'Exceeds provider limit ({max}); extra reference images are ignored'**
  String inspectorInputsOverLimit(int max);

  /// No description provided for @inspectorPresetsSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to save preset'**
  String get inspectorPresetsSaveFailed;

  /// No description provided for @inspectorCharactersImportFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to import character'**
  String get inspectorCharactersImportFailed;

  /// No description provided for @inspectorCharactersLabel.
  ///
  /// In en, this message translates to:
  /// **'Characters'**
  String get inspectorCharactersLabel;

  /// No description provided for @inspectorCharactersEmpty.
  ///
  /// In en, this message translates to:
  /// **'No characters yet'**
  String get inspectorCharactersEmpty;

  /// No description provided for @inspectorCharactersUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This model ignores reference images'**
  String get inspectorCharactersUnsupported;

  /// No description provided for @inspectorCharactersOverLimit.
  ///
  /// In en, this message translates to:
  /// **'Reference images over limit ({requested}/{max}); these characters won\'t be fully used: {names}'**
  String inspectorCharactersOverLimit(int requested, int max, String names);

  /// No description provided for @inspectorCharactersSaveFromReference.
  ///
  /// In en, this message translates to:
  /// **'Save reference as character'**
  String get inspectorCharactersSaveFromReference;

  /// No description provided for @inspectorCharactersSaveFromReferenceHint.
  ///
  /// In en, this message translates to:
  /// **'Saves the image from “{source}” as a new character'**
  String inspectorCharactersSaveFromReferenceHint(String source);

  /// No description provided for @inspectorCharactersSaveFromReferenceDisabled.
  ///
  /// In en, this message translates to:
  /// **'Connect an image node to this node first'**
  String get inspectorCharactersSaveFromReferenceDisabled;

  /// No description provided for @inspectorCharactersImportFile.
  ///
  /// In en, this message translates to:
  /// **'Import image file'**
  String get inspectorCharactersImportFile;

  /// No description provided for @inspectorCharactersDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'New character'**
  String get inspectorCharactersDialogTitle;

  /// No description provided for @inspectorCharactersNameHint.
  ///
  /// In en, this message translates to:
  /// **'Character name'**
  String get inspectorCharactersNameHint;

  /// No description provided for @inspectorCharactersSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get inspectorCharactersSave;

  /// No description provided for @inspectorPresetsLabel.
  ///
  /// In en, this message translates to:
  /// **'Prompt presets'**
  String get inspectorPresetsLabel;

  /// No description provided for @inspectorPresetsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No presets yet'**
  String get inspectorPresetsEmpty;

  /// No description provided for @inspectorPresetsSaveCurrent.
  ///
  /// In en, this message translates to:
  /// **'Save current as preset'**
  String get inspectorPresetsSaveCurrent;

  /// No description provided for @inspectorPresetsDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'New preset'**
  String get inspectorPresetsDialogTitle;

  /// No description provided for @inspectorPresetsNameHint.
  ///
  /// In en, this message translates to:
  /// **'Preset name'**
  String get inspectorPresetsNameHint;

  /// No description provided for @batchResultsLabel.
  ///
  /// In en, this message translates to:
  /// **'Batch results'**
  String get batchResultsLabel;

  /// No description provided for @inspectorShotNotesLabel.
  ///
  /// In en, this message translates to:
  /// **'Shot notes'**
  String get inspectorShotNotesLabel;

  /// No description provided for @inspectorShotNotesHint.
  ///
  /// In en, this message translates to:
  /// **'Describe this shot (camera, action, mood)…'**
  String get inspectorShotNotesHint;

  /// No description provided for @inspectorShotGenerateImage.
  ///
  /// In en, this message translates to:
  /// **'Generate image from notes'**
  String get inspectorShotGenerateImage;

  /// No description provided for @inspectorShotGenerateVideo.
  ///
  /// In en, this message translates to:
  /// **'Generate video from notes'**
  String get inspectorShotGenerateVideo;

  /// No description provided for @inspectorShotLinkFailed.
  ///
  /// In en, this message translates to:
  /// **'Image node added, but linking failed'**
  String get inspectorShotLinkFailed;

  /// No description provided for @inspectorShotDurationLabel.
  ///
  /// In en, this message translates to:
  /// **'Intended duration'**
  String get inspectorShotDurationLabel;

  /// No description provided for @inspectorShotCameraLabel.
  ///
  /// In en, this message translates to:
  /// **'Intended camera movement'**
  String get inspectorShotCameraLabel;

  /// No description provided for @inspectorShotParamUnset.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get inspectorShotParamUnset;

  /// No description provided for @inspectorShotParamHint.
  ///
  /// In en, this message translates to:
  /// **'Recorded as intent — the provider you pick when generating decides what is actually supported.'**
  String get inspectorShotParamHint;

  /// No description provided for @sequencePreviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Sequence preview'**
  String get sequencePreviewTitle;

  /// No description provided for @sequencePreviewDisabledTooltip.
  ///
  /// In en, this message translates to:
  /// **'Link shots with narrative edges to preview a sequence'**
  String get sequencePreviewDisabledTooltip;

  /// No description provided for @sequencePreviewEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing to preview yet'**
  String get sequencePreviewEmpty;

  /// No description provided for @sequencePreviewNoArtifact.
  ///
  /// In en, this message translates to:
  /// **'Not generated yet'**
  String get sequencePreviewNoArtifact;

  /// No description provided for @sequencePreviewShotCounter.
  ///
  /// In en, this message translates to:
  /// **'Shot {index} of {total}'**
  String sequencePreviewShotCounter(int index, int total);

  /// No description provided for @sequencePreviewPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous shot'**
  String get sequencePreviewPrevious;

  /// No description provided for @sequencePreviewNext.
  ///
  /// In en, this message translates to:
  /// **'Next shot'**
  String get sequencePreviewNext;

  /// No description provided for @sequencePreviewReplay.
  ///
  /// In en, this message translates to:
  /// **'Replay from the start'**
  String get sequencePreviewReplay;

  /// No description provided for @sequencePreviewMissingFile.
  ///
  /// In en, this message translates to:
  /// **'File is missing'**
  String get sequencePreviewMissingFile;

  /// No description provided for @canvasAddImageNode.
  ///
  /// In en, this message translates to:
  /// **'Add image node'**
  String get canvasAddImageNode;

  /// No description provided for @canvasAddVideoNode.
  ///
  /// In en, this message translates to:
  /// **'Add video node'**
  String get canvasAddVideoNode;

  /// No description provided for @canvasAddShotNode.
  ///
  /// In en, this message translates to:
  /// **'Add shot node'**
  String get canvasAddShotNode;

  /// No description provided for @canvasAddNodeFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to add node'**
  String get canvasAddNodeFailed;

  /// No description provided for @inspectorVideoPromptLabel.
  ///
  /// In en, this message translates to:
  /// **'Video prompt'**
  String get inspectorVideoPromptLabel;

  /// No description provided for @inspectorVideoDurationLabel.
  ///
  /// In en, this message translates to:
  /// **'Duration (seconds)'**
  String get inspectorVideoDurationLabel;

  /// No description provided for @inspectorVideoDurationOption.
  ///
  /// In en, this message translates to:
  /// **'{seconds}s'**
  String inspectorVideoDurationOption(int seconds);

  /// No description provided for @inspectorVideoCameraLabel.
  ///
  /// In en, this message translates to:
  /// **'Camera movement'**
  String get inspectorVideoCameraLabel;

  /// No description provided for @cameraStatic.
  ///
  /// In en, this message translates to:
  /// **'Static'**
  String get cameraStatic;

  /// No description provided for @cameraPushIn.
  ///
  /// In en, this message translates to:
  /// **'Dolly in'**
  String get cameraPushIn;

  /// No description provided for @cameraPullOut.
  ///
  /// In en, this message translates to:
  /// **'Dolly out'**
  String get cameraPullOut;

  /// No description provided for @cameraPanLeft.
  ///
  /// In en, this message translates to:
  /// **'Pan left'**
  String get cameraPanLeft;

  /// No description provided for @cameraPanRight.
  ///
  /// In en, this message translates to:
  /// **'Pan right'**
  String get cameraPanRight;

  /// No description provided for @cameraTiltUp.
  ///
  /// In en, this message translates to:
  /// **'Tilt up'**
  String get cameraTiltUp;

  /// No description provided for @cameraTiltDown.
  ///
  /// In en, this message translates to:
  /// **'Tilt down'**
  String get cameraTiltDown;

  /// No description provided for @cameraTruckLeft.
  ///
  /// In en, this message translates to:
  /// **'Truck left'**
  String get cameraTruckLeft;

  /// No description provided for @cameraTruckRight.
  ///
  /// In en, this message translates to:
  /// **'Truck right'**
  String get cameraTruckRight;

  /// No description provided for @cameraTracking.
  ///
  /// In en, this message translates to:
  /// **'Tracking'**
  String get cameraTracking;

  /// No description provided for @cameraPedestalUp.
  ///
  /// In en, this message translates to:
  /// **'Pedestal up'**
  String get cameraPedestalUp;

  /// No description provided for @cameraPedestalDown.
  ///
  /// In en, this message translates to:
  /// **'Pedestal down'**
  String get cameraPedestalDown;

  /// No description provided for @cameraOrbit.
  ///
  /// In en, this message translates to:
  /// **'Arc'**
  String get cameraOrbit;

  /// No description provided for @inspectorShotSizeLabel.
  ///
  /// In en, this message translates to:
  /// **'Shot size'**
  String get inspectorShotSizeLabel;

  /// No description provided for @inspectorCameraAngleLabel.
  ///
  /// In en, this message translates to:
  /// **'Camera angle'**
  String get inspectorCameraAngleLabel;

  /// No description provided for @inspectorMotionStrengthLabel.
  ///
  /// In en, this message translates to:
  /// **'Motion strength'**
  String get inspectorMotionStrengthLabel;

  /// No description provided for @inspectorFocalLengthLabel.
  ///
  /// In en, this message translates to:
  /// **'Focal length'**
  String get inspectorFocalLengthLabel;

  /// No description provided for @inspectorShotLanguageUnset.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get inspectorShotLanguageUnset;

  /// No description provided for @shotSizeExtremeLongShot.
  ///
  /// In en, this message translates to:
  /// **'Extreme long shot ELS'**
  String get shotSizeExtremeLongShot;

  /// No description provided for @shotSizeLongShot.
  ///
  /// In en, this message translates to:
  /// **'Long shot LS'**
  String get shotSizeLongShot;

  /// No description provided for @shotSizeMediumShot.
  ///
  /// In en, this message translates to:
  /// **'Medium shot MS'**
  String get shotSizeMediumShot;

  /// No description provided for @shotSizeMediumCloseUp.
  ///
  /// In en, this message translates to:
  /// **'Medium close-up MCU'**
  String get shotSizeMediumCloseUp;

  /// No description provided for @shotSizeCloseUp.
  ///
  /// In en, this message translates to:
  /// **'Close-up CU'**
  String get shotSizeCloseUp;

  /// No description provided for @shotSizeExtremeCloseUp.
  ///
  /// In en, this message translates to:
  /// **'Extreme close-up ECU'**
  String get shotSizeExtremeCloseUp;

  /// No description provided for @cameraAngleEyeLevel.
  ///
  /// In en, this message translates to:
  /// **'Eye level'**
  String get cameraAngleEyeLevel;

  /// No description provided for @cameraAngleHigh.
  ///
  /// In en, this message translates to:
  /// **'High angle'**
  String get cameraAngleHigh;

  /// No description provided for @cameraAngleLow.
  ///
  /// In en, this message translates to:
  /// **'Low angle'**
  String get cameraAngleLow;

  /// No description provided for @cameraAngleBirdsEye.
  ///
  /// In en, this message translates to:
  /// **'Bird\'s eye'**
  String get cameraAngleBirdsEye;

  /// No description provided for @cameraAngleDutch.
  ///
  /// In en, this message translates to:
  /// **'Dutch angle'**
  String get cameraAngleDutch;

  /// No description provided for @focalLengthMm.
  ///
  /// In en, this message translates to:
  /// **'{mm}mm'**
  String focalLengthMm(int mm);

  /// No description provided for @galleryParamShotLanguage.
  ///
  /// In en, this message translates to:
  /// **'Shot language'**
  String get galleryParamShotLanguage;

  /// No description provided for @inspectorVideoModeAuto.
  ///
  /// In en, this message translates to:
  /// **'Mode: auto-detected from inputs'**
  String get inspectorVideoModeAuto;

  /// No description provided for @inspectorVideoGenerateDisabledEmptyPrompt.
  ///
  /// In en, this message translates to:
  /// **'Write a prompt first'**
  String get inspectorVideoGenerateDisabledEmptyPrompt;

  /// No description provided for @inspectorVideoGenerateDisabledNoKey.
  ///
  /// In en, this message translates to:
  /// **'Configure API key in Settings'**
  String get inspectorVideoGenerateDisabledNoKey;

  /// No description provided for @inspectorVideoGenerate.
  ///
  /// In en, this message translates to:
  /// **'Generate video'**
  String get inspectorVideoGenerate;

  /// Video lightbox close tooltip
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get lightboxClose;

  /// Video lightbox play/pause tooltip
  ///
  /// In en, this message translates to:
  /// **'Play / Pause'**
  String get lightboxPlayPause;

  /// Fallback workspace name shown before the user names their studio
  ///
  /// In en, this message translates to:
  /// **'My Studio'**
  String get studioDefaultName;

  /// No description provided for @studioRecentProjects.
  ///
  /// In en, this message translates to:
  /// **'Recent Projects'**
  String get studioRecentProjects;

  /// No description provided for @studioNewProject.
  ///
  /// In en, this message translates to:
  /// **'New Project'**
  String get studioNewProject;

  /// No description provided for @studioLibrary.
  ///
  /// In en, this message translates to:
  /// **'LIBRARY'**
  String get studioLibrary;

  /// No description provided for @studioLibraryProjects.
  ///
  /// In en, this message translates to:
  /// **'Projects'**
  String get studioLibraryProjects;

  /// No description provided for @studioEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No projects yet'**
  String get studioEmptyTitle;

  /// No description provided for @studioEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Create your first project to start building storyboards.'**
  String get studioEmptySubtitle;

  /// No description provided for @studioErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Failed to load projects'**
  String get studioErrorTitle;

  /// No description provided for @studioErrorRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get studioErrorRetry;

  /// No description provided for @studioOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get studioOpenSettings;

  /// No description provided for @studioNewProjectDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Create new project'**
  String get studioNewProjectDialogTitle;

  /// No description provided for @studioNewProjectNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Project name'**
  String get studioNewProjectNameLabel;

  /// No description provided for @studioNewProjectNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Sunset Heist'**
  String get studioNewProjectNameHint;

  /// No description provided for @studioNewProjectErrorEmpty.
  ///
  /// In en, this message translates to:
  /// **'Project name is required'**
  String get studioNewProjectErrorEmpty;

  /// No description provided for @studioNewProjectErrorTooLong.
  ///
  /// In en, this message translates to:
  /// **'Project name must be 60 characters or fewer'**
  String get studioNewProjectErrorTooLong;

  /// No description provided for @studioNewProjectErrorDuplicate.
  ///
  /// In en, this message translates to:
  /// **'A project with this name already exists'**
  String get studioNewProjectErrorDuplicate;

  /// No description provided for @studioNewProjectFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to create project'**
  String get studioNewProjectFailed;

  /// No description provided for @studioCreate.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get studioCreate;

  /// No description provided for @studioRenameProject.
  ///
  /// In en, this message translates to:
  /// **'Rename project'**
  String get studioRenameProject;

  /// No description provided for @studioRename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get studioRename;

  /// No description provided for @studioRenameFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to rename project'**
  String get studioRenameFailed;

  /// No description provided for @studioDeleteProject.
  ///
  /// In en, this message translates to:
  /// **'Delete project'**
  String get studioDeleteProject;

  /// No description provided for @studioDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get studioDelete;

  /// No description provided for @studioDeleteConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete project?'**
  String get studioDeleteConfirmTitle;

  /// No description provided for @studioDeleteConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'The project and its canvases will be moved out of your library.'**
  String get studioDeleteConfirmBody;

  /// No description provided for @studioDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to delete project'**
  String get studioDeleteFailed;

  /// No description provided for @studioManageCanvases.
  ///
  /// In en, this message translates to:
  /// **'Manage canvases'**
  String get studioManageCanvases;

  /// No description provided for @studioExportProject.
  ///
  /// In en, this message translates to:
  /// **'Export project…'**
  String get studioExportProject;

  /// No description provided for @studioExportProjectDone.
  ///
  /// In en, this message translates to:
  /// **'Project exported'**
  String get studioExportProjectDone;

  /// No description provided for @studioExportProjectFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to export project'**
  String get studioExportProjectFailed;

  /// No description provided for @studioImportProject.
  ///
  /// In en, this message translates to:
  /// **'Import project…'**
  String get studioImportProject;

  /// No description provided for @importInProgress.
  ///
  /// In en, this message translates to:
  /// **'Importing…'**
  String get importInProgress;

  /// No description provided for @importDone.
  ///
  /// In en, this message translates to:
  /// **'Project imported'**
  String get importDone;

  /// No description provided for @importFailedFormat.
  ///
  /// In en, this message translates to:
  /// **'Not an InkFrame project archive'**
  String get importFailedFormat;

  /// No description provided for @importFailedVersionNewer.
  ///
  /// In en, this message translates to:
  /// **'This archive was made by a newer version of InkFrame'**
  String get importFailedVersionNewer;

  /// No description provided for @importFailedCorrupt.
  ///
  /// In en, this message translates to:
  /// **'Archive failed verification'**
  String get importFailedCorrupt;

  /// No description provided for @importFailed.
  ///
  /// In en, this message translates to:
  /// **'Import failed'**
  String get importFailed;

  /// No description provided for @studioTrash.
  ///
  /// In en, this message translates to:
  /// **'Trash'**
  String get studioTrash;

  /// No description provided for @studioTrashEmpty.
  ///
  /// In en, this message translates to:
  /// **'Trash is empty'**
  String get studioTrashEmpty;

  /// No description provided for @studioRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get studioRestore;

  /// No description provided for @studioTrashDeletedAt.
  ///
  /// In en, this message translates to:
  /// **'Deleted {date}'**
  String studioTrashDeletedAt(DateTime date);

  /// No description provided for @studioRestoreFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t restore'**
  String get studioRestoreFailed;

  /// No description provided for @studioRenameCanvas.
  ///
  /// In en, this message translates to:
  /// **'Rename canvas'**
  String get studioRenameCanvas;

  /// No description provided for @studioRenameCanvasFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to rename canvas'**
  String get studioRenameCanvasFailed;

  /// No description provided for @studioCanvasDeleteConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete canvas?'**
  String get studioCanvasDeleteConfirmTitle;

  /// No description provided for @studioCanvasDeleteConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'The canvas will be removed from this project.'**
  String get studioCanvasDeleteConfirmBody;

  /// No description provided for @studioDeleteCanvasFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to delete canvas'**
  String get studioDeleteCanvasFailed;

  /// No description provided for @studioNoCanvases.
  ///
  /// In en, this message translates to:
  /// **'No canvases in this project'**
  String get studioNoCanvases;

  /// No description provided for @commonClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get commonClose;

  /// No description provided for @commonUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get commonUndo;

  /// No description provided for @studioProjectMenuTooltip.
  ///
  /// In en, this message translates to:
  /// **'Project options'**
  String get studioProjectMenuTooltip;

  /// Project card meta line: real creation month + canvas count
  ///
  /// In en, this message translates to:
  /// **'{date} · {count, plural, =1{1 canvas} other{{count} canvases}}'**
  String studioProjectMetaLine(DateTime date, int count);

  /// No description provided for @canvasDefaultName.
  ///
  /// In en, this message translates to:
  /// **'Untitled Canvas'**
  String get canvasDefaultName;

  /// No description provided for @studioOpenCanvasFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open canvas'**
  String get studioOpenCanvasFailed;

  /// No description provided for @studioNoKeyBannerText.
  ///
  /// In en, this message translates to:
  /// **'No provider API key configured — generation needs one.'**
  String get studioNoKeyBannerText;

  /// No description provided for @studioNoKeyBannerAction.
  ///
  /// In en, this message translates to:
  /// **'Configure in Settings'**
  String get studioNoKeyBannerAction;

  /// No description provided for @studioCreateSampleProject.
  ///
  /// In en, this message translates to:
  /// **'Create sample project'**
  String get studioCreateSampleProject;

  /// No description provided for @studioCreateSampleFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t create sample project'**
  String get studioCreateSampleFailed;

  /// No description provided for @onboardingTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome to InkFrame'**
  String get onboardingTitle;

  /// No description provided for @onboardingTabWelcome.
  ///
  /// In en, this message translates to:
  /// **'Welcome'**
  String get onboardingTabWelcome;

  /// No description provided for @onboardingTabKeys.
  ///
  /// In en, this message translates to:
  /// **'Set up a key'**
  String get onboardingTabKeys;

  /// No description provided for @onboardingTabFirstProject.
  ///
  /// In en, this message translates to:
  /// **'First project'**
  String get onboardingTabFirstProject;

  /// No description provided for @onboardingSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get onboardingSkip;

  /// No description provided for @onboardingNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get onboardingNext;

  /// No description provided for @onboardingStartEmpty.
  ///
  /// In en, this message translates to:
  /// **'Start empty'**
  String get onboardingStartEmpty;

  /// No description provided for @onboardingFooterHint.
  ///
  /// In en, this message translates to:
  /// **'All of this can be changed later in Settings.'**
  String get onboardingFooterHint;

  /// No description provided for @onboardingKeysTitle.
  ///
  /// In en, this message translates to:
  /// **'Set up one API key'**
  String get onboardingKeysTitle;

  /// No description provided for @onboardingKeysBody.
  ///
  /// In en, this message translates to:
  /// **'InkFrame uses your own API keys (BYOK) at no markup. One key is enough to get started — add the rest any time in Settings.'**
  String get onboardingKeysBody;

  /// No description provided for @onboardingKeyLabel.
  ///
  /// In en, this message translates to:
  /// **'API Key'**
  String get onboardingKeyLabel;

  /// No description provided for @onboardingKeyVerify.
  ///
  /// In en, this message translates to:
  /// **'Verify'**
  String get onboardingKeyVerify;

  /// No description provided for @onboardingKeyVerified.
  ///
  /// In en, this message translates to:
  /// **'Verified · written to {store}'**
  String onboardingKeyVerified(String store);

  /// Label for a provider row drawn in the design that has no adapter in this build
  ///
  /// In en, this message translates to:
  /// **'{name} (coming soon)'**
  String onboardingProviderComingSoon(String name);

  /// No description provided for @onboardingProviderGemini.
  ///
  /// In en, this message translates to:
  /// **'Google Gemini'**
  String get onboardingProviderGemini;

  /// No description provided for @onboardingProviderGeminiNote.
  ///
  /// In en, this message translates to:
  /// **'Available worldwide, fastest way to a verified key'**
  String get onboardingProviderGeminiNote;

  /// No description provided for @onboardingProviderFal.
  ///
  /// In en, this message translates to:
  /// **'fal.ai'**
  String get onboardingProviderFal;

  /// No description provided for @onboardingProviderFalNote.
  ///
  /// In en, this message translates to:
  /// **'Images and video in one place, widest model range'**
  String get onboardingProviderFalNote;

  /// No description provided for @onboardingProviderDashscope.
  ///
  /// In en, this message translates to:
  /// **'DashScope (Alibaba)'**
  String get onboardingProviderDashscope;

  /// No description provided for @onboardingProviderDashscopeNote.
  ///
  /// In en, this message translates to:
  /// **'Direct access inside mainland China, Kling and Wanx'**
  String get onboardingProviderDashscopeNote;

  /// No description provided for @onboardingRegionGlobal.
  ///
  /// In en, this message translates to:
  /// **'Global'**
  String get onboardingRegionGlobal;

  /// No description provided for @onboardingRegionChina.
  ///
  /// In en, this message translates to:
  /// **'China'**
  String get onboardingRegionChina;

  /// No description provided for @onboardingStepSampleTitle.
  ///
  /// In en, this message translates to:
  /// **'Start creating'**
  String get onboardingStepSampleTitle;

  /// No description provided for @onboardingStepSampleBody.
  ///
  /// In en, this message translates to:
  /// **'Create a sample project to explore the canvas, or start from an empty Studio.'**
  String get onboardingStepSampleBody;

  /// No description provided for @canvasEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'This canvas is empty'**
  String get canvasEmptyTitle;

  /// No description provided for @canvasEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Add your first node to start storyboarding.'**
  String get canvasEmptySubtitle;

  /// No description provided for @canvasEmptyAddImage.
  ///
  /// In en, this message translates to:
  /// **'Add image node'**
  String get canvasEmptyAddImage;

  /// No description provided for @canvasEmptyAddVideo.
  ///
  /// In en, this message translates to:
  /// **'Add video node'**
  String get canvasEmptyAddVideo;

  /// No description provided for @canvasEmptyAddShot.
  ///
  /// In en, this message translates to:
  /// **'Add shot node'**
  String get canvasEmptyAddShot;

  /// No description provided for @canvasSelectionCount.
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String canvasSelectionCount(int count);

  /// No description provided for @canvasRenderQueueStatusQueued.
  ///
  /// In en, this message translates to:
  /// **'Queued'**
  String get canvasRenderQueueStatusQueued;

  /// Tasks popover above the status-bar task capsule — tooltip on the per-job cancel link that stops a running or queued generation
  ///
  /// In en, this message translates to:
  /// **'Cancel job'**
  String get canvasRenderQueueCancel;

  /// Window chrome minimize button a11y label
  ///
  /// In en, this message translates to:
  /// **'Minimize'**
  String get windowMinimize;

  /// Window chrome maximize/restore button a11y label
  ///
  /// In en, this message translates to:
  /// **'Maximize'**
  String get windowMaximize;

  /// Window chrome close button a11y label
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get windowClose;

  /// No description provided for @closeAppTitle.
  ///
  /// In en, this message translates to:
  /// **'Close InkFrame?'**
  String get closeAppTitle;

  /// No description provided for @closeAppWarning.
  ///
  /// In en, this message translates to:
  /// **'You will lose {count, plural, =1{1 generation} other{{count} generations}}. You may have already been charged.'**
  String closeAppWarning(int count);

  /// No description provided for @closeAppKeepOpen.
  ///
  /// In en, this message translates to:
  /// **'Keep open'**
  String get closeAppKeepOpen;

  /// No description provided for @closeAppAnyway.
  ///
  /// In en, this message translates to:
  /// **'Close anyway'**
  String get closeAppAnyway;

  /// No description provided for @laneAdd.
  ///
  /// In en, this message translates to:
  /// **'Add lane'**
  String get laneAdd;

  /// No description provided for @laneNewTitle.
  ///
  /// In en, this message translates to:
  /// **'New lane'**
  String get laneNewTitle;

  /// No description provided for @laneEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit lane'**
  String get laneEditTitle;

  /// No description provided for @laneNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get laneNameLabel;

  /// No description provided for @laneNameHint.
  ///
  /// In en, this message translates to:
  /// **'Lane name'**
  String get laneNameHint;

  /// No description provided for @laneStyleLabel.
  ///
  /// In en, this message translates to:
  /// **'Style prompt'**
  String get laneStyleLabel;

  /// No description provided for @laneStyleHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. warm sunset lighting, candlelit'**
  String get laneStyleHint;

  /// No description provided for @laneTintLabel.
  ///
  /// In en, this message translates to:
  /// **'Tint'**
  String get laneTintLabel;

  /// No description provided for @laneTintAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get laneTintAuto;

  /// No description provided for @laneDialogSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get laneDialogSave;

  /// No description provided for @laneDialogCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get laneDialogCancel;

  /// No description provided for @laneDirectionToggle.
  ///
  /// In en, this message translates to:
  /// **'Toggle lane direction'**
  String get laneDirectionToggle;

  /// No description provided for @laneDirectionUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t read the lane direction — switching is off until the canvas reloads'**
  String get laneDirectionUnavailable;

  /// No description provided for @laneUntitled.
  ///
  /// In en, this message translates to:
  /// **'Untitled lane'**
  String get laneUntitled;

  /// No description provided for @laneCreateFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to create lane'**
  String get laneCreateFailed;

  /// No description provided for @laneUpdateFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to update lane'**
  String get laneUpdateFailed;

  /// No description provided for @laneDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to delete lane'**
  String get laneDeleteFailed;

  /// No description provided for @laneCollapse.
  ///
  /// In en, this message translates to:
  /// **'Collapse lane'**
  String get laneCollapse;

  /// No description provided for @laneExpand.
  ///
  /// In en, this message translates to:
  /// **'Expand lane'**
  String get laneExpand;

  /// No description provided for @laneCollapsedTag.
  ///
  /// In en, this message translates to:
  /// **'Collapsed'**
  String get laneCollapsedTag;

  /// No description provided for @laneInherits.
  ///
  /// In en, this message translates to:
  /// **'Inherits {lane}'**
  String laneInherits(String lane);

  /// No description provided for @laneStyleNote.
  ///
  /// In en, this message translates to:
  /// **'Prepended automatically when nodes in this lane generate. Prompts are the model contract — keep them in English.'**
  String get laneStyleNote;

  /// No description provided for @laneTintAutoHit.
  ///
  /// In en, this message translates to:
  /// **'Auto picks from the prompt — matched “{keywords}” → {hex}.'**
  String laneTintAutoHit(String keywords, String hex);

  /// No description provided for @laneTintAutoMiss.
  ///
  /// In en, this message translates to:
  /// **'Auto picks from the prompt — no keyword matched, no tint is drawn.'**
  String get laneTintAutoMiss;

  /// No description provided for @lanePreviewLabel.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get lanePreviewLabel;

  /// No description provided for @laneDialogThicknessNote.
  ///
  /// In en, this message translates to:
  /// **'Thickness is not set here — drag the divider.'**
  String get laneDialogThicknessNote;

  /// No description provided for @laneDirectionHorizontal.
  ///
  /// In en, this message translates to:
  /// **'Horizontal'**
  String get laneDirectionHorizontal;

  /// No description provided for @laneDirectionVertical.
  ///
  /// In en, this message translates to:
  /// **'Vertical'**
  String get laneDirectionVertical;

  /// No description provided for @inspectorPromptPreviewLabel.
  ///
  /// In en, this message translates to:
  /// **'Final prompt preview'**
  String get inspectorPromptPreviewLabel;

  /// No description provided for @inspectorIgnoreLaneStyle.
  ///
  /// In en, this message translates to:
  /// **'Ignore lane style'**
  String get inspectorIgnoreLaneStyle;

  /// No description provided for @baseStyleEditTooltip.
  ///
  /// In en, this message translates to:
  /// **'Base style'**
  String get baseStyleEditTooltip;

  /// No description provided for @baseStyleEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Project base style'**
  String get baseStyleEditTitle;

  /// No description provided for @baseStylePrefixLabel.
  ///
  /// In en, this message translates to:
  /// **'Prefix (prepended to every prompt)'**
  String get baseStylePrefixLabel;

  /// No description provided for @baseStylePrefixHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. cinematic film still'**
  String get baseStylePrefixHint;

  /// No description provided for @baseStyleSuffixLabel.
  ///
  /// In en, this message translates to:
  /// **'Suffix (appended to every prompt)'**
  String get baseStyleSuffixLabel;

  /// No description provided for @baseStyleSuffixHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 8k, highly detailed'**
  String get baseStyleSuffixHint;

  /// No description provided for @baseStylePresetsLabel.
  ///
  /// In en, this message translates to:
  /// **'Presets'**
  String get baseStylePresetsLabel;

  /// No description provided for @baseStylePresetCinematic.
  ///
  /// In en, this message translates to:
  /// **'Cinematic'**
  String get baseStylePresetCinematic;

  /// No description provided for @baseStylePresetAnime.
  ///
  /// In en, this message translates to:
  /// **'Anime'**
  String get baseStylePresetAnime;

  /// No description provided for @baseStylePresetGhibli.
  ///
  /// In en, this message translates to:
  /// **'Ghibli'**
  String get baseStylePresetGhibli;

  /// No description provided for @baseStylePresetCyberpunk.
  ///
  /// In en, this message translates to:
  /// **'Cyberpunk'**
  String get baseStylePresetCyberpunk;

  /// No description provided for @baseStylePresetInkwash.
  ///
  /// In en, this message translates to:
  /// **'Ink wash'**
  String get baseStylePresetInkwash;

  /// No description provided for @baseStylePresetPhoto.
  ///
  /// In en, this message translates to:
  /// **'Photographic'**
  String get baseStylePresetPhoto;

  /// No description provided for @baseStylePreset3d.
  ///
  /// In en, this message translates to:
  /// **'3D animation'**
  String get baseStylePreset3d;

  /// No description provided for @baseStyleUpdateFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to update base style'**
  String get baseStyleUpdateFailed;

  /// No description provided for @commonRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get commonRetry;

  /// No description provided for @galleryEntryLabel.
  ///
  /// In en, this message translates to:
  /// **'Gallery'**
  String get galleryEntryLabel;

  /// No description provided for @galleryEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No generated assets yet'**
  String get galleryEmptyTitle;

  /// No description provided for @galleryEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Images and videos generated on this project\'s canvases will appear here.'**
  String get galleryEmptySubtitle;

  /// No description provided for @galleryLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to load gallery'**
  String get galleryLoadFailed;

  /// No description provided for @galleryFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get galleryFilterAll;

  /// No description provided for @galleryFilterCanvasAll.
  ///
  /// In en, this message translates to:
  /// **'All canvases'**
  String get galleryFilterCanvasAll;

  /// No description provided for @gallerySearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search canvas name…'**
  String get gallerySearchHint;

  /// No description provided for @galleryFilterClear.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get galleryFilterClear;

  /// No description provided for @galleryFilterNoMatches.
  ///
  /// In en, this message translates to:
  /// **'No results match the current filters'**
  String get galleryFilterNoMatches;

  /// No description provided for @gallerySaveAsCharacter.
  ///
  /// In en, this message translates to:
  /// **'Save as character'**
  String get gallerySaveAsCharacter;

  /// No description provided for @gallerySavedAsCharacter.
  ///
  /// In en, this message translates to:
  /// **'Character saved'**
  String get gallerySavedAsCharacter;

  /// No description provided for @galleryKindImage.
  ///
  /// In en, this message translates to:
  /// **'Image'**
  String get galleryKindImage;

  /// No description provided for @galleryKindVideo.
  ///
  /// In en, this message translates to:
  /// **'Video'**
  String get galleryKindVideo;

  /// No description provided for @galleryFilterActiveChip.
  ///
  /// In en, this message translates to:
  /// **'Filters active'**
  String get galleryFilterActiveChip;

  /// Gallery tool bar count of currently visible (post-filter) assets, shown next to the project name
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No assets} =1{1 asset} other{{count} assets}}'**
  String galleryItemCount(int count);

  /// No description provided for @exportVideoLabel.
  ///
  /// In en, this message translates to:
  /// **'Export video'**
  String get exportVideoLabel;

  /// No description provided for @exportVideoReadyTooltip.
  ///
  /// In en, this message translates to:
  /// **'Join the video shots on this canvas into one mp4, in narrative-chain order'**
  String get exportVideoReadyTooltip;

  /// No description provided for @exportVideoNoResultsTooltip.
  ///
  /// In en, this message translates to:
  /// **'No video results on this canvas yet'**
  String get exportVideoNoResultsTooltip;

  /// No description provided for @exportVideoNoProjectTooltip.
  ///
  /// In en, this message translates to:
  /// **'No project context — reopen this canvas from Studio'**
  String get exportVideoNoProjectTooltip;

  /// No description provided for @exportVideoDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Export video'**
  String get exportVideoDialogTitle;

  /// No description provided for @exportVideoDialogHint.
  ///
  /// In en, this message translates to:
  /// **'Selected clips are joined in list order. Re-runs of the same shot are listed too — only the current take of each is selected.'**
  String get exportVideoDialogHint;

  /// No description provided for @exportVideoOutputNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Output file name (optional)'**
  String get exportVideoOutputNameLabel;

  /// No description provided for @exportVideoOutputNameHint.
  ///
  /// In en, this message translates to:
  /// **'Leave empty for a timestamped name'**
  String get exportVideoOutputNameHint;

  /// No description provided for @exportVideoInvalidName.
  ///
  /// In en, this message translates to:
  /// **'File name cannot contain \\ / : * ? \" < > |, \'..\', control characters, or reserved device names'**
  String get exportVideoInvalidName;

  /// No description provided for @exportVideoOverwriteWarning.
  ///
  /// In en, this message translates to:
  /// **'A file with this name already exists — exporting will overwrite it.'**
  String get exportVideoOverwriteWarning;

  /// No description provided for @exportVideoCancelExport.
  ///
  /// In en, this message translates to:
  /// **'Cancel export'**
  String get exportVideoCancelExport;

  /// No description provided for @exportVideoOlderTake.
  ///
  /// In en, this message translates to:
  /// **'Earlier take'**
  String get exportVideoOlderTake;

  /// No description provided for @exportVideoAlternateTake.
  ///
  /// In en, this message translates to:
  /// **'Alternate for this shot'**
  String get exportVideoAlternateTake;

  /// No description provided for @exportVideoMoveUp.
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get exportVideoMoveUp;

  /// No description provided for @exportVideoMoveDown.
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get exportVideoMoveDown;

  /// No description provided for @exportVideoStart.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get exportVideoStart;

  /// Snackbar after a successful video export; path is project-relative
  ///
  /// In en, this message translates to:
  /// **'Exported to {path}'**
  String exportVideoSuccess(String path);

  /// No description provided for @exportVideoCopyPath.
  ///
  /// In en, this message translates to:
  /// **'Copy path'**
  String get exportVideoCopyPath;

  /// No description provided for @exportVideoPathCopied.
  ///
  /// In en, this message translates to:
  /// **'Path copied to clipboard'**
  String get exportVideoPathCopied;

  /// No description provided for @exportVideoFfmpegMissing.
  ///
  /// In en, this message translates to:
  /// **'ffmpeg not found — install it and retry (set the INKFRAME_FFMPEG environment variable to use a custom location)'**
  String get exportVideoFfmpegMissing;

  /// No description provided for @exportVideoOutputReplaceFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t replace the existing video — it may be open in a video player. Your render is safe as {name}: close that app and export again, or rename it to .mp4 yourself.'**
  String exportVideoOutputReplaceFailed(String name);

  /// Full-screen startup failure surface title shown when the embedded database fails to start or migrate
  ///
  /// In en, this message translates to:
  /// **'InkFrame couldn\'t start'**
  String get startupErrorTitle;

  /// Startup failure surface body explaining the database boot failure and reassuring data durability
  ///
  /// In en, this message translates to:
  /// **'The embedded database failed to start or upgrade. Your projects on disk are safe. Review the logs below, then retry.'**
  String get startupErrorBody;

  /// Label above the log directory path on the startup failure surface
  ///
  /// In en, this message translates to:
  /// **'Log directory'**
  String get startupErrorLogPathLabel;

  /// Button that opens the log directory in the OS file browser from the startup failure surface
  ///
  /// In en, this message translates to:
  /// **'Open log directory'**
  String get startupErrorOpenLogDir;

  /// Tooltip / semantics label of the ⌘K chip that opens the command palette
  ///
  /// In en, this message translates to:
  /// **'Command palette'**
  String get commandPaletteTooltip;

  /// No description provided for @commandPaletteEntryPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Search projects, nodes, outputs…'**
  String get commandPaletteEntryPlaceholder;

  /// No description provided for @commandPaletteSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Type a command…'**
  String get commandPaletteSearchHint;

  /// No description provided for @commandPaletteNoResults.
  ///
  /// In en, this message translates to:
  /// **'No matching commands'**
  String get commandPaletteNoResults;

  /// Command palette action — leave canvas/gallery/settings and return to the Studio home
  ///
  /// In en, this message translates to:
  /// **'Back to Studio'**
  String get commandBackToStudio;

  /// Canvas toolbar "More" menu item that opens the script import dialog
  ///
  /// In en, this message translates to:
  /// **'Import script…'**
  String get canvasAddImportScript;

  /// Empty-canvas CTA that opens the script import dialog
  ///
  /// In en, this message translates to:
  /// **'Import script'**
  String get canvasEmptyImportScript;

  /// No description provided for @scriptImportTitle.
  ///
  /// In en, this message translates to:
  /// **'Import script'**
  String get scriptImportTitle;

  /// No description provided for @scriptImportHint.
  ///
  /// In en, this message translates to:
  /// **'Paste your script. Each shot becomes a node, chained in order.'**
  String get scriptImportHint;

  /// No description provided for @scriptImportStrategyLabel.
  ///
  /// In en, this message translates to:
  /// **'Split by'**
  String get scriptImportStrategyLabel;

  /// No description provided for @scriptImportStrategyBlankLine.
  ///
  /// In en, this message translates to:
  /// **'Blank line'**
  String get scriptImportStrategyBlankLine;

  /// No description provided for @scriptImportStrategyPerLine.
  ///
  /// In en, this message translates to:
  /// **'Every line'**
  String get scriptImportStrategyPerLine;

  /// No description provided for @scriptImportPreviewLabel.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get scriptImportPreviewLabel;

  /// No description provided for @scriptImportPreviewEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing to import yet.'**
  String get scriptImportPreviewEmpty;

  /// Script import preview header: how many shots the current text splits into
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 shot} other{{count} shots}}'**
  String scriptImportShotCount(int count);

  /// Script import dialog confirm button; count = shots the pasted script splits into (0 = nothing yet, button disabled)
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Create shots} =1{Create 1 shot} other{Create {count} shots}}'**
  String scriptImportConfirm(int count);

  /// Snackbar after a successful script import
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 shot added to the canvas} other{{count} shots added to the canvas}}'**
  String scriptImportDone(int count);

  /// No description provided for @scriptImportFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t import the script. Nothing was added to the canvas.'**
  String get scriptImportFailed;

  /// No description provided for @scriptImportStrategyAi.
  ///
  /// In en, this message translates to:
  /// **'AI split'**
  String get scriptImportStrategyAi;

  /// No description provided for @scriptImportAiNeedsKey.
  ///
  /// In en, this message translates to:
  /// **'Add a Claude API key in Settings › API keys to use AI split.'**
  String get scriptImportAiNeedsKey;

  /// No description provided for @scriptImportAiIntro.
  ///
  /// In en, this message translates to:
  /// **'Claude reads the script and proposes shots with framing, camera move and duration. Nothing is added to the canvas until you create the shots.'**
  String get scriptImportAiIntro;

  /// No description provided for @scriptImportAiStart.
  ///
  /// In en, this message translates to:
  /// **'Start split'**
  String get scriptImportAiStart;

  /// No description provided for @scriptImportAiRunning.
  ///
  /// In en, this message translates to:
  /// **'Splitting the script…'**
  String get scriptImportAiRunning;

  /// No description provided for @scriptImportAiStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get scriptImportAiStop;

  /// No description provided for @scriptImportAiRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get scriptImportAiRetry;

  /// No description provided for @scriptImportAiFailed.
  ///
  /// In en, this message translates to:
  /// **'Split failed: {reason}'**
  String scriptImportAiFailed(String reason);

  /// No description provided for @scriptImportAiStale.
  ///
  /// In en, this message translates to:
  /// **'The script changed after this split. Split again to create shots.'**
  String get scriptImportAiStale;

  /// No description provided for @scriptImportAiResplit.
  ///
  /// In en, this message translates to:
  /// **'Split again'**
  String get scriptImportAiResplit;

  /// No description provided for @scriptImportAiFeedbackHint.
  ///
  /// In en, this message translates to:
  /// **'What should change? (optional)'**
  String get scriptImportAiFeedbackHint;

  /// No description provided for @scriptImportAiSettingLabel.
  ///
  /// In en, this message translates to:
  /// **'Detected language and setting'**
  String get scriptImportAiSettingLabel;

  /// No description provided for @scriptImportAiLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get scriptImportAiLanguage;

  /// No description provided for @scriptImportAiEra.
  ///
  /// In en, this message translates to:
  /// **'Era'**
  String get scriptImportAiEra;

  /// No description provided for @scriptImportAiRegion.
  ///
  /// In en, this message translates to:
  /// **'Region'**
  String get scriptImportAiRegion;

  /// No description provided for @scriptImportAiCulture.
  ///
  /// In en, this message translates to:
  /// **'Culture'**
  String get scriptImportAiCulture;

  /// No description provided for @scriptImportAiArtStyle.
  ///
  /// In en, this message translates to:
  /// **'Art style'**
  String get scriptImportAiArtStyle;

  /// No description provided for @scriptImportAiUsage.
  ///
  /// In en, this message translates to:
  /// **'{tokens} tokens · about {cost}'**
  String scriptImportAiUsage(int tokens, String cost);

  /// No description provided for @inspectorGroupModel.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get inspectorGroupModel;

  /// No description provided for @inspectorGroupKeyframes.
  ///
  /// In en, this message translates to:
  /// **'Keyframes'**
  String get inspectorGroupKeyframes;

  /// No description provided for @inspectorGroupCamera.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get inspectorGroupCamera;

  /// No description provided for @inspectorGroupShot.
  ///
  /// In en, this message translates to:
  /// **'Shot'**
  String get inspectorGroupShot;

  /// No description provided for @inspectorEstimatedCostLabel.
  ///
  /// In en, this message translates to:
  /// **'Est. cost'**
  String get inspectorEstimatedCostLabel;

  /// No description provided for @inspectorCameraUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This provider has no camera-movement control'**
  String get inspectorCameraUnsupported;

  /// No description provided for @renderQueueConcurrency.
  ///
  /// In en, this message translates to:
  /// **'Concurrency {count}'**
  String renderQueueConcurrency(int count);

  /// No description provided for @renderQueueLocate.
  ///
  /// In en, this message translates to:
  /// **'Locate'**
  String get renderQueueLocate;

  /// No description provided for @canvasToolSelect.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get canvasToolSelect;

  /// No description provided for @canvasToolPan.
  ///
  /// In en, this message translates to:
  /// **'Pan'**
  String get canvasToolPan;

  /// No description provided for @canvasToolLink.
  ///
  /// In en, this message translates to:
  /// **'Link'**
  String get canvasToolLink;

  /// No description provided for @canvasToolTextNode.
  ///
  /// In en, this message translates to:
  /// **'Text node'**
  String get canvasToolTextNode;

  /// No description provided for @canvasToolImageNode.
  ///
  /// In en, this message translates to:
  /// **'Image node'**
  String get canvasToolImageNode;

  /// No description provided for @canvasToolVideoNode.
  ///
  /// In en, this message translates to:
  /// **'Video node'**
  String get canvasToolVideoNode;

  /// No description provided for @canvasToolLane.
  ///
  /// In en, this message translates to:
  /// **'Lane'**
  String get canvasToolLane;

  /// No description provided for @canvasToolShotNode.
  ///
  /// In en, this message translates to:
  /// **'Shot node'**
  String get canvasToolShotNode;

  /// No description provided for @canvasToolMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get canvasToolMore;

  /// Second shortcut hint in the Pan tool tooltip, after the H key: holding the Space bar pans temporarily
  ///
  /// In en, this message translates to:
  /// **'hold Space'**
  String get canvasToolPanHoldSpace;

  /// Canvas New menu (opened by dragging a wire from a node's output port to empty space, double-clicking empty canvas, Tab, or right-click > New…): placeholder of the search box at the top. Typing filters the menu items.
  ///
  /// In en, this message translates to:
  /// **'Type to search…'**
  String get canvasCreateMenuSearchHint;

  /// Canvas New menu: the only row shown when the search text matches no item
  ///
  /// In en, this message translates to:
  /// **'No matching actions'**
  String get canvasCreateMenuNoMatch;

  /// Canvas New menu, opened by dragging a wire out of an image node: create a video config node at the drop point and link the image to it as its first frame
  ///
  /// In en, this message translates to:
  /// **'First frame · New video'**
  String get canvasCreateMenuAsFirstFrame;

  /// Canvas New menu, opened by dragging a wire out of an image node: create a video config node and link the image to it as its last frame
  ///
  /// In en, this message translates to:
  /// **'Last frame · New video'**
  String get canvasCreateMenuAsLastFrame;

  /// Canvas New menu, opened by dragging a wire out of an image node: create an image config node and link the image to it as a reference image
  ///
  /// In en, this message translates to:
  /// **'Reference · New image'**
  String get canvasCreateMenuAsReference;

  /// Canvas New menu, opened by dragging a wire out of a config node: create a config node of the same type and link it as the next shot in the story order
  ///
  /// In en, this message translates to:
  /// **'Next shot (narrative)'**
  String get canvasCreateMenuNextShot;

  /// No description provided for @canvasCreateMenuImageConfig.
  ///
  /// In en, this message translates to:
  /// **'Image config'**
  String get canvasCreateMenuImageConfig;

  /// No description provided for @canvasCreateMenuVideoConfig.
  ///
  /// In en, this message translates to:
  /// **'Video config'**
  String get canvasCreateMenuVideoConfig;

  /// No description provided for @canvasCreateMenuText.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get canvasCreateMenuText;

  /// No description provided for @canvasCreateMenuShot.
  ///
  /// In en, this message translates to:
  /// **'Shot'**
  String get canvasCreateMenuShot;

  /// Canvas New menu without a wire: opens the New lane dialog (the four rows above it create nodes of that type)
  ///
  /// In en, this message translates to:
  /// **'Lane'**
  String get canvasCreateMenuLane;

  /// Canvas right-click menu on empty space: opens the New menu (search and create a node) at the click point
  ///
  /// In en, this message translates to:
  /// **'New…'**
  String get canvasBlankMenuNew;

  /// No description provided for @canvasBlankMenuSelectAll.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get canvasBlankMenuSelectAll;

  /// Canvas right-click menu on empty space: same as the Fit cell of the zoom bar and Shift+1 — zooms out (never in) so every node on the canvas fits in view
  ///
  /// In en, this message translates to:
  /// **'Fit view'**
  String get canvasBlankMenuFitView;

  /// Canvas right-click menu on a node: generate from this image / video config node (same as Generate on the prompt bar). Greyed out unless exactly one config node with a non-empty prompt is targeted
  ///
  /// In en, this message translates to:
  /// **'Generate'**
  String get canvasNodeMenuGenerate;

  /// Canvas right-click menu on a node: copy each selected config node (same type, settings and lane), placed slightly down and to the right. Links and results are not copied
  ///
  /// In en, this message translates to:
  /// **'Duplicate'**
  String get canvasNodeMenuDuplicate;

  /// Canvas right-click menu on a result node with an image: create a project character from that image (asks for a name first)
  ///
  /// In en, this message translates to:
  /// **'Save as character'**
  String get canvasNodeMenuSaveAsCharacter;

  /// Canvas right-click menu on a node: opens a submenu listing this canvas's lanes; picking one moves the selected nodes into it
  ///
  /// In en, this message translates to:
  /// **'Add to lane'**
  String get canvasNodeMenuAddToLane;

  /// Last item of the Add to lane submenu: take the selected nodes out of their lanes
  ///
  /// In en, this message translates to:
  /// **'Remove from lane'**
  String get canvasNodeMenuRemoveFromLane;

  /// Canvas right-click menu on a node: switch to the Sequence tab and move the playhead to the shot this node belongs to
  ///
  /// In en, this message translates to:
  /// **'Locate in sequence'**
  String get canvasNodeMenuLocateInSequence;

  /// Canvas right-click menu on a node: delete the selected nodes (an Undo notification follows)
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get canvasNodeMenuDelete;

  /// Name given to a node made by Duplicate: the original node's name plus a copy suffix
  ///
  /// In en, this message translates to:
  /// **'{name} copy'**
  String canvasNodeCopyName(String name);

  /// Canvas left sidebar: the Outline page — rail button tooltip and the panel title
  ///
  /// In en, this message translates to:
  /// **'Outline'**
  String get leftRailOutline;

  /// Canvas left sidebar: the Assets page — rail button tooltip and the panel title
  ///
  /// In en, this message translates to:
  /// **'Assets'**
  String get leftRailAssets;

  /// Canvas left sidebar: the Characters page — rail button tooltip and the panel title
  ///
  /// In en, this message translates to:
  /// **'Characters'**
  String get leftRailCharacters;

  /// Canvas left sidebar: bottom rail button that opens Settings on the Shortcuts page
  ///
  /// In en, this message translates to:
  /// **'Keyboard shortcuts'**
  String get leftRailShortcuts;

  /// Canvas left sidebar: toggle button label while the panel is open; the tooltip appends the key binding in code (Ctrl+backslash, or Cmd+backslash on macOS)
  ///
  /// In en, this message translates to:
  /// **'Collapse sidebar'**
  String get leftRailCollapse;

  /// Canvas left sidebar: toggle button label while the panel is collapsed; the tooltip appends the key binding in code
  ///
  /// In en, this message translates to:
  /// **'Expand sidebar'**
  String get leftRailExpand;

  /// Tooltip of the canvas switcher pill in the Outline panel header (current canvas name + caret; opens the project's canvas list)
  ///
  /// In en, this message translates to:
  /// **'Switch canvas'**
  String get leftRailSwitchCanvas;

  /// Placeholder of the Outline filter field; matches node names and prompts, case-insensitive
  ///
  /// In en, this message translates to:
  /// **'Filter shots, nodes…'**
  String get leftRailOutlineFilterHint;

  /// Outline panel empty state: the canvas has no config nodes
  ///
  /// In en, this message translates to:
  /// **'No config nodes on this canvas yet'**
  String get leftRailOutlineEmpty;

  /// Outline group header: shots on the narrative chain that do not belong to any lane
  ///
  /// In en, this message translates to:
  /// **'No lane'**
  String get leftRailGroupNoLane;

  /// Outline group header: config nodes that are not on the narrative chain (listed last, unnumbered)
  ///
  /// In en, this message translates to:
  /// **'Not in sequence'**
  String get leftRailGroupNotInSequence;

  /// Monospace count after an Outline lane / no-lane group name
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 shot} other{{count} shots}}'**
  String leftRailGroupShotCount(int count);

  /// Outline row second line: the node is an image config node
  ///
  /// In en, this message translates to:
  /// **'Image config'**
  String get leftRailTypeImageConfig;

  /// Outline row second line: the node is a video config node
  ///
  /// In en, this message translates to:
  /// **'Video config'**
  String get leftRailTypeVideoConfig;

  /// Outline row second line: the node is a shot (storyboard) node
  ///
  /// In en, this message translates to:
  /// **'Shot'**
  String get leftRailTypeShot;

  /// Outline row status: no active job, no result yet, the prompt is filled in
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get leftRailStatusReady;

  /// Outline row status: no active job, no result yet, the prompt is empty
  ///
  /// In en, this message translates to:
  /// **'Draft'**
  String get leftRailStatusDraft;

  /// Outline child row under a shot: its latest generated result is an image
  ///
  /// In en, this message translates to:
  /// **'Final · image'**
  String get leftRailArtifactImage;

  /// Outline child row under a shot: its latest generated result is a video
  ///
  /// In en, this message translates to:
  /// **'Final · video'**
  String get leftRailArtifactVideo;

  /// Outline child row when the shot has more than one result: label is leftRailArtifactImage / leftRailArtifactVideo, count is the total number of results
  ///
  /// In en, this message translates to:
  /// **'{label} · {count} in all'**
  String leftRailArtifactCount(String label, int count);

  /// Assets panel segment: only results generated on the current canvas
  ///
  /// In en, this message translates to:
  /// **'This canvas'**
  String get leftRailAssetsThisCanvas;

  /// Assets panel segment: results from every canvas of the project
  ///
  /// In en, this message translates to:
  /// **'Whole project'**
  String get leftRailAssetsWholeProject;

  /// Assets panel type chip: every result in the current segment, with its count
  ///
  /// In en, this message translates to:
  /// **'All {count}'**
  String leftRailAssetsKindAll(int count);

  /// Assets panel type chip: image results in the current segment, with their count
  ///
  /// In en, this message translates to:
  /// **'Images {count}'**
  String leftRailAssetsKindImage(int count);

  /// Assets panel type chip: video results in the current segment, with their count
  ///
  /// In en, this message translates to:
  /// **'Videos {count}'**
  String leftRailAssetsKindVideo(int count);

  /// Assets grid caption when the source config node has exactly one result; name is the source config node's name
  ///
  /// In en, this message translates to:
  /// **'{name} · final'**
  String leftRailAssetFinal(String name);

  /// Assets grid caption when the source config node has several results; take numbers them oldest first, starting at 1
  ///
  /// In en, this message translates to:
  /// **'{name} · take {take}'**
  String leftRailAssetTake(String name, int take);

  /// Link at the bottom of the Assets panel: opens the project's Gallery tab
  ///
  /// In en, this message translates to:
  /// **'Open all in Gallery ›'**
  String get leftRailAssetsOpenGallery;

  /// Assets panel empty state
  ///
  /// In en, this message translates to:
  /// **'No generated assets yet'**
  String get leftRailAssetsEmpty;

  /// Assets panel when the shell has no active project
  ///
  /// In en, this message translates to:
  /// **'Open a project to see its assets'**
  String get leftRailAssetsNoProject;

  /// Characters page of the canvas left sidebar when the shell has no active project
  ///
  /// In en, this message translates to:
  /// **'Open a project to manage its characters'**
  String get leftRailCharactersNoProject;

  /// Placeholder of the filter field at the top of the Characters page; matches character names, case-insensitive
  ///
  /// In en, this message translates to:
  /// **'Search characters…'**
  String get leftRailCharacterFilterHint;

  /// No description provided for @canvasZoomFit.
  ///
  /// In en, this message translates to:
  /// **'Fit'**
  String get canvasZoomFit;

  /// No description provided for @canvasZoomIn.
  ///
  /// In en, this message translates to:
  /// **'Zoom in'**
  String get canvasZoomIn;

  /// No description provided for @canvasZoomOut.
  ///
  /// In en, this message translates to:
  /// **'Zoom out'**
  String get canvasZoomOut;

  /// No description provided for @promptBarBaseStyle.
  ///
  /// In en, this message translates to:
  /// **'Base style'**
  String get promptBarBaseStyle;

  /// No description provided for @promptBarAttached.
  ///
  /// In en, this message translates to:
  /// **'Attached'**
  String get promptBarAttached;

  /// No description provided for @promptBarChars.
  ///
  /// In en, this message translates to:
  /// **'{count} chars'**
  String promptBarChars(int count);

  /// No description provided for @inspectorTabProperties.
  ///
  /// In en, this message translates to:
  /// **'Properties'**
  String get inspectorTabProperties;

  /// No description provided for @inspectorTabHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get inspectorTabHistory;

  /// Inspector History tab — caption above the take list; {name} is the config node the takes were generated from
  ///
  /// In en, this message translates to:
  /// **'All takes of {name}'**
  String inspectorHistoryHeading(String name);

  /// Inspector History tab — one generated result; numbered oldest first, so the first one ever generated is Take 1
  ///
  /// In en, this message translates to:
  /// **'Take {number}'**
  String inspectorHistoryTake(int number);

  /// Inspector History tab: label of the only take when a config has exactly one result (same rule as the asset tiles' 'final').
  ///
  /// In en, this message translates to:
  /// **'Final'**
  String get inspectorHistoryFinal;

  /// Inspector History tab — the seed a take was generated with (only shown when it was recorded)
  ///
  /// In en, this message translates to:
  /// **'Seed {seed}'**
  String inspectorHistorySeed(int seed);

  /// Inspector History tab — marks a take that feeds another node downstream (as its first frame, last frame or reference)
  ///
  /// In en, this message translates to:
  /// **'In use'**
  String get inspectorHistoryInUse;

  /// No description provided for @inspectorHistoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing generated yet'**
  String get inspectorHistoryEmpty;

  /// No description provided for @inspectorHintFollowsSelection.
  ///
  /// In en, this message translates to:
  /// **'Parameters follow the selected node'**
  String get inspectorHintFollowsSelection;

  /// Status-bar task capsule — number of jobs generating right now
  ///
  /// In en, this message translates to:
  /// **'Generating {count}'**
  String taskCapsuleRunning(int count);

  /// Status-bar task capsule — number of jobs waiting for a slot
  ///
  /// In en, this message translates to:
  /// **'Queued {count}'**
  String taskCapsuleQueued(int count);

  /// Status-bar task capsule when every job has finished — how many finished jobs are still listed
  ///
  /// In en, this message translates to:
  /// **'Tasks {count}'**
  String taskCapsuleTotal(int count);

  /// Status-bar task capsule when every job has finished — how many of them failed
  ///
  /// In en, this message translates to:
  /// **'Failed {count}'**
  String taskCapsuleFailed(int count);

  /// No description provided for @taskPopoverTitle.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get taskPopoverTitle;

  /// No description provided for @renderQueueClearDone.
  ///
  /// In en, this message translates to:
  /// **'Clear finished'**
  String get renderQueueClearDone;

  /// No description provided for @renderQueueStatusRunning.
  ///
  /// In en, this message translates to:
  /// **'Generating'**
  String get renderQueueStatusRunning;

  /// No description provided for @renderQueueStatusDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get renderQueueStatusDone;

  /// No description provided for @renderQueueStatusFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get renderQueueStatusFailed;

  /// No description provided for @renderQueueStatusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get renderQueueStatusCancelled;

  /// No description provided for @statusBarNodesEdges.
  ///
  /// In en, this message translates to:
  /// **'{nodes} nodes · {edges} edges'**
  String statusBarNodesEdges(int nodes, int edges);

  /// No description provided for @statusBarSelected.
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String statusBarSelected(int count);

  /// No description provided for @statusBarStorage.
  ///
  /// In en, this message translates to:
  /// **'Storage {path}'**
  String statusBarStorage(String path);

  /// No description provided for @statusBarProjects.
  ///
  /// In en, this message translates to:
  /// **'{count} projects'**
  String statusBarProjects(int count);

  /// Tab-bar button on the Canvas tab — switches to the Sequence tab and moves the playhead to the shot of the selected node
  ///
  /// In en, this message translates to:
  /// **'View in sequence'**
  String get shellActionViewInSequence;

  /// No description provided for @shellActionExportVideo.
  ///
  /// In en, this message translates to:
  /// **'Export video'**
  String get shellActionExportVideo;

  /// No description provided for @shellMenuFile.
  ///
  /// In en, this message translates to:
  /// **'File'**
  String get shellMenuFile;

  /// No description provided for @shellMenuEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get shellMenuEdit;

  /// No description provided for @shellMenuCanvas.
  ///
  /// In en, this message translates to:
  /// **'Canvas'**
  String get shellMenuCanvas;

  /// No description provided for @shellMenuNode.
  ///
  /// In en, this message translates to:
  /// **'Node'**
  String get shellMenuNode;

  /// No description provided for @shellMenuWindow.
  ///
  /// In en, this message translates to:
  /// **'Window'**
  String get shellMenuWindow;

  /// No description provided for @shellMenuHelp.
  ///
  /// In en, this message translates to:
  /// **'Help'**
  String get shellMenuHelp;

  /// No description provided for @shellTabStudio.
  ///
  /// In en, this message translates to:
  /// **'Studio'**
  String get shellTabStudio;

  /// No description provided for @shellTabCanvas.
  ///
  /// In en, this message translates to:
  /// **'Canvas'**
  String get shellTabCanvas;

  /// No description provided for @shellTabSequence.
  ///
  /// In en, this message translates to:
  /// **'Sequence'**
  String get shellTabSequence;

  /// No description provided for @shellTabGallery.
  ///
  /// In en, this message translates to:
  /// **'Gallery'**
  String get shellTabGallery;

  /// No description provided for @shellTabExport.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get shellTabExport;

  /// No description provided for @shellBreadcrumbNoProject.
  ///
  /// In en, this message translates to:
  /// **'No project'**
  String get shellBreadcrumbNoProject;

  /// No description provided for @shellCloseOverlay.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get shellCloseOverlay;

  /// No description provided for @shellGoToStudio.
  ///
  /// In en, this message translates to:
  /// **'Go to Studio'**
  String get shellGoToStudio;

  /// No description provided for @shellCanvasEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No canvas open'**
  String get shellCanvasEmptyTitle;

  /// No description provided for @shellCanvasEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Pick a canvas in Studio and it opens right here.'**
  String get shellCanvasEmptyBody;

  /// No description provided for @shellSequenceEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Open a canvas first, then preview its narrative chain here.'**
  String get shellSequenceEmptyBody;

  /// No description provided for @shellExportEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Open a canvas first, then export its video results here.'**
  String get shellExportEmptyBody;

  /// No description provided for @galleryFilterGroupScope.
  ///
  /// In en, this message translates to:
  /// **'Scope'**
  String get galleryFilterGroupScope;

  /// No description provided for @galleryFilterGroupType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get galleryFilterGroupType;

  /// No description provided for @galleryFilterGroupModel.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get galleryFilterGroupModel;

  /// No description provided for @galleryFilterGroupMark.
  ///
  /// In en, this message translates to:
  /// **'Marks'**
  String get galleryFilterGroupMark;

  /// No description provided for @galleryFilterAllInProject.
  ///
  /// In en, this message translates to:
  /// **'All in project'**
  String get galleryFilterAllInProject;

  /// No description provided for @galleryMarkCurrentLine.
  ///
  /// In en, this message translates to:
  /// **'Current line'**
  String get galleryMarkCurrentLine;

  /// No description provided for @galleryMarkInSequence.
  ///
  /// In en, this message translates to:
  /// **'In sequence'**
  String get galleryMarkInSequence;

  /// No description provided for @galleryThumbMedium.
  ///
  /// In en, this message translates to:
  /// **'M'**
  String get galleryThumbMedium;

  /// No description provided for @galleryThumbLarge.
  ///
  /// In en, this message translates to:
  /// **'L'**
  String get galleryThumbLarge;

  /// No description provided for @galleryThumbXLarge.
  ///
  /// In en, this message translates to:
  /// **'XL'**
  String get galleryThumbXLarge;

  /// No description provided for @galleryPanelInfo.
  ///
  /// In en, this message translates to:
  /// **'Info'**
  String get galleryPanelInfo;

  /// No description provided for @galleryPanelLineage.
  ///
  /// In en, this message translates to:
  /// **'Lineage'**
  String get galleryPanelLineage;

  /// No description provided for @galleryGroupParams.
  ///
  /// In en, this message translates to:
  /// **'Generation parameters'**
  String get galleryGroupParams;

  /// No description provided for @galleryGroupPrompt.
  ///
  /// In en, this message translates to:
  /// **'Prompt'**
  String get galleryGroupPrompt;

  /// No description provided for @galleryParamProvider.
  ///
  /// In en, this message translates to:
  /// **'Provider'**
  String get galleryParamProvider;

  /// No description provided for @galleryParamDuration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get galleryParamDuration;

  /// No description provided for @galleryParamCamera.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get galleryParamCamera;

  /// No description provided for @galleryParamKeyframes.
  ///
  /// In en, this message translates to:
  /// **'Keyframes'**
  String get galleryParamKeyframes;

  /// No description provided for @galleryParamPrompt.
  ///
  /// In en, this message translates to:
  /// **'Final prompt'**
  String get galleryParamPrompt;

  /// No description provided for @galleryParamBaseStyle.
  ///
  /// In en, this message translates to:
  /// **'Base style'**
  String get galleryParamBaseStyle;

  /// No description provided for @galleryKeyframeRef.
  ///
  /// In en, this message translates to:
  /// **'{role} ← {source}'**
  String galleryKeyframeRef(String role, String source);

  /// No description provided for @galleryLineageTitle.
  ///
  /// In en, this message translates to:
  /// **'Lineage · current line'**
  String get galleryLineageTitle;

  /// No description provided for @galleryLineageShotText.
  ///
  /// In en, this message translates to:
  /// **'Shot text'**
  String get galleryLineageShotText;

  /// No description provided for @galleryLineageChosenOf.
  ///
  /// In en, this message translates to:
  /// **'chosen from {count} results'**
  String galleryLineageChosenOf(int count);

  /// No description provided for @galleryLineageBranches.
  ///
  /// In en, this message translates to:
  /// **'+{count} branches'**
  String galleryLineageBranches(int count);

  /// No description provided for @galleryLineageCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current item'**
  String get galleryLineageCurrent;

  /// No description provided for @galleryLineageInSequence.
  ///
  /// In en, this message translates to:
  /// **'in sequence {index}'**
  String galleryLineageInSequence(String index);

  /// No description provided for @galleryLocateInCanvas.
  ///
  /// In en, this message translates to:
  /// **'Locate in canvas'**
  String get galleryLocateInCanvas;

  /// No description provided for @galleryBreadcrumbAll.
  ///
  /// In en, this message translates to:
  /// **'All assets'**
  String get galleryBreadcrumbAll;

  /// No description provided for @galleryCounts.
  ///
  /// In en, this message translates to:
  /// **'{images} images · {videos} videos'**
  String galleryCounts(int images, int videos);

  /// No description provided for @galleryItemsShort.
  ///
  /// In en, this message translates to:
  /// **'{count} items'**
  String galleryItemsShort(int count);

  /// No description provided for @statusBarGallery.
  ///
  /// In en, this message translates to:
  /// **'{count} items · {selected} selected'**
  String statusBarGallery(int count, int selected);

  /// No description provided for @statusBarGalleryHint.
  ///
  /// In en, this message translates to:
  /// **'Space to preview · ↑↓ to switch · double-click to enlarge'**
  String get statusBarGalleryHint;

  /// No description provided for @galleryTimeJustNow.
  ///
  /// In en, this message translates to:
  /// **'just now'**
  String get galleryTimeJustNow;

  /// No description provided for @galleryTimeMinutesAgo.
  ///
  /// In en, this message translates to:
  /// **'{count} min ago'**
  String galleryTimeMinutesAgo(int count);

  /// No description provided for @galleryTimeHoursAgo.
  ///
  /// In en, this message translates to:
  /// **'{count} h ago'**
  String galleryTimeHoursAgo(int count);

  /// No description provided for @galleryTimeDaysAgo.
  ///
  /// In en, this message translates to:
  /// **'{count} d ago'**
  String galleryTimeDaysAgo(int count);

  /// No description provided for @gallerySourceLine.
  ///
  /// In en, this message translates to:
  /// **'{canvas} · {time}'**
  String gallerySourceLine(String canvas, String time);

  /// No description provided for @galleryNoSelection.
  ///
  /// In en, this message translates to:
  /// **'Select an asset to see its details'**
  String get galleryNoSelection;

  /// No description provided for @studioLibraryHeading.
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get studioLibraryHeading;

  /// No description provided for @studioLibraryAllProjects.
  ///
  /// In en, this message translates to:
  /// **'All projects'**
  String get studioLibraryAllProjects;

  /// No description provided for @studioSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get studioSettings;

  /// No description provided for @studioNoKeyBannerHint.
  ///
  /// In en, this message translates to:
  /// **'Keys go to {store}, never the database.'**
  String studioNoKeyBannerHint(String store);

  /// No description provided for @studioNoKeyBannerDismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get studioNoKeyBannerDismiss;

  /// No description provided for @studioSortRecent.
  ///
  /// In en, this message translates to:
  /// **'Sort: recently modified'**
  String get studioSortRecent;

  /// No description provided for @studioViewGrid.
  ///
  /// In en, this message translates to:
  /// **'Grid'**
  String get studioViewGrid;

  /// No description provided for @studioResumeLabel.
  ///
  /// In en, this message translates to:
  /// **'Last time'**
  String get studioResumeLabel;

  /// No description provided for @studioResumeName.
  ///
  /// In en, this message translates to:
  /// **'{project} · {canvas}'**
  String studioResumeName(String project, String canvas);

  /// No description provided for @studioResumeAction.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get studioResumeAction;

  /// No description provided for @studioCardCanvasBadge.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 canvas} other{{count} canvases}}'**
  String studioCardCanvasBadge(int count);

  /// No description provided for @studioCardRendering.
  ///
  /// In en, this message translates to:
  /// **'{count} nodes rendering'**
  String studioCardRendering(int count);

  /// No description provided for @studioCardMeta.
  ///
  /// In en, this message translates to:
  /// **'{time} · {rendering}'**
  String studioCardMeta(String time, String rendering);

  /// No description provided for @studioNewProjectHintBlank.
  ///
  /// In en, this message translates to:
  /// **'Blank'**
  String get studioNewProjectHintBlank;

  /// No description provided for @studioNewProjectHintSample.
  ///
  /// In en, this message translates to:
  /// **'Sample'**
  String get studioNewProjectHintSample;

  /// No description provided for @studioImportPackage.
  ///
  /// In en, this message translates to:
  /// **'Import package'**
  String get studioImportPackage;

  /// No description provided for @statusBarProjectsCanvases.
  ///
  /// In en, this message translates to:
  /// **'{projects} projects · {canvases} canvases'**
  String statusBarProjectsCanvases(int projects, int canvases);

  /// No description provided for @statusBarKeyMissing.
  ///
  /// In en, this message translates to:
  /// **'No key configured'**
  String get statusBarKeyMissing;

  /// No description provided for @statusBarKeyConfigured.
  ///
  /// In en, this message translates to:
  /// **'Key configured'**
  String get statusBarKeyConfigured;

  /// No description provided for @commandPaletteGroupShots.
  ///
  /// In en, this message translates to:
  /// **'Shots · current canvas'**
  String get commandPaletteGroupShots;

  /// No description provided for @commandPaletteGroupArtifacts.
  ///
  /// In en, this message translates to:
  /// **'Artifacts'**
  String get commandPaletteGroupArtifacts;

  /// No description provided for @commandPaletteGroupActions.
  ///
  /// In en, this message translates to:
  /// **'Actions'**
  String get commandPaletteGroupActions;

  /// No description provided for @commandPaletteResultCount.
  ///
  /// In en, this message translates to:
  /// **'{count} results'**
  String commandPaletteResultCount(int count);

  /// No description provided for @commandPaletteHintMove.
  ///
  /// In en, this message translates to:
  /// **'↑↓ move'**
  String get commandPaletteHintMove;

  /// No description provided for @commandPaletteHintOpen.
  ///
  /// In en, this message translates to:
  /// **'↵ open'**
  String get commandPaletteHintOpen;

  /// No description provided for @commandPaletteHintLocate.
  ///
  /// In en, this message translates to:
  /// **'{key} locate in canvas'**
  String commandPaletteHintLocate(String key);

  /// No description provided for @commandPaletteHintClose.
  ///
  /// In en, this message translates to:
  /// **'Esc close'**
  String get commandPaletteHintClose;

  /// No description provided for @commandPaletteShotPath.
  ///
  /// In en, this message translates to:
  /// **'{project} › {canvas} › {type}'**
  String commandPaletteShotPath(String project, String canvas, String type);

  /// No description provided for @sequenceMonitorTitle.
  ///
  /// In en, this message translates to:
  /// **'Program monitor'**
  String get sequenceMonitorTitle;

  /// No description provided for @sequenceChainTab.
  ///
  /// In en, this message translates to:
  /// **'Narrative chain'**
  String get sequenceChainTab;

  /// No description provided for @sequenceUnchained.
  ///
  /// In en, this message translates to:
  /// **'Unchained · {count}'**
  String sequenceUnchained(int count);

  /// No description provided for @sequenceColumnShot.
  ///
  /// In en, this message translates to:
  /// **'Shot'**
  String get sequenceColumnShot;

  /// No description provided for @sequenceColumnDuration.
  ///
  /// In en, this message translates to:
  /// **'Length'**
  String get sequenceColumnDuration;

  /// No description provided for @sequenceColumnArtifact.
  ///
  /// In en, this message translates to:
  /// **'Output'**
  String get sequenceColumnArtifact;

  /// No description provided for @sequenceArtifactVideo.
  ///
  /// In en, this message translates to:
  /// **'Video'**
  String get sequenceArtifactVideo;

  /// No description provided for @sequenceArtifactImage.
  ///
  /// In en, this message translates to:
  /// **'Image'**
  String get sequenceArtifactImage;

  /// No description provided for @sequenceArtifactMissing.
  ///
  /// In en, this message translates to:
  /// **'Missing'**
  String get sequenceArtifactMissing;

  /// No description provided for @sequenceChainNote.
  ///
  /// In en, this message translates to:
  /// **'Order is the narrative edges on the canvas — change the links there; this list is read-only.'**
  String get sequenceChainNote;

  /// No description provided for @sequenceDeliveryTab.
  ///
  /// In en, this message translates to:
  /// **'Delivery'**
  String get sequenceDeliveryTab;

  /// No description provided for @sequenceDeliveryTargets.
  ///
  /// In en, this message translates to:
  /// **'Target software'**
  String get sequenceDeliveryTargets;

  /// No description provided for @sequenceTargetResolve.
  ///
  /// In en, this message translates to:
  /// **'Resolve'**
  String get sequenceTargetResolve;

  /// No description provided for @sequenceTargetPremiere.
  ///
  /// In en, this message translates to:
  /// **'Premiere'**
  String get sequenceTargetPremiere;

  /// No description provided for @sequenceTargetFinalCut.
  ///
  /// In en, this message translates to:
  /// **'Final Cut'**
  String get sequenceTargetFinalCut;

  /// No description provided for @sequenceTargetJianying.
  ///
  /// In en, this message translates to:
  /// **'Jianying'**
  String get sequenceTargetJianying;

  /// No description provided for @deliveryTabClips.
  ///
  /// In en, this message translates to:
  /// **'Clips'**
  String get deliveryTabClips;

  /// No description provided for @deliveryTabHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get deliveryTabHistory;

  /// No description provided for @deliveryNoProject.
  ///
  /// In en, this message translates to:
  /// **'Open a project first'**
  String get deliveryNoProject;

  /// No description provided for @deliveryTargetHint.
  ///
  /// In en, this message translates to:
  /// **'EDL CMX3600 by default (PRD P1); FCPXML is pending.'**
  String get deliveryTargetHint;

  /// No description provided for @deliveryPendingFcpxml.
  ///
  /// In en, this message translates to:
  /// **'FCPXML support is pending'**
  String get deliveryPendingFcpxml;

  /// No description provided for @deliveryPendingJianying.
  ///
  /// In en, this message translates to:
  /// **'Jianying draft support is pending'**
  String get deliveryPendingJianying;

  /// No description provided for @deliveryGroupProject.
  ///
  /// In en, this message translates to:
  /// **'Project file'**
  String get deliveryGroupProject;

  /// No description provided for @deliveryGroupMedia.
  ///
  /// In en, this message translates to:
  /// **'Media'**
  String get deliveryGroupMedia;

  /// No description provided for @deliveryGroupMarkers.
  ///
  /// In en, this message translates to:
  /// **'Markers & metadata'**
  String get deliveryGroupMarkers;

  /// No description provided for @deliveryRowFormat.
  ///
  /// In en, this message translates to:
  /// **'Format'**
  String get deliveryRowFormat;

  /// No description provided for @deliveryRowFps.
  ///
  /// In en, this message translates to:
  /// **'Frame rate'**
  String get deliveryRowFps;

  /// No description provided for @deliveryRowTcStart.
  ///
  /// In en, this message translates to:
  /// **'Timecode start'**
  String get deliveryRowTcStart;

  /// No description provided for @deliveryRowTracks.
  ///
  /// In en, this message translates to:
  /// **'Tracks'**
  String get deliveryRowTracks;

  /// No description provided for @deliveryRowNaming.
  ///
  /// In en, this message translates to:
  /// **'Naming'**
  String get deliveryRowNaming;

  /// No description provided for @deliveryRowTranscode.
  ///
  /// In en, this message translates to:
  /// **'Transcode'**
  String get deliveryRowTranscode;

  /// No description provided for @deliveryRowRelativePaths.
  ///
  /// In en, this message translates to:
  /// **'Relative paths'**
  String get deliveryRowRelativePaths;

  /// No description provided for @deliveryRowSceneMarkers.
  ///
  /// In en, this message translates to:
  /// **'Scenes → markers'**
  String get deliveryRowSceneMarkers;

  /// No description provided for @deliveryRowShotLanguage.
  ///
  /// In en, this message translates to:
  /// **'Shot language'**
  String get deliveryRowShotLanguage;

  /// No description provided for @deliveryRowPlaceholders.
  ///
  /// In en, this message translates to:
  /// **'Placeholder shots'**
  String get deliveryRowPlaceholders;

  /// No description provided for @deliveryFormatEdlCmx3600.
  ///
  /// In en, this message translates to:
  /// **'EDL CMX3600'**
  String get deliveryFormatEdlCmx3600;

  /// No description provided for @deliveryFormatPending.
  ///
  /// In en, this message translates to:
  /// **'—'**
  String get deliveryFormatPending;

  /// No description provided for @deliveryFpsValue.
  ///
  /// In en, this message translates to:
  /// **'24 fps · from the sequence'**
  String get deliveryFpsValue;

  /// No description provided for @deliveryTracksValue.
  ///
  /// In en, this message translates to:
  /// **'V1 video'**
  String get deliveryTracksValue;

  /// No description provided for @deliveryNamingValue.
  ///
  /// In en, this message translates to:
  /// **'[index3]_[shot].mp4'**
  String get deliveryNamingValue;

  /// No description provided for @deliveryTranscodeValue.
  ///
  /// In en, this message translates to:
  /// **'Keep source · no re-encode'**
  String get deliveryTranscodeValue;

  /// No description provided for @deliveryPlaceholderValue.
  ///
  /// In en, this message translates to:
  /// **'Exported as gap + marker'**
  String get deliveryPlaceholderValue;

  /// No description provided for @deliveryRelativePathsOn.
  ///
  /// In en, this message translates to:
  /// **'On (folder stays portable)'**
  String get deliveryRelativePathsOn;

  /// No description provided for @deliveryRelativePathsOff.
  ///
  /// In en, this message translates to:
  /// **'Off (absolute paths)'**
  String get deliveryRelativePathsOff;

  /// No description provided for @deliverySceneMarkersOn.
  ///
  /// In en, this message translates to:
  /// **'Imported as timeline markers'**
  String get deliverySceneMarkersOn;

  /// No description provided for @deliverySceneMarkersOff.
  ///
  /// In en, this message translates to:
  /// **'No markers exported'**
  String get deliverySceneMarkersOff;

  /// No description provided for @deliveryShotLanguageOn.
  ///
  /// In en, this message translates to:
  /// **'Written to clip comments (size · motion)'**
  String get deliveryShotLanguageOn;

  /// No description provided for @deliveryShotLanguageOff.
  ///
  /// In en, this message translates to:
  /// **'Not written to clip comments'**
  String get deliveryShotLanguageOff;

  /// No description provided for @deliveryTcInvalid.
  ///
  /// In en, this message translates to:
  /// **'Timecode must be HH:MM:SS:FF'**
  String get deliveryTcInvalid;

  /// No description provided for @deliveryPreflightTitle.
  ///
  /// In en, this message translates to:
  /// **'Pre-delivery checks'**
  String get deliveryPreflightTitle;

  /// No description provided for @deliveryPreflightPending.
  ///
  /// In en, this message translates to:
  /// **'{count} to resolve'**
  String deliveryPreflightPending(int count);

  /// No description provided for @deliveryPreflightReady.
  ///
  /// In en, this message translates to:
  /// **'Ready to deliver'**
  String get deliveryPreflightReady;

  /// No description provided for @deliveryCheckFrameRate.
  ///
  /// In en, this message translates to:
  /// **'{count} shots handled at a uniform 24 fps'**
  String deliveryCheckFrameRate(int count);

  /// No description provided for @deliveryCheckFrameSizeOk.
  ///
  /// In en, this message translates to:
  /// **'Frame size consistent · {ratio}'**
  String deliveryCheckFrameSizeOk(String ratio);

  /// No description provided for @deliveryCheckFrameSizeOkUnknown.
  ///
  /// In en, this message translates to:
  /// **'Frame size consistent · {ratio} ({count} shots without recorded size)'**
  String deliveryCheckFrameSizeOkUnknown(String ratio, int count);

  /// No description provided for @deliveryCheckFrameSizeUnknown.
  ///
  /// In en, this message translates to:
  /// **'Frame size not recorded (the probe wrote no dimensions) — not checked'**
  String get deliveryCheckFrameSizeUnknown;

  /// No description provided for @deliveryCheckFrameSizeMixed.
  ///
  /// In en, this message translates to:
  /// **'Mixed frame sizes {ratios} — your editor will letterbox them'**
  String deliveryCheckFrameSizeMixed(String ratios);

  /// No description provided for @deliveryCheckMissingNone.
  ///
  /// In en, this message translates to:
  /// **'All {count} shots have a video artifact'**
  String deliveryCheckMissingNone(int count);

  /// No description provided for @deliveryCheckMissingItem.
  ///
  /// In en, this message translates to:
  /// **'{index} {name} has no video artifact — exported as a {duration} gap with a marker'**
  String deliveryCheckMissingItem(String index, String name, String duration);

  /// No description provided for @deliveryCheckMissingMore.
  ///
  /// In en, this message translates to:
  /// **'{count} more'**
  String deliveryCheckMissingMore(int count);

  /// No description provided for @deliveryCheckProjectOk.
  ///
  /// In en, this message translates to:
  /// **'Project context · {name}'**
  String deliveryCheckProjectOk(String name);

  /// No description provided for @deliveryCheckProjectMissing.
  ///
  /// In en, this message translates to:
  /// **'No project context — open a project first'**
  String get deliveryCheckProjectMissing;

  /// No description provided for @deliveryCheckOutputOk.
  ///
  /// In en, this message translates to:
  /// **'Output folder is writable'**
  String get deliveryCheckOutputOk;

  /// No description provided for @deliveryCheckOutputBlocked.
  ///
  /// In en, this message translates to:
  /// **'Output folder is not writable'**
  String get deliveryCheckOutputBlocked;

  /// No description provided for @deliveryOutputLabel.
  ///
  /// In en, this message translates to:
  /// **'Output'**
  String get deliveryOutputLabel;

  /// No description provided for @deliveryIncludeLabel.
  ///
  /// In en, this message translates to:
  /// **'Includes'**
  String get deliveryIncludeLabel;

  /// No description provided for @deliveryIncludeSummary.
  ///
  /// In en, this message translates to:
  /// **'{count} mp4 · 1 {ext} · metadata.json'**
  String deliveryIncludeSummary(int count, String ext);

  /// No description provided for @deliveryActionLabel.
  ///
  /// In en, this message translates to:
  /// **'Deliver to {target}'**
  String deliveryActionLabel(String target);

  /// No description provided for @deliveryActionProgress.
  ///
  /// In en, this message translates to:
  /// **'Delivering {done}/{total}'**
  String deliveryActionProgress(int done, int total);

  /// No description provided for @deliveryActionRunning.
  ///
  /// In en, this message translates to:
  /// **'Delivering'**
  String get deliveryActionRunning;

  /// No description provided for @deliveryActionEmpty.
  ///
  /// In en, this message translates to:
  /// **'No shots in the sequence yet'**
  String get deliveryActionEmpty;

  /// No description provided for @deliveryResultSuccess.
  ///
  /// In en, this message translates to:
  /// **'Delivered to {dir}'**
  String deliveryResultSuccess(String dir);

  /// No description provided for @deliveryOpenFolder.
  ///
  /// In en, this message translates to:
  /// **'Open folder'**
  String get deliveryOpenFolder;

  /// No description provided for @deliveryCopyPath.
  ///
  /// In en, this message translates to:
  /// **'Copy path'**
  String get deliveryCopyPath;

  /// No description provided for @deliveryRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get deliveryRetry;

  /// No description provided for @deliveryResultDismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get deliveryResultDismiss;

  /// No description provided for @sequenceTitle.
  ///
  /// In en, this message translates to:
  /// **'Sequence'**
  String get sequenceTitle;

  /// No description provided for @sequenceTotal.
  ///
  /// In en, this message translates to:
  /// **'Total '**
  String get sequenceTotal;

  /// No description provided for @sequenceCountSummary.
  ///
  /// In en, this message translates to:
  /// **'{shots} shots · {placeholders} placeholder'**
  String sequenceCountSummary(int shots, int placeholders);

  /// No description provided for @sequenceMarkerTrack.
  ///
  /// In en, this message translates to:
  /// **'Markers'**
  String get sequenceMarkerTrack;

  /// No description provided for @sequenceTrackV1.
  ///
  /// In en, this message translates to:
  /// **'V1'**
  String get sequenceTrackV1;

  /// No description provided for @sequenceTrackV1Meta.
  ///
  /// In en, this message translates to:
  /// **'Video · {count}'**
  String sequenceTrackV1Meta(int count);

  /// No description provided for @shellActionLocateInCanvas.
  ///
  /// In en, this message translates to:
  /// **'Locate in canvas'**
  String get shellActionLocateInCanvas;

  /// No description provided for @shellActionExportMp4.
  ///
  /// In en, this message translates to:
  /// **'Export mp4'**
  String get shellActionExportMp4;

  /// No description provided for @statusBarSequence.
  ///
  /// In en, this message translates to:
  /// **'{project} · Narrative chain · {count} shots'**
  String statusBarSequence(String project, int count);

  /// No description provided for @settingsNavGeneral.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get settingsNavGeneral;

  /// No description provided for @settingsNavNodeLayout.
  ///
  /// In en, this message translates to:
  /// **'Node layout'**
  String get settingsNavNodeLayout;

  /// No description provided for @settingsColumnProvider.
  ///
  /// In en, this message translates to:
  /// **'Provider'**
  String get settingsColumnProvider;

  /// No description provided for @settingsColumnKey.
  ///
  /// In en, this message translates to:
  /// **'Key'**
  String get settingsColumnKey;

  /// No description provided for @settingsColumnStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get settingsColumnStatus;

  /// No description provided for @settingsFooterNote.
  ///
  /// In en, this message translates to:
  /// **'Changes apply immediately and are written to {store}'**
  String settingsFooterNote(String store);

  /// Settings dialog footer note on pages whose changes are saved locally
  ///
  /// In en, this message translates to:
  /// **'Changes apply immediately'**
  String get settingsFooterNoteLive;

  /// Settings dialog footer note on pages that only display values
  ///
  /// In en, this message translates to:
  /// **'This page is read-only'**
  String get settingsFooterNoteReadOnly;

  /// No description provided for @settingsDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get settingsDone;

  /// No description provided for @settingsEscHint.
  ///
  /// In en, this message translates to:
  /// **'Esc'**
  String get settingsEscHint;

  /// No description provided for @settingsCloseTooltip.
  ///
  /// In en, this message translates to:
  /// **'Close settings'**
  String get settingsCloseTooltip;

  /// No description provided for @commandPaletteSequenceSegment.
  ///
  /// In en, this message translates to:
  /// **'Sequence {index}'**
  String commandPaletteSequenceSegment(String index);

  /// No description provided for @commandPaletteArtifactPath.
  ///
  /// In en, this message translates to:
  /// **'Gallery › {kind} › {provider}'**
  String commandPaletteArtifactPath(String kind, String provider);

  /// No description provided for @batchSlotCount.
  ///
  /// In en, this message translates to:
  /// **'{count} slot'**
  String batchSlotCount(int count);

  /// No description provided for @batchCompare.
  ///
  /// In en, this message translates to:
  /// **'Compare'**
  String get batchCompare;

  /// No description provided for @batchBadgeChosen.
  ///
  /// In en, this message translates to:
  /// **'Chosen'**
  String get batchBadgeChosen;

  /// No description provided for @batchStateGenerating.
  ///
  /// In en, this message translates to:
  /// **'Generating'**
  String get batchStateGenerating;

  /// No description provided for @batchActionPromote.
  ///
  /// In en, this message translates to:
  /// **'Promote'**
  String get batchActionPromote;

  /// No description provided for @batchActionCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current'**
  String get batchActionCurrent;

  /// No description provided for @batchActionRerun.
  ///
  /// In en, this message translates to:
  /// **'Rerun'**
  String get batchActionRerun;

  /// No description provided for @batchActionCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get batchActionCancel;

  /// No description provided for @batchRerunFailed.
  ///
  /// In en, this message translates to:
  /// **'Rerun failed slots'**
  String get batchRerunFailed;

  /// No description provided for @batchPromoteHint.
  ///
  /// In en, this message translates to:
  /// **'Promoting writes that slot to the node\'s artifact; the others stay in the gallery and you can switch any time.'**
  String get batchPromoteHint;

  /// No description provided for @batchOverlayTitle.
  ///
  /// In en, this message translates to:
  /// **'Batch results · {node}'**
  String batchOverlayTitle(String node);

  /// No description provided for @batchCurrentArtifact.
  ///
  /// In en, this message translates to:
  /// **'Current artifact'**
  String get batchCurrentArtifact;

  /// No description provided for @batchSetArtifact.
  ///
  /// In en, this message translates to:
  /// **'Set as artifact'**
  String get batchSetArtifact;

  /// No description provided for @batchRerunThisSlot.
  ///
  /// In en, this message translates to:
  /// **'Rerun this slot'**
  String get batchRerunThisSlot;

  /// No description provided for @batchGeneratingPercent.
  ///
  /// In en, this message translates to:
  /// **'Generating {percent}%'**
  String batchGeneratingPercent(int percent);

  /// No description provided for @batchModeSideBySide.
  ///
  /// In en, this message translates to:
  /// **'Side by side'**
  String get batchModeSideBySide;

  /// No description provided for @batchModeStacked.
  ///
  /// In en, this message translates to:
  /// **'Overlay'**
  String get batchModeStacked;

  /// No description provided for @batchModeStackedUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Overlay comparison is not implemented'**
  String get batchModeStackedUnavailable;

  /// No description provided for @batchOverlayHint.
  ///
  /// In en, this message translates to:
  /// **'←→ switch · ↵ promote · ⎘ rerun with this seed'**
  String get batchOverlayHint;

  /// No description provided for @batchDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get batchDone;

  /// No description provided for @batchRerunWithSeed.
  ///
  /// In en, this message translates to:
  /// **'Rerun with this seed'**
  String get batchRerunWithSeed;

  /// No description provided for @batchRerunWithSeedUnavailable.
  ///
  /// In en, this message translates to:
  /// **'No seed recorded for this slot'**
  String get batchRerunWithSeedUnavailable;

  /// No description provided for @batchCancelWholeBatch.
  ///
  /// In en, this message translates to:
  /// **'Cancel the whole batch'**
  String get batchCancelWholeBatch;

  /// No description provided for @batchSlotBadge.
  ///
  /// In en, this message translates to:
  /// **'slot #{index}'**
  String batchSlotBadge(int index);

  /// No description provided for @batchRerunWholeBatchHint.
  ///
  /// In en, this message translates to:
  /// **'One rerun re-runs the whole batch and the new images land on a new node; a single slot cannot be re-run on its own.'**
  String get batchRerunWholeBatchHint;

  /// No description provided for @batchOpenCompare.
  ///
  /// In en, this message translates to:
  /// **'Open full-size comparison'**
  String get batchOpenCompare;

  /// No description provided for @characterLibraryHint.
  ///
  /// In en, this message translates to:
  /// **'Project-wide · reused across canvases'**
  String get characterLibraryHint;

  /// No description provided for @characterRefAndUsage.
  ///
  /// In en, this message translates to:
  /// **'{refs, plural, =1{1 reference image} other{{refs} reference images}} · {usages, plural, =1{1 use} other{{usages} uses}}'**
  String characterRefAndUsage(int refs, int usages);

  /// No description provided for @characterRefAndUsageNone.
  ///
  /// In en, this message translates to:
  /// **'{refs, plural, =0{No reference images} =1{1 reference image} other{{refs} reference images}} · unused'**
  String characterRefAndUsageNone(int refs);

  /// No description provided for @characterNew.
  ///
  /// In en, this message translates to:
  /// **'New character'**
  String get characterNew;

  /// No description provided for @characterMenuEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get characterMenuEdit;

  /// No description provided for @characterMenuRename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get characterMenuRename;

  /// No description provided for @characterMenuDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get characterMenuDelete;

  /// No description provided for @characterLibraryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No characters yet · start from “Save as character” on a node result'**
  String get characterLibraryEmpty;

  /// No description provided for @characterDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete character?'**
  String get characterDeleteTitle;

  /// No description provided for @characterDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'“{name}” disappears from the library and stops being injected into generation. Its reference image files stay on disk, but the app has no way to bring it back.'**
  String characterDeleteBody(String name);

  /// No description provided for @characterRenameTitle.
  ///
  /// In en, this message translates to:
  /// **'Rename character'**
  String get characterRenameTitle;

  /// No description provided for @characterEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit character'**
  String get characterEditTitle;

  /// No description provided for @characterFieldName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get characterFieldName;

  /// No description provided for @characterFieldDescription.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get characterFieldDescription;

  /// No description provided for @characterFieldReferences.
  ///
  /// In en, this message translates to:
  /// **'Reference images'**
  String get characterFieldReferences;

  /// No description provided for @characterFieldReferencedBy.
  ///
  /// In en, this message translates to:
  /// **'Referenced by'**
  String get characterFieldReferencedBy;

  /// No description provided for @characterReferencesHint.
  ///
  /// In en, this message translates to:
  /// **'Order is injection order · drag to reorder'**
  String get characterReferencesHint;

  /// No description provided for @characterReferencesCount.
  ///
  /// In en, this message translates to:
  /// **'{count} / {max}'**
  String characterReferencesCount(int count, int max);

  /// No description provided for @characterReferenceAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get characterReferenceAdd;

  /// No description provided for @characterReferenceRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove reference image'**
  String get characterReferenceRemove;

  /// No description provided for @characterReferenceLimitReached.
  ///
  /// In en, this message translates to:
  /// **'Reference image limit reached'**
  String get characterReferenceLimitReached;

  /// No description provided for @characterDescriptionHint.
  ///
  /// In en, this message translates to:
  /// **'The description is injected into the prompt along with the reference images — for the details a picture cannot carry.'**
  String get characterDescriptionHint;

  /// No description provided for @characterStorageHint.
  ///
  /// In en, this message translates to:
  /// **'Stored under characters/ as a project-relative path, and exported with the project package.'**
  String get characterStorageHint;

  /// No description provided for @characterEditFootnote.
  ///
  /// In en, this message translates to:
  /// **'Changes affect future generations of {count} referencing nodes'**
  String characterEditFootnote(int count);

  /// No description provided for @characterEditFootnoteNone.
  ///
  /// In en, this message translates to:
  /// **'Not referenced by any node yet'**
  String get characterEditFootnoteNone;

  /// No description provided for @characterManage.
  ///
  /// In en, this message translates to:
  /// **'Manage'**
  String get characterManage;

  /// No description provided for @characterSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get characterSave;

  /// No description provided for @characterNoReferences.
  ///
  /// In en, this message translates to:
  /// **'No reference images yet'**
  String get characterNoReferences;

  /// No description provided for @settingsNavShortcuts.
  ///
  /// In en, this message translates to:
  /// **'Shortcuts'**
  String get settingsNavShortcuts;

  /// No description provided for @settingsNavPerformance.
  ///
  /// In en, this message translates to:
  /// **'Performance'**
  String get settingsNavPerformance;

  /// No description provided for @settingsNavNetwork.
  ///
  /// In en, this message translates to:
  /// **'Network'**
  String get settingsNavNetwork;

  /// No description provided for @settingsShortcutsNote.
  ///
  /// In en, this message translates to:
  /// **'Key bindings are fixed in this version — this page lists what is actually bound.'**
  String get settingsShortcutsNote;

  /// No description provided for @settingsColumnAction.
  ///
  /// In en, this message translates to:
  /// **'Action'**
  String get settingsColumnAction;

  /// No description provided for @settingsColumnShortcut.
  ///
  /// In en, this message translates to:
  /// **'Shortcut'**
  String get settingsColumnShortcut;

  /// No description provided for @settingsShortcutCommandPalette.
  ///
  /// In en, this message translates to:
  /// **'Command palette'**
  String get settingsShortcutCommandPalette;

  /// No description provided for @settingsShortcutOverlayDismiss.
  ///
  /// In en, this message translates to:
  /// **'Close overlay'**
  String get settingsShortcutOverlayDismiss;

  /// No description provided for @settingsShortcutCanvasDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete selected nodes'**
  String get settingsShortcutCanvasDelete;

  /// No description provided for @settingsShortcutCanvasEscape.
  ///
  /// In en, this message translates to:
  /// **'Back out one step (menu · text field · tool · selection)'**
  String get settingsShortcutCanvasEscape;

  /// No description provided for @settingsShortcutCanvasSelectAll.
  ///
  /// In en, this message translates to:
  /// **'Select all nodes'**
  String get settingsShortcutCanvasSelectAll;

  /// No description provided for @settingsShortcutCanvasZoomIn.
  ///
  /// In en, this message translates to:
  /// **'Zoom in'**
  String get settingsShortcutCanvasZoomIn;

  /// No description provided for @settingsShortcutCanvasZoomOut.
  ///
  /// In en, this message translates to:
  /// **'Zoom out'**
  String get settingsShortcutCanvasZoomOut;

  /// No description provided for @settingsShortcutCanvasZoomReset.
  ///
  /// In en, this message translates to:
  /// **'Reset to 100%'**
  String get settingsShortcutCanvasZoomReset;

  /// No description provided for @settingsShortcutCanvasSelectTool.
  ///
  /// In en, this message translates to:
  /// **'Select tool'**
  String get settingsShortcutCanvasSelectTool;

  /// No description provided for @settingsShortcutCanvasPanTool.
  ///
  /// In en, this message translates to:
  /// **'Pan tool on / off'**
  String get settingsShortcutCanvasPanTool;

  /// No description provided for @settingsShortcutCanvasHoldPan.
  ///
  /// In en, this message translates to:
  /// **'Pan while held'**
  String get settingsShortcutCanvasHoldPan;

  /// No description provided for @settingsShortcutCanvasAddImageNode.
  ///
  /// In en, this message translates to:
  /// **'New image node'**
  String get settingsShortcutCanvasAddImageNode;

  /// No description provided for @settingsShortcutCanvasAddVideoNode.
  ///
  /// In en, this message translates to:
  /// **'New video node'**
  String get settingsShortcutCanvasAddVideoNode;

  /// No description provided for @settingsShortcutCanvasAddTextNode.
  ///
  /// In en, this message translates to:
  /// **'New text node'**
  String get settingsShortcutCanvasAddTextNode;

  /// No description provided for @settingsShortcutCanvasAddLane.
  ///
  /// In en, this message translates to:
  /// **'New lane'**
  String get settingsShortcutCanvasAddLane;

  /// No description provided for @settingsShortcutCanvasToggleLink.
  ///
  /// In en, this message translates to:
  /// **'Start / stop linking'**
  String get settingsShortcutCanvasToggleLink;

  /// Settings > Shortcuts row: toggles the canvas left sidebar panel (same action as the rail collapse button)
  ///
  /// In en, this message translates to:
  /// **'Show / hide the canvas left sidebar'**
  String get settingsShortcutCanvasToggleLeftRail;

  /// Settings > Shortcuts row for Tab: opens the canvas New menu (search and create a node) in the middle of the canvas
  ///
  /// In en, this message translates to:
  /// **'New…'**
  String get settingsShortcutCanvasOpenCreateMenu;

  /// Settings > Shortcuts row for Ctrl+D / ⌘D: copy the selected config nodes on the canvas
  ///
  /// In en, this message translates to:
  /// **'Duplicate'**
  String get settingsShortcutCanvasDuplicate;

  /// Settings > Shortcuts row for Ctrl+Enter / ⌘↵: generate from the one selected image / video config node on the canvas
  ///
  /// In en, this message translates to:
  /// **'Run selected'**
  String get settingsShortcutCanvasGenerate;

  /// Settings > Shortcuts row for Shift+1: zoom out (never in) so every node on the canvas fits in view
  ///
  /// In en, this message translates to:
  /// **'Fit all'**
  String get settingsShortcutCanvasFitAll;

  /// Settings > Shortcuts row for Shift+2: zoom out (never in) so the selected nodes fit in view
  ///
  /// In en, this message translates to:
  /// **'Fit selection'**
  String get settingsShortcutCanvasFitSelection;

  /// No description provided for @settingsPerformanceConcurrencyTitle.
  ///
  /// In en, this message translates to:
  /// **'Concurrency and quota'**
  String get settingsPerformanceConcurrencyTitle;

  /// No description provided for @settingsPerformanceGlobalLimit.
  ///
  /// In en, this message translates to:
  /// **'Global concurrent jobs'**
  String get settingsPerformanceGlobalLimit;

  /// No description provided for @settingsPerformanceImageCache.
  ///
  /// In en, this message translates to:
  /// **'Image cache limit'**
  String get settingsPerformanceImageCache;

  /// No description provided for @settingsPerformanceMegabytes.
  ///
  /// In en, this message translates to:
  /// **'{mb} MB'**
  String settingsPerformanceMegabytes(int mb);

  /// No description provided for @settingsPerformanceDispatchNote.
  ///
  /// In en, this message translates to:
  /// **'Jobs actually dispatched = min(free global slots, free slots for that provider).'**
  String get settingsPerformanceDispatchNote;

  /// No description provided for @settingsPerformanceReadOnlyNote.
  ///
  /// In en, this message translates to:
  /// **'These limits come from the built-in capability table and cannot be changed in this version.'**
  String get settingsPerformanceReadOnlyNote;

  /// No description provided for @settingsPerformanceProvidersTitle.
  ///
  /// In en, this message translates to:
  /// **'Per-provider limits'**
  String get settingsPerformanceProvidersTitle;

  /// No description provided for @settingsColumnConcurrency.
  ///
  /// In en, this message translates to:
  /// **'Jobs'**
  String get settingsColumnConcurrency;

  /// No description provided for @settingsColumnQps.
  ///
  /// In en, this message translates to:
  /// **'QPS'**
  String get settingsColumnQps;

  /// No description provided for @settingsNetworkEnvTitle.
  ///
  /// In en, this message translates to:
  /// **'Proxy environment variables'**
  String get settingsNetworkEnvTitle;

  /// No description provided for @settingsNetworkEnvNote.
  ///
  /// In en, this message translates to:
  /// **'Proxies are read from the environment at process start — restart the app after changing them. Loopback addresses (localhost / 127.x) always connect directly, and credentials inside a proxy URL are never shown.'**
  String get settingsNetworkEnvNote;

  /// No description provided for @settingsNetworkUnset.
  ///
  /// In en, this message translates to:
  /// **'not set'**
  String get settingsNetworkUnset;

  /// No description provided for @settingsNetworkDisabled.
  ///
  /// In en, this message translates to:
  /// **'empty — proxy disabled'**
  String get settingsNetworkDisabled;

  /// No description provided for @settingsNetworkEffectiveLabel.
  ///
  /// In en, this message translates to:
  /// **'Current state (https requests)'**
  String get settingsNetworkEffectiveLabel;

  /// No description provided for @settingsNetworkDirect.
  ///
  /// In en, this message translates to:
  /// **'Direct connection'**
  String get settingsNetworkDirect;

  /// No description provided for @settingsNetworkViaProxy.
  ///
  /// In en, this message translates to:
  /// **'Via {target}'**
  String settingsNetworkViaProxy(String target);

  /// No description provided for @onboardingFooterSettingsLinkTo.
  ///
  /// In en, this message translates to:
  /// **'Open Settings › {page}'**
  String onboardingFooterSettingsLinkTo(String page);

  /// No description provided for @settingsApiKeyPlaceholderGemini.
  ///
  /// In en, this message translates to:
  /// **'AIza...'**
  String get settingsApiKeyPlaceholderGemini;

  /// No description provided for @settingsApiKeyPlaceholderGeneric.
  ///
  /// In en, this message translates to:
  /// **'Paste your API key'**
  String get settingsApiKeyPlaceholderGeneric;

  /// No description provided for @settingsApiKeyPlaceholderClaude.
  ///
  /// In en, this message translates to:
  /// **'sk-ant-...'**
  String get settingsApiKeyPlaceholderClaude;

  /// No description provided for @settingsApiKeyClaudeNote.
  ///
  /// In en, this message translates to:
  /// **'AI director (storyboards, prompts, image review) — not used for image or video generation'**
  String get settingsApiKeyClaudeNote;

  /// No description provided for @secureStoreNameMac.
  ///
  /// In en, this message translates to:
  /// **'the macOS Keychain'**
  String get secureStoreNameMac;

  /// No description provided for @secureStoreNameWindows.
  ///
  /// In en, this message translates to:
  /// **'Windows Credential Manager'**
  String get secureStoreNameWindows;

  /// No description provided for @studioTrashFooterNote.
  ///
  /// In en, this message translates to:
  /// **'Restoring takes effect immediately; trashed projects keep all their files.'**
  String get studioTrashFooterNote;

  /// No description provided for @studioTrashColumnName.
  ///
  /// In en, this message translates to:
  /// **'Project'**
  String get studioTrashColumnName;

  /// No description provided for @toastDismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss notification'**
  String get toastDismiss;

  /// No description provided for @toastRegion.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get toastRegion;

  /// No description provided for @toastMore.
  ///
  /// In en, this message translates to:
  /// **'{count} more · View all'**
  String toastMore(int count);

  /// No description provided for @notificationsOpen.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notificationsOpen;

  /// Screen-reader label of the bell when there are unread notifications (the unread dot is color only).
  ///
  /// In en, this message translates to:
  /// **'Notifications, unread'**
  String get notificationsOpenUnread;

  /// Screen-reader label of the bell when unread notifications include a failure (the dot turns red).
  ///
  /// In en, this message translates to:
  /// **'Notifications, unread failures'**
  String get notificationsOpenUnreadFailure;

  /// No description provided for @notificationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notificationsTitle;

  /// No description provided for @notificationsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No notifications yet'**
  String get notificationsEmpty;

  /// No description provided for @notificationsClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get notificationsClear;

  /// No description provided for @notificationsSession.
  ///
  /// In en, this message translates to:
  /// **'This session'**
  String get notificationsSession;

  /// No description provided for @notificationsJustNow.
  ///
  /// In en, this message translates to:
  /// **'Just now'**
  String get notificationsJustNow;

  /// No description provided for @notificationsMinutesAgo.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min ago'**
  String notificationsMinutesAgo(int minutes);

  /// No description provided for @jobNotifySucceeded.
  ///
  /// In en, this message translates to:
  /// **'{name} is ready'**
  String jobNotifySucceeded(String name);

  /// No description provided for @jobNotifySucceededGeneric.
  ///
  /// In en, this message translates to:
  /// **'Generation finished'**
  String get jobNotifySucceededGeneric;

  /// No description provided for @jobNotifyFailed.
  ///
  /// In en, this message translates to:
  /// **'{name} failed'**
  String jobNotifyFailed(String name);

  /// No description provided for @jobNotifyFailedGeneric.
  ///
  /// In en, this message translates to:
  /// **'Generation failed'**
  String get jobNotifyFailedGeneric;

  /// No description provided for @toastActionView.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get toastActionView;

  /// No description provided for @settingsNotificationsSection.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get settingsNotificationsSection;

  /// No description provided for @settingsNotificationSound.
  ///
  /// In en, this message translates to:
  /// **'Sound'**
  String get settingsNotificationSound;

  /// No description provided for @settingsNotificationSoundInkframe.
  ///
  /// In en, this message translates to:
  /// **'InkFrame default'**
  String get settingsNotificationSoundInkframe;

  /// No description provided for @settingsNotificationSoundSystem.
  ///
  /// In en, this message translates to:
  /// **'System sound'**
  String get settingsNotificationSoundSystem;

  /// No description provided for @settingsNotificationSoundCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom…'**
  String get settingsNotificationSoundCustom;

  /// No description provided for @settingsNotificationSoundOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get settingsNotificationSoundOff;

  /// No description provided for @settingsNotificationSoundPreview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get settingsNotificationSoundPreview;

  /// No description provided for @settingsNotificationSoundInkframeHint.
  ///
  /// In en, this message translates to:
  /// **'A short two-note chime, played only when something finishes in the background (a generation, an export) — never for things you just did yourself.'**
  String get settingsNotificationSoundInkframeHint;

  /// No description provided for @settingsNotificationSoundSystemHint.
  ///
  /// In en, this message translates to:
  /// **'Plays your system notification sound. Pick a different sound or change the volume in the system sound settings.'**
  String get settingsNotificationSoundSystemHint;

  /// No description provided for @settingsNotificationSoundCustomHint.
  ///
  /// In en, this message translates to:
  /// **'WAV, MP3, OGG or M4A up to 2 MB. Only the first 4 seconds play. The file is copied into InkFrame\'s data folder, so moving the original is fine.'**
  String get settingsNotificationSoundCustomHint;

  /// No description provided for @settingsNotificationSoundChooseFile.
  ///
  /// In en, this message translates to:
  /// **'Choose file…'**
  String get settingsNotificationSoundChooseFile;

  /// No description provided for @settingsNotificationSoundReplaceFile.
  ///
  /// In en, this message translates to:
  /// **'Replace…'**
  String get settingsNotificationSoundReplaceFile;

  /// No description provided for @settingsNotificationSoundNoFile.
  ///
  /// In en, this message translates to:
  /// **'No file chosen'**
  String get settingsNotificationSoundNoFile;

  /// No description provided for @settingsNotificationSoundTooLarge.
  ///
  /// In en, this message translates to:
  /// **'That file is larger than 2 MB.'**
  String get settingsNotificationSoundTooLarge;

  /// No description provided for @settingsNotificationSoundImportFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t use that file.'**
  String get settingsNotificationSoundImportFailed;

  /// No description provided for @settingsNotificationSoundFileType.
  ///
  /// In en, this message translates to:
  /// **'Audio'**
  String get settingsNotificationSoundFileType;

  /// No description provided for @settingsNotificationDwell.
  ///
  /// In en, this message translates to:
  /// **'Keep on screen'**
  String get settingsNotificationDwell;

  /// No description provided for @settingsNotificationDwellStandard.
  ///
  /// In en, this message translates to:
  /// **'Standard'**
  String get settingsNotificationDwellStandard;

  /// No description provided for @settingsNotificationDwellLong.
  ///
  /// In en, this message translates to:
  /// **'Longer'**
  String get settingsNotificationDwellLong;

  /// No description provided for @settingsNotificationDwellNever.
  ///
  /// In en, this message translates to:
  /// **'Until dismissed'**
  String get settingsNotificationDwellNever;

  /// No description provided for @durationSeconds.
  ///
  /// In en, this message translates to:
  /// **'{seconds}s'**
  String durationSeconds(int seconds);

  /// No description provided for @durationEstimated.
  ///
  /// In en, this message translates to:
  /// **'~{duration}'**
  String durationEstimated(String duration);

  /// No description provided for @appActionRedo.
  ///
  /// In en, this message translates to:
  /// **'Redo'**
  String get appActionRedo;

  /// No description provided for @appActionCut.
  ///
  /// In en, this message translates to:
  /// **'Cut'**
  String get appActionCut;

  /// No description provided for @appActionCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get appActionCopy;

  /// No description provided for @appActionPaste.
  ///
  /// In en, this message translates to:
  /// **'Paste'**
  String get appActionPaste;

  /// No description provided for @appActionFind.
  ///
  /// In en, this message translates to:
  /// **'Find…'**
  String get appActionFind;

  /// No description provided for @appActionImportMedia.
  ///
  /// In en, this message translates to:
  /// **'Import media…'**
  String get appActionImportMedia;

  /// No description provided for @appActionNewNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get appActionNewNote;

  /// No description provided for @appActionWrapInLane.
  ///
  /// In en, this message translates to:
  /// **'Wrap in lane'**
  String get appActionWrapInLane;

  /// No description provided for @appActionFocusNotifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get appActionFocusNotifications;

  /// No description provided for @appActionCommandPalette.
  ///
  /// In en, this message translates to:
  /// **'Command palette…'**
  String get appActionCommandPalette;

  /// No description provided for @appActionReasonComingSoon.
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get appActionReasonComingSoon;

  /// No description provided for @appActionReasonOpenCanvas.
  ///
  /// In en, this message translates to:
  /// **'Open a canvas first'**
  String get appActionReasonOpenCanvas;

  /// No description provided for @appActionReasonSelectNodes.
  ///
  /// In en, this message translates to:
  /// **'Select nodes first'**
  String get appActionReasonSelectNodes;

  /// No description provided for @appActionReasonSelectOneConfig.
  ///
  /// In en, this message translates to:
  /// **'Select one config node to generate'**
  String get appActionReasonSelectOneConfig;

  /// No description provided for @appActionReasonSelectOneImage.
  ///
  /// In en, this message translates to:
  /// **'Select one image result'**
  String get appActionReasonSelectOneImage;

  /// No description provided for @appActionReasonNotInLane.
  ///
  /// In en, this message translates to:
  /// **'The selection isn\'t in a lane'**
  String get appActionReasonNotInLane;

  /// No description provided for @appActionReasonNotInSequence.
  ///
  /// In en, this message translates to:
  /// **'The selection isn\'t in the sequence'**
  String get appActionReasonNotInSequence;

  /// No description provided for @appActionReasonNoVideo.
  ///
  /// In en, this message translates to:
  /// **'No video to export yet'**
  String get appActionReasonNoVideo;

  /// No description provided for @appActionReasonNoProject.
  ///
  /// In en, this message translates to:
  /// **'Open a project first'**
  String get appActionReasonNoProject;

  /// No description provided for @appActionReasonSelectOneNode.
  ///
  /// In en, this message translates to:
  /// **'Select exactly one node'**
  String get appActionReasonSelectOneNode;

  /// Canvas hint capsule after keyboard zoom or Fit: current zoom percentage
  ///
  /// In en, this message translates to:
  /// **'Zoom {percent}%'**
  String canvasCapsuleZoom(int percent);

  /// No description provided for @appActionReasonNoConfigSelected.
  ///
  /// In en, this message translates to:
  /// **'Results can\'t be duplicated — select a config node'**
  String get appActionReasonNoConfigSelected;

  /// No description provided for @costApprox.
  ///
  /// In en, this message translates to:
  /// **'≈ {amount}'**
  String costApprox(String amount);

  /// No description provided for @costUnknown.
  ///
  /// In en, this message translates to:
  /// **'Price unknown'**
  String get costUnknown;

  /// No description provided for @costUnknownMore.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 more with unknown price} other{{count} more with unknown price}}'**
  String costUnknownMore(int count);

  /// No description provided for @costBreakdownTitle.
  ///
  /// In en, this message translates to:
  /// **'Estimate'**
  String get costBreakdownTitle;

  /// No description provided for @costBreakdownDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'Your provider\'s bill is final'**
  String get costBreakdownDisclaimer;

  /// No description provided for @costFormulaPerCall.
  ///
  /// In en, this message translates to:
  /// **'{unit} per run'**
  String costFormulaPerCall(String unit);

  /// No description provided for @costFormulaBatch.
  ///
  /// In en, this message translates to:
  /// **'Batch {unit} × {count} = {total}'**
  String costFormulaBatch(String unit, int count, String total);

  /// No description provided for @costFormulaPerSecond.
  ///
  /// In en, this message translates to:
  /// **'{rate} / s (1080p)'**
  String costFormulaPerSecond(String rate);

  /// No description provided for @costFormulaPerSecondScaled.
  ///
  /// In en, this message translates to:
  /// **'{rate} / s (1080p) × {multiplier}'**
  String costFormulaPerSecondScaled(String rate, String multiplier);

  /// No description provided for @costFormulaPerChar.
  ///
  /// In en, this message translates to:
  /// **'{perK} / 1K chars + {perImage} × {count} images'**
  String costFormulaPerChar(String perK, String perImage, int count);

  /// No description provided for @costUnknownCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom endpoints have no price list'**
  String get costUnknownCustom;

  /// No description provided for @costUnknownProvider.
  ///
  /// In en, this message translates to:
  /// **'This provider is no longer available'**
  String get costUnknownProvider;

  /// No description provided for @costUnknownDuration.
  ///
  /// In en, this message translates to:
  /// **'Duration not set'**
  String get costUnknownDuration;

  /// No description provided for @laneDissolve.
  ///
  /// In en, this message translates to:
  /// **'Dissolve lane (keep nodes)'**
  String get laneDissolve;

  /// No description provided for @laneDissolved.
  ///
  /// In en, this message translates to:
  /// **'Lane “{name}” dissolved'**
  String laneDissolved(String name);

  /// No description provided for @laneDissolveFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to dissolve lane'**
  String get laneDissolveFailed;

  /// No description provided for @laneDeletedWithContents.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Lane “{name}” deleted} =1{Lane “{name}” and 1 node deleted} other{Lane “{name}” and {count} nodes deleted}}'**
  String laneDeletedWithContents(int count, String name);

  /// No description provided for @laneDeleteRunningTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete lane “{name}” and its nodes?'**
  String laneDeleteRunningTitle(String name);

  /// No description provided for @laneDeleteRunningBody.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 job in this lane is still generating. Deleting cancels it, and a cancelled job can\'t be undone.} other{{count} jobs in this lane are still generating. Deleting cancels them, and cancelled jobs can\'t be undone.}}'**
  String laneDeleteRunningBody(int count);

  /// No description provided for @laneDeleteRunningConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete and cancel jobs'**
  String get laneDeleteRunningConfirm;

  /// No description provided for @nodeStatusImported.
  ///
  /// In en, this message translates to:
  /// **'Imported'**
  String get nodeStatusImported;

  /// Status line of an imported media node while its file is being copied into the canvas
  ///
  /// In en, this message translates to:
  /// **'Copying {percent}%'**
  String nodeStatusImporting(int percent);

  /// No description provided for @canvasHistoryUndoStep.
  ///
  /// In en, this message translates to:
  /// **'Undo {step}'**
  String canvasHistoryUndoStep(String step);

  /// No description provided for @canvasHistoryRedoStep.
  ///
  /// In en, this message translates to:
  /// **'Redo {step}'**
  String canvasHistoryRedoStep(String step);

  /// No description provided for @canvasHistoryUndone.
  ///
  /// In en, this message translates to:
  /// **'Undone · {step}'**
  String canvasHistoryUndone(String step);

  /// No description provided for @canvasHistoryRedone.
  ///
  /// In en, this message translates to:
  /// **'Redone · {step}'**
  String canvasHistoryRedone(String step);

  /// No description provided for @canvasUndoStepGone.
  ///
  /// In en, this message translates to:
  /// **'This step can no longer be undone'**
  String get canvasUndoStepGone;

  /// No description provided for @canvasHistoryNothingToUndo.
  ///
  /// In en, this message translates to:
  /// **'Nothing to undo'**
  String get canvasHistoryNothingToUndo;

  /// No description provided for @canvasHistoryNothingToRedo.
  ///
  /// In en, this message translates to:
  /// **'Nothing to redo'**
  String get canvasHistoryNothingToRedo;

  /// No description provided for @settingsShortcutCanvasUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get settingsShortcutCanvasUndo;

  /// No description provided for @settingsShortcutCanvasRedo.
  ///
  /// In en, this message translates to:
  /// **'Redo'**
  String get settingsShortcutCanvasRedo;

  /// No description provided for @canvasCommandDeleteNodes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Delete {count} node} other{Delete {count} nodes}}'**
  String canvasCommandDeleteNodes(int count);

  /// No description provided for @canvasCommandDeleteEdge.
  ///
  /// In en, this message translates to:
  /// **'Delete link'**
  String get canvasCommandDeleteEdge;

  /// No description provided for @canvasCommandMoveNodes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Move {count} node} other{Move {count} nodes}}'**
  String canvasCommandMoveNodes(int count);

  /// No description provided for @canvasCommandMoveIntoLane.
  ///
  /// In en, this message translates to:
  /// **'Move into lane “{lane}”'**
  String canvasCommandMoveIntoLane(String lane);

  /// No description provided for @canvasCommandMoveOutOfLane.
  ///
  /// In en, this message translates to:
  /// **'Move out of lane “{lane}”'**
  String canvasCommandMoveOutOfLane(String lane);

  /// No description provided for @canvasMarqueeCount.
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String canvasMarqueeCount(int count);

  /// Reference library: why 'use as reference' is unavailable — not exactly one node selected
  ///
  /// In en, this message translates to:
  /// **'Select one image or video config first'**
  String get referenceBlockNoSelection;

  /// Reference library: why 'use as reference' is unavailable — the selected node is not an image/video config (e.g. a shot node)
  ///
  /// In en, this message translates to:
  /// **'Select this shot\'s image or video config'**
  String get referenceBlockNotConfig;

  /// Reference library: the selected config's provider accepts no reference images
  ///
  /// In en, this message translates to:
  /// **'{provider} doesn\'t take reference images — switch model'**
  String referenceBlockProviderNoRefs(String provider);

  /// Reference library: the selected config already has as many reference images as its provider accepts
  ///
  /// In en, this message translates to:
  /// **'Reference images full ({max}/{max})'**
  String referenceBlockBudgetFull(int max);

  /// No description provided for @referenceAlreadyAttached.
  ///
  /// In en, this message translates to:
  /// **'Already using this one'**
  String get referenceAlreadyAttached;

  /// No description provided for @referenceTargetGone.
  ///
  /// In en, this message translates to:
  /// **'That node is no longer on the canvas'**
  String get referenceTargetGone;

  /// No description provided for @referenceImportFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t import this reference image'**
  String get referenceImportFailed;

  /// No description provided for @referenceAttachFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t connect the reference'**
  String get referenceAttachFailed;

  /// Assets panel segment: browse the local reference library (poses, portraits, outfits)
  ///
  /// In en, this message translates to:
  /// **'Reference'**
  String get assetsScopeReference;

  /// No description provided for @referenceCategoryPose.
  ///
  /// In en, this message translates to:
  /// **'Poses {count}'**
  String referenceCategoryPose(int count);

  /// No description provided for @referenceCategoryPortrait.
  ///
  /// In en, this message translates to:
  /// **'Portraits {count}'**
  String referenceCategoryPortrait(int count);

  /// No description provided for @referenceCategoryCostume.
  ///
  /// In en, this message translates to:
  /// **'Costumes {count}'**
  String referenceCategoryCostume(int count);

  /// No description provided for @referenceAngleAll.
  ///
  /// In en, this message translates to:
  /// **'All angles'**
  String get referenceAngleAll;

  /// No description provided for @referenceSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search poses, hairstyles, outfits…'**
  String get referenceSearchHint;

  /// No description provided for @referencePickFolder.
  ///
  /// In en, this message translates to:
  /// **'Choose reference folder'**
  String get referencePickFolder;

  /// No description provided for @referenceChangeFolder.
  ///
  /// In en, this message translates to:
  /// **'Change folder'**
  String get referenceChangeFolder;

  /// No description provided for @referenceEmptyNoFolder.
  ///
  /// In en, this message translates to:
  /// **'Point InkFrame at a downloaded reference library (ai-pose-gallery-zh).'**
  String get referenceEmptyNoFolder;

  /// No description provided for @referenceEmptyNotFound.
  ///
  /// In en, this message translates to:
  /// **'No reference library found in this folder.'**
  String get referenceEmptyNotFound;

  /// No description provided for @referenceMenuAttachPose.
  ///
  /// In en, this message translates to:
  /// **'Use as pose reference → {node}'**
  String referenceMenuAttachPose(String node);

  /// No description provided for @referenceMenuAttachPortrait.
  ///
  /// In en, this message translates to:
  /// **'Use as face reference → {node}'**
  String referenceMenuAttachPortrait(String node);

  /// No description provided for @referenceMenuAttachCostume.
  ///
  /// In en, this message translates to:
  /// **'Use as outfit reference → {node}'**
  String referenceMenuAttachCostume(String node);

  /// No description provided for @referenceMenuPlace.
  ///
  /// In en, this message translates to:
  /// **'Place on canvas'**
  String get referenceMenuPlace;

  /// No description provided for @referenceMenuSaveCharacter.
  ///
  /// In en, this message translates to:
  /// **'Save as character'**
  String get referenceMenuSaveCharacter;

  /// No description provided for @takeSetCurrent.
  ///
  /// In en, this message translates to:
  /// **'Set as current'**
  String get takeSetCurrent;

  /// No description provided for @takeCurrentBadge.
  ///
  /// In en, this message translates to:
  /// **'Current'**
  String get takeCurrentBadge;

  /// No description provided for @takePinnedBadge.
  ///
  /// In en, this message translates to:
  /// **'Pinned'**
  String get takePinnedBadge;

  /// No description provided for @takeNotAdopted.
  ///
  /// In en, this message translates to:
  /// **'Not used'**
  String get takeNotAdopted;

  /// No description provided for @takeCardCaption.
  ///
  /// In en, this message translates to:
  /// **'take {number} / {total}'**
  String takeCardCaption(int number, int total);

  /// No description provided for @takeCardCaptionCurrent.
  ///
  /// In en, this message translates to:
  /// **'take {number} / {total} · current'**
  String takeCardCaptionCurrent(int number, int total);

  /// No description provided for @takeCardCaptionNotAdopted.
  ///
  /// In en, this message translates to:
  /// **'take {number} / {total} · not used'**
  String takeCardCaptionNotAdopted(int number, int total);

  /// No description provided for @canvasCommandSetCurrentTake.
  ///
  /// In en, this message translates to:
  /// **'Set as current · take {number}'**
  String canvasCommandSetCurrentTake(int number);

  /// No description provided for @jobNotifyStillCurrentTake.
  ///
  /// In en, this message translates to:
  /// **'Current is still take {number}'**
  String jobNotifyStillCurrentTake(int number);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}

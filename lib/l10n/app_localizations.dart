import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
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
  AppLocalizations(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates = <LocalizationsDelegate<dynamic>>[
    delegate,
    ...GlobalMaterialLocalizations.delegates,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en')
  ];

  /// No description provided for @abLoop.
  ///
  /// In en, this message translates to:
  /// **'A-B loop'**
  String get abLoop;

  /// No description provided for @abLoopClear.
  ///
  /// In en, this message translates to:
  /// **'Clear loop'**
  String get abLoopClear;

  /// No description provided for @abLoopSet.
  ///
  /// In en, this message translates to:
  /// **'Loop set'**
  String get abLoopSet;

  /// No description provided for @about.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get about;

  /// No description provided for @accessibility.
  ///
  /// In en, this message translates to:
  /// **'Accessibility'**
  String get accessibility;

  /// No description provided for @addBookmark.
  ///
  /// In en, this message translates to:
  /// **'Add bookmark'**
  String get addBookmark;

  /// No description provided for @addFolder.
  ///
  /// In en, this message translates to:
  /// **'Add folder'**
  String get addFolder;

  /// No description provided for @addFolderTitle.
  ///
  /// In en, this message translates to:
  /// **'Add folder'**
  String get addFolderTitle;

  /// No description provided for @addNote.
  ///
  /// In en, this message translates to:
  /// **'Add note'**
  String get addNote;

  /// No description provided for @addToPlaylist.
  ///
  /// In en, this message translates to:
  /// **'Add to playlist'**
  String get addToPlaylist;

  /// No description provided for @all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all;

  /// No description provided for @allFormats.
  ///
  /// In en, this message translates to:
  /// **'All formats'**
  String get allFormats;

  /// No description provided for @appLock.
  ///
  /// In en, this message translates to:
  /// **'App lock'**
  String get appLock;

  /// No description provided for @appLockAfter1Min.
  ///
  /// In en, this message translates to:
  /// **'After 1 minute'**
  String get appLockAfter1Min;

  /// No description provided for @appLockAfter5Min.
  ///
  /// In en, this message translates to:
  /// **'After 5 minutes'**
  String get appLockAfter5Min;

  /// No description provided for @appLockAutoLock.
  ///
  /// In en, this message translates to:
  /// **'Auto-lock'**
  String get appLockAutoLock;

  /// No description provided for @appLockBiometric.
  ///
  /// In en, this message translates to:
  /// **'Unlock with biometrics'**
  String get appLockBiometric;

  /// No description provided for @appLockImmediately.
  ///
  /// In en, this message translates to:
  /// **'Immediately'**
  String get appLockImmediately;

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Frame'**
  String get appTitle;

  /// No description provided for @appearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

  /// No description provided for @audio.
  ///
  /// In en, this message translates to:
  /// **'Audio'**
  String get audio;

  /// No description provided for @audioTracks.
  ///
  /// In en, this message translates to:
  /// **'Audio tracks'**
  String get audioTracks;

  /// No description provided for @autoplayNext.
  ///
  /// In en, this message translates to:
  /// **'Auto-play next video'**
  String get autoplayNext;

  /// No description provided for @bookmarkAdded.
  ///
  /// In en, this message translates to:
  /// **'Bookmark added'**
  String get bookmarkAdded;

  /// No description provided for @bookmarkNoteHint.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get bookmarkNoteHint;

  /// No description provided for @bookmarks.
  ///
  /// In en, this message translates to:
  /// **'Bookmarks'**
  String get bookmarks;

  /// No description provided for @cacheCleared.
  ///
  /// In en, this message translates to:
  /// **'Cache cleared'**
  String get cacheCleared;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @clear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// No description provided for @clearAppData.
  ///
  /// In en, this message translates to:
  /// **'Clear all app data'**
  String get clearAppData;

  /// No description provided for @clearAppDataConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete all library data, history, playlists, bookmarks and settings? This cannot be undone. Video files are not deleted.'**
  String get clearAppDataConfirm;

  /// No description provided for @clearCache.
  ///
  /// In en, this message translates to:
  /// **'Clear cache'**
  String get clearCache;

  /// No description provided for @clearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get clearFilters;

  /// No description provided for @clearHistory.
  ///
  /// In en, this message translates to:
  /// **'Clear playback history'**
  String get clearHistory;

  /// No description provided for @clearSearchHistory.
  ///
  /// In en, this message translates to:
  /// **'Clear search history'**
  String get clearSearchHistory;

  /// No description provided for @clearSearchHistoryAction.
  ///
  /// In en, this message translates to:
  /// **'Clear search history'**
  String get clearSearchHistoryAction;

  /// No description provided for @clearThumbnails.
  ///
  /// In en, this message translates to:
  /// **'Clear thumbnails'**
  String get clearThumbnails;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @continueWatching.
  ///
  /// In en, this message translates to:
  /// **'Continue where you stopped'**
  String get continueWatching;

  /// No description provided for @courseProgress.
  ///
  /// In en, this message translates to:
  /// **'Course progress'**
  String get courseProgress;

  /// No description provided for @create.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get create;

  /// No description provided for @createPlaylist.
  ///
  /// In en, this message translates to:
  /// **'Create playlist'**
  String get createPlaylist;

  /// No description provided for @defaultSpeed.
  ///
  /// In en, this message translates to:
  /// **'Default speed'**
  String get defaultSpeed;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @deletePlaylist.
  ///
  /// In en, this message translates to:
  /// **'Delete playlist'**
  String get deletePlaylist;

  /// No description provided for @deletePlaylistConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this playlist? Videos in it are not deleted.'**
  String get deletePlaylistConfirm;

  /// No description provided for @dismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get dismiss;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @doubleTapSeek.
  ///
  /// In en, this message translates to:
  /// **'Double-tap seek'**
  String get doubleTapSeek;

  /// No description provided for @dragToReorder.
  ///
  /// In en, this message translates to:
  /// **'Drag to reorder'**
  String get dragToReorder;

  /// No description provided for @duration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get duration;

  /// No description provided for @dynamicColors.
  ///
  /// In en, this message translates to:
  /// **'Dynamic colors'**
  String get dynamicColors;

  /// No description provided for @emptyLibraryBody.
  ///
  /// In en, this message translates to:
  /// **'Add a folder or open a video file to start.'**
  String get emptyLibraryBody;

  /// No description provided for @emptyLibraryTitle.
  ///
  /// In en, this message translates to:
  /// **'No videos yet'**
  String get emptyLibraryTitle;

  /// No description provided for @emptyPlaylist.
  ///
  /// In en, this message translates to:
  /// **'This playlist is empty'**
  String get emptyPlaylist;

  /// No description provided for @errorPlaying.
  ///
  /// In en, this message translates to:
  /// **'Could not play this video'**
  String get errorPlaying;

  /// No description provided for @error_audio_output_changed.
  ///
  /// In en, this message translates to:
  /// **'The audio output changed. Playback will resume.'**
  String get error_audio_output_changed;

  /// No description provided for @error_corrupt_file.
  ///
  /// In en, this message translates to:
  /// **'This video file appears to be damaged and cannot be played.'**
  String get error_corrupt_file;

  /// No description provided for @error_database.
  ///
  /// In en, this message translates to:
  /// **'The local database could not be read. Please restart the app.'**
  String get error_database;

  /// No description provided for @error_decoder_init_failed.
  ///
  /// In en, this message translates to:
  /// **'The video decoder could not start. Try another file.'**
  String get error_decoder_init_failed;

  /// No description provided for @error_file_unavailable.
  ///
  /// In en, this message translates to:
  /// **'This file is no longer available. It may have been moved, renamed or deleted.'**
  String get error_file_unavailable;

  /// No description provided for @error_hardware_decoder_failed.
  ///
  /// In en, this message translates to:
  /// **'Hardware decoding failed. The app will try software decoding where supported.'**
  String get error_hardware_decoder_failed;

  /// No description provided for @error_permission_revoked.
  ///
  /// In en, this message translates to:
  /// **'Access to this file was revoked. Please pick it again.'**
  String get error_permission_revoked;

  /// No description provided for @error_platform.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong on the device. Please try again.'**
  String get error_platform;

  /// No description provided for @error_playback_unknown.
  ///
  /// In en, this message translates to:
  /// **'Playback failed for an unknown reason.'**
  String get error_playback_unknown;

  /// No description provided for @error_playlist_name_empty.
  ///
  /// In en, this message translates to:
  /// **'Please enter a playlist name.'**
  String get error_playlist_name_empty;

  /// No description provided for @error_storage_full.
  ///
  /// In en, this message translates to:
  /// **'There is not enough storage space for this action.'**
  String get error_storage_full;

  /// No description provided for @error_subtitle_invalid.
  ///
  /// In en, this message translates to:
  /// **'This subtitle file is invalid or cannot be read.'**
  String get error_subtitle_invalid;

  /// No description provided for @error_unsupported_codec.
  ///
  /// In en, this message translates to:
  /// **'This video uses a codec this device cannot play.'**
  String get error_unsupported_codec;

  /// No description provided for @externalSubtitles.
  ///
  /// In en, this message translates to:
  /// **'External subtitles'**
  String get externalSubtitles;

  /// No description provided for @favorites.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get favorites;

  /// No description provided for @fileName.
  ///
  /// In en, this message translates to:
  /// **'File name'**
  String get fileName;

  /// No description provided for @fileSize.
  ///
  /// In en, this message translates to:
  /// **'File size'**
  String get fileSize;

  /// No description provided for @fillScreen.
  ///
  /// In en, this message translates to:
  /// **'Fill'**
  String get fillScreen;

  /// No description provided for @filter.
  ///
  /// In en, this message translates to:
  /// **'Filter'**
  String get filter;

  /// No description provided for @filterDuration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get filterDuration;

  /// No description provided for @filterFormat.
  ///
  /// In en, this message translates to:
  /// **'Format'**
  String get filterFormat;

  /// No description provided for @filterSize.
  ///
  /// In en, this message translates to:
  /// **'Size'**
  String get filterSize;

  /// No description provided for @fitScreen.
  ///
  /// In en, this message translates to:
  /// **'Fit'**
  String get fitScreen;

  /// No description provided for @folder.
  ///
  /// In en, this message translates to:
  /// **'Folder'**
  String get folder;

  /// No description provided for @folders.
  ///
  /// In en, this message translates to:
  /// **'Folders'**
  String get folders;

  /// No description provided for @fullscreen.
  ///
  /// In en, this message translates to:
  /// **'Fullscreen'**
  String get fullscreen;

  /// No description provided for @gestureBrightness.
  ///
  /// In en, this message translates to:
  /// **'Swipe for brightness'**
  String get gestureBrightness;

  /// No description provided for @gestureSeek.
  ///
  /// In en, this message translates to:
  /// **'Swipe to seek'**
  String get gestureSeek;

  /// No description provided for @gestureVolume.
  ///
  /// In en, this message translates to:
  /// **'Swipe for volume'**
  String get gestureVolume;

  /// No description provided for @gestures.
  ///
  /// In en, this message translates to:
  /// **'Gestures'**
  String get gestures;

  /// No description provided for @gridView.
  ///
  /// In en, this message translates to:
  /// **'Grid view'**
  String get gridView;

  /// No description provided for @hiddenFolder.
  ///
  /// In en, this message translates to:
  /// **'Hidden folder'**
  String get hiddenFolder;

  /// No description provided for @historyCleared.
  ///
  /// In en, this message translates to:
  /// **'History cleared'**
  String get historyCleared;

  /// No description provided for @historyCollection.
  ///
  /// In en, this message translates to:
  /// **'Collect playback history'**
  String get historyCollection;

  /// No description provided for @jumpToBookmark.
  ///
  /// In en, this message translates to:
  /// **'Jump to bookmark'**
  String get jumpToBookmark;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @learningMode.
  ///
  /// In en, this message translates to:
  /// **'Learning mode'**
  String get learningMode;

  /// No description provided for @library.
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get library;

  /// No description provided for @librarySettings.
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get librarySettings;

  /// No description provided for @listView.
  ///
  /// In en, this message translates to:
  /// **'List view'**
  String get listView;

  /// No description provided for @loadExternalSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Load external subtitle'**
  String get loadExternalSubtitle;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get loading;

  /// No description provided for @lock.
  ///
  /// In en, this message translates to:
  /// **'Lock'**
  String get lock;

  /// No description provided for @lockAuthReason.
  ///
  /// In en, this message translates to:
  /// **'Unlock Frame to continue'**
  String get lockAuthReason;

  /// No description provided for @markFavorite.
  ///
  /// In en, this message translates to:
  /// **'Add to favorites'**
  String get markFavorite;

  /// No description provided for @maxDuration.
  ///
  /// In en, this message translates to:
  /// **'Max duration'**
  String get maxDuration;

  /// No description provided for @minDuration.
  ///
  /// In en, this message translates to:
  /// **'Min duration'**
  String get minDuration;

  /// No description provided for @minutes.
  ///
  /// In en, this message translates to:
  /// **'{count} min'**
  String minutes(int count);

  /// No description provided for @myFolders.
  ///
  /// In en, this message translates to:
  /// **'My Folders'**
  String get myFolders;

  /// No description provided for @navFolders.
  ///
  /// In en, this message translates to:
  /// **'Folders'**
  String get navFolders;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navLibrary.
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get navLibrary;

  /// No description provided for @navPlaylists.
  ///
  /// In en, this message translates to:
  /// **'Playlists'**
  String get navPlaylists;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @noBookmarks.
  ///
  /// In en, this message translates to:
  /// **'No bookmarks yet'**
  String get noBookmarks;

  /// No description provided for @noNotes.
  ///
  /// In en, this message translates to:
  /// **'No notes yet'**
  String get noNotes;

  /// No description provided for @noResults.
  ///
  /// In en, this message translates to:
  /// **'No results'**
  String get noResults;

  /// No description provided for @noResultsBody.
  ///
  /// In en, this message translates to:
  /// **'Try a different search or filter.'**
  String get noResultsBody;

  /// No description provided for @noSearchHistory.
  ///
  /// In en, this message translates to:
  /// **'No recent searches'**
  String get noSearchHistory;

  /// No description provided for @noSubtitles.
  ///
  /// In en, this message translates to:
  /// **'No subtitles'**
  String get noSubtitles;

  /// No description provided for @noVideosYet.
  ///
  /// In en, this message translates to:
  /// **'No videos yet'**
  String get noVideosYet;

  /// No description provided for @noteHint.
  ///
  /// In en, this message translates to:
  /// **'Write a note…'**
  String get noteHint;

  /// No description provided for @ok.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @openFile.
  ///
  /// In en, this message translates to:
  /// **'Open video file'**
  String get openFile;

  /// No description provided for @openSourceLicenses.
  ///
  /// In en, this message translates to:
  /// **'Open-source licenses'**
  String get openSourceLicenses;

  /// No description provided for @orientationLandscape.
  ///
  /// In en, this message translates to:
  /// **'Landscape'**
  String get orientationLandscape;

  /// No description provided for @orientationPortrait.
  ///
  /// In en, this message translates to:
  /// **'Portrait'**
  String get orientationPortrait;

  /// No description provided for @pause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get pause;

  /// No description provided for @pip.
  ///
  /// In en, this message translates to:
  /// **'Picture in Picture'**
  String get pip;

  /// No description provided for @play.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get play;

  /// No description provided for @playback.
  ///
  /// In en, this message translates to:
  /// **'Playback'**
  String get playback;

  /// No description provided for @playlistCreated.
  ///
  /// In en, this message translates to:
  /// **'Playlist created'**
  String get playlistCreated;

  /// No description provided for @playlistNameHint.
  ///
  /// In en, this message translates to:
  /// **'Playlist name'**
  String get playlistNameHint;

  /// No description provided for @playlists.
  ///
  /// In en, this message translates to:
  /// **'Playlists'**
  String get playlists;

  /// No description provided for @previous.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get previous;

  /// No description provided for @privacySecurity.
  ///
  /// In en, this message translates to:
  /// **'Privacy & security'**
  String get privacySecurity;

  /// No description provided for @recentlyAdded.
  ///
  /// In en, this message translates to:
  /// **'Recently Added'**
  String get recentlyAdded;

  /// No description provided for @recentlyPlayed.
  ///
  /// In en, this message translates to:
  /// **'Recently Played'**
  String get recentlyPlayed;

  /// No description provided for @reducedMotion.
  ///
  /// In en, this message translates to:
  /// **'Reduce motion'**
  String get reducedMotion;

  /// No description provided for @rememberSpeedPerVideo.
  ///
  /// In en, this message translates to:
  /// **'Remember speed per video'**
  String get rememberSpeedPerVideo;

  /// No description provided for @removeAllFolders.
  ///
  /// In en, this message translates to:
  /// **'Remove all folders'**
  String get removeAllFolders;

  /// No description provided for @removeFolder.
  ///
  /// In en, this message translates to:
  /// **'Remove folder'**
  String get removeFolder;

  /// No description provided for @removeFolderConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove this folder from the library? Indexed videos stay in the library; the folder itself is not deleted.'**
  String get removeFolderConfirm;

  /// No description provided for @removeFromIndex.
  ///
  /// In en, this message translates to:
  /// **'Remove from library'**
  String get removeFromIndex;

  /// No description provided for @removeFromIndexConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove this video from the library? The file itself will not be deleted.'**
  String get removeFromIndexConfirm;

  /// No description provided for @removeFromPlaylist.
  ///
  /// In en, this message translates to:
  /// **'Remove from playlist'**
  String get removeFromPlaylist;

  /// No description provided for @rename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get rename;

  /// No description provided for @repeat.
  ///
  /// In en, this message translates to:
  /// **'Repeat'**
  String get repeat;

  /// No description provided for @repeatAll.
  ///
  /// In en, this message translates to:
  /// **'Repeat all'**
  String get repeatAll;

  /// No description provided for @repeatOff.
  ///
  /// In en, this message translates to:
  /// **'Repeat off'**
  String get repeatOff;

  /// No description provided for @repeatOne.
  ///
  /// In en, this message translates to:
  /// **'Repeat one'**
  String get repeatOne;

  /// No description provided for @rescanFolder.
  ///
  /// In en, this message translates to:
  /// **'Rescan folder'**
  String get rescanFolder;

  /// No description provided for @resolution.
  ///
  /// In en, this message translates to:
  /// **'Resolution'**
  String get resolution;

  /// No description provided for @resume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get resume;

  /// No description provided for @resumeOnOpen.
  ///
  /// In en, this message translates to:
  /// **'Resume from last position'**
  String get resumeOnOpen;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @screenshotProtection.
  ///
  /// In en, this message translates to:
  /// **'Block screenshots in the app'**
  String get screenshotProtection;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Search videos…'**
  String get searchHint;

  /// No description provided for @searchHistory.
  ///
  /// In en, this message translates to:
  /// **'Search history'**
  String get searchHistory;

  /// No description provided for @searchHistoryCollection.
  ///
  /// In en, this message translates to:
  /// **'Collect search history'**
  String get searchHistoryCollection;

  /// No description provided for @searchTitle.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get searchTitle;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @showHiddenFolders.
  ///
  /// In en, this message translates to:
  /// **'Show hidden folders'**
  String get showHiddenFolders;

  /// No description provided for @shuffle.
  ///
  /// In en, this message translates to:
  /// **'Shuffle'**
  String get shuffle;

  /// No description provided for @sleepTimer.
  ///
  /// In en, this message translates to:
  /// **'Sleep timer'**
  String get sleepTimer;

  /// No description provided for @sleepTimerOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get sleepTimerOff;

  /// No description provided for @smartFavorites.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get smartFavorites;

  /// No description provided for @smartUnfinished.
  ///
  /// In en, this message translates to:
  /// **'Unfinished'**
  String get smartUnfinished;

  /// No description provided for @sortBy.
  ///
  /// In en, this message translates to:
  /// **'Sort by'**
  String get sortBy;

  /// No description provided for @sortDate.
  ///
  /// In en, this message translates to:
  /// **'Date added'**
  String get sortDate;

  /// No description provided for @sortDuration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get sortDuration;

  /// No description provided for @sortName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get sortName;

  /// No description provided for @sortSize.
  ///
  /// In en, this message translates to:
  /// **'Size'**
  String get sortSize;

  /// No description provided for @speed.
  ///
  /// In en, this message translates to:
  /// **'Speed'**
  String get speed;

  /// No description provided for @storageCache.
  ///
  /// In en, this message translates to:
  /// **'Storage & cache'**
  String get storageCache;

  /// No description provided for @subtitleLanguage.
  ///
  /// In en, this message translates to:
  /// **'Preferred subtitle language'**
  String get subtitleLanguage;

  /// No description provided for @subtitleSize.
  ///
  /// In en, this message translates to:
  /// **'Subtitle size'**
  String get subtitleSize;

  /// No description provided for @subtitles.
  ///
  /// In en, this message translates to:
  /// **'Subtitles'**
  String get subtitles;

  /// No description provided for @systemLanguage.
  ///
  /// In en, this message translates to:
  /// **'System language'**
  String get systemLanguage;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// No description provided for @thumbnailCacheLimit.
  ///
  /// In en, this message translates to:
  /// **'Thumbnail cache limit'**
  String get thumbnailCacheLimit;

  /// No description provided for @totalSize.
  ///
  /// In en, this message translates to:
  /// **'Total size'**
  String get totalSize;

  /// No description provided for @trackOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get trackOff;

  /// No description provided for @unlock.
  ///
  /// In en, this message translates to:
  /// **'Unlock'**
  String get unlock;

  /// No description provided for @unlockApp.
  ///
  /// In en, this message translates to:
  /// **'Unlock'**
  String get unlockApp;

  /// No description provided for @unmarkFavorite.
  ///
  /// In en, this message translates to:
  /// **'Remove from favorites'**
  String get unmarkFavorite;

  /// No description provided for @version.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get version;

  /// No description provided for @videoInfo.
  ///
  /// In en, this message translates to:
  /// **'Video info'**
  String get videoInfo;

  /// No description provided for @videoUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This video is unavailable'**
  String get videoUnavailable;

  /// No description provided for @videosCount.
  ///
  /// In en, this message translates to:
  /// **'{count} videos'**
  String videosCount(int count);

  /// No description provided for @watchNow.
  ///
  /// In en, this message translates to:
  /// **'Watch now'**
  String get watchNow;

  /// No description provided for @moreOptions.
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get moreOptions;

  /// No description provided for @abSetA.
  ///
  /// In en, this message translates to:
  /// **'A-B'**
  String get abSetA;

  /// No description provided for @abSetB.
  ///
  /// In en, this message translates to:
  /// **'Set B'**
  String get abSetB;

  /// No description provided for @abLoopCleared.
  ///
  /// In en, this message translates to:
  /// **'Clear A-B'**
  String get abLoopCleared;

  /// No description provided for @abLoopMarkA.
  ///
  /// In en, this message translates to:
  /// **'Set A'**
  String get abLoopMarkA;

  /// No description provided for @aspectFit.
  ///
  /// In en, this message translates to:
  /// **'Fit'**
  String get aspectFit;

  /// No description provided for @aspectFill.
  ///
  /// In en, this message translates to:
  /// **'Fill'**
  String get aspectFill;

  /// No description provided for @aspectCrop.
  ///
  /// In en, this message translates to:
  /// **'Crop'**
  String get aspectCrop;

  /// No description provided for @aspectStretch.
  ///
  /// In en, this message translates to:
  /// **'Stretch'**
  String get aspectStretch;

  /// No description provided for @subtitleDelay.
  ///
  /// In en, this message translates to:
  /// **'Subtitle delay'**
  String get subtitleDelay;

  /// No description provided for @secondSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Second subtitle'**
  String get secondSubtitle;

  /// No description provided for @secondSubtitleHint.
  ///
  /// In en, this message translates to:
  /// **'Tap to load another subtitle file'**
  String get secondSubtitleHint;

  /// No description provided for @secondSubtitleDelay.
  ///
  /// In en, this message translates to:
  /// **'Second subtitle delay'**
  String get secondSubtitleDelay;

  /// No description provided for @removeSecondSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Remove the second subtitle'**
  String get removeSecondSubtitle;

  /// No description provided for @sleepEndOfVideo.
  ///
  /// In en, this message translates to:
  /// **'End of video'**
  String get sleepEndOfVideo;

  /// No description provided for @sleepTimerActive.
  ///
  /// In en, this message translates to:
  /// **'Sleep timer on'**
  String get sleepTimerActive;

  /// No description provided for @watchHistory.
  ///
  /// In en, this message translates to:
  /// **'Watch history'**
  String get watchHistory;

  /// No description provided for @watchHistoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing watched yet'**
  String get watchHistoryEmpty;

  /// No description provided for @resumeFrom.
  ///
  /// In en, this message translates to:
  /// **'Resumes at'**
  String get resumeFrom;

  /// No description provided for @watchedPercent.
  ///
  /// In en, this message translates to:
  /// **'Watched'**
  String get watchedPercent;

  /// No description provided for @aspectRatio.
  ///
  /// In en, this message translates to:
  /// **'Aspect ratio'**
  String get aspectRatio;

  /// No description provided for @rotate.
  ///
  /// In en, this message translates to:
  /// **'Rotate screen'**
  String get rotate;

  /// No description provided for @libraryTitle.
  ///
  /// In en, this message translates to:
  /// **'Your library'**
  String get libraryTitle;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @hideControls.
  ///
  /// In en, this message translates to:
  /// **'Hide controls'**
  String get hideControls;

  /// No description provided for @pictureInPicture.
  ///
  /// In en, this message translates to:
  /// **'Picture in picture'**
  String get pictureInPicture;

  /// No description provided for @subtitleDelayShort.
  ///
  /// In en, this message translates to:
  /// **'Subtitle delay'**
  String get subtitleDelayShort;

  /// No description provided for @themeMode.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get themeMode;

  /// No description provided for @themeAuto.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get themeAuto;

  /// No description provided for @foldersTitle.
  ///
  /// In en, this message translates to:
  /// **'Folders'**
  String get foldersTitle;

  /// No description provided for @nightMode.
  ///
  /// In en, this message translates to:
  /// **'Night mode'**
  String get nightMode;

  /// No description provided for @nightOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get nightOff;

  /// No description provided for @pitchCorrection.
  ///
  /// In en, this message translates to:
  /// **'Keep the natural pitch'**
  String get pitchCorrection;

  /// No description provided for @audioOnly.
  ///
  /// In en, this message translates to:
  /// **'Audio only'**
  String get audioOnly;

  /// No description provided for @audioOnlyHint.
  ///
  /// In en, this message translates to:
  /// **'Keeps playing with the screen off'**
  String get audioOnlyHint;

  /// No description provided for @audioOnlySettingsHint.
  ///
  /// In en, this message translates to:
  /// **'When off, playback stops when you lock the screen or leave the app'**
  String get audioOnlySettingsHint;

  /// No description provided for @unlockWithoutLock.
  ///
  /// In en, this message translates to:
  /// **'Continue without the lock'**
  String get unlockWithoutLock;
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {


  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar': return AppLocalizationsAr();
    case 'en': return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.'
  );
}

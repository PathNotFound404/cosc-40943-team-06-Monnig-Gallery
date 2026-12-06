// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Monnig Meteorite Gallery';

  @override
  String get navMap => 'Map';

  @override
  String get navDatabase => 'Database';

  @override
  String get navSettings => 'Settings';

  @override
  String get placeholderNotice =>
      'This screen is a placeholder. It will be built from its use case.';

  @override
  String get next => 'Next';

  @override
  String get back => 'Back';

  @override
  String get skip => 'Skip';

  @override
  String get finish => 'Finish';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get settingsSaved => 'Settings Applied';

  @override
  String get settingsSaveFailed =>
      'Your changes could not be saved. They will be lost when the app closes.';

  @override
  String get discardTitle => 'Discard changes?';

  @override
  String get discardMessage => 'Your changes have not been saved.';

  @override
  String get discard => 'Discard';

  @override
  String get keepEditing => 'Keep editing';

  @override
  String get surveyLanguageTitle => 'Choose your language';

  @override
  String get surveyDisplayTitle => 'Choose how the app looks';

  @override
  String get surveySaveFailed =>
      'Your preferences could not be saved. You may be asked again next time.';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageSpanish => 'Español';

  @override
  String get language => 'Language';

  @override
  String get textSize => 'Text size';

  @override
  String get textSizeSmall => 'Small';

  @override
  String get textSizeMedium => 'Medium';

  @override
  String get textSizeLarge => 'Large';

  @override
  String get textSizeExtraLarge => 'Extra large';

  @override
  String get colorMode => 'Color mode';

  @override
  String get colorModeLight => 'Light';

  @override
  String get colorModeDark => 'Dark';

  @override
  String get voiceSpeed => 'Voice speed';

  @override
  String get captions => 'Captions';

  @override
  String get retakeSurvey => 'Retake setup survey';

  @override
  String get retakeConfirmTitle => 'Retake setup survey?';

  @override
  String get retakeConfirmMessage =>
      'You will choose your language, text size, and color mode again.';

  @override
  String get retakeConfirm => 'Retake';

  @override
  String get resetPreferences => 'Reset preferences';

  @override
  String get resetConfirmTitle => 'Reset preferences?';

  @override
  String get resetConfirmMessage =>
      'Your language, text size, and color mode will return to their defaults.';

  @override
  String get resetConfirm => 'Reset';

  @override
  String get resetFailed => 'The reset did not complete. Please try again.';

  @override
  String get resetDone => 'Preferences reset to defaults';

  @override
  String get galleryMapTitle => 'Gallery Map';

  @override
  String get sectionsLabel => 'Sections';

  @override
  String get displaysLabel => 'Display cases';

  @override
  String exhibitTitle(int number) {
    return 'Display $number';
  }

  @override
  String get selfGuidedTourTitle => 'Self-Guided Tour';

  @override
  String get startTour => 'Start self-guided tour';

  @override
  String get visitorInfoTitle => 'Visitor Information';

  @override
  String get databaseTitle => 'Meteorite Database';

  @override
  String get searchHint => 'Search meteorites';

  @override
  String get filter => 'Filter';

  @override
  String get filterTitle => 'Filter Meteorites';

  @override
  String get favoritesTitle => 'Favorites';

  @override
  String get onDisplayTitle => 'On Display';

  @override
  String get similarTitle => 'Similar Meteorites';

  @override
  String get model3dTitle => '3D Model';

  @override
  String get noResults => 'No meteorites found';

  @override
  String get notIndicated => '[NOT INDICATED]';

  @override
  String get meteoritesLoadFailed => 'The meteorites could not be loaded.';

  @override
  String get noMeteorites => 'No meteorites to show.';

  @override
  String get contentLoadFailed => 'This content could not be loaded.';

  @override
  String get tryAgain => 'Try again';

  @override
  String get fieldMonnigNumber => 'Monnig #';

  @override
  String get fieldClass => 'Class';

  @override
  String get fieldGroup => 'Group';

  @override
  String get fieldLocation => 'Location found';

  @override
  String get fieldDateFound => 'Date found';

  @override
  String get loading => 'Loading';

  @override
  String get notTranslated => 'Not translated';

  @override
  String get galleryMapLoadFailed => 'The gallery map could not be loaded.';

  @override
  String get galleryMapNotShown =>
      'The map could not be shown. Choose a room from the list below.';

  @override
  String get galleryMapNotAvailable => 'The gallery map is not available.';

  @override
  String get galleryMapPictureLabel => 'Gallery floor plan';

  @override
  String get roomsLabel => 'Rooms';

  @override
  String get roomNoSections => 'No sections are listed for this room.';

  @override
  String get mapEntry => 'Entry';

  @override
  String get mapExit => 'Exit';

  @override
  String get mapTheater => 'Theater';

  @override
  String get sectionLoadFailed => 'This section could not be loaded.';

  @override
  String get sectionNoDisplays => 'No displays are listed for this section.';

  @override
  String get exhibitLoadFailed => 'This exhibit could not be loaded.';

  @override
  String get meteoritesLabel => 'Meteorites';

  @override
  String get listen => 'Listen';

  @override
  String get pause => 'Pause';

  @override
  String get resume => 'Resume';

  @override
  String get replay => 'Replay';

  @override
  String get listenReading => 'Reading aloud…';

  @override
  String get listenNotTranslated =>
      'This description is not available in the selected language, so it cannot be read aloud.';

  @override
  String get listenNoVoice =>
      'A voice for this language is not available on this device.';

  @override
  String get listenCouldNotStart => 'Reading could not start.';

  @override
  String get listenReadingFailed => 'Reading could not continue.';
}

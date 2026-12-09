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
      'Your language, text size, and color mode will return to their defaults. Your favorites are kept.';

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
  String get searchClear => 'Clear search';

  @override
  String meteoritesFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count meteorites found',
      one: '1 meteorite found',
    );
    return '$_temp0';
  }

  @override
  String get noSearchMatches => 'No meteorites match your search.';

  @override
  String get searchFailed => 'The search could not be completed.';

  @override
  String get filter => 'Filter';

  @override
  String get filterTitle => 'Filter Meteorites';

  @override
  String filterButtonLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Filter, $count active',
      zero: 'Filter',
    );
    return '$_temp0';
  }

  @override
  String get noFilterMatches => 'No meteorites match current filters.';

  @override
  String get clearFilters => 'Clear filters';

  @override
  String get filterClass => 'Class';

  @override
  String get filterGroup => 'Group';

  @override
  String get filterComposition => 'Composition';

  @override
  String get filterCountry => 'Country found';

  @override
  String get filterYear => 'Year found';

  @override
  String get filterOnDisplayOnly => 'On display only';

  @override
  String get filterAll => 'All';

  @override
  String get filterApply => 'Apply';

  @override
  String get filterClearAll => 'Clear all';

  @override
  String get filterFrom => 'From';

  @override
  String get filterTo => 'To';

  @override
  String get noValueMatches => 'No value matches';

  @override
  String yearRangeValue(String from, String to) {
    return '$from to $to';
  }

  @override
  String get favoritesTitle => 'Favorites';

  @override
  String get favoriteSave => 'Save favorite';

  @override
  String get favoriteRemove => 'Remove favorite';

  @override
  String get favoriteSaved => 'Saved to favorites';

  @override
  String get favoriteRemoved => 'Removed from favorites';

  @override
  String get favoriteSaveFailed => 'The favorite could not be saved.';

  @override
  String get favoriteRemoveFailed => 'The favorite could not be removed.';

  @override
  String get favoritesEmpty => 'You have no favorites yet.';

  @override
  String get favoritesEmptyHowTo =>
      'Open a meteorite and select the star to save it.';

  @override
  String get favoritesUnreadable => 'Your favorites could not be read.';

  @override
  String get favoritesLoadFailed => 'Your favorites could not be loaded.';

  @override
  String favoriteRemoveNamed(String name) {
    return 'Remove $name from favorites';
  }

  @override
  String get undo => 'Undo';

  @override
  String get onDisplayTitle => 'On Display';

  @override
  String get onDisplayOn => 'On Display on.';

  @override
  String get onDisplayOff => 'On Display off.';

  @override
  String get similarTitle => 'Similar Meteorites';

  @override
  String get model3dTitle => '3D Model';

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
  String get fieldClass => 'Class';

  @override
  String get fieldGroup => 'Group';

  @override
  String get fieldLocation => 'Location found';

  @override
  String get fieldDateFound => 'Date found';

  @override
  String get fieldComposition => 'Composition';

  @override
  String get fieldCountry => 'Country';

  @override
  String get fieldObservedFall => 'Observed fall';

  @override
  String get fieldDescription => 'Description';

  @override
  String get yes => 'Yes';

  @override
  String get no => 'No';

  @override
  String get meteoriteLoadFailed =>
      'This meteorite\'s details could not be loaded.';

  @override
  String get meteoriteNotAvailable => 'This meteorite is no longer available.';

  @override
  String get noPhoto => 'No photo available';

  @override
  String get close => 'Close';

  @override
  String photoPosition(int position, int count) {
    return 'Photo $position of $count';
  }

  @override
  String photoLabel(String name, int position, int count) {
    return '$name, photo $position of $count';
  }

  @override
  String get termOrdinaryChondrite => 'Ordinary Chondrite';

  @override
  String get termCarbonaceousChondrite => 'Carbonaceous Chondrite';

  @override
  String get termEnstatiteChondrite => 'Enstatite Chondrite';

  @override
  String get termChondrite => 'Chondrite';

  @override
  String get termAchondrite => 'Achondrite';

  @override
  String get termPrimitiveAchondrite => 'Primitive Achondrite';

  @override
  String get termDifferentiatedAchondrite => 'Differentiated Achondrite';

  @override
  String get termEnstatiteAchondrite => 'Enstatite Achondrite';

  @override
  String get termIron => 'Iron';

  @override
  String get termEucrite => 'Eucrite';

  @override
  String get termDiogenite => 'Diogenite';

  @override
  String get termHowardite => 'Howardite';

  @override
  String get termUreilite => 'Ureilite';

  @override
  String get termMesosiderite => 'Mesosiderite';

  @override
  String get termPallasite => 'Pallasite';

  @override
  String get termAubrite => 'Aubrite';

  @override
  String get termAngrite => 'Angrite';

  @override
  String get termShergottite => 'Shergottite';

  @override
  String get termNakhlite => 'Nakhlite';

  @override
  String get termChassignite => 'Chassignite';

  @override
  String get termAcapulcoite => 'Acapulcoite';

  @override
  String get termLodranite => 'Lodranite';

  @override
  String get termWinonaite => 'Winonaite';

  @override
  String get termBrachinite => 'Brachinite';

  @override
  String get termRumuruti => 'Rumuruti';

  @override
  String get termLunar => 'Lunar';

  @override
  String get termUngrouped => 'Ungrouped';

  @override
  String get termRChondrite => 'R Chondrite';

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
  String get sectionNoDisplays => 'No displays are listed for this section.';

  @override
  String get exhibitLoadFailed => 'This exhibit could not be loaded.';

  @override
  String get meteoritesLabel => 'Meteorites';

  @override
  String tourPlace(String room, int position, int count) {
    return '$room, section $position of $count';
  }

  @override
  String tourEntering(String room) {
    return 'You are entering $room';
  }

  @override
  String tourResumeOffer(String section) {
    return 'You were last at $section.';
  }

  @override
  String get tourResume => 'Resume the tour';

  @override
  String get tourStartOver => 'Start from the beginning';

  @override
  String get tourComplete => 'You have reached the end of the tour.';

  @override
  String get returnHome => 'Return Home';

  @override
  String get previous => 'Previous';

  @override
  String get tourSectionListTitle => 'Rooms and sections';

  @override
  String get tourSectionListButton => 'Choose a section';

  @override
  String get currentSection => 'Current section';

  @override
  String get tourLoadFailed => 'The tour could not be loaded.';

  @override
  String get tourNotAvailable => 'The tour is not available.';

  @override
  String get listen => 'Listen';

  @override
  String get pause => 'Pause';

  @override
  String get resume => 'Resume';

  @override
  String get replay => 'Replay';

  @override
  String get skipBack => 'Skip back';

  @override
  String get skipForward => 'Skip forward';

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

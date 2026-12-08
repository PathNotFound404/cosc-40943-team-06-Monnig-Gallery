import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';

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
    Locale('es'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Monnig Meteorite Gallery'**
  String get appTitle;

  /// No description provided for @navMap.
  ///
  /// In en, this message translates to:
  /// **'Map'**
  String get navMap;

  /// No description provided for @navDatabase.
  ///
  /// In en, this message translates to:
  /// **'Database'**
  String get navDatabase;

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

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @skip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skip;

  /// No description provided for @finish.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get finish;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @settingsSaved.
  ///
  /// In en, this message translates to:
  /// **'Settings Applied'**
  String get settingsSaved;

  /// No description provided for @settingsSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Your changes could not be saved. They will be lost when the app closes.'**
  String get settingsSaveFailed;

  /// No description provided for @discardTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard changes?'**
  String get discardTitle;

  /// No description provided for @discardMessage.
  ///
  /// In en, this message translates to:
  /// **'Your changes have not been saved.'**
  String get discardMessage;

  /// No description provided for @discard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get discard;

  /// No description provided for @keepEditing.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get keepEditing;

  /// No description provided for @surveyLanguageTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose your language'**
  String get surveyLanguageTitle;

  /// No description provided for @surveyDisplayTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose how the app looks'**
  String get surveyDisplayTitle;

  /// No description provided for @surveySaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Your preferences could not be saved. You may be asked again next time.'**
  String get surveySaveFailed;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @languageSpanish.
  ///
  /// In en, this message translates to:
  /// **'Español'**
  String get languageSpanish;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @textSize.
  ///
  /// In en, this message translates to:
  /// **'Text size'**
  String get textSize;

  /// No description provided for @textSizeSmall.
  ///
  /// In en, this message translates to:
  /// **'Small'**
  String get textSizeSmall;

  /// No description provided for @textSizeMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get textSizeMedium;

  /// No description provided for @textSizeLarge.
  ///
  /// In en, this message translates to:
  /// **'Large'**
  String get textSizeLarge;

  /// No description provided for @textSizeExtraLarge.
  ///
  /// In en, this message translates to:
  /// **'Extra large'**
  String get textSizeExtraLarge;

  /// No description provided for @colorMode.
  ///
  /// In en, this message translates to:
  /// **'Color mode'**
  String get colorMode;

  /// No description provided for @colorModeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get colorModeLight;

  /// No description provided for @colorModeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get colorModeDark;

  /// No description provided for @voiceSpeed.
  ///
  /// In en, this message translates to:
  /// **'Voice speed'**
  String get voiceSpeed;

  /// No description provided for @captions.
  ///
  /// In en, this message translates to:
  /// **'Captions'**
  String get captions;

  /// No description provided for @retakeSurvey.
  ///
  /// In en, this message translates to:
  /// **'Retake setup survey'**
  String get retakeSurvey;

  /// No description provided for @retakeConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Retake setup survey?'**
  String get retakeConfirmTitle;

  /// No description provided for @retakeConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'You will choose your language, text size, and color mode again.'**
  String get retakeConfirmMessage;

  /// No description provided for @retakeConfirm.
  ///
  /// In en, this message translates to:
  /// **'Retake'**
  String get retakeConfirm;

  /// No description provided for @resetPreferences.
  ///
  /// In en, this message translates to:
  /// **'Reset preferences'**
  String get resetPreferences;

  /// No description provided for @resetConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset preferences?'**
  String get resetConfirmTitle;

  /// No description provided for @resetConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'Your language, text size, and color mode will return to their defaults. Your favorites are kept.'**
  String get resetConfirmMessage;

  /// No description provided for @resetConfirm.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get resetConfirm;

  /// No description provided for @resetFailed.
  ///
  /// In en, this message translates to:
  /// **'The reset did not complete. Please try again.'**
  String get resetFailed;

  /// No description provided for @resetDone.
  ///
  /// In en, this message translates to:
  /// **'Preferences reset to defaults'**
  String get resetDone;

  /// No description provided for @galleryMapTitle.
  ///
  /// In en, this message translates to:
  /// **'Gallery Map'**
  String get galleryMapTitle;

  /// No description provided for @sectionsLabel.
  ///
  /// In en, this message translates to:
  /// **'Sections'**
  String get sectionsLabel;

  /// No description provided for @displaysLabel.
  ///
  /// In en, this message translates to:
  /// **'Display cases'**
  String get displaysLabel;

  /// No description provided for @exhibitTitle.
  ///
  /// In en, this message translates to:
  /// **'Display {number}'**
  String exhibitTitle(int number);

  /// No description provided for @selfGuidedTourTitle.
  ///
  /// In en, this message translates to:
  /// **'Self-Guided Tour'**
  String get selfGuidedTourTitle;

  /// No description provided for @startTour.
  ///
  /// In en, this message translates to:
  /// **'Start self-guided tour'**
  String get startTour;

  /// No description provided for @visitorInfoTitle.
  ///
  /// In en, this message translates to:
  /// **'Visitor Information'**
  String get visitorInfoTitle;

  /// No description provided for @databaseTitle.
  ///
  /// In en, this message translates to:
  /// **'Meteorite Database'**
  String get databaseTitle;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Search meteorites'**
  String get searchHint;

  /// No description provided for @searchClear.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get searchClear;

  /// No description provided for @meteoritesFound.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 meteorite found} other{{count} meteorites found}}'**
  String meteoritesFound(int count);

  /// No description provided for @noSearchMatches.
  ///
  /// In en, this message translates to:
  /// **'No meteorites match your search.'**
  String get noSearchMatches;

  /// No description provided for @searchFailed.
  ///
  /// In en, this message translates to:
  /// **'The search could not be completed.'**
  String get searchFailed;

  /// No description provided for @filter.
  ///
  /// In en, this message translates to:
  /// **'Filter'**
  String get filter;

  /// No description provided for @filterTitle.
  ///
  /// In en, this message translates to:
  /// **'Filter Meteorites'**
  String get filterTitle;

  /// No description provided for @filterButtonLabel.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Filter} other{Filter, {count} active}}'**
  String filterButtonLabel(int count);

  /// No description provided for @noFilterMatches.
  ///
  /// In en, this message translates to:
  /// **'No meteorites match current filters.'**
  String get noFilterMatches;

  /// No description provided for @clearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get clearFilters;

  /// No description provided for @filterClass.
  ///
  /// In en, this message translates to:
  /// **'Class'**
  String get filterClass;

  /// No description provided for @filterGroup.
  ///
  /// In en, this message translates to:
  /// **'Group'**
  String get filterGroup;

  /// No description provided for @filterComposition.
  ///
  /// In en, this message translates to:
  /// **'Composition'**
  String get filterComposition;

  /// No description provided for @filterCountry.
  ///
  /// In en, this message translates to:
  /// **'Country found'**
  String get filterCountry;

  /// No description provided for @filterYear.
  ///
  /// In en, this message translates to:
  /// **'Year found'**
  String get filterYear;

  /// No description provided for @filterOnDisplayOnly.
  ///
  /// In en, this message translates to:
  /// **'On display only'**
  String get filterOnDisplayOnly;

  /// No description provided for @filterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterAll;

  /// No description provided for @filterApply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get filterApply;

  /// No description provided for @filterClearAll.
  ///
  /// In en, this message translates to:
  /// **'Clear all'**
  String get filterClearAll;

  /// No description provided for @filterFrom.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get filterFrom;

  /// No description provided for @filterTo.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get filterTo;

  /// No description provided for @noValueMatches.
  ///
  /// In en, this message translates to:
  /// **'No value matches'**
  String get noValueMatches;

  /// No description provided for @yearRangeValue.
  ///
  /// In en, this message translates to:
  /// **'{from} to {to}'**
  String yearRangeValue(String from, String to);

  /// No description provided for @favoritesTitle.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get favoritesTitle;

  /// No description provided for @favoriteSave.
  ///
  /// In en, this message translates to:
  /// **'Save favorite'**
  String get favoriteSave;

  /// No description provided for @favoriteRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove favorite'**
  String get favoriteRemove;

  /// No description provided for @favoriteSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved to favorites'**
  String get favoriteSaved;

  /// No description provided for @favoriteRemoved.
  ///
  /// In en, this message translates to:
  /// **'Removed from favorites'**
  String get favoriteRemoved;

  /// No description provided for @favoriteSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'The favorite could not be saved.'**
  String get favoriteSaveFailed;

  /// No description provided for @favoriteRemoveFailed.
  ///
  /// In en, this message translates to:
  /// **'The favorite could not be removed.'**
  String get favoriteRemoveFailed;

  /// No description provided for @favoritesEmpty.
  ///
  /// In en, this message translates to:
  /// **'You have no favorites yet.'**
  String get favoritesEmpty;

  /// No description provided for @favoritesEmptyHowTo.
  ///
  /// In en, this message translates to:
  /// **'Open a meteorite and select the star to save it.'**
  String get favoritesEmptyHowTo;

  /// No description provided for @favoritesUnreadable.
  ///
  /// In en, this message translates to:
  /// **'Your favorites could not be read.'**
  String get favoritesUnreadable;

  /// No description provided for @favoritesLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Your favorites could not be loaded.'**
  String get favoritesLoadFailed;

  /// No description provided for @favoriteRemoveNamed.
  ///
  /// In en, this message translates to:
  /// **'Remove {name} from favorites'**
  String favoriteRemoveNamed(String name);

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @onDisplayTitle.
  ///
  /// In en, this message translates to:
  /// **'On Display'**
  String get onDisplayTitle;

  /// No description provided for @onDisplayOn.
  ///
  /// In en, this message translates to:
  /// **'On Display on.'**
  String get onDisplayOn;

  /// No description provided for @onDisplayOff.
  ///
  /// In en, this message translates to:
  /// **'On Display off.'**
  String get onDisplayOff;

  /// No description provided for @similarTitle.
  ///
  /// In en, this message translates to:
  /// **'Similar Meteorites'**
  String get similarTitle;

  /// No description provided for @model3dTitle.
  ///
  /// In en, this message translates to:
  /// **'3D Model'**
  String get model3dTitle;

  /// No description provided for @notIndicated.
  ///
  /// In en, this message translates to:
  /// **'[NOT INDICATED]'**
  String get notIndicated;

  /// No description provided for @meteoritesLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'The meteorites could not be loaded.'**
  String get meteoritesLoadFailed;

  /// No description provided for @noMeteorites.
  ///
  /// In en, this message translates to:
  /// **'No meteorites to show.'**
  String get noMeteorites;

  /// No description provided for @contentLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'This content could not be loaded.'**
  String get contentLoadFailed;

  /// No description provided for @tryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgain;

  /// No description provided for @fieldClass.
  ///
  /// In en, this message translates to:
  /// **'Class'**
  String get fieldClass;

  /// No description provided for @fieldGroup.
  ///
  /// In en, this message translates to:
  /// **'Group'**
  String get fieldGroup;

  /// No description provided for @fieldLocation.
  ///
  /// In en, this message translates to:
  /// **'Location found'**
  String get fieldLocation;

  /// No description provided for @fieldDateFound.
  ///
  /// In en, this message translates to:
  /// **'Date found'**
  String get fieldDateFound;

  /// No description provided for @fieldComposition.
  ///
  /// In en, this message translates to:
  /// **'Composition'**
  String get fieldComposition;

  /// No description provided for @fieldCountry.
  ///
  /// In en, this message translates to:
  /// **'Country'**
  String get fieldCountry;

  /// No description provided for @fieldObservedFall.
  ///
  /// In en, this message translates to:
  /// **'Observed fall'**
  String get fieldObservedFall;

  /// No description provided for @fieldDescription.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get fieldDescription;

  /// No description provided for @yes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get yes;

  /// No description provided for @no.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get no;

  /// No description provided for @meteoriteLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'This meteorite\'s details could not be loaded.'**
  String get meteoriteLoadFailed;

  /// No description provided for @meteoriteNotAvailable.
  ///
  /// In en, this message translates to:
  /// **'This meteorite is no longer available.'**
  String get meteoriteNotAvailable;

  /// No description provided for @noPhoto.
  ///
  /// In en, this message translates to:
  /// **'No photo available'**
  String get noPhoto;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @photoPosition.
  ///
  /// In en, this message translates to:
  /// **'Photo {position} of {count}'**
  String photoPosition(int position, int count);

  /// No description provided for @photoLabel.
  ///
  /// In en, this message translates to:
  /// **'{name}, photo {position} of {count}'**
  String photoLabel(String name, int position, int count);

  /// No description provided for @termOrdinaryChondrite.
  ///
  /// In en, this message translates to:
  /// **'Ordinary Chondrite'**
  String get termOrdinaryChondrite;

  /// No description provided for @termCarbonaceousChondrite.
  ///
  /// In en, this message translates to:
  /// **'Carbonaceous Chondrite'**
  String get termCarbonaceousChondrite;

  /// No description provided for @termEnstatiteChondrite.
  ///
  /// In en, this message translates to:
  /// **'Enstatite Chondrite'**
  String get termEnstatiteChondrite;

  /// No description provided for @termChondrite.
  ///
  /// In en, this message translates to:
  /// **'Chondrite'**
  String get termChondrite;

  /// No description provided for @termAchondrite.
  ///
  /// In en, this message translates to:
  /// **'Achondrite'**
  String get termAchondrite;

  /// No description provided for @termPrimitiveAchondrite.
  ///
  /// In en, this message translates to:
  /// **'Primitive Achondrite'**
  String get termPrimitiveAchondrite;

  /// No description provided for @termDifferentiatedAchondrite.
  ///
  /// In en, this message translates to:
  /// **'Differentiated Achondrite'**
  String get termDifferentiatedAchondrite;

  /// No description provided for @termEnstatiteAchondrite.
  ///
  /// In en, this message translates to:
  /// **'Enstatite Achondrite'**
  String get termEnstatiteAchondrite;

  /// No description provided for @termIron.
  ///
  /// In en, this message translates to:
  /// **'Iron'**
  String get termIron;

  /// No description provided for @termEucrite.
  ///
  /// In en, this message translates to:
  /// **'Eucrite'**
  String get termEucrite;

  /// No description provided for @termDiogenite.
  ///
  /// In en, this message translates to:
  /// **'Diogenite'**
  String get termDiogenite;

  /// No description provided for @termHowardite.
  ///
  /// In en, this message translates to:
  /// **'Howardite'**
  String get termHowardite;

  /// No description provided for @termUreilite.
  ///
  /// In en, this message translates to:
  /// **'Ureilite'**
  String get termUreilite;

  /// No description provided for @termMesosiderite.
  ///
  /// In en, this message translates to:
  /// **'Mesosiderite'**
  String get termMesosiderite;

  /// No description provided for @termPallasite.
  ///
  /// In en, this message translates to:
  /// **'Pallasite'**
  String get termPallasite;

  /// No description provided for @termAubrite.
  ///
  /// In en, this message translates to:
  /// **'Aubrite'**
  String get termAubrite;

  /// No description provided for @termAngrite.
  ///
  /// In en, this message translates to:
  /// **'Angrite'**
  String get termAngrite;

  /// No description provided for @termShergottite.
  ///
  /// In en, this message translates to:
  /// **'Shergottite'**
  String get termShergottite;

  /// No description provided for @termNakhlite.
  ///
  /// In en, this message translates to:
  /// **'Nakhlite'**
  String get termNakhlite;

  /// No description provided for @termChassignite.
  ///
  /// In en, this message translates to:
  /// **'Chassignite'**
  String get termChassignite;

  /// No description provided for @termAcapulcoite.
  ///
  /// In en, this message translates to:
  /// **'Acapulcoite'**
  String get termAcapulcoite;

  /// No description provided for @termLodranite.
  ///
  /// In en, this message translates to:
  /// **'Lodranite'**
  String get termLodranite;

  /// No description provided for @termWinonaite.
  ///
  /// In en, this message translates to:
  /// **'Winonaite'**
  String get termWinonaite;

  /// No description provided for @termBrachinite.
  ///
  /// In en, this message translates to:
  /// **'Brachinite'**
  String get termBrachinite;

  /// No description provided for @termRumuruti.
  ///
  /// In en, this message translates to:
  /// **'Rumuruti'**
  String get termRumuruti;

  /// No description provided for @termLunar.
  ///
  /// In en, this message translates to:
  /// **'Lunar'**
  String get termLunar;

  /// No description provided for @termUngrouped.
  ///
  /// In en, this message translates to:
  /// **'Ungrouped'**
  String get termUngrouped;

  /// No description provided for @termRChondrite.
  ///
  /// In en, this message translates to:
  /// **'R Chondrite'**
  String get termRChondrite;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get loading;

  /// No description provided for @notTranslated.
  ///
  /// In en, this message translates to:
  /// **'Not translated'**
  String get notTranslated;

  /// No description provided for @galleryMapLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'The gallery map could not be loaded.'**
  String get galleryMapLoadFailed;

  /// No description provided for @galleryMapNotShown.
  ///
  /// In en, this message translates to:
  /// **'The map could not be shown. Choose a room from the list below.'**
  String get galleryMapNotShown;

  /// No description provided for @galleryMapNotAvailable.
  ///
  /// In en, this message translates to:
  /// **'The gallery map is not available.'**
  String get galleryMapNotAvailable;

  /// No description provided for @galleryMapPictureLabel.
  ///
  /// In en, this message translates to:
  /// **'Gallery floor plan'**
  String get galleryMapPictureLabel;

  /// No description provided for @roomsLabel.
  ///
  /// In en, this message translates to:
  /// **'Rooms'**
  String get roomsLabel;

  /// No description provided for @roomNoSections.
  ///
  /// In en, this message translates to:
  /// **'No sections are listed for this room.'**
  String get roomNoSections;

  /// No description provided for @mapEntry.
  ///
  /// In en, this message translates to:
  /// **'Entry'**
  String get mapEntry;

  /// No description provided for @mapExit.
  ///
  /// In en, this message translates to:
  /// **'Exit'**
  String get mapExit;

  /// No description provided for @mapTheater.
  ///
  /// In en, this message translates to:
  /// **'Theater'**
  String get mapTheater;

  /// No description provided for @sectionNoDisplays.
  ///
  /// In en, this message translates to:
  /// **'No displays are listed for this section.'**
  String get sectionNoDisplays;

  /// No description provided for @exhibitLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'This exhibit could not be loaded.'**
  String get exhibitLoadFailed;

  /// No description provided for @meteoritesLabel.
  ///
  /// In en, this message translates to:
  /// **'Meteorites'**
  String get meteoritesLabel;

  /// No description provided for @tourPlace.
  ///
  /// In en, this message translates to:
  /// **'{room}, section {position} of {count}'**
  String tourPlace(String room, int position, int count);

  /// No description provided for @tourEntering.
  ///
  /// In en, this message translates to:
  /// **'You are entering {room}'**
  String tourEntering(String room);

  /// No description provided for @tourResumeOffer.
  ///
  /// In en, this message translates to:
  /// **'You were last at {section}.'**
  String tourResumeOffer(String section);

  /// No description provided for @tourResume.
  ///
  /// In en, this message translates to:
  /// **'Resume the tour'**
  String get tourResume;

  /// No description provided for @tourStartOver.
  ///
  /// In en, this message translates to:
  /// **'Start from the beginning'**
  String get tourStartOver;

  /// No description provided for @tourComplete.
  ///
  /// In en, this message translates to:
  /// **'You have reached the end of the tour.'**
  String get tourComplete;

  /// No description provided for @returnHome.
  ///
  /// In en, this message translates to:
  /// **'Return Home'**
  String get returnHome;

  /// No description provided for @previous.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get previous;

  /// No description provided for @tourSectionListTitle.
  ///
  /// In en, this message translates to:
  /// **'Rooms and sections'**
  String get tourSectionListTitle;

  /// No description provided for @tourSectionListButton.
  ///
  /// In en, this message translates to:
  /// **'Choose a section'**
  String get tourSectionListButton;

  /// No description provided for @currentSection.
  ///
  /// In en, this message translates to:
  /// **'Current section'**
  String get currentSection;

  /// No description provided for @tourLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'The tour could not be loaded.'**
  String get tourLoadFailed;

  /// No description provided for @tourNotAvailable.
  ///
  /// In en, this message translates to:
  /// **'The tour is not available.'**
  String get tourNotAvailable;

  /// No description provided for @listen.
  ///
  /// In en, this message translates to:
  /// **'Listen'**
  String get listen;

  /// No description provided for @pause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get pause;

  /// No description provided for @resume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get resume;

  /// No description provided for @replay.
  ///
  /// In en, this message translates to:
  /// **'Replay'**
  String get replay;

  /// No description provided for @skipBack.
  ///
  /// In en, this message translates to:
  /// **'Skip back'**
  String get skipBack;

  /// No description provided for @skipForward.
  ///
  /// In en, this message translates to:
  /// **'Skip forward'**
  String get skipForward;

  /// No description provided for @listenReading.
  ///
  /// In en, this message translates to:
  /// **'Reading aloud…'**
  String get listenReading;

  /// No description provided for @listenNotTranslated.
  ///
  /// In en, this message translates to:
  /// **'This description is not available in the selected language, so it cannot be read aloud.'**
  String get listenNotTranslated;

  /// No description provided for @listenNoVoice.
  ///
  /// In en, this message translates to:
  /// **'A voice for this language is not available on this device.'**
  String get listenNoVoice;

  /// No description provided for @listenCouldNotStart.
  ///
  /// In en, this message translates to:
  /// **'Reading could not start.'**
  String get listenCouldNotStart;

  /// No description provided for @listenReadingFailed.
  ///
  /// In en, this message translates to:
  /// **'Reading could not continue.'**
  String get listenReadingFailed;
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
      <String>['en', 'es'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}

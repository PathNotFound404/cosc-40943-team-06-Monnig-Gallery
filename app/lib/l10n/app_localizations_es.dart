// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'Galería de Meteoritos Monnig';

  @override
  String get navMap => 'Mapa';

  @override
  String get navDatabase => 'Base de datos';

  @override
  String get navSettings => 'Ajustes';

  @override
  String get next => 'Siguiente';

  @override
  String get back => 'Atrás';

  @override
  String get skip => 'Omitir';

  @override
  String get finish => 'Terminar';

  @override
  String get cancel => 'Cancelar';

  @override
  String get save => 'Guardar';

  @override
  String get settingsSaved => 'Ajustes aplicados';

  @override
  String get settingsSaveFailed =>
      'No se pudieron guardar los cambios. Se perderán al cerrar la aplicación.';

  @override
  String get discardTitle => '¿Descartar los cambios?';

  @override
  String get discardMessage => 'Los cambios no se han guardado.';

  @override
  String get discard => 'Descartar';

  @override
  String get keepEditing => 'Seguir editando';

  @override
  String get surveyLanguageTitle => 'Elige tu idioma';

  @override
  String get surveyDisplayTitle => 'Elige cómo se ve la aplicación';

  @override
  String get surveySaveFailed =>
      'No se pudieron guardar tus preferencias. Es posible que se te pregunten de nuevo la próxima vez.';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageSpanish => 'Español';

  @override
  String get language => 'Idioma';

  @override
  String get textSize => 'Tamaño del texto';

  @override
  String get textSizeSmall => 'Pequeño';

  @override
  String get textSizeMedium => 'Mediano';

  @override
  String get textSizeLarge => 'Grande';

  @override
  String get textSizeExtraLarge => 'Muy grande';

  @override
  String get colorMode => 'Modo de color';

  @override
  String get colorModeLight => 'Claro';

  @override
  String get colorModeDark => 'Oscuro';

  @override
  String get voiceSpeed => 'Velocidad de la voz';

  @override
  String get captions => 'Subtítulos';

  @override
  String get retakeSurvey => 'Repetir la encuesta inicial';

  @override
  String get retakeConfirmTitle => '¿Repetir la encuesta inicial?';

  @override
  String get retakeConfirmMessage =>
      'Volverás a elegir el idioma, el tamaño del texto y el modo de color.';

  @override
  String get retakeConfirm => 'Repetir';

  @override
  String get resetPreferences => 'Restablecer preferencias';

  @override
  String get resetConfirmTitle => '¿Restablecer las preferencias?';

  @override
  String get resetConfirmMessage =>
      'El idioma, el tamaño del texto y el modo de color volverán a sus valores predeterminados. Tus favoritos se conservan.';

  @override
  String get resetConfirm => 'Restablecer';

  @override
  String get resetFailed =>
      'No se completó el restablecimiento. Inténtalo de nuevo.';

  @override
  String get resetDone => 'Preferencias restablecidas';

  @override
  String get galleryMapTitle => 'Mapa de la galería';

  @override
  String get sectionsLabel => 'Secciones';

  @override
  String get displaysLabel => 'Vitrinas';

  @override
  String exhibitTitle(int number) {
    return 'Vitrina $number';
  }

  @override
  String get selfGuidedTourTitle => 'Recorrido autoguiado';

  @override
  String get startTour => 'Iniciar recorrido autoguiado';

  @override
  String get visitorInfoTitle => 'Información para visitantes';

  @override
  String get databaseTitle => 'Base de datos de meteoritos';

  @override
  String get searchHint => 'Buscar meteoritos';

  @override
  String get searchClear => 'Borrar búsqueda';

  @override
  String meteoritesFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count meteoritos encontrados',
      one: '1 meteorito encontrado',
    );
    return '$_temp0';
  }

  @override
  String get noSearchMatches => 'Ningún meteorito coincide con la búsqueda.';

  @override
  String get searchFailed => 'No se pudo completar la búsqueda.';

  @override
  String get filter => 'Filtrar';

  @override
  String get filterTitle => 'Filtrar meteoritos';

  @override
  String filterButtonLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Filtrar, $count activos',
      one: 'Filtrar, 1 activo',
      zero: 'Filtrar',
    );
    return '$_temp0';
  }

  @override
  String get noFilterMatches =>
      'Ningún meteorito coincide con los filtros actuales.';

  @override
  String get clearFilters => 'Quitar filtros';

  @override
  String get filterClass => 'Clase';

  @override
  String get filterGroup => 'Grupo';

  @override
  String get filterComposition => 'Composición';

  @override
  String get filterCountry => 'País del hallazgo';

  @override
  String get filterYear => 'Año del hallazgo';

  @override
  String get filterOnDisplayOnly => 'Solo en exhibición';

  @override
  String get filterAll => 'Todos';

  @override
  String get filterApply => 'Aplicar';

  @override
  String get filterClearAll => 'Borrar todo';

  @override
  String get filterFrom => 'Desde';

  @override
  String get filterTo => 'Hasta';

  @override
  String get noValueMatches => 'Ningún valor coincide';

  @override
  String yearRangeValue(String from, String to) {
    return '$from a $to';
  }

  @override
  String get favoritesTitle => 'Favoritos';

  @override
  String get favoriteSave => 'Guardar favorito';

  @override
  String get favoriteRemove => 'Quitar favorito';

  @override
  String get favoriteSaved => 'Guardado en favoritos';

  @override
  String get favoriteRemoved => 'Quitado de favoritos';

  @override
  String get favoriteSaveFailed => 'No se pudo guardar el favorito.';

  @override
  String get favoriteRemoveFailed => 'No se pudo quitar el favorito.';

  @override
  String get favoritesEmpty => 'Todavía no tienes favoritos.';

  @override
  String get favoritesEmptyHowTo =>
      'Abre un meteorito y selecciona la estrella para guardarlo.';

  @override
  String get favoritesUnreadable => 'No se pudieron leer tus favoritos.';

  @override
  String get favoritesLoadFailed => 'No se pudieron cargar tus favoritos.';

  @override
  String favoriteRemoveNamed(String name) {
    return 'Quitar $name de favoritos';
  }

  @override
  String get undo => 'Deshacer';

  @override
  String get onDisplayTitle => 'En exhibición';

  @override
  String get onDisplayOn => 'En exhibición activado.';

  @override
  String get onDisplayOff => 'En exhibición desactivado.';

  @override
  String get similarTitle => 'Meteoritos similares';

  @override
  String get model3dTitle => 'Modelo 3D';

  @override
  String get notIndicated => '[NO INDICADO]';

  @override
  String get meteoritesLoadFailed => 'No se pudieron cargar los meteoritos.';

  @override
  String get noMeteorites => 'No hay meteoritos para mostrar.';

  @override
  String get contentLoadFailed => 'No se pudo cargar este contenido.';

  @override
  String get tryAgain => 'Reintentar';

  @override
  String get fieldClass => 'Clase';

  @override
  String get fieldGroup => 'Grupo';

  @override
  String get fieldLocation => 'Lugar del hallazgo';

  @override
  String get fieldDateFound => 'Fecha del hallazgo';

  @override
  String get fieldComposition => 'Composición';

  @override
  String get fieldCountry => 'País';

  @override
  String get fieldObservedFall => 'Caída observada';

  @override
  String get fieldDescription => 'Descripción';

  @override
  String get yes => 'Sí';

  @override
  String get no => 'No';

  @override
  String get meteoriteLoadFailed =>
      'No se pudieron cargar los detalles de este meteorito.';

  @override
  String get meteoriteNotAvailable => 'Este meteorito ya no está disponible.';

  @override
  String get noPhoto => 'No hay foto disponible';

  @override
  String get close => 'Cerrar';

  @override
  String photoPosition(int position, int count) {
    return 'Foto $position de $count';
  }

  @override
  String photoLabel(String name, int position, int count) {
    return '$name, foto $position de $count';
  }

  @override
  String get termOrdinaryChondrite => 'Condrita ordinaria';

  @override
  String get termCarbonaceousChondrite => 'Condrita carbonácea';

  @override
  String get termEnstatiteChondrite => 'Condrita de enstatita';

  @override
  String get termChondrite => 'Condrita';

  @override
  String get termAchondrite => 'Acondrita';

  @override
  String get termPrimitiveAchondrite => 'Acondrita primitiva';

  @override
  String get termDifferentiatedAchondrite => 'Acondrita diferenciada';

  @override
  String get termEnstatiteAchondrite => 'Acondrita de enstatita';

  @override
  String get termIron => 'Hierro';

  @override
  String get termEucrite => 'Eucrita';

  @override
  String get termDiogenite => 'Diogenita';

  @override
  String get termHowardite => 'Howardita';

  @override
  String get termUreilite => 'Ureilita';

  @override
  String get termMesosiderite => 'Mesosiderito';

  @override
  String get termPallasite => 'Pallasita';

  @override
  String get termAubrite => 'Aubrita';

  @override
  String get termAngrite => 'Angrita';

  @override
  String get termShergottite => 'Shergottita';

  @override
  String get termNakhlite => 'Nakhlita';

  @override
  String get termChassignite => 'Chassignita';

  @override
  String get termAcapulcoite => 'Acapulcoíta';

  @override
  String get termLodranite => 'Lodranita';

  @override
  String get termWinonaite => 'Winonaíta';

  @override
  String get termBrachinite => 'Brachinita';

  @override
  String get termRumuruti => 'Rumuruti';

  @override
  String get termLunar => 'Lunar';

  @override
  String get termUngrouped => 'No agrupado';

  @override
  String get termRChondrite => 'Condrita R';

  @override
  String get loading => 'Cargando';

  @override
  String get notTranslated => 'Sin traducir';

  @override
  String get galleryMapLoadFailed => 'No se pudo cargar el mapa de la galería.';

  @override
  String get galleryMapNotShown =>
      'No se pudo mostrar el mapa. Elija una sala de la lista de abajo.';

  @override
  String get galleryMapNotAvailable =>
      'El mapa de la galería no está disponible.';

  @override
  String get galleryMapPictureLabel => 'Plano de la galería';

  @override
  String get roomsLabel => 'Salas';

  @override
  String get roomNoSections => 'No hay secciones registradas para esta sala.';

  @override
  String get mapEntry => 'Entrada';

  @override
  String get mapExit => 'Salida';

  @override
  String get mapTheater => 'Teatro';

  @override
  String get sectionNoDisplays =>
      'No hay vitrinas registradas para esta sección.';

  @override
  String get exhibitLoadFailed => 'No se pudo cargar esta exhibición.';

  @override
  String get meteoritesLabel => 'Meteoritos';

  @override
  String tourPlace(String room, int position, int count) {
    return '$room, sección $position de $count';
  }

  @override
  String tourEntering(String room) {
    return 'Está entrando en $room';
  }

  @override
  String tourResumeOffer(String section) {
    return 'La última vez estaba en $section.';
  }

  @override
  String get tourResume => 'Continuar el recorrido';

  @override
  String get tourStartOver => 'Empezar desde el principio';

  @override
  String get tourComplete => 'Ha llegado al final del recorrido.';

  @override
  String get returnHome => 'Volver al inicio';

  @override
  String get previous => 'Anterior';

  @override
  String get tourSectionListTitle => 'Salas y secciones';

  @override
  String get tourSectionListButton => 'Elegir una sección';

  @override
  String get currentSection => 'Sección actual';

  @override
  String get tourLoadFailed => 'No se pudo cargar el recorrido.';

  @override
  String get tourNotAvailable => 'El recorrido no está disponible.';

  @override
  String get listen => 'Escuchar';

  @override
  String get pause => 'Pausar';

  @override
  String get resume => 'Reanudar';

  @override
  String get replay => 'Repetir';

  @override
  String get skipBack => 'Retroceder';

  @override
  String get skipForward => 'Avanzar';

  @override
  String get listenReading => 'Leyendo en voz alta…';

  @override
  String get listenNotTranslated =>
      'Esta descripción no está disponible en el idioma seleccionado, por lo que no se puede leer en voz alta.';

  @override
  String get listenNoVoice =>
      'No hay una voz disponible para este idioma en este dispositivo.';

  @override
  String get listenCouldNotStart => 'No se pudo iniciar la lectura.';

  @override
  String get listenReadingFailed => 'No se pudo continuar la lectura.';
}

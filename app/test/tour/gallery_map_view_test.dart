import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monnig_gallery/app/theme.dart';
import 'package:monnig_gallery/tour/gallery.dart';
import 'package:monnig_gallery/tour/gallery_repository.dart';
import 'package:monnig_gallery/tour/screens/gallery_map_view.dart';

import 'tour_harness.dart';

/// The map view on its own, with the taps it reports.
class _Probe {
  final hits = <String>[];

  Widget view({GalleryMap map = sampleGalleryMap, List<Room>? rooms}) =>
      Scaffold(
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            GalleryMapView(
              map: map,
              rooms: rooms ?? sampleRooms,
              onRoom: (room) => hits.add(room.id),
              onSection: (room, section) => hits.add('${room.id}/${section.id}'),
            ),
          ],
        ),
      );
}

/// Taps the map at [point], in map units.
Future<void> tapMap(WidgetTester tester, Offset point) async {
  final rect = tester.getRect(find.byType(GalleryMapView));
  final scale = rect.width / sampleGalleryMap.size!.width;
  await tester.tapAt(rect.topLeft + point * scale);
  await tester.pump();
}

void main() {
  group('hit testing, in map units', () {
    MapHit hit(Offset p) => hitTestGalleryMap(sampleGalleryMap, sampleRooms, p);

    test('5a: the theater and the space outside open nothing', () {
      for (final p in const [
        Offset(400, 300), // theater, over Stones, Irons and History
        Offset(650, 800), // below the floor, between Room 1 and Entry
        Offset(1105, 150), // between the Room 2 and Room 3 buttons
        Offset(5, 5),
      ]) {
        expect(hit(p).room, isNull, reason: '$p');
      }
    });

    test('Stony Irons owns the strip it shares with History', () {
      expect(hit(const Offset(535, 350)).section!.id, 'stony-irons');
      expect(hit(const Offset(535, 450)).section!.id, 'history');
    });
  });

  testWidgets('5b: a tap inside each section reports that section', (
    tester,
  ) async {
    await usePhone(tester);
    final probe = _Probe();
    await tester.pumpWidget(tourApp(probe.view()));
    for (final room in sampleRooms) {
      for (final s in room.sections) {
        await tapMap(tester, s.labelBox!.center);
      }
      await tapMap(tester, room.buttonArea!.bounds.center);
    }
    expect(probe.hits, [
      'room-1/asteroids',
      'room-1/history',
      'room-1/stones',
      'room-1/irons',
      'room-1/stony-irons',
      'room-1',
      'room-2/impacts',
      'room-2/collisions',
      'room-2',
      'room-3/texas-meteorites',
      'room-3',
    ]);

    probe.hits.clear();
    await tapMap(tester, const Offset(400, 300));
    await tapMap(tester, const Offset(650, 800));
    expect(probe.hits, isEmpty, reason: '5a');
  });

  testWidgets('main: the eight section names and three room buttons', (
    tester,
  ) async {
    await usePhone(tester);
    await tester.pumpWidget(tourApp(_Probe().view()));
    for (final s in sampleRooms.expand((r) => r.sections)) {
      expect(find.text(s.name), findsOneWidget);
    }
    for (final name in ['Room 1', 'Room 2', 'Room 3']) {
      expect(find.text(name), findsOneWidget);
    }
  });

  testWidgets('4a: one spoken label each, in walking order', (tester) async {
    await usePhone(tester);
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(tourApp(_Probe().view()));

    final labels = tester.semantics
        .simulatedAccessibilityTraversal()
        .map((n) => n.label)
        .where((l) => l.isNotEmpty)
        .toList();
    expect(labels, [
      'Gallery floor plan',
      'Room 1',
      'Asteroids',
      'History',
      'Stones',
      'Irons',
      'Stony Irons',
      'Room 2',
      'Impacts',
      'Collisions',
      'Room 3',
      'Texas Meteorites',
      'Entry',
      'Theater',
      'Exit',
    ]);

    // Rooms and sections are buttons; the landmarks are not.
    expect(
      find.bySemanticsLabel('Asteroids'),
      findsOneWidget,
      reason: 'the drawn name is not read a second time',
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('Room 2')),
      matchesSemantics(label: 'Room 2', isButton: true, hasTapAction: true),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('Theater')),
      matchesSemantics(label: 'Theater'),
    );
    semantics.dispose();
  });

  testWidgets('4a, text size: map labels stay inside their label boxes', (
    tester,
  ) async {
    await usePhone(tester);
    await tester.pumpWidget(
      tourApp(_Probe().view(), textScale: largestTextScale),
    );
    final mapRect = tester.getRect(find.byType(GalleryMapView));
    final scale = mapRect.width / sampleGalleryMap.size!.width;
    for (final s in sampleRooms.expand((r) => r.sections)) {
      final box = s.labelBox!;
      final screenBox = Rect.fromLTRB(
        mapRect.left + box.left * scale,
        mapRect.top + box.top * scale,
        mapRect.left + box.right * scale,
        mapRect.top + box.bottom * scale,
      ).inflate(0.5);
      final label = tester.getRect(find.text(s.name));
      expect(
        screenBox.contains(label.topLeft) &&
            screenBox.contains(label.bottomRight),
        isTrue,
        reason: '${s.name}: $label is outside $screenBox',
      );
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('labels are fitted in the style they are drawn in', (
    tester,
  ) async {
    // Text adds the screen's style (font, letter spacing) to a label's own.
    // Wide letter spacing makes a label measured without it overflow.
    await usePhone(tester);
    await tester.pumpWidget(
      tourApp(
        DefaultTextStyle.merge(
          style: const TextStyle(letterSpacing: 3),
          child: _Probe().view(),
        ),
      ),
    );
    final labels = tester.renderObjectList<RenderParagraph>(
      find.descendant(
        of: find.byType(GalleryMapView),
        matching: find.byType(RichText),
      ),
    );
    expect(labels, isNotEmpty);
    for (final label in labels) {
      final box = label.constraints.biggest;
      final name = label.text.toPlainText();
      expect(
        label.getMinIntrinsicWidth(double.infinity),
        lessThanOrEqualTo(box.width + 0.01),
        reason: '$name: a word is wider than its box',
      );
      expect(
        label.getMinIntrinsicHeight(box.width),
        lessThanOrEqualTo(box.height + 0.01),
        reason: '$name: taller than its box',
      );
    }
  });

  // The test font draws every letter as a square, so these check the rule,
  // not the sizes a phone shows (the manual rows cover those).
  test('labels wrap between words and never split one', () {
    const style = TextStyle(fontWeight: FontWeight.w600);
    const box = Size(70, 40);
    final size = fitLabelFontSize('Texas Meteorites', style, box);
    expect(fitLabelFontSize('Texas Meteorites', style, const Size(600, 40)), 14);
    expect(size, lessThan(14));
    for (final word in ['Texas', 'Meteorites']) {
      final p = TextPainter(
        text: TextSpan(text: word, style: style.copyWith(fontSize: size)),
        textDirection: TextDirection.ltr,
      )..layout();
      expect(p.width, lessThanOrEqualTo(box.width), reason: word);
    }
    final all = TextPainter(
      text: TextSpan(
        text: 'Texas Meteorites',
        style: style.copyWith(fontSize: size),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: box.width);
    expect(all.height, lessThanOrEqualTo(box.height));
    expect(all.computeLineMetrics(), hasLength(2), reason: 'wraps');
  });

  test('the label size is the one shrinking from 14 in 0.25 steps finds', () {
    // The rule as first written: try 14, 13.75, ... and keep the first that
    // fits, or the first size at or below 0.5.
    double shrinking(String text, TextStyle style, Size box) {
      var size = 14.0;
      bool fits(double s) {
        for (final w in text.split(' ')) {
          final p = TextPainter(
            text: TextSpan(
              text: w,
              style: style.copyWith(fontSize: s),
            ),
            textDirection: TextDirection.ltr,
          )..layout();
          if (p.width > box.width) return false;
        }
        final p = TextPainter(
          text: TextSpan(
            text: text,
            style: style.copyWith(fontSize: s),
          ),
          textDirection: TextDirection.ltr,
        )..layout(maxWidth: box.width);
        return p.height <= box.height;
      }

      while (size > 0.5 && !fits(size)) {
        size -= 0.25;
      }
      return size;
    }

    const style = TextStyle(fontWeight: FontWeight.w600);
    final labels = <(String, Rect)>[
      for (final room in sampleRooms)
        for (final s in room.sections) (s.name, s.labelBox!),
      ('Room 1', sampleRooms.first.buttonArea!.bounds),
      (
        'Un nombre bastante largo para una sección',
        const Rect.fromLTWH(0, 0, 200, 90),
      ),
    ];
    // A 360-wide phone, a wide tablet, and a box too small for any size.
    for (final width in [328.0, 1000.0, 20.0]) {
      final scale = width / sampleGalleryMap.size!.width;
      for (final (text, box) in labels) {
        final size = box.size * scale;
        expect(
          fitLabelFontSize(text, style, size),
          shrinking(text, style, size),
          reason: '$text at $width',
        );
      }
    }
  });

  testWidgets('the picture is decoded at the width it is shown', (
    tester,
  ) async {
    await usePhone(tester);
    await tester.pumpWidget(tourApp(_Probe().view()));
    final image = tester.widget<Image>(find.byType(Image)).image;
    final shown = tester.getSize(find.byType(GalleryMapView)).width;
    expect(
      (image as ResizeImage).width,
      (shown * tester.view.devicePixelRatio).ceil(),
    );
  });

  for (final (mode, picture, colors) in [
    (
      ThemeMode.light,
      'assets/content/gallery-map.png',
      GalleryMapColors.standard,
    ),
    (
      ThemeMode.dark,
      'assets/content/gallery-map-dark.png',
      GalleryMapColors.dark,
    ),
  ]) {
    testWidgets('Dark mode: the picture and the label color follow the mode '
        '($mode)', (tester) async {
      await usePhone(tester);
      await tester.pumpWidget(tourApp(_Probe().view(), themeMode: mode));
      final image = tester.widget<Image>(find.byType(Image)).image;
      final asset = (image as ResizeImage).imageProvider as AssetImage;
      expect(asset.assetName, picture);
      for (final text in ['Asteroids', 'Room 1', 'Entry']) {
        expect(
          tester.widget<Text>(find.text(text)).style!.color,
          colors.label,
          reason: text,
        );
      }
    });
  }

  testWidgets('3b: with no picture, only the message is left', (tester) async {
    await usePhone(tester);
    await tester.pumpWidget(tourApp(_Probe().view(map: GalleryMap.none)));
    expect(
      find.text('The map could not be shown. Choose a room from the list below.'),
      findsOneWidget,
    );
    expect(find.text('Asteroids'), findsNothing);
    expect(find.text('Room 1'), findsNothing);
  });

  testWidgets('3b: a picture that fails to load leaves only the message', (
    tester,
  ) async {
    await usePhone(tester);
    const broken = GalleryMap(
      picture: 'assets/content/no-such-picture.png',
      size: Size(1470, 830),
    );
    await tester.pumpWidget(tourApp(_Probe().view(map: broken)));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pump();
    await tester.pump();
    expect(
      find.text('The map could not be shown. Choose a room from the list below.'),
      findsOneWidget,
    );
    expect(find.text('Asteroids'), findsNothing);
    expect(find.text('Room 1'), findsNothing);
  });

  testWidgets('3b: a dark picture that fails to load leaves only the message', (
    tester,
  ) async {
    await usePhone(tester);
    const brokenDark = GalleryMap(
      picture: 'assets/content/gallery-map.png',
      darkPicture: 'assets/content/no-such-picture.png',
      size: Size(1470, 830),
    );
    await tester.pumpWidget(
      tourApp(_Probe().view(map: brokenDark), themeMode: ThemeMode.dark),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pump();
    await tester.pump();
    expect(
      find.text(
        'The map could not be shown. Choose a room from the list below.',
      ),
      findsOneWidget,
    );
    expect(find.text('Room 1'), findsNothing);
  });
}

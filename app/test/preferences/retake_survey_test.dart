// `UC-PREF-retake-setup-survey`, with a confirmation before it starts.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monnig_gallery/preferences/preferences.dart';

import 'settings_harness.dart';

void main() {
  late App app;
  setUp(() => app = App());

  Future<void> askToRetake(WidgetTester tester) async {
    await app.pump(tester);
    await tap(tester, 'Settings');
    await tap(tester, 'Retake setup survey');
  }

  Future<void> startRetake(WidgetTester tester) async {
    await askToRetake(tester);
    await tap(tester, 'Retake');
  }

  Future<void> back(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  }

  testWidgets('declining the confirmation stays on Settings', (tester) async {
    await askToRetake(tester);
    await tap(tester, 'Cancel');

    expect(find.text('Next'), findsNothing);
    expect(find.text('Save'), findsOneWidget);
    expect(app.store.writes, 0);
  });

  testWidgets('3d: unsaved changes are kept unless the retake is confirmed', (
    tester,
  ) async {
    await app.pump(tester);
    await tap(tester, 'Settings');
    await tap(tester, 'Dark');
    await tap(tester, 'Retake setup survey');
    expect(find.textContaining('have not been saved'), findsOneWidget);
    await tap(tester, 'Cancel');
    expect(brightnessAt(tester, find.text('Save')), Brightness.dark);

    await tap(tester, 'Retake setup survey');
    await tap(tester, 'Retake');
    await tap(tester, 'Cancel');
    expect(brightnessAt(tester, find.text('Save')), Brightness.light);
    expect(app.store.writes, 0);
  });

  testWidgets('main flow: saves the answers and returns to Settings', (
    tester,
  ) async {
    await startRetake(tester);
    expect(find.byType(NavigationBar), findsNothing);
    await tap(tester, 'Next');
    await tap(tester, 'Dark');
    await tap(tester, 'Finish');

    expect(find.text('Save'), findsOneWidget);
    expect(app.preferences.current, start.copyWith(colorMode: ColorMode.dark));
    expect(app.store.writes, 1);
  });

  testWidgets('5b, *a: Back goes to the first screen, then cancels', (
    tester,
  ) async {
    await startRetake(tester);
    await tap(tester, 'Next');
    await tap(tester, 'Dark');

    await back(tester);
    expect(find.text('Next'), findsOneWidget);

    await back(tester);
    expect(find.text('Next'), findsNothing);
    expect(find.text('Save'), findsOneWidget);
    expect(app.preferences.current, start);
    expect(app.store.writes, 0);
  });

  testWidgets('Cancel and Back do nothing while Finish is saving', (
    tester,
  ) async {
    final hold = app.store.hold = Completer<void>();
    await startRetake(tester);
    await tap(tester, 'Next');
    await tap(tester, 'Dark');
    await tap(tester, 'Finish');

    await tap(tester, 'Cancel');
    expect(find.text('Finish'), findsOneWidget);
    // Back from the second screen, then from the first.
    await back(tester);
    await back(tester);
    expect(find.byType(NavigationBar), findsNothing);

    hold.complete();
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Save'), findsOneWidget);
    expect(app.preferences.current.colorMode, ColorMode.dark);
  });

  testWidgets('6a: a failed save applies the values and reports it', (
    tester,
  ) async {
    app.store.failWrites = true;
    await startRetake(tester);
    await tap(tester, 'Next');
    await tap(tester, 'Dark');
    await tap(tester, 'Finish');

    expect(find.text('Save'), findsOneWidget);
    expect(app.preferences.current.colorMode, ColorMode.dark);
    expect(find.textContaining('could not be saved'), findsOneWidget);
  });
}

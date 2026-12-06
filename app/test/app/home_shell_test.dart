// Android Back on the Home screen: it belongs to the tab on screen, never to
// a hidden tab.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monnig_gallery/collection/meteorite_repository.dart';

import '../support/collection_harness.dart';

/// The Navigators of the Map, Database and Settings tabs, in that order.
List<NavigatorState> tabNavigators(WidgetTester tester) => tester
    .stateList<NavigatorState>(
      find.descendant(
        of: find.byType(IndexedStack),
        matching: find.byType(Navigator, skipOffstage: false),
        skipOffstage: false,
      ),
    )
    .toList();

/// Presses Android Back; returns whether the app asked to close.
Future<bool> pressSystemBack(WidgetTester tester) async {
  var exited = false;
  final messenger = tester.binding.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    if (call.method == 'SystemNavigator.pop') exited = true;
    return null;
  });
  addTearDown(
    () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
  );
  await messenger.handlePlatformMessage(
    'flutter/navigation',
    const JSONMethodCodec().encodeMethodCall(const MethodCall('popRoute')),
    (_) {},
  );
  await tester.pumpAndSettle();
  return exited;
}

Route<void> page(String text) =>
    MaterialPageRoute(builder: (_) => Scaffold(body: Text(text)));

void main() {
  testWidgets('Back pops the Map tab even after a screen was closed on the '
      'Database tab', (tester) async {
    await pumpApp(tester, FakeMeteoriteRepository());
    final tabs = tabNavigators(tester);

    tabs[0].push(page('Pushed on Map'));
    await tester.pumpAndSettle();
    await selectTab(tester, 'Database');
    tabs[1].push(page('Pushed on Database'));
    await tester.pumpAndSettle();
    tabs[1].pop();
    await tester.pumpAndSettle();
    await selectTab(tester, 'Map');
    await tester.pumpAndSettle();

    expect(await pressSystemBack(tester), isFalse);
    expect(tabs[0].canPop(), isFalse);
    expect(find.text('Pushed on Map'), findsNothing);
  });

  testWidgets('Back on the first screen of the Map tab closes the app, even '
      'with a screen open on the Database tab', (tester) async {
    await pumpApp(tester, FakeMeteoriteRepository());
    final tabs = tabNavigators(tester);

    await selectTab(tester, 'Database');
    tabs[1].push(page('Pushed on Database'));
    await tester.pumpAndSettle();
    await selectTab(tester, 'Map');
    await tester.pumpAndSettle();

    expect(await pressSystemBack(tester), isTrue);
    // The Database tab still remembers where the visitor was.
    expect(tabs[1].canPop(), isTrue);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monnig_gallery/app/app.dart';
import 'package:monnig_gallery/preferences/preferences.dart';

void main() {
  testWidgets('a nested text size replaces the outer one and keeps the '
      'device setting', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    late double scale;

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => applyTextSize(
            context,
            TextSize.extraLarge,
            Builder(
              builder: (context) => applyTextSize(
                context,
                TextSize.large,
                Builder(
                  builder: (context) {
                    scale = MediaQuery.textScalerOf(context).scale(1);
                    return const SizedBox();
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );

    expect(scale, 2 * TextSize.large.scale);
  });
}

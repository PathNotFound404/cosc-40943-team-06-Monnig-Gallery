// UC-DAT-browse-database: the Content Repository's load rules (3a, 3b, 3c),
// the sort order, and the full collection (dat.md, Tests).
import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monnig_gallery/collection/meteorite.dart';
import 'package:monnig_gallery/collection/meteorite_repository.dart';
import 'package:monnig_gallery/shared/content_load_exception.dart';

/// An asset bundle whose meteorites file the test can change, hold open and
/// count reads of. A null [text] is a missing asset.
class _TestBundle extends CachingAssetBundle {
  _TestBundle(this.text);

  String? text;
  int reads = 0;

  /// When set, each read waits for this before answering.
  Completer<void>? gate;

  @override
  Future<ByteData> load(String key) async {
    reads++;
    await gate?.future;
    final t = key == BundledMeteoriteRepository.assetPath ? text : null;
    if (t == null) throw FlutterError('Unable to load asset: $key');
    return ByteData.sublistView(Uint8List.fromList(utf8.encode(t)));
  }
}

BundledMeteoriteRepository _repo(_TestBundle bundle) =>
    BundledMeteoriteRepository(bundle: bundle);

Meteorite _m(String number, String name) =>
    Meteorite(monnigNumber: number, meteoriteName: name);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('sort order (Meteorite.compareForList)', () {
    List<String> sorted(List<Meteorite> list) =>
        ([...list]..sort(Meteorite.compareForList))
            .map((m) => '${m.meteoriteName}/${m.monnigNumber}')
            .toList();

    test('ignores case', () {
      expect(
        sorted([_m('M2', 'toluca'), _m('M1', 'Abee'), _m('M3', 'beaver')]),
        ['Abee/M1', 'beaver/M3', 'toluca/M2'],
      );
    });

    test('orders equal names by monnigNumber', () {
      expect(
        sorted([
          _m('M8.38', 'Toluca'),
          _m('M8.29', 'toluca'),
          _m('M8.3', 'Toluca'),
        ]),
        ['toluca/M8.29', 'Toluca/M8.3', 'Toluca/M8.38'],
      );
    });

    test('puts records with no name last', () {
      expect(sorted([_m('M1', ''), _m('M2', 'Zagami'), _m('M0', '')]), [
        'Zagami/M2',
        '/M0',
        '/M1',
      ]);
    });
  });

  group('3a: a load that fails throws ContentLoadException', () {
    final failures = <String, String?>{
      'a missing asset': null,
      'invalid JSON': 'not json',
      'a truncated file': '[{"monnigNumber": "M1", "meteoriteName": "Ab',
      'a top level that is not an array': '{"monnigNumber": "M1"}',
      'a non-empty array with no readable entry':
          '[1, "x", {"meteoriteName": "No number"}]',
    };
    failures.forEach((name, text) {
      test(name, () async {
        await expectLater(
          _repo(_TestBundle(text)).getAll(),
          throwsA(isA<ContentLoadException>()),
        );
      });
    });

    test(
      'after a failure the next getAll() reads again and can succeed',
      () async {
        final bundle = _TestBundle('not json');
        final repo = _repo(bundle);
        await expectLater(repo.getAll(), throwsA(isA<ContentLoadException>()));

        bundle.text = jsonEncode([
          {'monnigNumber': 'M1', 'meteoriteName': 'Abee'},
        ]);
        final list = await repo.getAll();
        expect(list.single.meteoriteName, 'Abee');
        expect(bundle.reads, 2);
      },
    );

    test(
      'two calls during one load read the asset once and get one result',
      () async {
        final bundle = _TestBundle(
          jsonEncode([
            {'monnigNumber': 'M1', 'meteoriteName': 'Abee'},
          ]),
        )..gate = Completer<void>();
        final repo = _repo(bundle);

        final first = repo.getAll();
        final second = repo.getAll();
        bundle.gate!.complete();
        final results = await Future.wait([first, second]);

        expect(bundle.reads, 1);
        expect(identical(results[0], results[1]), isTrue);
      },
    );

    test('a successful load is kept for the rest of the launch', () async {
      final bundle = _TestBundle(
        jsonEncode([
          {'monnigNumber': 'M1', 'meteoriteName': 'Abee'},
        ]),
      );
      final repo = _repo(bundle);
      await repo.getAll();
      await repo.getAll();
      expect(bundle.reads, 1);
    });
  });

  test('3b: an empty array is an empty list, not a failure', () async {
    expect(await _repo(_TestBundle('[]')).getAll(), isEmpty);
  });

  group('3c: unreadable records', () {
    test('non-objects and records with no monnigNumber are left out', () async {
      final list = await _repo(
        _TestBundle(
          jsonEncode([
            42,
            'text',
            null,
            [1, 2],
            {'meteoriteName': 'No number'},
            {'monnigNumber': '   ', 'meteoriteName': 'Blank number'},
            {'monnigNumber': 'M2', 'meteoriteName': 'Kept'},
          ]),
        ),
      ).getAll();
      expect(list.map((m) => m.monnigNumber), ['M2']);
    });

    test(
      'empty, blank, oversized and wrongly typed values never throw',
      () async {
        final long = 'A' * 1000;
        final list = await _repo(
          _TestBundle(
            jsonEncode([
              {'monnigNumber': 'M1', 'meteoriteName': ''},
              {'monnigNumber': 'M2', 'meteoriteName': '   '},
              {'monnigNumber': 'M3', 'meteoriteName': long},
              {
                'monnigNumber': 'M4',
                'meteoriteName': ['a', 'list'],
              },
              {
                'monnigNumber': 'M5',
                'meteoriteName': {'an': 'object'},
              },
              {'monnigNumber': 398, 'meteoriteName': 'Numeric number'},
              {
                'monnigNumber': 'M6',
                'meteoriteName': 'Odd fields',
                'images': 'not a list',
                'onDisplay': 'Yes',
                'fall': 'No',
                'description': 7,
              },
            ]),
          ),
        ).getAll();

        Meteorite byNumber(String n) =>
            list.firstWhere((m) => m.monnigNumber == n);
        expect(list, hasLength(7));
        // A blank, whitespace-only or wrongly typed name is kept with no name.
        for (final n in ['M1', 'M2', 'M4', 'M5']) {
          expect(byNumber(n).meteoriteName, isEmpty, reason: n);
        }
        expect(byNumber('M3').meteoriteName, long);
        // A numeric monnigNumber is kept as its text.
        expect(byNumber('398').meteoriteName, 'Numeric number');
        expect(byNumber('M6').images, isEmpty);
        // Records with no name sort last.
        expect(list.take(3).map((m) => m.meteoriteName), [
          long,
          'Numeric number',
          'Odd fields',
        ]);
      },
    );

    test('the returned list cannot be changed by a screen', () async {
      final list = await _repo(
        _TestBundle(
          jsonEncode([
            {'monnigNumber': 'M1', 'meteoriteName': 'Abee'},
          ]),
        ),
      ).getAll();
      expect(() => list.add(_m('M2', 'X')), throwsUnsupportedError);
    });
  });

  test('FakeMeteoriteRepository sorts with the same comparator', () async {
    final fake = FakeMeteoriteRepository([
      _m('M2', 'toluca'),
      _m('M1', ''),
      _m('M3', 'Abee'),
    ]);
    expect((await fake.getAll()).map((m) => m.monnigNumber), [
      'M3',
      'M2',
      'M1',
    ]);
  });

  // The committed file, through the real repository (SCA-full-collection).
  // It has 3,075 entries today; the one with no monnigNumber (a Canyon
  // Diablo specimen) is left out (3c2), so 3,074 come back.
  test('full collection: the bundled meteorites.json loads', () async {
    final all = await BundledMeteoriteRepository().getAll();
    expect(all, hasLength(3074));
    expect(all.first.meteoriteName, 'Abbott');
  });

  // Every picture the committed file names is bundled under its asset path
  // (pubspec.yaml lists assets/images/). NWA 5000's picture is knowingly
  // missing and shows the placeholder (4a); drop it here once it is added.
  test('full collection: every named image is a bundled asset', () async {
    final all = await BundledMeteoriteRepository().getAll();
    final paths = {for (final m in all) ...m.images};
    expect(paths, isNotEmpty);
    final missing = <String>{};
    for (final path in paths) {
      try {
        await rootBundle.load(path);
      } catch (_) {
        missing.add(path);
      }
    }
    expect(missing, {'assets/images/nwa_5000.png'});
  });

  test('an images entry that is a filename becomes an asset path', () {
    final m = Meteorite.fromJson({
      'monnigNumber': 'M8.29',
      'meteoriteName': 'Toluca',
      'images': ['Toluca.png', 'assets/images/Other.png', '  ', 7],
    });
    expect(m.images, ['assets/images/Toluca.png', 'assets/images/Other.png']);
  });
}

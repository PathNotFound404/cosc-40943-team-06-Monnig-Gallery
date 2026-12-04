import 'package:flutter_test/flutter_test.dart';
import 'package:monnig_gallery/preferences/preferences.dart';
import 'package:monnig_gallery/preferences/shared_preferences_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Device storage held in memory, whose writes can be made to fail.
// ignore: must_be_immutable
class _FakeStorage extends Fake implements SharedPreferencesAsync {
  String? record;
  bool failWrites = false;
  int writes = 0;

  @override
  Future<String?> getString(String key) async => record;

  @override
  Future<void> setString(String key, String value) async {
    if (failWrites) throw Exception('storage full');
    writes++;
    record = value;
  }
}

const _chosen = VisitorPreferences(
  language: AppLanguage.spanish,
  textSize: TextSize.extraLarge,
  colorMode: ColorMode.dark,
  voiceSpeed: 1.5,
  captionsOn: true,
  setupSurveyCompleted: true,
);

void main() {
  late _FakeStorage storage;
  Future<Preferences> launch() async {
    final preferences = Preferences(SharedPreferencesStore(storage));
    await preferences.load();
    return preferences;
  }

  setUp(() => storage = _FakeStorage());

  test('saved preferences are restored on the next launch', () async {
    expect(await (await launch()).update(_chosen), isTrue);

    expect((await launch()).current, _chosen);
  });

  test('2a: a bad field takes its default and nothing is written', () async {
    storage.record =
        '{"language":"spanish","textSize":"huge","colorMode":7,'
        '"setupSurveyCompleted":true}';

    expect(
      (await launch()).current,
      const VisitorPreferences(
        language: AppLanguage.spanish,
        setupSurveyCompleted: true,
      ),
    );
    expect(storage.writes, 0);
  });

  test('UC-TTS-voice-speed validation: a stored speed that is not one of '
      'the four loads as 1.0', () async {
    storage.record = '{"voiceSpeed":1.1,"setupSurveyCompleted":true}';

    expect((await launch()).current.voiceSpeed, 1.0);
  });

  test('2a: an unreadable record gives the defaults', () async {
    storage.record = 'not json';

    expect((await launch()).current, const VisitorPreferences());
    expect(storage.writes, 0);
  });

  test('7a: a failed save applies the values, notifies, reports it, '
      'and leaves the old record', () async {
    final preferences = await launch();
    await preferences.update(const VisitorPreferences());
    final oldRecord = storage.record;
    var notified = 0;
    preferences.addListener(() => notified++);
    storage.failWrites = true;

    expect(await preferences.update(_chosen), isFalse);

    expect(preferences.current, _chosen);
    expect(notified, 1);
    expect(storage.record, oldRecord);
  });
}

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lexiflow/models.dart';
import 'package:lexiflow/sample_sets.dart';
import 'package:lexiflow/storage.dart';
import 'package:lexiflow/study_set_store.dart';

void main() {
  late Directory directory;
  late File dataFile;

  setUp(() {
    directory = Directory.systemTemp.createTempSync('lexiflow_test');
    dataFile = File('${directory.path}/${SetStorage.fileName}');
  });
  tearDown(() => directory.deleteSync(recursive: true));

  /// Each call behaves like a fresh app launch on the same device.
  StudySetStore launch() => StudySetStore(SetStorage(directory));
  String json(List<StudySet> sets) => SetStorage.encode(sets);
  final mySet = StudySet(
    title: 'My Set',
    cards: [Word(word: 'keep', meaning: 'saklamak', masteryLevel: 3)],
  );

  test('first launch shows the samples with no progress', () {
    final store = launch();
    expect(store.sets, hasLength(4));
    expect(store.allWords, hasLength(23));
    expect(store.allWords.every((w) => w.masteryLevel == 0 && w.wrongCount == 0 && !w.isKnown), isTrue);
    expect(store.reviewWords, isEmpty);
    expect(json(launch().sets), json(store.sets), reason: 'samples must keep their ids');
  });

  test('a user set survives a relaunch', () {
    launch().saveSet(mySet);
    expect(json([launch().sets.last]), json([mySet]));
  });

  test('progress on a sample set is not reset', () {
    final store = launch();
    final word = store.allWords.first.copyWith(masteryLevel: 4, wrongCount: 2, isKnown: true);
    store
      ..updateWord(word)
      ..addSamples();
    expect(store.sets, hasLength(4));
    expect(launch().allWords.first.toJson(), word.toJson());
  });

  test('ready-made words are copied without progress, and owned words keep theirs', () {
    final store = launch()..saveSet(mySet);
    final ready = [Word(word: 'keep', meaning: 'a'), Word(word: 'gain', meaning: 'b', masteryLevel: 2)];
    expect(store.addWords(ready, title: 'Ready'), 1);
    expect(store.addWords(ready, title: 'Ready'), 0);
    expect(store.addWords([Word(word: 'lose', meaning: 'c')], title: 'Ready'), 1);
    final added = launch().sets.singleWhere((s) => s.title == 'Ready').cards;
    expect(added.map((w) => w.word), ['gain', 'lose']);
    expect(added.first.masteryLevel, 0);
    expect(added.first.id, isNot(ready.last.id));
    expect(json([store.setById(mySet.id)!]), json([mySet]));
  });

  group('files of the first iOS version', () {
    test('every field is read, including the date', () {
      dataFile.writeAsStringSync('''
[{"id":"6F9619FF-8B86-D011-B42D-00C04FC964FF","title":"Swift","cards":[{
"id":"7F9619FF-8B86-D011-B42D-00C04FC964FF","word":"Rule out","meaning":"dışlamak",
"exampleSentence":"We cannot rule it out. (Dışlayamayız.)","isKnown":true,"partOfSpeech":"phrasalVerb",
"synonyms":["exclude"],"collocation":"rule out the possibility","masteryLevel":3,
"nextReviewDate":820454400.25,"wrongCount":2}]}]''');
      final word = launch().allWords.single;
      expect(word.partOfSpeech, WordCategory.phrasalVerb);
      expect(word.masteryLevel, 3);
      expect(word.wrongCount, 2);
      expect(word.synonyms, ['exclude']);
      expect(word.nextReviewDate.toUtc(), DateTime.utc(2027, 1, 1, 0, 0, 0, 250));
      expect(word.toJson()['nextReviewDate'], 820454400.25);
      expect(word.toJson()['id'], '7F9619FF-8B86-D011-B42D-00C04FC964FF');
    });

    test('old files without the newer fields still load', () {
      dataFile.writeAsStringSync(
        '[{"id":"A","title":"Old","cards":[{"id":"B","word":"old","meaning":"eski","exampleSentence":"","isKnown":true}]}]',
      );
      expect(launch().allWords.single.masteryLevel, 1);
    });
  });

  group('an unreadable file', () {
    test('is not replaced by samples or written over', () {
      dataFile.writeAsStringSync('[{"title": "My Set", "cards": [');
      final store = launch();
      expect(store.isUnreadable, isTrue);
      expect(store.sets, isEmpty);
      store
        ..saveSet(mySet)
        ..addSamples();
      expect(dataFile.readAsStringSync(), '[{"title": "My Set", "cards": [');
    });

    test('loads once it is readable again', () {
      dataFile.writeAsStringSync('damaged');
      final store = launch()..retryLoading();
      expect(store.isUnreadable, isTrue);
      dataFile.writeAsStringSync(json([mySet]));
      store.retryLoading();
      expect(store.isUnreadable, isFalse);
      expect(json(store.sets), json([mySet]));
    });

    test('is kept as a backup when starting fresh', () {
      dataFile.writeAsStringSync('damaged');
      final store = launch();
      expect(store.startFreshKeepingBackup(), isTrue);
      expect(store.sets, hasLength(4));
      final backup = directory.listSync().whereType<File>().singleWhere(
        (f) => f.path.contains('unreadable-'),
      );
      expect(backup.readAsStringSync(), 'damaged');
      expect(json(launch().sets), json(store.sets));
    });

    test('starting fresh does nothing when the data is readable', () {
      final store = launch();
      expect(store.startFreshKeepingBackup(), isFalse);
      expect(directory.listSync(), hasLength(1));
    });
  });

  test('a failed save is reported', () {
    final store = launch();
    directory.deleteSync(recursive: true);
    File(directory.path).writeAsStringSync('');
    store.saveSet(mySet);
    expect(store.saveFailed, isTrue);
    File(directory.path).deleteSync();
    directory.createSync();
    store.refresh();
    store.saveSet(mySet);
    expect(store.saveFailed, isFalse);
  });

  test('deleting every set stays empty after a relaunch', () {
    final store = launch();
    for (final set in store.sets) {
      store.deleteSet(set.id);
    }
    expect(launch().sets, isEmpty);
  });

  test('a backup is merged and a damaged one changes nothing', () {
    final store = launch();
    final changed = store.sets.first.copyWith(title: 'Renamed');
    store.importJson(json([changed, mySet]));
    expect(store.sets, hasLength(5));
    expect(store.sets.first.title, 'Renamed');
    final before = json(store.sets);
    expect(() => store.importJson('{"not": "a backup"}'), throwsA(anything));
    expect(json(store.sets), before);
  });

  test("today's review has only words that are studied and due", () {
    final past = DateTime.now().subtract(const Duration(hours: 1));
    final future = DateTime.now().add(const Duration(days: 1));
    final store = launch()
      ..saveSet(
        StudySet(
          title: 'My Set',
          cards: [
            Word(word: 'never studied', meaning: 'a', nextReviewDate: past),
            Word(word: 'known and due', meaning: 'b', isKnown: true, masteryLevel: 1, nextReviewDate: past),
            Word(word: 'missed and due', meaning: 'c', nextReviewDate: past, wrongCount: 1),
            Word(
              word: 'known, not due',
              meaning: 'd',
              isKnown: true,
              masteryLevel: 1,
              nextReviewDate: future,
            ),
          ],
        ),
      );
    expect(store.reviewWords.map((w) => w.word), unorderedEquals(['known and due', 'missed and due']));
  });

  test('samples match the first iOS version', () {
    expect(makeSampleSets().map((s) => s.cards.length), [7, 6, 5, 5]);
  });
}

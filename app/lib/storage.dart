import 'dart:convert';
import 'dart:io';

import 'models.dart';

sealed class LoadResult {}

class Loaded extends LoadResult {
  Loaded(this.sets);
  final List<StudySet> sets;
}

/// There is no file yet.
class Missing extends LoadResult {}

/// The file is there but could not be read. It must never be written over.
class Unreadable extends LoadResult {}

/// Reads and writes the sets as one JSON file.
class SetStorage {
  SetStorage(this.directory);

  static const fileName = 'lexiflow_data.json';

  final Directory directory;
  File get _file => File('${directory.path}/$fileName');

  LoadResult load() {
    try {
      if (!_file.existsSync()) return Missing();
      return Loaded(decode(_file.readAsStringSync()));
    } catch (_) {
      return Unreadable();
    }
  }

  /// Writes a temporary file first, so a crash cannot leave half a file behind.
  void save(List<StudySet> sets) {
    directory.createSync(recursive: true);
    File('${_file.path}.tmp')
      ..writeAsStringSync(encode(sets), flush: true)
      ..renameSync(_file.path);
  }

  /// Renames the file, so a new one can be started without losing the old content.
  void setAside() {
    final seconds = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    _file.renameSync('${directory.path}/unreadable-$seconds-$fileName');
  }

  static String encode(List<StudySet> sets) => jsonEncode([for (final set in sets) set.toJson()]);

  static List<StudySet> decode(String text) => [
    for (final set in jsonDecode(text) as List) StudySet.fromJson(set as Map<String, dynamic>),
  ];
}

import 'package:flutter/widgets.dart';

import 'open_test.dart';
import 'settings.dart';
import 'speech.dart';
import 'stats.dart';
import 'study_set_store.dart';
import 'test_sentence.dart';
import 'yds_catalog.dart';

/// Gives every screen the shared objects and rebuilds it when one of them changes.
class AppScope extends InheritedNotifier<Listenable> {
  AppScope({
    super.key,
    required this.store,
    required this.stats,
    required this.settings,
    required this.openTest,
    required this.speech,
    required this.catalog,
    required this.testSentences,
    required super.child,
  }) : super(notifier: Listenable.merge([store, stats, settings, openTest]));

  final StudySetStore store;
  final StudyStats stats;
  final AppSettings settings;
  final OpenTest openTest;
  final Speech speech;
  final List<YdsSet> catalog;
  final TestSentences testSentences;

  static AppScope of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AppScope>()!;

  /// For callbacks, where the widget must not start listening.
  static AppScope read(BuildContext context) => context.getInheritedWidgetOfExactType<AppScope>()!;
}

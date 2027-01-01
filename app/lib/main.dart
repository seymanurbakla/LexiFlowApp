import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_scope.dart';
import 'open_test.dart';
import 'screens/progress_screen.dart';
import 'screens/recovery_screen.dart';
import 'screens/sets_screen.dart';
import 'screens/test_setup_screen.dart';
import 'screens/yds_words_screen.dart';
import 'settings.dart';
import 'speech.dart';
import 'stats.dart';
import 'storage.dart';
import 'study_set_store.dart';
import 'theme.dart';
import 'yds_catalog.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // No prefix and the same folder as the first iOS version, so an update keeps the user's data.
  SharedPreferences.setPrefix('', allowList: {...StudyStats.keys, ...AppSettings.keys, ...OpenTest.keys});
  final prefs = await SharedPreferences.getInstance();
  final support = await getApplicationSupportDirectory();
  final settings = AppSettings(prefs);
  final ydsWords = await rootBundle.loadString('assets/yds_words.json');
  runApp(
    AppScope(
      store: StudySetStore(SetStorage(Directory('${support.path}/AppStorage'))),
      stats: StudyStats(prefs),
      settings: settings,
      openTest: OpenTest(prefs),
      speech: Speech(settings),
      catalog: parseYdsCatalog(ydsWords),
      testSentences: parseTestSentences(ydsWords),
      child: const LexiFlowApp(),
    ),
  );
}

class LexiFlowApp extends StatefulWidget {
  const LexiFlowApp({super.key});

  @override
  State<LexiFlowApp> createState() => _LexiFlowAppState();
}

class _LexiFlowAppState extends State<LexiFlowApp> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () => AppScope.read(context).store
        // The file cannot be read while an iPhone is locked, so try again once the app is active.
        ..retryLoading()
        ..refresh(),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    return MaterialApp(
      title: 'LexiFlow',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      locale: Locale(scope.settings.language.code),
      supportedLocales: [for (final l in AppLanguage.values) Locale(l.code)],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: scope.store.isUnreadable ? const RecoveryScreen() : const HomeTabs(),
    );
  }
}

class HomeTabs extends StatefulWidget {
  const HomeTabs({super.key});

  @override
  State<HomeTabs> createState() => _HomeTabsState();
}

class _HomeTabsState extends State<HomeTabs> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    AppScope.of(context);
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          SetsScreen(onBrowse: () => setState(() => _index = 1)),
          const YdsWordsScreen(),
          const TestSetupScreen(isTab: true),
          const ProgressScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (index) => setState(() => _index = index),
        destinations: [
          NavigationDestination(icon: const Icon(Icons.style_rounded), label: L('Setlerim', 'My Sets')),
          NavigationDestination(
            icon: const Icon(Icons.menu_book_rounded),
            label: L('YDS Kelimeleri', 'YDS Words'),
          ),
          NavigationDestination(icon: const Icon(Icons.check_circle_rounded), label: L('Test', 'Test')),
          NavigationDestination(icon: const Icon(Icons.bar_chart_rounded), label: L('İlerleme', 'Progress')),
        ],
      ),
    );
  }
}

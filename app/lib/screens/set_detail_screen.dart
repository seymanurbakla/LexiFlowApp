import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../models.dart';
import '../settings.dart';
import '../srs_engine.dart';
import '../theme.dart';
import '../widgets.dart';
import 'edit_set_screen.dart';
import 'flashcard_screen.dart';
import 'test_setup_screen.dart';

class SetDetailScreen extends StatelessWidget {
  const SetDetailScreen({super.key, required this.setId});

  final String setId;

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final set = scope.store.setById(setId);
    if (set == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(L('Çalışma seti bulunamadı.', 'Study set not found.'))),
      );
    }
    // Due reviews and the new words the daily limit leaves room for.
    List<Word> todaysWords() =>
        SrsEngine.studyWords(set.cards, newLimit: scope.stats.newWordsLeft(scope.settings.dailyNewWords));
    final todayCount = todaysWords().length;
    final p = Palette.of(context);
    const bold = TextStyle(fontWeight: FontWeight.w600);
    final chevron = Icon(Icons.chevron_right_rounded, color: p.secondaryText);
    return Scaffold(
      appBar: AppBar(
        actions: [
          TextButton(
            onPressed: () => open(context, EditSetScreen(set: set)),
            child: Text(L('Düzenle', 'Edit')),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: PageList(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 16),
            child: Semantics(
              header: true,
              child: Text(set.title, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700)),
            ),
          ),
          Section(
            children: [
              ListTile(
                leading: Icon(Icons.today_outlined, color: p.onPrimarySoft),
                title: Text(
                  L('Bugünün kelimeleri ($todayCount)', "Today's words ($todayCount)"),
                  style: bold,
                ),
                trailing: chevron,
                onTap: () => open(context, FlashcardScreen(words: todaysWords(), setId: set.id)),
              ),
              ListTile(
                enabled: set.cards.isNotEmpty,
                leading: Icon(Icons.style_outlined, color: set.cards.isEmpty ? null : p.onPrimarySoft),
                title: Text(
                  L('Bütün set (${set.cards.length})', 'Whole set (${set.cards.length})'),
                  style: bold,
                ),
                trailing: chevron,
                onTap: () => open(
                  context,
                  FlashcardScreen(
                    words: set.cards,
                    doneText: L('Bütün seti çalıştın!', 'You studied the whole set!'),
                  ),
                ),
              ),
              ListTile(
                leading: Icon(Icons.check_circle_outline_rounded, color: p.onPrimarySoft),
                title: Text(L('Test', 'Test'), style: bold),
                trailing: chevron,
                onTap: () => open(context, TestSetupScreen(initialSetIds: {set.id})),
              ),
            ],
          ),
          if (set.cards.isNotEmpty)
            Section(
              title: L('Kelimeler (${set.cards.length})', 'Words (${set.cards.length})'),
              children: [for (final word in set.cards) _WordRow(word)],
            ),
        ],
      ),
    );
  }
}

class _WordRow extends StatelessWidget {
  const _WordRow(this.word);

  final Word word;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 4,
      children: [
        Text(word.word, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
        Text(word.meaning, style: const TextStyle(fontSize: 15)),
        if (word.exampleSentence.isNotEmpty)
          Text(
            word.exampleSentence,
            style: TextStyle(fontSize: 15, color: Palette.of(context).secondaryText),
          ),
      ],
    ),
  );
}

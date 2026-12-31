import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../models.dart';
import '../settings.dart';
import '../theme.dart';
import '../widgets.dart';
import '../yds_catalog.dart';

/// The words of one ready-made set. All of them, or the ticked ones, are copied into the user's sets.
class YdsSetScreen extends StatefulWidget {
  const YdsSetScreen({super.key, required this.set});

  final YdsSet set;

  @override
  State<YdsSetScreen> createState() => _YdsSetScreenState();
}

class _YdsSetScreenState extends State<YdsSetScreen> {
  final _ticked = <Word>{};

  Future<void> _add(List<Word> words) async {
    final store = AppScope.read(context).store;
    final title = widget.set.title;
    var target = (id: null as String?, title: title);
    // The whole set becomes a set of its own. Ticked words may also join an existing one.
    if (_ticked.isNotEmpty && store.sets.isNotEmpty) {
      final chosen = await _chooseTarget(store.sets, title);
      if (chosen == null || !mounted) return;
      target = chosen;
    }
    final added = store.addWords(words, setId: target.id, title: target.title);
    setState(_ticked.clear);
    showNote(
      context,
      L(
        '$added kelime Setlerim\'deki "${target.title}" setine eklendi.',
        '$added words added to "${target.title}" in My Sets.',
      ),
    );
  }

  Future<({String? id, String title})?> _chooseTarget(List<StudySet> sets, String newTitle) =>
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (context) => ListView(
          shrinkWrap: true,
          padding: EdgeInsets.only(top: 8, bottom: 16 + MediaQuery.paddingOf(context).bottom),
          children: [
            ListTile(
              title: Text(
                L('Hangi sete eklensin?', 'Add to which set?'),
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
              ),
            ),
            if (!sets.any((s) => s.title == newTitle))
              ListTile(
                leading: const Icon(Icons.add_rounded),
                title: Text(L('Yeni set: $newTitle', 'New set: $newTitle')),
                onTap: () => Navigator.pop(context, (id: null, title: newTitle)),
              ),
            for (final set in sets)
              ListTile(
                leading: const Icon(Icons.style_outlined),
                title: Text(set.title),
                subtitle: Text(L('${set.cards.length} kelime', '${set.cards.length} words')),
                onTap: () => Navigator.pop(context, (id: set.id, title: set.title)),
              ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context).store;
    final p = Palette.of(context);
    final words = widget.set.words;
    final available = store.missing(words);
    final ticked = available.where(_ticked.contains).toList();
    final count = ticked.isEmpty ? available.length : ticked.length;
    return Scaffold(
      appBar: AppBar(title: Text(widget.set.title), centerTitle: true),
      body: PageList(
        children: [
          Section(
            children: [
              for (final word in words)
                _WordRow(
                  word: word,
                  isOwned: !available.contains(word),
                  isTicked: _ticked.contains(word),
                  onChanged: (value) => setState(() => value ? _ticked.add(word) : _ticked.remove(word)),
                ),
            ],
          ),
        ],
      ),
      bottomNavigationBar: Material(
        color: p.card,
        child: SafeArea(
          minimum: const EdgeInsets.all(16),
          child: FilledButton(
            onPressed: available.isEmpty ? null : () => _add(ticked.isEmpty ? available : ticked),
            child: Text(
              available.isEmpty
                  ? L('Hepsi setlerinde var', 'All in your sets')
                  : ticked.isNotEmpty
                  ? L('Seçilenleri ekle ($count)', 'Add selected ($count)')
                  : available.length == words.length
                  ? L('Tümünü ekle ($count)', 'Add all ($count)')
                  : L('Kalanları ekle ($count)', 'Add the rest ($count)'),
            ),
          ),
        ),
      ),
    );
  }
}

class _WordRow extends StatelessWidget {
  const _WordRow({
    required this.word,
    required this.isOwned,
    required this.isTicked,
    required this.onChanged,
  });

  final Word word;
  final bool isOwned;
  final bool isTicked;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return ListTileTheme.merge(
      horizontalTitleGap: 4,
      child: CheckboxListTile(
        controlAffinity: ListTileControlAffinity.leading,
        contentPadding: const EdgeInsets.fromLTRB(8, 8, 12, 8),
        value: isOwned || isTicked,
        onChanged: isOwned ? null : (value) => onChanged(value!),
        title: Text(word.word, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 4,
          children: [
            Text(word.meaning, style: TextStyle(fontSize: 15, color: p.text)),
            // The translation starts on its own line, so the long list is easier to scan.
            Text(
              word.exampleSentence.replaceFirst(' (', '\n('),
              style: TextStyle(fontSize: 15, color: p.secondaryText),
            ),
            if (isOwned)
              Text(
                L('Setinde var', 'In your sets'),
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: p.onPrimarySoft),
              ),
          ],
        ),
        secondary: SpeakButton(word.word),
      ),
    );
  }
}

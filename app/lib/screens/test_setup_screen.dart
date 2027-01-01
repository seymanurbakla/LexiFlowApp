import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../quiz_generator.dart';
import '../settings.dart';
import '../theme.dart';
import '../widgets.dart';
import 'quiz_screen.dart';

/// The only way into a test: choose the words, choose the question type, start.
class TestSetupScreen extends StatefulWidget {
  const TestSetupScreen({super.key, this.initialSetIds = const {}, this.isTab = false});

  /// Empty means all sets.
  final Set<String> initialSetIds;
  final bool isTab;

  @override
  State<TestSetupScreen> createState() => _TestSetupScreenState();
}

class _TestSetupScreenState extends State<TestSetupScreen> {
  late Set<String> _setIds = {...widget.initialSetIds};
  QuizMode _mode = QuizMode.cloze;

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context).store;
    final p = Palette.of(context);
    final chosen = store.sets.where((s) => _setIds.contains(s.id)).toList();
    final words = [for (final set in chosen.isEmpty ? store.sets : chosen) ...set.cards];
    final title = L('Test', 'Test');
    return Scaffold(
      appBar: widget.isTab ? tabBar(context, title) : AppBar(title: Text(title), centerTitle: true),
      body: PageList(
        children: [
          Section(
            title: L('1. Hangi kelimeler?', '1. Which words?'),
            children: [
              SelectableRow(
                title: L('Tüm setlerim', 'All my sets'),
                isSelected: chosen.isEmpty,
                onTap: () => setState(() => _setIds = {}),
              ),
              ListTile(
                title: Row(
                  spacing: 16,
                  children: [
                    Text(L('Set seç', 'Choose sets')),
                    if (chosen.isNotEmpty)
                      Expanded(
                        child: Text(
                          chosen.length == 1
                              ? chosen.first.title
                              : L('${chosen.length} set', '${chosen.length} sets'),
                          textAlign: TextAlign.end,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: p.onPrimarySoft),
                        ),
                      ),
                  ],
                ),
                trailing: Icon(Icons.chevron_right_rounded, color: p.secondaryText),
                onTap: () => open(
                  context,
                  _SetPicker(initial: _setIds, onChanged: (ids) => setState(() => _setIds = ids)),
                ),
              ),
            ],
          ),
          Section(
            title: L('2. Nasıl sorulsun?', '2. Which question type?'),
            children: [
              for (final mode in QuizMode.values)
                SelectableRow(
                  title: mode.title,
                  isSelected: mode == _mode,
                  onTap: () => setState(() => _mode = mode),
                ),
            ],
          ),
          FilledButton(
            onPressed: words.isEmpty ? null : () => open(context, QuizScreen(words: words, mode: _mode)),
            child: Text(L('Testi Başlat', 'Start Test')),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Text(
              words.isEmpty
                  ? L('Test için önce bir sete kelime ekle.', 'Add words to a set first.')
                  : L('Bir testte en fazla 10 soru sorulur.', 'A test has up to 10 questions.'),
              style: TextStyle(fontSize: 13, color: p.secondaryText),
            ),
          ),
        ],
      ),
    );
  }
}

class _SetPicker extends StatefulWidget {
  const _SetPicker({required this.initial, required this.onChanged});

  final Set<String> initial;
  final ValueChanged<Set<String>> onChanged;

  @override
  State<_SetPicker> createState() => _SetPickerState();
}

class _SetPickerState extends State<_SetPicker> {
  late final _ids = {...widget.initial};

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(L('Set Seç', 'Choose Sets')), centerTitle: true),
    body: PageList(
      children: [
        Section(
          children: [
            for (final set in AppScope.of(context).store.sets)
              SelectableRow(
                title: set.title,
                isSelected: _ids.contains(set.id),
                onTap: () {
                  setState(() => _ids.contains(set.id) ? _ids.remove(set.id) : _ids.add(set.id));
                  widget.onChanged({..._ids});
                },
              ),
          ],
        ),
      ],
    ),
  );
}

import 'package:material_ui/material_ui.dart';

import '../ai_service.dart';
import '../app_scope.dart';
import '../models.dart';
import '../settings.dart';
import '../theme.dart';
import '../widgets.dart';
import '../yds_catalog.dart';

/// Creates a new set or edits an existing one. Nothing changes until "Save".
class EditSetScreen extends StatefulWidget {
  const EditSetScreen({super.key, required this.set});

  final StudySet set;

  @override
  State<EditSetScreen> createState() => _EditSetScreenState();
}

class _EditSetScreenState extends State<EditSetScreen> {
  late final _title = TextEditingController(text: widget.set.title);
  late final List<_WordDraft> _drafts = [for (final word in widget.set.cards) _WordDraft(word)];
  final List<_WordDraft> _removed = [];
  bool _isChanged = false;

  bool get _canSave => _title.text.trim().isNotEmpty && _drafts.isNotEmpty;

  @override
  void dispose() {
    _title.dispose();
    for (final draft in [..._drafts, ..._removed]) {
      draft.dispose();
    }
    super.dispose();
  }

  void _changed() => setState(() => _isChanged = true);

  void _save() {
    AppScope.read(context).store.saveSet(
      widget.set.copyWith(title: _title.text.trim(), cards: [for (final draft in _drafts) draft.toWord()]),
    );
    Navigator.pop(context);
  }

  Future<void> _confirmLeaving() async {
    final navigator = Navigator.of(context);
    final leave = await confirm(
      context,
      title: L('Değişiklikler silinsin mi?', 'Discard changes?'),
      message: L('Yaptığın değişiklikler kaydedilmedi.', 'Your changes have not been saved.'),
      action: L('Kaydetmeden Çık', 'Discard'),
    );
    if (leave) navigator.pop();
  }

  Future<void> _writeSentence(_WordDraft draft) async {
    setState(() => draft.isWriting = true);
    try {
      final sentence = await AiService.exampleSentence(draft.word.text.trim());
      if (!mounted) return;
      draft.example.text = sentence;
      _isChanged = true;
    } catch (_) {
      if (mounted) showNote(context, L('Cümle oluşturulamadı.', 'The sentence could not be created.'));
    }
    if (mounted) setState(() => draft.isWriting = false);
  }

  @override
  Widget build(BuildContext context) {
    AppScope.of(context);
    final isNew = widget.set.title.isEmpty;
    return PopScope(
      canPop: !_isChanged,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmLeaving();
      },
      child: Scaffold(
        appBar: AppBar(
          centerTitle: true,
          title: Text(isNew ? L('Yeni Set', 'New Set') : L('Seti Düzenle', 'Edit Set')),
          actions: [
            TextButton(onPressed: _canSave ? _saveAndClose : null, child: Text(L('Kaydet', 'Save'))),
            const SizedBox(width: 8),
          ],
        ),
        body: PageList(
          children: [
            Section(
              title: L('Başlık', 'Title'),
              children: [
                TextField(
                  controller: _title,
                  onChanged: (_) => _changed(),
                  decoration: InputDecoration(
                    hintText: L('Set Başlığı', 'Title'),
                    fillColor: Palette.of(context).card,
                    contentPadding: const EdgeInsets.all(16),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Text(
                L('Kelimeler (${_drafts.length})', 'Words (${_drafts.length})'),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Palette.of(context).secondaryText,
                ),
              ),
            ),
            for (final (index, draft) in _drafts.indexed) _wordCard(index, draft),
            FilledButton.icon(
              onPressed: () {
                _drafts.add(_WordDraft(Word(word: '', meaning: '')));
                _changed();
              },
              icon: const Icon(Icons.add_rounded),
              label: Text(L('Kelime Ekle', 'Add Word')),
            ),
          ],
        ),
      ),
    );
  }

  void _saveAndClose() {
    // Lets the screen close without asking about unsaved changes.
    setState(() => _isChanged = false);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _save();
    });
  }

  Widget _wordCard(int index, _WordDraft draft) {
    final p = Palette.of(context);
    final ready = findYdsWord(AppScope.of(context).catalog, draft.word.text);
    return Section(
      key: ObjectKey(draft),
      padded: true,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 14,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    L('${index + 1}. KELİME', 'WORD ${index + 1}'),
                    style: TextStyle(fontWeight: FontWeight.w700, color: p.onPrimarySoft),
                  ),
                ),
                // Shrinks on narrow screens with large text instead of overflowing.
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<WordCategory>(
                        value: draft.category,
                        style: TextStyle(fontSize: 15, color: p.onPrimarySoft),
                        items: [
                          for (final c in WordCategory.values)
                            DropdownMenuItem(value: c, child: Text(c.displayName)),
                        ],
                        onChanged: (value) {
                          draft.category = value!;
                          draft.isCategoryChosen = true;
                          _changed();
                        },
                      ),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: L('Kelimeyi sil', 'Delete word'),
                  icon: Icon(Icons.delete_outline_rounded, color: p.secondaryText),
                  onPressed: () {
                    _drafts.remove(draft);
                    _removed.add(draft);
                    _changed();
                  },
                ),
              ],
            ),
            _field(draft.word, L('Kelime', 'Word'), L('örn. mitigate', 'e.g. mitigate')),
            if (ready != null && draft.canFillFrom(ready))
              FilledButton.tonalIcon(
                style: FilledButton.styleFrom(
                  backgroundColor: p.primarySoft,
                  foregroundColor: p.onPrimarySoft,
                ),
                onPressed: () {
                  draft.fillFrom(ready);
                  _changed();
                },
                icon: const Icon(Icons.playlist_add_check_rounded),
                label: Text(
                  L('Hazır listede var: Bilgileri doldur', 'In the ready list: Fill in the details'),
                ),
              ),
            _field(draft.meaning, L('Anlam', 'Meaning'), L('Türkçe anlamı', 'Turkish meaning')),
            _field(
              draft.synonyms,
              L('Eş anlamlılar (virgülle ayır)', 'Synonyms (comma separated)'),
              'alleviate, ease',
            ),
            _field(
              draft.collocation,
              L('Kalıp / kullanım (isteğe bağlı)', 'Collocation (optional)'),
              'mitigate the effects',
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              spacing: 8,
              children: [
                Expanded(
                  child: _field(
                    draft.example,
                    L('Örnek cümle', 'Example sentence'),
                    L('İsteğe bağlı', 'Optional'),
                    maxLines: 6,
                  ),
                ),
                if (AiService.isAvailable && draft.word.text.trim().isNotEmpty)
                  IconButton(
                    tooltip: L('Yapay zekâ ile cümle yaz', 'Write a sentence with AI'),
                    style: IconButton.styleFrom(backgroundColor: p.highlight, foregroundColor: p.onHighlight),
                    onPressed: draft.isWriting ? null : () => _writeSentence(draft),
                    icon: draft.isWriting
                        ? const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.auto_awesome_rounded),
                  ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  Widget _field(TextEditingController controller, String label, String hint, {int maxLines = 1}) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 6,
    children: [
      Text(
        label,
        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Palette.of(context).secondaryText),
      ),
      TextField(
        controller: controller,
        minLines: 1,
        maxLines: maxLines,
        onChanged: (_) => _changed(),
        decoration: InputDecoration(hintText: hint),
      ),
    ],
  );
}

class _WordDraft {
  _WordDraft(this._original)
    : word = TextEditingController(text: _original.word),
      meaning = TextEditingController(text: _original.meaning),
      synonyms = TextEditingController(text: _original.synonyms.join(', ')),
      collocation = TextEditingController(text: _original.collocation),
      example = TextEditingController(text: _original.exampleSentence),
      category = _original.partOfSpeech,
      // A new word starts as a noun without anyone having said so.
      isCategoryChosen = _original.word.isNotEmpty;

  final Word _original;
  final TextEditingController word, meaning, synonyms, collocation, example;
  WordCategory category;
  bool isCategoryChosen;
  bool isWriting = false;

  /// The empty fields and what the ready-made word has for them.
  Map<TextEditingController, String> _missing(Word ready) => {
    for (final (field, text) in [
      (meaning, ready.meaning),
      (synonyms, ready.synonyms.join(', ')),
      (collocation, ready.collocation ?? ''),
      (example, ready.exampleSentence),
    ])
      if (field.text.trim().isEmpty && text.isNotEmpty) field: text,
  };

  /// The ready-made details only fit a word of the same type.
  bool canFillFrom(Word ready) =>
      (!isCategoryChosen || category == ready.partOfSpeech) && _missing(ready).isNotEmpty;

  /// Never replaces what the user wrote.
  void fillFrom(Word ready) {
    for (final MapEntry(key: field, value: text) in _missing(ready).entries) {
      field.text = text;
    }
    category = ready.partOfSpeech;
    isCategoryChosen = true;
  }

  /// Keeps the word's id and progress.
  Word toWord() => _original.copyWith(
    word: word.text.trim(),
    meaning: meaning.text.trim(),
    exampleSentence: example.text.trim(),
    partOfSpeech: category,
    synonyms: [
      for (final s in synonyms.text.split(','))
        if (s.trim().isNotEmpty) s.trim(),
    ],
    collocation: () => collocation.text.trim().isEmpty ? null : collocation.text.trim(),
  );

  void dispose() {
    for (final c in [word, meaning, synonyms, collocation, example]) {
      c.dispose();
    }
  }
}

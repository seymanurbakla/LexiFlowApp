import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'app_scope.dart';
import 'models.dart';
import 'quiz_generator.dart';
import 'settings.dart';
import 'test_sentence.dart';
import 'theme.dart';
import 'widgets.dart';
import 'yds_catalog.dart';

/// English text whose known words can be tapped to see what they mean. Other words stay plain.
class GlossedText extends StatelessWidget {
  const GlossedText(this.text, {super.key, this.sentence, this.answer, this.range, required this.style});

  /// The whole sentence. The word of the question may be a blank.
  final String text;

  /// The word of the question once it is filled in. It cannot be tapped.
  final String? answer;

  /// The part of [text] to show.
  final (int start, int end)? range;

  /// Gives the meanings, and becomes the example of a word that is added to a set.
  final TestSentence? sentence;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final (first, last) = range ?? (0, text.length);
    final found = WordGloss.locate(
      answer == null ? text : QuizGenerator.coverWord(answer!, text),
      sentence?.glosses ?? const [],
    );
    // A sentence with buttons is read out as a whole first, so its plain parts are not read again.
    final plainLabel = found.isEmpty ? null : '';
    final blankLabel = L('boşluk', 'blank');
    final spans = <InlineSpan>[];
    void addPlain(int start, int end) {
      for (final (index, part) in text.substring(start, end).split(QuizGenerator.blank).indexed) {
        if (index > 0) {
          spans.add(
            TextSpan(
              text: QuizGenerator.blank,
              semanticsLabel: plainLabel ?? blankLabel,
              style: TextStyle(color: p.onPrimarySoft, fontWeight: FontWeight.w800),
            ),
          );
        }
        if (part.isNotEmpty) spans.add(TextSpan(text: part, semanticsLabel: plainLabel));
      }
    }

    var from = first;
    for (final (glossStart, glossEnd, gloss) in found) {
      // A phrase may go on in the next part of the sentence.
      final (start, end) = (max(glossStart, first), min(glossEnd, last));
      if (start >= end) continue;
      addPlain(from, start);
      // One box per word, so a phrase can still break over two lines. It is read out once.
      final words = text.substring(start, end).trim().split(' ');
      for (final (index, word) in words.indexed) {
        if (index > 0) spans.add(const TextSpan(text: ' ', semanticsLabel: ''));
        final isLast = index == words.length - 1;
        // Punctuation and the 's of "horse's" stay in the box, or they could move to the next line on their own.
        final mark = isLast ? RegExp(r"(?:['’]s\b)?[^\sA-Za-z0-9_]*").matchAsPrefix(text, end)![0]! : '';
        spans.add(_word(context, gloss, word, mark, isRead: index == 0));
        from = end + mark.length;
      }
    }
    addPlain(from, max(from, last));
    final sentenceText = Text.rich(TextSpan(children: spans), style: style);
    if (found.isEmpty) return sentenceText;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: text.substring(first, last).replaceAll(QuizGenerator.blank, blankLabel),
      child: sentenceText,
    );
  }

  WidgetSpan _word(BuildContext context, WordGloss gloss, String word, String mark, {required bool isRead}) {
    void show() => _showGloss(context, gloss, sentence!);
    final tappable = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: show,
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: word,
              style: TextStyle(
                decoration: TextDecoration.underline,
                decorationStyle: TextDecorationStyle.dotted,
                decorationColor: Palette.of(context).secondaryText.withValues(alpha: 0.5),
              ),
            ),
            if (mark.isNotEmpty) TextSpan(text: mark),
          ],
        ),
        style: style,
        // The box is scaled together with the text around it.
        textScaler: TextScaler.noScaling,
      ),
    );
    return WidgetSpan(
      alignment: PlaceholderAlignment.baseline,
      baseline: TextBaseline.alphabetic,
      child: isRead
          ? Semantics(button: true, label: gloss.text, onTap: show, excludeSemantics: true, child: tappable)
          : ExcludeSemantics(child: tappable),
    );
  }
}

/// A sentence with its translation: part by part if the parts are known, then as a whole.
class TranslatedSentence extends StatelessWidget {
  const TranslatedSentence(this.text, {super.key, this.chunks = const [], this.sentence, this.answer});

  /// English, then the Turkish translation in parentheses if there is one.
  final String text;
  final List<SentenceChunk> chunks;

  /// Makes the English words tappable, except [answer].
  final TestSentence? sentence;
  final String? answer;

  @override
  Widget build(BuildContext context) {
    final secondary = TextStyle(fontSize: 16, color: Palette.of(context).secondaryText);
    final split = RegExp(r'^(.+?) \((.+)\)$', dotAll: true).firstMatch(text.trim());
    final english = split?[1]!.trim() ?? text.trim();
    final turkish = split?[2];
    Widget part((int, int) range) => GlossedText(
      english,
      sentence: sentence,
      answer: answer,
      range: range,
      style: TextStyle(fontSize: 17, height: sentence == null ? 1.35 : 1.6),
    );

    // Read out after its own English part.
    Widget translation(String text) => Semantics(container: true, child: Text(text, style: secondary));

    final parts = <Widget>[];
    var from = 0;
    for (final (index, chunk) in chunks.indexed) {
      if (index > 0) parts.add(const SizedBox(height: 12));
      parts.add(part((from, from + chunk.english.length)));
      parts.add(translation(chunk.turkish));
      from += chunk.english.length + 1;
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (parts.isEmpty) part((0, english.length)) else ...[...parts, const Divider(height: 24)],
        if (turkish != null) translation(turkish),
      ],
    );
  }
}

void _showGloss(BuildContext context, WordGloss gloss, TestSentence sentence) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (_) => _GlossPanel(gloss: gloss, sentence: sentence),
);

class _GlossPanel extends StatelessWidget {
  const _GlossPanel({required this.gloss, required this.sentence});

  final WordGloss gloss;
  final TestSentence sentence;

  Future<void> _add(BuildContext context, Word word) async {
    final store = AppScope.read(context).store;
    final target = await chooseSet(context, newTitle: L('Testten eklediklerim', 'Added from tests'));
    if (target != null) store.addWords([word], setId: target.id, title: target.title);
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final p = Palette.of(context);
    // A ready-made word brings its own sentence and synonyms, if it is used in the same role here.
    final ready = findYdsWord(scope.catalog, gloss.word);
    final word = ready != null && ready.partOfSpeech == gloss.partOfSpeech
        ? ready
        : Word(
            word: gloss.word,
            meaning: gloss.meaning,
            partOfSpeech: gloss.partOfSpeech,
            exampleSentence: sentence.text,
          );
    final isOwned = scope.store.missing([word]).isEmpty;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.paddingOf(context).bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(gloss.word, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
              ),
              SpeakButton(gloss.word),
            ],
          ),
          Text(gloss.typeName, style: TextStyle(fontSize: 15, color: p.secondaryText)),
          const SizedBox(height: 8),
          Text(gloss.meaning, style: const TextStyle(fontSize: 18)),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: isOwned ? null : () => _add(context, word),
            child: Text(isOwned ? L('Setinde var', 'In your sets') : L('Sete ekle', 'Add to a set')),
          ),
        ],
      ),
    );
  }
}

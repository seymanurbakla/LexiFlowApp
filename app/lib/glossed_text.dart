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
  const GlossedText(this.text, {super.key, this.sentence, required this.style});

  /// The sentence or a part of it. The word of the question may be a blank.
  final String text;

  /// Gives the meanings, and becomes the example of a word that is added to a set.
  final TestSentence? sentence;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final found = WordGloss.locate(text, sentence?.glosses ?? const []);
    final spans = <InlineSpan>[];
    void addPlain(int start, int end) {
      for (final (index, part) in text.substring(start, end).split(QuizGenerator.blank).indexed) {
        if (index > 0) {
          spans.add(
            TextSpan(
              text: QuizGenerator.blank,
              semanticsLabel: L('boşluk', 'blank'),
              style: TextStyle(color: p.onPrimarySoft, fontWeight: FontWeight.w800),
            ),
          );
        }
        if (part.isNotEmpty) spans.add(TextSpan(text: part));
      }
    }

    var from = 0;
    for (final (start, end, gloss) in found) {
      addPlain(from, start);
      // One box per word, so a phrase can still break over two lines. It is read out once.
      for (final (index, word) in text.substring(start, end).split(' ').indexed) {
        if (index > 0) spans.add(const TextSpan(text: ' '));
        final isLast = index == gloss.text.split(' ').length - 1;
        // Punctuation stays in the box, or it could move to the next line on its own.
        final mark = isLast ? RegExp(r'[^\sA-Za-z0-9_]*').matchAsPrefix(text, end)![0]! : '';
        spans.add(_word(context, gloss, word, mark, isRead: index == 0));
        from = end + mark.length;
      }
    }
    addPlain(from, text.length);
    return Text.rich(TextSpan(children: spans), style: style);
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

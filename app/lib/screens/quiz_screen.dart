import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../app_scope.dart';
import '../quiz_generator.dart';
import '../quiz_session.dart';
import '../settings.dart';
import '../speech.dart';
import '../theme.dart';
import '../widgets.dart';

class QuizScreen extends StatefulWidget {
  const QuizScreen({super.key, required this.session});

  /// A new test, or a saved one to continue.
  final QuizSession session;

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  late final _session = widget.session;
  final _scroll = ScrollController();
  late final Speech _speech;

  @override
  void initState() {
    super.initState();
    _speech = AppScope.read(context).speech;
  }

  @override
  void dispose() {
    _speech.stop();
    _scroll.dispose();
    super.dispose();
  }

  void _answer(String option) {
    final scope = AppScope.read(context);
    final updated = _session.answer(option);
    if (updated == null) return;
    _session.isCorrect ? HapticFeedback.lightImpact() : HapticFeedback.heavyImpact();
    if (_session.isCorrect) scope.stats.logCorrectAnswer();
    if (!_session.isRetry) scope.stats.logTestAnswer(updated.partOfSpeech, isCorrect: _session.isCorrect);
    scope.store.updateWord(updated);
    scope.openTest.save(_session);
    setState(() {});
    // Brings the explanation into view on small screens.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _move(VoidCallback change) {
    _speech.stop();
    setState(change);
    if (_session.isFinished) AppScope.read(context).openTest.clear();
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(L('Test', 'Test')), centerTitle: true),
      body: _session.isFinished
          ? _Summary(
              session: _session,
              onRetryWrong: () => _move(_session.retryWrong),
              onRestart: () => _move(_session.restart),
            )
          : _question(),
      bottomNavigationBar: _session.isFinished || !(_session.hasPrevious || _session.isAnswered)
          ? null
          : SafeArea(
              minimum: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Row(
                spacing: 12,
                children: [
                  if (_session.hasPrevious)
                    Expanded(
                      flex: 2,
                      child: TextButton(
                        style: TextButton.styleFrom(minimumSize: const Size(0, 52)),
                        onPressed: () => _move(_session.previous),
                        child: _buttonLabel(L('Önceki', 'Previous')),
                      ),
                    ),
                  // Keeps its place while empty, so "Previous" does not move.
                  Expanded(
                    flex: 3,
                    child: _session.isAnswered
                        ? FilledButton(
                            onPressed: () => _move(_session.next),
                            child: _buttonLabel(
                              _session.isComplete
                                  ? L('Sonuçları Gör', 'See Results')
                                  : L('Devam Et', 'Continue'),
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
    );
  }

  /// Shrinks large text to one line, as two buttons side by side would break words in the middle.
  Widget _buttonLabel(String text) => FittedBox(fit: BoxFit.scaleDown, child: Text(text, maxLines: 1));

  Widget _question() {
    final p = Palette.of(context);
    final question = _session.question;
    return PageList(
      controller: _scroll,
      children: [
        // The score moves to its own line when large text leaves no room beside it.
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 12,
          children: [
            Text(
              L(
                'Soru ${_session.index + 1} / ${_session.questions.length}',
                'Question ${_session.index + 1} / ${_session.questions.length}',
              ),
              style: TextStyle(fontWeight: FontWeight.w600, color: p.secondaryText),
            ),
            Text(
              L('Skor: ${_session.score}', 'Score: ${_session.score}'),
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ],
        ),
        const SizedBox(height: 10),
        LinearProgressIndicator(
          value: _session.answers.length / _session.questions.length,
          color: p.primary,
          backgroundColor: p.divider,
          borderRadius: BorderRadius.circular(4),
        ),
        const SizedBox(height: 16),
        Section(padded: true, children: [_prompt(question.prompt, p)]),
        for (final (index, option) in question.options.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _OptionButton(
              letter: 'ABCD'[index],
              text: option,
              note: _session.isAnswered ? question.optionNotes[option] : null,
              state: !_session.isAnswered
                  ? _OptionState.open
                  : option == question.correctAnswer
                  ? _OptionState.right
                  : option == _session.selected
                  ? _OptionState.wrong
                  : _OptionState.other,
              onTap: () => _answer(option),
            ),
          ),
        if (_session.isAnswered) _explanation(question, p),
      ],
    );
  }

  Widget _prompt(String text, Palette p) {
    final parts = text.split(QuizGenerator.blank);
    return Text.rich(
      TextSpan(
        children: [
          for (final (index, part) in parts.indexed) ...[
            if (index > 0)
              TextSpan(
                text: QuizGenerator.blank,
                semanticsLabel: L('boşluk', 'blank'),
                style: TextStyle(color: p.onPrimarySoft, fontWeight: FontWeight.w800),
              ),
            TextSpan(text: part),
          ],
        ],
      ),
      style: const TextStyle(fontSize: 20, height: 1.35, fontWeight: FontWeight.w600),
    );
  }

  Widget _explanation(QuizQuestion question, Palette p) {
    final sentence = question.sentence?.text ?? question.word.exampleSentence;
    final keyWords = question.sentence?.keyWords ?? const <String, String>{};
    final color = _session.isCorrect ? p.right : p.wrong;
    return Container(
      margin: const EdgeInsets.only(top: 4),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _session.isCorrect
                      ? L('Doğru Cevap!', 'Correct Answer!')
                      : L(
                          'Yanlış Cevap • Doğrusu: ${question.correctAnswer}',
                          'Incorrect • Correct: ${question.correctAnswer}',
                        ),
                  style: TextStyle(fontWeight: FontWeight.w700, color: color),
                ),
              ),
              SpeakButton(question.word.word),
            ],
          ),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: question.word.word,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                TextSpan(text: ': ${question.word.meaning}'),
              ],
            ),
            style: const TextStyle(fontSize: 16),
          ),
          ...wordDetails(context, question.word),
          if (sentence.isNotEmpty) Text(sentence, style: TextStyle(color: p.secondaryText)),
          if (keyWords.isNotEmpty) ...[
            Text(
              L('Cümledeki önemli kelimeler', 'Important words in the sentence'),
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: p.secondaryText),
            ),
            for (final MapEntry(key: word, value: meaning) in keyWords.entries)
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: word,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    TextSpan(text: ': $meaning'),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}

enum _OptionState { open, right, wrong, other }

class _OptionButton extends StatelessWidget {
  const _OptionButton({
    required this.letter,
    required this.text,
    required this.note,
    required this.state,
    required this.onTap,
  });

  final String letter;
  final String text;

  /// What the option means, once the question is answered.
  final String? note;
  final _OptionState state;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final color = switch (state) {
      _OptionState.right => p.right,
      _OptionState.wrong => p.wrong,
      _ => null,
    };
    return Material(
      color: color == null ? p.card : Color.alphaBlend(color.withValues(alpha: 0.14), p.card),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: color ?? p.divider, width: color == null ? 1 : 2),
      ),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        onTap: state == _OptionState.open ? onTap : null,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        leading: CircleAvatar(
          radius: 17,
          backgroundColor: color ?? p.primarySoft,
          foregroundColor: color == null ? p.onPrimarySoft : Colors.white,
          child: Text(letter, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
        ),
        title: Text(text, style: TextStyle(color: state == _OptionState.other ? p.secondaryText : p.text)),
        subtitle: note == null ? null : Text(note!, style: TextStyle(color: p.secondaryText)),
        trailing: switch (state) {
          _OptionState.right => Icon(
            Icons.check_circle_rounded,
            color: color,
            semanticLabel: L('Doğru', 'Correct'),
          ),
          _OptionState.wrong => Icon(Icons.cancel_rounded, color: color, semanticLabel: L('Yanlış', 'Wrong')),
          _ => null,
        },
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.session, required this.onRetryWrong, required this.onRestart});

  final QuizSession session;
  final VoidCallback onRetryWrong;
  final VoidCallback onRestart;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final isGood = session.percent >= 70;
    final total = session.questions.length;
    final wrong = session.wrongWords;
    return PageList(
      children: [
        Section(
          padded: true,
          children: [
            Column(
              spacing: 10,
              children: [
                Icon(
                  isGood ? Icons.emoji_events_rounded : Icons.assignment_turned_in_rounded,
                  size: 52,
                  color: isGood ? p.highlight : p.onPrimarySoft,
                ),
                Text(
                  L('Test Tamamlandı!', 'Test Complete!'),
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                ),
                Text(
                  L('%${session.percent}', '${session.percent}%'),
                  style: TextStyle(
                    fontSize: 46,
                    fontWeight: FontWeight.w800,
                    color: isGood ? p.right : p.highlightText,
                  ),
                ),
                Text(
                  L(
                    '$total soruda ${session.score} doğru • ${wrong.length} yanlış',
                    '${session.score} correct out of $total • ${wrong.length} wrong',
                  ),
                  style: TextStyle(color: p.secondaryText),
                ),
              ],
            ),
          ],
        ),
        if (wrong.isNotEmpty) ...[
          Section(
            title: L('Yanlış Yapılan Kelimeler (${wrong.length})', 'Incorrect Words (${wrong.length})'),
            children: [
              for (final word in wrong)
                ListTile(
                  title: Text(word.word, style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text(word.meaning),
                ),
            ],
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: p.highlight, foregroundColor: p.onHighlight),
            onPressed: onRetryWrong,
            child: Text(L('Yanlışları Tekrar Çöz (${wrong.length})', 'Retry Wrong Words (${wrong.length})')),
          ),
          const SizedBox(height: 12),
        ],
        FilledButton(onPressed: onRestart, child: Text(L('Yeni Test Başlat', 'Start New Test'))),
        const SizedBox(height: 4),
        TextButton(onPressed: () => Navigator.pop(context), child: Text(L('Tamamla', 'Done'))),
      ],
    );
  }
}

import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../app_scope.dart';
import '../flashcard_session.dart';
import '../glossed_text.dart';
import '../models.dart';
import '../settings.dart';
import '../speech.dart';
import '../srs_engine.dart';
import '../theme.dart';
import '../widgets.dart';

/// One card at a time: tap to turn it, swipe right for "I know", left for "I don't know".
class FlashcardScreen extends StatefulWidget {
  const FlashcardScreen({super.key, required this.words, this.setId, this.doneText});

  /// Fixed when the session starts, so it keeps its words while the due count goes down.
  final List<Word> words;

  /// The set being studied. When the day's new words run out, more can be taken from it.
  final String? setId;

  /// Shown at the end instead of the note that no words are due.
  final String? doneText;

  @override
  State<FlashcardScreen> createState() => _FlashcardScreenState();
}

class _FlashcardScreenState extends State<FlashcardScreen> {
  static const _exit = Duration(milliseconds: 250);
  static const _moreWords = 5;

  late var _session = FlashcardSession(widget.words);
  late final Speech _speech = AppScope.read(context).speech;
  double _offset = 0;
  bool _isDragging = false;
  bool _isLeaving = false;
  bool _isFlipped = false;
  int _cardCount = 0;

  @override
  void initState() {
    super.initState();
    _speech;
  }

  @override
  void dispose() {
    _speech.stop();
    super.dispose();
  }

  Future<void> _answer(bool isKnown) async {
    if (_isLeaving || _session.isFinished) return;
    final scope = AppScope.read(context);
    HapticFeedback.mediumImpact();
    _speech.stop();
    setState(() {
      _isLeaving = true;
      _isDragging = false;
      _offset = (isKnown ? 1 : -1) * MediaQuery.sizeOf(context).width * 1.3;
    });
    final isNew = !_session.current!.isStudied;
    // Saved before the animation, so leaving the screen early does not lose the answer.
    final updated = _session.answer(isKnown: isKnown);
    if (isKnown) scope.stats.logCorrectAnswer();
    if (isNew) scope.stats.logNewWord();
    scope.store.updateWord(updated);
    await Future<void>.delayed(_exit);
    if (!mounted) return;
    setState(() {
      _isLeaving = false;
      _isFlipped = false;
      _offset = 0;
      _cardCount++;
      _shown = _session.current;
      _label = _position;
    });
  }

  /// Words of the set that were never studied and are held back by the daily limit.
  List<Word> _waitingWords() {
    final set = widget.setId == null ? null : AppScope.read(context).store.setById(widget.setId!);
    return SrsEngine.dueWords(set?.cards ?? const []).where((w) => !w.isStudied).toList();
  }

  void _studyMore(int count) {
    AppScope.read(context).stats.allowMoreNewWords(count);
    setState(() {
      _session = FlashcardSession((_waitingWords()..shuffle()).take(count).toList());
      _shown = _session.current;
      _label = _position;
    });
  }

  void _shuffle() {
    if (_isLeaving) return;
    HapticFeedback.mediumImpact();
    _speech.stop();
    setState(() {
      _session.shuffle();
      _isFlipped = false;
      _offset = 0;
      _cardCount++;
      _shown = _session.current;
    });
  }

  late Word? _shown = _session.current;
  late String _label = _position;
  String get _position => '${_session.position} / ${_session.roundLength}';

  @override
  Widget build(BuildContext context) {
    AppScope.of(context);
    final p = Palette.of(context);
    final word = _shown;
    return Scaffold(
      appBar: AppBar(
        title: Text(L('Çalış', 'Study')),
        centerTitle: true,
        actions: [
          if (!_session.isFinished)
            IconButton(
              tooltip: L('Karıştır', 'Shuffle'),
              onPressed: _session.remaining > 1 ? _shuffle : null,
              icon: const Icon(Icons.shuffle_rounded),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: word == null ? _finished(p) : _card(word, p),
          ),
        ),
      ),
    );
  }

  Widget _finished(Palette p) {
    final more = min(_waitingWords().length, _moreWords);
    final done = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Text(L('Tamam', 'Done')),
    );
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 20,
        children: [
          Icon(Icons.celebration_rounded, size: 60, color: p.highlight),
          Text(
            widget.doneText ??
                (more > 0
                    ? L('Bugünün yeni kelimeleri bitti', "Today's new words are done")
                    : L(
                        'Bugünlük bu kadar! Günü gelen kelime kalmadı.',
                        'Done for today! No words are due.',
                      )),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
          ),
          if (more > 0) ...[
            FilledButton(
              onPressed: () => _studyMore(more),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(L('$more kelime daha', more == 1 ? '1 more word' : '$more more words')),
              ),
            ),
            TextButton(onPressed: () => Navigator.pop(context), child: done),
          ] else
            FilledButton(onPressed: () => Navigator.pop(context), child: done),
        ],
      ),
    );
  }

  Widget _card(Word word, Palette p) => Column(
    children: [
      const SizedBox(height: 8),
      Text(
        _label,
        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: p.secondaryText),
      ),
      Expanded(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: GestureDetector(
            onTap: () => setState(() => _isFlipped = !_isFlipped),
            onHorizontalDragUpdate: (details) {
              if (_isLeaving) return;
              setState(() {
                _isDragging = true;
                _offset += details.delta.dx;
              });
            },
            onHorizontalDragEnd: (_) {
              if (_isLeaving) return;
              if (_offset.abs() > 100) {
                _answer(_offset > 0);
              } else {
                setState(() {
                  _isDragging = false;
                  _offset = 0;
                });
              }
            },
            child: AnimatedContainer(
              key: ValueKey(_cardCount),
              duration: _isDragging ? Duration.zero : _exit,
              transformAlignment: Alignment.center,
              transform: Matrix4.translationValues(_offset, 0, 0)..rotateZ(_offset / 2500),
              child: _FlipCard(word: word, isFlipped: _isFlipped, offset: _offset),
            ),
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Row(
          spacing: 12,
          children: [
            _Counter(count: _session.unknown, label: L('Bilmiyorum', "Don't Know"), color: p.wrong),
            _RoundButton(
              icon: Icons.close_rounded,
              label: L('Bilmiyorum', "Don't Know"),
              color: p.wrong,
              onTap: () => _answer(false),
            ),
            _RoundButton(
              icon: Icons.check_rounded,
              label: L('Biliyorum', 'I Know'),
              color: p.right,
              onTap: () => _answer(true),
            ),
            _Counter(count: _session.known, label: L('Biliyorum', 'I Know'), color: p.right),
          ],
        ),
      ),
    ],
  );
}

class _FlipCard extends StatelessWidget {
  const _FlipCard({required this.word, required this.isFlipped, required this.offset});

  final Word word;
  final bool isFlipped;
  final double offset;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final tint = (offset > 0 ? p.right : p.wrong).withValues(alpha: min(offset.abs() / 300, 0.35));
    return TweenAnimationBuilder<double>(
      tween: Tween(end: isFlipped ? 1 : 0),
      duration: const Duration(milliseconds: 300),
      builder: (context, turn, _) {
        final showsBack = turn > 0.5;
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.001)
            ..rotateY((showsBack ? turn - 1 : turn) * pi),
          child: Container(
            width: double.infinity,
            foregroundDecoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(24)),
            decoration: BoxDecoration(
              color: p.card,
              borderRadius: BorderRadius.circular(24),
              boxShadow: const [BoxShadow(color: Color(0x1F000000), blurRadius: 16, offset: Offset(0, 4))],
            ),
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: showsBack ? _back(context, p) : _front(),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _front() => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    spacing: 12,
    children: [
      Flexible(
        child: Text(
          word.word,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w700),
        ),
      ),
      SpeakButton(word.word),
    ],
  );

  Widget _back(BuildContext context, Palette p) => Column(
    spacing: 20,
    children: [
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 12,
        children: [
          Flexible(
            child: Text(
              word.meaning,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
            ),
          ),
          SpeakButton(word.word),
        ],
      ),
      ...wordDetails(context, word, textAlign: TextAlign.center),
      if (word.exampleSentence.isNotEmpty) ...[
        const Divider(),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            Expanded(
              child: TranslatedSentence(
                word.exampleSentence,
                chunks: AppScope.of(context).testSentences.cardChunks(word),
              ),
            ),
            SpeakButton(word.englishSentence),
          ],
        ),
      ],
    ],
  );
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({required this.icon, required this.label, required this.color, required this.onTap});

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: label,
    onPressed: onTap,
    style: IconButton.styleFrom(
      backgroundColor: color,
      foregroundColor: Colors.white,
      fixedSize: const Size(60, 60),
    ),
    icon: Icon(icon, size: 32),
  );
}

class _Counter extends StatelessWidget {
  const _Counter({required this.count, required this.label, required this.color});

  final int count;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      children: [
        Text(
          '$count',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: color),
        ),
        Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: Palette.of(context).secondaryText),
        ),
      ],
    ),
  );
}

import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../settings.dart';
import '../stats.dart';
import '../theme.dart';
import '../widgets.dart';
import 'flashcard_screen.dart';

/// Answers one question: how am I doing? Only the hard words can also be studied from here.
class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final p = Palette.of(context);
    final words = scope.store.allWords;
    int atLevels(int from, int to) =>
        words.where((w) => w.masteryLevel >= from && w.masteryLevel <= to).length;

    final types = scope.stats.accuracyByType;

    return Scaffold(
      appBar: tabBar(context, L('İlerleme', 'Progress')),
      body: PageList(
        children: [
          Section(
            padded: true,
            children: [
              Row(
                children: [
                  _Figure(scope.stats.streak, L('gün seri', 'day streak')),
                  _Figure(scope.stats.correctToday, L('bugün doğru', 'correct today')),
                  _Figure(scope.store.reviewWords.length, L('tekrar bekleyen', 'to review')),
                ],
              ),
            ],
          ),
          if (words.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                L('Grafikler için önce bir sete kelime ekle.', 'Add words to a set to see your charts.'),
                style: TextStyle(color: p.secondaryText),
              ),
            )
          else ...[
            Section(
              title: L('Kelimelerim ne durumda?', 'How are my words doing?'),
              padded: true,
              children: [
                _Bars([
                  for (final (name, count, color) in [
                    (L('Yeni', 'New'), atLevels(0, 0), p.neutralBar),
                    (L('Öğreniliyor', 'Learning'), atLevels(1, 3), p.highlight),
                    (L('Kalıcı', 'Mastered'), atLevels(4, 5), p.primary),
                  ])
                    _Bar(name, count / words.length, '$count', color),
                ]),
              ],
            ),
            Section(
              title: L('Hangi türde zorlanıyorum?', 'Which word types are hard for me?'),
              footer: types.isEmpty
                  ? null
                  : L(
                      'Testlerdeki doğru cevapların. En zorlandığın tür en üstte. '
                          'Yüzde, ${TypeAccuracy.minimum} sorudan sonra görünür.',
                      'Your right answers in tests, hardest type first. '
                          'The percentage appears after ${TypeAccuracy.minimum} questions.',
                    ),
              padded: true,
              children: [
                if (types.isEmpty)
                  Text(
                    L('Test çözdükçe burada göreceksin.', 'You will see this here as you take tests.'),
                    style: TextStyle(color: p.secondaryText),
                  )
                else
                  _Bars([
                    for (final type in types)
                      _Bar(
                        type.category.displayName,
                        type.isReliable ? type.fraction : 0,
                        type.isReliable
                            ? L('%${(type.fraction * 100).round()}', '${(type.fraction * 100).round()}%')
                            : L('henüz az soru', 'too few questions yet'),
                        p.primary,
                        detail: L('${type.total} soru', '${type.total} asked'),
                      ),
                  ]),
              ],
            ),
            Section(
              children: [
                ListTile(
                  title: Text(L('Zor kelimelerim', 'My hard words')),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${scope.store.hardWords.length}',
                        style: TextStyle(fontSize: 16, color: p.secondaryText),
                      ),
                      Icon(Icons.chevron_right_rounded, color: p.secondaryText),
                    ],
                  ),
                  onTap: () => open(context, const _HardWordsScreen()),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure(this.value, this.label);

  final int value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Expanded(
      child: MergeSemantics(
        child: Column(
          children: [
            Text(
              '$value',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: p.onPrimarySoft),
            ),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: p.secondaryText),
            ),
          ],
        ),
      ),
    );
  }
}

class _Bar {
  const _Bar(this.name, this.fraction, this.label, this.color, {this.detail});

  final String name;
  final double fraction;
  final String label;
  final Color color;

  /// Shown across from the name.
  final String? detail;
}

/// Horizontal bars with the name above and the value at the end of each bar.
class _Bars extends StatelessWidget {
  const _Bars(this.bars);

  final List<_Bar> bars;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 12,
    children: [
      for (final bar in bars)
        MergeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              Row(
                children: [
                  Expanded(child: Text(bar.name, style: const TextStyle(fontSize: 15))),
                  if (bar.detail case final detail?)
                    Text(detail, style: TextStyle(fontSize: 14, color: Palette.of(context).secondaryText)),
                ],
              ),
              LayoutBuilder(
                builder: (context, constraints) => Row(
                  spacing: 8,
                  children: [
                    if (bar.fraction > 0)
                      Container(
                        // Leaves room for "%100" beside the longest bar, also with large text.
                        width:
                            (constraints.maxWidth - 8 - MediaQuery.textScalerOf(context).scale(60)) *
                            bar.fraction,
                        height: 16,
                        decoration: BoxDecoration(
                          color: bar.color,
                          borderRadius: const BorderRadius.horizontal(right: Radius.circular(4)),
                        ),
                      ),
                    Flexible(
                      child: Text(
                        bar.label,
                        style: TextStyle(fontSize: 15, color: Palette.of(context).secondaryText),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
    ],
  );
}

class _HardWordsScreen extends StatelessWidget {
  const _HardWordsScreen();

  @override
  Widget build(BuildContext context) {
    final words = AppScope.of(context).store.hardWords;
    return Scaffold(
      appBar: AppBar(title: Text(L('Zor Kelimelerim', 'My Hard Words')), centerTitle: true),
      body: PageList(
        children: [
          if (words.isNotEmpty) ...[
            FilledButton(
              onPressed: () => open(
                context,
                FlashcardScreen(
                  words: words,
                  doneText: L('Zor kelimelerini bitirdin!', 'You finished your hard words!'),
                ),
              ),
              child: Text(L('Çalış (${words.length})', 'Study (${words.length})')),
            ),
            const SizedBox(height: 16),
          ],
          Section(
            footer: L(
              '3 veya daha fazla kez yanlış yaptığın kelimeler. Seviye 3\'e ulaşan kelime listeden çıkar.',
              'Words you missed 3 or more times. A word leaves the list at level 3.',
            ),
            children: [
              if (words.isEmpty) ListTile(title: Text(L('Zor kelimen yok.', 'You have no hard words.'))),
              for (final word in words)
                ListTile(
                  title: Text(word.word, style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text(word.meaning),
                  trailing: Text(
                    L('${word.wrongCount} yanlış', '${word.wrongCount} wrong'),
                    style: TextStyle(fontSize: 14, color: Palette.of(context).secondaryText),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

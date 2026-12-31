import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../settings.dart';
import '../theme.dart';
import '../widgets.dart';
import '../yds_catalog.dart';
import 'yds_set_screen.dart';

/// Answers one question: where do I find new words? Studying and testing stay in the other tabs.
class YdsWordsScreen extends StatelessWidget {
  const YdsWordsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final catalog = AppScope.of(context).catalog;
    return Scaffold(
      appBar: tabBar(context, L('YDS Kelimeleri', 'YDS Words')),
      body: PageList(
        children: [
          for (final level in YdsLevel.values)
            Section(
              title: level.title,
              children: [
                for (final set in catalog)
                  if (set.level == level) _SetRow(set),
              ],
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              L(
                'Bu kelimeler, ÖSYM\'nin yayımladığı 2013–2026 YDS kitapçıklarında geçenler arasından seçildi.',
                'These words were chosen from those used in the YDS booklets published by ÖSYM, 2013–2026.',
              ),
              style: TextStyle(fontSize: 13, color: Palette.of(context).secondaryText),
            ),
          ),
        ],
      ),
    );
  }
}

class _SetRow extends StatelessWidget {
  const _SetRow(this.set);

  final YdsSet set;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final store = AppScope.of(context).store;
    final total = set.words.length;
    final owned = total - store.missing(set.words).length;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      title: Text(set.title, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(
        owned == 0
            ? L('$total kelime', '$total words')
            : owned == total
            ? L('$total kelime, hepsi setlerinde', '$total words, all in your sets')
            : L('$total kelime, $owned tanesi setlerinde', '$total words, $owned in your sets'),
      ),
      trailing: Icon(
        owned == total ? Icons.check_rounded : Icons.chevron_right_rounded,
        color: owned == total ? p.onPrimarySoft : p.secondaryText,
      ),
      onTap: () => open(context, YdsSetScreen(set: set)),
    );
  }
}

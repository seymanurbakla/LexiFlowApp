import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../models.dart';
import '../settings.dart';
import '../theme.dart';
import '../widgets.dart';
import 'edit_set_screen.dart';
import 'flashcard_screen.dart';
import 'set_detail_screen.dart';
import 'settings_screen.dart';

/// Answers one question: what do I study today?
class SetsScreen extends StatelessWidget {
  const SetsScreen({super.key, required this.onBrowse});

  /// Opens the ready-made YDS sets.
  final VoidCallback onBrowse;

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context).store;
    final review = store.reviewWords;
    return Scaffold(
      appBar: tabBar(
        context,
        L('Setlerim', 'My Sets'),
        actions: [
          IconButton(
            tooltip: L('Yeni Set', 'New Set'),
            icon: const Icon(Icons.add_rounded, size: 28),
            onPressed: () => open(context, EditSetScreen(set: StudySet(title: ''))),
          ),
          IconButton(
            tooltip: L('Ayarlar', 'Settings'),
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => open(context, const SettingsScreen()),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: PageList(
        children: [
          if (store.saveFailed)
            Section(
              padded: true,
              children: [
                Text(
                  L(
                    'Son değişiklik kaydedilemedi. Telefonunda boş yer olduğundan emin ol.',
                    'The last change could not be saved. Make sure your phone has free space.',
                  ),
                  style: TextStyle(color: Palette.of(context).wrong),
                ),
              ],
            ),
          if (review.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: FilledButton(
                onPressed: () => open(context, FlashcardScreen(words: review)),
                child: Text(
                  L('Bugünün tekrarı: ${review.length} kelime', "Today's review: ${review.length} words"),
                ),
              ),
            ),
          if (store.sets.isEmpty)
            Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                spacing: 20,
                children: [
                  Text(
                    L(
                      'Henüz setin yok. Hazır YDS kelimelerinden ekle ya da sağ üstteki + ile kendi setini kur.',
                      'No sets yet. Add ready-made YDS words, or create your own set with + above.',
                    ),
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Palette.of(context).secondaryText),
                  ),
                  FilledButton(
                    onPressed: onBrowse,
                    child: Text(L('YDS kelimelerine göz at', 'Browse YDS words')),
                  ),
                ],
              ),
            )
          else
            Section(
              children: [
                for (final (index, set) in store.sets.indexed)
                  _SetRow(key: ValueKey(set.id), set: set, number: index + 1),
              ],
            ),
        ],
      ),
    );
  }
}

class _SetRow extends StatelessWidget {
  const _SetRow({super.key, required this.set, required this.number});

  final StudySet set;
  final int number;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Dismissible(
      key: ValueKey(set.id),
      direction: DismissDirection.endToStart,
      background: Container(
        color: p.wrong,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: const Icon(Icons.delete_outline_rounded, color: Colors.white),
      ),
      confirmDismiss: (_) => confirm(
        context,
        title: L('Set silinsin mi?', 'Delete this set?'),
        message: L(
          '"${set.title}" ve içindeki kelimelerin ilerlemesi silinir.',
          '"${set.title}" and the progress of its words will be deleted.',
        ),
        action: L('Sil', 'Delete'),
      ),
      onDismissed: (_) => AppScope.read(context).store.deleteSet(set.id),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        leading: _NumberTile(number),
        title: Text(set.title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(L('${set.cards.length} kelime', '${set.cards.length} words')),
        trailing: Icon(Icons.chevron_right_rounded, color: p.secondaryText),
        onTap: () => open(context, SetDetailScreen(setId: set.id)),
      ),
    );
  }
}

/// Colored number beside a set, so rows are easy to tell apart.
class _NumberTile extends StatelessWidget {
  const _NumberTile(this.number);

  final int number;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final isHighlighted = number.isEven;
    return ExcludeSemantics(
      child: Container(
        width: 40,
        height: 40,
        padding: const EdgeInsets.all(6),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isHighlighted ? p.highlight : p.primarySoft,
          borderRadius: BorderRadius.circular(11),
        ),
        child: FittedBox(
          child: Text(
            '$number',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: isHighlighted ? p.onHighlight : p.onPrimarySoft,
            ),
          ),
        ),
      ),
    );
  }
}

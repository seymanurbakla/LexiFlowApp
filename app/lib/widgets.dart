import 'package:material_ui/material_ui.dart';

import 'app_scope.dart';
import 'models.dart';
import 'settings.dart';
import 'theme.dart';

/// App bar with a big title, used by the four tabs.
AppBar tabBar(BuildContext context, String title, {List<Widget>? actions}) => AppBar(
  centerTitle: false,
  toolbarHeight: 68,
  titleSpacing: 20,
  title: Text(title),
  titleTextStyle: TextStyle(color: Palette.of(context).text, fontSize: 32, fontWeight: FontWeight.w700),
  actions: actions,
);

/// Scrolling page body that stays readable on wide screens.
class PageList extends StatelessWidget {
  const PageList({super.key, required this.children, this.controller});

  final List<Widget> children;
  final ScrollController? controller;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final side = constraints.maxWidth > 700 ? (constraints.maxWidth - 668) / 2 : 16.0;
      return ListView(
        controller: controller,
        padding: EdgeInsets.fromLTRB(side, 4, side, 24 + MediaQuery.paddingOf(context).bottom),
        children: children,
      );
    },
  );
}

/// Rounded card with a heading above, a note below and lines between its rows.
class Section extends StatelessWidget {
  const Section({super.key, this.title, this.footer, this.padded = false, required this.children});

  final String? title;
  final String? footer;
  final bool padded;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Semantics(
                header: true,
                child: Text(
                  title!,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: p.secondaryText),
                ),
              ),
            ),
          Material(
            color: p.card,
            borderRadius: BorderRadius.circular(20),
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: padded ? const EdgeInsets.all(16) : EdgeInsets.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (index, child) in children.indexed) ...[
                    if (index > 0) Divider(indent: padded ? 0 : 16, endIndent: padded ? 0 : 16),
                    Semantics(container: true, child: child),
                  ],
                ],
              ),
            ),
          ),
          if (footer != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Text(footer!, style: TextStyle(fontSize: 13, color: p.secondaryText)),
            ),
        ],
      ),
    );
  }
}

class SelectableRow extends StatelessWidget {
  const SelectableRow({super.key, required this.title, required this.isSelected, required this.onTap});

  final String title;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    title: Text(title),
    selected: isSelected,
    selectedColor: Palette.of(context).text,
    trailing: isSelected ? Icon(Icons.check, color: Palette.of(context).onPrimarySoft) : null,
    onTap: onTap,
  );
}

class SpeakButton extends StatelessWidget {
  const SpeakButton(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return IconButton(
      tooltip: L('Telaffuzu dinle', 'Listen'),
      style: IconButton.styleFrom(backgroundColor: p.primarySoft, foregroundColor: p.onPrimarySoft),
      icon: const Icon(Icons.volume_up_rounded, size: 20),
      onPressed: () => AppScope.read(context).speech.speak(text),
    );
  }
}

/// Synonyms and the common phrase of a word, one per line. Empty when the word has neither.
List<Widget> wordDetails(BuildContext context, Word word, {TextAlign? textAlign}) {
  final synonyms = [
    for (final s in word.synonyms)
      if (s.trim().isNotEmpty) s.trim(),
  ].join(', ');
  final phrase = word.collocation?.trim() ?? '';
  final lines = [
    if (synonyms.isNotEmpty) (L('Eş anlamlı', 'Synonyms'), synonyms),
    if (phrase.isNotEmpty) (L('Kalıp', 'Phrase'), phrase),
  ];
  if (lines.isEmpty) return const [];
  return [
    Text.rich(
      TextSpan(
        children: [
          for (final (index, (label, text)) in lines.indexed) ...[
            TextSpan(
              text: '${index > 0 ? '\n' : ''}$label: ',
              style: TextStyle(color: Palette.of(context).secondaryText),
            ),
            TextSpan(text: text),
          ],
        ],
      ),
      textAlign: textAlign,
      style: const TextStyle(fontSize: 16, height: 1.5),
    ),
  ];
}

void open(BuildContext context, Widget screen) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));

/// Asks which set new words go into. An id of null means a new set with [newTitle].
Future<({String? id, String title})?> chooseSet(BuildContext context, {required String newTitle}) {
  final sets = AppScope.read(context).store.sets;
  return showModalBottomSheet(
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
}

void showNote(BuildContext context, String text) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(text)));

Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(L('İptal', 'Cancel'))),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text(action)),
        ],
      ),
    ) ??
    false;

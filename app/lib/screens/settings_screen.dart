import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../app_scope.dart';
import '../settings.dart';
import '../theme.dart';
import '../widgets.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _export(BuildContext context) async {
    final json = AppScope.read(context).store.exportJson();
    // iPad shows the share sheet next to the row that opened it.
    final box = context.findRenderObject()! as RenderBox;
    final origin = box.localToGlobal(Offset.zero) & box.size;
    try {
      final file = File('${(await getTemporaryDirectory()).path}/LexiFlow_Backup.json');
      await file.writeAsString(json);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'application/json')],
          sharePositionOrigin: origin,
        ),
      );
    } catch (_) {
      if (context.mounted) showNote(context, L('Yedek oluşturulamadı.', 'The backup could not be created.'));
    }
  }

  Future<void> _import(BuildContext context) async {
    final store = AppScope.read(context).store;
    try {
      final file = await openFile(
        acceptedTypeGroups: const [
          XTypeGroup(
            label: 'JSON',
            extensions: ['json'],
            mimeTypes: ['application/json'],
            uniformTypeIdentifiers: ['public.json'],
          ),
        ],
      );
      if (file == null) return;
      store.importJson(await file.readAsString());
      if (context.mounted) showNote(context, L('Setler eklendi.', 'Sets added.'));
    } catch (_) {
      if (context.mounted) {
        showNote(
          context,
          L(
            'Bu dosya okunamadı, setlerin değişmedi.',
            'This file could not be read, your sets did not change.',
          ),
        );
      }
    }
  }

  Future<void> _addSamples(BuildContext context) async {
    final store = AppScope.read(context).store;
    final confirmed = await confirm(
      context,
      title: L('Örnek Setler Eklensin mi?', 'Add Sample Sets?'),
      message: L(
        '4 örnek YDS seti listene eklenir. Kendi setlerin ve ilerlemen silinmez. Listende aynı adla bulunan örnek setler tekrar eklenmez.',
        'Adds 4 sample YDS sets to your list. Your own sets and progress are kept. Samples already in your list under the same name are skipped.',
      ),
      action: L('Ekle', 'Add'),
    );
    if (confirmed) store.addSamples();
  }

  @override
  Widget build(BuildContext context) {
    final settings = AppScope.of(context).settings;
    final p = Palette.of(context);
    Widget action(IconData icon, String title, void Function(BuildContext) onTap) => Builder(
      builder: (context) => ListTile(
        leading: Icon(icon, color: p.onPrimarySoft),
        title: Text(title),
        onTap: () => onTap(context),
      ),
    );
    return Scaffold(
      appBar: AppBar(title: Text(L('Ayarlar', 'Settings')), centerTitle: true),
      body: PageList(
        children: [
          Section(
            title: L('Dil / Language', 'Language'),
            children: [
              for (final language in AppLanguage.values)
                SelectableRow(
                  title: language.displayName,
                  isSelected: settings.language == language,
                  onTap: () => settings.language = language,
                ),
            ],
          ),
          Section(
            title: L('Konuşma Aksanı', 'Speech Accent'),
            children: [
              for (final accent in SpeechAccent.values)
                SelectableRow(
                  title: accent.displayName,
                  isSelected: settings.accent == accent,
                  onTap: () => settings.accent = accent,
                ),
            ],
          ),
          Section(
            title: L('Yedekleme', 'Backup & Restore'),
            children: [
              action(
                Icons.upload_rounded,
                L('Setleri Dışa Aktar (JSON)', 'Export Study Sets (JSON)'),
                _export,
              ),
              action(
                Icons.download_rounded,
                L('Setleri İçe Aktar (JSON)', 'Import Study Sets (JSON)'),
                _import,
              ),
              action(
                Icons.library_add_rounded,
                L('Örnek Setleri Ekle (4 Set)', 'Add Sample Sets (4 Sets)'),
                _addSamples,
              ),
            ],
          ),
          Section(
            title: L('Akıllı Tekrar Sistemi Nasıl Çalışır?', 'How Smart Review Works'),
            padded: true,
            children: [
              Text(
                L(
                  '• Günü gelen bir kelimeyi doğru bilirsen seviyesi yükselir ve tekrar aralığı uzar (1, 3, 7, 14, 30 gün).\n• Günü gelmeden verdiğin doğru cevaplar seviyeyi değiştirmez.\n• Yanlış yaptığın kelimeler sıfırlanır ve günlük tekrar listene eklenir.',
                  '• A correct answer on a due word raises its level and extends the next review interval (1, 3, 7, 14, 30 days).\n• Correct answers before the due day do not change the level.\n• Missed words reset to level 0 and return to your daily review list.',
                ),
                style: TextStyle(height: 1.5, color: p.secondaryText),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

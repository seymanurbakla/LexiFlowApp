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
            title: L('Günde kaç yeni kelime?', 'How many new words a day?'),
            footer: L(
              'Tüm setlerin için ortaktır. Günü gelen tekrarlar her zaman gelir.',
              'Shared by all your sets. Due reviews always come.',
            ),
            children: [
              for (final count in AppSettings.newWordChoices)
                SelectableRow(
                  title: L('$count kelime', '$count words'),
                  isSelected: settings.dailyNewWords == count,
                  onTap: () => settings.dailyNewWords = count,
                ),
            ],
          ),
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
          Section(
            title: L('Kaynaklar', 'Sources'),
            padded: true,
            children: [
              Text(
                L(
                  'YDS kelimeleri: ÖSYM\'nin yayımladığı 2013–2026 YDS kitapçıklarında geçen kelimelerden seçildi. Örnek cümleler bu uygulama için yazıldı. Bu uygulamanın ÖSYM ile bağlantısı yoktur.\n\nSeviyeler: CEFR-J Wordlist 1.5, Yukio Tono, Tokyo University of Foreign Studies.',
                  'YDS words: chosen from those used in the YDS booklets published by ÖSYM, 2013–2026. The example sentences were written for this app. This app is not affiliated with ÖSYM.\n\nLevels: CEFR-J Wordlist 1.5, Yukio Tono, Tokyo University of Foreign Studies.',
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

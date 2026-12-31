import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../settings.dart';
import '../theme.dart';
import '../widgets.dart';

/// Shown instead of the app when the saved file exists but cannot be read.
class RecoveryScreen extends StatelessWidget {
  const RecoveryScreen({super.key});

  Future<void> _startFresh(BuildContext context) async {
    final store = AppScope.read(context).store;
    final confirmed = await confirm(
      context,
      title: L('Yeni başlansın mı?', 'Start fresh?'),
      message: L(
        'Boş bir listeyle başlarsın. Okunamayan dosya silinmez, başka bir adla cihazda saklanır.',
        'You will start with an empty list. The unreadable file is not deleted, it is kept on the device under another name.',
      ),
      action: L('Yeni Başla', 'Start Fresh'),
    );
    if (confirmed && !store.startFreshKeepingBackup() && context.mounted) {
      showNote(
        context,
        L(
          'Eski dosya saklanamadı, hiçbir şey değiştirilmedi.',
          'The old file could not be kept, nothing was changed.',
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            spacing: 16,
            children: [
              Icon(Icons.report_problem_rounded, size: 48, color: p.highlight),
              Text(
                L('Setlerin okunamadı', 'Your sets could not be read'),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
              ),
              Text(
                L(
                  'Kayıtlı dosyan duruyor ve üzerine hiçbir şey yazılmadı.',
                  'Your saved file is still there and nothing was written over it.',
                ),
                textAlign: TextAlign.center,
                style: TextStyle(color: p.secondaryText),
              ),
              FilledButton(
                onPressed: () => AppScope.read(context).store.retryLoading(),
                child: Text(L('Tekrar Dene', 'Try Again')),
              ),
              TextButton(onPressed: () => _startFresh(context), child: Text(L('Yeni Başla', 'Start Fresh'))),
            ],
          ),
        ),
      ),
    );
  }
}

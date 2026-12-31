import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../settings.dart';
import '../theme.dart';
import '../widgets.dart';

/// Placeholder until the ready-made YDS sets are added.
class YdsWordsScreen extends StatelessWidget {
  const YdsWordsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    AppScope.of(context);
    final p = Palette.of(context);
    return Scaffold(
      appBar: tabBar(context, L('YDS Kelimeleri', 'YDS Words')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 12,
          children: [
            Icon(Icons.menu_book_rounded, size: 44, color: p.onPrimarySoft),
            Text(
              L('Yakında', 'Coming Soon'),
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: p.secondaryText),
            ),
          ],
        ),
      ),
    );
  }
}

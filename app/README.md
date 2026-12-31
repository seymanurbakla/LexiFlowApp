# LexiFlow (iOS and Android)

One Flutter code base for both phones. The first, iOS-only SwiftUI version is in `../LexiFlowApp.swiftpm`.

- `lib/`: models, storage, review and quiz logic
- `lib/screens/`: one file per screen
- `test/`: `flutter test`

Built with Flutter 3.50.4.

```bash
flutter run
```

AI example sentences are optional. Without a key the button is hidden. To turn them on, create
`config/api_key.json` (git-ignored) with `{"GEMINI_KEY": "..."}` and run
`flutter run --dart-define-from-file=config/api_key.json`. A key built into an app can be extracted,
so do not publish a build that contains one.

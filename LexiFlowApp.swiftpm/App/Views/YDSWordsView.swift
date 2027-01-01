import SwiftUI

/// Placeholder until the ready-made YDS sets are added.
struct YDSWordsView: View {
    @EnvironmentObject var languageManager: LanguageManager
    
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "text.book.closed")
                .font(.largeTitle)
                .foregroundColor(Theme.primary)
            Text(L("Yakında", "Coming Soon"))
                .font(.title3.weight(.semibold))
        }
        .foregroundColor(.secondary)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .themedBackground()
        .navigationTitle(L("YDS Kelimeleri", "YDS Words"))
    }
}

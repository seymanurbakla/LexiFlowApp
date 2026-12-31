import SwiftUI
import UniformTypeIdentifiers

struct SettingsView: View {
    @EnvironmentObject var store: StudySetStore
    @EnvironmentObject var languageManager: LanguageManager
    @ObservedObject private var speechService = SpeechService.shared
    @State private var showingImportSheet = false
    @State private var showingSampleDataAlert = false
    
    var body: some View {
        Form {
            Section(header: Text(L("Dil / Language", "Language"))) {
                Picker(L("Uygulama Dili", "App Language"), selection: $languageManager.currentLanguage) {
                    ForEach(AppLanguage.allCases) { language in
                        Text(language.displayName).tag(language)
                    }
                }
                .pickerStyle(.segmented)
            }
            
            Section(header: Text(L("Seslendirme", "Pronunciation"))) {
                Picker(L("Konuşma Aksanı", "Speech Accent"), selection: $speechService.selectedAccent) {
                    ForEach(SpeechAccent.allCases) { accent in
                        Text(accent.displayName).tag(accent)
                    }
                }
            }
            
            Section(header: Text(L("Yedekleme", "Backup & Restore"))) {
                if let url = store.getExportURL() {
                    ShareLink(item: url) {
                        Label(L("Setleri Dışa Aktar (JSON)", "Export Study Sets (JSON)"), systemImage: "square.and.arrow.up")
                    }
                }
                
                Button(action: { showingImportSheet = true }) {
                    Label(L("Setleri İçe Aktar (JSON)", "Import Study Sets (JSON)"), systemImage: "square.and.arrow.down")
                }
                
                Button(action: { showingSampleDataAlert = true }) {
                    Label(L("Örnek Setleri Ekle (4 Set)", "Add Sample Sets (4 Sets)"), systemImage: "tray.and.arrow.down.fill")
                }
            }
            
            Section(header: Text(L("Akıllı Tekrar Sistemi Nasıl Çalışır?", "How Smart Review Works"))) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(L(
                        "Uygulama, kelimeleri kalıcı hafızaya alman için aralıklı tekrar yöntemini kullanır:",
                        "The app uses spaced repetition to help you retain vocabulary long-term:"
                    ))
                    .font(.subheadline)
                    
                    Text(L(
                        "• Doğru bildiğin kelimelerin seviyesi yükselir ve tekrar aralığı uzar (1, 3, 7, 14, 30 gün).\n• Yanlış yaptığın kelimeler sıfırlanır ve günlük tekrar listene eklenir.\n• 3 veya daha fazla kez yanlış yaptığın kelimeler \"Zor Kelime\" olarak işaretlenir.",
                        "• Correct answers increase mastery level and extend the next review interval (1, 3, 7, 14, 30 days).\n• Missed words reset to level 0 and return to your daily review queue.\n• Words missed 3 or more times are flagged as \"Hard Words\" for focused practice."
                    ))
                    .font(.caption)
                    .foregroundColor(.secondary)
                }
                .padding(.vertical, 4)
            }
        }
        .navigationTitle(L("Ayarlar", "Settings"))
        .navigationBarTitleDisplayMode(.inline)
        .alert(
            L("Örnek Setler Eklensin mi?", "Add Sample Sets?"),
            isPresented: $showingSampleDataAlert
        ) {
            Button(L("İptal", "Cancel"), role: .cancel) {}
            Button(L("Ekle", "Add")) {
                store.loadSampleTestData()
            }
        } message: {
            Text(L(
                "4 örnek YDS seti listene eklenir. Kendi setlerin ve ilerlemen silinmez. Listende aynı adla bulunan örnek setler tekrar eklenmez. Örnek kelimeler deneme amaçlı hazır ilerlemeyle gelir.",
                "Adds 4 sample YDS sets to your list. Your own sets and progress are kept. Samples already in your list under the same name are skipped. Sample words come with made-up progress for testing."
            ))
        }
        .fileImporter(
            isPresented: $showingImportSheet,
            allowedContentTypes: [.json],
            allowsMultipleSelection: false
        ) { result in
            switch result {
            case .success(let urls):
                if let fileURL = urls.first {
                    store.importData(from: fileURL)
                }
            case .failure(let error):
                print("Import error: \(error.localizedDescription)")
            }
        }
    }
}

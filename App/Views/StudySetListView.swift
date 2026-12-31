import SwiftUI
import UniformTypeIdentifiers

struct StudySetListView: View {
    @EnvironmentObject var store: StudySetStore
    @EnvironmentObject var languageManager: LanguageManager
    @State private var showingMixSheet = false
    @State private var showingEditSheet = false
    @State private var showingImportSheet = false
    @StateObject private var stats = StatsManager.shared
    
    var body: some View {
        NavigationStack {
            List {
                Section {
                    NavigationLink(destination: StatsView()) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(L("ÖĞRENME AKTİVİTESİ", "LEARNING ACTIVITY"))
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .bold()
                            
                            HStack {
                                Label("\(stats.currentStreak) \(L("Gün Seri", "Days Streak"))", systemImage: "flame.fill")
                                    .foregroundColor(.orange)
                                    .font(.headline)
                                
                                Spacer()
                                
                                Label("\(stats.wordsLearnedToday) \(L("Bugün Öğrenilen", "Learned Today"))", systemImage: "checkmark.seal.fill")
                                    .foregroundColor(.blue)
                                    .font(.subheadline)
                            }
                            
                            HStack(spacing: 12) {
                                Label("\(store.dueWordsCount) \(L("Bugün Tekrar", "Due Today"))", systemImage: "clock.badge.exclamationmark")
                                    .foregroundColor(.indigo)
                                    .font(.caption.weight(.semibold))
                                
                                if !store.leechWords.isEmpty {
                                    Label("\(store.leechWords.count) \(L("Zor Kelime", "Hard Words"))", systemImage: "exclamationmark.triangle.fill")
                                        .foregroundColor(.red)
                                        .font(.caption.weight(.semibold))
                                }
                            }
                        }
                        .padding(.vertical, 4)
                    }
                    
                    if store.dueWordsCount > 0 {
                        let dailySet = StudySet(title: L("Günlük Akıllı Tekrar", "Daily Smart Review"), cards: store.dueWords)
                        NavigationLink(destination: FlashcardSessionView(studySet: dailySet, store: store, isShuffled: false)) {
                            HStack {
                                Label(L("Günlük Akıllı Tekrarı Başlat", "Start Daily Smart Review"), systemImage: "sparkles.rectangle.stack.fill")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundColor(.indigo)
                                Spacer()
                                Text("\(store.dueWordsCount) \(L("kelime", "words"))")
                                    .font(.caption.weight(.bold))
                                    .foregroundColor(.indigo)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(Color.indigo.opacity(0.12))
                                    .clipShape(Capsule())
                            }
                        }
                    }
                }
                
                Section(header: Text(L("Çalışma Setlerin", "Your Study Sets"))) {
                    ForEach(store.studySets) { set in
                        NavigationLink(destination: StudySetDetailView(studySetID: set.id)) {
                            VStack(alignment: .leading, spacing: 6) {
                                Text(set.title)
                                    .font(.headline)
                                
                                let learnedCount = set.cards.filter { $0.isKnown }.count
                                let dueCount = SRSEngine.getDueWords(from: set.cards).count
                                let leechCount = set.cards.filter { $0.isLeech }.count
                                
                                HStack(spacing: 8) {
                                    Text("\(set.cards.count) \(L("kelime", "words"))")
                                        .foregroundColor(.secondary)
                                    
                                    if set.cards.count > 0 {
                                        Text("•")
                                            .foregroundColor(.secondary)
                                        Text("\(learnedCount) \(L("öğrenildi", "learned"))")
                                            .foregroundColor(.green)
                                        Text("•")
                                            .foregroundColor(.secondary)
                                        Text("\(dueCount) \(L("tekrar", "due"))")
                                            .foregroundColor(.orange)
                                        if leechCount > 0 {
                                            Text("•")
                                                .foregroundColor(.secondary)
                                            Text("\(leechCount) \(L("zor", "hard"))")
                                                .foregroundColor(.red)
                                        }
                                    }
                                }
                                .font(.caption)
                            }
                            .padding(.vertical, 4)
                        }
                    }
                    .onDelete { indexSet in
                        indexSet.map { store.studySets[$0] }.forEach { store.deleteStudySet($0) }
                    }
                }
            }
            .navigationTitle(L("Setlerim", "Study Sets"))
            .onAppear {
                store.refreshPublishedSRSMetrics()
            }
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Menu {
                        if let url = store.getExportURL() {
                            ShareLink(item: url) {
                                Label(L("Yedekle (Dışa Aktar)", "Backup (Export)"), systemImage: "square.and.arrow.up")
                            }
                        }
                        
                        Button(action: { showingImportSheet = true }) {
                            Label(L("Geri Yükle (İçe Aktar)", "Restore (Import)"), systemImage: "square.and.arrow.down")
                        }
                    } label: {
                        Image(systemName: "folder.badge.gearshape")
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    HStack {
                        Button(action: { showingMixSheet = true }) {
                            Text(L("Set Seç & Test", "Select & Test"))
                        }
                        
                        Button(action: { showingEditSheet = true }) {
                            Image(systemName: "plus")
                        }
                    }
                }
            }
            .sheet(isPresented: $showingEditSheet) {
                NavigationStack {
                    EditStudySetView(studySet: StudySet(title: ""))
                }
            }
            .sheet(isPresented: $showingMixSheet) {
                MixSetsSelectionView()
                    .environmentObject(store)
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
}

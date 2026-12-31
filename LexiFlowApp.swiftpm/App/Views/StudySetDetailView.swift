import SwiftUI

struct StudySetDetailView: View {
    @EnvironmentObject var store: StudySetStore
    @EnvironmentObject var languageManager: LanguageManager
    @State private var showingEditSheet = false
    @State private var isShuffled = false
    let studySetID: UUID
    
    var set: StudySet? {
        store.studySets.first(where: { $0.id == studySetID })
    }
    
    var body: some View {
        Group {
            if let validSet = set {
                List {
                    Section(header: Text(L("Çalışma Modları", "Study Modes"))) {
                        Toggle(L("Kartları Karıştır", "Shuffle Cards"), isOn: $isShuffled)
                        
                        NavigationLink(destination: FlashcardSessionView(studySet: validSet, store: store, isShuffled: isShuffled)) {
                            HStack {
                                Label(L("Kelime Kartları", "Flashcards"), systemImage: "square.fill.on.square.fill")
                                    .font(.headline)
                                    .foregroundColor(.blue)
                                Spacer()
                                let dueCount = SRSEngine.getDueWords(from: validSet.cards).count
                                if dueCount > 0 {
                                    Text("\(dueCount) \(L("tekrar", "due"))")
                                        .font(.caption.weight(.semibold))
                                        .foregroundColor(.blue)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 3)
                                        .background(Color.blue.opacity(0.12))
                                        .clipShape(Capsule())
                                }
                            }
                        }
                        
                        NavigationLink(destination: YDSQuizView(store: store, studySets: [validSet], initialMode: .clozeTest)) {
                            Label(L("Bu Setle YDS Testi", "YDS Quiz (This Set)"), systemImage: "checkmark.seal.fill")
                                .font(.headline)
                                .foregroundColor(.green)
                        }
                        
                        NavigationLink(destination: TestSessionView(studySets: [validSet], store: store, isHardMode: true)) {
                            Label(L("Yapay Zeka Testi (Zor Mod)", "Test (AI Hard Mode)"), systemImage: "brain.head.profile")
                                .font(.headline)
                                .foregroundColor(.purple)
                        }
                    }
                    
                    Section(header: Text("\(L("Kelimeler", "Cards")) (\(validSet.cards.count))")) {
                        ForEach(validSet.cards) { card in
                            VStack(alignment: .leading, spacing: 8) {
                                HStack(spacing: 8) {
                                    Text(card.word)
                                        .font(.headline)
                                    
                                    PartOfSpeechBadge(category: card.partOfSpeech)
                                    
                                    if card.isLeech {
                                        Text(L("Zor Kelime", "Hard"))
                                            .font(.caption2.weight(.bold))
                                            .foregroundColor(.red)
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(Color.red.opacity(0.12))
                                            .clipShape(Capsule())
                                    }
                                    
                                    Spacer()
                                    
                                    Text("\(L("Sev.", "Lv."))\(card.masteryLevel)/5")
                                        .font(.caption2.weight(.semibold))
                                        .foregroundColor(card.masteryLevel > 0 ? .green : .secondary)
                                    
                                    if card.isKnown {
                                        Image(systemName: "checkmark.circle.fill")
                                            .foregroundColor(.green)
                                    }
                                }
                                
                                Text(card.meaning)
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                                
                                if let collocation = card.collocation, !collocation.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                    HStack(spacing: 4) {
                                        Image(systemName: "link")
                                            .font(.caption2)
                                        Text(collocation)
                                            .font(.caption)
                                    }
                                    .foregroundColor(.primary.opacity(0.75))
                                }
                                
                                if !card.synonyms.isEmpty {
                                    Text("≈ " + card.synonyms.joined(separator: ", "))
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                                
                                if !card.exampleSentence.isEmpty {
                                    Text(card.exampleSentence)
                                        .font(.caption)
                                        .foregroundColor(.gray)
                                        .italic()
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    }
                }
                .navigationTitle(validSet.title)
                .toolbar {
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Button(L("Düzenle", "Edit")) {
                            showingEditSheet = true
                        }
                    }
                }
                .sheet(isPresented: $showingEditSheet) {
                    NavigationStack {
                        EditStudySetView(studySet: validSet)
                    }
                }
            } else {
                Text(L("Çalışma seti bulunamadı.", "Study set not found."))
            }
        }
    }
}

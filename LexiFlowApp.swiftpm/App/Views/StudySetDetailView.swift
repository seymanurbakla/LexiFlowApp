import SwiftUI

struct StudySetDetailView: View {
    @EnvironmentObject var store: StudySetStore
    @EnvironmentObject var languageManager: LanguageManager
    @State private var showingEditSheet = false
    let studySetID: UUID
    
    var set: StudySet? {
        store.studySets.first(where: { $0.id == studySetID })
    }
    
    var body: some View {
        Group {
            if let validSet = set {
                List {
                    Section {
                        NavigationLink(destination: FlashcardSessionView(studySet: validSet, store: store, isShuffled: false)) {
                            Label(L("Çalış", "Study"), systemImage: "rectangle.on.rectangle")
                                .font(.headline)
                        }
                        
                        NavigationLink(destination: TestSetupView(selectedSetIDs: [validSet.id])) {
                            Label(L("Test", "Test"), systemImage: "checkmark.circle")
                                .font(.headline)
                        }
                    }
                    .listRowBackground(Theme.card)
                    
                    Section(header: Text("\(L("Kelimeler", "Words")) (\(validSet.cards.count))")) {
                        ForEach(validSet.cards) { card in
                            VStack(alignment: .leading, spacing: 6) {
                                Text(card.word)
                                    .font(.headline)
                                
                                Text(card.meaning)
                                    .font(.subheadline)
                                
                                if !card.exampleSentence.isEmpty {
                                    Text(card.exampleSentence)
                                        .font(.subheadline)
                                        .foregroundColor(.secondary)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    }
                    .listRowBackground(Theme.card)
                }
                .themedBackground()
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

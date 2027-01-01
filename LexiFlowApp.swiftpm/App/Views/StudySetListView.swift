import SwiftUI

struct StudySetListView: View {
    @EnvironmentObject var store: StudySetStore
    @EnvironmentObject var languageManager: LanguageManager
    @State private var showingEditSheet = false
    @State private var showingReview = false
    // Fixed when the review starts, so the session keeps its words while the count goes down.
    @State private var reviewSet = StudySet(title: "")
    
    var body: some View {
        NavigationStack {
            List {
                let reviewWords = store.reviewWords
                if !reviewWords.isEmpty {
                    Section {
                        Button {
                            reviewSet = StudySet(title: L("Bugünün Tekrarı", "Today's Review"), cards: reviewWords)
                            showingReview = true
                        } label: {
                            Text(L("Bugünün tekrarı: \(reviewWords.count) kelime", "Today's review: \(reviewWords.count) words"))
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6)
                        }
                        .buttonStyle(.borderedProminent)
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                    }
                }
                
                Section {
                    ForEach(Array(store.studySets.enumerated()), id: \.element.id) { index, set in
                        NavigationLink(destination: StudySetDetailView(studySetID: set.id)) {
                            HStack(spacing: 12) {
                                SetTile(number: index + 1)
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(set.title)
                                        .font(.headline)
                                    Text(L("\(set.cards.count) kelime", "\(set.cards.count) words"))
                                        .font(.subheadline)
                                        .foregroundColor(.secondary)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    }
                    .onDelete { indexSet in
                        indexSet.map { store.studySets[$0] }.forEach { store.deleteStudySet($0) }
                    }
                }
                .listRowBackground(Theme.card)
            }
            .themedBackground()
            .navigationTitle(L("Setlerim", "My Sets"))
            .navigationDestination(isPresented: $showingReview) {
                FlashcardSessionView(studySet: reviewSet, store: store, isShuffled: false)
            }
            .onAppear {
                store.refreshPublishedSRSMetrics()
            }
            .toolbar {
                ToolbarItemGroup(placement: .navigationBarTrailing) {
                    Button(action: { showingEditSheet = true }) {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel(L("Yeni Set", "New Set"))
                    
                    NavigationLink(destination: SettingsView()) {
                        Image(systemName: "gearshape")
                    }
                    .accessibilityLabel(L("Ayarlar", "Settings"))
                }
            }
            .sheet(isPresented: $showingEditSheet) {
                NavigationStack {
                    EditStudySetView(studySet: StudySet(title: ""))
                }
            }
        }
    }
}

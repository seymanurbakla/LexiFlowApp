import SwiftUI

/// The only way into a test: choose the words, choose the question type, start.
struct TestSetupView: View {
    @EnvironmentObject var store: StudySetStore
    @EnvironmentObject var languageManager: LanguageManager
    /// Empty means all sets.
    @State private var selectedSetIDs: Set<UUID>
    @State private var mode: QuizMode = .clozeTest
    @State private var showingTest = false
    
    init(selectedSetIDs: Set<UUID> = []) {
        _selectedSetIDs = State(initialValue: selectedSetIDs)
    }
    
    private var chosenSets: [StudySet] {
        store.studySets.filter { selectedSetIDs.contains($0.id) }
    }
    
    private var hasWords: Bool {
        let sets = chosenSets.isEmpty ? store.studySets : chosenSets
        return sets.contains { !$0.cards.isEmpty }
    }
    
    var body: some View {
        List {
            Section(header: Text(L("1. Hangi kelimeler?", "1. Which words?"))) {
                SelectableRow(title: L("Tüm setlerim", "All my sets"), isSelected: chosenSets.isEmpty) {
                    selectedSetIDs = []
                }
                
                NavigationLink(destination: TestSetPickerView(selection: $selectedSetIDs)) {
                    HStack {
                        Text(L("Set seç", "Choose sets"))
                        Spacer()
                        if !chosenSets.isEmpty {
                            Text(chosenSets.count == 1
                                 ? chosenSets[0].title
                                 : L("\(chosenSets.count) set", "\(chosenSets.count) sets"))
                                .foregroundColor(Theme.primary)
                                .lineLimit(1)
                        }
                    }
                }
            }
            .listRowBackground(Theme.card)
            
            Section(header: Text(L("2. Nasıl sorulsun?", "2. Which question type?"))) {
                ForEach(QuizMode.allCases) { item in
                    SelectableRow(title: item.title, isSelected: mode == item) {
                        mode = item
                    }
                }
            }
            .listRowBackground(Theme.card)
            
            Section(footer: Text(hasWords
                                 ? L("Bir testte en fazla 10 soru sorulur.", "A test has up to 10 questions.")
                                 : L("Test için önce bir sete kelime ekle.", "Add words to a set first."))) {
                Button {
                    showingTest = true
                } label: {
                    Text(L("Testi Başlat", "Start Test"))
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                }
                .buttonStyle(.borderedProminent)
                .disabled(!hasWords)
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
            }
            .listRowBackground(Theme.card)
        }
        .themedBackground()
        .navigationTitle(L("Test", "Test"))
        .navigationDestination(isPresented: $showingTest) {
            YDSQuizView(store: store, studySets: chosenSets.isEmpty ? nil : chosenSets, initialMode: mode)
        }
    }
}

private struct TestSetPickerView: View {
    @EnvironmentObject var store: StudySetStore
    @Binding var selection: Set<UUID>
    
    var body: some View {
        List(store.studySets) { set in
            SelectableRow(title: set.title, isSelected: selection.contains(set.id)) {
                if selection.contains(set.id) {
                    selection.remove(set.id)
                } else {
                    selection.insert(set.id)
                }
            }
            .listRowBackground(Theme.card)
        }
        .themedBackground()
        .navigationTitle(L("Set Seç", "Choose Sets"))
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct SelectableRow: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack {
                Text(title)
                    .foregroundColor(.primary)
                Spacer()
                if isSelected {
                    Image(systemName: "checkmark")
                        .foregroundColor(Theme.primary)
                }
            }
        }
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

import SwiftUI

struct MixSetsSelectionView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var store: StudySetStore
    @EnvironmentObject var languageManager: LanguageManager
    @State private var selection = Set<UUID>()
    
    var body: some View {
        NavigationStack {
            List {
                Section(header: Text(L("Test Edilecek Setleri Seç", "Select Sets to Test"))) {
                    ForEach(store.studySets) { set in
                        Button(action: {
                            if selection.contains(set.id) {
                                selection.remove(set.id)
                            } else {
                                selection.insert(set.id)
                            }
                        }) {
                            HStack {
                                VStack(alignment: .leading) {
                                    Text(set.title)
                                        .font(.headline)
                                        .foregroundColor(.primary)
                                    Text("\(set.cards.count) \(L("kelime", "cards"))")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                                
                                Spacer()
                                
                                if selection.contains(set.id) {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundColor(.blue)
                                        .font(.title3)
                                } else {
                                    Image(systemName: "circle")
                                        .foregroundColor(.gray)
                                        .font(.title3)
                                }
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                }
            }
            .navigationTitle(L("Set Seç ve Test Et", "Select Sets & Test"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L("İptal", "Cancel")) { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(selection.count == store.studySets.count ? L("Temizle", "Clear") : L("Tümü", "Select All")) {
                        if selection.count == store.studySets.count {
                            selection.removeAll()
                        } else {
                            selection = Set(store.studySets.map { $0.id })
                        }
                    }
                }
            }
            .safeAreaInset(edge: .bottom) {
                if !selection.isEmpty {
                    let selectedSets = store.studySets.filter { selection.contains($0.id) }
                    HStack(spacing: 10) {
                        NavigationLink(destination: YDSQuizView(store: store, studySets: selectedSets)) {
                            Text(L("YDS Testi Başlat", "Start YDS Quiz"))
                                .fontWeight(.bold)
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.indigo)
                                .cornerRadius(10)
                        }
                        
                        NavigationLink(destination: TestSessionView(studySets: selectedSets, store: store, isHardMode: true)) {
                            Text(L("Yapay Zeka Testi", "AI Hard Quiz"))
                                .fontWeight(.bold)
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.purple)
                                .cornerRadius(10)
                        }
                    }
                    .padding(.horizontal)
                    .shadow(radius: 5)
                    .padding(.bottom, 20)
                } else {
                    Text(L("En az 1 set seçin.", "Select at least 1 set."))
                        .foregroundColor(.secondary)
                        .padding()
                }
            }
        }
    }
}

import SwiftUI

struct EditStudySetView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var store: StudySetStore
    @EnvironmentObject var languageManager: LanguageManager
    
    @State var studySet: StudySet
    @State private var generatingCardID: UUID? = nil
    
    var body: some View {
        Form {
            Section(header: Text(L("Başlık", "Title"))) {
                TextField(L("Set Başlığı", "Title"), text: $studySet.title)
            }
            .listRowBackground(Theme.card)
            
            Section(header: Text("\(L("Kelimeler", "Words")) (\(studySet.cards.count))")) {
                ForEach($studySet.cards) { $card in
                    VStack(alignment: .leading, spacing: 16) {
                        
                        // Word Input & Category Picker
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text("\(position(of: card)). \(L("KELİME", "WORD"))")
                                    .font(.subheadline.bold())
                                    .foregroundColor(Theme.primary)
                                Spacer()
                                HStack(spacing: 4) {
                                    Text(L("Kategori:", "Category:"))
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                    Picker(L("Kategori", "Category"), selection: $card.partOfSpeech) {
                                        ForEach(WordCategory.allCases, id: \.self) { category in
                                            Text(category.displayName).tag(category)
                                        }
                                    }
                                    .pickerStyle(.menu)
                                    .labelsHidden()
                                }
                                .padding(.horizontal, 8)
                                .padding(.vertical, 2)
                                .background(Theme.primarySoft)
                                .cornerRadius(6)
                            }
                            
                            TextField(L("Kelime girin (örn. Mitigate)", "Enter word (e.g. Obfuscate)"), text: $card.word)
                                .font(.body)
                                .padding(12)
                                .background(Color(UIColor.secondarySystemFill))
                                .cornerRadius(8)
                        }
                        
                        // Meaning Input
                        VStack(alignment: .leading, spacing: 6) {
                            Text(L("ANLAM", "MEANING")).font(.caption).foregroundColor(.secondary).bold()
                            TextField(L("Türkçe anlamı veya tanım", "Translation or definition"), text: $card.meaning)
                                .font(.body)
                                .padding(12)
                                .background(Color(UIColor.secondarySystemFill))
                                .cornerRadius(8)
                        }
                        
                        // Synonyms Input
                        VStack(alignment: .leading, spacing: 6) {
                            Text(L("EŞ ANLAMLILAR (VİRGÜLLE AYIRIN)", "SYNONYMS (COMMA SEPARATED)")).font(.caption).foregroundColor(.secondary).bold()
                            TextField(L("örn. alleviate, ease, diminish", "e.g. alleviate, ease, diminish"), text: synonymsBinding(for: $card))
                                .font(.body)
                                .padding(12)
                                .background(Color(UIColor.secondarySystemFill))
                                .cornerRadius(8)
                        }
                        
                        // Collocation Input
                        VStack(alignment: .leading, spacing: 6) {
                            Text(L("KALIP / KULLANIM (İSTEĞE BAĞLI)", "COLLOCATION (OPTIONAL)")).font(.caption).foregroundColor(.secondary).bold()
                            TextField(L("örn. play a crucial role in", "e.g. play a crucial role in"), text: collocationBinding(for: $card))
                                .font(.body)
                                .padding(12)
                                .background(Color(UIColor.secondarySystemFill))
                                .cornerRadius(8)
                        }
                        
                        // Example Sentence Input
                        VStack(alignment: .leading, spacing: 6) {
                            Text(L("ÖRNEK CÜMLE", "EXAMPLE SENTENCE")).font(.caption).foregroundColor(.secondary).bold()
                            
                            HStack(alignment: .top, spacing: 8) {
                                TextField(L("İsteğe bağlı örnek cümle", "Optional example sentence"), text: $card.exampleSentence, axis: .vertical)
                                    .font(.body)
                                    .padding(12)
                                    .background(Color(UIColor.secondarySystemFill))
                                    .cornerRadius(8)
                                    .lineLimit(3...8)
                                
                                if !card.word.isEmpty {
                                    Button(action: {
                                        generateSentence(for: $card)
                                    }) {
                                        if generatingCardID == card.id {
                                            ProgressView()
                                                .frame(width: 46, height: 46)
                                                .background(Theme.highlight.opacity(0.3))
                                                .cornerRadius(8)
                                        } else {
                                            VStack(spacing: 2) {
                                                Image(systemName: "sparkles")
                                                    .font(.system(size: 14, weight: .bold))
                                                Text("AI")
                                                    .font(.system(size: 10, weight: .bold))
                                            }
                                            .foregroundColor(Theme.onHighlight)
                                            .frame(width: 46, height: 46)
                                            .background(Theme.highlight)
                                            .cornerRadius(8)
                                        }
                                    }
                                    .buttonStyle(BorderlessButtonStyle())
                                    .disabled(generatingCardID == card.id)
                                }
                            }
                        }
                    }
                    .padding(.vertical, 8)
                }
                .onDelete { indexSet in
                    studySet.cards.remove(atOffsets: indexSet)
                }
                
                Button(action: {
                    studySet.cards.append(Word(word: "", meaning: ""))
                }) {
                    Label(L("Kelime Ekle", "Add Card"), systemImage: "plus.circle.fill")
                }
            }
            .listRowBackground(Theme.card)
        }
        .themedBackground()
        .navigationTitle(studySet.title.isEmpty ? L("Yeni Çalışma Seti", "New Study Set") : L("Seti Düzenle", "Edit Study Set"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button(L("İptal", "Cancel")) { dismiss() }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button(L("Kaydet", "Save")) {
                    saveSet()
                    dismiss()
                }
                .disabled(studySet.title.isEmpty || studySet.cards.isEmpty)
            }
        }
    }
    
    /// 1-based place of the word in the set, shown so long lists are easy to follow.
    private func position(of card: Word) -> Int {
        (studySet.cards.firstIndex { $0.id == card.id } ?? 0) + 1
    }
    
    private func synonymsBinding(for cardBinding: Binding<Word>) -> Binding<String> {
        Binding<String>(
            get: {
                cardBinding.wrappedValue.synonyms.joined(separator: ", ")
            },
            set: { newValue in
                let parts = newValue
                    .split(separator: ",")
                    .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                    .filter { !$0.isEmpty }
                cardBinding.wrappedValue.synonyms = parts
            }
        )
    }
    
    private func collocationBinding(for cardBinding: Binding<Word>) -> Binding<String> {
        Binding<String>(
            get: {
                cardBinding.wrappedValue.collocation ?? ""
            },
            set: { newValue in
                let trimmed = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
                cardBinding.wrappedValue.collocation = trimmed.isEmpty ? nil : newValue
            }
        )
    }
    
    private func saveSet() {
        if store.studySets.contains(where: { $0.id == studySet.id }) {
            store.updateStudySet(studySet)
        } else {
            store.addStudySet(studySet)
        }
    }
    
    private func generateSentence(for cardBinding: Binding<Word>) {
        let cardID = cardBinding.wrappedValue.id
        let word = cardBinding.wrappedValue.word
        generatingCardID = cardID
        
        Task {
            do {
                let sentence = try await AIManager.shared.generateExampleSentence(for: word)
                await MainActor.run {
                    cardBinding.wrappedValue.exampleSentence = sentence
                    generatingCardID = nil
                }
            } catch {
                await MainActor.run {
                    cardBinding.wrappedValue.exampleSentence = "AI Hata: \(error.localizedDescription)"
                    generatingCardID = nil
                }
            }
        }
    }
}

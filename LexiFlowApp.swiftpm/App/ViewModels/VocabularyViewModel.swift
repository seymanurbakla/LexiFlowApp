import Foundation
import Combine

class VocabularyViewModel: ObservableObject {
    @Published var words: [Word] = [] {
        didSet {
            refreshSRSMetrics()
            saveProgress()
        }
    }
    
    @Published private(set) var dueWordsCount: Int = 0
    @Published private(set) var leechWords: [Word] = []
    
    var dueWords: [Word] {
        SRSEngine.getDueWords(from: words)
    }
    
    private let storageFileName = "vocabulary_words_progress.json"
    private let userDefaultsKey = "lexiflow_vocabulary_srs_progress"
    private weak var store: StudySetStore?
    private var isDataUnreadable = false
    private var cancellables = Set<AnyCancellable>()
    
    init(store: StudySetStore? = nil) {
        self.store = store
        
        if let store = store {
            self.words = store.allWords
            refreshSRSMetrics()
            
            store.$studySets
                .receive(on: RunLoop.main)
                .sink { [weak self] sets in
                    guard let self = self else { return }
                    let flattened = sets.flatMap { $0.cards }
                    if self.words != flattened {
                        self.words = flattened
                    }
                }
                .store(in: &cancellables)
        } else {
            loadProgress()
            refreshSRSMetrics()
        }
    }
    
    func refreshSRSMetrics() {
        dueWordsCount = SRSEngine.getDueWords(from: words).count
        leechWords = words
            .filter { $0.isLeech }
            .sorted { $0.wrongCount > $1.wrongCount }
    }
    
    func markKnown(_ word: Word) {
        var updated = word
        SRSEngine.markAsKnown(&updated)
        applyUpdate(updated)
    }
    
    func markUnknown(_ word: Word) {
        var updated = word
        SRSEngine.markAsUnknown(&updated)
        applyUpdate(updated)
    }
    
    private func applyUpdate(_ updatedWord: Word) {
        if let index = words.firstIndex(where: { $0.id == updatedWord.id }) {
            words[index] = updatedWord
        }
        store?.updateWord(updatedWord)
        saveProgress()
        refreshSRSMetrics()
    }
    
    // MARK: - Local Persistence (FileManager + UserDefaults)
    
    func saveProgress() {
        // Never write over a file that could not be read.
        guard !isDataUnreadable else { return }
        StorageManager.shared.save(words, to: storageFileName)
        
        var srsSnapshot: [String: WordSRSProgress] = [:]
        for word in words {
            srsSnapshot[word.id.uuidString] = WordSRSProgress(
                masteryLevel: word.masteryLevel,
                nextReviewDate: word.nextReviewDate,
                wrongCount: word.wrongCount,
                isKnown: word.isKnown
            )
        }
        if let encoded = try? JSONEncoder().encode(srsSnapshot) {
            UserDefaults.standard.set(encoded, forKey: userDefaultsKey)
        }
    }
    
    func loadProgress() {
        isDataUnreadable = false
        switch StorageManager.shared.load([Word].self, from: storageFileName) {
        case .loaded(var loadedWords):
            if let data = UserDefaults.standard.data(forKey: userDefaultsKey),
               let snapshot = try? JSONDecoder().decode([String: WordSRSProgress].self, from: data) {
                for index in loadedWords.indices {
                    let key = loadedWords[index].id.uuidString
                    if let record = snapshot[key] {
                        loadedWords[index].masteryLevel = record.masteryLevel
                        loadedWords[index].nextReviewDate = record.nextReviewDate
                        loadedWords[index].wrongCount = record.wrongCount
                        loadedWords[index].isKnown = record.isKnown
                    }
                }
            }
            self.words = loadedWords
        case .unreadable:
            isDataUnreadable = true
        case .missing:
            if case .loaded(let storeSets) = StorageManager.shared.load([StudySet].self, from: "lexiflow_data.json") {
                self.words = storeSets.flatMap { $0.cards }
            }
        }
    }
}

import Foundation
import SwiftUI

struct WordSRSProgress: Codable, Equatable {
    var masteryLevel: Int
    var nextReviewDate: Date
    var wrongCount: Int
    var isKnown: Bool
}

class StudySetStore: ObservableObject {
    @Published var studySets: [StudySet] = [] {
        didSet {
            refreshPublishedSRSMetrics()
            saveToLocal()
        }
    }
    
    @Published private(set) var dueWordsCount: Int = 0
    @Published private(set) var leechWords: [Word] = []
    
    /// True while the saved file exists but could not be read. Nothing is written to disk in this state.
    @Published private(set) var isDataUnreadable = false
    
    private let fileName = "lexiflow_data.json"
    private let srsProgressDefaultsKey = "lexiflow_srs_progress_v1"
    
    var allWords: [Word] {
        studySets.flatMap { $0.cards }
    }
    
    var dueWords: [Word] {
        SRSEngine.getDueWords(from: allWords)
    }
    
    private let storage: StorageManager
    private let defaults: UserDefaults
    
    init(storage: StorageManager = .shared, defaults: UserDefaults = .standard) {
        self.storage = storage
        self.defaults = defaults
        loadFromLocal()
        refreshPublishedSRSMetrics()
    }
    
    /// Adds the sample sets next to the user's own sets. Samples that are already in the list are skipped.
    func loadSampleTestData() {
        let existingTitles = Set(studySets.map(\.title))
        studySets += Self.makeSampleStudySets().filter { !existingTitles.contains($0.title) }
    }
    
    // MARK: - Recovery from an unreadable file
    
    func retryLoading() {
        guard isDataUnreadable else { return }
        loadFromLocal()
    }
    
    /// Keeps the unreadable file under another name and starts again with the sample sets.
    /// Returns false, changing nothing, if the old file could not be kept.
    @discardableResult
    func startFreshKeepingBackup() -> Bool {
        guard isDataUnreadable else { return false }
        do {
            try storage.setAside(filename: fileName)
        } catch {
            print("StudySetStore: Failed to set aside unreadable file: \(error.localizedDescription)")
            return false
        }
        loadFromLocal()
        return true
    }
    
    static func makeSampleStudySets() -> [StudySet] {
        let now = Date()
        let futureDate3Days = Calendar.current.date(byAdding: .day, value: 3, to: now) ?? now
        let futureDate14Days = Calendar.current.date(byAdding: .day, value: 14, to: now) ?? now
        let futureDate30Days = Calendar.current.date(byAdding: .day, value: 30, to: now) ?? now
        
        return [
            StudySet(title: "YDS Essential Vocabulary", cards: [
                Word(
                    word: "Mitigate",
                    meaning: "Hafifletmek, azaltmak, yatıştırmak",
                    exampleSentence: "Governments must take action to mitigate the effects of climate change. (Hükümetler iklim değişikliğinin etkilerini hafifletmek için harekete geçmelidir.)",
                    isKnown: true,
                    partOfSpeech: .verb,
                    synonyms: ["alleviate", "ease", "diminish"],
                    collocation: "mitigate the effects / risk",
                    masteryLevel: 4,
                    nextReviewDate: futureDate14Days,
                    wrongCount: 0
                ),
                Word(
                    word: "Crucial",
                    meaning: "Çok önemli, kritik, hayati",
                    exampleSentence: "Early diagnosis plays a crucial role in treating the disease. (Erken teşhis hastalığın tedavisinde kritik bir rol oynar.)",
                    isKnown: true,
                    partOfSpeech: .adjective,
                    synonyms: ["vital", "critical", "pivotal"],
                    collocation: "play a crucial role in",
                    masteryLevel: 5,
                    nextReviewDate: futureDate30Days,
                    wrongCount: 0
                ),
                Word(
                    word: "Bring about",
                    meaning: "Sebep olmak, yol açmak, beraberinde getirmek",
                    exampleSentence: "Technological advances have brought about significant social changes. (Teknolojik gelişmeler önemli sosyal değişimlere yol açtı.)",
                    isKnown: true,
                    partOfSpeech: .phrasalVerb,
                    synonyms: ["cause", "lead to", "give rise to"],
                    collocation: "bring about change",
                    masteryLevel: 2,
                    nextReviewDate: futureDate3Days,
                    wrongCount: 1
                ),
                Word(
                    word: "Discrepancy",
                    meaning: "Tutarsızlık, çelişki, farklılık",
                    exampleSentence: "There is a major discrepancy between the two financial reports. (İki mali rapor arasında büyük bir tutarsızlık var.)",
                    isKnown: false,
                    partOfSpeech: .noun,
                    synonyms: ["inconsistency", "disparity", "difference"],
                    collocation: "discrepancy between",
                    masteryLevel: 0,
                    nextReviewDate: now,
                    wrongCount: 4
                ),
                Word(
                    word: "Substantially",
                    meaning: "Önemli ölçüde, büyük oranda",
                    exampleSentence: "Renewable energy production has increased substantially over the last decade. (Yenilenebilir enerji üretimi son on yılda önemli ölçüde arttı.)",
                    isKnown: true,
                    partOfSpeech: .adverb,
                    synonyms: ["considerably", "significantly", "greatly"],
                    collocation: "increase substantially",
                    masteryLevel: 3,
                    nextReviewDate: futureDate3Days,
                    wrongCount: 0
                ),
                Word(
                    word: "Whereas",
                    meaning: "-iken, oysa, halbuki",
                    exampleSentence: "Some species adapt quickly to environmental changes, whereas others face extinction. (Bazı türler çevresel değişimlere hızla uyum sağlarken diğerleri yok olma tehlikesiyle karşılaşır.)",
                    isKnown: false,
                    partOfSpeech: .conjunction,
                    synonyms: ["while", "whilst"],
                    collocation: "whereas others",
                    masteryLevel: 0,
                    nextReviewDate: now,
                    wrongCount: 1
                ),
                Word(
                    word: "Prior to",
                    meaning: "-den önce, öncesinde",
                    exampleSentence: "All passengers must complete security screening prior to boarding the aircraft. (Tüm yolcular uçağa binmeden önce güvenlik taramasını tamamlamalıdır.)",
                    isKnown: true,
                    partOfSpeech: .preposition,
                    synonyms: ["before", "preceding", "ahead of"],
                    collocation: "prior to + noun/V-ing",
                    masteryLevel: 4,
                    nextReviewDate: futureDate14Days,
                    wrongCount: 0
                )
            ]),
            StudySet(title: "YDS Academic Verbs & Connectors", cards: [
                Word(
                    word: "Undermine",
                    meaning: "Zayıflatmak, baltalamak, altını oymak",
                    exampleSentence: "Constant criticism can undermine a student's confidence. (Sürekli eleştiri bir öğrencinin özgüvenini zayıflatabilir.)",
                    isKnown: false,
                    partOfSpeech: .verb,
                    synonyms: ["weaken", "sabotage", "erode"],
                    collocation: "undermine confidence / authority",
                    masteryLevel: 0,
                    nextReviewDate: now,
                    wrongCount: 3
                ),
                Word(
                    word: "Exacerbate",
                    meaning: "Kötüleştirmek, daha da şiddetlendirmek",
                    exampleSentence: "Rising inflation will further exacerbate economic inequality. (Artan enflasyon ekonomik eşitsizliği daha da kötüleştirecektir.)",
                    isKnown: false,
                    partOfSpeech: .verb,
                    synonyms: ["worsen", "aggravate", "intensify"],
                    collocation: "exacerbate the problem / crisis",
                    masteryLevel: 0,
                    nextReviewDate: now,
                    wrongCount: 5
                ),
                Word(
                    word: "Inevitable",
                    meaning: "Kaçınılmaz, önlenemez",
                    exampleSentence: "Technological disruption has become an inevitable part of modern business. (Teknolojik dönüşüm modern iş dünyasının kaçınılmaz bir parçası haline geldi.)",
                    isKnown: true,
                    partOfSpeech: .adjective,
                    synonyms: ["unavoidable", "inescapable", "certain"],
                    collocation: "inevitable consequence",
                    masteryLevel: 2,
                    nextReviewDate: futureDate3Days,
                    wrongCount: 0
                ),
                Word(
                    word: "Nevertheless",
                    meaning: "Yine de, buna rağmen, bununla birlikte",
                    exampleSentence: "The task was challenging; nevertheless, the team completed it on time. (Görev zorluydu; buna rağmen ekip zamanında tamamladı.)",
                    isKnown: true,
                    partOfSpeech: .conjunction,
                    synonyms: ["nonetheless", "however", "yet"],
                    collocation: "nevertheless + clause",
                    masteryLevel: 4,
                    nextReviewDate: futureDate14Days,
                    wrongCount: 0
                ),
                Word(
                    word: "Stem from",
                    meaning: "-den kaynaklanmak, -den ileri gelmek",
                    exampleSentence: "Many sleep disorders stem from chronic stress. (Birçok uyku bozukluğu kronik stresten kaynaklanır.)",
                    isKnown: false,
                    partOfSpeech: .phrasalVerb,
                    synonyms: ["arise from", "originate from", "result from"],
                    collocation: "stem from a lack of",
                    masteryLevel: 0,
                    nextReviewDate: now,
                    wrongCount: 2
                ),
                Word(
                    word: "Regardless of",
                    meaning: "-e bakılmaksızın, dikkate almaksızın",
                    exampleSentence: "Everyone has equal rights regardless of their background. (Herkes geçmişine bakılmaksızın eşit haklara sahiptir.)",
                    isKnown: true,
                    partOfSpeech: .preposition,
                    synonyms: ["irrespective of", "despite"],
                    collocation: "regardless of age / cost",
                    masteryLevel: 3,
                    nextReviewDate: futureDate3Days,
                    wrongCount: 0
                )
            ]),
            StudySet(title: "YDS Phrasal Verbs & Prepositions", cards: [
                Word(
                    word: "Account for",
                    meaning: "Açıklamak; (oran olarak) oluşturmak",
                    exampleSentence: "Renewable sources now account for nearly half of the country's electricity. (Yenilenebilir kaynaklar artık ülkenin elektriğinin neredeyse yarısını oluşturuyor.)",
                    isKnown: false,
                    partOfSpeech: .phrasalVerb,
                    synonyms: ["explain", "constitute", "make up"],
                    collocation: "account for a large share",
                    masteryLevel: 0,
                    nextReviewDate: now,
                    wrongCount: 3
                ),
                Word(
                    word: "Rule out",
                    meaning: "Göz ardı etmek, ihtimal dışı bırakmak",
                    exampleSentence: "Doctors cannot rule out the possibility of a viral infection. (Doktorlar viral enfeksiyon ihtimalini göz ardı edemiyor.)",
                    isKnown: true,
                    partOfSpeech: .phrasalVerb,
                    synonyms: ["exclude", "eliminate", "dismiss"],
                    collocation: "rule out the possibility",
                    masteryLevel: 2,
                    nextReviewDate: futureDate3Days,
                    wrongCount: 0
                ),
                Word(
                    word: "Cope with",
                    meaning: "Başa çıkmak, üstesinden gelmek",
                    exampleSentence: "Small businesses struggle to cope with rising energy costs. (Küçük işletmeler artan enerji maliyetleriyle başa çıkmakta zorlanıyor.)",
                    isKnown: true,
                    partOfSpeech: .phrasalVerb,
                    synonyms: ["deal with", "handle", "manage"],
                    collocation: "cope with stress / challenges",
                    masteryLevel: 5,
                    nextReviewDate: futureDate30Days,
                    wrongCount: 0
                ),
                Word(
                    word: "In terms of",
                    meaning: "Açısından, bakımından",
                    exampleSentence: "The two cities are quite similar in terms of population density. (İki şehir nüfus yoğunluğu açısından oldukça benzerdir.)",
                    isKnown: false,
                    partOfSpeech: .preposition,
                    synonyms: ["regarding", "concerning", "with respect to"],
                    collocation: "in terms of quality / cost",
                    masteryLevel: 0,
                    nextReviewDate: now,
                    wrongCount: 0
                ),
                Word(
                    word: "Owing to",
                    meaning: "-den dolayı, yüzünden",
                    exampleSentence: "The flight was delayed owing to severe weather conditions. (Uçuş şiddetli hava koşulları nedeniyle ertelendi.)",
                    isKnown: true,
                    partOfSpeech: .preposition,
                    synonyms: ["because of", "due to", "on account of"],
                    collocation: "owing to + noun",
                    masteryLevel: 1,
                    nextReviewDate: now,
                    wrongCount: 1
                )
            ]),
            StudySet(title: "YDS Academic Nouns & Adjectives", cards: [
                Word(
                    word: "Ambiguity",
                    meaning: "Belirsizlik, müphemlik, iki anlamlılık",
                    exampleSentence: "The contract was rewritten to eliminate any legal ambiguity. (Sözleşme her türlü hukuki belirsizliği ortadan kaldırmak için yeniden yazıldı.)",
                    isKnown: false,
                    partOfSpeech: .noun,
                    synonyms: ["uncertainty", "vagueness", "obscurity"],
                    collocation: "eliminate ambiguity",
                    masteryLevel: 0,
                    nextReviewDate: now,
                    wrongCount: 3
                ),
                Word(
                    word: "Incentive",
                    meaning: "Teşvik, güdü, özendirici unsur",
                    exampleSentence: "Tax breaks provide a strong incentive for companies to invest in green tech. (Vergi indirimleri şirketlere yeşil teknolojiye yatırım yapmaları için güçlü bir teşvik sağlar.)",
                    isKnown: true,
                    partOfSpeech: .noun,
                    synonyms: ["motivation", "stimulus", "encouragement"],
                    collocation: "financial incentive",
                    masteryLevel: 4,
                    nextReviewDate: futureDate14Days,
                    wrongCount: 0
                ),
                Word(
                    word: "Detrimental",
                    meaning: "Zararlı, yıkıcı, olumsuz etkili",
                    exampleSentence: "Excessive screen time can have a detrimental effect on sleep quality. (Aşırı ekran süresi uyku kalitesi üzerinde zararlı bir etkiye sahip olabilir.)",
                    isKnown: false,
                    partOfSpeech: .adjective,
                    synonyms: ["harmful", "damaging", "adverse"],
                    collocation: "detrimental effect / impact",
                    masteryLevel: 1,
                    nextReviewDate: now,
                    wrongCount: 2
                ),
                Word(
                    word: "Plausible",
                    meaning: "Makul, akla yatkın, inandırıcı",
                    exampleSentence: "The researcher offered a plausible explanation for the unexpected results. (Araştırmacı beklenmedik sonuçlar için makul bir açıklama sundu.)",
                    isKnown: true,
                    partOfSpeech: .adjective,
                    synonyms: ["believable", "credible", "reasonable"],
                    collocation: "plausible explanation",
                    masteryLevel: 2,
                    nextReviewDate: futureDate3Days,
                    wrongCount: 0
                ),
                Word(
                    word: "Inadvertently",
                    meaning: "İstemeden, farkında olmadan, kazara",
                    exampleSentence: "The journalist inadvertently revealed the confidential source in her report. (Gazeteci raporunda gizli kaynağı farkında olmadan açığa çıkardı.)",
                    isKnown: false,
                    partOfSpeech: .adverb,
                    synonyms: ["unintentionally", "accidentally", "unwittingly"],
                    collocation: "inadvertently cause / reveal",
                    masteryLevel: 0,
                    nextReviewDate: now,
                    wrongCount: 4
                )
            ])
        ]
    }
    
    func refreshPublishedSRSMetrics() {
        let words = allWords
        dueWordsCount = SRSEngine.getDueWords(from: words).count
        leechWords = words
            .filter { $0.isLeech }
            .sorted { lhs, rhs in
                if lhs.wrongCount != rhs.wrongCount {
                    return lhs.wrongCount > rhs.wrongCount
                }
                return lhs.word.localizedCaseInsensitiveCompare(rhs.word) == .orderedAscending
            }
    }
    
    private func saveToLocal() {
        guard !isDataUnreadable else { return }
        storage.save(studySets, to: fileName)
        saveSRSProgressToUserDefaults()
    }
    
    private func loadFromLocal() {
        switch storage.load([StudySet].self, from: fileName) {
        case .missing:
            // Only a real first launch gets the samples. An empty saved list means the user deleted them.
            isDataUnreadable = false
            studySets = Self.makeSampleStudySets()
        case .unreadable:
            isDataUnreadable = true
        case .loaded(var loadedSets):
            isDataUnreadable = false
            let srsMap = loadSRSProgressFromUserDefaults()
            if !srsMap.isEmpty {
                for setIndex in loadedSets.indices {
                    for cardIndex in loadedSets[setIndex].cards.indices {
                        let cardID = loadedSets[setIndex].cards[cardIndex].id.uuidString
                        if let progress = srsMap[cardID] {
                            // Ensure UserDefaults SRS progress is merged if needed
                            if loadedSets[setIndex].cards[cardIndex].masteryLevel == 0 &&
                               loadedSets[setIndex].cards[cardIndex].wrongCount == 0 &&
                               (progress.masteryLevel > 0 || progress.wrongCount > 0) {
                                loadedSets[setIndex].cards[cardIndex].masteryLevel = progress.masteryLevel
                                loadedSets[setIndex].cards[cardIndex].nextReviewDate = progress.nextReviewDate
                                loadedSets[setIndex].cards[cardIndex].wrongCount = progress.wrongCount
                                loadedSets[setIndex].cards[cardIndex].isKnown = progress.isKnown
                            }
                        }
                    }
                }
            }
            studySets = loadedSets
        }
    }
    
    private func saveSRSProgressToUserDefaults() {
        var progressMap: [String: WordSRSProgress] = [:]
        for word in allWords {
            progressMap[word.id.uuidString] = WordSRSProgress(
                masteryLevel: word.masteryLevel,
                nextReviewDate: word.nextReviewDate,
                wrongCount: word.wrongCount,
                isKnown: word.isKnown
            )
        }
        if let data = try? JSONEncoder().encode(progressMap) {
            defaults.set(data, forKey: srsProgressDefaultsKey)
        }
    }
    
    private func loadSRSProgressFromUserDefaults() -> [String: WordSRSProgress] {
        guard let data = defaults.data(forKey: srsProgressDefaultsKey),
              let map = try? JSONDecoder().decode([String: WordSRSProgress].self, from: data) else {
            return [:]
        }
        return map
    }
    
    func addStudySet(_ set: StudySet) {
        studySets.append(set)
    }
    
    func updateStudySet(_ updatedSet: StudySet) {
        if let index = studySets.firstIndex(where: { $0.id == updatedSet.id }) {
            studySets[index] = updatedSet
        }
    }
    
    func deleteStudySet(_ set: StudySet) {
        studySets.removeAll { $0.id == set.id }
    }
    
    func updateFlashcard(_ card: Word, in setID: UUID) {
        if let setIndex = studySets.firstIndex(where: { $0.id == setID }),
           let cardIndex = studySets[setIndex].cards.firstIndex(where: { $0.id == card.id }) {
            studySets[setIndex].cards[cardIndex] = card
            refreshPublishedSRSMetrics()
            self.objectWillChange.send()
            saveToLocal()
            return
        }
        
        // Fallback: locate the card by its ID across all study sets (e.g. during mixed or daily due sessions)
        updateWord(card)
    }
    
    func updateWord(_ word: Word) {
        for setIndex in studySets.indices {
            if let cardIndex = studySets[setIndex].cards.firstIndex(where: { $0.id == word.id }) {
                studySets[setIndex].cards[cardIndex] = word
                refreshPublishedSRSMetrics()
                self.objectWillChange.send()
                saveToLocal()
                return
            }
        }
    }
    
    func resetFlashcardProgress(for setID: UUID) {
        if let setIndex = studySets.firstIndex(where: { $0.id == setID }) {
            let now = Date()
            for i in 0..<studySets[setIndex].cards.count {
                studySets[setIndex].cards[i].isKnown = false
                studySets[setIndex].cards[i].masteryLevel = 0
                studySets[setIndex].cards[i].wrongCount = 0
                studySets[setIndex].cards[i].nextReviewDate = now
            }
            refreshPublishedSRSMetrics()
            self.objectWillChange.send()
            saveToLocal()
        }
    }
    
    // MARK: - Export / Import
    
    func getExportURL() -> URL? {
        let tempFile = FileManager.default.temporaryDirectory.appendingPathComponent("LexiFlow_Backup.json")
        do {
            let data = try JSONEncoder().encode(studySets)
            try data.write(to: tempFile, options: .atomicWrite)
            return tempFile
        } catch {
            print("Export error: \(error)")
            return nil
        }
    }
    
    func importData(from url: URL) {
        let isAccessing = url.startAccessingSecurityScopedResource()
        defer {
            if isAccessing {
                url.stopAccessingSecurityScopedResource()
            }
        }
        
        do {
            let data = try Data(contentsOf: url)
            let importedSets = try JSONDecoder().decode([StudySet].self, from: data)
            DispatchQueue.main.async {
                var currentSets = self.studySets
                for newSet in importedSets {
                    if let index = currentSets.firstIndex(where: { $0.id == newSet.id }) {
                        currentSets[index] = newSet
                    } else {
                        currentSets.append(newSet)
                    }
                }
                self.studySets = currentSets
            }
        } catch {
            print("Import failed: \(error)")
        }
    }
}

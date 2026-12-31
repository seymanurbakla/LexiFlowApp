import Foundation

enum WordCategory: String, Codable, CaseIterable, Equatable {
    case verb
    case noun
    case adjective
    case adverb
    case phrasalVerb
    case conjunction
    case preposition
    
    var displayName: String {
        switch self {
        case .verb: return L("Fiil", "Verb")
        case .noun: return L("İsim", "Noun")
        case .adjective: return L("Sıfat", "Adjective")
        case .adverb: return L("Zarf", "Adverb")
        case .phrasalVerb: return L("Öbek Fiil", "Phrasal Verb")
        case .conjunction: return L("Bağlaç", "Conjunction")
        case .preposition: return L("Edat", "Preposition")
        }
    }
    
    var shortLabel: String {
        switch self {
        case .verb: return "v."
        case .noun: return "n."
        case .adjective: return "adj."
        case .adverb: return "adv."
        case .phrasalVerb: return "phr. v."
        case .conjunction: return "conj."
        case .preposition: return "prep."
        }
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let rawValue = (try? container.decode(String.self))?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "noun"
        
        if let exact = WordCategory(rawValue: rawValue) {
            self = exact
            return
        }
        
        switch rawValue.lowercased() {
        case "verb", "v", "v.":
            self = .verb
        case "noun", "n", "n.":
            self = .noun
        case "adjective", "adj", "adj.":
            self = .adjective
        case "adverb", "adv", "adv.":
            self = .adverb
        case "phrasalverb", "phrasal_verb", "phrasal verb", "phr. v.", "phr":
            self = .phrasalVerb
        case "conjunction", "conj", "conj.":
            self = .conjunction
        case "preposition", "prep", "prep.":
            self = .preposition
        default:
            self = .noun
        }
    }
}

struct Word: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var word: String
    var meaning: String
    var exampleSentence: String
    
    /// Tracks if the user "knows" this card in a basic session or SRS state.
    var isKnown: Bool = false
    
    // MARK: - YDS Focused Fields
    var partOfSpeech: WordCategory
    var synonyms: [String]
    var collocation: String?
    
    // MARK: - Spaced Repetition (SRS) Fields
    var masteryLevel: Int
    var nextReviewDate: Date
    var wrongCount: Int
    
    var isLeech: Bool {
        wrongCount >= 3
    }
    
    /// Convenience alias for `word` (English headword) used by YDS quiz generators.
    var english: String {
        get { word }
        set { word = newValue }
    }
    
    /// Convenience alias for `meaning` (Turkish meaning) used by YDS quiz generators.
    var turkish: String {
        get { meaning }
        set { meaning = newValue }
    }
    
    enum CodingKeys: String, CodingKey {
        case id
        case word
        case meaning
        case exampleSentence
        case isKnown
        case partOfSpeech
        case synonyms
        case collocation
        case masteryLevel
        case nextReviewDate
        case wrongCount
    }
    
    init(
        id: UUID = UUID(),
        word: String,
        meaning: String,
        exampleSentence: String = "",
        isKnown: Bool = false,
        partOfSpeech: WordCategory = .noun,
        synonyms: [String] = [],
        collocation: String? = nil,
        masteryLevel: Int = 0,
        nextReviewDate: Date = Date(),
        wrongCount: Int = 0
    ) {
        self.id = id
        self.word = word
        self.meaning = meaning
        self.exampleSentence = exampleSentence
        self.isKnown = isKnown
        self.partOfSpeech = partOfSpeech
        self.synonyms = synonyms
        self.collocation = collocation
        self.masteryLevel = min(max(masteryLevel, 0), 5)
        self.nextReviewDate = nextReviewDate
        self.wrongCount = max(wrongCount, 0)
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        self.id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        self.word = try container.decodeIfPresent(String.self, forKey: .word) ?? ""
        self.meaning = try container.decodeIfPresent(String.self, forKey: .meaning) ?? ""
        self.exampleSentence = try container.decodeIfPresent(String.self, forKey: .exampleSentence) ?? ""
        
        let decodedIsKnown = try container.decodeIfPresent(Bool.self, forKey: .isKnown)
        let decodedMastery = try container.decodeIfPresent(Int.self, forKey: .masteryLevel)
        
        let resolvedMastery = min(max(decodedMastery ?? ((decodedIsKnown == true) ? 1 : 0), 0), 5)
        self.masteryLevel = resolvedMastery
        self.isKnown = decodedIsKnown ?? (resolvedMastery > 0)
        
        self.partOfSpeech = try container.decodeIfPresent(WordCategory.self, forKey: .partOfSpeech) ?? .noun
        self.synonyms = try container.decodeIfPresent([String].self, forKey: .synonyms) ?? []
        self.collocation = try container.decodeIfPresent(String.self, forKey: .collocation)
        self.nextReviewDate = try container.decodeIfPresent(Date.self, forKey: .nextReviewDate) ?? Date()
        self.wrongCount = max(try container.decodeIfPresent(Int.self, forKey: .wrongCount) ?? 0, 0)
    }
}

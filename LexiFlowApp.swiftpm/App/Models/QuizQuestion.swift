import Foundation

enum QuizMode: String, Codable, CaseIterable, Identifiable, Equatable {
    case clozeTest
    case synonymMatch
    case meaning
    
    var id: String { rawValue }
    
    var title: String {
        switch self {
        case .clozeTest:
            return L("Boşluk Doldurma", "Cloze Test")
        case .synonymMatch:
            return L("Eş Anlam", "Synonyms")
        case .meaning:
            return L("Anlam", "Meaning")
        }
    }
    
    var subtitle: String {
        switch self {
        case .clozeTest:
            return L("YDS Bağlamsal Cloze Test", "YDS Contextual Cloze Test")
        case .synonymMatch:
            return L("YDS Eş Anlamlı / Restatement", "YDS Synonym / Restatement")
        case .meaning:
            return L("Klasik Anlam Testi", "Classic Meaning Test")
        }
    }
    
    var iconName: String {
        switch self {
        case .clozeTest:
            return "text.insert"
        case .synonymMatch:
            return "arrow.left.arrow.right.square.fill"
        case .meaning:
            return "character.book.closed.fill"
        }
    }
}

struct QuizQuestion: Identifiable, Equatable {
    let id: UUID
    let targetWord: Word
    let mode: QuizMode
    let promptText: String
    let subHint: String?
    let options: [String]
    let correctAnswer: String
    let explanation: String
    
    init(
        id: UUID = UUID(),
        targetWord: Word,
        mode: QuizMode,
        promptText: String,
        subHint: String? = nil,
        options: [String],
        correctAnswer: String,
        explanation: String
    ) {
        self.id = id
        self.targetWord = targetWord
        self.mode = mode
        self.promptText = promptText
        self.subHint = subHint
        self.options = options
        self.correctAnswer = correctAnswer
        self.explanation = explanation
    }
}

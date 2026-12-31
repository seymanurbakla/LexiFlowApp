import Foundation

struct Question: Identifiable {
    let id = UUID()
    let card: Word
    let studySetID: UUID
    let options: [String]
    let correctAnswer: String
}

class TestSessionViewModel: ObservableObject {
    @Published var questions: [Question] = []
    @Published var currentIndex = 0
    @Published var score = 0
    @Published var isFinished = false
    @Published var isLoadingAI = false
    
    private var studySets: [StudySet]
    private var store: StudySetStore
    private var isHardMode: Bool
    
    init(studySets: [StudySet], store: StudySetStore, isHardMode: Bool = false) {
        self.studySets = studySets
        self.store = store
        self.isHardMode = isHardMode
        
        Task {
            await generateTest()
        }
    }
    
    var currentQuestion: Question? {
        guard currentIndex < questions.count else { return nil }
        return questions[currentIndex]
    }
    
    @MainActor
    func generateTest() async {
        if isHardMode {
            isLoadingAI = true
        }
        
        var allCardsWithSets: [(Word, UUID)] = []
        var allMeanings: [String] = []
        var wordsDict: [String: String] = [:] // Used for AI
        
        for set in studySets {
            for card in set.cards {
                allCardsWithSets.append((card, set.id))
                allMeanings.append(card.meaning)
                wordsDict[card.word] = card.meaning
            }
        }
        
        guard allCardsWithSets.count > 0 else {
            if isHardMode { isLoadingAI = false }
            return
        }
        
        var aiDistractors: [String: [String]] = [:]
        
        if isHardMode {
            do {
                aiDistractors = try await AIManager.shared.generateTrickyDistractors(for: wordsDict)
            } catch {
                print("Failed to load AI Distractors, falling back to normal mode: \(error)")
                self.isHardMode = false
            }
        }
        
        let shuffledCards = allCardsWithSets.shuffled()
        var newQuestions: [Question] = []
        
        for item in shuffledCards {
            let (card, setID) = item
            var options = [card.meaning]
            
            if isHardMode, let distractors = aiDistractors[card.word], distractors.count >= 3 {
                let selectedDistractors = Array(distractors.prefix(3))
                options.append(contentsOf: selectedDistractors)
            } else {
                var seen = Set<String>([card.meaning.lowercased()])
                let uniqueOtherMeanings = allMeanings
                    .filter { $0.caseInsensitiveCompare(card.meaning) != .orderedSame }
                    .shuffled()
                for meaning in uniqueOtherMeanings {
                    let key = meaning.lowercased()
                    if !seen.contains(key) {
                        seen.insert(key)
                        options.append(meaning)
                    }
                    if options.count >= 4 { break }
                }
            }
            
            newQuestions.append(Question(card: card, studySetID: setID, options: options.shuffled(), correctAnswer: card.meaning))
        }
        
        self.questions = newQuestions
        if isHardMode {
            self.isLoadingAI = false
        }
    }
    
    func answerCurrentQuestion(with submission: String) {
        guard let question = currentQuestion else { return }
        
        if submission == question.correctAnswer {
            score += 1
            var updatedCard = question.card
            SRSEngine.markAsKnown(&updatedCard)
            store.updateFlashcard(updatedCard, in: question.studySetID)
            StatsManager.shared.logWordLearned()
            StatsManager.shared.logStudySession()
        } else {
            // Incorrect answer: update SRS state via SRSEngine
            var updatedCard = question.card
            SRSEngine.markAsUnknown(&updatedCard)
            store.updateFlashcard(updatedCard, in: question.studySetID)
        }
        
        if currentIndex < questions.count - 1 {
            currentIndex += 1
        } else {
            isFinished = true
        }
    }
}

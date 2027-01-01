import Combine
import Foundation
import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

class QuizViewModel: ObservableObject {
    @Published var selectedMode: QuizMode = .clozeTest
    @Published var selectedCategory: WordCategory? = nil
    @Published var questionCount: Int = 10
    
    @Published var questions: [QuizQuestion] = []
    @Published var currentIndex: Int = 0
    @Published var selectedOption: String? = nil
    @Published var isAnswerSubmitted: Bool = false
    @Published var isCurrentAnswerCorrect: Bool = false
    @Published var score: Int = 0
    @Published var isFinished: Bool = false
    @Published var wrongWords: [Word] = []
    
    private let store: StudySetStore
    private var customSourceSets: [StudySet]?
    private var cancellables = Set<AnyCancellable>()
    
    init(store: StudySetStore, studySets: [StudySet]? = nil, initialMode: QuizMode = .clozeTest) {
        self.store = store
        self.customSourceSets = studySets
        self.selectedMode = initialMode
        startNewQuiz()
        
        if studySets == nil {
            store.$studySets
                .dropFirst()
                .receive(on: RunLoop.main)
                .sink { [weak self] _ in
                    guard let self = self else { return }
                    if (self.currentIndex == 0 && !self.isAnswerSubmitted && !self.isFinished) || self.questions.isEmpty {
                        self.startNewQuiz()
                    }
                }
                .store(in: &cancellables)
        }
        
        LanguageManager.shared.$currentLanguage
            .dropFirst()
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                guard let self = self else { return }
                if self.currentIndex == 0 && !self.isAnswerSubmitted && !self.isFinished {
                    self.startNewQuiz()
                }
            }
            .store(in: &cancellables)
    }
    
    var isUsingAllSets: Bool {
        customSourceSets == nil || customSourceSets?.isEmpty == true
    }
    
    var sourceDescription: String {
        if let customSets = customSourceSets, !customSets.isEmpty {
            let titles = customSets.map { $0.title }.joined(separator: ", ")
            return "\(titles) (\(sourceWords.count) \(L("kelime", "words")))"
        }
        return "\(L("Tüm Setler", "All Sets")) (\(sourceWords.count) \(L("kelime", "words")))"
    }
    
    var sourceWords: [Word] {
        if let customSets = customSourceSets, !customSets.isEmpty {
            let setIDs = Set(customSets.map { $0.id })
            let liveSets = store.studySets.filter { setIDs.contains($0.id) }
            if !liveSets.isEmpty {
                return liveSets.flatMap { $0.cards }
            }
            return customSets.flatMap { $0.cards }
        }
        return store.allWords
    }
    
    var currentQuestion: QuizQuestion? {
        guard currentIndex >= 0 && currentIndex < questions.count else { return nil }
        return questions[currentIndex]
    }
    
    var accuracyPercentage: Int {
        guard !questions.isEmpty else { return 0 }
        return Int((Double(score) / Double(questions.count)) * 100.0)
    }
    
    func startNewQuiz(using wordOverride: [Word]? = nil) {
        let fullPool = sourceWords
        let pool = wordOverride ?? fullPool
        let generated = QuizGenerator.generateQuestions(
            from: pool,
            mode: selectedMode,
            category: wordOverride == nil ? selectedCategory : nil,
            count: questionCount,
            distractorPool: fullPool
        )
        
        self.questions = generated
        self.currentIndex = 0
        self.selectedOption = nil
        self.isAnswerSubmitted = false
        self.isCurrentAnswerCorrect = false
        self.score = 0
        self.wrongWords = []
        self.isFinished = false
    }
    
    func selectOption(_ option: String) {
        guard !isAnswerSubmitted, let question = currentQuestion else { return }
        
        selectedOption = option
        isAnswerSubmitted = true
        
        let correct = (option == question.correctAnswer)
        isCurrentAnswerCorrect = correct
        
        if correct {
            score += 1
            let updatedWord = SRSEngine.processReview(for: question.targetWord, isKnown: true)
            store.updateWord(updatedWord)
            StatsManager.shared.logWordLearned()
            StatsManager.shared.logStudySession()
            triggerHaptic(isSuccess: true)
        } else {
            let updatedWord = SRSEngine.processReview(for: question.targetWord, isKnown: false)
            store.updateWord(updatedWord)
            
            if let existingIndex = wrongWords.firstIndex(where: { $0.id == updatedWord.id }) {
                wrongWords[existingIndex] = updatedWord
            } else {
                wrongWords.append(updatedWord)
            }
            triggerHaptic(isSuccess: false)
        }
    }
    
    func nextQuestion() {
        guard isAnswerSubmitted else { return }
        
        if currentIndex + 1 < questions.count {
            currentIndex += 1
            selectedOption = nil
            isAnswerSubmitted = false
            isCurrentAnswerCorrect = false
        } else {
            isFinished = true
        }
    }
    
    func retryWrongWords() {
        guard !wrongWords.isEmpty else {
            startNewQuiz()
            return
        }
        let wordsToRetry = wrongWords
        startNewQuiz(using: wordsToRetry)
    }
    
    private func triggerHaptic(isSuccess: Bool) {
        #if canImport(UIKit)
        let generator = UINotificationFeedbackGenerator()
        generator.prepare()
        generator.notificationOccurred(isSuccess ? .success : .error)
        #endif
    }
}

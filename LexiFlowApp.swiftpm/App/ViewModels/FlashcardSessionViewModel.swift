import Foundation

class FlashcardSessionViewModel: ObservableObject {
    @Published var cardsToReview: [Word] = []
    @Published var currentIndex: Int = 0
    @Published var isFinished: Bool = false
    
    // Session progress counters
    @Published var sessionKnownCount: Int = 0
    @Published var sessionUnknownCount: Int = 0
    @Published var totalCardsInRound: Int = 0
    
    private var studySet: StudySet
    private var store: StudySetStore
    private var isShuffled: Bool
    
    init(studySet: StudySet, store: StudySetStore, isShuffled: Bool) {
        self.studySet = studySet
        self.store = store
        self.isShuffled = isShuffled
        loadNextRound()
    }
    
    var currentCard: Word? {
        guard currentIndex < cardsToReview.count else { return nil }
        return cardsToReview[currentIndex]
    }
    
    private func loadNextRound() {
        var nextCards = SRSEngine.getDueWords(from: studySet.cards)
        if isShuffled {
            nextCards.shuffle()
        }
        self.cardsToReview = nextCards
        self.currentIndex = 0
        self.totalCardsInRound = self.cardsToReview.count
        
        if self.cardsToReview.isEmpty {
            self.isFinished = true
        }
    }
    
    func swipeRight(on card: Word) {
        var updatedCard = card
        SRSEngine.markAsKnown(&updatedCard)
        store.updateFlashcard(updatedCard, in: studySet.id)
        
        sessionKnownCount += 1
        
        // Log to stats
        StatsManager.shared.logWordLearned()
        StatsManager.shared.logStudySession()
        
        syncLocalStudySet(with: updatedCard)
        advanceCard()
    }
    
    func swipeLeft(on card: Word) {
        var updatedCard = card
        SRSEngine.markAsUnknown(&updatedCard)
        store.updateFlashcard(updatedCard, in: studySet.id)
        
        sessionUnknownCount += 1
        
        syncLocalStudySet(with: updatedCard)
        advanceCard()
    }
    
    private func syncLocalStudySet(with updatedCard: Word) {
        if let updatedSet = store.studySets.first(where: { $0.id == studySet.id }) {
            self.studySet = updatedSet
        } else if let idx = self.studySet.cards.firstIndex(where: { $0.id == updatedCard.id }) {
            self.studySet.cards[idx] = updatedCard
        }
    }
    
    private func advanceCard() {
        currentIndex += 1
        
        if currentIndex >= cardsToReview.count {
            loadNextRound()
        }
    }
    
    func resetProgress() {
        if store.studySets.contains(where: { $0.id == studySet.id }) {
            store.resetFlashcardProgress(for: studySet.id)
            if let updatedSet = store.studySets.first(where: { $0.id == studySet.id }) {
                self.studySet = updatedSet
            }
        } else {
            let now = Date()
            for i in studySet.cards.indices {
                studySet.cards[i].isKnown = false
                studySet.cards[i].masteryLevel = 0
                studySet.cards[i].wrongCount = 0
                studySet.cards[i].nextReviewDate = now
                store.updateWord(studySet.cards[i])
            }
        }
        
        self.sessionKnownCount = 0
        self.sessionUnknownCount = 0
        self.isFinished = false
        loadNextRound()
    }
}

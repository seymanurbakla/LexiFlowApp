import Foundation

struct SRSEngine {
    static let shared = SRSEngine()
    
    /// Leitner / lightweight SM-2 interval mapping (in days) for mastery levels 1...5.
    static func intervalInDays(for masteryLevel: Int) -> Int {
        switch masteryLevel {
        case 1:
            return 1
        case 2:
            return 3
        case 3:
            return 7
        case 4:
            return 14
        case 5...:
            return 30
        default:
            return 0
        }
    }
    
    /// Updates the word when the user swipes right ("Biliyorum" / Known).
    /// Increases masteryLevel by 1 (up to 5) and sets nextReviewDate according to the level interval.
    @discardableResult
    static func markAsKnown(_ word: inout Word, referenceDate: Date = Date()) -> Word {
        word.masteryLevel = min(word.masteryLevel + 1, 5)
        word.isKnown = true
        
        let days = intervalInDays(for: word.masteryLevel)
        word.nextReviewDate = Calendar.current.date(byAdding: .day, value: days, to: referenceDate)
            ?? referenceDate.addingTimeInterval(TimeInterval(days * 86_400))
        return word
    }
    
    /// Updates the word when the user swipes left ("Bilmiyorum" / Don't Know).
    /// Resets masteryLevel to 0, increments wrongCount by 1, and sets nextReviewDate to current time.
    @discardableResult
    static func markAsUnknown(_ word: inout Word, referenceDate: Date = Date()) -> Word {
        word.masteryLevel = 0
        word.wrongCount += 1
        word.isKnown = false
        word.nextReviewDate = referenceDate
        return word
    }
    
    /// Returns a new updated Word after a review swipe or quiz answer.
    static func review(word: Word, isKnown: Bool, referenceDate: Date = Date()) -> Word {
        var updated = word
        if isKnown {
            markAsKnown(&updated, referenceDate: referenceDate)
        } else {
            markAsUnknown(&updated, referenceDate: referenceDate)
        }
        return updated
    }
    
    /// Processes a review outcome (e.g. from Quiz or Flashcard) and returns the updated Word.
    @discardableResult
    static func processReview(for word: Word, isKnown: Bool, referenceDate: Date = Date()) -> Word {
        review(word: word, isKnown: isKnown, referenceDate: referenceDate)
    }
    
    /// Mutating overload of `processReview(for:isKnown:)`.
    @discardableResult
    static func processReview(for word: inout Word, isKnown: Bool, referenceDate: Date = Date()) -> Word {
        if isKnown {
            return markAsKnown(&word, referenceDate: referenceDate)
        } else {
            return markAsUnknown(&word, referenceDate: referenceDate)
        }
    }
    
    /// Generates the daily study deck of due words (`nextReviewDate <= Date()`),
    /// ordered by highest `wrongCount` first.
    static func getDueWords(from allWords: [Word]) -> [Word] {
        let now = Date()
        return allWords
            .filter { $0.nextReviewDate <= now }
            .sorted { lhs, rhs in
                if lhs.wrongCount != rhs.wrongCount {
                    return lhs.wrongCount > rhs.wrongCount
                }
                return lhs.nextReviewDate < rhs.nextReviewDate
            }
    }
    
    // MARK: - Instance Convenience Methods
    
    @discardableResult
    func markAsKnown(_ word: inout Word, referenceDate: Date = Date()) -> Word {
        Self.markAsKnown(&word, referenceDate: referenceDate)
    }
    
    @discardableResult
    func markAsUnknown(_ word: inout Word, referenceDate: Date = Date()) -> Word {
        Self.markAsUnknown(&word, referenceDate: referenceDate)
    }
    
    func review(word: Word, isKnown: Bool, referenceDate: Date = Date()) -> Word {
        Self.review(word: word, isKnown: isKnown, referenceDate: referenceDate)
    }
    
    func getDueWords(from allWords: [Word]) -> [Word] {
        Self.getDueWords(from: allWords)
    }
}

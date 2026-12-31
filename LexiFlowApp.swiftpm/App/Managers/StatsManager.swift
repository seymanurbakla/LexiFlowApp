import Foundation
import SwiftUI

class StatsManager: ObservableObject {
    static let shared = StatsManager()
    
    @AppStorage("currentStreak") var currentStreak: Int = 0
    @AppStorage("studiedSetsCount") var studiedSetsCount: Int = 0
    @AppStorage("lastStudyDateString") private var lastStudyDateString: String = ""
    
    @AppStorage("wordsLearnedToday") var wordsLearnedToday: Int = 0
    @AppStorage("lastWordLearnedDateString") private var lastWordLearnedDateString: String = ""
    
    private init() {
        checkDailyResets()
    }
    
    private static let isoDayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()
    
    private static func todayString() -> String {
        isoDayFormatter.string(from: Date())
    }
    
    // Call this whenever a session ends or starts
    func logStudySession() {
        studiedSetsCount += 1
        
        let today = Self.todayString()
        
        if lastStudyDateString == today {
            // Already studied today, streak stays the same
            return
        }
        
        if isYesterday(dateString: lastStudyDateString) {
            // Studied yesterday, increment streak
            currentStreak += 1
        } else if lastStudyDateString.isEmpty {
            // First time studying
            currentStreak = 1
        } else {
            // Missed a day, streak resets to 1
            currentStreak = 1
        }
        
        lastStudyDateString = today
    }
    
    // Call this whenever a card is swiped right
    func logWordLearned() {
        let today = Self.todayString()
        if lastWordLearnedDateString != today {
            wordsLearnedToday = 0
            lastWordLearnedDateString = today
        }
        wordsLearnedToday += 1
    }
    
    private func isYesterday(dateString: String) -> Bool {
        if let lastDate = Self.isoDayFormatter.date(from: dateString) {
            return Calendar.current.isDateInYesterday(lastDate)
        }
        // Fallback for legacy localized short date strings
        let legacyFormatter = DateFormatter()
        legacyFormatter.dateStyle = .short
        legacyFormatter.timeStyle = .none
        guard let legacyDate = legacyFormatter.date(from: dateString) else { return false }
        return Calendar.current.isDateInYesterday(legacyDate)
    }
    
    /// Also called when the progress screen opens, because the app may stay open past midnight.
    func checkDailyResets() {
        let today = Self.todayString()
        
        // Reset words learned today if it's a new day
        if lastWordLearnedDateString != today {
            wordsLearnedToday = 0
        }
        
        // Check streak
        if lastStudyDateString.isEmpty || lastStudyDateString == today {
            return
        }
        
        if !isYesterday(dateString: lastStudyDateString) {
            // Missed a day before today, streak broken
            currentStreak = 0
        }
    }
}

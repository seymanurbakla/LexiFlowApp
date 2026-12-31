import Combine
import Foundation
import SwiftUI

enum MasteryTier: String, CaseIterable, Identifiable {
    case newWords = "new"
    case learning = "learning"
    case mastered = "mastered"
    
    var id: String { rawValue }
    
    var localizedTitle: String {
        switch self {
        case .newWords: return L("Yeni (Seviye 0)", "New (Level 0)")
        case .learning: return L("Öğreniliyor (Seviye 1-3)", "Learning (Level 1-3)")
        case .mastered: return L("Kalıcı Hafızada (Seviye 4-5)", "Mastered (Level 4-5)")
        }
    }
    
    var shortLabel: String {
        switch self {
        case .newWords: return L("Yeni (0)", "New (0)")
        case .learning: return L("Öğreniliyor (1-3)", "Learning (1-3)")
        case .mastered: return L("Kalıcı (4-5)", "Mastered (4-5)")
        }
    }
    
    var color: Color {
        switch self {
        case .newWords: return .orange
        case .learning: return .blue
        case .mastered: return .green
        }
    }
}

struct MasteryTierItem: Identifiable, Equatable {
    let tier: MasteryTier
    let count: Int
    let percentage: Double
    
    var id: String { tier.id }
}

struct CategoryAnalyticsItem: Identifiable, Equatable {
    let category: WordCategory
    let wordCount: Int
    let masteryPercentage: Double
    let errorRatePercentage: Double
    let totalWrongCount: Int
    
    var id: String { category.rawValue }
}

enum CategoryMetricType: String, CaseIterable, Identifiable {
    case mastery
    case errorRate
    
    var id: String { rawValue }
    
    var localizedTitle: String {
        switch self {
        case .mastery: return L("Hakimiyet %", "Mastery %")
        case .errorRate: return L("Hata Oranı %", "Error Rate %")
        }
    }
}

class AnalyticsViewModel: ObservableObject {
    @Published private(set) var masteryDistribution: [MasteryTierItem] = []
    @Published private(set) var categoryAnalytics: [CategoryAnalyticsItem] = []
    @Published private(set) var dueWords: [Word] = []
    @Published private(set) var dueWordsCount: Int = 0
    @Published private(set) var leechWords: [Word] = []
    @Published private(set) var totalWordsCount: Int = 0
    @Published var selectedCategoryMetric: CategoryMetricType = .mastery
    
    @AppStorage("currentStreak") var currentStreak: Int = 0
    @AppStorage("wordsLearnedToday") var wordsLearnedToday: Int = 0
    @AppStorage("lastStudyDateString") var lastStudyDateString: String = ""
    
    private var cancellables = Set<AnyCancellable>()
    
    init(store: StudySetStore? = nil) {
        if let store = store {
            bind(to: store)
        }
    }
    
    func bind(to store: StudySetStore) {
        cancellables.removeAll()
        refreshAnalytics(with: store.allWords)
        
        store.$studySets
            .receive(on: RunLoop.main)
            .sink { [weak self] sets in
                let allWords = sets.flatMap { $0.cards }
                self?.refreshAnalytics(with: allWords)
            }
            .store(in: &cancellables)
    }
    
    func refreshAnalytics(with allWords: [Word]) {
        totalWordsCount = allWords.count
        let total = max(Double(allWords.count), 1.0)
        
        // 1. Mastery Distribution (Level 0, Level 1-3, Level 4-5)
        let newCount = allWords.filter { $0.masteryLevel == 0 }.count
        let learningCount = allWords.filter { (1...3).contains($0.masteryLevel) }.count
        let masteredCount = allWords.filter { (4...5).contains($0.masteryLevel) }.count
        
        masteryDistribution = [
            MasteryTierItem(
                tier: .newWords,
                count: newCount,
                percentage: (Double(newCount) / total) * 100.0
            ),
            MasteryTierItem(
                tier: .learning,
                count: learningCount,
                percentage: (Double(learningCount) / total) * 100.0
            ),
            MasteryTierItem(
                tier: .mastered,
                count: masteredCount,
                percentage: (Double(masteredCount) / total) * 100.0
            )
        ]
        
        // 2. Category-based Mastery & Error Analysis
        categoryAnalytics = WordCategory.allCases.map { category in
            let categoryWords = allWords.filter { $0.partOfSpeech == category }
            guard !categoryWords.isEmpty else {
                return CategoryAnalyticsItem(
                    category: category,
                    wordCount: 0,
                    masteryPercentage: 0,
                    errorRatePercentage: 0,
                    totalWrongCount: 0
                )
            }
            
            let catTotal = Double(categoryWords.count)
            let masterySum = categoryWords.reduce(0.0) { $0 + (Double($1.masteryLevel) / 5.0) * 100.0 }
            let avgMastery = masterySum / catTotal
            
            let totalWrongs = categoryWords.reduce(0) { $0 + $1.wrongCount }
            let wordsWithErrors = categoryWords.filter { $0.wrongCount > 0 }.count
            let errorRate = min(100.0, ((Double(wordsWithErrors) / catTotal) * 60.0) + (Double(totalWrongs) / catTotal) * 15.0)
            
            return CategoryAnalyticsItem(
                category: category,
                wordCount: categoryWords.count,
                masteryPercentage: avgMastery,
                errorRatePercentage: errorRate,
                totalWrongCount: totalWrongs
            )
        }
        
        // 3. Due Words & Leech Words
        let due = SRSEngine.getDueWords(from: allWords)
        dueWords = due
        dueWordsCount = due.count
        leechWords = allWords
            .filter { $0.isLeech }
            .sorted { $0.wrongCount > $1.wrongCount }
    }
    
    var weakestCategory: CategoryAnalyticsItem? {
        let populated = categoryAnalytics.filter { $0.wordCount > 0 }
        guard !populated.isEmpty else { return nil }
        return populated.min { lhs, rhs in
            if lhs.masteryPercentage != rhs.masteryPercentage {
                return lhs.masteryPercentage < rhs.masteryPercentage
            }
            return lhs.totalWrongCount > rhs.totalWrongCount
        }
    }
}

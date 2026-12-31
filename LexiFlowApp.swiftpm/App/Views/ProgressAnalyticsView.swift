import Charts
import SwiftUI

/// Answers one question: how am I doing? Studying and testing start from the other tabs.
struct ProgressAnalyticsView: View {
    @EnvironmentObject var store: StudySetStore
    @EnvironmentObject var languageManager: LanguageManager
    @StateObject private var viewModel = AnalyticsViewModel()
    @ObservedObject private var stats = StatsManager.shared
    
    private var studiedCategories: [CategoryAnalyticsItem] {
        viewModel.categoryAnalytics
            .filter { $0.wordCount > 0 }
            .sorted { $0.masteryPercentage > $1.masteryPercentage }
    }
    
    var body: some View {
        List {
            Section {
                HStack(spacing: 0) {
                    figure(stats.currentStreak, L("gün seri", "day streak"))
                    Divider()
                    figure(stats.wordsLearnedToday, L("bugün doğru", "correct today"))
                    Divider()
                    figure(store.reviewWords.count, L("tekrar bekleyen", "to review"))
                }
                .padding(.vertical, 4)
            }
            .listRowBackground(Theme.card)
            
            if viewModel.totalWordsCount == 0 {
                Text(L("Grafikler için önce bir sete kelime ekle.", "Add words to a set to see your charts."))
                    .foregroundColor(.secondary)
            } else {
                Section(header: Text(L("Kelimelerim ne durumda?", "How are my words doing?"))) {
                    levelChart
                }
                .listRowBackground(Theme.card)
                
                Section(
                    header: Text(L("Hangi türde iyiyim?", "Which word types am I good at?")),
                    footer: Text(L("Kelimelerinin ortalama seviyesi. %100, hepsi en üst seviyede demek.",
                                   "The average level of your words. 100% means all are at the top level."))
                ) {
                    categoryChart
                }
                .listRowBackground(Theme.card)
                
                Section {
                    NavigationLink(destination: HardWordsView()) {
                        HStack {
                            Text(L("Zor kelimelerim", "My hard words"))
                            Spacer()
                            Text("\(viewModel.leechWords.count)")
                                .foregroundColor(.secondary)
                        }
                    }
                }
                .listRowBackground(Theme.card)
            }
        }
        .themedBackground()
        .navigationTitle(L("İlerleme", "Progress"))
        .onAppear {
            stats.checkDailyResets()
            viewModel.bind(to: store)
        }
    }
    
    private func figure(_ value: Int, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text("\(value)")
                .font(.title2.weight(.semibold))
                .foregroundColor(Theme.primary)
            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
    
    private var levelChart: some View {
        Chart(viewModel.masteryDistribution) { item in
            BarMark(
                x: .value(L("Kelime", "Words"), item.count),
                y: .value(L("Durum", "Status"), levelName(item.tier)),
                height: .fixed(16)
            )
            .foregroundStyle(levelColor(item.tier))
            .cornerRadius(4)
            .annotation(position: .trailing) {
                barLabel("\(item.count)")
            }
        }
        .chartXScale(domain: 0...(Double(viewModel.totalWordsCount) * 1.15))
        .chartXAxis(.hidden)
        .chartYAxis { nameAxis }
        .frame(height: 120)
        .padding(.vertical, 4)
    }
    
    private var categoryChart: some View {
        Chart(studiedCategories) { item in
            BarMark(
                x: .value(L("Seviye", "Level"), item.masteryPercentage),
                y: .value(L("Tür", "Type"), item.category.displayName),
                height: .fixed(16)
            )
            .foregroundStyle(Theme.primary)
            .cornerRadius(4)
            .annotation(position: .trailing) {
                barLabel("%\(Int(item.masteryPercentage.rounded()))")
            }
        }
        .chartXScale(domain: 0...115)
        .chartXAxis(.hidden)
        .chartYAxis { nameAxis }
        .frame(height: CGFloat(studiedCategories.count) * 36 + 12)
        .padding(.vertical, 4)
    }
    
    private var nameAxis: some AxisContent {
        AxisMarks(position: .leading) { _ in
            AxisValueLabel()
                .font(.subheadline)
                .foregroundStyle(Color.primary)
        }
    }
    
    private func barLabel(_ text: String) -> some View {
        Text(text)
            .font(.subheadline)
            .foregroundColor(.secondary)
    }
    
    private func levelColor(_ tier: MasteryTier) -> Color {
        switch tier {
        case .newWords: return Theme.neutralBar
        case .learning: return Theme.highlight
        case .mastered: return Theme.primary
        }
    }
    
    private func levelName(_ tier: MasteryTier) -> String {
        switch tier {
        case .newWords: return L("Yeni", "New")
        case .learning: return L("Öğreniliyor", "Learning")
        case .mastered: return L("Kalıcı", "Mastered")
        }
    }
}

private struct HardWordsView: View {
    @EnvironmentObject var store: StudySetStore
    
    var body: some View {
        List {
            Section(footer: Text(L("3 veya daha fazla kez yanlış yaptığın kelimeler.", "Words you missed 3 or more times."))) {
                if store.leechWords.isEmpty {
                    Text(L("Zor kelimen yok.", "You have no hard words."))
                        .foregroundColor(.secondary)
                }
                ForEach(store.leechWords) { word in
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(word.word)
                                .font(.headline)
                            Text(word.meaning)
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                        Text(L("\(word.wrongCount) yanlış", "\(word.wrongCount) wrong"))
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    .padding(.vertical, 2)
                }
            }
            .listRowBackground(Theme.card)
        }
        .themedBackground()
        .navigationTitle(L("Zor Kelimelerim", "My Hard Words"))
        .navigationBarTitleDisplayMode(.inline)
    }
}

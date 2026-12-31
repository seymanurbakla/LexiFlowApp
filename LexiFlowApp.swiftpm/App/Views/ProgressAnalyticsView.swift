import Charts
import SwiftUI

struct ProgressAnalyticsView: View {
    @EnvironmentObject var store: StudySetStore
    @EnvironmentObject var languageManager: LanguageManager
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @StateObject private var viewModel = AnalyticsViewModel()
    
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // 1. Streak & Daily Summary Cards (Responsive layout for iPhone & iPad)
                summaryCardsGrid
                
                // 2. Mastery Distribution Chart (Yeni 0, Öğreniliyor 1-3, Kalıcı Hafıza 4-5)
                masteryDistributionCard
                
                // 3. Category-Based Performance & Error Horizontal Bar Chart
                categoryPerformanceCard
                
                // 4. Leech Words (İnatçı Kelimeler - 3+ Hata) One-Tap Action & List Card
                leechWordsSectionCard
            }
            .padding()
            .frame(maxWidth: 960)
            .frame(maxWidth: .infinity)
        }
        .background(Color(UIColor.systemGroupedBackground))
        .navigationTitle(L("Öğrenme Analitiği", "Learning Analytics"))
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            viewModel.bind(to: store)
        }
    }
    
    // MARK: - 1. Streak & Summary Cards
    
    private var summaryCardsGrid: some View {
        let columns: [GridItem] = horizontalSizeClass == .regular
            ? Array(repeating: GridItem(.flexible(), spacing: 14), count: 4)
            : Array(repeating: GridItem(.flexible(), spacing: 12), count: 2)
        
        return VStack(spacing: 12) {
            LazyVGrid(columns: columns, spacing: 12) {
                AnalyticsSummaryCard(
                    title: L("Çalışma Serisi", "Study Streak"),
                    value: "\(viewModel.currentStreak) \(L("Gün", "Days"))",
                    subtitle: L("Ardışık Seri", "Consecutive"),
                    icon: "flame.fill",
                    color: .orange
                )
                
                AnalyticsSummaryCard(
                    title: L("Bugünkü Tekrar", "Due Today"),
                    value: "\(viewModel.dueWordsCount)",
                    subtitle: L("Günlük Hedef", "Daily Target"),
                    icon: "clock.badge.exclamationmark",
                    color: .indigo
                )
                
                AnalyticsSummaryCard(
                    title: L("Bugün Öğrenilen", "Learned Today"),
                    value: "\(viewModel.wordsLearnedToday)",
                    subtitle: L("Tamamlanan", "Completed"),
                    icon: "checkmark.seal.fill",
                    color: .green
                )
                
                AnalyticsSummaryCard(
                    title: L("Zor Kelimeler", "Hard Words"),
                    value: "\(viewModel.leechWords.count)",
                    subtitle: L("3+ Hatalı Kelime", "3+ Mistakes"),
                    icon: "exclamationmark.triangle.fill",
                    color: .red
                )
            }
            
            // Quick Action Card for Daily Due Review
            if viewModel.dueWordsCount > 0 {
                let dueSet = StudySet(title: L("Günlük Akıllı Tekrar", "Daily Smart Review"), cards: viewModel.dueWords)
                NavigationLink(destination: FlashcardSessionView(studySet: dueSet, store: store, isShuffled: false)) {
                    HStack(spacing: 12) {
                        Image(systemName: "play.circle.fill")
                            .font(.title2)
                            .foregroundColor(.white)
                        
                        VStack(alignment: .leading, spacing: 2) {
                            Text(L("Bugünkü Tekrar Hedefini Başlat", "Start Today's Review"))
                                .font(.subheadline.weight(.bold))
                                .foregroundColor(.white)
                            Text(L("\(viewModel.dueWordsCount) kelime tekrar zamanı geldi", "\(viewModel.dueWordsCount) words due for review"))
                                .font(.caption)
                                .foregroundColor(.white.opacity(0.85))
                        }
                        
                        Spacer()
                        
                        Image(systemName: "chevron.right")
                            .font(.subheadline.weight(.bold))
                            .foregroundColor(.white)
                    }
                    .padding(14)
                    .background(
                        LinearGradient(
                            colors: [.indigo, .blue],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .cornerRadius(14)
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
    }
    
    // MARK: - 2. Mastery Distribution Chart (Swift Charts)
    
    private var masteryDistributionCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L("Kelime Hakimiyet Dağılımı", "Word Mastery Distribution"))
                        .font(.headline)
                    Text(L(
                        "Toplam \(viewModel.totalWordsCount) kelimenin hafıza seviyelerine göre dağılımı",
                        "Memory level breakdown of \(viewModel.totalWordsCount) total words"
                    ))
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                Spacer()
            }
            
            // Stacked Proportion Bar Chart (iOS 16 Charts)
            if viewModel.totalWordsCount > 0 {
                Chart(viewModel.masteryDistribution) { item in
                    BarMark(
                        x: .value(L("Kelime Sayısı", "Word Count"), max(item.count, 0)),
                        y: .value(L("Dağılım", "Distribution"), "All")
                    )
                    .foregroundStyle(by: .value(L("Seviye", "Level"), item.tier.localizedTitle))
                    .cornerRadius(6)
                }
                .chartForegroundStyleScale([
                    MasteryTier.newWords.localizedTitle: Color.orange,
                    MasteryTier.learning.localizedTitle: Color.blue,
                    MasteryTier.mastered.localizedTitle: Color.green
                ])
                .chartXAxis(.hidden)
                .chartYAxis(.hidden)
                .frame(height: 44)
                
                // Vertical Bar Comparison Chart
                Chart(viewModel.masteryDistribution) { item in
                    BarMark(
                        x: .value(L("Seviye", "Level"), item.tier.shortLabel),
                        y: .value(L("Kelime", "Words"), item.count)
                    )
                    .foregroundStyle(item.tier.color.gradient)
                    .cornerRadius(8)
                    .annotation(position: .top) {
                        Text("\(item.count) (%\(Int(item.percentage.rounded())))")
                            .font(.caption2.weight(.bold))
                            .foregroundColor(.secondary)
                    }
                }
                .frame(height: 180)
                .padding(.top, 4)
            }
            
            // Legend Breakdown Pills
            HStack(spacing: 10) {
                ForEach(viewModel.masteryDistribution) { item in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 6) {
                            Circle()
                                .fill(item.tier.color)
                                .frame(width: 8, height: 8)
                            Text(item.tier.shortLabel)
                                .font(.caption2.weight(.semibold))
                                .foregroundColor(.secondary)
                                .lineLimit(1)
                        }
                        Text("\(item.count) \(L("kelime", "words"))")
                            .font(.subheadline.weight(.bold))
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(UIColor.tertiarySystemGroupedBackground))
                    .cornerRadius(10)
                }
            }
        }
        .padding(18)
        .background(Color(UIColor.secondarySystemGroupedBackground))
        .cornerRadius(16)
        .shadow(color: Color.black.opacity(0.04), radius: 5, y: 2)
    }
    
    // MARK: - 3. Category-Based Performance & Error Horizontal Bar Chart
    
    private var categoryPerformanceCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L("Kategori Bazlı Başarı Analizi", "Category Performance"))
                        .font(.headline)
                    Text(L("YDS kelime türlerine göre hakimiyet ve hata oranı", "Mastery and error rate by part of speech"))
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                Spacer()
            }
            
            Picker(L("Metrik", "Metric"), selection: $viewModel.selectedCategoryMetric) {
                ForEach(CategoryMetricType.allCases) { metric in
                    Text(metric.localizedTitle).tag(metric)
                }
            }
            .pickerStyle(.segmented)
            
            Chart(viewModel.categoryAnalytics) { item in
                let metricValue = viewModel.selectedCategoryMetric == .mastery
                    ? item.masteryPercentage
                    : item.errorRatePercentage
                
                BarMark(
                    x: .value(viewModel.selectedCategoryMetric.localizedTitle, metricValue),
                    y: .value(L("Kategori", "Category"), item.category.displayName)
                )
                .foregroundStyle(
                    viewModel.selectedCategoryMetric == .mastery
                        ? Color.indigo.gradient
                        : Color.red.gradient
                )
                .cornerRadius(6)
                .annotation(position: .trailing) {
                    Text("%\(Int(metricValue.rounded())) (\(item.wordCount))")
                        .font(.caption2.weight(.semibold))
                        .foregroundColor(.secondary)
                }
            }
            .chartXScale(domain: 0...115)
            .frame(height: 250)
            
            if let weakest = viewModel.weakestCategory {
                HStack(spacing: 10) {
                    Image(systemName: "lightbulb.fill")
                        .foregroundColor(.orange)
                    Text(L(
                        "Odak Önerisi: En düşük hakimiyet oranınız **\(weakest.category.displayName)** (%\(Int(weakest.masteryPercentage.rounded()))) kategorisinde.",
                        "Focus Tip: Your lowest mastery is in **\(weakest.category.displayName)** (\(Int(weakest.masteryPercentage.rounded()))%)."
                    ))
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Spacer()
                }
                .padding(10)
                .background(Color.orange.opacity(0.1))
                .cornerRadius(10)
            }
        }
        .padding(18)
        .background(Color(UIColor.secondarySystemGroupedBackground))
        .cornerRadius(16)
        .shadow(color: Color.black.opacity(0.04), radius: 5, y: 2)
    }
    
    // MARK: - 4. Leech Words (İnatçı Kelimeler) Action Card
    
    private var leechWordsSectionCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundColor(.red)
                VStack(alignment: .leading, spacing: 2) {
                    Text(L("Zor Kelimeler (3+ Hata)", "Hard Words (3+ Mistakes)"))
                        .font(.headline)
                    Text(L("3 veya daha fazla kez yanlış yapılan kritik kelimeler", "Critical words missed 3 or more times"))
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                Spacer()
            }
            
            if viewModel.leechWords.isEmpty {
                HStack(spacing: 10) {
                    Image(systemName: "checkmark.seal.fill")
                        .foregroundColor(.green)
                        .font(.title3)
                    Text(L("Harika! Şu anda 3+ kez hata yaptığınız zor kelime bulunmuyor.", "Great! You have no hard words with 3+ mistakes right now."))
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .padding(.vertical, 8)
            } else {
                let leechSet = StudySet(title: L("Zor Kelimeler", "Hard Words"), cards: viewModel.leechWords)
                
                HStack(spacing: 10) {
                    NavigationLink(destination: FlashcardSessionView(studySet: leechSet, store: store, isShuffled: true)) {
                        HStack {
                            Image(systemName: "rectangle.stack.fill")
                            Text(L("Kartlarla Tekrar Çalış", "Practice Flashcards"))
                                .font(.caption.weight(.bold))
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Color.red)
                        .cornerRadius(10)
                    }
                    
                    NavigationLink(destination: YDSQuizView(store: store, studySets: [leechSet], initialMode: .clozeTest)) {
                        HStack {
                            Image(systemName: "checkmark.seal.fill")
                            Text(L("YDS Testi Çöz", "Take YDS Quiz"))
                                .font(.caption.weight(.bold))
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Color.indigo)
                        .cornerRadius(10)
                    }
                }
                
                Divider()
                
                ForEach(viewModel.leechWords) { word in
                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 3) {
                            HStack(spacing: 6) {
                                Text(word.word)
                                    .font(.subheadline.weight(.bold))
                                PartOfSpeechBadge(category: word.partOfSpeech)
                            }
                            Text(word.meaning)
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        
                        Spacer()
                        
                        Button(action: {
                            SpeechService.shared.speak(word.word)
                        }) {
                            Image(systemName: "speaker.wave.2.fill")
                                .font(.caption)
                                .foregroundColor(.blue)
                                .padding(7)
                                .background(Color.blue.opacity(0.1))
                                .clipShape(Circle())
                        }
                        .buttonStyle(PlainButtonStyle())
                        
                        Text("\(word.wrongCount)x \(L("hata", "wrong"))")
                            .font(.caption2.weight(.bold))
                            .foregroundColor(.red)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color.red.opacity(0.12))
                            .clipShape(Capsule())
                    }
                    .padding(.vertical, 4)
                }
            }
        }
        .padding(18)
        .background(Color(UIColor.secondarySystemGroupedBackground))
        .cornerRadius(16)
        .shadow(color: Color.black.opacity(0.04), radius: 5, y: 2)
    }
}

struct AnalyticsSummaryCard: View {
    let title: String
    let value: String
    let subtitle: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .font(.headline)
                    .foregroundColor(color)
                    .padding(8)
                    .background(color.opacity(0.12))
                    .clipShape(Circle())
                Spacer()
            }
            
            Text(value)
                .font(.title2.weight(.bold))
                .foregroundColor(.primary)
            
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundColor(.primary)
            
            Text(subtitle)
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(UIColor.secondarySystemGroupedBackground))
        .cornerRadius(14)
        .shadow(color: Color.black.opacity(0.04), radius: 4, y: 2)
    }
}

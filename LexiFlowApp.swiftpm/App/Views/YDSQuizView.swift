import SwiftUI

struct YDSQuizView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var store: StudySetStore
    @EnvironmentObject var languageManager: LanguageManager
    @StateObject private var viewModel: QuizViewModel
    
    init(store: StudySetStore, studySets: [StudySet]? = nil, initialMode: QuizMode = .clozeTest) {
        _viewModel = StateObject(
            wrappedValue: QuizViewModel(store: store, studySets: studySets, initialMode: initialMode)
        )
    }
    
    private let optionLetters = ["A", "B", "C", "D"]
    
    var body: some View {
        VStack(spacing: 0) {
            // Top Mode & Category Selectors
            quizHeaderControls
            
            Divider()
            
            if viewModel.isFinished {
                QuizSummaryView(
                    score: viewModel.score,
                    totalQuestions: viewModel.questions.count,
                    accuracyPercentage: viewModel.accuracyPercentage,
                    wrongWords: viewModel.wrongWords,
                    showCloseButton: !viewModel.isUsingAllSets,
                    onRetryWrong: {
                        withAnimation {
                            viewModel.retryWrongWords()
                        }
                    },
                    onRestartAll: {
                        withAnimation {
                            viewModel.startNewQuiz()
                        }
                    },
                    onClose: {
                        dismiss()
                    }
                )
            } else if let question = viewModel.currentQuestion {
                ScrollView {
                    VStack(spacing: 18) {
                        // Progress Bar & Question Info
                        progressSection
                        
                        // YDS Question Prompt Card
                        questionPromptCard(for: question)
                        
                        // A-B-C-D Options
                        VStack(spacing: 12) {
                            ForEach(Array(question.options.enumerated()), id: \.offset) { index, option in
                                let letter = index < optionLetters.count ? optionLetters[index] : "•"
                                optionButton(letter: letter, option: option, question: question)
                            }
                        }
                        
                        // YDS Explanation & Next Button (visible after selecting an option)
                        if viewModel.isAnswerSubmitted {
                            explanationSection(for: question)
                                .transition(.opacity.combined(with: .move(edge: .bottom)))
                        }
                    }
                    .padding()
                }
            } else {
                emptyStateView
            }
        }
        .background(Color(UIColor.systemGroupedBackground))
        .navigationTitle(L("YDS Sınav Merkezi", "YDS Test Center"))
        .navigationBarTitleDisplayMode(.inline)
    }
    
    // MARK: - Top Controls (Mode Segment Cards & Category Filter)
    
    private var quizHeaderControls: some View {
        VStack(spacing: 10) {
            // Source indicator (All Sets vs Selected Sets)
            HStack(spacing: 6) {
                Image(systemName: viewModel.isUsingAllSets ? "books.vertical.fill" : "folder.fill")
                    .font(.caption2)
                    .foregroundColor(.indigo)
                Text("\(L("Kaynak", "Source")): \(viewModel.sourceDescription)")
                    .font(.caption.weight(.medium))
                    .foregroundColor(.secondary)
                    .lineLimit(1)
                Spacer()
            }
            .padding(.horizontal)
            
            // Mode selector cards
            HStack(spacing: 8) {
                ForEach(QuizMode.allCases) { mode in
                    let isSelected = viewModel.selectedMode == mode
                    Button(action: {
                        if viewModel.selectedMode != mode {
                            viewModel.selectedMode = mode
                            viewModel.startNewQuiz()
                        }
                    }) {
                        VStack(spacing: 4) {
                            Image(systemName: mode.iconName)
                                .font(.system(size: 14, weight: .semibold))
                            Text(mode.title)
                                .font(.caption.weight(.bold))
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .padding(.horizontal, 6)
                        .foregroundColor(isSelected ? .white : .primary)
                        .background(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(isSelected ? Color.indigo : Color(UIColor.secondarySystemGroupedBackground))
                        )
                    }
                    .buttonStyle(PlainButtonStyle())
                }
            }
            .padding(.horizontal)
            
            // Category filter chips
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    categoryFilterChip(title: L("Tümü", "All"), category: nil)
                    
                    ForEach(WordCategory.allCases, id: \.self) { category in
                        categoryFilterChip(title: category.displayName, category: category)
                    }
                }
                .padding(.horizontal)
            }
        }
        .padding(.vertical, 10)
        .background(Color(UIColor.systemBackground))
    }
    
    private func categoryFilterChip(title: String, category: WordCategory?) -> some View {
        let isSelected = viewModel.selectedCategory == category
        return Button(action: {
            if viewModel.selectedCategory != category {
                viewModel.selectedCategory = category
                viewModel.startNewQuiz()
            }
        }) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundColor(isSelected ? .indigo : .secondary)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(
                    Capsule()
                        .fill(isSelected ? Color.indigo.opacity(0.15) : Color(UIColor.secondarySystemGroupedBackground))
                )
                .overlay(
                    Capsule()
                        .strokeBorder(isSelected ? Color.indigo : Color.secondary.opacity(0.2), lineWidth: 1)
                )
        }
        .buttonStyle(PlainButtonStyle())
    }
    
    // MARK: - Progress Section
    
    private var progressSection: some View {
        VStack(spacing: 8) {
            HStack {
                Text("\(L("Soru", "Question")) \(viewModel.currentIndex + 1) / \(viewModel.questions.count)")
                    .font(.subheadline.weight(.bold))
                    .foregroundColor(.secondary)
                
                Spacer()
                
                HStack(spacing: 4) {
                    Image(systemName: "checkmark.seal.fill")
                        .foregroundColor(.green)
                    Text("\(L("Skor", "Score")): \(viewModel.score)")
                        .font(.subheadline.weight(.semibold))
                }
            }
            
            ProgressView(
                value: Double(viewModel.currentIndex + (viewModel.isAnswerSubmitted ? 1 : 0)),
                total: Double(max(viewModel.questions.count, 1))
            )
            .tint(.indigo)
        }
    }
    
    // MARK: - Question Prompt Card
    
    private func questionPromptCard(for question: QuizQuestion) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(question.mode.subtitle.uppercased())
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundColor(.indigo)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Color.indigo.opacity(0.12))
                    .clipShape(Capsule())
                
                if let subHint = question.subHint {
                    Text(subHint)
                        .font(.caption2.weight(.semibold))
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
                
                Spacer()
                
                Button(action: {
                    SpeechManager.shared.speak(question.targetWord.english)
                }) {
                    Image(systemName: "speaker.wave.2.fill")
                        .font(.subheadline)
                        .foregroundColor(.blue)
                        .padding(8)
                        .background(Color.blue.opacity(0.1))
                        .clipShape(Circle())
                }
            }
            
            highlightedPromptText(for: question.promptText)
                .font(.title3.weight(.semibold))
                .foregroundColor(.primary)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.vertical, 6)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(UIColor.secondarySystemGroupedBackground))
        .cornerRadius(16)
        .shadow(color: Color.black.opacity(0.04), radius: 5, y: 2)
    }
    
    /// Renders `"________"` in bold, underlined, indigo style so the blank is visually emphasized.
    private func highlightedPromptText(for text: String) -> Text {
        let components = text.components(separatedBy: "________")
        guard components.count > 1 else {
            return Text(text)
        }
        
        var combined = Text("")
        for (index, part) in components.enumerated() {
            combined = combined + Text(part)
            if index < components.count - 1 {
                combined = combined + Text("  ________  ")
                    .fontWeight(.heavy)
                    .underline()
                    .foregroundColor(.indigo)
            }
        }
        return combined
    }
    
    // MARK: - Option Button (A-B-C-D)
    
    private func optionButton(letter: String, option: String, question: QuizQuestion) -> some View {
        let isSelected = viewModel.selectedOption == option
        let isCorrectOption = option == question.correctAnswer
        
        let borderColor: Color = {
            guard viewModel.isAnswerSubmitted else { return Color.secondary.opacity(0.25) }
            if isCorrectOption { return .green }
            if isSelected { return .red }
            return Color.secondary.opacity(0.2)
        }()
        
        let backgroundColor: Color = {
            guard viewModel.isAnswerSubmitted else { return Color(UIColor.secondarySystemGroupedBackground) }
            if isCorrectOption { return Color.green.opacity(0.16) }
            if isSelected { return Color.red.opacity(0.16) }
            return Color(UIColor.secondarySystemGroupedBackground)
        }()
        
        let badgeBackground: Color = {
            guard viewModel.isAnswerSubmitted else { return Color.indigo.opacity(0.12) }
            if isCorrectOption { return .green }
            if isSelected { return .red }
            return Color.secondary.opacity(0.15)
        }()
        
        let badgeForeground: Color = {
            guard viewModel.isAnswerSubmitted else { return .indigo }
            if isCorrectOption || isSelected { return .white }
            return .secondary
        }()
        
        return Button(action: {
            withAnimation(.easeInOut(duration: 0.2)) {
                viewModel.selectOption(option)
            }
        }) {
            HStack(spacing: 12) {
                Text("\(letter))")
                    .font(.subheadline.weight(.bold))
                    .foregroundColor(badgeForeground)
                    .frame(width: 34, height: 34)
                    .background(badgeBackground)
                    .clipShape(Circle())
                
                Text(option)
                    .font(.body.weight(.medium))
                    .foregroundColor(.primary)
                    .multilineTextAlignment(.leading)
                
                Spacer()
                
                if viewModel.isAnswerSubmitted {
                    if isCorrectOption {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)
                            .font(.title3)
                    } else if isSelected {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.red)
                            .font(.title3)
                    }
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(backgroundColor)
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(borderColor, lineWidth: viewModel.isAnswerSubmitted && (isCorrectOption || isSelected) ? 2 : 1)
            )
        }
        .buttonStyle(PlainButtonStyle())
        .disabled(viewModel.isAnswerSubmitted)
    }
    
    // MARK: - Explanation & Next Button
    
    private func explanationSection(for question: QuizQuestion) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: viewModel.isCurrentAnswerCorrect ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                    .foregroundColor(viewModel.isCurrentAnswerCorrect ? .green : .red)
                
                Text(viewModel.isCurrentAnswerCorrect
                     ? L("Doğru Cevap!", "Correct Answer!")
                     : L("Yanlış Cevap • Doğrusu: \(question.correctAnswer)", "Incorrect • Correct: \(question.correctAnswer)"))
                    .font(.subheadline.weight(.bold))
                    .foregroundColor(viewModel.isCurrentAnswerCorrect ? .green : .red)
                
                Spacer()
                
                PartOfSpeechBadge(category: question.targetWord.partOfSpeech)
            }
            
            Divider()
            
            Text("\(L("YDS Çözüm Özeti", "Word Summary")): \(question.targetWord.english)")
                .font(.caption.weight(.bold))
                .foregroundColor(.secondary)
            
            Text(question.explanation)
                .font(.footnote)
                .foregroundColor(.primary)
                .fixedSize(horizontal: false, vertical: true)
            
            Button(action: {
                withAnimation {
                    viewModel.nextQuestion()
                }
            }) {
                HStack {
                    Spacer()
                    Text(viewModel.currentIndex + 1 < viewModel.questions.count
                         ? L("Sonraki Soru", "Next Question")
                         : L("Sonuçları Gör", "See Results"))
                        .font(.headline)
                    Image(systemName: "arrow.right")
                        .font(.headline)
                    Spacer()
                }
                .foregroundColor(.white)
                .padding(.vertical, 14)
                .background(Color.indigo)
                .cornerRadius(12)
            }
            .padding(.top, 4)
        }
        .padding(16)
        .background(Color(UIColor.secondarySystemGroupedBackground))
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(viewModel.isCurrentAnswerCorrect ? Color.green.opacity(0.4) : Color.red.opacity(0.4), lineWidth: 1)
        )
    }
    
    // MARK: - Empty State
    
    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: "tray")
                .font(.system(size: 48))
                .foregroundColor(.secondary)
            Text(L("Bu kategoride henüz yeterli kelime bulunmuyor.", "Not enough words in this category yet."))
                .font(.headline)
                .multilineTextAlignment(.center)
            Text(L("Farklı bir kelime kategorisi seçebilir veya çalışma setlerinize yeni kelimeler ekleyebilirsiniz.", "You can choose another category or add new words to your study sets."))
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            
            if viewModel.selectedCategory != nil {
                Button(L("Tüm Kategorileri Göster", "Show All Categories")) {
                    viewModel.selectedCategory = nil
                    viewModel.startNewQuiz()
                }
                .buttonStyle(.borderedProminent)
                .tint(.indigo)
            }
            Spacer()
        }
        .padding()
    }
}

// MARK: - Quiz Summary View

struct QuizSummaryView: View {
    let score: Int
    let totalQuestions: Int
    let accuracyPercentage: Int
    let wrongWords: [Word]
    var showCloseButton: Bool = true
    let onRetryWrong: () -> Void
    let onRestartAll: () -> Void
    let onClose: () -> Void
    
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Score Header Card
                VStack(spacing: 12) {
                    Image(systemName: accuracyPercentage >= 70 ? "trophy.fill" : "chart.bar.doc.horizontal.fill")
                        .font(.system(size: 52))
                        .foregroundColor(accuracyPercentage >= 70 ? .yellow : .indigo)
                        .padding(.top, 8)
                    
                    Text(L("Test Tamamlandı!", "Test Complete!"))
                        .font(.title2.weight(.bold))
                    
                    Text("%\(accuracyPercentage)")
                        .font(.system(size: 46, weight: .heavy, design: .rounded))
                        .foregroundColor(accuracyPercentage >= 70 ? .green : .orange)
                    
                    Text(L(
                        "\(totalQuestions) soruda \(score) doğru • \(wrongWords.count) yanlış",
                        "\(score) correct out of \(totalQuestions) • \(wrongWords.count) wrong"
                    ))
                        .font(.subheadline.weight(.medium))
                        .foregroundColor(.secondary)
                }
                .padding(20)
                .frame(maxWidth: .infinity)
                .background(Color(UIColor.secondarySystemGroupedBackground))
                .cornerRadius(16)
                
                // Wrong Words List
                if !wrongWords.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Image(systemName: "exclamationmark.circle.fill")
                                .foregroundColor(.red)
                            Text("\(L("Yanlış Yapılan Kelimeler", "Incorrect Words")) (\(wrongWords.count))")
                                .font(.headline)
                            Spacer()
                        }
                        
                        ForEach(wrongWords) { word in
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Text(word.english)
                                        .font(.subheadline.weight(.bold))
                                    PartOfSpeechBadge(category: word.partOfSpeech)
                                    Spacer()
                                    if word.isLeech {
                                        Text(L("Zor Kelime", "Hard"))
                                            .font(.caption2.weight(.bold))
                                            .foregroundColor(.red)
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(Color.red.opacity(0.12))
                                            .clipShape(Capsule())
                                    }
                                    Text("\(word.wrongCount)x \(L("yanlış", "wrong"))")
                                        .font(.caption2.weight(.semibold))
                                        .foregroundColor(.secondary)
                                }
                                
                                Text(word.meaning)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                
                                if !word.synonyms.isEmpty {
                                    Text("≈ " + word.synonyms.joined(separator: ", "))
                                        .font(.caption2)
                                        .foregroundColor(.indigo)
                                }
                            }
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color(UIColor.tertiarySystemGroupedBackground))
                            .cornerRadius(10)
                        }
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(UIColor.secondarySystemGroupedBackground))
                    .cornerRadius(16)
                }
                
                // Action Buttons
                VStack(spacing: 12) {
                    if !wrongWords.isEmpty {
                        Button(action: onRetryWrong) {
                            HStack {
                                Image(systemName: "arrow.counterclockwise.circle.fill")
                                Text("\(L("Yanlışları Tekrar Çöz", "Retry Wrong Words")) (\(wrongWords.count))")
                                    .fontWeight(.bold)
                            }
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color.orange)
                            .cornerRadius(12)
                        }
                    }
                    
                    Button(action: onRestartAll) {
                        HStack {
                            Image(systemName: "gobackward")
                            Text(L("Yeni Test Başlat", "Start New Test"))
                                .fontWeight(.bold)
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color.indigo)
                        .cornerRadius(12)
                    }
                    
                    if showCloseButton {
                        Button(action: onClose) {
                            Text(L("Tamamla", "Done"))
                                .fontWeight(.semibold)
                                .foregroundColor(.secondary)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                        }
                    }
                }
            }
            .padding()
        }
    }
}

import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

typealias FlashcardView = FlashcardCardView

struct FlashcardSessionView: View {
    @EnvironmentObject var store: StudySetStore
    @EnvironmentObject var languageManager: LanguageManager
    @StateObject private var viewModel: FlashcardSessionViewModel
    @ObservedObject private var speechService = SpeechService.shared
    @State private var offset: CGSize = .zero
    @State private var flipped: Bool = false
    
    init(studySet: StudySet, store: StudySetStore, isShuffled: Bool) {
        _viewModel = StateObject(wrappedValue: FlashcardSessionViewModel(studySet: studySet, store: store, isShuffled: isShuffled))
    }
    
    var body: some View {
        VStack {
            if viewModel.isFinished {
                VStack(spacing: 20) {
                    Image(systemName: "party.popper.fill")
                        .font(.system(size: 60))
                        .foregroundColor(.blue)
                    Text(L("Bu setteki tüm tekrar kartlarını tamamladın!", "You've studied all due cards in this set!"))
                        .font(.title2)
                        .fontWeight(.bold)
                        .multilineTextAlignment(.center)
                    
                    Button(L("Kartları Sıfırla", "Reset Flashcards")) {
                        withAnimation {
                            viewModel.resetProgress()
                        }
                    }
                    .buttonStyle(.borderedProminent)
                }
                .padding()
            } else {
                // Progress Counter & Accent Pill Centered
                HStack {
                    Spacer()
                    Text("\(viewModel.currentIndex + 1) / \(viewModel.totalCardsInRound)")
                        .font(.headline)
                        .foregroundColor(.secondary)
                    Spacer()
                }
                .padding(.top, 8)
                
                ZStack {
                    if let card = viewModel.currentCard {
                        FlashcardCardView(card: card, flipped: $flipped)
                            .frame(maxWidth: 600)
                            .overlay(
                                ZStack {
                                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                                        .fill(offset.width > 0 ? Color.green : Color.red)
                                        .opacity(min(Double(abs(offset.width) / 300.0), 0.4))
                                    
                                    if offset.width > 40 {
                                        VStack {
                                            Text(L("BİLİYORUM", "I KNOW"))
                                                .font(.system(size: 36, weight: .heavy, design: .rounded))
                                                .foregroundColor(.green)
                                                .padding(12)
                                                .background(
                                                    RoundedRectangle(cornerRadius: 12)
                                                        .stroke(Color.green, lineWidth: 4)
                                                )
                                                .rotationEffect(.degrees(-15))
                                            Spacer()
                                        }
                                        .padding(.top, 40)
                                        .opacity(min(Double(abs(offset.width) / 100.0), 1.0))
                                    } else if offset.width < -40 {
                                        VStack {
                                            Text(L("BİLMİYORUM", "DON'T KNOW"))
                                                .font(.system(size: 36, weight: .heavy, design: .rounded))
                                                .foregroundColor(.red)
                                                .padding(12)
                                                .background(
                                                    RoundedRectangle(cornerRadius: 12)
                                                        .stroke(Color.red, lineWidth: 4)
                                                )
                                                .rotationEffect(.degrees(15))
                                            Spacer()
                                        }
                                        .padding(.top, 40)
                                        .opacity(min(Double(abs(offset.width) / 100.0), 1.0))
                                    }
                                }
                                .frame(maxWidth: 600)
                            )
                            .zIndex(1)
                            .offset(x: offset.width, y: offset.height)
                            .rotationEffect(.degrees(Double(offset.width / 10)))
                            .gesture(
                                DragGesture()
                                    .onChanged { gesture in
                                        offset = gesture.translation
                                    }
                                    .onEnded { gesture in
                                        handleSwipe(for: card, translation: gesture.translation)
                                    }
                            )
                            .animation(.spring(), value: offset)
                    }
                }
                .padding()
                
                HStack {
                    // Left counter (Don't Know)
                    VStack {
                        Text("\(viewModel.sessionUnknownCount)")
                            .font(.title2.bold())
                            .foregroundColor(.red)
                        Text(L("Bilmiyorum", "Don't Know"))
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .frame(width: 80)
                    
                    Spacer()
                    
                    HStack(spacing: 30) {
                        Button(action: {
                            if let card = viewModel.currentCard {
                                triggerSwipeImpact(isRightSwipe: false)
                                SpeechService.shared.stopSpeaking()
                                withAnimation {
                                    offset = CGSize(width: -500, height: 0)
                                }
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                                    viewModel.swipeLeft(on: card)
                                    offset = .zero
                                    flipped = false
                                }
                            }
                        }) {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 50))
                                .foregroundColor(.red)
                        }
                        
                        Button(action: {
                            if let card = viewModel.currentCard {
                                triggerSwipeImpact(isRightSwipe: true)
                                SpeechService.shared.stopSpeaking()
                                withAnimation {
                                    offset = CGSize(width: 500, height: 0)
                                }
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                                    viewModel.swipeRight(on: card)
                                    offset = .zero
                                    flipped = false
                                }
                            }
                        }) {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 50))
                                .foregroundColor(.green)
                        }
                    }
                    
                    Spacer()
                    
                    // Right Counter (I Know)
                    VStack {
                        Text("\(viewModel.sessionKnownCount)")
                            .font(.title2.bold())
                            .foregroundColor(.green)
                        Text(L("Biliyorum", "I Know"))
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .frame(width: 80)
                }
                .frame(maxWidth: 600)
                .padding(.horizontal, 20)
                .padding(.bottom, 15)
            }
        }
        .navigationTitle(L("Kelime Kartları", "Flashcards"))
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear {
            SpeechService.shared.stopSpeaking()
        }
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                HStack(spacing: 10) {
                    Menu {
                        Picker(L("Aksan Seçimi", "Accent"), selection: $speechService.selectedAccent) {
                            ForEach(SpeechAccent.allCases) { accent in
                                Text(accent.displayName).tag(accent)
                            }
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "speaker.wave.2.circle.fill")
                            Text(speechService.selectedAccent.shortTitle)
                                .font(.caption.weight(.bold))
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.blue.opacity(0.12))
                        .clipShape(Capsule())
                    }
                    
                    Button(L("Sıfırla", "Reset")) {
                        withAnimation {
                            viewModel.resetProgress()
                        }
                    }
                }
            }
        }
    }
    
    private func handleSwipe(for card: Word, translation: CGSize) {
        let swipeThreshold: CGFloat = 100
        
        if translation.width > swipeThreshold {
            // Swiped right - "Known"
            triggerSwipeImpact(isRightSwipe: true)
            SpeechService.shared.stopSpeaking()
            withAnimation {
                offset = CGSize(width: 500, height: 0)
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                viewModel.swipeRight(on: card)
                offset = .zero
                flipped = false
            }
        } else if translation.width < -swipeThreshold {
            // Swiped left - "Don't know"
            triggerSwipeImpact(isRightSwipe: false)
            SpeechService.shared.stopSpeaking()
            withAnimation {
                offset = CGSize(width: -500, height: 0)
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                viewModel.swipeLeft(on: card)
                offset = .zero
                flipped = false
            }
        } else {
            // Return to center
            withAnimation(.spring()) {
                offset = .zero
            }
        }
    }
    
    private func triggerSwipeImpact(isRightSwipe: Bool) {
        #if canImport(UIKit)
        let generator = UIImpactFeedbackGenerator(style: isRightSwipe ? .medium : .rigid)
        generator.prepare()
        generator.impactOccurred()
        #endif
    }
}

// Subview for the individual card
struct FlashcardCardView: View {
    let card: Word
    @Binding var flipped: Bool
    @ObservedObject private var speechService = SpeechService.shared
    
    private var trimmedCollocation: String? {
        guard let collocation = card.collocation?.trimmingCharacters(in: .whitespacesAndNewlines),
              !collocation.isEmpty else {
            return nil
        }
        return collocation
    }
    
    private var cleanedSynonyms: [String] {
        card.synonyms
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }
    
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color(UIColor.secondarySystemBackground))
                .shadow(radius: 5)
            
            VStack(spacing: 12) {
                // Top Header Bar: Part of Speech Badge & SRS Status
                HStack(spacing: 8) {
                    PartOfSpeechBadge(category: card.partOfSpeech)
                    
                    if card.isLeech {
                        HStack(spacing: 4) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .font(.system(size: 10, weight: .bold))
                            Text(L("Zor Kelime", "Hard"))
                                .font(.caption2.weight(.semibold))
                        }
                        .foregroundColor(.red)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.red.opacity(0.12))
                        .clipShape(Capsule())
                    }
                    
                    Spacer()
                    
                    // Minimalist SRS Mastery Dots (0-5)
                    HStack(spacing: 4) {
                        ForEach(1...5, id: \.self) { level in
                            Circle()
                                .fill(level <= card.masteryLevel ? Color.green : Color.secondary.opacity(0.25))
                                .frame(width: 6, height: 6)
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 18)
                
                Spacer()
                
                if !flipped {
                    VStack(spacing: 14) {
                        // Word + Minimalist Speaker Button
                        HStack(alignment: .center, spacing: 10) {
                            Text(card.word)
                                .font(.largeTitle)
                                .fontWeight(.bold)
                                .multilineTextAlignment(.center)
                            
                            Button(action: {
                                speechService.speak(card.word)
                            }) {
                                Image(systemName: "speaker.wave.2.fill")
                                    .font(.title3)
                                    .foregroundColor(.blue)
                                    .padding(10)
                                    .background(Color.blue.opacity(0.12))
                                    .clipShape(Circle())
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                        .padding(.horizontal)
                        
                        // Collocation Badge (if present)
                        if let collocation = trimmedCollocation {
                            CollocationBadge(collocation: collocation)
                                .padding(.horizontal, 16)
                        }
                        
                        // Synonyms Tags (if present)
                        if !cleanedSynonyms.isEmpty {
                            SynonymsTagRow(synonyms: cleanedSynonyms)
                                .padding(.horizontal, 16)
                        }
                    }
                } else {
                    VStack(spacing: 12) {
                        HStack(alignment: .center, spacing: 8) {
                            Text(card.meaning)
                                .font(.title2)
                                .fontWeight(.semibold)
                                .multilineTextAlignment(.center)
                            
                            Button(action: {
                                speechService.speak(card.word)
                            }) {
                                Image(systemName: "speaker.wave.2.fill")
                                    .font(.subheadline)
                                    .foregroundColor(.blue)
                                    .padding(8)
                                    .background(Color.blue.opacity(0.12))
                                    .clipShape(Circle())
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                        .padding(.horizontal)
                        
                        if let collocation = trimmedCollocation {
                            CollocationBadge(collocation: collocation)
                                .padding(.horizontal, 16)
                        }
                        
                        if !cleanedSynonyms.isEmpty {
                            SynonymsTagRow(synonyms: cleanedSynonyms)
                                .padding(.horizontal, 16)
                        }
                        
                        if !card.exampleSentence.isEmpty {
                            Divider()
                                .padding(.vertical, 6)
                                .padding(.horizontal)
                            
                            let englishPart = card.exampleSentence.components(separatedBy: " (").first ?? card.exampleSentence
                            
                            // Example Sentence + Minimalist Speaker Button
                            HStack(alignment: .center, spacing: 10) {
                                Text(card.exampleSentence)
                                    .font(.callout)
                                    .italic()
                                    .foregroundColor(.secondary)
                                    .multilineTextAlignment(.leading)
                                
                                Button(action: {
                                    speechService.speak(englishPart)
                                }) {
                                    Image(systemName: "speaker.wave.2.fill")
                                        .font(.subheadline)
                                        .foregroundColor(.blue)
                                        .padding(9)
                                        .background(Color.blue.opacity(0.12))
                                        .clipShape(Circle())
                                }
                                .buttonStyle(PlainButtonStyle())
                            }
                            .padding(.horizontal, 18)
                        }
                    }
                }
                
                Spacer()
            }
            .rotation3DEffect(
                .degrees(flipped ? 180 : 0),
                axis: (x: 0.0, y: 1.0, z: 0.0)
            )
        }
        .frame(height: 420)
        .rotation3DEffect(
            .degrees(flipped ? 180 : 0),
            axis: (x: 0.0, y: 1.0, z: 0.0)
        )
        .onTapGesture {
            withAnimation(.spring()) {
                flipped.toggle()
            }
        }
    }
}

// MARK: - Minimalist Badge Components

struct PartOfSpeechBadge: View {
    let category: WordCategory
    
    private var badgeColor: Color {
        switch category {
        case .verb: return .blue
        case .noun: return .indigo
        case .adjective: return .teal
        case .adverb: return .orange
        case .phrasalVerb: return .purple
        case .conjunction: return .pink
        case .preposition: return .mint
        }
    }
    
    var body: some View {
        Text(category.displayName.uppercased())
            .font(.system(size: 11, weight: .bold, design: .rounded))
            .tracking(0.5)
            .foregroundColor(badgeColor)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(badgeColor.opacity(0.12))
            .clipShape(Capsule())
    }
}

struct CollocationBadge: View {
    let collocation: String
    
    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: "link")
                .font(.system(size: 11, weight: .semibold))
            Text(collocation)
                .font(.caption.weight(.medium))
                .lineLimit(2)
                .multilineTextAlignment(.center)
        }
        .foregroundColor(.primary.opacity(0.8))
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color(UIColor.tertiarySystemFill))
        )
    }
}

struct SynonymsTagRow: View {
    let synonyms: [String]
    
    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(synonyms, id: \.self) { synonym in
                    HStack(spacing: 3) {
                        Text("≈")
                            .font(.caption2.bold())
                            .foregroundColor(.secondary)
                        Text(synonym)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(
                        Capsule()
                            .strokeBorder(Color.secondary.opacity(0.25), lineWidth: 1)
                            .background(Capsule().fill(Color(UIColor.systemBackground).opacity(0.6)))
                    )
                }
            }
        }
    }
}

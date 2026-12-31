import Foundation

struct QuizGenerator {
    static let shared = QuizGenerator()
    
    // Curated fallback distractors by WordCategory for small study sets
    private static let fallbackCategoryWords: [WordCategory: [String]] = [
        .verb: ["undermine", "exacerbate", "foster", "implement", "scrutinize", "hinder", "reinforce", "alleviate"],
        .noun: ["ambiguity", "incentive", "consensus", "deficit", "precaution", "constraint", "ramification", "fluctuation"],
        .adjective: ["inevitable", "plausible", "detrimental", "profound", "redundant", "susceptible", "ambiguous", "resilient"],
        .adverb: ["substantially", "exclusively", "predominantly", "inadvertently", "drastically", "consequently", "merely", "virtually"],
        .phrasalVerb: ["account for", "stem from", "call for", "rule out", "cope with", "put forward", "carry out", "give rise to"],
        .conjunction: ["nevertheless", "whereas", "furthermore", "provided that", "albeit", "consequently", "nonetheless", "inasmuch as"],
        .preposition: ["regardless of", "in terms of", "by means of", "on behalf of", "prior to", "in accordance with", "apart from", "owing to"]
    ]
    
    private static let fallbackTurkishMeanings: [String] = [
        "Göz ardı etmek, ihmal etmek",
        "Kapsamlı bir şekilde incelemek",
        "Önemli ölçüde katkıda bulunmak",
        "Beklenmedik sonuçlara yol açmak",
        "Karşılıklı mutabakat sağlamak",
        "Kalıcı etkiler bırakmak",
        "Belirsizliği ortadan kaldırmak",
        "Geçici olarak askıya almak"
    ]
    
    /// Generates dynamic YDS quiz questions from a given word pool, mode, optional category filter, and question count.
    static func generateQuestions(
        from allWords: [Word],
        mode: QuizMode,
        category: WordCategory? = nil,
        count: Int = 10,
        distractorPool: [Word]? = nil
    ) -> [QuizQuestion] {
        // 1. Filter by category if specified
        let categoryFiltered: [Word]
        if let category = category {
            categoryFiltered = allWords.filter { $0.partOfSpeech == category }
        } else {
            categoryFiltered = allWords
        }
        
        guard !categoryFiltered.isEmpty else { return [] }
        
        // 2. For synonymMatch mode, prefer words that have non-empty synonyms
        let candidatePool: [Word]
        if mode == .synonymMatch {
            let withSynonyms = categoryFiltered.filter { !cleanedSynonyms(for: $0).isEmpty }
            candidatePool = withSynonyms.isEmpty ? categoryFiltered : withSynonyms
        } else {
            candidatePool = categoryFiltered
        }
        
        // 3. Prioritize via SRS: high wrongCount or due words first
        let prioritizedWords = prioritizeBySRS(words: candidatePool)
        let selectedWords = Array(prioritizedWords.prefix(max(1, count)))
        let fullDistractorPool = distractorPool ?? allWords
        
        // 4. Build a QuizQuestion for each selected word
        return selectedWords.map { targetWord in
            buildQuestion(for: targetWord, requestedMode: mode, fullPool: fullDistractorPool)
        }
    }
    
    /// Prioritizes words with higher `wrongCount` and `nextReviewDate <= Date()`.
    static func prioritizeBySRS(words: [Word]) -> [Word] {
        let now = Date()
        let shuffledBase = words.shuffled()
        
        return shuffledBase.sorted { lhs, rhs in
            let lhsIsDueOrWrong = lhs.wrongCount > 0 || lhs.nextReviewDate <= now
            let rhsIsDueOrWrong = rhs.wrongCount > 0 || rhs.nextReviewDate <= now
            
            if lhs.wrongCount != rhs.wrongCount {
                return lhs.wrongCount > rhs.wrongCount
            }
            if lhsIsDueOrWrong != rhsIsDueOrWrong {
                return lhsIsDueOrWrong && !rhsIsDueOrWrong
            }
            if lhs.masteryLevel != rhs.masteryLevel {
                return lhs.masteryLevel < rhs.masteryLevel
            }
            return lhs.nextReviewDate < rhs.nextReviewDate
        }
    }
    
    /// Builds a single question for `targetWord` according to `requestedMode`, with automatic fallback to `.meaning`.
    static func buildQuestion(
        for targetWord: Word,
        requestedMode: QuizMode,
        fullPool: [Word]
    ) -> QuizQuestion {
        switch requestedMode {
        case .clozeTest:
            if let clozeQuestion = makeClozeQuestion(for: targetWord, fullPool: fullPool) {
                return clozeQuestion
            }
            return makeMeaningQuestion(for: targetWord, fullPool: fullPool)
            
        case .synonymMatch:
            if let synonymQuestion = makeSynonymQuestion(for: targetWord, fullPool: fullPool) {
                return synonymQuestion
            }
            return makeMeaningQuestion(for: targetWord, fullPool: fullPool)
            
        case .meaning:
            return makeMeaningQuestion(for: targetWord, fullPool: fullPool)
        }
    }
    
    // MARK: - Cloze Test Builder
    
    private static func makeClozeQuestion(for word: Word, fullPool: [Word]) -> QuizQuestion? {
        let rawSentence = word.exampleSentence.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !rawSentence.isEmpty else { return nil }
        
        // Separate English sentence from optional parenthesized Turkish translation so the prompt doesn't leak the answer
        let englishSentence = extractEnglishSentence(from: rawSentence)
        guard !englishSentence.isEmpty,
              let maskedSentence = maskTargetWord(word.english, in: englishSentence) else {
            return nil
        }
        
        // Lowercase every option, so capital letters do not give the answer away
        let correctAnswer = word.english.lowercased()
        
        // Distractors from the same partOfSpeech category
        var distractors = fullPool
            .filter {
                $0.id != word.id &&
                $0.partOfSpeech == word.partOfSpeech &&
                $0.english.caseInsensitiveCompare(correctAnswer) != .orderedSame
            }
            .map { $0.english.lowercased() }
            .shuffled()
        
        // Supplement from same-category fallback bank if needed
        if distractors.count < 3 {
            let categoryFallbacks = (fallbackCategoryWords[word.partOfSpeech] ?? [])
                .filter { candidate in
                    candidate.caseInsensitiveCompare(correctAnswer) != .orderedSame &&
                    !distractors.contains(where: { $0.caseInsensitiveCompare(candidate) == .orderedSame })
                }
                .shuffled()
            distractors.append(contentsOf: categoryFallbacks)
        }
        
        // Final fallback from other words in pool if still < 3
        if distractors.count < 3 {
            let otherPoolWords = fullPool
                .map { $0.english.lowercased() }
                .filter { candidate in
                    candidate.caseInsensitiveCompare(correctAnswer) != .orderedSame &&
                    !distractors.contains(where: { $0.caseInsensitiveCompare(candidate) == .orderedSame })
                }
                .shuffled()
            distractors.append(contentsOf: otherPoolWords)
        }
        
        var options = Array(distractors.prefix(3))
        options.append(correctAnswer)
        options.shuffle()
        
        let hint: String
        if let collocation = word.collocation, !collocation.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            hint = "\(word.partOfSpeech.displayName) • \(L("İpucu", "Hint")): \(collocation)"
        } else {
            hint = "\(L("Kelime Türü", "Part of Speech")): \(word.partOfSpeech.displayName)"
        }
        
        return QuizQuestion(
            targetWord: word,
            mode: .clozeTest,
            promptText: maskedSentence,
            subHint: hint,
            options: options,
            correctAnswer: correctAnswer,
            explanation: buildExplanation(for: word)
        )
    }
    
    /// Masks `targetWord` inside `sentence` case-insensitively, including common English inflectional suffixes.
    static func maskTargetWord(_ targetWord: String, in sentence: String) -> String? {
        let trimmedTarget = targetWord.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTarget.isEmpty else { return nil }
        
        let parts = trimmedTarget
            .components(separatedBy: .whitespaces)
            .filter { !$0.isEmpty }
        
        guard !parts.isEmpty else { return nil }
        
        var regexPatterns: [String] = []
        
        if parts.count == 1 {
            let root = parts[0]
            let stem = stemForInflection(root)
            let escapedFull = NSRegularExpression.escapedPattern(for: root)
            let escapedStem = NSRegularExpression.escapedPattern(for: stem)
            
            // Match exact word + suffixes OR stem + inflectional endings (-s, -es, -ies, -d, -ed, -ied, -ing, -ly, -er, -est, -tion, -ment)
            regexPatterns.append("\\b(?:\(escapedFull)|\(escapedStem))(?:s|es|ies|d|ed|ied|ing|ly|er|est)?\\b")
        } else {
            // Multi-word expression / Phrasal Verb (e.g. "bring about" -> "brought about", "bringing about", "brings about")
            let firstWord = parts[0]
            let restJoined = parts.dropFirst()
                .map { NSRegularExpression.escapedPattern(for: $0) }
                .joined(separator: "\\s+")
            let firstVariations = inflectedFirstWordPattern(for: firstWord)
            regexPatterns.append("\\b\(firstVariations)\\s+\(restJoined)\\b")
            
            let exactPhrase = parts.map { NSRegularExpression.escapedPattern(for: $0) }.joined(separator: "\\s+")
            regexPatterns.append("\\b\(exactPhrase)(?:s|es|ed|d|ing)?\\b")
        }
        
        for pattern in regexPatterns {
            if let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) {
                let range = NSRange(sentence.startIndex..<sentence.endIndex, in: sentence)
                if regex.firstMatch(in: sentence, options: [], range: range) != nil {
                    return regex.stringByReplacingMatches(in: sentence, options: [], range: range, withTemplate: "________")
                }
            }
        }
        
        return nil
    }
    
    private static func stemForInflection(_ word: String) -> String {
        let lower = word.lowercased()
        if lower.count > 4 {
            if lower.hasSuffix("e") || lower.hasSuffix("y") {
                return String(word.dropLast())
            }
        }
        return word
    }
    
    private static func inflectedFirstWordPattern(for verb: String) -> String {
        let lower = verb.lowercased()
        let irregularMap: [String: [String]] = [
            "bring": ["bring", "brings", "brought", "bringing"],
            "take": ["take", "takes", "took", "taken", "taking"],
            "give": ["give", "gives", "gave", "given", "giving"],
            "come": ["come", "comes", "came", "coming"],
            "go": ["go", "goes", "went", "gone", "going"],
            "make": ["make", "makes", "made", "making"],
            "put": ["put", "puts", "putting"],
            "set": ["set", "sets", "setting"],
            "get": ["get", "gets", "got", "gotten", "getting"],
            "keep": ["keep", "keeps", "kept", "keeping"],
            "break": ["break", "breaks", "broke", "broken", "breaking"],
            "run": ["run", "runs", "ran", "running"],
            "fall": ["fall", "falls", "fell", "fallen", "falling"],
            "hold": ["hold", "holds", "held", "holding"],
            "stand": ["stand", "stands", "stood", "standing"],
            "lead": ["lead", "leads", "led", "leading"]
        ]
        
        if let forms = irregularMap[lower] {
            let joined = forms.map { NSRegularExpression.escapedPattern(for: $0) }.joined(separator: "|")
            return "(?:\(joined))"
        }
        
        let stem = stemForInflection(verb)
        let escapedVerb = NSRegularExpression.escapedPattern(for: verb)
        let escapedStem = NSRegularExpression.escapedPattern(for: stem)
        return "(?:\(escapedVerb)|\(escapedStem))(?:s|es|ies|d|ed|ied|ing)?"
    }
    
    private static func extractEnglishSentence(from exampleSentence: String) -> String {
        if let parenRange = exampleSentence.range(of: " (") {
            return String(exampleSentence[..<parenRange.lowerBound]).trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return exampleSentence
    }
    
    // MARK: - Synonym Match Builder
    
    private static func makeSynonymQuestion(for word: Word, fullPool: [Word]) -> QuizQuestion? {
        let validSynonyms = cleanedSynonyms(for: word)
        guard let correctAnswer = validSynonyms.randomElement() else {
            return nil
        }
        
        let forbiddenSet = Set(([word.english] + validSynonyms).map { $0.lowercased() })
        
        // Collect distractors from other words' synonyms and headwords
        var candidateDistractors: [String] = []
        for otherWord in fullPool where otherWord.id != word.id {
            for syn in cleanedSynonyms(for: otherWord) {
                if !forbiddenSet.contains(syn.lowercased()) {
                    candidateDistractors.append(syn)
                }
            }
            if !forbiddenSet.contains(otherWord.english.lowercased()) {
                candidateDistractors.append(otherWord.english)
            }
        }
        
        // Deduplicate case-insensitively and shuffle
        var uniqueDistractors: [String] = []
        var seen = forbiddenSet
        for item in candidateDistractors.shuffled() {
            let key = item.lowercased()
            if !seen.contains(key) {
                seen.insert(key)
                uniqueDistractors.append(item)
            }
        }
        
        // Supplement from category fallbacks if needed
        if uniqueDistractors.count < 3 {
            let categoryFallbacks = (fallbackCategoryWords[word.partOfSpeech] ?? fallbackCategoryWords[.verb] ?? []).shuffled()
            for item in categoryFallbacks {
                let key = item.lowercased()
                if !seen.contains(key) {
                    seen.insert(key)
                    uniqueDistractors.append(item)
                }
                if uniqueDistractors.count >= 3 { break }
            }
        }
        
        var options = Array(uniqueDistractors.prefix(3))
        options.append(correctAnswer)
        options.shuffle()
        
        return QuizQuestion(
            targetWord: word,
            mode: .synonymMatch,
            promptText: L(
                "\"\(word.english)\" kelimesinin YDS'de en yakın eş anlamlısı aşağıdakilerden hangisidir?",
                "Which of the following is the closest synonym of \"\(word.english)\"?"
            ),
            subHint: "\(L("Kelime Türü", "Part of Speech")): \(word.partOfSpeech.displayName)",
            options: options,
            correctAnswer: correctAnswer,
            explanation: buildExplanation(for: word)
        )
    }
    
    // MARK: - Classic Meaning Builder
    
    private static func makeMeaningQuestion(for word: Word, fullPool: [Word]) -> QuizQuestion {
        let correctAnswer = word.meaning
        var seen: Set<String> = [correctAnswer.lowercased()]
        var distractors: [String] = []
        
        let otherMeanings = fullPool
            .filter { $0.id != word.id }
            .map { $0.meaning }
            .shuffled()
        
        for meaning in otherMeanings {
            let key = meaning.lowercased()
            if !seen.contains(key) {
                seen.insert(key)
                distractors.append(meaning)
            }
            if distractors.count >= 3 { break }
        }
        
        if distractors.count < 3 {
            for fallback in fallbackTurkishMeanings.shuffled() {
                let key = fallback.lowercased()
                if !seen.contains(key) {
                    seen.insert(key)
                    distractors.append(fallback)
                }
                if distractors.count >= 3 { break }
            }
        }
        
        var options = Array(distractors.prefix(3))
        options.append(correctAnswer)
        options.shuffle()
        
        return QuizQuestion(
            targetWord: word,
            mode: .meaning,
            promptText: L(
                "\"\(word.english)\" kelimesinin Türkçe karşılığı aşağıdakilerden hangisidir?",
                "What is the meaning of \"\(word.english)\"?"
            ),
            subHint: "\(L("Kelime Türü", "Part of Speech")): \(word.partOfSpeech.displayName)",
            options: options,
            correctAnswer: correctAnswer,
            explanation: buildExplanation(for: word)
        )
    }
    
    // MARK: - Helpers
    
    private static func cleanedSynonyms(for word: Word) -> [String] {
        word.synonyms
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }
    
    static func buildExplanation(for word: Word) -> String {
        var lines: [String] = []
        lines.append("• \(L("Anlam", "Meaning")): \(word.meaning) (\(word.partOfSpeech.displayName))")
        
        let syns = cleanedSynonyms(for: word)
        if !syns.isEmpty {
            lines.append("• \(L("Eş Anlamlılar", "Synonyms")): \(syns.joined(separator: ", "))")
        }
        
        if let collocation = word.collocation?.trimmingCharacters(in: .whitespacesAndNewlines), !collocation.isEmpty {
            lines.append("• \(L("Kalıp / Kullanım", "Collocation")): \(collocation)")
        }
        
        let sentence = word.exampleSentence.trimmingCharacters(in: .whitespacesAndNewlines)
        if !sentence.isEmpty {
            lines.append("• \(L("Örnek Cümle", "Example")): \(sentence)")
        }
        
        return lines.joined(separator: "\n")
    }
}

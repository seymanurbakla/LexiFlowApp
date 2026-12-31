import XCTest
@testable import AppModule

final class QuizGeneratorTests: XCTestCase {
    private let words = StudySetStore.makeSampleStudySets().flatMap(\.cards)
    
    func testEveryModeGivesValidQuestions() {
        for mode in QuizMode.allCases {
            let questions = QuizGenerator.generateQuestions(from: words, mode: mode)
            XCTAssertEqual(questions.count, 10)
            for question in questions {
                XCTAssertEqual(Set(question.options).count, 4, "\(mode) \(question.targetWord.word)")
                XCTAssertTrue(question.options.contains(question.correctAnswer))
            }
        }
    }
    
    func testClozeDoesNotRevealTheAnswer() {
        let questions = QuizGenerator.generateQuestions(from: words, mode: .clozeTest, count: words.count)
            .filter { $0.mode == .clozeTest }
        XCTAssertFalse(questions.isEmpty)
        for question in questions {
            XCTAssertTrue(question.promptText.contains("________"))
            XCTAssertFalse(question.promptText.lowercased().contains(question.correctAnswer))
            XCTAssertEqual(question.options, question.options.map { $0.lowercased() })
        }
    }
}

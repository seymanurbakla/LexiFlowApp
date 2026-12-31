import Foundation

struct StudySet: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var title: String
    var cards: [Word]
    
    init(id: UUID = UUID(), title: String, cards: [Word] = []) {
        self.id = id
        self.title = title
        self.cards = cards
    }
}

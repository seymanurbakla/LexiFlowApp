import AVFoundation

class SpeechManager: ObservableObject {
    static let shared = SpeechManager()
    
    private init() {}
    
    func speak(_ text: String, language: String? = nil) {
        if let language = language, let accent = SpeechAccent(rawValue: language) {
            SpeechService.shared.speak(text, accent: accent)
        } else {
            SpeechService.shared.speak(text)
        }
    }
    
    func stopSpeaking() {
        SpeechService.shared.stopSpeaking()
    }
}

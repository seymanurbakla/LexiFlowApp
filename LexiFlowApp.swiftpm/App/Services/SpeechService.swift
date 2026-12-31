import AVFoundation
import Foundation
import SwiftUI

enum SpeechAccent: String, CaseIterable, Codable, Identifiable {
    case us = "en-US"
    case gb = "en-GB"
    
    var id: String { rawValue }
    
    var shortTitle: String {
        switch self {
        case .us: return "US"
        case .gb: return "UK"
        }
    }
    
    var displayName: String {
        switch self {
        case .us: return L("Amerikan (en-US)", "American (en-US)")
        case .gb: return L("İngiliz (en-GB)", "British (en-GB)")
        }
    }
}

final class SpeechService: NSObject, ObservableObject, AVSpeechSynthesizerDelegate, @unchecked Sendable {
    static let shared = SpeechService()
    
    private let synthesizer = AVSpeechSynthesizer()
    private let accentDefaultsKey = "lexiflow_selected_speech_accent"
    
    /// Default academic speech rate for clear comprehension
    let defaultRate: Float = 0.45
    
    @Published var selectedAccent: SpeechAccent {
        didSet {
            UserDefaults.standard.set(selectedAccent.rawValue, forKey: accentDefaultsKey)
        }
    }
    
    @Published private(set) var isSpeaking: Bool = false
    @Published private(set) var currentlySpeakingText: String? = nil
    
    override private init() {
        if let savedRaw = UserDefaults.standard.string(forKey: accentDefaultsKey),
           let savedAccent = SpeechAccent(rawValue: savedRaw) {
            self.selectedAccent = savedAccent
        } else {
            self.selectedAccent = .us
        }
        
        super.init()
        synthesizer.delegate = self
        configureAudioSession()
    }
    
    /// Configures `AVAudioSession` so speech works even when the device is in silent mode.
    func configureAudioSession() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
            try session.setActive(true, options: .notifyOthersOnDeactivation)
        } catch {
            print("SpeechService audio session setup failed: \(error.localizedDescription)")
        }
    }
    
    /// Speaks the provided text using the selected accent (`en-US` or `en-GB`) at rate `0.45`.
    /// If already speaking, stops ongoing speech immediately.
    func speak(_ text: String, accent: SpeechAccent? = nil, rate: Float? = nil) {
        let cleaned = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { return }
        
        if synthesizer.isSpeaking {
            let wasSpeakingSameText = (currentlySpeakingText == cleaned)
            stopSpeaking()
            if wasSpeakingSameText {
                return
            }
        }
        
        configureAudioSession()
        
        let targetAccent = accent ?? selectedAccent
        let utterance = AVSpeechUtterance(string: cleaned)
        utterance.voice = AVSpeechSynthesisVoice(language: targetAccent.rawValue)
            ?? AVSpeechSynthesisVoice(language: SpeechAccent.us.rawValue)
        utterance.rate = rate ?? defaultRate
        utterance.pitchMultiplier = 1.0
        utterance.volume = 1.0
        
        currentlySpeakingText = cleaned
        isSpeaking = true
        synthesizer.speak(utterance)
    }
    
    /// Stops any ongoing speech immediately.
    func stopSpeaking() {
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
        DispatchQueue.main.async {
            self.isSpeaking = false
            self.currentlySpeakingText = nil
        }
    }
    
    // MARK: - AVSpeechSynthesizerDelegate
    
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        DispatchQueue.main.async {
            self.isSpeaking = false
            self.currentlySpeakingText = nil
        }
    }
    
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        DispatchQueue.main.async {
            self.isSpeaking = false
            self.currentlySpeakingText = nil
        }
    }
}

import AVFoundation

/// Reads a reply aloud a sentence or two at a time, announcing each piece as it starts so
/// the glasses can show the words being spoken. Callbacks arrive on the main thread.
final class Speaker: NSObject, AVSpeechSynthesizerDelegate {
  var onChunk: ((String) -> Void)?
  var onFinished: (() -> Void)?

  private let synthesizer = AVSpeechSynthesizer()
  private var remaining = 0

  override init() {
    super.init()
    synthesizer.delegate = self
  }

  func speak(_ text: String, language: String) {
    let chunks = Self.chunks(of: text)
    remaining = chunks.count
    guard !chunks.isEmpty else {
      onFinished?()
      return
    }
    for chunk in chunks {
      let utterance = AVSpeechUtterance(string: chunk)
      utterance.voice = AVSpeechSynthesisVoice(language: language)
      synthesizer.speak(utterance)
    }
  }

  /// Cuts speech off without reporting `onFinished`.
  func stop() {
    remaining = 0
    synthesizer.stopSpeaking(at: .immediate)
  }

  /// Splits text at sentence boundaries into pieces short enough for the in-lens display.
  static func chunks(of text: String, limit: Int = 160) -> [String] {
    var sentences: [String] = []
    text.enumerateSubstrings(in: text.startIndex..., options: .bySentences) { sentence, _, _, _ in
      let trimmed = (sentence ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
      if !trimmed.isEmpty { sentences.append(trimmed) }
    }
    var chunks: [String] = []
    for sentence in sentences {
      if let last = chunks.last, last.count + sentence.count + 1 <= limit {
        chunks[chunks.count - 1] = last + " " + sentence
      } else {
        chunks.append(sentence)
      }
    }
    return chunks
  }

  // MARK: - AVSpeechSynthesizerDelegate

  func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didStart utterance: AVSpeechUtterance) {
    let text = utterance.speechString
    DispatchQueue.main.async { [weak self] in
      guard let self, self.remaining > 0 else { return }
      self.onChunk?(text)
    }
  }

  func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
    DispatchQueue.main.async { [weak self] in
      guard let self, self.remaining > 0 else { return }
      self.remaining -= 1
      if self.remaining == 0 { self.onFinished?() }
    }
  }
}

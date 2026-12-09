import Foundation
import Observation

/// The hands-free loop: listen, ask Claude, speak the reply while showing it in the lens,
/// then listen again.
@Observable
@MainActor
final class Conversation {
  enum Phase: Equatable {
    case idle
    case listening
    case thinking
    case speaking
  }

  struct Line: Identifiable {
    let id = UUID()
    let isUser: Bool
    let text: String
  }

  private(set) var phase: Phase = .idle
  private(set) var lines: [Line] = []
  private(set) var partial = ""
  private(set) var glassesStatus: GlassesDisplay.Status = .notRegistered
  var errorMessage: String?

  /// Edited in Settings; persisted by `saveSettings()`.
  var apiKey: String
  /// BCP 47 code used for both speech recognition and the speaking voice.
  var language: String

  struct Language: Identifiable {
    let code: String
    let name: String
    var id: String { code }
  }

  static let languages = [
    Language(code: "tr-TR", name: "Türkçe"),
    Language(code: "en-US", name: "English"),
  ]

  @ObservationIgnored private let glasses = GlassesDisplay()
  @ObservationIgnored private let listener = SpeechListener()
  @ObservationIgnored private let speaker = Speaker()
  @ObservationIgnored private let claude = ClaudeClient()
  @ObservationIgnored private var history: [ClaudeClient.Turn] = []
  @ObservationIgnored private var replyTask: Task<Void, Never>?

  init() {
    apiKey = KeyStore.load()
    language = UserDefaults.standard.string(forKey: "language") ?? "tr-TR"
    glassesStatus = glasses.status

    glasses.onStatus = { [weak self] status in self?.glassesStatus = status }
    glasses.onTap = { [weak self] in self?.glassesTapped() }
    listener.onPartial = { [weak self] text in self?.partial = text }
    listener.onUtterance = { [weak self] text in self?.heard(text) }
    listener.onError = { [weak self] message in
      self?.errorMessage = message
      self?.stop()
    }
    speaker.onChunk = { [weak self] chunk in
      guard let self, self.phase == .speaking else { return }
      self.glasses.show(title: "Claude", text: chunk)
    }
    speaker.onFinished = { [weak self] in
      guard let self, self.phase == .speaking else { return }
      self.listen()
    }
  }

  // MARK: - Controls

  func start() {
    guard phase == .idle else { return }
    guard !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
      errorMessage = ClaudeClient.ClaudeError.missingKey.errorDescription
      return
    }
    Task {
      guard await SpeechListener.requestPermissions() else {
        errorMessage = "Mikrofon ve konuşma tanıma izni gerekli. iPhone Ayarlar'dan açın."
        return
      }
      guard phase == .idle else { return }
      do {
        try listener.startEngine()
      } catch {
        errorMessage = "Ses başlatılamadı: \(error.localizedDescription)"
        return
      }
      listen()
    }
  }

  func stop() {
    replyTask?.cancel()
    replyTask = nil
    speaker.stop()
    listener.stopEngine()
    partial = ""
    phase = .idle
    glasses.show(title: text(.stopped), text: "")
  }

  func saveSettings() {
    KeyStore.save(apiKey)
    UserDefaults.standard.set(language, forKey: "language")
  }

  func clearHistory() {
    history.removeAll()
    lines.removeAll()
  }

  func registerGlasses() {
    Task { await glasses.register() }
  }

  func handle(url: URL) {
    _ = glasses.handle(url: url)
  }

  /// A tap on the card in the lens: start, stop, or cut a spoken reply short.
  private func glassesTapped() {
    switch phase {
    case .idle: start()
    case .listening: stop()
    case .speaking:
      speaker.stop()
      listen()
    case .thinking: break
    }
  }

  // MARK: - Loop

  /// `note` stays in the lens under the listening title, e.g. the error from the last turn.
  private func listen(note: String = "") {
    phase = .listening
    partial = ""
    glasses.connectIfNeeded()
    glasses.show(title: text(.listening), text: note)
    listener.startListening(language: language)
  }

  private func heard(_ utterance: String) {
    guard phase == .listening else { return }
    phase = .thinking
    partial = ""
    lines.append(Line(isUser: true, text: utterance))
    history.append(.init(role: "user", text: utterance))
    glasses.show(title: text(.thinking), text: utterance)

    replyTask = Task {
      do {
        // Recent turns are enough context for a spoken conversation.
        let reply = try await claude.reply(apiKey: apiKey, history: Array(history.suffix(40)))
        guard !Task.isCancelled, phase == .thinking else { return }
        history.append(.init(role: "assistant", text: reply))
        lines.append(Line(isUser: false, text: reply))
        phase = .speaking
        speaker.speak(reply, language: language)
      } catch {
        guard !Task.isCancelled, phase == .thinking else { return }
        // Drop the unanswered question so the history keeps alternating.
        if history.last?.role == "user" { history.removeLast() }
        errorMessage = error.localizedDescription
        listen(note: "\(text(.error)): \(error.localizedDescription)")
      }
    }
  }

  // MARK: - Lens wording

  private enum Label {
    case listening, thinking, stopped, error
  }

  private func text(_ label: Label) -> String {
    let turkish = language.hasPrefix("tr")
    switch label {
    case .listening: return turkish ? "Dinliyorum…" : "Listening…"
    case .thinking: return turkish ? "Düşünüyorum…" : "Thinking…"
    case .stopped: return turkish ? "Durduruldu. Başlamak için dokun." : "Stopped. Tap to start."
    case .error: return turkish ? "Hata" : "Error"
    }
  }
}

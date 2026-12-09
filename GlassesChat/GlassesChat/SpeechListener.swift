import AVFoundation
import Speech

/// Listens through the current audio input (the glasses' microphone when they are the
/// active Bluetooth headset, otherwise the phone's) and reports one utterance at a time.
///
/// Recognition runs on the phone with Apple's Speech framework, so it works in any
/// language iOS supports, Turkish included. All callbacks arrive on the main thread.
final class SpeechListener {
  var onPartial: ((String) -> Void)?
  var onUtterance: ((String) -> Void)?
  var onError: ((String) -> Void)?

  /// How long the speaker must stay quiet before the utterance counts as finished.
  private let silenceInterval: TimeInterval = 1.4

  private let engine = AVAudioEngine()
  private let sink = RequestSink()
  private var recognizer: SFSpeechRecognizer?
  private var task: SFSpeechRecognitionTask?
  private var request: SFSpeechAudioBufferRecognitionRequest?
  private var silenceTimer: Timer?
  private var latest = ""
  private var generation = 0
  private var isListening = false
  private var configObserver: NSObjectProtocol?

  deinit {
    if let configObserver { NotificationCenter.default.removeObserver(configObserver) }
  }

  // MARK: - Permissions

  static func requestPermissions() async -> Bool {
    let speech = await withCheckedContinuation { continuation in
      SFSpeechRecognizer.requestAuthorization { continuation.resume(returning: $0 == .authorized) }
    }
    guard speech else { return false }
    return await withCheckedContinuation { continuation in
      AVAudioApplication.requestRecordPermission { continuation.resume(returning: $0) }
    }
  }

  // MARK: - Audio engine

  /// Configures the shared audio session for talking and listening, and starts capture.
  func startEngine() throws {
    let session = AVAudioSession.sharedInstance()
    try session.setCategory(
      .playAndRecord,
      mode: .default,
      options: [.allowBluetooth, .defaultToSpeaker]
    )
    try session.setActive(true)
    try restartEngine()

    if configObserver == nil {
      // Fires when the route changes, e.g. the glasses connect or drop as a headset.
      configObserver = NotificationCenter.default.addObserver(
        forName: .AVAudioEngineConfigurationChange,
        object: engine,
        queue: .main
      ) { [weak self] _ in
        try? self?.restartEngine()
      }
    }
  }

  func stopEngine() {
    stopListening()
    engine.inputNode.removeTap(onBus: 0)
    engine.stop()
    try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
  }

  private func restartEngine() throws {
    let input = engine.inputNode
    input.removeTap(onBus: 0)
    engine.stop()
    // A nil format follows whatever the current input route delivers.
    input.installTap(onBus: 0, bufferSize: 1024, format: nil) { [sink] buffer, _ in
      sink.append(buffer)
    }
    engine.prepare()
    try engine.start()
  }

  // MARK: - Listening

  func startListening(language: String) {
    guard !isListening else { return }
    recognizer = SFSpeechRecognizer(locale: Locale(identifier: language))
    isListening = true
    beginTask()
  }

  func stopListening() {
    isListening = false
    endTask()
  }

  private func beginTask() {
    guard let recognizer, recognizer.isAvailable else {
      isListening = false
      onError?("Konuşma tanıma şu an kullanılamıyor.")
      return
    }
    generation += 1
    let current = generation
    latest = ""

    let request = SFSpeechAudioBufferRecognitionRequest()
    request.shouldReportPartialResults = true
    self.request = request
    sink.set(request)

    task = recognizer.recognitionTask(with: request) { [weak self] result, error in
      let text = result?.bestTranscription.formattedString
      let isFinal = result?.isFinal ?? false
      let failed = error != nil
      DispatchQueue.main.async {
        guard let self, self.isListening, current == self.generation else { return }
        if let text, !text.isEmpty {
          self.latest = text
          self.onPartial?(text)
          self.armSilenceTimer()
        }
        if isFinal || failed {
          // Recognition tasks end on their own after a while, or when nothing was said.
          if self.latest.isEmpty {
            self.restartSoon()
          } else {
            self.finishUtterance()
          }
        }
      }
    }
  }

  private func endTask() {
    generation += 1
    silenceTimer?.invalidate()
    silenceTimer = nil
    sink.set(nil)
    request?.endAudio()
    request = nil
    task?.cancel()
    task = nil
  }

  private func armSilenceTimer() {
    silenceTimer?.invalidate()
    silenceTimer = Timer.scheduledTimer(withTimeInterval: silenceInterval, repeats: false) {
      [weak self] _ in
      self?.finishUtterance()
    }
  }

  private func finishUtterance() {
    guard isListening else { return }
    let text = latest.trimmingCharacters(in: .whitespacesAndNewlines)
    isListening = false
    endTask()
    if !text.isEmpty { onUtterance?(text) }
  }

  private func restartSoon() {
    endTask()
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [weak self] in
      guard let self, self.isListening, self.task == nil else { return }
      self.beginTask()
    }
  }
}

/// Hands microphone buffers from the audio thread to whichever request is current.
private final class RequestSink: @unchecked Sendable {
  private let lock = NSLock()
  private var request: SFSpeechAudioBufferRecognitionRequest?

  func set(_ request: SFSpeechAudioBufferRecognitionRequest?) {
    lock.lock()
    self.request = request
    lock.unlock()
  }

  func append(_ buffer: AVAudioPCMBuffer) {
    lock.lock()
    let current = request
    lock.unlock()
    current?.append(buffer)
  }
}

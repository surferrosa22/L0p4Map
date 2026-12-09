import Foundation
import MWDATCore
import MWDATDisplay

// This file deliberately does not import SwiftUI: `Text` and friends here are the
// glasses' display components, which share names with SwiftUI's.

/// Owns the link to Meta Ray-Ban Display glasses: registration with the Meta AI app, the
/// device session, and the card shown in the lens.
@MainActor
final class GlassesDisplay {
  enum Status: Equatable {
    case notRegistered
    case registering
    case registered  // linked with Meta AI, display not attached yet
    case connecting
    case ready
    case unavailable
    case failed(String)
  }

  var onStatus: ((Status) -> Void)?
  /// The wearer tapped the card in the lens.
  var onTap: (() -> Void)?

  private(set) var status: Status = .notRegistered {
    didSet { if status != oldValue { onStatus?(status) } }
  }

  private let wearables: any WearablesInterface
  private var selector: AutoDeviceSelector
  private var isRegistered = false
  private var session: DeviceSession?
  private var display: Display?
  private var displayToken: (any AnyListenerToken)?
  private var registrationTask: Task<Void, Never>?
  private var stateTask: Task<Void, Never>?
  private var errorTask: Task<Void, Never>?
  private var isReady = false
  private var isSending = false
  private var pending: (title: String, text: String)?

  init() {
    let wearables = Wearables.shared
    self.wearables = wearables
    selector = AutoDeviceSelector(wearables: wearables, filter: { $0.supportsDisplay() })
    registrationTask = Task { [weak self] in
      for await state in wearables.registrationStateStream() {
        guard let self else { return }
        self.registrationChanged(state)
      }
    }
  }

  // MARK: - Registration

  private func registrationChanged(_ state: RegistrationState) {
    switch state {
    case .registered:
      isRegistered = true
      if session == nil { status = .registered }
    case .registering:
      isRegistered = false
      status = .registering
    case .available:
      isRegistered = false
      disconnect()
      status = .notRegistered
    default:
      isRegistered = false
      disconnect()
      status = .unavailable
    }
  }

  /// Opens the Meta AI app so the wearer can approve this app.
  func register() async {
    do {
      try await wearables.startRegistration()
    } catch {
      status = .failed(error.localizedDescription)
    }
  }

  /// Passes Meta AI's callback URL back to the SDK. Returns false for unrelated URLs.
  func handle(url: URL) -> Bool {
    guard
      let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
      components.queryItems?.contains(where: { $0.name == "metaWearablesAction" }) == true
    else { return false }
    Task {
      do {
        _ = try await wearables.handleUrl(url)
      } catch {
        status = .failed(error.localizedDescription)
      }
    }
    return true
  }

  // MARK: - Session

  /// Starts a device session and attaches the display. Safe to call repeatedly.
  func connectIfNeeded() {
    guard isRegistered, session == nil else { return }
    do {
      let session = try wearables.createSession(deviceSelector: selector)
      self.session = session
      status = .connecting

      // Subscribe before starting so the first transitions are not missed.
      let states = session.stateStream()
      let errors = session.errorStream()
      stateTask = Task { [weak self] in
        for await state in states {
          guard let self, !Task.isCancelled else { return }
          switch state {
          case .started: self.attachDisplay(to: session)
          case .stopped: self.sessionEnded()
          default: break
          }
        }
      }
      errorTask = Task { [weak self] in
        for await error in errors {
          guard let self, !Task.isCancelled else { return }
          self.status = .failed(error.localizedDescription)
        }
      }
      try session.start()
    } catch {
      sessionEnded()
      status = .failed(error.localizedDescription)
    }
  }

  private func attachDisplay(to session: DeviceSession) {
    // `.started` also follows a pause, when the display is already attached.
    guard display == nil else { return }
    do {
      let capability = try session.addDisplay()
      display = capability
      displayToken = capability.statePublisher.listen { [weak self] state in
        Task { @MainActor in
          guard let self else { return }
          if state == .started {
            self.isReady = true
            self.status = .ready
            self.flush()
          } else if state == .stopped {
            self.isReady = false
          }
        }
      }
      capability.start()
    } catch {
      status = .failed(error.localizedDescription)
    }
  }

  func disconnect() {
    display?.stop()
    session?.stop()
    sessionEnded()
  }

  private func sessionEnded() {
    stateTask?.cancel()
    errorTask?.cancel()
    stateTask = nil
    errorTask = nil
    displayToken = nil
    display = nil
    session = nil
    isReady = false
    pending = nil
    if isRegistered, status == .ready || status == .connecting { status = .registered }
  }

  // MARK: - Content

  /// Shows a card in the lens. If a send is in flight, only the newest card is kept.
  func show(title: String, text: String) {
    pending = (title, text)
    flush()
  }

  private func flush() {
    guard isReady, !isSending, let display, let card = pending else { return }
    pending = nil
    isSending = true
    Task {
      do {
        try await display.send(makeCard(title: card.title, text: card.text))
      } catch {
        status = .failed((error as? DisplayError)?.description ?? error.localizedDescription)
      }
      isSending = false
      flush()
    }
  }

  private func makeCard(title: String, text: String) -> some DisplayableView {
    FlexBox(direction: .column, spacing: 12) {
      Text(title, style: .meta, color: .secondary)
      if !text.isEmpty {
        Text(text, style: .body)
      }
    }
    .padding(24)
    .background(.card)
    .onTap { [weak self] in
      Task { @MainActor in self?.onTap?() }
    }
  }
}

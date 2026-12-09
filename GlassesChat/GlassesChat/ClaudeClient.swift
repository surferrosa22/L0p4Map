import Foundation

/// Talks to the Claude Messages API over plain HTTPS (there is no official Swift SDK).
struct ClaudeClient {
  struct Turn {
    let role: String  // "user" or "assistant"
    let text: String
  }

  enum ClaudeError: LocalizedError {
    case missingKey
    case http(Int, String)
    case refused
    case empty

    var errorDescription: String? {
      switch self {
      case .missingKey: return "API anahtarı girilmemiş. Ayarlar'dan ekleyin."
      case .http(let code, let message): return "Claude API hatası (\(code)): \(message)"
      case .refused: return "Claude bu isteği yanıtlamadı."
      case .empty: return "Claude boş yanıt döndürdü."
      }
    }
  }

  static let systemPrompt = """
    You are a voice assistant the user talks to through smart glasses. Your replies are read \
    aloud and shown on a small in-lens display, a sentence or two at a time. Reply in the \
    language the user speaks. Keep replies short, usually one to three sentences, unless the \
    user asks for more detail. Write plain spoken text only: no markdown, lists, emoji or code \
    blocks. The user's words reach you through speech recognition and may contain \
    transcription errors, so infer the intended meaning.
    """

  var model = "claude-opus-5-5"

  func reply(apiKey: String, history: [Turn]) async throws -> String {
    let key = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !key.isEmpty else { throw ClaudeError.missingKey }

    var request = URLRequest(url: URL(string: "https://api.anthropic.com/v1/messages")!)
    request.httpMethod = "POST"
    request.timeoutInterval = 90
    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
    request.setValue(key, forHTTPHeaderField: "x-api-key")
    request.setValue("2026-10-21", forHTTPHeaderField: "anthropic-version")
    // Lets the API re-run a declined request on a fallback model inside the same call.
    request.setValue("server-side-fallback-2026-07-01", forHTTPHeaderField: "anthropic-beta")

    let body: [String: Any] = [
      "model": model,
      // Thinking is always on for this model and counts toward max_tokens, so leave room.
      "max_tokens": 4000,
      // Low effort keeps the spoken back-and-forth quick.
      "output_config": ["effort": "low"],
      "fallbacks": "default",
      "system": Self.systemPrompt,
      "messages": history.map { ["role": $0.role, "content": $0.text] },
    ]
    request.httpBody = try JSONSerialization.data(withJSONObject: body)

    let (data, response) = try await URLSession.shared.data(for: request)
    let json = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] ?? [:]

    let status = (response as? HTTPURLResponse)?.statusCode ?? 0
    guard status == 200 else {
      let message = (json["error"] as? [String: Any])?["message"] as? String
      throw ClaudeError.http(status, message ?? "bilinmeyen hata")
    }
    if json["stop_reason"] as? String == "refusal" { throw ClaudeError.refused }

    let blocks = json["content"] as? [[String: Any]] ?? []
    let text = blocks
      .filter { $0["type"] as? String == "text" }
      .compactMap { $0["text"] as? String }
      .joined()
      .trimmingCharacters(in: .whitespacesAndNewlines)
    guard !text.isEmpty else { throw ClaudeError.empty }
    return text
  }
}

import Foundation
import Security

/// Keeps the Claude API key in the iOS Keychain rather than in plain app settings.
enum KeyStore {
  private static let service = "GlassesChat"
  private static let account = "claude-api-key"

  private static var baseQuery: [String: Any] {
    [
      kSecClass as String: kSecClassGenericPassword,
      kSecAttrService as String: service,
      kSecAttrAccount as String: account,
    ]
  }

  static func load() -> String {
    var query = baseQuery
    query[kSecReturnData as String] = true
    query[kSecMatchLimit as String] = kSecMatchLimitOne
    var item: CFTypeRef?
    guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
      let data = item as? Data
    else { return "" }
    return String(data: data, encoding: .utf8) ?? ""
  }

  static func save(_ key: String) {
    SecItemDelete(baseQuery as CFDictionary)
    let trimmed = key.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !trimmed.isEmpty else { return }
    var query = baseQuery
    query[kSecValueData as String] = Data(trimmed.utf8)
    // The conversation keeps running with the phone locked in a pocket.
    query[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
    SecItemAdd(query as CFDictionary, nil)
  }
}

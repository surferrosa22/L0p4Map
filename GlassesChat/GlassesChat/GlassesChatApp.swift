import MWDATCore
import SwiftUI

@main
struct GlassesChatApp: App {
  @State private var conversation: Conversation

  init() {
    // Must run before anything touches `Wearables.shared`.
    do {
      try Wearables.configure()
    } catch {
      NSLog("[GlassesChat] Failed to configure the Wearables SDK: \(error)")
    }
    _conversation = State(wrappedValue: Conversation())
  }

  var body: some Scene {
    WindowGroup {
      ContentView(conversation: conversation)
        .onOpenURL { url in
          conversation.handle(url: url)
        }
    }
  }
}

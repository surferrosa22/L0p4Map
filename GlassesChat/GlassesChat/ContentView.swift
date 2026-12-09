import SwiftUI

struct ContentView: View {
  @Bindable var conversation: Conversation
  @State private var showSettings = false

  var body: some View {
    NavigationStack {
      VStack(spacing: 0) {
        transcript
        Divider()
        controls
      }
      .navigationTitle("Glasses Chat")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .topBarLeading) {
          Button("Temizle") { conversation.clearHistory() }
            .disabled(conversation.lines.isEmpty)
        }
        ToolbarItem(placement: .topBarTrailing) {
          Button {
            showSettings = true
          } label: {
            Image(systemName: "gearshape")
          }
          .accessibilityLabel("Ayarlar")
        }
      }
      .sheet(isPresented: $showSettings) {
        SettingsView(conversation: conversation)
      }
      .alert(
        "Hata",
        isPresented: Binding(
          get: { conversation.errorMessage != nil },
          set: { if !$0 { conversation.errorMessage = nil } }
        )
      ) {
        Button("Tamam", role: .cancel) {}
      } message: {
        Text(conversation.errorMessage ?? "")
      }
    }
  }

  private var transcript: some View {
    ScrollViewReader { proxy in
      ScrollView {
        LazyVStack(alignment: .leading, spacing: 12) {
          if conversation.lines.isEmpty {
            Text("Başlat'a dokunun ve konuşun. Cevap sesli okunur ve gözlük ekranında görünür.")
              .foregroundStyle(.secondary)
          }
          ForEach(conversation.lines) { line in
            VStack(alignment: .leading, spacing: 2) {
              Text(line.isUser ? "Sen" : "Claude")
                .font(.caption)
                .foregroundStyle(.secondary)
              Text(line.text)
            }
            .id(line.id)
          }
          if !conversation.partial.isEmpty {
            Text(conversation.partial)
              .foregroundStyle(.secondary)
              .italic()
          }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
      }
      .onChange(of: conversation.lines.count) {
        if let last = conversation.lines.last {
          withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
        }
      }
    }
  }

  private var controls: some View {
    VStack(spacing: 10) {
      Text(phaseLabel)
        .font(.headline)
      Text("Gözlük: \(glassesLabel(conversation.glassesStatus))")
        .font(.caption)
        .foregroundStyle(.secondary)
        .multilineTextAlignment(.center)
      Button {
        if conversation.phase == .idle {
          conversation.start()
        } else {
          conversation.stop()
        }
      } label: {
        Text(conversation.phase == .idle ? "Başlat" : "Durdur")
          .font(.title3.bold())
          .frame(maxWidth: .infinity)
          .padding(.vertical, 8)
      }
      .buttonStyle(.borderedProminent)
      .tint(conversation.phase == .idle ? Color.accentColor : Color.red)
    }
    .padding()
  }

  private var phaseLabel: String {
    switch conversation.phase {
    case .idle: return "Hazır"
    case .listening: return "Dinliyorum…"
    case .thinking: return "Düşünüyorum…"
    case .speaking: return "Konuşuyorum…"
    }
  }
}

func glassesLabel(_ status: GlassesDisplay.Status) -> String {
  switch status {
  case .notRegistered: return "bağlı değil (Ayarlar'dan bağlayın)"
  case .registering: return "Meta AI onayı bekleniyor…"
  case .registered: return "eşleşti, ekran bekleniyor"
  case .connecting: return "bağlanıyor…"
  case .ready: return "ekran hazır"
  case .unavailable: return "kullanılamıyor (Meta AI uygulaması kurulu mu?)"
  case .failed(let message): return message
  }
}

struct SettingsView: View {
  @Bindable var conversation: Conversation
  @Environment(\.dismiss) private var dismiss

  var body: some View {
    NavigationStack {
      Form {
        Section {
          SecureField("sk-ant-…", text: $conversation.apiKey)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
        } header: {
          Text("Claude API anahtarı")
        } footer: {
          Text("Anahtar bu telefonun Anahtar Zinciri'nde saklanır ve yalnızca Claude API'ye gönderilir.")
        }

        Section("Dil") {
          Picker("Konuşma dili", selection: $conversation.language) {
            ForEach(Conversation.languages) { language in
              Text(language.name).tag(language.code)
            }
          }
        }

        Section {
          LabeledContent("Durum", value: glassesLabel(conversation.glassesStatus))
          Button("Gözlüğü Meta AI ile bağla") { conversation.registerGlasses() }
        } header: {
          Text("Gözlük")
        } footer: {
          Text(
            "Meta AI uygulaması açılır ve bu uygulamaya izin vermenizi ister. Önce Meta AI'de gözlüğünüz için Geliştirici Modu'nu açın."
          )
        }
      }
      .navigationTitle("Ayarlar")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .confirmationAction) {
          Button("Bitti") { dismiss() }
        }
      }
      .onDisappear { conversation.saveSettings() }
    }
  }
}

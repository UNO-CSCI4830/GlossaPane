import AppKit
import SwiftUI
import Translation
import GlossaTranslation

@main
struct GlossaPaneApp: App {
    @StateObject private var model = AppModel()

    var body: some Scene {
        Window("GlossaPane", id: "main") {
            ContentView(model: model)
                .frame(minWidth: 520, minHeight: 580)
                .onAppear {
                    NSApplication.shared.setActivationPolicy(.regular)
                    NSApplication.shared.activate(ignoringOtherApps: true)
                }
                .onDisappear { Task { await model.stop() } }
        }
        .defaultSize(width: 560, height: 640)
    }
}

struct ContentView: View {
    @ObservedObject var model: AppModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Text("GlossaPane").font(.largeTitle.bold())
                    Spacer()
                    Text(model.status.state.label)
                        .font(.headline)
                        .foregroundStyle(model.running ? Color.green : Color.secondary)
                }
                Text("Real-time screen translation").foregroundStyle(.secondary)

                GroupBox("Source") {
                    VStack(alignment: .leading, spacing: 10) {
                        Picker("Source", selection: $model.kind) {
                            ForEach(SourceKind.allCases) { Text($0.rawValue).tag($0) }
                        }.pickerStyle(.segmented)
                        switch model.kind {
                        case .display:
                            Picker("Display", selection: $model.displayID) {
                                Text("Select a display").tag("")
                                ForEach(model.displays) { Text($0.name).tag($0.id) }
                            }
                        case .window:
                            Picker("Window", selection: $model.windowID) {
                                Text("Select a window").tag("")
                                ForEach(model.windows) { Text($0.name).tag($0.id) }
                            }
                        case .region:
                            Text("Enter screen coordinates in points, from the top-left of the primary display.")
                                .font(.caption).foregroundStyle(.secondary)
                            HStack {
                                TextField("X", value: $model.x, format: .number).textFieldStyle(.roundedBorder)
                                TextField("Y", value: $model.y, format: .number).textFieldStyle(.roundedBorder)
                            }
                            HStack {
                                TextField("Width", value: $model.width, format: .number).textFieldStyle(.roundedBorder)
                                TextField("Height", value: $model.height, format: .number).textFieldStyle(.roundedBorder)
                            }
                            Text("X: \(model.x)   Y: \(model.y)   Size: \(model.width) × \(model.height)")
                                .font(.caption.monospacedDigit())
                        }
                        Button("Refresh sources") { Task { await model.refreshSources() } }
                    }.padding(4).disabled(!model.editable)
                }

                GroupBox("Translation") {
                    VStack(alignment: .leading, spacing: 10) {
                        Picker("Provider", selection: $model.provider) {
                            ForEach(TranslationProvider.allCases) { Text($0.rawValue).tag($0) }
                        }
                        Picker("Language", selection: $model.language) {
                            ForEach(LanguageChoice.available) { Text($0.name).tag($0.id) }
                        }
                        if model.provider == .apple {
                            Picker("Source language", selection: $model.sourceLanguage) {
                                ForEach(LanguageChoice.available) { Text($0.name).tag($0.id) }
                            }
                            if #available(macOS 26.0, *) {
                                AppleLanguageSetup(source: model.sourceLanguage, target: model.language)
                            } else {
                                Text("Apple Translation requires macOS 26 or later.").font(.caption)
                            }
                            Toggle("I agree to screen capture. Recognized text is translated on this Mac; no translation API key is needed.", isOn: $model.consent)
                                .fixedSize(horizontal: false, vertical: true)
                        } else {
                            HStack {
                                SecureField(model.hasKey ? "Key saved in Keychain" : "\(model.provider.rawValue) API key", text: $model.keyInput)
                                Button("Save key") { model.saveKey() }
                                    .disabled(model.keyInput.isEmpty)
                            }
                            Toggle("I agree that recognized screen text is sent to \(model.provider.rawValue). Screen images are not sent or saved by GlossaPane.", isOn: $model.consent)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }.padding(4).disabled(!model.editable)
                }

                HStack {
                    Button("Start") { Task { await model.start() } }
                        .buttonStyle(.borderedProminent).disabled(!model.editable)
                    Button("Stop") { Task { await model.stop() } }.disabled(model.busy)
                    Button("Clear context") { Task { await model.clearContext() } }.disabled(model.busy)
                    Spacer()
                    if model.busy { ProgressView().controlSize(.small) }
                }
                HStack {
                    Button("Open Screen Recording Settings") { model.openPrivacySettings() }
                    Spacer()
                    Button("Preview overlay") { Task { await model.previewOverlay() } }
                        .disabled(!model.editable)
                }
                if !model.message.isEmpty {
                    Text(model.message).font(.callout).textSelection(.enabled)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Text("For dense text, zoom in. Stop translation before changing the source or language.")
                    .font(.caption).foregroundStyle(.secondary)
            }.padding(20)
        }
        .onChange(of: model.language) { _ in model.savePreferences() }
        .onChange(of: model.kind) { _ in model.savePreferences() }
    }
}


@available(macOS 26.0, *)
private struct AppleLanguageSetup: View {
    let source: String
    let target: String
    @State private var configuration: TranslationSession.Configuration?
    @State private var notice = "Download the language pair once, then translate offline."

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Button("Prepare languages") {
                notice = "Preparing languages…"
                if configuration == nil {
                    configuration = TranslationSession.Configuration(
                        source: AppleTranslationService.locale(for: source),
                        target: AppleTranslationService.locale(for: target))
                } else {
                    configuration?.invalidate()
                }
            }.disabled(source == target)
            Text(notice).font(.caption).foregroundStyle(.secondary)
        }
        .translationTask(configuration) { @Sendable [notice = $notice] session in
            let message: String
            do {
                try await session.prepareTranslation()
                message = "Languages are ready for on-device translation."
            } catch {
                message = "Could not prepare languages: \(error.localizedDescription)"
            }
            guard !Task.isCancelled else { return }
            await MainActor.run {
                notice.wrappedValue = message
            }
        }
        .onChange(of: source) { _ in reset() }
        .onChange(of: target) { _ in reset() }
    }

    private func reset() {
        configuration = nil
        notice = "Prepare the selected language pair before starting."
    }
}

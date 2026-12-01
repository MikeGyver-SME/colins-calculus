import SwiftUI
import AVFoundation

@MainActor struct VoiceLab: View {
    @AppStorage("narrationVoice") private var voiceID = ""
    @AppStorage("narrationPitch") private var pitch = 1.6
    @AppStorage("narrationRate") private var rate = Double(AVSpeechUtteranceDefaultSpeechRate)
    @StateObject private var narrator = Narrator()
    @State private var voices: [AVSpeechSynthesisVoice] = []
    private let sample = "Hi, I'm Colin! Today we're going to discover the mystery of antiderivatives. One slope, a whole family of curves, and one mystery number!"
    static func available() -> [AVSpeechSynthesisVoice] {
        AVSpeechSynthesisVoice.speechVoices().filter { $0.language == "en-US" }.sorted { ($0.name, $0.identifier) < ($1.name, $1.identifier) }
    }
    static func preferredVoice(_ id: String) -> AVSpeechSynthesisVoice? {
        let list = available()
        if let selected = list.first(where: { $0.identifier == id }) { return selected }
        if let voice4 = list.first(where: { $0.name == "Voice 4" || $0.name == "Siri Voice 4" }) { return voice4 }
        return list.first(where: { $0.name == "Evan" }) ?? list.first(where: { $0.gender == .male }) ?? AVSpeechSynthesisVoice(language: "en-US")
    }
    var body: some View {
        Form {
            Section("Narrator") {
                Picker("Voice", selection: $voiceID) {
                    Text("Automatic").tag("")
                    if !voiceID.isEmpty && !voices.contains(where: { $0.identifier == voiceID }) { Text("Previously selected (unavailable)").tag(voiceID) }
                    ForEach(voices, id: \.identifier) { voice in
                        Text("\(voice.name) — \(quality(voice))").tag(voice.identifier)
                    }
                }
                Text("Active: \(Self.preferredVoice(voiceID)?.name ?? "System default")")
                Text("Only voices exposed to this app by iOS appear here. Siri voices may not be available.").font(.footnote).foregroundStyle(.secondary)
                Button("Refresh available voices") { voices = Self.available() }
            }
            Section("Delivery") {
                Text("Pitch: \(pitch, specifier: "%.2f")")
                Slider(value: $pitch, in: 0.5...2.0, step: 0.05)
                Text("Rate: \(rate, specifier: "%.2f")")
                Slider(value: $rate, in: 0.2...0.7, step: 0.01)
            }
            Section("Audition") {
                Text(sample)
                Button { if narrator.listening { narrator.stop() } else { narrator.start(sample) } } label: {
                    Label(narrator.listening ? "Stop preview" : "Preview voice", systemImage: narrator.listening ? "stop.circle" : "play.circle")
                }.buttonStyle(.borderedProminent)
                if let error = narrator.error { Text(error).foregroundStyle(.secondary) }
                Button("Reset defaults") { narrator.stop(); voiceID = ""; pitch = 1.6; rate = Double(AVSpeechUtteranceDefaultSpeechRate) }
            }
            Section("Voice diagnostics") {
                ShareLink(item: voices.map { "\($0.name) | \($0.identifier) | \(quality($0))" }.joined(separator: "\n")) { Label("Share available voice list", systemImage: "square.and.arrow.up") }
            }
        }.navigationTitle("Colin’s Voice Lab")
            .onAppear { voices = Self.available() }
            .onDisappear { narrator.stop() }
            .onChange(of: voiceID) { _, _ in narrator.stop() }
            .onChange(of: pitch) { _, _ in narrator.stop() }
            .onChange(of: rate) { _, _ in narrator.stop() }
    }
    private func quality(_ voice: AVSpeechSynthesisVoice) -> String {
        switch voice.quality { case .premium: return "Premium"; case .enhanced: return "Enhanced"; default: return "Standard" }
    }
}

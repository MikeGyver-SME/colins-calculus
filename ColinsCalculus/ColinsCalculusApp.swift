import SwiftUI
import AVKit
import UIKit
@main struct ColinsCalculusApp: App {
    var body: some Scene { WindowGroup { Home() } }
}
@MainActor final class Store: ObservableObject {
    @Published var feed: Feed? = try? Feed.bundled()
    @Published var completed: Set<String> = Set(UserDefaults.standard.stringArray(forKey: "completedDays") ?? [])
    @Published var status = "Saved lessons"
    private let cache = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0].appendingPathComponent("calculus-feed.json")
    init() { if let data = try? Data(contentsOf: cache), let saved = try? JSONDecoder().decode(Feed.self, from: data), saved.valid, saved.lessons.count >= (feed?.lessons.count ?? 0) { feed = saved } }
    @Published private(set) var syncing = false
    @Published private(set) var lastAttempt: Date?
    @Published private(set) var lastSuccess: Date? = UserDefaults.standard.object(forKey: "feedLastSuccess") as? Date
    @Published private(set) var diagnostic = "No synchronization attempted this session."
    @Published private(set) var httpStatus: Int?
    func refresh() async {
        guard !syncing else { return }
        syncing = true
        lastAttempt = Date()
        httpStatus = nil
        status = "Checking for lessons…"
        defer { syncing = false }
        do {
            var components = URLComponents(url: Feed.staticFeed, resolvingAgainstBaseURL: false)!
            components.queryItems = [URLQueryItem(name: "refresh", value: UUID().uuidString)]
            var request = URLRequest(url: components.url!, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 30)
            request.setValue("no-cache, no-store, max-age=0", forHTTPHeaderField: "Cache-Control")
            request.setValue("no-cache", forHTTPHeaderField: "Pragma")
            let (data, response) = try await URLSession.shared.data(for: request)
            httpStatus = (response as? HTTPURLResponse)?.statusCode
            guard httpStatus == 200 else {
                status = "Saved lessons • server error"
                diagnostic = "Unexpected HTTP status: \(httpStatus.map(String.init) ?? "unknown")."
                return
            }
            let fresh = try JSONDecoder().decode(Feed.self, from: data)
            if let reason = fresh.rejectionReason(previous: feed) {
                status = "Saved lessons • feed rejected"
                diagnostic = reason
                return
            }
            feed = fresh
            lastSuccess = Date()
            UserDefaults.standard.set(lastSuccess!, forKey: "feedLastSuccess")
            status = "Lesson bank up to date"
            diagnostic = "Accepted \(fresh.lessons.count) episodes; manifest updated \(fresh.updated)."
            do { try data.write(to: cache, options: .atomic) }
            catch { status = "Lessons updated • cache write failed"; diagnostic += " Offline cache: \(error.localizedDescription)" }
        } catch {
            status = "Saved lessons • sync failed"
            diagnostic = String(describing: error)
        }
    }
    func finish() { completed.insert(Feed.day()); UserDefaults.standard.set(Array(completed), forKey: "completedDays") }
    var streak: Int {
        var cal = Calendar(identifier: .gregorian); cal.timeZone = TimeZone(identifier: "America/Chicago")!
        var date = Date(); var count = 0
        if !completed.contains(Feed.day(date)) { date = cal.date(byAdding: .day, value: -1, to: date)! }
        while completed.contains(Feed.day(date)) { count += 1; date = cal.date(byAdding: .day, value: -1, to: date)! }
        return count
    }
}
struct Home: View {
    @StateObject private var store = Store()
    @Environment(\.scenePhase) private var phase
    var body: some View {
        TabView {
            NavigationStack {
                if let feed = store.feed, let lesson = feed.today(Feed.day()) {
                    LessonView(lesson: lesson, feed: feed, store: store, today: true).id(lesson.id).navigationTitle("Today")
                } else { ContentUnavailableView("Lessons unavailable", systemImage: "book") }
            }.tabItem { Label("Today", systemImage: "sun.max") }
            NavigationStack {
                List(store.feed?.lessons.reversed().map { $0 } ?? []) { lesson in
                    NavigationLink { if let feed = store.feed { LessonView(lesson: lesson, feed: feed, store: store, today: false) } } label: {
                        HStack { Image(lesson.episode <= 22 ? "Episode\(lesson.episode)" : "TitleArt").resizable().scaledToFill().frame(width: 84, height: 54).clipped().clipShape(RoundedRectangle(cornerRadius: 8)); VStack(alignment: .leading) { Text(lesson.title).font(.headline); Text("Episode \(lesson.episode) • \(lesson.date)").font(.caption).foregroundStyle(.secondary) } }
                    }
                }.navigationTitle("All Lessons").refreshable { await store.refresh() }
            }.tabItem { Label("All Lessons", systemImage: "books.vertical") }
            NavigationStack { ScrollView { VStack(spacing: 20) { Image("TitleArt").resizable().scaledToFit(); Text("Colin's Calculus").font(.largeTitle.bold()); Text("One idea. One minute. Every day."); Text("Michael Givens • MikeGyver Studio"); NavigationLink { VoiceLab() } label: { Label("Colin’s Voice Lab", systemImage: "waveform") }.buttonStyle(.borderedProminent); NavigationLink { FeedDiagnostics(store: store) } label: { Label("Feed Diagnostics", systemImage: "antenna.radiowaves.left.and.right") }.buttonStyle(.bordered); Text("Version \(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?") (\(Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "?")) • No AI, ads or accounts.").font(.footnote) }.padding().frame(maxWidth: 700) }.navigationTitle("About") }.tabItem { Label("About", systemImage: "info.circle") }
        }.tint(Color(uiColor: UIColor { traits in traits.userInterfaceStyle == .dark ? UIColor(red: 0.35, green: 0.85, blue: 0.70, alpha: 1) : UIColor(red: 0.12, green: 0.43, blue: 0.34, alpha: 1) })).task { await store.refresh() }.onChange(of: phase) { _, p in if p == .active { Task { await store.refresh() } } }
    }
}
struct FeedDiagnostics: View {
    @ObservedObject var store: Store
    var body: some View {
        Form {
            Section("Synchronization") {
                Text(store.status)
                Button { Task { await store.refresh() } } label: {
                    Label("Force Sync Now", systemImage: "arrow.clockwise")
                }.disabled(store.syncing)
                if store.syncing { ProgressView() }
                LabeledContent("Last attempt", value: store.lastAttempt?.formatted() ?? "Not yet")
                LabeledContent("Last success", value: store.lastSuccess?.formatted() ?? "Not recorded")
                LabeledContent("HTTP status", value: store.httpStatus.map(String.init) ?? "—")
                Text(store.diagnostic).font(.footnote).textSelection(.enabled)
            }
            Section("Lesson bank") {
                LabeledContent("Episodes", value: String(store.feed?.lessons.count ?? 0))
                LabeledContent("Manifest updated", value: store.feed?.updated ?? "—")
                LabeledContent("Latest episode", value: store.feed?.lessons.last.map { "\($0.episode) • \($0.date)" } ?? "—")
                LabeledContent("Central date", value: Feed.day())
                Text(Feed.staticFeed.absoluteString).font(.footnote).textSelection(.enabled)
            }
        }.navigationTitle("Feed Diagnostics")
    }
}
struct LessonView: View {
    let lesson: Lesson; let feed: Feed; @ObservedObject var store: Store; let today: Bool
    @State private var revealed = false
    @State private var player: AVPlayer?
    @StateObject private var narration = Narrator()
    @State private var videoError: String?
    @State private var loading = false
    @State private var videoTask: Task<Void, Never>?
    @State private var videoObservation: NSKeyValueObservation?
    var poster: String { lesson.episode <= 22 ? "Episode\(lesson.episode)" : "TitleArt" }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                if today { Image("TitleArt").resizable().scaledToFit().clipShape(RoundedRectangle(cornerRadius: 20)); HStack { Label("\(store.streak)-day streak", systemImage: "flame.fill").foregroundStyle(.orange); Spacer(); Text(store.status).font(.caption).foregroundStyle(.secondary) } }
                Text("EPISODE \(lesson.episode) • \(lesson.date)").font(.subheadline.bold()).foregroundStyle(.secondary)
                Text(lesson.title).font(.largeTitle.bold())
                if let activePlayer = player {
                    VideoPlayer(player: activePlayer).aspectRatio(16/9, contentMode: .fit)
                    Button("Close video") { closeVideo() }
                } else {
                    Button { openVideo() } label: {
                        ZStack { Image(poster).resizable().scaledToFit(); if loading { ProgressView().tint(.white).padding(20).background(.black.opacity(0.7), in: Circle()) } else { Image(systemName: "play.circle.fill").font(.system(size: 64)).foregroundStyle(.white).shadow(radius: 6) } }.clipShape(RoundedRectangle(cornerRadius: 16))
                    }.buttonStyle(.plain).disabled(loading).accessibilityLabel("Play episode video")
                }
                if let videoError { Text(videoError).font(.callout).foregroundStyle(.secondary) }
                Button {
                    if narration.listening { narration.stop() } else { closeVideo(); narration.start(lesson.body) }
                } label: { Label(narration.listening ? "Stop narration" : "Listen", systemImage: narration.listening ? "stop.circle" : "headphones") }.buttonStyle(.borderedProminent)
                if let error = narration.error { Text(error).font(.callout).foregroundStyle(.secondary) }
                Text(lesson.body).font(.title3).lineSpacing(6)
                VStack(alignment: .leading, spacing: 16) { Label("Your turn!", systemImage: "lightbulb.fill").font(.title2.bold()); Text(lesson.practice.question).font(.title3); Button(revealed ? "Hide the answer" : "Show the answer") { withAnimation { revealed.toggle() } }.buttonStyle(.borderedProminent).accessibilityHint("Reveals the explanation"); if revealed { Text(lesson.practice.answer).font(.title3).accessibilityLabel("Explanation: \(lesson.practice.answer)") }; if today { Button { store.finish() } label: { Label(store.completed.contains(Feed.day()) ? "Done for today!" : "Got it!", systemImage: "checkmark.circle.fill") }.buttonStyle(.borderedProminent).disabled(store.completed.contains(Feed.day())) } }.padding(22).frame(maxWidth: .infinity, alignment: .leading).background(.regularMaterial, in: RoundedRectangle(cornerRadius: 20))
            }.padding(24).frame(maxWidth: 850).frame(maxWidth: .infinity)
        }.onDisappear { closeVideo(); narration.stop() }
    }
    private func closeVideo() {
        videoTask?.cancel(); videoTask = nil; videoObservation = nil
        player?.pause(); player = nil; loading = false
    }
    private func openVideo() {
        narration.stop(); closeVideo(); videoError = nil; loading = true
        videoTask = Task { @MainActor in
            do {
                let asset = AVURLAsset(url: feed.media(lesson.video))
                let playable = try await asset.load(.isPlayable)
                guard !Task.isCancelled else { return }
                guard playable else { throw URLError(.cannotDecodeContentData) }
                try AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback)
                try AVAudioSession.sharedInstance().setActive(true)
                let item = AVPlayerItem(asset: asset)
                let next = AVPlayer(playerItem: item)
                videoObservation = item.observe(\.status, options: [.initial, .new]) { item, _ in
                    if item.status == .failed { Task { @MainActor in
                        guard player?.currentItem === item else { return }
                        closeVideo(); videoError = "Video unavailable. Please try again later."
                    } }
                }
                player = next; loading = false; next.play()
            } catch {
                guard !Task.isCancelled else { return }
                loading = false; videoError = "Video unavailable or not published yet. Check your connection and try again."
            }
        }

    }
}

@MainActor final class Narrator: NSObject, ObservableObject, AVSpeechSynthesizerDelegate {
    @Published var listening = false
    @Published var error: String?
    private let synth = AVSpeechSynthesizer()
    private var current: AVSpeechUtterance?
    override init() { super.init(); synth.delegate = self }
    func start(_ text: String) {
        stop(); error = nil
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio)
            try AVAudioSession.sharedInstance().setActive(true)
            let utterance = AVSpeechUtterance(string: text)
            let settings = UserDefaults.standard
            utterance.voice = VoiceLab.preferredVoice(settings.string(forKey: "narrationVoice") ?? "")
            utterance.rate = settings.object(forKey: "narrationRate") == nil ? AVSpeechUtteranceDefaultSpeechRate : Float(settings.double(forKey: "narrationRate"))
            utterance.pitchMultiplier = settings.object(forKey: "narrationPitch") == nil ? 1.6 : Float(settings.double(forKey: "narrationPitch"))
            current = utterance; listening = true; synth.speak(utterance)
        } catch { self.error = "Narration could not start. Please try again." }
    }
    func stop() { current = nil; synth.stopSpeaking(at: .immediate); listening = false }
    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) { Task { @MainActor in if current === utterance { current = nil; listening = false } } }
    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) { Task { @MainActor in if current === utterance { current = nil; listening = false } } }
}

import SwiftUI
import AVKit
@main struct ColinsCalculusApp: App {
    var body: some Scene { WindowGroup { Home() } }
}
@MainActor final class Store: ObservableObject {
    @Published var feed: Feed? = try? Feed.bundled()
    @Published var completed: Set<String> = Set(UserDefaults.standard.stringArray(forKey: "completedDays") ?? [])
    @Published var status = "Saved lessons"
    private let cache = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0].appendingPathComponent("calculus-feed.json")
    init() { if let data = try? Data(contentsOf: cache), let saved = try? JSONDecoder().decode(Feed.self, from: data), saved.valid, saved.lessons.count >= (feed?.lessons.count ?? 0) { feed = saved } }
    func refresh() async {
        guard let base = try? Feed.bundled().base else { return }
        do {
            let (data, response) = try await URLSession.shared.data(from: base.appendingPathComponent("api/lessons"))
            guard (response as? HTTPURLResponse)?.statusCode == 200 else { return }
            let fresh = try JSONDecoder().decode(Feed.self, from: data)
            guard fresh.valid, fresh.lessons.count >= (feed?.lessons.count ?? 0) else { return }
            try data.write(to: cache, options: .atomic); feed = fresh; status = "Lesson bank up to date"
        } catch { status = "Saved lessons • media needs internet" }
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
            NavigationStack { ScrollView { VStack(spacing: 20) { Image("TitleArt").resizable().scaledToFit(); Text("Colin's Calculus").font(.largeTitle.bold()); Text("One idea. One minute. Every day."); Text("Michael Givens • MikeGyver Studio"); Text("Version 1.0.0 (1) • No AI, ads or accounts.").font(.footnote) }.padding().frame(maxWidth: 700) }.navigationTitle("About") }.tabItem { Label("About", systemImage: "info.circle") }
        }.tint(Color(red: 0.12, green: 0.43, blue: 0.34)).task { await store.refresh() }.onChange(of: phase) { _, p in if p == .active { Task { await store.refresh() } } }
    }
}
struct LessonView: View {
    let lesson: Lesson; let feed: Feed; @ObservedObject var store: Store; let today: Bool
    @State private var revealed = false
    @State private var player: AVPlayer?
    @State private var listening = false
    @State private var audio: AVPlayer?
    var poster: String { lesson.episode <= 22 ? "Episode\(lesson.episode)" : "TitleArt" }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                if today { Image("TitleArt").resizable().scaledToFit().clipShape(RoundedRectangle(cornerRadius: 20)); HStack { Label("\(store.streak)-day streak", systemImage: "flame.fill").foregroundStyle(.orange); Spacer(); Text(store.status).font(.caption).foregroundStyle(.secondary) } }
                Text("EPISODE \(lesson.episode) • \(lesson.date)").font(.subheadline.bold()).foregroundStyle(.secondary)
                Text(lesson.title).font(.largeTitle.bold())
                if let activePlayer = player { VideoPlayer(player: activePlayer).aspectRatio(16/9, contentMode: .fit); Button("Close video") { activePlayer.pause(); player = nil } }
                else { Button { audio?.pause(); listening = false; let newPlayer = AVPlayer(url: feed.media(lesson.video)); player = newPlayer; newPlayer.play() } label: { ZStack { Image(poster).resizable().scaledToFit(); Image(systemName: "play.circle.fill").font(.system(size: 64)).foregroundStyle(.white).shadow(radius: 6) }.clipShape(RoundedRectangle(cornerRadius: 16)) }.buttonStyle(.plain).accessibilityLabel("Play episode video") }
                Button { if listening { audio?.pause(); listening = false } else { player?.pause(); let newAudio = AVPlayer(url: feed.media(lesson.audio)); audio = newAudio; newAudio.play(); listening = true } } label: { Label(listening ? "Stop narration" : "Listen", systemImage: listening ? "stop.circle" : "headphones") }.buttonStyle(.bordered)
                Text(lesson.body).font(.title3).lineSpacing(6)
                VStack(alignment: .leading, spacing: 16) { Label("Your turn!", systemImage: "lightbulb.fill").font(.title2.bold()); Text(lesson.practice.question).font(.title3); Button(revealed ? "Hide the answer" : "Show the answer") { withAnimation { revealed.toggle() } }.buttonStyle(.borderedProminent).accessibilityHint("Reveals the explanation"); if revealed { Text(lesson.practice.answer).font(.title3).accessibilityLabel("Explanation: \(lesson.practice.answer)") }; if today { Button { store.finish() } label: { Label(store.completed.contains(Feed.day()) ? "Done for today!" : "Got it!", systemImage: "checkmark.circle.fill") }.buttonStyle(.borderedProminent).disabled(store.completed.contains(Feed.day())) } }.padding(22).frame(maxWidth: .infinity, alignment: .leading).background(.regularMaterial, in: RoundedRectangle(cornerRadius: 20))
            }.padding(24).frame(maxWidth: 850).frame(maxWidth: .infinity)
        }.onDisappear { player?.pause(); audio?.pause(); listening = false }
    }
}

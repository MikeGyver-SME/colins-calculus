import Foundation
struct Lesson: Codable, Identifiable, Equatable {
    struct Practice: Codable, Equatable { let question: String; let answer: String }
    let episode: Int; let date: String; let title: String; let body: String
    let practice: Practice; let video: String; let audio: String
    var id: Int { episode }
}
struct Feed: Codable {
    let version: Int; let feed: String; let updated: String; let base: URL; let lessons: [Lesson]
    static func day(_ date: Date = Date()) -> String {
        let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.timeZone = TimeZone(identifier: "America/Chicago"); f.dateFormat = "yyyy-MM-dd"; return f.string(from: date)
    }
    func today(_ day: String) -> Lesson? { lessons.filter { $0.date <= day }.max { ($0.date, $0.episode) < ($1.date, $1.episode) } }
    static let website = URL(string: "https://mikegyver-studio.si/colins-calculus/")!
    static let staticFeed = website.appendingPathComponent("lessons.json")
    func media(_ path: String) -> URL { Self.website.appendingPathComponent((path as NSString).lastPathComponent) }
    var valid: Bool { version == 1 && feed == "colins-calculus" && base.scheme == "https" && !lessons.isEmpty && lessons.map(\.episode) == Array(1...lessons.count) && lessons.allSatisfy { !$0.body.isEmpty && !$0.practice.answer.isEmpty } }
    static func bundled() throws -> Feed { try JSONDecoder().decode(Feed.self, from: Data(contentsOf: Bundle.main.url(forResource: "lessons", withExtension: "json")!)) }
}

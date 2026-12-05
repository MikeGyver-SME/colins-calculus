import XCTest
@testable import ColinsCalculus
final class FeedTests: XCTestCase {
    func testVideoMapping() throws {
        let feed = try Feed.bundled()
        XCTAssertEqual(feed.media(feed.lessons[0].video).absoluteString, "https://mikegyver-studio.si/colins-calculus/calculus-lab-2026-11-09.mp4")
        XCTAssertEqual(feed.media(feed.lessons[1].video).absoluteString, "https://mikegyver-studio.si/colins-calculus/calculus-lab-2026-11-09-ep2.mp4")
    }
    func testBank() throws { let feed = try Feed.bundled(); XCTAssertTrue(feed.valid); XCTAssertEqual(feed.lessons.count, 23); XCTAssertEqual(feed.today("2026-11-09")?.episode, 2); XCTAssertEqual(feed.today("2026-11-30")?.episode, 23); XCTAssertNil(feed.today("2026-11-08")) }
    func testRefreshValidation() throws {
        let original = try Feed.bundled()
        let first = original.lessons[0]
        let corrected = Lesson(episode: first.episode, date: first.date, title: first.title, body: first.body + " Correction.", practice: first.practice, video: first.video, audio: first.audio)
        let revised = Feed(version: 1, feed: original.feed, updated: original.updated, base: original.base, lessons: [corrected] + Array(original.lessons.dropFirst()))
        XCTAssertNil(revised.rejectionReason(previous: original))
        let shorter = Feed(version: 1, feed: original.feed, updated: original.updated, base: original.base, lessons: Array(original.lessons.dropLast()))
        XCTAssertNotNil(shorter.rejectionReason(previous: original))
        let duplicate = Feed(version: 1, feed: original.feed, updated: original.updated, base: original.base, lessons: original.lessons + [first])
        XCTAssertNotNil(duplicate.rejectionReason(previous: original))
    }
}

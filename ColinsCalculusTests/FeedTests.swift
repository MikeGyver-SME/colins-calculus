import XCTest
@testable import ColinsCalculus
final class FeedTests: XCTestCase {
    func testVideoMapping() throws {
        let feed = try Feed.bundled()
        XCTAssertEqual(feed.media(feed.lessons[0].video).absoluteString, "https://mikegyver-studio.si/colins-calculus/calculus-lab-2026-11-09.mp4")
        XCTAssertEqual(feed.media(feed.lessons[1].video).absoluteString, "https://mikegyver-studio.si/colins-calculus/calculus-lab-2026-11-09-ep2.mp4")
    }
    func testBank() throws { let feed = try Feed.bundled(); XCTAssertTrue(feed.valid); XCTAssertEqual(feed.lessons.count, 23); XCTAssertEqual(feed.today("2026-11-09")?.episode, 2); XCTAssertEqual(feed.today("2026-11-30")?.episode, 23); XCTAssertNil(feed.today("2026-11-08")) }
}

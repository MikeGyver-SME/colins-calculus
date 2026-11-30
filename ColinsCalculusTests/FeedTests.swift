import XCTest
@testable import ColinsCalculus
final class FeedTests: XCTestCase {
    func testBank() throws { let feed = try Feed.bundled(); XCTAssertTrue(feed.valid); XCTAssertEqual(feed.lessons.count, 22); XCTAssertEqual(feed.today("2026-11-09")?.episode, 2); XCTAssertEqual(feed.today("2026-11-30")?.episode, 22); XCTAssertNil(feed.today("2026-11-08")) }
}

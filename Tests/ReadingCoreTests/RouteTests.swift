import Foundation
import ReadingCore
import XCTest

final class RouteTests: XCTestCase {
    func testThreeDifferentGames() throws {
        var route = Route()
        XCTAssertFalse(route.finish(2, .chest, units: true, action: true))
        XCTAssertFalse(route.finish(1, .train, units: true, action: true))
        XCTAssertFalse(route.finish(1, .chest, units: false, action: true))
        XCTAssertFalse(route.finish(1, .chest, units: true, action: false))
        XCTAssertTrue(route.finish(1, .chest, units: true, action: true))
        XCTAssertEqual(route.next, .train)
        XCTAssertFalse(route.finish(1, .chest, units: true, action: true))
        XCTAssertFalse(route.finish(2, .chest, units: true, action: true))
        XCTAssertTrue(route.finish(1, .train, units: true, action: true))

        let data = try JSONEncoder().encode(route)
        route = try JSONDecoder().decode(Route.self, from: data)
        XCTAssertFalse(route.finish(2, .chest, units: true, action: true))
        XCTAssertFalse(route.finish(1, .pictures, units: true, action: false))
        let saved = route
        XCTAssertTrue(route.finish(1, .pictures, units: true, action: true))
        XCTAssertEqual(saved.story, 1)
        XCTAssertEqual(saved.next, .pictures)
        XCTAssertEqual(route.story, 2)
        XCTAssertEqual(route.next, .chest)
        XCTAssertTrue(route.finish(2, .chest, units: true, action: true))
        XCTAssertEqual(Route().story, 1)
        XCTAssertEqual(Route().next, .chest)

        for index in [-1, 0, Int.max] {
            let invalid = Data(#"{"story":\#(index),"next":"pictures"}"#.utf8)
            var restored = try JSONDecoder().decode(Route.self, from: invalid)
            XCTAssertFalse(restored.finish(index, .pictures, units: true, action: true))
            XCTAssertEqual(restored.story, index)
            XCTAssertEqual(restored.next, .pictures)
        }
    }
}

import Foundation
import Testing
@testable import Daybook

@MainActor
struct CalendarToolsTests {
    @Test func definitionsAreValidJSON() throws {
        let tools = try JSONSerialization.jsonObject(with: Data(CalendarTools.definitionsJSON.utf8)) as? [[String: Any]]
        #expect(tools?.compactMap { $0["name"] as? String }
            == ["list_events", "find_free_time", "add_event", "add_reminder"])
        #expect(tools?.allSatisfy { $0["inputSchema"] is [String: Any] } == true)
    }
}

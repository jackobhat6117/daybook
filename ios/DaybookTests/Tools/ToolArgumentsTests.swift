import Testing
@testable import Daybook

struct ToolArgumentsTests {
    @Test func titlesAreTidied() throws { #expect(try ToolArguments.title("  Gym\n with  Sara ") == "Gym with Sara") }

    @Test func emptyAndHugeTitlesAreRefused() {
        #expect(throws: ToolError.self) { try ToolArguments.title(" \n ") }
        #expect(throws: ToolError.self) { try ToolArguments.title(nil) }
        #expect(throws: ToolError.self) { try ToolArguments.title(String(repeating: "a", count: 201)) }
    }

    @Test func minutesStayInRange() throws {
        #expect(try ToolArguments.minutes(60, name: "m") == 60)
        #expect(throws: ToolError.self) { try ToolArguments.minutes(0, name: "m") }
        #expect(throws: ToolError.self) { try ToolArguments.minutes(30.5, name: "m") }
        #expect(throws: ToolError.self) { try ToolArguments.minutes("60", name: "m") }
        #expect(throws: ToolError.self) { try ToolArguments.minutes(1e300, name: "m") }
    }
}

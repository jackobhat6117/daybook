import Testing
@testable import Daybook

@MainActor
struct ConfirmationTests {
    let change = ProposedChange(heading: "Add?", title: "Gym", time: nil, destination: "Home")

    @Test(arguments: [true, false])
    func theUsersAnswerComesBack(approved: Bool) async throws {
        let center = ConfirmationCenter()
        let answer = Task { try await center.confirm(change) }
        while center.pending == nil { await Task.yield() }
        center.resolve(approved)
        #expect(try await answer.value == approved)
        #expect(center.pending == nil)
    }

    @Test func aSecondChangeWaitsItsTurn() async throws {
        let center = ConfirmationCenter()
        let first = Task { try await center.confirm(change) }
        while center.pending == nil { await Task.yield() }
        await #expect(throws: ToolError.busy) { try await center.confirm(change) }
        center.resolve(false)
        #expect(try await first.value == false)
    }
}

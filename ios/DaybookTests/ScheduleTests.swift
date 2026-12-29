import Foundation
import Testing
@testable import Daybook

struct ScheduleTests {
    let schedule = Schedule(timeZone: TimeZone(identifier: "Africa/Addis_Ababa")!)

    func at(_ time: String) -> Date { schedule.moment("2026-12-30T\(time)")! }
    func span(_ from: String, _ to: String) -> DateInterval { DateInterval(start: at(from), end: at(to)) }
    func gaps(_ busy: [DateInterval], minimum: Double = 30) -> [DateInterval] {
        Schedule.gaps(in: span("08:00", "20:00"), busy: busy, minimum: minimum * 60)
    }

    @Test func emptyDayIsOneGap() { #expect(gaps([]) == [span("08:00", "20:00")]) }

    @Test func eventsSplitTheDay() {
        #expect(gaps([span("13:00", "14:00"), span("09:00", "09:30")])
            == [span("08:00", "09:00"), span("09:30", "13:00"), span("14:00", "20:00")])
    }

    @Test func overlappingAndNestedEventsMerge() {
        #expect(gaps([span("09:00", "12:00"), span("10:00", "10:30"), span("11:00", "13:00")])
            == [span("08:00", "09:00"), span("13:00", "20:00")])
    }

    @Test func eventsCrossingTheEdgesAreClipped() {
        #expect(gaps([span("07:00", "09:00"), span("19:00", "21:00")]) == [span("09:00", "19:00")])
    }

    @Test func fullDayLeavesNothing() { #expect(gaps([span("07:00", "21:00")]).isEmpty) }

    @Test func gapsOfExactlyTheMinimumStay() {
        let busy = [span("08:30", "10:00"), span("10:29", "20:00")]
        #expect(gaps(busy) == [span("08:00", "08:30")])
    }

    @Test func dayRangeIncludesTheLastDay() throws {
        #expect(try schedule.dayRange(start: "2026-12-30", end: "2026-12-30").duration == 86_400)
        #expect(try schedule.dayRange(start: "2026-12-01", end: "2026-12-31").duration == 31 * 86_400)
    }

    @Test(arguments: [("2026-12-30", "2026-12-29"), ("2026-12-01", "2027-01-01"), ("2026-02-30", "2026-03-01"),
                      ("30/12/2026", "2026-12-31"), ("", "")])
    func badDayRangesAreRefused(start: String, end: String) {
        #expect(throws: ToolError.self) { try schedule.dayRange(start: start, end: end) }
    }

    @Test(arguments: ["2026-12-30T25:00", "2026-12-30T10:60", "2026-13-01T10:00", "2026-12-30 10:00", "tomorrow"])
    func badMomentsAreRefused(text: String) { #expect(schedule.moment(text) == nil) }

    @Test func anHourTheClocksSkipIsRefused() {
        let newYork = Schedule(timeZone: TimeZone(identifier: "America/New_York")!)
        #expect(newYork.moment("2026-03-08T02:30") == nil)
        #expect(newYork.moment("2026-03-08T03:30") != nil)
    }

    @Test func backwardsWindowIsRefused() {
        #expect(throws: ToolError.self) { try schedule.window(date: "2026-12-30", from: "18:00", to: "09:00") }
    }
}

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

    @Test func definitionsAreValidJSON() throws {
        let tools = try JSONSerialization.jsonObject(with: Data(CalendarTools.definitionsJSON.utf8)) as? [[String: Any]]
        #expect(tools?.compactMap { $0["name"] as? String }
            == ["list_events", "find_free_time", "add_event", "add_reminder"])
        #expect(tools?.allSatisfy { $0["inputSchema"] is [String: Any] } == true)
    }
}

struct DayPlanTests {
    let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Africa/Addis_Ababa")!
        return calendar
    }()

    private func at(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute))!
    }

    private func item(_ title: String, _ start: Date, _ end: Date, allDay: Bool = false) -> DayItem {
        DayItem(id: title, title: title, start: start, end: end, isAllDay: allDay, calendarName: "Home",
                color: .init(red: 0, green: 0, blue: 0))
    }

    private func plan(_ items: [DayItem], now: Date) -> DayPlan { DayPlan(items: items, now: now, calendar: calendar) }

    @Test func highlightMovesThroughTheDay() {
        let review = item("Review", at(29, 16), at(29, 17)), standUp = item("Stand-up", at(30, 9), at(30, 10))
        let holiday = item("Holiday", at(29, 0), at(30, 0), allDay: true)
        let day = plan([standUp, review, holiday], now: at(29, 12))
        #expect(day.highlight(at: at(29, 12)) == .next(review))
        #expect(day.highlight(at: at(29, 16)) == .now(review))
        #expect(day.highlight(at: at(29, 17)) == .tomorrow(standUp))
        #expect(plan([holiday], now: at(29, 12)).highlight(at: at(29, 12)) == .nothing)
    }

    @Test func allDayEventsComeFirst() {
        let early = item("Early", at(29, 7), at(29, 8)), holiday = item("Holiday", at(29, 0), at(30, 0), allDay: true)
        #expect(plan([early, holiday], now: at(29, 12)).items.map(\.title) == ["Holiday", "Early"])
    }

    @Test func anEventPastMidnightShowsOnBothDays() {
        let party = item("Party", at(29, 22), at(30, 2))
        let day = plan([party], now: at(29, 12))
        #expect(day.items(on: day.today) == [party])
        #expect(day.items(on: day.tomorrow) == [party])
        #expect(party.time(on: day.today) == .from(at(29, 22)))
        #expect(party.time(on: day.tomorrow) == .until(at(30, 2)))
    }

    @Test func anEventEndingAtMidnightStaysOnItsDay() {
        let late = item("Late", at(29, 23), at(30, 0))
        let day = plan([late], now: at(29, 12))
        #expect(day.items(on: day.today) == [late])
        #expect(day.items(on: day.tomorrow).isEmpty)
        #expect(late.time(on: day.today) == .between(at(29, 23), at(30, 0)))
    }
}

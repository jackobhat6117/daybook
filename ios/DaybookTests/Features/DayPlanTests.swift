import Foundation
import Testing
@testable import Daybook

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

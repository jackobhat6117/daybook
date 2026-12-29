import Foundation

/// One calendar event as the day view shows it. No EventKit, so it is easy to test.
struct DayItem: Identifiable, Equatable {
    let id: String
    let title: String
    let start: Date
    let end: Date
    let isAllDay: Bool
    let calendarName: String
    let color: RGB

    struct RGB: Equatable { let red, green, blue: Double }

    enum Time: Equatable { case allDay, until(Date), from(Date), between(Date, Date) }

    /// How the event reads on one day. An event that crosses midnight shows only the part on that day.
    func time(on day: DateInterval) -> Time {
        let startsEarlier = start < day.start, endsLater = end > day.end
        if isAllDay || (startsEarlier && endsLater) { return .allDay }
        if startsEarlier { return .until(end) }
        if endsLater { return .from(start) }
        return .between(start, end)
    }
}

/// Today's and tomorrow's events, and what matters now.
struct DayPlan: Equatable {
    enum Highlight: Equatable {
        case now(DayItem), next(DayItem), tomorrow(DayItem), nothing
    }

    let today: DateInterval
    let tomorrow: DateInterval
    let items: [DayItem]

    init(items: [DayItem], now: Date, calendar: Calendar = .current) {
        let start = calendar.startOfDay(for: now)
        let middle = calendar.date(byAdding: .day, value: 1, to: start) ?? start.addingTimeInterval(86_400)
        let end = calendar.date(byAdding: .day, value: 2, to: start) ?? middle.addingTimeInterval(86_400)
        today = DateInterval(start: start, end: middle)
        tomorrow = DateInterval(start: middle, end: end)
        self.items = items.sorted { ($0.isAllDay ? 0 : 1, $0.start, $0.title) < ($1.isAllDay ? 0 : 1, $1.start, $1.title) }
    }

    /// An event that ends at midnight belongs to the day before it.
    func items(on day: DateInterval) -> [DayItem] {
        items.filter { $0.start < day.end && ($0.end > day.start || $0.start >= day.start) }
    }

    /// All-day events are background, so they never hide the next timed event.
    func highlight(at now: Date) -> Highlight {
        let timed = items(on: today).filter { !$0.isAllDay }
        if let current = timed.last(where: { $0.start <= now && $0.end > now }) { return .now(current) }
        if let next = timed.first(where: { $0.start > now }) { return .next(next) }
        if let first = items(on: tomorrow).first(where: { !$0.isAllDay && $0.start >= tomorrow.start }) { return .tomorrow(first) }
        return .nothing
    }
}

import Foundation

enum ToolError: LocalizedError, Equatable {
    case unknownTool(String), invalidArguments(String), accessDenied(String), noList(String), busy

    var errorDescription: String? {
        switch self {
        case .unknownTool(let name): "There is no tool named \(name)."
        case .invalidArguments(let reason): reason
        case .accessDenied(let kind): "\(kind) access is off. The user can turn it on in Settings > Daybook > \(kind)."
        case .noList(let kind): "The phone has no place to save new \(kind)."
        case .busy: "Another change is waiting for the user's answer. Add one thing at a time."
        }
    }
}

/// Reads the dates and times a model writes, and finds gaps between events. No EventKit, so it is easy to test.
struct Schedule {
    private let calendar: Calendar

    /// Dates from the model are Gregorian, whatever calendar the phone displays.
    init(timeZone: TimeZone = .current) {
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = timeZone
        calendar = gregorian
    }

    func day(_ text: String?) -> Date? {
        guard let match = text?.wholeMatch(of: /(\d{4})-(\d{2})-(\d{2})/) else { return nil }
        return date(DateComponents(year: Int(match.1), month: Int(match.2), day: Int(match.3)))
    }

    /// A local date and time, YYYY-MM-DDTHH:MM.
    func moment(_ text: String?) -> Date? {
        guard let match = text?.wholeMatch(of: /(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2})/) else { return nil }
        return date(DateComponents(year: Int(match.1), month: Int(match.2), day: Int(match.3),
                                   hour: Int(match.4), minute: Int(match.5)))
    }

    /// The interval from the first midnight to the one after the last day.
    func dayRange(start: String?, end: String?) throws -> DateInterval {
        guard let first = day(start), let last = day(end) else {
            throw ToolError.invalidArguments("start_date and end_date must be real dates written YYYY-MM-DD.")
        }
        guard last >= first else { throw ToolError.invalidArguments("end_date is before start_date.") }
        guard let days = calendar.dateComponents([.day], from: first, to: last).day, days < 31,
              let finish = calendar.date(byAdding: .day, value: 1, to: last) else {
            throw ToolError.invalidArguments("Ask for at most 31 days at a time.")
        }
        return DateInterval(start: first, end: finish)
    }

    func window(date: String?, from: String, to: String) throws -> DateInterval {
        guard let date, let start = moment("\(date)T\(from)"), let end = moment("\(date)T\(to)") else {
            throw ToolError.invalidArguments("date must be YYYY-MM-DD, and from and to must be HH:MM.")
        }
        guard end > start else { throw ToolError.invalidArguments("to must be later than from.") }
        return DateInterval(start: start, end: end)
    }

    func components(of date: Date) -> DateComponents {
        var parts = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        parts.calendar = calendar
        parts.timeZone = calendar.timeZone
        return parts
    }

    /// The gaps of at least `minimum` seconds that `busy` leaves in `window`. `busy` may overlap and be unsorted.
    static func gaps(in window: DateInterval, busy: [DateInterval], minimum: TimeInterval) -> [DateInterval] {
        var gaps: [DateInterval] = []
        var cursor = window.start
        for event in busy.sorted(by: { $0.start < $1.start }) where event.end > window.start && event.start < window.end {
            if event.start > cursor { gaps.append(DateInterval(start: cursor, end: event.start)) }
            cursor = max(cursor, event.end)
        }
        if cursor < window.end { gaps.append(DateInterval(start: cursor, end: window.end)) }
        return gaps.filter { $0.duration >= minimum }
    }

    /// Refuses dates that do not exist, such as 30 February or an hour the clocks skip.
    private func date(_ parts: DateComponents) -> Date? {
        guard let date = calendar.date(from: parts) else { return nil }
        let back = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        guard back.year == parts.year, back.month == parts.month, back.day == parts.day,
              parts.hour == nil || (back.hour == parts.hour && back.minute == parts.minute) else { return nil }
        return date
    }
}

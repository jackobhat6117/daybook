import EventKit
import Foundation

@MainActor
final class CalendarTools {
    private let store: EKEventStore
    private let confirmations: ConfirmationCenter
    /// Read at each call, so a trip to another time zone needs no restart.
    private var schedule: Schedule { Schedule() }

    init(confirmations: ConfirmationCenter, store: EKEventStore) {
        self.confirmations = confirmations
        self.store = store
    }

    static let definitionsJSON = #"""
    [
      {"name": "list_events",
       "description": "Lists the events in the user's iPhone calendar from start_date to end_date, both included, at most 31 days. Times are in the phone's time zone.",
       "annotations": {"readOnlyHint": true},
       "inputSchema": {"type": "object", "properties": {
         "start_date": {"type": "string", "description": "First day, YYYY-MM-DD"},
         "end_date": {"type": "string", "description": "Last day, YYYY-MM-DD"}},
         "required": ["start_date", "end_date"], "additionalProperties": false}},
      {"name": "find_free_time",
       "description": "Finds the gaps between events on one day. All-day events do not block time and are listed apart.",
       "annotations": {"readOnlyHint": true},
       "inputSchema": {"type": "object", "properties": {
         "date": {"type": "string", "description": "YYYY-MM-DD"},
         "from": {"type": "string", "description": "Start of the search, HH:MM in 24 hour time. 08:00 when left out"},
         "to": {"type": "string", "description": "End of the search, HH:MM in 24 hour time. 20:00 when left out"},
         "minimum_minutes": {"type": "integer", "minimum": 5, "maximum": 1440, "description": "Shortest gap to return. 30 when left out"}},
         "required": ["date"], "additionalProperties": false}},
      {"name": "add_event",
       "description": "Proposes a calendar event. The phone asks the user, and the event is saved only if the result's status is added.",
       "annotations": {"readOnlyHint": false, "destructiveHint": false},
       "inputSchema": {"type": "object", "properties": {
         "title": {"type": "string"},
         "start": {"type": "string", "description": "Local start, YYYY-MM-DDTHH:MM"},
         "duration_minutes": {"type": "integer", "minimum": 5, "maximum": 1440}},
         "required": ["title", "start", "duration_minutes"], "additionalProperties": false}},
      {"name": "add_reminder",
       "description": "Proposes a reminder. The phone asks the user, and the reminder is saved only if the result's status is added.",
       "annotations": {"readOnlyHint": false, "destructiveHint": false},
       "inputSchema": {"type": "object", "properties": {
         "title": {"type": "string"},
         "due": {"type": "string", "description": "Local time to remind the user, YYYY-MM-DDTHH:MM. Leave out for no time"}},
         "required": ["title"], "additionalProperties": false}}
    ]
    """#

    func call(_ name: String, arguments: [String: Any]) async throws -> String {
        switch name {
        case "list_events": try await listEvents(arguments)
        case "find_free_time": try await findFreeTime(arguments)
        case "add_event": try await addEvent(arguments)
        case "add_reminder": try await addReminder(arguments)
        default: throw ToolError.unknownTool(name)
        }
    }

    // MARK: Reading

    private struct EventRow: Encodable { let title: String, start: String, end: String, allDay: Bool, calendar: String }
    private struct Gap: Encodable { let start: String, end: String, minutes: Int }
    private struct FreeTime: Encodable { let free: [Gap], allDayEvents: [String] }

    private func listEvents(_ arguments: [String: Any]) async throws -> String {
        let range = try schedule.dayRange(start: arguments["start_date"] as? String, end: arguments["end_date"] as? String)
        try await requireCalendar()
        return try json(["events": events(in: range).map {
            EventRow(title: $0.title ?? "Untitled", start: stamp($0.startDate), end: stamp($0.endDate),
                     allDay: $0.isAllDay, calendar: $0.calendar.title)
        }])
    }

    private func findFreeTime(_ arguments: [String: Any]) async throws -> String {
        let window = try schedule.window(date: arguments["date"] as? String, from: arguments["from"] as? String ?? "08:00",
                                         to: arguments["to"] as? String ?? "20:00")
        let minutes = try ToolArguments.minutes(arguments["minimum_minutes"] ?? 30, name: "minimum_minutes")
        try await requireCalendar()
        let found = events(in: window)
        let busy = found.filter { !$0.isAllDay && $0.availability != .free && $0.endDate >= $0.startDate }
            .map { DateInterval(start: $0.startDate, end: $0.endDate) }
        let gaps = Schedule.gaps(in: window, busy: busy, minimum: Double(minutes) * 60)
        return try json(FreeTime(
            free: gaps.map { Gap(start: stamp($0.start), end: stamp($0.end), minutes: Int($0.duration / 60)) },
            allDayEvents: found.filter(\.isAllDay).map { $0.title ?? "Untitled" }))
    }

    private func events(in range: DateInterval) -> [EKEvent] {
        store.events(matching: store.predicateForEvents(withStart: range.start, end: range.end, calendars: nil))
            .filter { $0.status != .canceled }
            .sorted { $0.startDate < $1.startDate }
    }

    // MARK: Writing, always after the user's answer

    private func addEvent(_ arguments: [String: Any]) async throws -> String {
        let title = try ToolArguments.title(arguments["title"])
        guard let start = schedule.moment(arguments["start"] as? String) else {
            throw ToolError.invalidArguments("start must be a real local time written YYYY-MM-DDTHH:MM.")
        }
        let minutes = try ToolArguments.minutes(arguments["duration_minutes"], name: "duration_minutes")
        try await requireCalendar()
        guard let calendar = store.defaultCalendarForNewEvents else { throw ToolError.noList("events") }
        let end = start.addingTimeInterval(Double(minutes) * 60)
        let approved = try await confirmations.confirm(ProposedChange(
            heading: "Add event?", title: title,
            time: (start..<end).formatted(.interval.weekday(.wide).day().month(.wide).year().hour().minute()),
            destination: calendar.title))
        guard approved else { return Self.declined }
        let event = EKEvent(eventStore: store)
        event.title = title
        event.startDate = start
        event.endDate = end
        event.calendar = calendar
        try store.save(event, span: .thisEvent)
        return try json(["status": "added", "title": title, "start": stamp(start), "end": stamp(end)])
    }

    private func addReminder(_ arguments: [String: Any]) async throws -> String {
        let title = try ToolArguments.title(arguments["title"])
        var due: Date?
        if let text = arguments["due"], !(text is NSNull) {
            guard let moment = schedule.moment(text as? String) else {
                throw ToolError.invalidArguments("due must be a real local time written YYYY-MM-DDTHH:MM.")
            }
            due = moment
        }
        guard try await store.requestFullAccessToReminders() else { throw ToolError.accessDenied("Reminders") }
        guard let list = store.defaultCalendarForNewReminders() else { throw ToolError.noList("reminders") }
        let approved = try await confirmations.confirm(ProposedChange(
            heading: "Add reminder?", title: title,
            time: due?.formatted(.dateTime.weekday(.wide).day().month(.wide).year().hour().minute()),
            destination: list.title))
        guard approved else { return Self.declined }
        let reminder = EKReminder(eventStore: store)
        reminder.title = title
        reminder.calendar = list
        if let due {
            reminder.dueDateComponents = schedule.components(of: due)
            reminder.addAlarm(EKAlarm(absoluteDate: due))
        }
        try store.save(reminder, commit: true)
        return try json(["status": "added", "title": title])
    }

    private static let declined = #"{"status":"declined","message":"The user chose not to add this. Do not try again unless they ask."}"#

    // MARK: Helpers

    private func requireCalendar() async throws {
        guard try await store.requestFullAccessToEvents() else { throw ToolError.accessDenied("Calendars") }
    }

    private func stamp(_ date: Date) -> String { date.formatted(Date.ISO8601FormatStyle(timeZone: .current)) }

    private func json(_ value: some Encodable) throws -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        return String(decoding: try encoder.encode(value), as: UTF8.self)
    }
}

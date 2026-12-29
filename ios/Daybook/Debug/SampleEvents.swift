#if DEBUG
import EventKit

/// Fills a "Daybook sample" calendar, for tests and recordings without personal events.
/// Launch with `-seedSampleEvents YES`. It replaces the calendar it made before, so the dates stay current.
@MainActor
enum SampleEvents {
    private static let title = "Daybook sample"

    static func seedIfAsked() async {
        guard UserDefaults.standard.bool(forKey: "seedSampleEvents") else { return }
        let store = EKEventStore()
        do {
            guard try await store.requestFullAccessToEvents(),
                  let source = store.defaultCalendarForNewEvents?.source
                    ?? store.sources.first(where: { $0.sourceType == .local }) else { return }
            for old in store.calendars(for: .event) where old.title == title {
                try store.removeCalendar(old, commit: false)
            }
            let calendar = EKCalendar(for: .event, eventStore: store)
            calendar.title = title
            calendar.source = source
            try store.saveCalendar(calendar, commit: false)
            for (name, days, hour, minutes) in [("Design review", 0, 16, 60), ("Dinner with family", 0, 19, 90),
                                                ("Team stand-up", 1, 9, 30), ("Lunch with Sara", 1, 13, 60),
                                                ("Dentist", 2, 15, 45)] {
                let today = Calendar.current.startOfDay(for: .now)
                guard let day = Calendar.current.date(byAdding: .day, value: days, to: today),
                      let start = Calendar.current.date(bySettingHour: hour, minute: 0, second: 0, of: day) else { continue }
                let event = EKEvent(eventStore: store)
                event.title = name
                event.startDate = start
                event.endDate = start.addingTimeInterval(Double(minutes) * 60)
                event.calendar = calendar
                try store.save(event, span: .thisEvent, commit: false)
            }
            try store.commit()
        } catch {
            print("Sample events: \(error)")
        }
    }
}
#endif

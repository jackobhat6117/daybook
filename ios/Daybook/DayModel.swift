import EventKit
import Observation
import UIKit

/// Keeps the day view in step with the phone's calendar.
@MainActor
@Observable
final class DayModel {
    enum Access { case notAsked, denied, granted }

    private(set) var access = Access.notAsked
    private(set) var plan = DayPlan(items: [], now: .now)
    @ObservationIgnored private let store: EKEventStore

    init(store: EKEventStore) {
        self.store = store
        refresh()
    }

    func refresh() {
        access = switch EKEventStore.authorizationStatus(for: .event) {
        case .fullAccess: .granted
        case .notDetermined: .notAsked
        default: .denied
        }
        let days = DayPlan(items: [], now: .now)
        guard access == .granted else { plan = days; return }
        let found = store.events(matching: store.predicateForEvents(
            withStart: days.today.start, end: days.tomorrow.end, calendars: nil))
        plan = DayPlan(items: found.filter { $0.status != .canceled }.map(DayItem.init), now: .now)
    }

    /// Asked from a button, never at launch, so the reason for the prompt is clear.
    func requestAccess() async {
        _ = try? await store.requestFullAccessToEvents()
        refresh()
    }

    /// Runs for as long as the view is on screen.
    func followChanges() async {
        for await _ in NotificationCenter.default.notifications(named: .EKEventStoreChanged).map({ _ in () }) { refresh() }
    }
}

private extension DayItem {
    init(_ event: EKEvent) {
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0
        UIColor(cgColor: event.calendar.cgColor).getRed(&red, green: &green, blue: &blue, alpha: nil)
        // Repeats of one event share an identifier, so the start keeps them apart.
        self.init(id: "\(event.calendarItemIdentifier) \(event.startDate.timeIntervalSince1970)",
                  title: event.title ?? "Untitled", start: event.startDate, end: event.endDate,
                  isAllDay: event.isAllDay, calendarName: event.calendar.title,
                  color: RGB(red: red, green: green, blue: blue))
    }
}

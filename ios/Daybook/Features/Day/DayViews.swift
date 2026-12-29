import SwiftUI

/// The strip above the chat: the date and what is next. Tapping it opens the full list.
struct TodayCard: View {
    let model: DayModel
    let open: () -> Void

    var body: some View {
        TimelineView(.everyMinute) { context in
            Group {
                if model.access == .granted {
                    Button(action: open) { row(at: context.date) }
                        .accessibilityHint("Shows today and tomorrow")
                } else {
                    VStack(alignment: .leading, spacing: 8) {
                        date(context.date)
                        CalendarAccess(model: model)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
                }
            }
            .buttonStyle(.plain)
            .background(Theme.ground, in: .rect(cornerRadius: 20))
        }
        // The full list grows without a limit. This strip stops here so the chat keeps its room.
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .padding(.horizontal)
        .padding(.vertical, 8)
    }

    private func row(at now: Date) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                date(now)
                highlight(at: now).font(.subheadline).foregroundStyle(Theme.muted)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Theme.muted)
                .accessibilityHidden(true)
        }
        .padding()
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }

    private func date(_ now: Date) -> some View {
        Text(now, format: .dateTime.weekday(.wide).day().month(.wide)).font(.title3.bold())
    }

    private func highlight(at now: Date) -> Text {
        switch model.plan.highlight(at: now) {
        case .now(let item): Text("Now: \(item.title), until \(item.end, format: .dateTime.hour().minute())")
        case .next(let item): Text("Next: \(item.title), \(item.start, format: .dateTime.hour().minute())")
        case .tomorrow(let item):
            Text("Nothing else today. Tomorrow: \(item.title), \(item.start, format: .dateTime.hour().minute())")
        case .nothing: Text("Nothing else today or tomorrow")
        }
    }
}

/// Explains why the events are missing, and offers the one step that fixes it.
struct CalendarAccess: View {
    let model: DayModel
    @Environment(\.openURL) private var openURL

    var body: some View {
        if model.access == .notAsked {
            Button("Show my events") { Task { await model.requestAccess() } }
                .buttonStyle(.bordered).tint(Theme.accent)
        } else {
            Text("Calendar access is off, so Daybook can't show your events.")
                .font(.subheadline).foregroundStyle(Theme.muted)
            Button("Open Settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
            }
            .buttonStyle(.bordered).tint(Theme.accent)
        }
    }
}

struct DaySheet: View {
    let model: DayModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                section("Today", model.plan.today)
                section("Tomorrow", model.plan.tomorrow)
            }
            .navigationTitle("Your days")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationBackground(Color(.systemGroupedBackground))
    }

    private func section(_ name: LocalizedStringKey, _ day: DateInterval) -> some View {
        Section {
            let items = model.plan.items(on: day)
            if items.isEmpty { Text("No events").foregroundStyle(Theme.muted) }
            ForEach(items) { DayRow(item: $0, day: day) }
        } header: {
            Text(name)
        }
    }
}

private struct DayRow: View {
    let item: DayItem
    let day: DateInterval

    var body: some View {
        HStack(spacing: 12) {
            Capsule()
                .fill(Color(red: item.color.red, green: item.color.green, blue: item.color.blue))
                .frame(width: 4)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(item.title).font(.headline)
                time.font(.subheadline)
                // The name carries what the colour shows, for anyone who can't tell the colours apart.
                Text(item.calendarName).font(.footnote).foregroundStyle(Theme.muted)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var time: Text {
        switch item.time(on: day) {
        case .allDay: Text("All day")
        case .until(let end): Text("Until \(end, format: .dateTime.hour().minute())")
        case .from(let start): Text("From \(start, format: .dateTime.hour().minute())")
        case .between(let start, let end):
            Text(start == end ? start.formatted(.dateTime.hour().minute())
                              : (start..<end).formatted(.interval.hour().minute()))
        }
    }
}

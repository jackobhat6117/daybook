import EventKit
import SwiftUI

struct ContentView: View {
    @State private var confirmations: ConfirmationCenter
    @State private var tools: CalendarTools
    @State private var day: DayModel
    @State private var popup: PopupWindow?
    @State private var showsDay = false
    @State private var isTyping = false
    @State private var loadError: String?
    @State private var reloadToken = 0
    @Environment(\.scenePhase) private var scenePhase

    init() {
        let center = ConfirmationCenter()
        let store = EKEventStore()
        _confirmations = State(initialValue: center)
        _tools = State(initialValue: CalendarTools(confirmations: center, store: store))
        _day = State(initialValue: DayModel(store: store))
    }

    var body: some View {
        VStack(spacing: 0) {
            if !isTyping { TodayCard(model: day) { showsDay = true } }
            chat
        }
        .background(Theme.surface)
        .tint(Theme.accent)
        .sheet(item: sheet) { sheet in
            switch sheet {
            case .change(let change): ConfirmationSheet(change: change) { confirmations.resolve($0) }
            case .signIn(let window): SignInSheet(window: window) { popup = nil }
            case .day: DaySheet(model: day)
            }
        }
        .task { await day.followChanges() }
        .onChange(of: scenePhase) { if scenePhase == .active { day.refresh() } }
        // The on-screen keyboard takes half the screen, so the strip gives its room to the chat.
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { note in
            let frame = note.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect
            isTyping = (frame?.height ?? 0) > 200
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
            isTyping = false
        }
    }

    private var chat: some View {
        ChatWebView(url: AppConfig.chatURL, tools: tools, popup: $popup, loadError: $loadError)
            .id(reloadToken)
            .overlay {
                if let loadError {
                    ContentUnavailableView {
                        Label("Chat unavailable", systemImage: "wifi.exclamationmark")
                    } description: {
                        Text(loadError)
                    } actions: {
                        Button("Try again") {
                            self.loadError = nil
                            reloadToken += 1
                        }
                    }
                    .background(Theme.surface)
                }
            }
    }

    private enum Sheet: Identifiable {
        case change(ProposedChange), signIn(PopupWindow), day

        var id: String {
            switch self {
            case .change(let change): change.id.uuidString
            case .signIn(let window): window.id.uuidString
            case .day: "day"
            }
        }
    }

    /// One sheet at a time. A change the AI proposes comes first, because the chat waits for its answer.
    /// Swiping it away counts as "Don't add".
    private var sheet: Binding<Sheet?> {
        Binding {
            if let change = confirmations.pending { return .change(change) }
            if let popup { return .signIn(popup) }
            return showsDay ? .day : nil
        } set: { value in
            guard value == nil else { return }
            if confirmations.pending != nil { confirmations.resolve(false) }
            else if popup != nil { popup = nil }
            else { showsDay = false }
        }
    }
}

private struct SignInSheet: View {
    let window: PopupWindow
    let cancel: () -> Void

    var body: some View {
        NavigationStack {
            PopupWebView(webView: window.webView)
                .navigationTitle("Sign in")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Cancel", action: cancel) }
                }
        }
    }
}

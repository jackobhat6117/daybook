import SwiftUI

struct ContentView: View {
    @State private var confirmations: ConfirmationCenter
    @State private var tools: CalendarTools
    @State private var popup: PopupWindow?
    @State private var loadError: String?
    @State private var reloadToken = 0

    init() {
        let center = ConfirmationCenter()
        _confirmations = State(initialValue: center)
        _tools = State(initialValue: CalendarTools(confirmations: center))
    }

    var body: some View {
        NavigationStack {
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
                        .background(.background)
                    }
                }
                .sheet(item: pendingChange) { change in
                    ConfirmationSheet(change: change) { confirmations.resolve($0) }
                }
                .navigationTitle("Daybook")
                .navigationBarTitleDisplayMode(.inline)
        }
        .sheet(item: $popup) { window in
            NavigationStack {
                PopupWebView(webView: window.webView)
                    .navigationTitle("Sign in")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Cancel") { popup = nil }
                        }
                    }
            }
        }
    }

    /// Swiping the sheet away counts as "Don't add".
    private var pendingChange: Binding<ProposedChange?> {
        Binding(get: { confirmations.pending }, set: { if $0 == nil { confirmations.resolve(false) } })
    }
}

import SwiftUI

struct ContentView: View {
    @State private var popup: PopupWindow?
    @State private var loadError: String?
    @State private var reloadToken = 0

    var body: some View {
        NavigationStack {
            ChatWebView(url: AppConfig.chatURL, popup: $popup, loadError: $loadError)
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
}

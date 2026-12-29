import Foundation

enum AppConfig {
    /// The page that holds the chat. Development only: the simulator reaches the Mac's dev server.
    static let chatURL = URL(string: "http://localhost:5183/")!

    /// Only this exact origin may call the calendar tools.
    static func isChatOrigin(scheme: String, host: String, port: Int) -> Bool {
        scheme == chatURL.scheme && host == chatURL.host && port == (chatURL.port ?? 0)
    }
}

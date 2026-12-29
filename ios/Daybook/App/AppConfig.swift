import Foundation

enum AppConfig {
    /// The page that holds the chat. Development only: the simulator reaches the Mac's dev server.
    static let chatURL: URL = {
        let page = URL(string: "http://localhost:5183/")!
        #if DEBUG
        // Buttons that call each tool without an AI account.
        if UserDefaults.standard.bool(forKey: "showToolChecks") {
            return page.appending(queryItems: [URLQueryItem(name: "checks", value: nil)])
        }
        #endif
        return page
    }()

    /// Only this exact origin may call the calendar tools.
    static func isChatOrigin(scheme: String, host: String, port: Int) -> Bool {
        scheme == chatURL.scheme && host == chatURL.host && port == (chatURL.port ?? 0)
    }
}

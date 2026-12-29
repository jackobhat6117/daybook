import WebKit

/// Lets the chat page list and call the tools written in Swift.
/// The page sends `{ op: "list" }` or `{ op: "call", name, args }` and gets JSON text back.
@MainActor
final class ToolBridge: NSObject, WKScriptMessageHandlerWithReply {
    static let name = "daybook"
    private let tools: CalendarTools

    init(tools: CalendarTools) { self.tools = tools }

    func userContentController(_ controller: WKUserContentController,
                               didReceive message: WKScriptMessage) async -> (Any?, String?) {
        let origin = message.frameInfo.securityOrigin
        guard message.frameInfo.isMainFrame,
              AppConfig.isChatOrigin(scheme: origin.protocol, host: origin.host, port: origin.port) else {
            return (nil, "This page may not use Daybook's tools.")
        }
        guard let body = message.body as? [String: Any], let op = body["op"] as? String else {
            return (nil, "Malformed request.")
        }
        do {
            switch op {
            case "list":
                return (CalendarTools.definitionsJSON, nil)
            case "call":
                guard let name = body["name"] as? String else { return (nil, "Missing tool name.") }
                return (try await tools.call(name, arguments: body["args"] as? [String: Any] ?? [:]), nil)
            default:
                return (nil, "Unknown operation.")
            }
        } catch {
            return (nil, error.localizedDescription)
        }
    }
}

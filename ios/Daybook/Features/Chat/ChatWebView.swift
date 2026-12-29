import SwiftUI
import WebKit

struct PopupWindow: Identifiable {
    let id = UUID()
    let webView: WKWebView
}

struct PopupWebView: UIViewRepresentable {
    let webView: WKWebView
    func makeUIView(context: Context) -> WKWebView { webView }
    func updateUIView(_ view: WKWebView, context: Context) {}
}

struct ChatWebView: UIViewRepresentable {
    let url: URL
    let tools: CalendarTools
    @Binding var popup: PopupWindow?
    @Binding var loadError: String?

    func makeCoordinator() -> Coordinator { Coordinator(parent: self) }

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.userContentController.addScriptMessageHandler(
            ToolBridge(tools: tools), contentWorld: .page, name: ToolBridge.name)
        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.navigationDelegate = context.coordinator
        webView.uiDelegate = context.coordinator
        // Without this, the web view shows white in dark mode until the page has loaded.
        webView.isOpaque = false
        webView.backgroundColor = Theme.surfaceColor
        #if DEBUG
        webView.isInspectable = true
        #endif
        context.coordinator.mainWebView = webView
        webView.load(URLRequest(url: url))
        return webView
    }

    func updateUIView(_ view: WKWebView, context: Context) {
        context.coordinator.parent = self
        context.coordinator.textScale = context.environment.dynamicTypeSize.chatScale
    }

    static func dismantleUIView(_ view: WKWebView, coordinator: Coordinator) {
        view.configuration.userContentController.removeScriptMessageHandler(
            forName: ToolBridge.name, contentWorld: .page)
    }

    @MainActor
    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate {
        var parent: ChatWebView
        weak var mainWebView: WKWebView?
        var textScale = 1.0 { didSet { if textScale != oldValue { sendTextScale() } } }

        init(parent: ChatWebView) { self.parent = parent }

        /// The SDK opens an empty window during the tap, then sends it to the provider.
        /// Returning a child web view keeps it linked to the page, so the sign-in can report back.
        func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                     for action: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
            let child = WKWebView(frame: .zero, configuration: configuration)
            child.navigationDelegate = self
            child.uiDelegate = self
            #if DEBUG
            child.isInspectable = true
            #endif
            parent.popup = PopupWindow(webView: child)
            return child
        }

        /// `pageZoom` would push the page past the screen's edge. The page scales itself, so its lines wrap again.
        private func sendTextScale() {
            mainWebView?.evaluateJavaScript(
                "document.documentElement.style.setProperty('--text-scale', '\(textScale)')", completionHandler: nil)
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            if webView === mainWebView { sendTextScale() }
        }

        func webViewDidClose(_ webView: WKWebView) {
            if parent.popup?.webView === webView { parent.popup = nil }
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!,
                     withError error: Error) {
            guard webView === mainWebView, (error as NSError).code != NSURLErrorCancelled else { return }
            parent.loadError = error.localizedDescription
        }

        func webViewWebContentProcessDidTerminate(_ webView: WKWebView) { webView.reload() }
    }
}

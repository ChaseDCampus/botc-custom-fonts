import SwiftUI
import WebKit

/// Shows the game website full-screen, with no browser address bar or tabs.
struct GameWebView: UIViewRepresentable {
    let url: URL
    let controller: GameController

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        config.websiteDataStore = .default() // stay logged in between launches
        GameController.install(in: config, controller: controller)

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.uiDelegate = context.coordinator
        webView.navigationDelegate = context.coordinator
        webView.allowsBackForwardNavigationGestures = true
        webView.isOpaque = false
        webView.backgroundColor = .black
        webView.scrollView.backgroundColor = .black
        // The page lays itself out to fit the screen; don't let it slide around under the keyboard.
        webView.scrollView.isScrollEnabled = false
        webView.scrollView.bounces = false
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        context.coordinator.mainWebView = webView
        controller.webView = webView
        #if targetEnvironment(simulator)
        DevBridge.start(webView)
        #endif

        webView.load(URLRequest(url: url))
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {}

    final class Coordinator: NSObject, WKUIDelegate, WKNavigationDelegate {
        weak var mainWebView: WKWebView?
        private var popup: PopupController?

        // MARK: Microphone / camera for voice chat

        func webView(_ webView: WKWebView,
                     requestMediaCapturePermissionFor origin: WKSecurityOrigin,
                     initiatedByFrame frame: WKFrameInfo,
                     type: WKMediaCaptureType,
                     decisionHandler: @escaping (WKPermissionDecision) -> Void) {
            let trusted = origin.host == "botc.app" || origin.host.hasSuffix(".botc.app")
            decisionHandler(trusted ? .grant : .prompt)
        }

        // MARK: Links

        func webView(_ webView: WKWebView,
                     decidePolicyFor navigationAction: WKNavigationAction,
                     decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            guard let url = navigationAction.request.url,
                  let scheme = url.scheme?.lowercased() else {
                decisionHandler(.allow)
                return
            }
            if scheme == "http" || scheme == "https" || scheme == "about" || scheme == "blob" || scheme == "data" {
                decisionHandler(.allow)
            } else {
                // mailto:, discord://, etc. — hand off to the right app.
                UIApplication.shared.open(url)
                decisionHandler(.cancel)
            }
        }

        /// Pop-up windows (for example a "log in with…" window) open on top of the game.
        func webView(_ webView: WKWebView,
                     createWebViewWith configuration: WKWebViewConfiguration,
                     for navigationAction: WKNavigationAction,
                     windowFeatures: WKWindowFeatures) -> WKWebView? {
            guard let presenter = topViewController(from: webView) else { return nil }
            let popupView = WKWebView(frame: .zero, configuration: configuration)
            popupView.uiDelegate = self
            popupView.navigationDelegate = self
            let controller = PopupController(webView: popupView)
            popup = controller
            presenter.present(UINavigationController(rootViewController: controller), animated: true)
            return popupView
        }

        func webViewDidClose(_ webView: WKWebView) {
            if webView === popup?.webView {
                popup?.dismiss(animated: true)
                popup = nil
            }
        }

        /// If the page crashes (e.g. after a long time in the background), reload it.
        func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
            webView.reload()
        }

        // MARK: Website pop-up messages (alert / confirm / prompt)

        func webView(_ webView: WKWebView,
                     runJavaScriptAlertPanelWithMessage message: String,
                     initiatedByFrame frame: WKFrameInfo,
                     completionHandler: @escaping () -> Void) {
            let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler() })
            present(alert, from: webView, orElse: completionHandler)
        }

        func webView(_ webView: WKWebView,
                     runJavaScriptConfirmPanelWithMessage message: String,
                     initiatedByFrame frame: WKFrameInfo,
                     completionHandler: @escaping (Bool) -> Void) {
            let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "Cancel", style: .cancel) { _ in completionHandler(false) })
            alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler(true) })
            present(alert, from: webView, orElse: { completionHandler(false) })
        }

        func webView(_ webView: WKWebView,
                     runJavaScriptTextInputPanelWithPrompt prompt: String,
                     defaultText: String?,
                     initiatedByFrame frame: WKFrameInfo,
                     completionHandler: @escaping (String?) -> Void) {
            let alert = UIAlertController(title: nil, message: prompt, preferredStyle: .alert)
            alert.addTextField { $0.text = defaultText }
            alert.addAction(UIAlertAction(title: "Cancel", style: .cancel) { _ in completionHandler(nil) })
            alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in
                completionHandler(alert.textFields?.first?.text)
            })
            present(alert, from: webView, orElse: { completionHandler(nil) })
        }

        // MARK: Helpers

        private func present(_ alert: UIAlertController, from webView: WKWebView, orElse fallback: @escaping () -> Void) {
            guard let presenter = topViewController(from: webView) else {
                fallback()
                return
            }
            presenter.present(alert, animated: true)
        }

        private func topViewController(from view: UIView) -> UIViewController? {
            let root = view.window?.rootViewController ?? mainWebView?.window?.rootViewController
            var top = root
            while let next = top?.presentedViewController { top = next }
            return top
        }
    }
}

/// A simple sheet that holds a pop-up window, with a Done button to close it.
final class PopupController: UIViewController {
    let webView: WKWebView

    init(webView: WKWebView) {
        self.webView = webView
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func loadView() { view = webView }

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            barButtonSystemItem: .done, target: self, action: #selector(close))
    }

    @objc private func close() { dismiss(animated: true) }
}

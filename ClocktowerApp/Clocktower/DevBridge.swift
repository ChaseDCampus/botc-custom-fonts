#if targetEnvironment(simulator)
import Foundation
import WebKit

/// Simulator-only test hook: lets a script on the Mac run JavaScript in the game page
/// (via a tiny server on 127.0.0.1:4799) so the layout can be checked without a phone.
/// Not compiled into builds for a real iPhone.
@MainActor
enum DevBridge {
    private static var started = false

    static func start(_ webView: WKWebView) {
        guard !started else { return }
        started = true
        if #available(iOS 16.4, *) { webView.isInspectable = true }
        Task { @MainActor [weak webView] in
            while let webView {
                if let js = await fetch("cmd"), !js.isEmpty {
                    let result: String = await withCheckedContinuation { c in
                        webView.callAsyncJavaScript(js, arguments: [:], in: nil, in: .page) { r in
                            switch r {
                            case .success(let v): c.resume(returning: "\(v ?? "null")")
                            case .failure(let e): c.resume(returning: "ERROR: \(e)")
                            }
                        }
                    }
                    await post(result)
                }
                try? await Task.sleep(nanoseconds: 500_000_000)
            }
        }
    }

    private static func fetch(_ path: String) async -> String? {
        guard let url = URL(string: "http://127.0.0.1:4799/\(path)"),
              let (data, _) = try? await URLSession.shared.data(from: url) else { return nil }
        return String(data: data, encoding: .utf8)
    }

    private static func post(_ body: String) async {
        var req = URLRequest(url: URL(string: "http://127.0.0.1:4799/result")!)
        req.httpMethod = "POST"
        req.httpBody = body.data(using: .utf8)
        _ = try? await URLSession.shared.data(for: req)
    }
}
#endif

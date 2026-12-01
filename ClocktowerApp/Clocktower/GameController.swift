import SwiftUI
import WebKit

/// Connects the app's bottom bar to the game page.
///
/// The page runs PhoneLayout.js, which pins the seating circle to the top and docks the
/// game's own panels (Text chat, Voice rooms, Characters, Night order, Bluffs) below it.
/// The script reports which panel is open; the bar asks it to open or close panels.
@MainActor
final class GameController: NSObject, ObservableObject, WKScriptMessageHandler {
    @Published var micState: WKMediaCaptureState = .none
    @Published var toast: String?

    /// The panel that's open below the circle ("text", "voice", "character", "firstnight", "othernight", "bluffs").
    @Published var openPanel: String?
    /// Unread chat messages, from the game's own counter.
    @Published var unread = 0
    /// Panels the game currently offers (e.g. Bluffs only appears for the Storyteller or Demon).
    @Published var available: Set<String> = []
    /// True while you're at a table (not on the login or lobby pages).
    @Published var inGame = false

    weak var webView: WKWebView? {
        didSet { observeMicrophone() }
    }

    private var micObservation: NSKeyValueObservation?
    private var toastTask: Task<Void, Never>?

    // MARK: Page script

    /// Adds the layout script to every page load and listens for its reports.
    static func install(in config: WKWebViewConfiguration, controller: GameController) {
        if let url = Bundle.main.url(forResource: "PhoneLayout", withExtension: "js"),
           let source = try? String(contentsOf: url, encoding: .utf8) {
            config.userContentController.addUserScript(
                WKUserScript(source: source, injectionTime: .atDocumentEnd, forMainFrameOnly: true))
        }
        config.userContentController.add(WeakMessageHandler(controller), name: "ctState")
    }

    nonisolated func userContentController(_ userContentController: WKUserContentController,
                                           didReceive message: WKScriptMessage) {
        guard let text = message.body as? String,
              let data = text.data(using: .utf8),
              let state = try? JSONDecoder().decode(PageState.self, from: data) else { return }
        Task { @MainActor in
            if self.openPanel != state.open { withAnimation(.easeOut(duration: 0.15)) { self.openPanel = state.open } }
            self.unread = state.unread
            self.available = Set(state.available)
            self.inGame = state.inGame && !state.available.isEmpty
        }
    }

    private struct PageState: Decodable {
        let open: String?
        let unread: Int
        let available: [String]
        let inGame: Bool
    }

    /// Opens a panel below the circle, or closes it if it's already open.
    /// `name` is "text", "voice", "character", "night", "night-swap", "bluffs" or "settings".
    func toggle(_ name: String) {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        Task {
            let result = await run("return window.__ct ? await window.__ct.show(name) : 'missing';", arguments: ["name": name])
            if result == "missing" { show("The game is still loading. Try again in a moment.") }
        }
    }

    // MARK: Voice

    private func observeMicrophone() {
        micObservation = webView?.observe(\.microphoneCaptureState, options: [.initial, .new]) { [weak self] webView, _ in
            let state = webView.microphoneCaptureState
            Task { @MainActor in self?.micState = state }
        }
    }

    /// Mutes or unmutes your microphone directly, without opening the game's voice box.
    func toggleMute() {
        guard let webView else { return }
        let muting = webView.microphoneCaptureState == .active
        webView.setMicrophoneCaptureState(muting ? .muted : .active) {}
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        show(muting ? "Microphone muted" : "Microphone on")
    }

    // MARK: Helpers

    func show(_ message: String) {
        toastTask?.cancel()
        withAnimation { toast = message }
        toastTask = Task {
            try? await Task.sleep(nanoseconds: 2_500_000_000)
            guard !Task.isCancelled else { return }
            withAnimation { toast = nil }
        }
    }

    @discardableResult
    private func run(_ body: String, arguments: [String: Any] = [:]) async -> String {
        guard let webView else { return "noview" }
        return await withCheckedContinuation { continuation in
            webView.callAsyncJavaScript(body, arguments: arguments, in: nil, in: .page) { result in
                switch result {
                case .success(let value): continuation.resume(returning: (value as? String) ?? "")
                case .failure(let error): continuation.resume(returning: "error: \(error.localizedDescription)")
                }
            }
        }
    }
}

/// WKUserContentController keeps a strong reference to its handlers; this avoids a retain cycle.
private final class WeakMessageHandler: NSObject, WKScriptMessageHandler {
    weak var target: WKScriptMessageHandler?
    init(_ target: WKScriptMessageHandler) { self.target = target }
    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        target?.userContentController(controller, didReceive: message)
    }
}

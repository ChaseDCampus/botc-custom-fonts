import SwiftUI
import WebKit

/// Lets the app's own buttons (Chat, Mute) talk to the game page.
@MainActor
final class GameController: ObservableObject {
    @Published var micState: WKMediaCaptureState = .none
    @Published var toast: String?

    weak var webView: WKWebView? {
        didSet { observeMicrophone() }
    }

    private var micObservation: NSKeyValueObservation?
    private var toastTask: Task<Void, Never>?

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
        show(muting ? "Microphone muted" : "Microphone on")
    }

    // MARK: Chat

    /// Taps the game's own chat bubble so the chat opens.
    func openChat() async -> Bool {
        let result = await run(Self.sharedJS + Self.openChatJS)
        switch result {
        case "ok": return true
        case "nobutton":
            show("Couldn't find the chat bubble. Open it yourself once, then try again.")
        default:
            show("Couldn't find where to type. Try opening the chat yourself.")
        }
        return false
    }

    /// Puts your message into the game's chat box and sends it.
    func send(_ text: String) async -> Bool {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return true }
        let result = await run(Self.sharedJS + Self.openChatJS + Self.sendJS, arguments: ["message": trimmed])
        if result == "sent" { return true }
        show("Message may not have sent. Check the game's chat.")
        return false
    }

    /// Copies a description of the chat area so it can be pasted to Claude to tune the buttons.
    func copyChatReport() async {
        let report = await run(Self.sharedJS + Self.reportJS)
        UIPasteboard.general.string = "Clocktower app chat report\n" + report
        show("Copied! Paste it into your chat with Claude.")
    }

    // MARK: Helpers

    func show(_ message: String) {
        toastTask?.cancel()
        withAnimation { toast = message }
        toastTask = Task {
            try? await Task.sleep(nanoseconds: 3_000_000_000)
            guard !Task.isCancelled else { return }
            withAnimation { toast = nil }
        }
    }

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

    // MARK: Page scripts
    //
    // These look for the chat by its labels (words like "chat" or "message"),
    // because the app can't know the exact layout of the website in advance.

    private static let sharedJS = """
    const chatWords = /chat|message|comment|bubble|whisper|conversation/i;
    const isVisible = el => {
      const r = el.getBoundingClientRect();
      const s = getComputedStyle(el);
      return r.width > 0 && r.height > 0 && s.visibility !== 'hidden' && s.display !== 'none' && s.opacity !== '0';
    };
    const describe = el => {
      const cls = typeof el.className === 'string' ? el.className : (el.className && el.className.baseVal) || '';
      const icons = Array.from(el.querySelectorAll ? el.querySelectorAll('use,i,svg,img,span') : []).slice(0, 6)
        .map(x => [x.getAttribute('href'), x.getAttribute('xlink:href'), x.getAttribute('class'), x.getAttribute('data-icon'), x.getAttribute('alt')].join(' '));
      return [el.id, cls, el.getAttribute('aria-label'), el.getAttribute('title'), el.getAttribute('data-icon'),
              el.getAttribute('data-testid'), el.getAttribute('name')].concat(icons).join(' ');
    };
    const findInput = () => {
      const fields = Array.from(document.querySelectorAll(
        'textarea, input:not([type]), input[type=text], input[type=search], [contenteditable=true], [contenteditable=""]'
      )).filter(isVisible);
      const scored = fields.map(el => {
        let score = 0;
        let p = el;
        for (let i = 0; i < 6 && p; i++, p = p.parentElement) if (chatWords.test(describe(p))) score += 2;
        const hint = (el.getAttribute('placeholder') || '') + ' ' + (el.getAttribute('aria-label') || '');
        if (chatWords.test(hint)) score += 3;
        if (/say|type|send|write/i.test(hint)) score += 1;
        return { el, score };
      }).sort((a, b) => b.score - a.score);
      return scored.length ? scored[0].el : null;
    };
    const tap = el => {
      const target = el.closest('button, [role=button], a') || el;
      const opts = { bubbles: true, cancelable: true, view: window };
      target.dispatchEvent(new PointerEvent('pointerdown', opts));
      target.dispatchEvent(new MouseEvent('mousedown', opts));
      target.dispatchEvent(new PointerEvent('pointerup', opts));
      target.dispatchEvent(new MouseEvent('mouseup', opts));
      target.dispatchEvent(new MouseEvent('click', opts));
    };
    const findChatBubble = () => {
      const clickables = Array.from(document.querySelectorAll('button, [role=button], a, [onclick], svg, i'))
        .filter(isVisible)
        .filter(el => chatWords.test(describe(el)))
        .map(el => ({ el, y: el.getBoundingClientRect().top }))
        .sort((a, b) => b.y - a.y); // the chat bubble is at the bottom of the screen
      return clickables.length ? clickables[0].el : null;
    };
    const wait = ms => new Promise(r => setTimeout(r, ms));
    """

    private static let openChatJS = """
    let input = findInput();
    if (!input) {
      const bubble = findChatBubble();
      if (!bubble) return 'nobutton';
      tap(bubble);
      for (let i = 0; i < 10 && !input; i++) { await wait(100); input = findInput(); }
    }
    if (!input) return 'noinput';
    if (typeof message === 'undefined') { input.scrollIntoView({ block: 'nearest' }); return 'ok'; }
    """

    private static let sendJS = """
    if (input.isContentEditable) {
      input.focus();
      input.textContent = message;
    } else {
      const proto = input.tagName === 'TEXTAREA' ? HTMLTextAreaElement.prototype : HTMLInputElement.prototype;
      Object.getOwnPropertyDescriptor(proto, 'value').set.call(input, message);
      input.focus();
    }
    input.dispatchEvent(new Event('input', { bubbles: true }));
    input.dispatchEvent(new Event('change', { bubbles: true }));

    const currentText = () => input.isContentEditable ? input.textContent : input.value;
    const pressEnter = () => {
      for (const type of ['keydown', 'keypress', 'keyup']) {
        const e = new KeyboardEvent(type, { key: 'Enter', code: 'Enter', bubbles: true, cancelable: true });
        Object.defineProperty(e, 'keyCode', { get: () => 13 });
        Object.defineProperty(e, 'which', { get: () => 13 });
        input.dispatchEvent(e);
      }
    };
    pressEnter();
    await wait(250);
    if (currentText().trim() === '') return 'sent';

    if (input.form) {
      if (input.form.requestSubmit) input.form.requestSubmit(); else input.form.submit();
      await wait(250);
      if (currentText().trim() === '') return 'sent';
    }

    let box = input.parentElement;
    for (let i = 0; i < 4 && box; i++, box = box.parentElement) {
      const button = Array.from(box.querySelectorAll('button, [role=button], [type=submit]'))
        .filter(isVisible)
        .find(b => b.type === 'submit' || /send|submit|plane|arrow/i.test(describe(b) + ' ' + b.textContent));
      if (button) {
        tap(button);
        await wait(250);
        if (currentText().trim() === '') return 'sent';
        break;
      }
    }
    return 'unsure';
    """

    private static let reportJS = """
    const short = el => {
      const r = el.getBoundingClientRect();
      return `<${el.tagName.toLowerCase()}> [${describe(el).replace(/\\s+/g, ' ').trim().slice(0, 160)}] ` +
             `placeholder="${el.getAttribute('placeholder') || ''}" at y=${Math.round(r.top)} of ${window.innerHeight}`;
    };
    const lines = [];
    lines.push('page: ' + location.pathname);
    lines.push('-- chat-like things --');
    Array.from(document.querySelectorAll('*')).filter(isVisible).filter(el => chatWords.test(describe(el)))
      .slice(0, 25).forEach(el => lines.push(short(el)));
    lines.push('-- typing boxes --');
    Array.from(document.querySelectorAll('textarea, input, [contenteditable]')).slice(0, 15)
      .forEach(el => lines.push((isVisible(el) ? '' : '(hidden) ') + short(el)));
    lines.push('-- buttons near the bottom --');
    Array.from(document.querySelectorAll('button, [role=button]')).filter(isVisible)
      .filter(el => el.getBoundingClientRect().top > window.innerHeight * 0.7)
      .slice(0, 15).forEach(el => lines.push(short(el)));
    return lines.join('\\n').slice(0, 6000);
    """
}

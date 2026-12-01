import SwiftUI
import WebKit

/// The website the app opens.
let gameAddress = URL(string: "https://botc.app")!

@main
struct ClocktowerApp: App {
    var body: some Scene {
        WindowGroup {
            GameScreen()
        }
    }
}

struct GameScreen: View {
    @StateObject private var controller = GameController()
    @State private var typing = false

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VStack(spacing: 0) {
                // The game shrinks to sit above the typing bar and keyboard,
                // so you can keep watching while you type.
                GameWebView(url: gameAddress, controller: controller)
                    .ignoresSafeArea(.container, edges: typing ? [] : .bottom)

                if typing {
                    QuickChatBar(controller: controller, isShowing: $typing)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }

            if !typing {
                FloatingButtons(controller: controller, typing: $typing)
            }

            if let toast = controller.toast {
                VStack {
                    Text(toast)
                        .font(.subheadline.weight(.semibold))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(.ultraThinMaterial, in: Capsule())
                        .padding(.top, 12)
                        .padding(.horizontal, 24)
                    Spacer()
                }
                .transition(.move(edge: .top).combined(with: .opacity))
                .allowsHitTesting(false)
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            // Keep the screen awake while waiting through the night phase.
            UIApplication.shared.isIdleTimerDisabled = true
        }
    }
}

/// Big, easy-to-hit Chat and Mute buttons on the right edge of the screen.
/// Drag them up or down if they cover something.
struct FloatingButtons: View {
    @ObservedObject var controller: GameController
    @Binding var typing: Bool
    @AppStorage("buttonsHeight") private var savedPosition: Double = 0.55
    @GestureState private var dragOffset: CGFloat = 0

    var body: some View {
        GeometryReader { geo in
            VStack(spacing: 12) {
                RoundButton(symbol: "bubble.left.and.bubble.right.fill", tint: .white, label: "Chat")
                    .onTapGesture {
                        Task {
                            _ = await controller.openChat()
                            withAnimation(.easeOut(duration: 0.2)) { typing = true }
                        }
                    }
                    .onLongPressGesture(minimumDuration: 1.5) {
                        Task { await controller.copyChatReport() }
                    }

                if controller.micState != .none {
                    let muted = controller.micState == .muted
                    RoundButton(symbol: muted ? "mic.slash.fill" : "mic.fill",
                                tint: muted ? .red : .green,
                                label: muted ? "Unmute microphone" : "Mute microphone")
                        .onTapGesture { controller.toggleMute() }
                }
            }
            .padding(6)
            .background(.ultraThinMaterial.opacity(0.6), in: Capsule())
            .position(x: geo.size.width - 38,
                      y: clampedY(in: geo.size.height))
            .gesture(
                DragGesture(minimumDistance: 8)
                    .updating($dragOffset) { value, state, _ in state = value.translation.height }
                    .onEnded { value in
                        let newY = savedPosition * geo.size.height + value.translation.height
                        savedPosition = min(max(newY / geo.size.height, 0.15), 0.85)
                    }
            )
        }
    }

    private func clampedY(in height: CGFloat) -> CGFloat {
        let y = savedPosition * height + dragOffset
        return min(max(y, height * 0.15), height * 0.85)
    }
}

struct RoundButton: View {
    let symbol: String
    let tint: Color
    let label: String

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: 22, weight: .semibold))
            .foregroundStyle(tint)
            .frame(width: 52, height: 52)
            .background(Color.black.opacity(0.55), in: Circle())
            .contentShape(Circle())
            .accessibilityLabel(label)
            .accessibilityAddTraits(.isButton)
    }
}

/// The app's own typing bar. Messages you send here go into the game's chat.
struct QuickChatBar: View {
    @ObservedObject var controller: GameController
    @Binding var isShowing: Bool
    @State private var text = ""
    @State private var sending = false
    @FocusState private var focused: Bool

    var body: some View {
        HStack(spacing: 10) {
            Button {
                close()
            } label: {
                Image(systemName: "chevron.down")
                    .font(.system(size: 18, weight: .semibold))
                    .frame(width: 40, height: 40)
            }
            .accessibilityLabel("Close typing bar")

            TextField("Message the town…", text: $text)
                .focused($focused)
                .submitLabel(.send)
                .onSubmit(send)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(Color.white.opacity(0.12), in: Capsule())

            Button(action: send) {
                Image(systemName: sending ? "hourglass" : "arrow.up.circle.fill")
                    .font(.system(size: 32))
            }
            .disabled(text.trimmingCharacters(in: .whitespaces).isEmpty || sending)
            .accessibilityLabel("Send")
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(Color.black)
        .onAppear { focused = true }
    }

    private func send() {
        let message = text
        guard !message.trimmingCharacters(in: .whitespaces).isEmpty, !sending else { return }
        sending = true
        Task {
            if await controller.send(message) { text = "" }
            sending = false
            focused = true // keep the keyboard up for the next message
        }
    }

    private func close() {
        focused = false
        withAnimation(.easeOut(duration: 0.2)) { isShowing = false }
    }
}

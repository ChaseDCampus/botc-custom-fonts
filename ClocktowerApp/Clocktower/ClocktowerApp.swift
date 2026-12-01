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
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @State private var keyboardUp = false

    /// Upright phone: circle on top, panels below, bar at the bottom.
    private var portrait: Bool { verticalSizeClass != .compact }
    private var showBar: Bool { portrait && controller.inGame && !keyboardUp }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VStack(spacing: 0) {
                GameWebView(url: gameAddress, controller: controller)
                    .ignoresSafeArea(.container, edges: showBar ? [] : .bottom)

                if showBar {
                    BottomBar(controller: controller)
                        .transition(.move(edge: .bottom))
                }
            }

            // Sideways there's no room for the bar: keep just a floating Mute button.
            if !portrait && controller.micState != .none {
                FloatingMute(controller: controller)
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
        .animation(.easeOut(duration: 0.2), value: showBar)
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in
            keyboardUp = true
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
            keyboardUp = false
        }
        .onAppear {
            // Keep the screen awake while waiting through the night phase.
            UIApplication.shared.isIdleTimerDisabled = true
        }
    }
}

/// The row of buttons along the bottom. Each one opens one of the game's panels in the
/// space under the circle; tap it again to close it.
struct BottomBar: View {
    @ObservedObject var controller: GameController

    var body: some View {
        HStack(spacing: 0) {
            BarButton(title: "Chat", symbol: "bubble.left.and.bubble.right.fill",
                      selected: controller.openPanel == "text", badge: controller.unread) {
                controller.toggle("text")
            }
            BarButton(title: "Voice", symbol: "person.wave.2.fill",
                      selected: controller.openPanel == "voice") {
                controller.toggle("voice")
            }
            if controller.available.contains("character") {
                BarButton(title: "Characters", symbol: "list.bullet.rectangle.portrait.fill",
                          selected: controller.openPanel == "character") {
                    controller.toggle("character")
                }
            }
            if controller.available.contains("firstnight") || controller.available.contains("othernight") {
                let first = controller.openPanel == "firstnight"
                let other = controller.openPanel == "othernight"
                BarButton(title: other ? "Other Nights" : first ? "First Night" : "Night",
                          symbol: "moon.stars.fill", selected: first || other) {
                    controller.toggle("night")
                }
                .simultaneousGesture(LongPressGesture(minimumDuration: 0.5).onEnded { _ in
                    controller.toggle("night-swap")
                })
            }
            // NPCs and Bluffs aren't here: they sit in strips right under the circle.
            if controller.micState != .none {
                let muted = controller.micState == .muted
                BarButton(title: muted ? "Muted" : "Mute",
                          symbol: muted ? "mic.slash.fill" : "mic.fill",
                          selected: false,
                          tint: muted ? .red : .green) {
                    controller.toggleMute()
                }
            }
            // The game's own top-right controls: sound, mic, user list and the cog menu.
            BarButton(title: "Settings", symbol: "gearshape.fill",
                      selected: controller.openPanel == "settings") {
                controller.toggle("settings")
            }
        }
        .padding(.horizontal, 4)
        .padding(.top, 6)
        .padding(.bottom, 2)
        .background(Color(red: 0.05, green: 0.03, blue: 0.08))
        .overlay(alignment: .top) {
            Rectangle().fill(Color(red: 0.68, green: 0.5, blue: 0.88).opacity(0.35)).frame(height: 1)
        }
    }
}

struct BarButton: View {
    let title: String
    let symbol: String
    let selected: Bool
    var badge: Int = 0
    var tint: Color? = nil
    let action: () -> Void

    private let gold = Color(red: 1, green: 0.68, blue: 0)

    var body: some View {
        Button(action: action) {
            VStack(spacing: 3) {
                Image(systemName: symbol)
                    .font(.system(size: 21, weight: .semibold))
                    .frame(height: 26)
                    .overlay(alignment: .topTrailing) {
                        if badge > 0 {
                            Text(badge > 99 ? "99+" : "\(badge)")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 5)
                                .frame(minWidth: 18, minHeight: 18)
                                .background(Color.red, in: Capsule())
                                .offset(x: 12, y: -6)
                        }
                    }
                Text(title)
                    .font(.system(size: 10, weight: .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .foregroundStyle(tint ?? (selected ? gold : Color.white.opacity(0.75)))
            .frame(maxWidth: .infinity, minHeight: 48)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// Sideways only: a small round Mute button on the right edge.
struct FloatingMute: View {
    @ObservedObject var controller: GameController

    var body: some View {
        let muted = controller.micState == .muted
        VStack {
            Spacer()
            HStack {
                Spacer()
                Image(systemName: muted ? "mic.slash.fill" : "mic.fill")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(muted ? .red : .green)
                    .frame(width: 52, height: 52)
                    .background(Color.black.opacity(0.6), in: Circle())
                    .contentShape(Circle())
                    .onTapGesture { controller.toggleMute() }
                    .accessibilityLabel(muted ? "Unmute microphone" : "Mute microphone")
                    .accessibilityAddTraits(.isButton)
                    .padding(.trailing, 12)
                    .padding(.bottom, 24)
            }
        }
    }
}

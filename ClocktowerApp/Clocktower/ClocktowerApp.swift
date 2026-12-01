import SwiftUI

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
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            GameWebView(url: gameAddress)
                .ignoresSafeArea(.container, edges: .bottom)
        }
        .preferredColorScheme(.dark)
        .statusBarHidden(false)
        .onAppear {
            // Keep the screen awake while waiting through the night phase.
            UIApplication.shared.isIdleTimerDisabled = true
        }
    }
}

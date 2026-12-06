import SwiftUI

struct ContentView: View {
    @StateObject private var engine = GameEngine()

    var body: some View {
        ZStack {
            GameSceneView(engine: engine)
                .ignoresSafeArea()

            // Touch layer under HUD buttons but over scene
            TouchControls(engine: engine)
                .ignoresSafeArea()

            HUDView(engine: engine)
                .ignoresSafeArea()

            if engine.dead {
                Color.black.opacity(0.65).ignoresSafeArea()
                VStack(spacing: 16) {
                    Text("Slain")
                        .font(.system(size: 36, weight: .bold, design: .serif))
                        .foregroundStyle(.white)
                    Button("Restart") {
                        restart()
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.orange)
                }
            }
        }
        .statusBarHidden(true)
        .persistentSystemOverlays(.hidden)
        .sheet(isPresented: $engine.showCraft) {
            CraftSheet(engine: engine)
        }
        .sheet(isPresented: $engine.showPause) {
            PauseSheet(engine: engine) {
                restart()
            }
        }
    }

    private func restart() {
        engine.restart()
    }
}

#Preview {
    ContentView()
}

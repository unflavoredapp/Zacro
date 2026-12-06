import SwiftUI
import SceneKit

struct ContentView: View {
    @StateObject private var state = GameState()
    @State private var showTitle = true
    @State private var moveVector = SIMD2<Float>(0, 0)
    @State private var lookDelta = SIMD2<Float>(0, 0)

    var body: some View {
        ZStack {
            GameSceneView(
                state: state,
                moveVector: $moveVector,
                lookDelta: $lookDelta
            )
            .ignoresSafeArea()

            if !showTitle && !state.showInventory && !state.showCrafting {
                TouchControlsView(
                    onMove: { moveVector = $0 },
                    onLook: { lookDelta += $0 }
                )
                .ignoresSafeArea()
            }

            if !showTitle {
                HUDView(
                    state: state,
                    onBreak: { state.breakBlock() },
                    onPlace: { state.placeBlock() },
                    onInventory: {
                        state.showCrafting = false
                        state.showInventory.toggle()
                    },
                    onCraft: {
                        state.showInventory = false
                        state.showCrafting.toggle()
                    }
                )
                .ignoresSafeArea()
            }

            if state.showInventory {
                InventoryView(state: state)
            }

            if state.showCrafting {
                CraftingView(state: state)
            }

            if showTitle {
                TitleSplash(onPlay: { showTitle = false })
            }
        }
        .statusBarHidden(true)
        .persistentSystemOverlays(.hidden)
    }
}

private struct TitleSplash: View {
    var onPlay: () -> Void

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.05, green: 0.08, blue: 0.14),
                    Color(red: 0.12, green: 0.28, blue: 0.42),
                    Color(red: 0.35, green: 0.45, blue: 0.28)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            // Soft block pattern backdrop
            GeometryReader { geo in
                Canvas { context, size in
                    let step: CGFloat = 28
                    for y in stride(from: 0, to: size.height, by: step) {
                        for x in stride(from: 0, to: size.width, by: step) {
                            let shade = ((Int(x / step) + Int(y / step)) % 2 == 0) ? 0.08 : 0.04
                            context.fill(
                                Path(CGRect(x: x, y: y, width: step - 1, height: step - 1)),
                                with: .color(.white.opacity(shade))
                            )
                        }
                    }
                }
            }
            .ignoresSafeArea()

            VStack(spacing: 18) {
                Text("MYTHRA")
                    .font(.system(size: 64, weight: .black, design: .serif))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [
                                Color(red: 0.95, green: 0.85, blue: 0.45),
                                Color(red: 0.85, green: 0.55, blue: 0.20)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .shadow(color: .black.opacity(0.5), radius: 8, y: 4)

                Text("Mine. Craft. Survive the voxel frontier.")
                    .font(.system(size: 16, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.85))

                Button(action: onPlay) {
                    Text("Play")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 48)
                        .padding(.vertical, 14)
                        .background(Color(red: 0.20, green: 0.55, blue: 0.95))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .padding(.top, 12)

                Text("Left stick move · Right pad look · Break / Place / Bag / Craft")
                    .font(.system(size: 12))
                    .foregroundStyle(.white.opacity(0.55))
                    .padding(.top, 8)
            }
        }
    }
}

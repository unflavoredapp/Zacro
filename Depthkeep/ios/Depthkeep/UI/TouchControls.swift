import SwiftUI

/// On-screen D-pad + action buttons for dig / place / jump / attack.
struct TouchControls: View {
    @ObservedObject var engine: GameEngine

    var body: some View {
        VStack {
            Spacer()
                .allowsHitTesting(false)
            HStack {
                VirtualPad(engine: engine)
                    .frame(width: 140, height: 140)
                    .padding(.leading, 12)

                Spacer()
                    .allowsHitTesting(false)

                VStack(spacing: 12) {
                    HStack(spacing: 12) {
                        ActionButton(title: "ATK", color: .red) { down in
                            engine.attackHeld = down
                        }
                        ActionButton(title: "USE", color: .blue) { down in
                            engine.placeHeld = down
                        }
                    }
                    HStack(spacing: 12) {
                        ActionButton(title: "DIG", color: .orange) { down in
                            engine.digHeld = down
                        }
                        ActionButton(title: "JMP", color: .green) { down in
                            engine.moveInput.jump = down
                        }
                    }
                }
                .padding(.trailing, 16)
            }
            .padding(.bottom, 72)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct ActionButton: View {
    let title: String
    let color: Color
    let onChange: (Bool) -> Void

    var body: some View {
        Text(title)
            .font(.system(size: 13, weight: .bold, design: .rounded))
            .foregroundStyle(.white)
            .frame(width: 64, height: 64)
            .background(color.opacity(0.55))
            .clipShape(Circle())
            .overlay(Circle().strokeBorder(.white.opacity(0.35), lineWidth: 1))
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in onChange(true) }
                    .onEnded { _ in onChange(false) }
            )
    }
}

struct VirtualPad: View {
    @ObservedObject var engine: GameEngine
    @State private var offset: CGSize = .zero

    var body: some View {
        ZStack {
            Circle()
                .fill(.black.opacity(0.35))
            Circle()
                .strokeBorder(.white.opacity(0.35), lineWidth: 1)
            Circle()
                .fill(.white.opacity(0.55))
                .frame(width: 48, height: 48)
                .offset(offset)
        }
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { value in
                    let r: CGFloat = 42
                    var x = value.translation.width
                    var y = value.translation.height
                    let len = sqrt(x * x + y * y)
                    if len > r {
                        x = x / len * r
                        y = y / len * r
                    }
                    offset = CGSize(width: x, height: y)
                    // Web: move.z += -joy.dy (stick up → forward), move.x += joy.dx
                    let nx = Float(x / r)
                    let ny = Float(y / r)
                    engine.moveInput.forward = ny < -0.3
                    engine.moveInput.back = ny > 0.3
                    engine.moveInput.left = nx < -0.3
                    engine.moveInput.right = nx > 0.3
                    engine.moveInput.sprint = len > r * 0.85
                }
                .onEnded { _ in
                    offset = .zero
                    engine.moveInput.forward = false
                    engine.moveInput.back = false
                    engine.moveInput.left = false
                    engine.moveInput.right = false
                    engine.moveInput.sprint = false
                }
        )
    }
}

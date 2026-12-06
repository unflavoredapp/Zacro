import SwiftUI

struct TouchControlsView: View {
    var onMove: (SIMD2<Float>) -> Void
    var onLook: (SIMD2<Float>) -> Void

    var body: some View {
        HStack {
            VirtualJoystick(tint: .white.opacity(0.35)) { value in
                onMove(value)
            }
            .frame(width: 130, height: 130)
            .padding(.leading, 24)
            .padding(.bottom, 90)

            Spacer()

            // Look pad (right side drag area)
            LookPad { delta in
                onLook(delta)
            }
            .frame(width: 180, height: 180)
            .padding(.trailing, 20)
            .padding(.bottom, 70)
        }
        .allowsHitTesting(true)
    }
}

private struct VirtualJoystick: View {
    var tint: Color
    var onChange: (SIMD2<Float>) -> Void
    @State private var knob = CGSize.zero

    var body: some View {
        GeometryReader { geo in
            let radius = min(geo.size.width, geo.size.height) / 2
            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.35), lineWidth: 2)
                    .background(Circle().fill(Color.black.opacity(0.25)))
                Circle()
                    .fill(tint)
                    .frame(width: 48, height: 48)
                    .offset(knob)
            }
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        let dx = value.translation.width
                        let dy = value.translation.height
                        let len = sqrt(dx * dx + dy * dy)
                        let maxR = radius - 24
                        let scale = len > maxR ? maxR / len : 1
                        knob = CGSize(width: dx * scale, height: dy * scale)
                        onChange(SIMD2(Float(knob.width / maxR), Float(-knob.height / maxR)))
                    }
                    .onEnded { _ in
                        knob = .zero
                        onChange(.zero)
                    }
            )
        }
    }
}

private struct LookPad: View {
    var onChange: (SIMD2<Float>) -> Void
    @State private var last: CGPoint?

    var body: some View {
        RoundedRectangle(cornerRadius: 16)
            .fill(Color.white.opacity(0.06))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color.white.opacity(0.15), lineWidth: 1)
            )
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        if let last {
                            let dx = Float(value.location.x - last.x) * 0.008
                            let dy = Float(value.location.y - last.y) * 0.008
                            onChange(SIMD2(-dx, dy))
                        }
                        last = value.location
                    }
                    .onEnded { _ in
                        last = nil
                    }
            )
    }
}

import SwiftUI

struct HUDView: View {
    @ObservedObject var state: GameState
    var onBreak: () -> Void
    var onPlace: () -> Void
    var onInventory: () -> Void
    var onCraft: () -> Void

    var body: some View {
        ZStack {
            // Crosshair
            Circle()
                .stroke(Color.white.opacity(0.9), lineWidth: 1.5)
                .frame(width: 10, height: 10)
                .overlay(
                    Circle()
                        .fill(Color.red.opacity(0.85))
                        .frame(width: 4, height: 4)
                        .offset(y: 8)
                )

            VStack {
                HStack(alignment: .top) {
                    Text("\(state.fps)")
                        .font(.system(size: 13, weight: .semibold, design: .monospaced))
                        .foregroundStyle(.white.opacity(0.85))
                        .padding(.leading, 10)
                        .padding(.top, 6)

                    Spacer()

                    VStack(spacing: 4) {
                        StatusBar(
                            icon: "+",
                            value: state.health,
                            tint: Color(red: 0.25, green: 0.55, blue: 0.95)
                        )
                        StatusBar(
                            icon: "bolt.fill",
                            value: state.energy,
                            tint: Color(red: 0.95, green: 0.78, blue: 0.15),
                            systemImage: true
                        )
                        Text(state.lanternOn ? "Lantern: on" : "Lantern: off")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.black.opacity(0.55))
                    }
                    .padding(.top, 4)

                    Spacer()

                    VStack(alignment: .trailing, spacing: 2) {
                        Text("Distance")
                            .font(.system(size: 12, weight: .semibold))
                        Text("\(state.distanceMin)-\(state.distanceMax) Max")
                            .font(.system(size: 12, weight: .medium, design: .monospaced))
                        if !state.lookTargetName.isEmpty {
                            Text(state.lookTargetName)
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(Color(red: 0.55, green: 0.85, blue: 1.0))
                        }
                    }
                    .foregroundStyle(.white)
                    .padding(.trailing, 12)
                    .padding(.top, 6)
                }

                Spacer()

                if !state.toast.isEmpty {
                    Text(state.toast)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color.black.opacity(0.55))
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                        .onAppear {
                            DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
                                if state.toast != "" { state.toast = "" }
                            }
                        }
                }

                Text(state.selectedLabel)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Color(red: 0.45, green: 0.75, blue: 1.0))
                    .shadow(radius: 2)

                HotbarView(state: state)

                HStack(spacing: 14) {
                    ActionButton(title: "Break", color: .red.opacity(0.85), action: onBreak)
                    ActionButton(title: "Place", color: .green.opacity(0.85), action: onPlace)
                    ActionButton(title: "Bag", color: .blue.opacity(0.85), action: onInventory)
                    ActionButton(title: "Craft", color: .orange.opacity(0.9), action: onCraft)
                    Button {
                        state.lanternOn.toggle()
                    } label: {
                        Image(systemName: state.lanternOn ? "lightbulb.fill" : "lightbulb")
                            .foregroundStyle(.yellow)
                            .padding(10)
                            .background(Color.black.opacity(0.45))
                            .clipShape(Circle())
                    }
                }
                .padding(.bottom, 10)
            }
        }
        .allowsHitTesting(true)
    }
}

private struct StatusBar: View {
    let icon: String
    let value: Float
    let tint: Color
    var systemImage: Bool = false

    var body: some View {
        HStack(spacing: 6) {
            Group {
                if systemImage {
                    Image(systemName: icon)
                } else {
                    Text(icon)
                }
            }
            .font(.system(size: 12, weight: .bold))
            .foregroundStyle(tint)

            Text("\(Int(value))%")
                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                .foregroundStyle(.white)

            HStack(spacing: 2) {
                ForEach(0..<10, id: \.self) { i in
                    RoundedRectangle(cornerRadius: 1)
                        .fill(Float(i) < value / 10 ? tint : Color.white.opacity(0.15))
                        .frame(width: 8, height: 12)
                }
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Color.black.opacity(0.35))
        .clipShape(RoundedRectangle(cornerRadius: 4))
    }
}

private struct ActionButton: View {
    let title: String
    let color: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(.white)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(color)
                .clipShape(RoundedRectangle(cornerRadius: 8))
        }
    }
}

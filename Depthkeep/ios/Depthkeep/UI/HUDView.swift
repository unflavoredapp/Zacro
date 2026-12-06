import SwiftUI

struct HUDView: View {
    @ObservedObject var engine: GameEngine

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 6) {
                    Meter(
                        label: "HP \(Int(engine.player.health))",
                        value: engine.player.health / engine.player.maxHealth,
                        color: Color(red: 0.75, green: 0.2, blue: 0.22)
                    )
                    Meter(
                        label: engine.isNight ? "NIGHT · W\(engine.horde.wave)" : "DAYLIGHT",
                        value: dayMeter,
                        color: engine.isNight
                            ? Color(red: 0.35, green: 0.45, blue: 0.85)
                            : Color(red: 0.85, green: 0.7, blue: 0.25)
                    )
                }
                .frame(maxWidth: 170)
                .allowsHitTesting(false)

                Spacer().allowsHitTesting(false)

                HStack(spacing: 8) {
                    Button {
                        engine.showCraft = true
                    } label: {
                        Label("Craft", systemImage: "hammer.fill")
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(.black.opacity(0.45))
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                    .buttonStyle(.plain)
                    Button {
                        engine.showPause = true
                        engine.save()
                    } label: {
                        Image(systemName: "pause.fill")
                            .padding(10)
                            .background(.black.opacity(0.45))
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                    .buttonStyle(.plain)
                }
                .foregroundStyle(.white)
                .allowsHitTesting(true)
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .allowsHitTesting(true)

            if !engine.message.isEmpty {
                Text(engine.message)
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(.black.opacity(0.5))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .padding(.top, 10)
                    .allowsHitTesting(false)
            }

            Spacer().allowsHitTesting(false)

            // Crosshair (+)
            ZStack {
                Rectangle().fill(.white.opacity(0.9)).frame(width: 14, height: 2)
                Rectangle().fill(.white.opacity(0.9)).frame(width: 2, height: 14)
                if engine.player.digProgress > 0 {
                    Circle()
                        .trim(from: 0, to: CGFloat(engine.player.digProgress))
                        .stroke(Color.orange, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                        .frame(width: 26, height: 26)
                        .rotationEffect(.degrees(-90))
                }
            }
            .allowsHitTesting(false)

            Spacer().allowsHitTesting(false)

            HotbarView(engine: engine)
                .padding(.bottom, 12)
        }
    }

    private var dayMeter: Float {
        let s = sin((engine.dayTime - 0.25) * 2 * .pi)
        return max(0, min(1, (s + 1) * 0.5))
    }
}

struct Meter: View {
    let label: String
    let value: Float
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.system(size: 10, weight: .bold, design: .rounded))
                .foregroundStyle(.white.opacity(0.85))
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(.black.opacity(0.45))
                    Capsule()
                        .fill(color)
                        .frame(width: max(4, geo.size.width * CGFloat(max(0, min(1, value)))))
                }
            }
            .frame(height: 10)
        }
    }
}

struct HotbarView: View {
    @ObservedObject var engine: GameEngine

    var body: some View {
        let _ = engine.hotbarTick
        HStack(spacing: 5) {
            ForEach(0..<8, id: \.self) { i in
                let key = engine.player.hotbar[i]
                let selected = engine.player.hotbarIndex == i
                Button {
                    engine.selectHotbar(i)
                } label: {
                    VStack(spacing: 2) {
                        Text(label(for: key))
                            .font(.system(size: 11, weight: .semibold, design: .rounded))
                            .lineLimit(1)
                            .minimumScaleFactor(0.65)
                        Text(countText(key))
                            .font(.system(size: 10, weight: .medium, design: .monospaced))
                            .foregroundStyle(.white.opacity(0.75))
                    }
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 48)
                    .background(selected ? Color.orange.opacity(0.5) : Color.black.opacity(0.5))
                    .overlay(
                        RoundedRectangle(cornerRadius: 7)
                            .strokeBorder(selected ? Color.orange : Color.white.opacity(0.25), lineWidth: selected ? 2 : 1)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 7))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 8)
    }

    private func label(for key: String?) -> String {
        guard let key else { return " " }
        return ItemCatalog.hotbarLabel(key)
    }

    private func countText(_ key: String?) -> String {
        guard let key else { return " " }
        let n = engine.player.inventory[key, default: 0]
        return n > 0 ? "\(n)" : "0"
    }
}

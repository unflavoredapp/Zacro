import SwiftUI

struct HUDView: View {
    @ObservedObject var engine: GameEngine

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 6) {
                    Meter(label: "HP", value: engine.player.health / engine.player.maxHealth, color: Color(red: 0.75, green: 0.2, blue: 0.22))
                    Meter(label: "DAY", value: dayMeter, color: Color(red: 0.85, green: 0.7, blue: 0.25))
                    Text(engine.isNight ? "NIGHT · Wave \(engine.horde.wave)" : "DAY")
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.85))
                }
                .frame(maxWidth: 160)

                Spacer()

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
                    Button {
                        engine.showPause = true
                        engine.save()
                    } label: {
                        Image(systemName: "pause.fill")
                            .padding(10)
                            .background(.black.opacity(0.45))
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                }
                .foregroundStyle(.white)
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)

            if !engine.message.isEmpty {
                Text(engine.message)
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(.black.opacity(0.5))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .padding(.top, 10)
            }

            Spacer()

            // Crosshair
            Circle()
                .strokeBorder(.white.opacity(0.85), lineWidth: 1.5)
                .frame(width: 10, height: 10)
                .overlay {
                    if engine.player.digProgress > 0 {
                        Circle()
                            .trim(from: 0, to: CGFloat(engine.player.digProgress))
                            .stroke(Color.orange, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                            .frame(width: 22, height: 22)
                            .rotationEffect(.degrees(-90))
                    }
                }

            Spacer()

            HotbarView(engine: engine)
                .padding(.bottom, 12)
        }
        .allowsHitTesting(true)
    }

    private var dayMeter: Float {
        // Map dayTime so noon ~1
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
                .font(.system(size: 9, weight: .bold, design: .rounded))
                .foregroundStyle(.white.opacity(0.7))
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(.black.opacity(0.45))
                    Capsule()
                        .fill(color)
                        .frame(width: max(4, geo.size.width * CGFloat(max(0, min(1, value)))))
                }
            }
            .frame(height: 8)
        }
    }
}

struct HotbarView: View {
    @ObservedObject var engine: GameEngine

    var body: some View {
        let _ = engine.hotbarTick
        HStack(spacing: 4) {
            ForEach(0..<8, id: \.self) { i in
                let key = engine.player.hotbar[i]
                let selected = engine.player.hotbarIndex == i
                Button {
                    engine.selectHotbar(i)
                } label: {
                    VStack(spacing: 2) {
                        Text(shortName(key))
                            .font(.system(size: 10, weight: .semibold, design: .rounded))
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                        Text(countText(key))
                            .font(.system(size: 9, design: .monospaced))
                            .foregroundStyle(.white.opacity(0.7))
                    }
                    .foregroundStyle(.white)
                    .frame(width: 40, height: 44)
                    .background(selected ? Color.orange.opacity(0.45) : Color.black.opacity(0.45))
                    .overlay(
                        RoundedRectangle(cornerRadius: 6)
                            .strokeBorder(selected ? Color.orange : Color.white.opacity(0.2), lineWidth: selected ? 2 : 1)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                }
            }
        }
        .padding(.horizontal, 8)
    }

    private func shortName(_ key: String?) -> String {
        guard let key, let item = ItemCatalog.items[key] else { return "·" }
        let n = item.name
        if n.count <= 6 { return n }
        return String(n.prefix(5))
    }

    private func countText(_ key: String?) -> String {
        guard let key else { return "" }
        let n = engine.player.inventory[key, default: 0]
        return n > 0 ? "\(n)" : ""
    }
}

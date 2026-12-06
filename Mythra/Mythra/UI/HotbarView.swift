import SwiftUI
import UIKit

struct HotbarView: View {
    @ObservedObject var state: GameState

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<10, id: \.self) { index in
                let item = state.hotbar[index]
                Button {
                    state.selectedHotbarIndex = index
                } label: {
                    ZStack(alignment: .bottomTrailing) {
                        RoundedRectangle(cornerRadius: 4)
                            .stroke(state.selectedHotbarIndex == index ? Color.cyan : Color.white.opacity(0.35), lineWidth: state.selectedHotbarIndex == index ? 2.5 : 1)
                            .background(
                                RoundedRectangle(cornerRadius: 4)
                                    .fill(Color.black.opacity(0.45))
                            )
                            .frame(width: 42, height: 42)

                        if let item {
                            RoundedRectangle(cornerRadius: 3)
                                .fill(Color(uiColor: item.type.color))
                                .frame(width: 28, height: 28)

                            Text("\(item.count)")
                                .font(.system(size: 10, weight: .bold, design: .monospaced))
                                .foregroundStyle(.white)
                                .padding(3)
                        }
                    }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .background(Color(red: 0.08, green: 0.18, blue: 0.35).opacity(0.72))
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .padding(.bottom, 6)
    }
}

struct ItemSlotView: View {
    let item: InventoryItem?
    var selected: Bool = false
    var size: CGFloat = 44

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            RoundedRectangle(cornerRadius: 4)
                .stroke(selected ? Color.cyan : Color.white.opacity(0.25), lineWidth: selected ? 2 : 1)
                .background(RoundedRectangle(cornerRadius: 4).fill(Color.black.opacity(0.35)))
                .frame(width: size, height: size)

            if let item {
                RoundedRectangle(cornerRadius: 3)
                    .fill(Color(uiColor: item.type.color))
                    .frame(width: size * 0.62, height: size * 0.62)
                Text("\(item.count)")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(.white)
                    .padding(3)
            }
        }
    }
}

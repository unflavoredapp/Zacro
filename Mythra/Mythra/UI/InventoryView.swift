import SwiftUI

struct InventoryView: View {
    @ObservedObject var state: GameState
    @State private var search = ""
    @State private var sortAZ = true

    private var filteredInventory: [InventoryItem] {
        var items = state.inventory
        if !search.isEmpty {
            items = items.filter { $0.type.displayName.localizedCaseInsensitiveContains(search) }
        }
        return items.sorted {
            sortAZ
                ? $0.type.displayName < $1.type.displayName
                : $0.type.displayName > $1.type.displayName
        }
    }

    private var filteredCrate: [InventoryItem] {
        var items = state.crateItems
        if !search.isEmpty {
            items = items.filter { $0.type.displayName.localizedCaseInsensitiveContains(search) }
        }
        return items
    }

    var body: some View {
        ZStack {
            Color.black.opacity(0.45).ignoresSafeArea()
                .onTapGesture { state.showInventory = false }

            HStack(spacing: 16) {
                panel(title: "CRATE", items: filteredCrate, columns: 5) { item in
                    // Take from crate
                    if let idx = state.crateItems.firstIndex(where: { $0.type == item.type }) {
                        state.addToInventory(item.type, count: 1)
                        state.crateItems[idx].count -= 1
                        if state.crateItems[idx].count <= 0 {
                            state.crateItems.remove(at: idx)
                        }
                    }
                }

                panel(title: "INVENTORY", items: filteredInventory, columns: 5) { item in
                    // Move one to crate
                    if let idx = state.inventory.firstIndex(where: { $0.type == item.type }) {
                        if let c = state.crateItems.firstIndex(where: { $0.type == item.type }) {
                            state.crateItems[c].count += 1
                        } else {
                            state.crateItems.append(InventoryItem(type: item.type, count: 1))
                        }
                        state.inventory[idx].count -= 1
                        if state.inventory[idx].count <= 0 {
                            state.inventory.remove(at: idx)
                        }
                    }
                }
            }
            .padding(20)
        }
    }

    private func panel(title: String, items: [InventoryItem], columns: Int, onTap: @escaping (InventoryItem) -> Void) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(title)
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(.white)
                Spacer()
                Button { state.showInventory = false } label: {
                    Image(systemName: "xmark")
                        .foregroundStyle(.white)
                        .padding(6)
                }
            }

            HStack {
                TextField("Search Items...", text: $search)
                    .textFieldStyle(.roundedBorder)
                Picker("Sort", selection: $sortAZ) {
                    Text("A-Z").tag(true)
                    Text("Z-A").tag(false)
                }
                .pickerStyle(.menu)
                .tint(.white)
            }

            let grid = Array(repeating: GridItem(.flexible(), spacing: 6), count: columns)
            ScrollView {
                LazyVGrid(columns: grid, spacing: 6) {
                    ForEach(items) { item in
                        Button { onTap(item) } label: {
                            ItemSlotView(item: item, size: 48)
                        }
                        .buttonStyle(.plain)
                    }
                    ForEach(0..<max(0, 20 - items.count), id: \.self) { _ in
                        ItemSlotView(item: nil, size: 48)
                    }
                }
            }
        }
        .padding(14)
        .frame(maxWidth: 360, maxHeight: 420)
        .background(Color(red: 0.12, green: 0.28, blue: 0.55).opacity(0.92))
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.white.opacity(0.2), lineWidth: 1))
    }
}

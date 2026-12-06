import SwiftUI
import UIKit

struct CraftingView: View {
    @ObservedObject var state: GameState

    private var recipes: [CraftingRecipe] {
        CraftingCatalog.recipes.filter { $0.category == state.craftCategory }
    }

    private var selected: CraftingRecipe? {
        CraftingCatalog.recipes.first { $0.id == state.selectedRecipeID } ?? recipes.first
    }

    var body: some View {
        ZStack {
            Color.black.opacity(0.45).ignoresSafeArea()
                .onTapGesture { state.showCrafting = false }

            HStack(alignment: .top, spacing: 14) {
                // Category rail
                VStack(spacing: 8) {
                    ForEach(CraftingRecipe.CraftCategory.allCases, id: \.self) { cat in
                        Button {
                            state.craftCategory = cat
                            if let first = CraftingCatalog.recipes.first(where: { $0.category == cat }) {
                                state.selectedRecipeID = first.id
                            }
                        } label: {
                            Text(cat.rawValue)
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(state.craftCategory == cat ? .black : .white)
                                .frame(width: 78)
                                .padding(.vertical, 8)
                                .background(state.craftCategory == cat ? Color.cyan : Color.black.opacity(0.35))
                                .clipShape(RoundedRectangle(cornerRadius: 6))
                        }
                    }
                    Spacer()
                }

                // Recipe list + details
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text("CRAFTING")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(.white)
                        Spacer()
                        Button { state.showCrafting = false } label: {
                            Image(systemName: "xmark").foregroundStyle(.white)
                        }
                    }

                    HStack(alignment: .top, spacing: 12) {
                        ScrollView {
                            VStack(alignment: .leading, spacing: 4) {
                                ForEach(recipes) { recipe in
                                    Button {
                                        state.selectedRecipeID = recipe.id
                                    } label: {
                                        HStack {
                                            RoundedRectangle(cornerRadius: 3)
                                                .fill(Color(uiColor: recipe.result.color))
                                                .frame(width: 18, height: 18)
                                            Text(recipe.result.displayName)
                                                .font(.system(size: 13, weight: .semibold))
                                                .foregroundStyle(.white)
                                            Spacer()
                                        }
                                        .padding(6)
                                        .background(state.selectedRecipeID == recipe.id ? Color.white.opacity(0.15) : Color.clear)
                                        .clipShape(RoundedRectangle(cornerRadius: 4))
                                    }
                                }
                            }
                        }
                        .frame(width: 150)

                        if let selected {
                            VStack(spacing: 10) {
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(Color(uiColor: selected.result.color))
                                    .frame(width: 72, height: 72)
                                    .overlay(
                                        Text(selected.result.displayName)
                                            .font(.system(size: 11, weight: .bold))
                                            .foregroundStyle(.white)
                                            .shadow(radius: 2)
                                    )

                                Text("Components: " + selected.ingredients.map { "\($0.0.displayName)" }.joined(separator: ", "))
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundStyle(.white.opacity(0.9))
                                    .multilineTextAlignment(.center)

                                Text(selected.blurb)
                                    .font(.system(size: 12))
                                    .foregroundStyle(.white.opacity(0.75))
                                    .multilineTextAlignment(.center)

                                ForEach(Array(selected.ingredients.enumerated()), id: \.offset) { _, pair in
                                    let type = pair.0
                                    let need = pair.1
                                    let have = state.inventory.first(where: { $0.type == type })?.count ?? 0
                                    HStack {
                                        Text(type.displayName)
                                        Spacer()
                                        Text("\(have)/\(need)")
                                            .foregroundStyle(have >= need ? Color.green : Color.red)
                                    }
                                    .font(.system(size: 12, weight: .semibold, design: .monospaced))
                                    .foregroundStyle(.white)
                                }

                                Button {
                                    state.craft(selected)
                                } label: {
                                    Text(state.canCraft(selected) ? "Craft ×\(selected.resultCount)" : "Need materials")
                                        .font(.system(size: 14, weight: .bold))
                                        .foregroundStyle(.white)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 10)
                                        .background(state.canCraft(selected) ? Color.orange : Color.gray)
                                        .clipShape(RoundedRectangle(cornerRadius: 8))
                                }
                                .disabled(!state.canCraft(selected))
                            }
                            .frame(maxWidth: .infinity)
                        }
                    }

                    // Material tray
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(state.inventory) { item in
                                ItemSlotView(item: item, size: 40)
                            }
                        }
                    }
                }
                .padding(14)
                .frame(maxWidth: 520, maxHeight: 420)
                .background(Color(red: 0.12, green: 0.28, blue: 0.55).opacity(0.92))
                .clipShape(RoundedRectangle(cornerRadius: 10))

                // Inventory side panel
                VStack(alignment: .leading, spacing: 8) {
                    Text("INVENTORY")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.white)
                    let grid = Array(repeating: GridItem(.flexible(), spacing: 6), count: 4)
                    ScrollView {
                        LazyVGrid(columns: grid, spacing: 6) {
                            ForEach(state.inventory) { item in
                                ItemSlotView(item: item, size: 44)
                            }
                        }
                    }
                }
                .padding(12)
                .frame(width: 240, height: 420)
                .background(Color(red: 0.12, green: 0.28, blue: 0.55).opacity(0.92))
                .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            .padding(16)
        }
    }
}

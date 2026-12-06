import SwiftUI

struct CraftSheet: View {
    @ObservedObject var engine: GameEngine
    @State private var category = "tools"

    private var categories: [String] { ["tools", "walls", "furniture"] }

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 12) {
                Picker("Category", selection: $category) {
                    ForEach(categories, id: \.self) { Text($0.capitalized).tag($0) }
                }
                .pickerStyle(.segmented)

                ScrollView {
                    LazyVStack(spacing: 8) {
                        ForEach(CraftCatalog.recipes.filter { $0.category == category }) { recipe in
                            Button {
                                engine.craft(recipe)
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(recipe.name)
                                            .font(.system(size: 16, weight: .semibold, design: .rounded))
                                            .foregroundStyle(.primary)
                                        Text(recipe.blurb)
                                            .font(.system(size: 12, design: .rounded))
                                            .foregroundStyle(.secondary)
                                        Text(costText(recipe))
                                            .font(.system(size: 11, design: .monospaced))
                                            .foregroundStyle(canCraft(recipe) ? .green : .red.opacity(0.8))
                                    }
                                    Spacer()
                                    Text("×\(recipe.resultCount)")
                                        .font(.system(size: 14, weight: .bold, design: .rounded))
                                }
                                .padding(12)
                                .background(Color(.secondarySystemBackground))
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                            }
                            .disabled(!canCraft(recipe))
                        }
                    }
                }
            }
            .padding()
            .navigationTitle("Craft")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { engine.showCraft = false }
                }
            }
        }
    }

    private func canCraft(_ recipe: CraftRecipe) -> Bool {
        recipe.cost.allSatisfy { engine.player.inventory[$0.0, default: 0] >= $0.1 }
    }

    private func costText(_ recipe: CraftRecipe) -> String {
        recipe.cost.map { key, n in
            let have = engine.player.inventory[key, default: 0]
            let name = ItemCatalog.items[key]?.name ?? key
            return "\(have)/\(n) \(name)"
        }.joined(separator: " · ")
    }
}

struct PauseSheet: View {
    @ObservedObject var engine: GameEngine
    var onRestart: () -> Void

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Text("Depthkeep")
                    .font(.system(size: 28, weight: .bold, design: .serif))
                Text("Dig deep. Fortify the keep. Survive the night.")
                    .font(.system(size: 14, design: .rounded))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                Button {
                    engine.showPause = false
                } label: {
                    Text("Resume")
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.orange.opacity(0.85))
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                }

                Button {
                    engine.save()
                    engine.showPause = false
                    engine.toast("Game saved.")
                } label: {
                    Text("Save")
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color(.secondarySystemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                }

                Button {
                    onRestart()
                    engine.showPause = false
                } label: {
                    Text("New World")
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color(.secondarySystemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                }

                Spacer()
            }
            .padding(24)
            .navigationTitle("Paused")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Close") { engine.showPause = false }
                }
            }
        }
    }
}

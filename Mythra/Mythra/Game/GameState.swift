import Foundation
import Combine
import SceneKit

final class GameState: ObservableObject {
    @Published var health: Float = 100
    @Published var energy: Float = 100
    @Published var distanceMin: Int = 0
    @Published var distanceMax: Int = 8
    @Published var fps: Int = 60
    @Published var lookTargetName: String = ""
    @Published var selectedHotbarIndex: Int = 0
    @Published var hotbar: [InventoryItem?] = Array(repeating: nil, count: 10)
    @Published var inventory: [InventoryItem] = []
    @Published var crateItems: [InventoryItem] = []
    @Published var showInventory = false
    @Published var showCrafting = false
    @Published var lanternOn = true
    @Published var selectedRecipeID: String = CraftingCatalog.recipes.first?.id ?? ""
    @Published var craftCategory: CraftingRecipe.CraftCategory = .materials
    @Published var toast: String = ""

    let world = VoxelWorld(seed: 1337)
    var playerPosition = SCNVector3(8, 20, 8)
    var yaw: Float = 0
    var pitch: Float = 0.1

    init() {
        seedStarterInventory()
    }

    var selectedItem: InventoryItem? {
        guard selectedHotbarIndex >= 0, selectedHotbarIndex < hotbar.count else { return nil }
        return hotbar[selectedHotbarIndex]
    }

    var selectedLabel: String {
        selectedItem?.type.displayName ?? "Bare Hands"
    }

    func seedStarterInventory() {
        hotbar[0] = InventoryItem(type: .stone, count: 1) // represented as pick via UI
        hotbar[1] = InventoryItem(type: .wood, count: 1)
        hotbar[2] = InventoryItem(type: .plank, count: 16)
        hotbar[3] = InventoryItem(type: .brick, count: 24)
        hotbar[4] = InventoryItem(type: .dirt, count: 32)
        hotbar[5] = InventoryItem(type: .sand, count: 16)
        hotbar[6] = InventoryItem(type: .cobble, count: 16)
        hotbar[7] = InventoryItem(type: .glass, count: 8)
        hotbar[8] = InventoryItem(type: .iron, count: 4)
        hotbar[9] = InventoryItem(type: .gold, count: 2)

        inventory = [
            InventoryItem(type: .plank, count: 32),
            InventoryItem(type: .stone, count: 32),
            InventoryItem(type: .dirt, count: 16),
            InventoryItem(type: .sand, count: 8),
            InventoryItem(type: .wood, count: 12),
            InventoryItem(type: .brick, count: 8),
            InventoryItem(type: .cobble, count: 8),
            InventoryItem(type: .glass, count: 8),
        ]

        crateItems = [
            InventoryItem(type: .iron, count: 42),
            InventoryItem(type: .gold, count: 8),
            InventoryItem(type: .hellstone, count: 5),
        ]
    }

    func addToInventory(_ type: BlockType, count: Int = 1) {
        if let idx = inventory.firstIndex(where: { $0.type == type }) {
            inventory[idx].count += count
        } else {
            inventory.append(InventoryItem(type: type, count: count))
        }
        // Also fill hotbar if empty matching slot
        if let h = hotbar.firstIndex(where: { $0?.type == type }) {
            hotbar[h]?.count += count
        } else if let empty = hotbar.firstIndex(where: { $0 == nil }) {
            hotbar[empty] = InventoryItem(type: type, count: count)
        }
    }

    @discardableResult
    func consumeSelected(count: Int = 1) -> BlockType? {
        guard let item = selectedItem, item.count >= count else { return nil }
        let type = item.type
        hotbar[selectedHotbarIndex]?.count -= count
        if hotbar[selectedHotbarIndex]?.count ?? 0 <= 0 {
            hotbar[selectedHotbarIndex] = nil
        }
        if let idx = inventory.firstIndex(where: { $0.type == type }) {
            inventory[idx].count -= count
            if inventory[idx].count <= 0 { inventory.remove(at: idx) }
        }
        return type
    }

    func canCraft(_ recipe: CraftingRecipe) -> Bool {
        recipe.ingredients.allSatisfy { type, need in
            inventory.first(where: { $0.type == type })?.count ?? 0 >= need
        }
    }

    func craft(_ recipe: CraftingRecipe) {
        guard canCraft(recipe) else {
            toast = "Missing materials"
            return
        }
        for (type, need) in recipe.ingredients {
            if let idx = inventory.firstIndex(where: { $0.type == type }) {
                inventory[idx].count -= need
                if inventory[idx].count <= 0 { inventory.remove(at: idx) }
            }
        }
        addToInventory(recipe.result, count: recipe.resultCount)
        toast = "Crafted \(recipe.result.displayName)"
    }

    func breakBlock() {
        guard let hit = currentRayHit(), hit.type != .bedrock else { return }
        energy = max(0, energy - hit.type.hardness * 2)
        _ = world.setBlock(.air, at: hit.hit.x, y: hit.hit.y, z: hit.hit.z)
        if hit.type == .loot || hit.type == .luckyLoot {
            let drop: BlockType = [.iron, .gold, .brick, .glass].randomElement() ?? .iron
            addToInventory(drop, count: Int.random(in: 2...6))
            toast = "Looted \(drop.displayName)!"
        } else if hit.type != .air {
            let drop: BlockType = hit.type == .grass ? .dirt : hit.type
            addToInventory(drop)
        }
        lookTargetName = ""
    }

    func placeBlock() {
        guard let hit = currentRayHit() else { return }
        guard let type = consumeSelected() else {
            toast = "Empty hand"
            return
        }
        _ = world.setBlock(type, at: hit.place.x, y: hit.place.y, z: hit.place.z)
        energy = max(0, energy - 1)
    }

    func updateLookTarget() {
        if let hit = currentRayHit() {
            lookTargetName = hit.type.displayName
            let dist = abs(hit.hit.x - Int(playerPosition.x)) + abs(hit.hit.z - Int(playerPosition.z))
            distanceMin = dist
            distanceMax = max(dist, 8)
        } else {
            lookTargetName = ""
            distanceMin = 0
            distanceMax = 8
        }
    }

    func tick(delta: Float) {
        if energy < 100 { energy = min(100, energy + delta * 4) }
        if health < 100 { health = min(100, health + delta * 1.5) }
    }

    func forwardVector() -> SCNVector3 {
        SCNVector3(-sin(yaw) * cos(pitch), -sin(pitch), -cos(yaw) * cos(pitch))
    }

    func rightVector() -> SCNVector3 {
        SCNVector3(cos(yaw), 0, -sin(yaw))
    }

    private func currentRayHit() -> (hit: SIMD3<Int>, place: SIMD3<Int>, type: BlockType)? {
        let eye = SCNVector3(playerPosition.x, playerPosition.y + 1.6, playerPosition.z)
        return world.raycast(origin: eye, direction: forwardVector(), maxDistance: 8)
    }
}

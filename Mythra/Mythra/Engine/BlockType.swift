import UIKit
import SceneKit

enum BlockType: UInt8, CaseIterable, Codable, Hashable {
    case air = 0
    case grass
    case dirt
    case stone
    case sand
    case wood
    case leaves
    case plank
    case brick
    case cobble
    case glass
    case iron
    case gold
    case hellstone
    case loot
    case luckyLoot
    case bedrock

    var isSolid: Bool {
        self != .air
    }

    var isTransparent: Bool {
        switch self {
        case .air, .glass, .leaves: return true
        default: return false
        }
    }

    var displayName: String {
        switch self {
        case .air: return "Air"
        case .grass: return "Grass"
        case .dirt: return "Dirt"
        case .stone: return "Stone"
        case .sand: return "Sand"
        case .wood: return "Log"
        case .leaves: return "Leaves"
        case .plank: return "Plank"
        case .brick: return "Brick"
        case .cobble: return "Cobble"
        case .glass: return "Glass"
        case .iron: return "Iron"
        case .gold: return "Gold"
        case .hellstone: return "Hellstone"
        case .loot: return "Loot Block"
        case .luckyLoot: return "Lucky Loot Block"
        case .bedrock: return "Bedrock"
        }
    }

    var color: UIColor {
        switch self {
        case .air: return .clear
        case .grass: return UIColor(red: 0.35, green: 0.72, blue: 0.28, alpha: 1)
        case .dirt: return UIColor(red: 0.55, green: 0.35, blue: 0.18, alpha: 1)
        case .stone: return UIColor(red: 0.55, green: 0.55, blue: 0.58, alpha: 1)
        case .sand: return UIColor(red: 0.90, green: 0.82, blue: 0.55, alpha: 1)
        case .wood: return UIColor(red: 0.45, green: 0.28, blue: 0.12, alpha: 1)
        case .leaves: return UIColor(red: 0.20, green: 0.55, blue: 0.22, alpha: 0.85)
        case .plank: return UIColor(red: 0.72, green: 0.55, blue: 0.30, alpha: 1)
        case .brick: return UIColor(red: 0.70, green: 0.28, blue: 0.22, alpha: 1)
        case .cobble: return UIColor(red: 0.45, green: 0.45, blue: 0.48, alpha: 1)
        case .glass: return UIColor(red: 0.55, green: 0.75, blue: 0.95, alpha: 0.35)
        case .iron: return UIColor(red: 0.75, green: 0.78, blue: 0.82, alpha: 1)
        case .gold: return UIColor(red: 0.95, green: 0.78, blue: 0.20, alpha: 1)
        case .hellstone: return UIColor(red: 0.55, green: 0.12, blue: 0.10, alpha: 1)
        case .loot: return UIColor(red: 0.10, green: 0.55, blue: 0.85, alpha: 1)
        case .luckyLoot: return UIColor(red: 0.95, green: 0.55, blue: 0.10, alpha: 1)
        case .bedrock: return UIColor(red: 0.15, green: 0.15, blue: 0.18, alpha: 1)
        }
    }

    var topColor: UIColor {
        switch self {
        case .grass: return UIColor(red: 0.30, green: 0.68, blue: 0.25, alpha: 1)
        case .wood: return UIColor(red: 0.55, green: 0.40, blue: 0.20, alpha: 1)
        default: return color
        }
    }

    var hardness: Float {
        switch self {
        case .air: return 0
        case .leaves, .sand: return 0.4
        case .dirt, .grass, .plank: return 0.6
        case .wood, .brick, .glass: return 1.0
        case .stone, .cobble, .iron: return 1.6
        case .gold, .hellstone, .loot, .luckyLoot: return 2.0
        case .bedrock: return 100
        }
    }

    static var placeable: [BlockType] {
        [.grass, .dirt, .stone, .sand, .wood, .plank, .brick, .cobble, .glass, .iron, .gold, .hellstone]
    }
}

struct InventoryItem: Identifiable, Hashable, Codable {
    var id: UInt8 { type.rawValue }
    var type: BlockType
    var count: Int

    init(type: BlockType, count: Int = 1) {
        self.type = type
        self.count = count
    }
}

struct CraftingRecipe: Identifiable {
    let id: String
    let result: BlockType
    let resultCount: Int
    let ingredients: [(BlockType, Int)]
    let category: CraftCategory
    let blurb: String

    enum CraftCategory: String, CaseIterable {
        case materials = "MATERIALS"
        case tools = "TOOLS"
        case weapons = "WEAPONS"
        case structures = "STRUCTURES"
    }
}

enum CraftingCatalog {
    static let recipes: [CraftingRecipe] = [
        CraftingRecipe(id: "plank", result: .plank, resultCount: 4, ingredients: [(.wood, 1)], category: .materials, blurb: "Cut timber into boards."),
        CraftingRecipe(id: "brick", result: .brick, resultCount: 4, ingredients: [(.stone, 2), (.dirt, 1)], category: .materials, blurb: "Build & fortify your keep."),
        CraftingRecipe(id: "glass", result: .glass, resultCount: 2, ingredients: [(.sand, 2)], category: .materials, blurb: "Smelt sand into panes."),
        CraftingRecipe(id: "cobble", result: .cobble, resultCount: 2, ingredients: [(.stone, 1)], category: .materials, blurb: "Rough stone for walls."),
        CraftingRecipe(id: "iron", result: .iron, resultCount: 1, ingredients: [(.stone, 3), (.dirt, 1)], category: .materials, blurb: "Refine ore into iron."),
        CraftingRecipe(id: "gold", result: .gold, resultCount: 1, ingredients: [(.sand, 2), (.stone, 2)], category: .materials, blurb: "Alloy a golden brick."),
        CraftingRecipe(id: "hellstone", result: .hellstone, resultCount: 2, ingredients: [(.stone, 2), (.sand, 1)], category: .materials, blurb: "Forge dark hellstone."),
        CraftingRecipe(id: "bunker", result: .plank, resultCount: 8, ingredients: [(.plank, 4), (.iron, 2), (.stone, 4)], category: .structures, blurb: "Blueprint: Bunker Set."),
    ]
}

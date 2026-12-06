import UIKit

/// Port of `web/js/blocks.js` — block/item definitions for native SceneKit.
enum BlockID: UInt16, CaseIterable {
    case air = 0
    case grass = 1
    case dirt = 2
    case stone = 3
    case wood = 4
    case leaves = 5
    case coal = 6
    case iron = 7
    case gold = 8
    case brick = 9
    case plank = 10
    case bedrock = 11
    case plaster = 12
    case glass = 16
    case lantern = 31
    case loot = 43
}

struct BlockDef {
    let id: BlockID
    let key: String
    let name: String
    let color: UIColor
    let solid: Bool
    let opaque: Bool
    let hardness: Float
    let dropKey: String?
}

enum BlockCatalog {
    static let blocks: [BlockID: BlockDef] = [
        .grass: .init(id: .grass, key: "grass", name: "Turf", color: UIColor(rgb: 0x4f7a45), solid: true, opaque: true, hardness: 0.35, dropKey: "dirt"),
        .dirt: .init(id: .dirt, key: "dirt", name: "Dirt", color: UIColor(rgb: 0x6b4a2e), solid: true, opaque: true, hardness: 0.3, dropKey: "dirt"),
        .stone: .init(id: .stone, key: "stone", name: "Stone", color: UIColor(rgb: 0x6e6a66), solid: true, opaque: true, hardness: 1.0, dropKey: "stone"),
        .wood: .init(id: .wood, key: "wood", name: "Wood", color: UIColor(rgb: 0x8a5a32), solid: true, opaque: true, hardness: 0.55, dropKey: "wood"),
        .leaves: .init(id: .leaves, key: "leaves", name: "Leaves", color: UIColor(rgb: 0x3d6b3a), solid: true, opaque: false, hardness: 0.15, dropKey: nil),
        .coal: .init(id: .coal, key: "coal", name: "Coal Ore", color: UIColor(rgb: 0x2f2f2f), solid: true, opaque: true, hardness: 1.2, dropKey: "coal"),
        .iron: .init(id: .iron, key: "iron", name: "Iron Ore", color: UIColor(rgb: 0x8d7355), solid: true, opaque: true, hardness: 1.6, dropKey: "iron"),
        .gold: .init(id: .gold, key: "gold", name: "Gold Ore", color: UIColor(rgb: 0xb8963b), solid: true, opaque: true, hardness: 1.9, dropKey: "gold"),
        .brick: .init(id: .brick, key: "brick", name: "Keep Brick", color: UIColor(rgb: 0x8b4e3a), solid: true, opaque: true, hardness: 1.4, dropKey: "brick"),
        .plank: .init(id: .plank, key: "plank", name: "Planks", color: UIColor(rgb: 0xa8733d), solid: true, opaque: true, hardness: 0.5, dropKey: "plank"),
        .bedrock: .init(id: .bedrock, key: "bedrock", name: "Bedrock", color: UIColor(rgb: 0x22201e), solid: true, opaque: true, hardness: 99, dropKey: nil),
        .plaster: .init(id: .plaster, key: "plaster", name: "Plaster Wall", color: UIColor(rgb: 0xd8cbb5), solid: true, opaque: true, hardness: 0.7, dropKey: "plaster"),
        .glass: .init(id: .glass, key: "glass", name: "Glass Pane", color: UIColor(rgb: 0x9ec9d4), solid: true, opaque: false, hardness: 0.25, dropKey: "glass"),
        .lantern: .init(id: .lantern, key: "lantern", name: "Lantern", color: UIColor(rgb: 0xd4a35c), solid: false, opaque: false, hardness: 0.25, dropKey: "lantern"),
        .loot: .init(id: .loot, key: "loot", name: "Lucky Loot Block", color: UIColor(rgb: 0xd4a017), solid: true, opaque: false, hardness: 0.35, dropKey: nil),
    ]

    static func def(_ id: BlockID) -> BlockDef? { blocks[id] }
    static func isSolid(_ id: BlockID) -> Bool { blocks[id]?.solid == true }
    static func isOpaque(_ id: BlockID) -> Bool { blocks[id]?.opaque == true }
}

struct ItemDef: Hashable {
    let key: String
    let name: String
    let place: BlockID?
    let stack: Int
    let category: String
    let tool: String?
    let power: Float
    let view: String?
}

enum ItemCatalog {
    static let items: [String: ItemDef] = [
        "dirt": .init(key: "dirt", name: "Dirt", place: .dirt, stack: 64, category: "terrain", tool: nil, power: 0, view: nil),
        "stone": .init(key: "stone", name: "Stone", place: .stone, stack: 64, category: "terrain", tool: nil, power: 0, view: nil),
        "wood": .init(key: "wood", name: "Wood", place: .wood, stack: 64, category: "terrain", tool: nil, power: 0, view: nil),
        "coal": .init(key: "coal", name: "Coal", place: nil, stack: 64, category: "terrain", tool: nil, power: 0, view: nil),
        "iron": .init(key: "iron", name: "Iron", place: nil, stack: 64, category: "terrain", tool: nil, power: 0, view: nil),
        "gold": .init(key: "gold", name: "Gold", place: nil, stack: 64, category: "terrain", tool: nil, power: 0, view: nil),
        "brick": .init(key: "brick", name: "Brick", place: .brick, stack: 64, category: "walls", tool: nil, power: 0, view: nil),
        "plank": .init(key: "plank", name: "Planks", place: .plank, stack: 64, category: "walls", tool: nil, power: 0, view: nil),
        "stick": .init(key: "stick", name: "Stick", place: nil, stack: 64, category: "tools", tool: nil, power: 0, view: nil),
        "plaster": .init(key: "plaster", name: "Plaster", place: .plaster, stack: 64, category: "walls", tool: nil, power: 0, view: nil),
        "glass": .init(key: "glass", name: "Glass", place: .glass, stack: 64, category: "walls", tool: nil, power: 0, view: nil),
        "lantern": .init(key: "lantern", name: "Lantern", place: .lantern, stack: 16, category: "furniture", tool: nil, power: 0, view: nil),
        "loot": .init(key: "loot", name: "Lucky Loot", place: .loot, stack: 16, category: "furniture", tool: nil, power: 0, view: nil),
        "pick_wood": .init(key: "pick_wood", name: "Wood Pick", place: nil, stack: 1, category: "tools", tool: "pick", power: 1.0, view: "pick"),
        "pick_stone": .init(key: "pick_stone", name: "Stone Pick", place: nil, stack: 1, category: "tools", tool: "pick", power: 1.6, view: "pick"),
        "pick_iron": .init(key: "pick_iron", name: "Iron Pick", place: nil, stack: 1, category: "tools", tool: "pick", power: 2.3, view: "pick"),
        "axe": .init(key: "axe", name: "Steel Axe", place: nil, stack: 1, category: "tools", tool: "axe", power: 1.4, view: "axe"),
        "sword_wood": .init(key: "sword_wood", name: "Wood Blade", place: nil, stack: 1, category: "tools", tool: "sword", power: 1.2, view: "blade"),
        "sword_iron": .init(key: "sword_iron", name: "Iron Blade", place: nil, stack: 1, category: "tools", tool: "sword", power: 2.0, view: "blade"),
        "pistol": .init(key: "pistol", name: "Pistol", place: nil, stack: 1, category: "tools", tool: "gun", power: 12, view: "pistol"),
        "rifle": .init(key: "rifle", name: "Assault Rifle", place: nil, stack: 1, category: "tools", tool: "gun", power: 18, view: "rifle"),
        "ammo": .init(key: "ammo", name: "Bullets", place: nil, stack: 200, category: "tools", tool: nil, power: 0, view: nil),
        "compass": .init(key: "compass", name: "Compass", place: nil, stack: 1, category: "tools", tool: nil, power: 0, view: "compass"),
    ]

    /// Compact label that fits hotbar cells without colliding (e.g. Wood Pick vs Wood).
    static func hotbarLabel(_ key: String) -> String {
        switch key {
        case "pick_wood": return "W.Pick"
        case "pick_stone": return "S.Pick"
        case "pick_iron": return "I.Pick"
        case "sword_wood": return "Blade"
        case "sword_iron": return "I.Blade"
        case "lantern": return "Lamp"
        case "plank": return "Plank"
        case "brick": return "Brick"
        case "ammo": return "Ammo"
        case "pistol": return "Gun"
        case "rifle": return "Rifle"
        default:
            return items[key]?.name ?? key
        }
    }

    static func emptyInventory() -> [String: Int] { [:] }
}

struct CraftRecipe: Identifiable {
    let id: String
    let name: String
    let category: String
    let resultKey: String
    let resultCount: Int
    let cost: [(String, Int)]
    let blurb: String
}

enum CraftCatalog {
    static let recipes: [CraftRecipe] = [
        .init(id: "plank", name: "Planks", category: "walls", resultKey: "plank", resultCount: 4, cost: [("wood", 1)], blurb: "Cut timber for walls."),
        .init(id: "stick", name: "Sticks", category: "tools", resultKey: "stick", resultCount: 4, cost: [("plank", 1)], blurb: "Handles for tools."),
        .init(id: "brick", name: "Keep Brick", category: "walls", resultKey: "brick", resultCount: 4, cost: [("stone", 2), ("coal", 1)], blurb: "Fortify the courtyard."),
        .init(id: "plaster", name: "Plaster", category: "walls", resultKey: "plaster", resultCount: 4, cost: [("dirt", 2), ("stone", 1)], blurb: "Interior walls."),
        .init(id: "glass", name: "Glass", category: "walls", resultKey: "glass", resultCount: 2, cost: [("stone", 1), ("coal", 1)], blurb: "Clear panes."),
        .init(id: "pick_wood", name: "Wood Pick", category: "tools", resultKey: "pick_wood", resultCount: 1, cost: [("wood", 3), ("stick", 2)], blurb: "Starter mining."),
        .init(id: "pick_stone", name: "Stone Pick", category: "tools", resultKey: "pick_stone", resultCount: 1, cost: [("stone", 3), ("stick", 2)], blurb: "Break ore."),
        .init(id: "pick_iron", name: "Iron Pick", category: "tools", resultKey: "pick_iron", resultCount: 1, cost: [("iron", 3), ("stick", 2)], blurb: "Deep veins."),
        .init(id: "sword_wood", name: "Wood Blade", category: "tools", resultKey: "sword_wood", resultCount: 1, cost: [("wood", 2), ("stick", 1)], blurb: "Melee the night."),
        .init(id: "sword_iron", name: "Iron Blade", category: "tools", resultKey: "sword_iron", resultCount: 1, cost: [("iron", 2), ("stick", 1)], blurb: "Stronger melee."),
        .init(id: "pistol", name: "Pistol", category: "tools", resultKey: "pistol", resultCount: 1, cost: [("iron", 2), ("plank", 1)], blurb: "Sidearm. Uses bullets."),
        .init(id: "rifle", name: "Assault Rifle", category: "tools", resultKey: "rifle", resultCount: 1, cost: [("iron", 4), ("wood", 2)], blurb: "Full auto."),
        .init(id: "ammo", name: "Bullets×20", category: "tools", resultKey: "ammo", resultCount: 20, cost: [("iron", 1), ("coal", 1)], blurb: "Firearm ammo."),
        .init(id: "lantern", name: "Lantern", category: "furniture", resultKey: "lantern", resultCount: 2, cost: [("iron", 1), ("coal", 1)], blurb: "Light the keep."),
    ]
}

extension UIColor {
    convenience init(rgb: Int) {
        let r = CGFloat((rgb >> 16) & 0xff) / 255
        let g = CGFloat((rgb >> 8) & 0xff) / 255
        let b = CGFloat(rgb & 0xff) / 255
        self.init(red: r, green: g, blue: b, alpha: 1)
    }
}

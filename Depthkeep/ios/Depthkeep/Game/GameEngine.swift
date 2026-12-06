import Foundation
import UIKit
import SceneKit
import simd
import Combine

/// Central game loop — day/night, dig/place, craft, combat, save hooks.
final class GameEngine: ObservableObject {
    private(set) var world: World
    let player = Player()
    let horde = HordeSystem()

    @Published var dayTime: Float = 0.25 // 0..1, 0.25 = morning
    @Published var isNight = false
    @Published var message: String = "Fortify the keep before nightfall."
    @Published var showCraft = false
    @Published var showPause = false
    @Published var dead = false
    @Published var hotbarTick = 0
    @Published var statsTick = 0

    var moveInput = Player.MoveInput()
    var digHeld = false
    var placeHeld = false
    var attackHeld = false

    private var placeCooldown: Float = 0
    private var attackCooldown: Float = 0
    private var messageTimer: Float = 4
    private var chunkRoot = SCNNode()
    private var entityRoot = SCNNode()
    private(set) var scene = SCNScene()
    private var sunLight = SCNNode()
    private var ambientLight = SCNNode()
    private var lastSave: Float = 0

    init(seed: UInt32 = UInt32.random(in: 1...9_999_999)) {
        world = World(seed: seed)
        setupScene()
        spawnAtKeepGate()
        world.rebuildDirtyMeshes(into: chunkRoot)
        loadIfPossible()
        // After load, if save didn't place us, ensure we're not inside solid
        unstickPlayer()
    }

    private func setupScene() {
        scene.rootNode.addChildNode(chunkRoot)
        scene.rootNode.addChildNode(entityRoot)
        scene.background.contents = UIColor(rgb: 0x9ec8e8)
        scene.fogStartDistance = CGFloat(40)
        scene.fogEndDistance = CGFloat(70)
        scene.fogColor = UIColor(rgb: 0x9ec8e8)

        let sun = SCNLight()
        sun.type = .directional
        sun.castsShadow = false
        sun.intensity = CGFloat(1100)
        sun.color = UIColor(rgb: 0xfff2d6)
        sunLight.light = sun
        sunLight.eulerAngles = SCNVector3(Float(-0.95), Float(0.55), Float(0))
        scene.rootNode.addChildNode(sunLight)

        let amb = SCNLight()
        amb.type = .ambient
        amb.intensity = CGFloat(550)
        amb.color = UIColor(rgb: 0xc5d8ee)
        ambientLight.light = amb
        scene.rootNode.addChildNode(ambientLight)
    }

    /// Outside the south gate, facing the courtyard (−Z).
    func spawnAtKeepGate() {
        world.ensureAround(playerX: 0.5, playerZ: 8)
        let h = world.heightAt(x: 0, z: 8)
        player.position = SIMD3(0.5, Float(h + 1) + 0.02, 8.5)
        player.yaw = 0 // look −Z into the keep gate
        player.pitch = -0.08
        player.velocity = .zero
    }

    func unstickPlayer() {
        let p = player.position
        if world.isSolid(x: Int(floor(p.x)), y: Int(floor(p.y)), z: Int(floor(p.z)))
            || world.isSolid(x: Int(floor(p.x)), y: Int(floor(p.y + 1.2)), z: Int(floor(p.z))) {
            spawnAtKeepGate()
            toast("Pulled you out of the walls.")
        }
    }

    func update(dt: Float) {
        guard !dead, !showPause, !showCraft else { return }
        let clamped = min(dt, 0.05)

        dayTime = (dayTime + clamped / 480).truncatingRemainder(dividingBy: 1)
        let wasNight = isNight
        isNight = dayTime < 0.22 || dayTime > 0.78
        if isNight && !wasNight {
            horde.wave += 1
            toast("Night falls. Wave \(horde.wave).")
        } else if !isNight && wasNight {
            toast("Dawn. The horde burns away.")
        }
        updateLighting()

        player.updateMovement(dt: clamped, input: moveInput, world: world)
        world.ensureAround(playerX: player.position.x, playerZ: player.position.z)
        world.rebuildDirtyMeshes(into: chunkRoot)

        placeCooldown = max(0, placeCooldown - clamped)
        attackCooldown = max(0, attackCooldown - clamped)

        handleDig(dt: clamped)
        if placeHeld { handlePlace() }
        if attackHeld { handleAttack() }

        horde.update(dt: clamped, isNight: isNight, player: player, world: world, root: entityRoot)

        if messageTimer > 0 {
            messageTimer -= clamped
            if messageTimer <= 0 { message = "" }
        }

        lastSave += clamped
        if lastSave > 20 {
            lastSave = 0
            save()
        }

        if player.health <= 0 {
            dead = true
            toast("You fell. Tap Restart.")
        }
        statsTick &+= 1
    }

    private func updateLighting() {
        // Day cycle brightness
        let sunHeight = sin((dayTime - 0.25) * 2 * .pi)
        let dayAmt = max(0, sunHeight)
        sunLight.light?.intensity = CGFloat(280 + dayAmt * 1000)
        ambientLight.light?.intensity = CGFloat(180 + dayAmt * 420)
        let skyDay = UIColor(rgb: 0x9ec8e8)
        let skyNight = UIColor(rgb: 0x0b1020)
        let t = CGFloat(1 - dayAmt)
        let sky = blend(skyDay, skyNight, t)
        scene.background.contents = sky
        scene.fogColor = sky
        sunLight.eulerAngles = SCNVector3(Float(-0.4 - dayAmt), Float(dayTime * 6), Float(0))
    }

    private func blend(_ a: UIColor, _ b: UIColor, _ t: CGFloat) -> UIColor {
        var ar: CGFloat = 0, ag: CGFloat = 0, ab: CGFloat = 0, aa: CGFloat = 0
        var br: CGFloat = 0, bg: CGFloat = 0, bb: CGFloat = 0, ba: CGFloat = 0
        a.getRed(&ar, green: &ag, blue: &ab, alpha: &aa)
        b.getRed(&br, green: &bg, blue: &bb, alpha: &ba)
        return UIColor(red: ar + (br - ar) * t, green: ag + (bg - ag) * t, blue: ab + (bb - ab) * t, alpha: 1)
    }

    private func handleDig(dt: Float) {
        guard digHeld else {
            player.digProgress = 0
            player.digTarget = nil
            return
        }
        guard let hit = world.raycast(origin: player.eyePosition, direction: player.lookDirection, maxDist: player.reach) else {
            player.digProgress = 0
            player.digTarget = nil
            return
        }
        let id = world.getBlock(x: hit.x, y: hit.y, z: hit.z)
        guard id != .air, id != .bedrock, let def = BlockCatalog.def(id) else { return }
        let target = SIMD3(hit.x, hit.y, hit.z)
        if player.digTarget != target {
            player.digTarget = target
            player.digProgress = 0
        }
        var power: Float = 0.55
        if let tool = player.selectedItem, tool.tool == "pick" || tool.tool == "axe" {
            power = tool.power
        }
        player.digProgress += (power / max(def.hardness, 0.05)) * dt
        if player.digProgress >= 1 {
            player.digProgress = 0
            player.digTarget = nil
            if id == .loot {
                grantLoot()
            } else if let drop = def.dropKey {
                player.addItem(drop, count: 1)
            }
            world.setBlock(x: hit.x, y: hit.y, z: hit.z, id: .air)
            hotbarTick &+= 1
        }
    }

    private func handlePlace() {
        guard placeCooldown <= 0 else { return }
        guard let key = player.selectedKey, let item = ItemCatalog.items[key], let placeId = item.place else { return }
        guard player.inventory[key, default: 0] > 0 else { return }
        guard let hit = world.raycast(origin: player.eyePosition, direction: player.lookDirection, maxDist: player.reach) else { return }
        let px = hit.x + hit.nx
        let py = hit.y + hit.ny
        let pz = hit.z + hit.nz
        // Don't place inside player
        let pp = player.position
        if abs(Float(px) + 0.5 - pp.x) < 0.7 && abs(Float(pz) + 0.5 - pp.z) < 0.7 &&
            Float(py) < pp.y + 1.8 && Float(py) + 1 > pp.y {
            return
        }
        if world.getBlock(x: px, y: py, z: pz) != .air { return }
        if world.setBlock(x: px, y: py, z: pz, id: placeId) {
            player.takeItem(key, count: 1)
            placeCooldown = 0.22
            hotbarTick &+= 1
        }
    }

    private func handleAttack() {
        guard attackCooldown <= 0 else { return }
        let item = player.selectedItem
        let origin = player.eyePosition
        let dir = player.lookDirection

        if item?.tool == "gun" {
            guard player.takeItem("ammo", count: 1) else {
                toast("No bullets.")
                attackCooldown = 0.4
                return
            }
            let dmg = item?.power ?? 12
            let hit = horde.damageNearest(from: origin, direction: dir, range: 28, damage: dmg)
            if !hit { _ = world.raycast(origin: origin, direction: dir, maxDist: 40) }
            attackCooldown = item?.key == "rifle" ? 0.12 : 0.35
            hotbarTick &+= 1
            return
        }

        let melee = item?.tool == "sword" ? (item?.power ?? 1.2) * 10 : 6
        if horde.damageNearest(from: origin, direction: dir, range: 2.8, damage: melee) {
            attackCooldown = 0.4
        } else {
            attackCooldown = 0.25
        }
    }

    private func grantLoot() {
        let table = ["ammo", "iron", "gold", "brick", "lantern", "coal"]
        let key = table.randomElement()!
        let n = Int.random(in: 2...6)
        player.addItem(key, count: n)
        toast("Loot: \(n)× \(ItemCatalog.items[key]?.name ?? key)")
        hotbarTick &+= 1
    }

    func craft(_ recipe: CraftRecipe) {
        for (k, n) in recipe.cost {
            if player.inventory[k, default: 0] < n {
                toast("Need more \(ItemCatalog.items[k]?.name ?? k).")
                return
            }
        }
        for (k, n) in recipe.cost { player.takeItem(k, count: n) }
        player.addItem(recipe.resultKey, count: recipe.resultCount)
        toast("Crafted \(recipe.name).")
        hotbarTick &+= 1
    }

    func selectHotbar(_ index: Int) {
        player.hotbarIndex = max(0, min(7, index))
        hotbarTick &+= 1
    }

    func toast(_ text: String) {
        message = text
        messageTimer = 3.2
    }

    func restart() {
        horde.clear(from: entityRoot)
        world.clearAllChunks()
        world = World(seed: UInt32.random(in: 1...9_999_999))
        player.health = 100
        player.hunger = 100
        player.inventory = [
            "plank": 32, "brick": 16, "wood": 8, "dirt": 16, "stone": 12,
            "pick_wood": 1, "sword_wood": 1, "ammo": 40, "lantern": 2,
        ]
        player.hotbar = ["pick_wood", "sword_wood", "plank", "brick", "lantern", "dirt", "stone", "wood"]
        player.hotbarIndex = 0
        dayTime = 0.25
        isNight = false
        dead = false
        horde.wave = 0
        spawnAtKeepGate()
        world.rebuildDirtyMeshes(into: chunkRoot)
        toast("New keep. Fortify before nightfall.")
        hotbarTick &+= 1
        try? FileManager.default.removeItem(at: saveURL)
    }

    // MARK: - Save

    private var saveURL: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("depthkeep-save-v2.json")
    }

    func save() {
        let payload: [String: Any] = [
            "seed": world.seed,
            "dayTime": dayTime,
            "px": player.position.x, "py": player.position.y, "pz": player.position.z,
            "yaw": player.yaw, "pitch": player.pitch,
            "health": player.health,
            "inv": player.inventory,
            "hotbar": player.hotbar.map { $0 ?? "" },
            "hotbarIndex": player.hotbarIndex,
            "wave": horde.wave,
        ]
        if let data = try? JSONSerialization.data(withJSONObject: payload) {
            try? data.write(to: saveURL)
        }
    }

    private func loadIfPossible() {
        guard let data = try? Data(contentsOf: saveURL),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return }
        if let seedNum = obj["seed"] as? NSNumber {
            world.clearAllChunks()
            world = World(seed: seedNum.uint32Value)
            world.ensureAround(playerX: 0.5, playerZ: 0.5)
            world.rebuildDirtyMeshes(into: chunkRoot)
        }
        if let v = obj["dayTime"] as? NSNumber { dayTime = v.floatValue }
        if let x = obj["px"] as? NSNumber, let y = obj["py"] as? NSNumber, let z = obj["pz"] as? NSNumber {
            player.position = SIMD3(x.floatValue, y.floatValue, z.floatValue)
        }
        if let v = obj["yaw"] as? NSNumber { player.yaw = v.floatValue }
        if let v = obj["pitch"] as? NSNumber { player.pitch = v.floatValue }
        if let v = obj["health"] as? NSNumber { player.health = v.floatValue }
        if let inv = obj["inv"] as? [String: Any] {
            var mapped: [String: Int] = [:]
            for (k, v) in inv {
                if let n = v as? NSNumber { mapped[k] = n.intValue }
            }
            player.inventory = mapped
        }
        if let hb = obj["hotbar"] as? [String] {
            player.hotbar = hb.map { $0.isEmpty ? nil : $0 }
        }
        if let i = obj["hotbarIndex"] as? NSNumber { player.hotbarIndex = i.intValue }
        if let w = obj["wave"] as? NSNumber { horde.wave = w.intValue }
        world.ensureAround(playerX: player.position.x, playerZ: player.position.z)
        world.rebuildDirtyMeshes(into: chunkRoot)
        unstickPlayer()
        toast("Save restored.")
    }
}

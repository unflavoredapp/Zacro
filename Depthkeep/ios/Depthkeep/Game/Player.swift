import Foundation
import simd

/// Port of `web/js/player.js` — movement, look, dig/place, inventory.
final class Player {
    var position = SIMD3<Float>(0.5, Float(World.surfaceBase + 2), 0.5)
    var velocity = SIMD3<Float>(0, 0, 0)
    var yaw: Float = 0
    var pitch: Float = 0
    var onGround = false
    var health: Float = 100
    var maxHealth: Float = 100
    var hunger: Float = 100
    var inventory: [String: Int] = [
        "plank": 32,
        "brick": 16,
        "wood": 8,
        "dirt": 16,
        "stone": 12,
        "pick_wood": 1,
        "sword_wood": 1,
        "ammo": 40,
        "lantern": 2,
    ]
    var hotbar: [String?] = ["pick_wood", "sword_wood", "plank", "brick", "lantern", "dirt", "stone", "wood"]
    var hotbarIndex = 0
    var digProgress: Float = 0
    var digTarget: SIMD3<Int>?
    var reach: Float = 5.5

    var eyePosition: SIMD3<Float> {
        position + SIMD3(0, 1.62, 0)
    }

    /// Matches web `player.js` / Three.js YXZ camera (look down −Z at yaw 0).
    var lookDirection: SIMD3<Float> {
        let cp = cos(pitch)
        return simd_normalize(SIMD3(
            -sin(yaw) * cp,
            sin(pitch),
            -cos(yaw) * cp
        ))
    }

    var selectedKey: String? {
        guard hotbarIndex >= 0, hotbarIndex < hotbar.count else { return nil }
        return hotbar[hotbarIndex]
    }

    var selectedItem: ItemDef? {
        guard let key = selectedKey else { return nil }
        return ItemCatalog.items[key]
    }

    func addItem(_ key: String, count: Int = 1) {
        inventory[key, default: 0] += count
        if let slot = hotbar.firstIndex(where: { $0 == nil }), inventory[key, default: 0] > 0 {
            if !hotbar.contains(where: { $0 == key }) {
                hotbar[slot] = key
            }
        }
    }

    @discardableResult
    func takeItem(_ key: String, count: Int = 1) -> Bool {
        guard inventory[key, default: 0] >= count else { return false }
        inventory[key, default: 0] -= count
        if inventory[key, default: 0] <= 0 {
            inventory[key] = nil
            for i in 0..<hotbar.count where hotbar[i] == key {
                hotbar[i] = nil
            }
        }
        return true
    }

    func updateMovement(dt: Float, input: MoveInput, world: World) {
        let speed: Float = input.sprint ? 6.2 : 4.2
        // Same basis as web `player.js` (forward / right relative to yaw)
        let forward = SIMD3(-sin(yaw), 0, -cos(yaw))
        let right = SIMD3(cos(yaw), 0, -sin(yaw))
        var wish = SIMD3<Float>(0, 0, 0)
        if input.forward { wish += forward }
        if input.back { wish -= forward }
        if input.left { wish -= right }
        if input.right { wish += right }
        if simd_length(wish) > 0.001 {
            wish = simd_normalize(wish) * speed
        }
        velocity.x = wish.x
        velocity.z = wish.z

        if input.jump && onGround {
            velocity.y = 8.2
            onGround = false
        }
        velocity.y -= 22 * dt

        tryMove(dt: dt, world: world)

        // Soft fall damage
        if onGround && velocity.y < -12 {
            health = max(0, health - abs(velocity.y + 12) * 2)
        }
    }

    private func tryMove(dt: Float, world: World) {
        let next = position + velocity * dt
        // X
        if !collides(at: SIMD3(next.x, position.y, position.z), world: world) {
            position.x = next.x
        } else {
            velocity.x = 0
        }
        // Z
        if !collides(at: SIMD3(position.x, position.y, next.z), world: world) {
            position.z = next.z
        } else {
            velocity.z = 0
        }
        // Y
        if !collides(at: SIMD3(position.x, next.y, position.z), world: world) {
            position.y = next.y
            onGround = false
        } else {
            if velocity.y < 0 { onGround = true }
            velocity.y = 0
        }
        if position.y < 1 { position.y = Float(world.heightAt(x: Int(position.x), z: Int(position.z)) + 2) }
    }

    private func collides(at p: SIMD3<Float>, world: World) -> Bool {
        let r: Float = 0.3
        let h: Float = 1.7
        let minX = Int(floor(p.x - r))
        let maxX = Int(floor(p.x + r))
        let minY = Int(floor(p.y))
        let maxY = Int(floor(p.y + h))
        let minZ = Int(floor(p.z - r))
        let maxZ = Int(floor(p.z + r))
        for y in minY...maxY {
            for z in minZ...maxZ {
                for x in minX...maxX {
                    if world.isSolid(x: x, y: y, z: z) { return true }
                }
            }
        }
        return false
    }

    /// Screen-space delta in points (finger right/down = positive), same as web `lookDelta`.
    func applyLook(dx: Float, dy: Float) {
        yaw -= dx
        pitch -= dy
        pitch = max(-1.4, min(1.4, pitch))
    }

    struct MoveInput {
        var forward = false
        var back = false
        var left = false
        var right = false
        var jump = false
        var sprint = false
    }
}

import Foundation
import UIKit
import SceneKit
import simd

/// Port of `web/js/zombies.js` — night horde AI.
final class Zombie {
    var position: SIMD3<Float>
    var health: Float
    var maxHealth: Float
    var speed: Float
    var damage: Float
    var node: SCNNode
    var attackCooldown: Float = 0
    var alive = true

    init(at position: SIMD3<Float>, health: Float = 40, speed: Float = 2.4, damage: Float = 8) {
        self.position = position
        self.health = health
        self.maxHealth = health
        self.speed = speed
        self.damage = damage
        self.node = Zombie.makeMesh()
        self.node.position = SCNVector3(position.x, position.y, position.z)
    }

    private static func makeMesh() -> SCNNode {
        let root = SCNNode()
        let body = SCNBox(width: 0.55, height: 1.1, length: 0.35, chamferRadius: 0)
        let bodyMat = SCNMaterial()
        bodyMat.diffuse.contents = UIColor(rgb: 0x4a6b45)
        body.materials = [bodyMat]
        let bodyNode = SCNNode(geometry: body)
        bodyNode.position = SCNVector3(0, 0.85, 0)
        root.addChildNode(bodyNode)

        let head = SCNBox(width: 0.4, height: 0.4, length: 0.4, chamferRadius: 0)
        let headMat = SCNMaterial()
        headMat.diffuse.contents = UIColor(rgb: 0x6b8f5e)
        head.materials = [headMat]
        let headNode = SCNNode(geometry: head)
        headNode.position = SCNVector3(0, 1.55, 0)
        root.addChildNode(headNode)

        let eyeMat = SCNMaterial()
        eyeMat.diffuse.contents = UIColor(rgb: 0xc43b3b)
        eyeMat.emission.contents = UIColor(rgb: 0x881111)
        for sx in [-0.1, 0.1] as [Float] {
            let eye = SCNBox(width: 0.08, height: 0.08, length: 0.05, chamferRadius: 0)
            eye.materials = [eyeMat]
            let n = SCNNode(geometry: eye)
            n.position = SCNVector3(sx, 1.58, 0.2)
            root.addChildNode(n)
        }
        return root
    }

    func update(dt: Float, player: Player, world: World) {
        guard alive else { return }
        attackCooldown = max(0, attackCooldown - dt)
        let toPlayer = player.position - position
        let dist = simd_length(toPlayer)
        if dist > 0.2 {
            let dir = simd_normalize(SIMD3(toPlayer.x, 0, toPlayer.z))
            let next = position + dir * speed * dt
            let bx = Int(floor(next.x))
            let bz = Int(floor(next.z))
            let ground = world.heightAt(x: bx, z: bz)
            // Step up one block if needed
            if world.isSolid(x: bx, y: Int(floor(position.y)) + 1, z: bz) {
                // blocked
            } else {
                position.x = next.x
                position.z = next.z
            }
            position.y = Float(ground + 1)
            let yaw = atan2(dir.x, -dir.z)
            node.eulerAngles.y = yaw
        }
        if dist < 1.3 && attackCooldown <= 0 {
            player.health = max(0, player.health - damage)
            attackCooldown = 1.1
        }
        node.position = SCNVector3(position.x, position.y, position.z)
    }

    @discardableResult
    func hurt(_ amount: Float) -> Bool {
        health -= amount
        if health <= 0 {
            alive = false
            node.removeFromParentNode()
            return true
        }
        return false
    }
}

final class HordeSystem {
    private(set) var zombies: [Zombie] = []
    var nightSpawnTimer: Float = 0
    var wave: Int = 0

    func clear(from root: SCNNode) {
        for z in zombies { z.node.removeFromParentNode() }
        zombies.removeAll()
    }

    func update(dt: Float, isNight: Bool, player: Player, world: World, root: SCNNode) {
        if isNight {
            nightSpawnTimer -= dt
            if nightSpawnTimer <= 0 && zombies.count < 8 + wave {
                spawnNear(player: player, world: world, root: root)
                nightSpawnTimer = max(2.5, 6 - Float(wave) * 0.3)
            }
        } else {
            // Day: zombies burn slowly
            for z in zombies {
                _ = z.hurt(4 * dt)
            }
            nightSpawnTimer = 1.5
        }

        for z in zombies {
            z.update(dt: dt, player: player, world: world)
        }
        zombies.removeAll { !$0.alive }
    }

    private func spawnNear(player: Player, world: World, root: SCNNode) {
        let angle = Float.random(in: 0...(2 * .pi))
        let dist = Float.random(in: 14...22)
        let x = player.position.x + cos(angle) * dist
        let z = player.position.z + sin(angle) * dist
        let y = Float(world.heightAt(x: Int(x), z: Int(z)) + 1)
        let hp = 35 + Float(wave) * 5
        let zom = Zombie(at: SIMD3(x, y, z), health: hp, speed: 2.1 + Float(wave) * 0.05, damage: 7 + Float(wave) * 0.4)
        root.addChildNode(zom.node)
        zombies.append(zom)
    }

    func damageNearest(from origin: SIMD3<Float>, direction: SIMD3<Float>, range: Float, damage: Float) -> Bool {
        var best: (Zombie, Float)?
        for z in zombies where z.alive {
            let to = z.position + SIMD3(0, 1, 0) - origin
            let dist = simd_length(to)
            guard dist < range else { continue }
            let dir = simd_normalize(to)
            let dot = simd_dot(dir, direction)
            if dot > 0.85 {
                if best == nil || dist < best!.1 {
                    best = (z, dist)
                }
            }
        }
        if let (z, _) = best {
            if z.hurt(damage) {
                wave = max(wave, wave) // keep wave
            }
            return true
        }
        return false
    }
}

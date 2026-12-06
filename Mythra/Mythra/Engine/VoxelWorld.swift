import Foundation
import SceneKit

final class VoxelWorld {
    let seed: Int
    private var chunks: [ChunkCoord: Chunk] = [:]
    let rootNode = SCNNode()
    var viewDistanceChunks = 3

    init(seed: Int = 42) {
        self.seed = seed
        rootNode.name = "world"
    }

    func chunkCoord(forWorldX x: Int, z: Int) -> ChunkCoord {
        let cx = Int(floor(Double(x) / Double(Chunk.size)))
        let cz = Int(floor(Double(z) / Double(Chunk.size)))
        return ChunkCoord(x: cx, z: cz)
    }

    func ensureChunk(_ coord: ChunkCoord) -> Chunk {
        if let existing = chunks[coord] { return existing }
        let chunk = Chunk(coord: coord)
        generateTerrain(into: chunk)
        chunks[coord] = chunk
        return chunk
    }

    func block(at x: Int, y: Int, z: Int) -> BlockType {
        guard y >= 0 && y < Chunk.height else { return .air }
        let coord = chunkCoord(forWorldX: x, z: z)
        guard let chunk = chunks[coord] else { return .air }
        let lx = ((x % Chunk.size) + Chunk.size) % Chunk.size
        let lz = ((z % Chunk.size) + Chunk.size) % Chunk.size
        return chunk.block(at: lx, y: y, z: lz)
    }

    @discardableResult
    func setBlock(_ type: BlockType, at x: Int, y: Int, z: Int) -> Bool {
        guard y > 0 && y < Chunk.height - 1 else { return false }
        let coord = chunkCoord(forWorldX: x, z: z)
        let chunk = ensureChunk(coord)
        let lx = ((x % Chunk.size) + Chunk.size) % Chunk.size
        let lz = ((z % Chunk.size) + Chunk.size) % Chunk.size
        if chunk.block(at: lx, y: y, z: lz) == .bedrock { return false }
        chunk.setBlock(type, at: lx, y: y, z: lz)
        rebuildChunk(coord)
        // Neighbor seams
        if lx == 0 { rebuildChunk(ChunkCoord(x: coord.x - 1, z: coord.z)) }
        if lx == Chunk.size - 1 { rebuildChunk(ChunkCoord(x: coord.x + 1, z: coord.z)) }
        if lz == 0 { rebuildChunk(ChunkCoord(x: coord.x, z: coord.z - 1)) }
        if lz == Chunk.size - 1 { rebuildChunk(ChunkCoord(x: coord.x, z: coord.z + 1)) }
        return true
    }

    func updateAround(playerX: Float, playerZ: Float) {
        let pcx = Int(floor(playerX / Float(Chunk.size)))
        let pcz = Int(floor(playerZ / Float(Chunk.size)))
        var needed = Set<ChunkCoord>()
        for dz in -viewDistanceChunks...viewDistanceChunks {
            for dx in -viewDistanceChunks...viewDistanceChunks {
                needed.insert(ChunkCoord(x: pcx + dx, z: pcz + dz))
            }
        }
        for coord in needed {
            let chunk = ensureChunk(coord)
            if chunk.node == nil || chunk.isDirty {
                rebuildChunk(coord)
            }
        }
        for (coord, chunk) in chunks where !needed.contains(coord) {
            chunk.node?.removeFromParentNode()
            chunk.node = nil
        }
    }

    func rebuildChunk(_ coord: ChunkCoord) {
        let chunk = ensureChunk(coord)
        chunk.node?.removeFromParentNode()
        let node = MeshBuilder.buildNode(for: chunk, world: self)
        chunk.node = node
        chunk.isDirty = false
        rootNode.addChildNode(node)
    }

    func surfaceHeight(at x: Int, z: Int) -> Int {
        for y in stride(from: Chunk.height - 1, through: 0, by: -1) {
            if block(at: x, y: y, z: z).isSolid { return y }
        }
        return 8
    }

    func raycast(origin: SCNVector3, direction: SCNVector3, maxDistance: Float = 8) -> (hit: SIMD3<Int>, place: SIMD3<Int>, type: BlockType)? {
        let ox = Float(origin.x)
        let oy = Float(origin.y)
        let oz = Float(origin.z)
        let len = sqrt(direction.x * direction.x + direction.y * direction.y + direction.z * direction.z)
        guard len > 0.0001 else { return nil }
        let dx = direction.x / len
        let dy = direction.y / len
        let dz = direction.z / len

        var lastAir = SIMD3(Int(floor(ox)), Int(floor(oy)), Int(floor(oz)))
        let steps = Int(maxDistance * 20)
        for i in 0...steps {
            let t = Float(i) / 20
            let x = Int(floor(ox + dx * t))
            let y = Int(floor(oy + dy * t))
            let z = Int(floor(oz + dz * t))
            let type = block(at: x, y: y, z: z)
            if type.isSolid {
                return (SIMD3(x, y, z), lastAir, type)
            }
            lastAir = SIMD3(x, y, z)
        }
        return nil
    }

    private func generateTerrain(into chunk: Chunk) {
        let origin = chunk.worldOrigin()
        for z in 0..<Chunk.size {
            for x in 0..<Chunk.size {
                let wx = Int(origin.x) + x
                let wz = Int(origin.z) + z
                let n = Noise.fbm(Float(wx) * 0.03, Float(wz) * 0.03, seed: seed)
                let height = Int(10 + n * 14)
                let desert = Noise.fbm(Float(wx) * 0.01 + 40, Float(wz) * 0.01 + 40, seed: seed &+ 7) > 0.62

                for y in 0..<Chunk.height {
                    var type: BlockType = .air
                    if y == 0 {
                        type = .bedrock
                    } else if y < height - 4 {
                        type = .stone
                        if Noise.hash(wx &+ y &* 3, wz, seed: seed) < 0.02 { type = .iron }
                        if Noise.hash(wx, wz &+ y &* 5, seed: seed &+ 3) < 0.008 { type = .gold }
                    } else if y < height {
                        if desert {
                            type = y == height - 1 ? .sand : .sand
                        } else {
                            type = y == height - 1 ? .grass : .dirt
                        }
                    }
                    if type == .stone && y > 2 && y < 8 && Noise.hash(wx, wz &+ y, seed: seed &+ 99) < 0.015 {
                        type = .hellstone
                    }
                    chunk.setBlock(type, at: x, y: y, z: z)
                }

                // Trees
                if !desert, height > 8, Noise.hash(wx, wz, seed: seed &+ 21) < 0.03 {
                    let trunkH = 3 + Int(Noise.hash(wx, wz, seed: seed &+ 22) * 3)
                    for ty in 0..<trunkH {
                        chunk.setBlock(.wood, at: x, y: height + ty, z: z)
                    }
                    let top = height + trunkH
                    for ly in -1...1 {
                        for lz in -1...1 {
                            for lx in -1...1 {
                                let ax = x + lx
                                let az = z + lz
                                let ay = top + ly
                                if chunk.inBounds(ax, ay, az), chunk.block(at: ax, y: ay, z: az) == .air {
                                    chunk.setBlock(.leaves, at: ax, y: ay, z: az)
                                }
                            }
                        }
                    }
                }

                // Occasional loot
                if Noise.hash(wx, wz, seed: seed &+ 55) < 0.004, height + 1 < Chunk.height {
                    let lootType: BlockType = Noise.hash(wx, wz, seed: seed &+ 56) < 0.5 ? .loot : .luckyLoot
                    chunk.setBlock(lootType, at: x, y: height, z: z)
                }
            }
        }
        chunk.isDirty = true
    }
}

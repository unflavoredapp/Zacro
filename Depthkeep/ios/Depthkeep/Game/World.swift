import Foundation
import SceneKit
import UIKit

/// Port of `web/js/world.js` — chunked voxel storage + SceneKit mesh rebuild.
final class World {
    static let chunkSize = 16
    static let worldHeight = 40
    static let loadRadius = 3
    static let surfaceBase = 18

    let seed: UInt32
    private let noise: ValueNoise
    private(set) var chunks: [ChunkKey: Chunk] = [:]
    private(set) var keepCore = SIMD3<Int>(0, World.surfaceBase, 0)

    init(seed: UInt32 = UInt32.random(in: 1...UInt32.max)) {
        self.seed = seed
        self.noise = ValueNoise(seed: seed)
    }

    struct ChunkKey: Hashable {
        let cx: Int
        let cz: Int
    }

    final class Chunk {
        let cx: Int
        let cz: Int
        var blocks: [UInt16]
        var dirty = true
        var node: SCNNode?

        init(cx: Int, cz: Int) {
            self.cx = cx
            self.cz = cz
            self.blocks = [UInt16](repeating: 0, count: World.chunkSize * World.worldHeight * World.chunkSize)
        }

        @inline(__always)
        func index(_ lx: Int, _ y: Int, _ lz: Int) -> Int {
            lx + World.chunkSize * (y + World.worldHeight * lz)
        }

        func get(_ lx: Int, _ y: Int, _ lz: Int) -> BlockID {
            guard lx >= 0, lx < World.chunkSize, lz >= 0, lz < World.chunkSize, y >= 0, y < World.worldHeight else { return .air }
            return BlockID(rawValue: blocks[index(lx, y, lz)]) ?? .air
        }

        func set(_ lx: Int, _ y: Int, _ lz: Int, _ id: BlockID) {
            guard lx >= 0, lx < World.chunkSize, lz >= 0, lz < World.chunkSize, y >= 0, y < World.worldHeight else { return }
            blocks[index(lx, y, lz)] = id.rawValue
            dirty = true
        }
    }

    func chunkKey(x: Int, z: Int) -> ChunkKey {
        ChunkKey(cx: floorDiv(x, World.chunkSize), cz: floorDiv(z, World.chunkSize))
    }

    func getBlock(x: Int, y: Int, z: Int) -> BlockID {
        guard y >= 0, y < World.worldHeight else { return .air }
        let key = chunkKey(x: x, z: z)
        guard let chunk = chunks[key] else { return .air }
        let lx = x - key.cx * World.chunkSize
        let lz = z - key.cz * World.chunkSize
        return chunk.get(lx, y, lz)
    }

    @discardableResult
    func setBlock(x: Int, y: Int, z: Int, id: BlockID) -> Bool {
        guard y >= 0, y < World.worldHeight else { return false }
        ensureChunk(cx: floorDiv(x, World.chunkSize), cz: floorDiv(z, World.chunkSize))
        let key = chunkKey(x: x, z: z)
        guard let chunk = chunks[key] else { return false }
        let lx = x - key.cx * World.chunkSize
        let lz = z - key.cz * World.chunkSize
        if chunk.get(lx, y, lz) == .bedrock && id != .bedrock { return false }
        chunk.set(lx, y, lz, id)
        // Neighbor chunks may need remesh for shared faces
        if lx == 0 { markDirty(cx: key.cx - 1, cz: key.cz) }
        if lx == World.chunkSize - 1 { markDirty(cx: key.cx + 1, cz: key.cz) }
        if lz == 0 { markDirty(cx: key.cx, cz: key.cz - 1) }
        if lz == World.chunkSize - 1 { markDirty(cx: key.cx, cz: key.cz + 1) }
        return true
    }

    private func markDirty(cx: Int, cz: Int) {
        chunks[ChunkKey(cx: cx, cz: cz)]?.dirty = true
    }

    func isSolid(x: Int, y: Int, z: Int) -> Bool {
        BlockCatalog.isSolid(getBlock(x: x, y: y, z: z))
    }

    func heightAt(x: Int, z: Int) -> Int {
        for y in stride(from: World.worldHeight - 1, through: 0, by: -1) {
            if isSolid(x: x, y: y, z: z) { return y }
        }
        return 0
    }

    func clearAllChunks() {
        for (_, chunk) in chunks {
            chunk.node?.removeFromParentNode()
        }
        chunks.removeAll()
        keepPlaced = false
    }

    func ensureAround(playerX: Float, playerZ: Float) {
        let pcx = floorDiv(Int(floor(playerX)), World.chunkSize)
        let pcz = floorDiv(Int(floor(playerZ)), World.chunkSize)
        var needed = Set<ChunkKey>()
        for dz in -World.loadRadius...World.loadRadius {
            for dx in -World.loadRadius...World.loadRadius {
                needed.insert(ChunkKey(cx: pcx + dx, cz: pcz + dz))
            }
        }
        for key in needed where chunks[key] == nil {
            generateChunk(cx: key.cx, cz: key.cz)
        }
        // After origin chunk exists, stamp the keep once using world coords
        if chunks[ChunkKey(cx: 0, cz: 0)] != nil, !keepPlaced {
            placeKeepWorld()
            keepPlaced = true
        }
        for key in Array(chunks.keys) where !needed.contains(key) {
            chunks[key]?.node?.removeFromParentNode()
            chunks.removeValue(forKey: key)
        }
    }

    private var keepPlaced = false

    func ensureChunk(cx: Int, cz: Int) {
        let key = ChunkKey(cx: cx, cz: cz)
        if chunks[key] == nil {
            generateChunk(cx: cx, cz: cz)
        }
    }

    private func generateChunk(cx: Int, cz: Int) {
        let chunk = Chunk(cx: cx, cz: cz)
        let ox = cx * World.chunkSize
        let oz = cz * World.chunkSize

        for lz in 0..<World.chunkSize {
            for lx in 0..<World.chunkSize {
                let wx = ox + lx
                let wz = oz + lz
                let n = noise.fbm(Float(wx) * 0.03, Float(wz) * 0.03, octaves: 4)
                let h = Int(Float(World.surfaceBase) + n * 6)
                for y in 0..<World.worldHeight {
                    var id: BlockID = .air
                    if y == 0 {
                        id = .bedrock
                    } else if y < h - 4 {
                        let ore = noise.noise2D(Float(wx) * 0.2 + Float(y), Float(wz) * 0.2)
                        if ore > 0.92 { id = .gold }
                        else if ore > 0.86 { id = .iron }
                        else if ore > 0.78 { id = .coal }
                        else { id = .stone }
                    } else if y < h {
                        id = .dirt
                    } else if y == h {
                        id = .grass
                    }
                    chunk.set(lx, y, lz, id)
                }

                // Trees — keep courtyard clear
                let nearKeep = abs(wx) <= 6 && abs(wz) <= 6
                let treeChance = noise.noise2D(Float(wx) * 0.7 + 9, Float(wz) * 0.7 + 3)
                if !nearKeep && treeChance > 0.88 {
                    let trunkH = 3 + Int(treeChance * 3)
                    for t in 1...trunkH {
                        if h + t < World.worldHeight {
                            chunk.set(lx, h + t, lz, .wood)
                        }
                    }
                    let top = h + trunkH
                    for dy in -1...1 {
                        for dz in -1...1 {
                            for dx in -1...1 {
                                if abs(dx) + abs(dy) + abs(dz) == 0 { continue }
                                let tx = lx + dx
                                let tz = lz + dz
                                let ty = top + dy
                                if tx >= 0, tx < World.chunkSize, tz >= 0, tz < World.chunkSize, ty >= 0, ty < World.worldHeight {
                                    if chunk.get(tx, ty, tz) == .air {
                                        chunk.set(tx, ty, tz, .leaves)
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        chunks[ChunkKey(cx: cx, cz: cz)] = chunk
    }

    /// Courtyard keep centered on origin, stamped in world space across chunks.
    private func placeKeepWorld() {
        // Flatten a pad around origin to a consistent floor height
        let cy = World.surfaceBase
        keepCore = SIMD3(0, cy, 0)
        for z in -5...5 {
            for x in -5...5 {
                // Clear above pad, fill floor
                for y in (cy + 1)..<min(cy + 8, World.worldHeight) {
                    setBlock(x: x, y: y, z: z, id: .air)
                }
                for y in 1...cy {
                    if y == cy {
                        setBlock(x: x, y: y, z: z, id: .plank)
                    } else if y > cy - 3 {
                        setBlock(x: x, y: y, z: z, id: .dirt)
                    }
                }
            }
        }
        // Walls
        for z in -5...5 {
            for x in -5...5 {
                let edge = abs(x) == 5 || abs(z) == 5
                guard edge else { continue }
                for y in 1...3 {
                    setBlock(x: x, y: cy + y, z: z, id: .brick)
                }
                // Crenellations
                if (x + z) % 2 == 0 {
                    setBlock(x: x, y: cy + 4, z: z, id: .brick)
                }
            }
        }
        // South gate (positive Z)
        for y in 1...2 {
            for x in -1...1 {
                setBlock(x: x, y: cy + y, z: 5, id: .air)
            }
        }
        setBlock(x: 0, y: cy + 1, z: 0, id: .lantern)
        setBlock(x: -3, y: cy + 1, z: -3, id: .loot)
    }

    // MARK: - Meshing

    func rebuildDirtyMeshes(into root: SCNNode) {
        for (_, chunk) in chunks where chunk.dirty {
            chunk.node?.removeFromParentNode()
            let node = buildMesh(for: chunk)
            node.position = SCNVector3(Float(chunk.cx * World.chunkSize), 0, Float(chunk.cz * World.chunkSize))
            root.addChildNode(node)
            chunk.node = node
            chunk.dirty = false
        }
    }

    private func buildMesh(for chunk: Chunk) -> SCNNode {
        var positions: [Float] = []
        var normals: [Float] = []
        var colors: [Float] = []
        var indices: [UInt32] = []

        let faces: [(Int, Int, Int, Float, Float, Float, Float)] = [
            // dx,dy,dz, nx,ny,nz, shade
            (0, 1, 0, 0, 1, 0, 1.0),
            (0, -1, 0, 0, -1, 0, 0.45),
            (1, 0, 0, 1, 0, 0, 0.78),
            (-1, 0, 0, -1, 0, 0, 0.72),
            (0, 0, 1, 0, 0, 1, 0.88),
            (0, 0, -1, 0, 0, -1, 0.82),
        ]

        for lz in 0..<World.chunkSize {
            for y in 0..<World.worldHeight {
                for lx in 0..<World.chunkSize {
                    let id = chunk.get(lx, y, lz)
                    guard id != .air, let def = BlockCatalog.def(id) else { continue }
                    for face in faces {
                        let nx = lx + face.0
                        let ny = y + face.1
                        let nz = lz + face.2
                        let neighbor: BlockID
                        if nx >= 0, nx < World.chunkSize, nz >= 0, nz < World.chunkSize, ny >= 0, ny < World.worldHeight {
                            neighbor = chunk.get(nx, ny, nz)
                        } else {
                            neighbor = getBlock(
                                x: chunk.cx * World.chunkSize + nx,
                                y: ny,
                                z: chunk.cz * World.chunkSize + nz
                            )
                        }
                        if BlockCatalog.isOpaque(neighbor) { continue }

                        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
                        def.color.getRed(&r, green: &g, blue: &b, alpha: &a)
                        // Checker variation for terrain readability
                        let checker = ((lx + y + lz) & 1) == 0 ? 1.0 : 0.92
                        let shade = face.6 * Float(checker)
                        if id == .glass { a = 0.4 }
                        else if id == .leaves { a = 0.85 }
                        else { a = 1 }

                        let verts = faceVertices(
                            x: Float(lx), y: Float(y), z: Float(lz),
                            nx: face.3, ny: face.4, nz: face.5
                        )
                        let base = UInt32(positions.count / 3)
                        for v in verts {
                            positions.append(contentsOf: [v.0, v.1, v.2])
                            normals.append(contentsOf: [face.3, face.4, face.5])
                            colors.append(contentsOf: [
                                Float(r) * shade,
                                Float(g) * shade,
                                Float(b) * shade,
                                Float(a),
                            ])
                        }
                        indices.append(contentsOf: [base, base + 1, base + 2, base, base + 2, base + 3])
                    }
                }
            }
        }

        let node = SCNNode()
        guard !positions.isEmpty else { return node }

        let posData = Data(bytes: positions, count: positions.count * MemoryLayout<Float>.size)
        let nrmData = Data(bytes: normals, count: normals.count * MemoryLayout<Float>.size)
        let colData = Data(bytes: colors, count: colors.count * MemoryLayout<Float>.size)
        let src = SCNGeometrySource(
            data: posData, semantic: .vertex, vectorCount: positions.count / 3,
            usesFloatComponents: true, componentsPerVector: 3, bytesPerComponent: MemoryLayout<Float>.size,
            dataOffset: 0, dataStride: MemoryLayout<Float>.size * 3
        )
        let nrm = SCNGeometrySource(
            data: nrmData, semantic: .normal, vectorCount: normals.count / 3,
            usesFloatComponents: true, componentsPerVector: 3, bytesPerComponent: MemoryLayout<Float>.size,
            dataOffset: 0, dataStride: MemoryLayout<Float>.size * 3
        )
        let col = SCNGeometrySource(
            data: colData, semantic: .color, vectorCount: colors.count / 4,
            usesFloatComponents: true, componentsPerVector: 4, bytesPerComponent: MemoryLayout<Float>.size,
            dataOffset: 0, dataStride: MemoryLayout<Float>.size * 4
        )
        let indexData = Data(bytes: indices, count: indices.count * MemoryLayout<UInt32>.size)
        let element = SCNGeometryElement(
            data: indexData, primitiveType: .triangles,
            primitiveCount: indices.count / 3, bytesPerIndex: MemoryLayout<UInt32>.size
        )
        let geo = SCNGeometry(sources: [src, nrm, col], elements: [element])
        let mat = SCNMaterial()
        mat.lightingModel = .blinn
        mat.isDoubleSided = false
        mat.diffuse.contents = UIColor.white
        mat.transparencyMode = .aOne
        geo.materials = [mat]
        node.geometry = geo
        return node
    }

    private func faceVertices(x: Float, y: Float, z: Float, nx: Float, ny: Float, nz: Float) -> [(Float, Float, Float)] {
        let x0 = x, x1 = x + 1
        let y0 = y, y1 = y + 1
        let z0 = z, z1 = z + 1
        if ny > 0.5 {
            return [(x0, y1, z0), (x0, y1, z1), (x1, y1, z1), (x1, y1, z0)]
        }
        if ny < -0.5 {
            return [(x0, y0, z1), (x0, y0, z0), (x1, y0, z0), (x1, y0, z1)]
        }
        if nx > 0.5 {
            return [(x1, y0, z0), (x1, y1, z0), (x1, y1, z1), (x1, y0, z1)]
        }
        if nx < -0.5 {
            return [(x0, y0, z1), (x0, y1, z1), (x0, y1, z0), (x0, y0, z0)]
        }
        if nz > 0.5 {
            return [(x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)]
        }
        return [(x1, y0, z0), (x0, y0, z0), (x0, y1, z0), (x1, y1, z0)]
    }

    // MARK: - Raycast

    struct Hit {
        let x: Int, y: Int, z: Int
        let nx: Int, ny: Int, nz: Int
        let distance: Float
    }

    func raycast(origin: SIMD3<Float>, direction: SIMD3<Float>, maxDist: Float = 6) -> Hit? {
        let step: Float = 0.05
        var t: Float = 0
        var lastAir = origin
        while t < maxDist {
            let p = origin + direction * t
            let bx = Int(floor(p.x))
            let by = Int(floor(p.y))
            let bz = Int(floor(p.z))
            if isSolid(x: bx, y: by, z: bz) {
                let dx = Int(floor(lastAir.x)) - bx
                let dy = Int(floor(lastAir.y)) - by
                let dz = Int(floor(lastAir.z)) - bz
                let snx = abs(dx) >= abs(dy) && abs(dx) >= abs(dz) ? (dx >= 0 ? 1 : -1) : 0
                let sny = abs(dy) > abs(dx) && abs(dy) >= abs(dz) ? (dy >= 0 ? 1 : -1) : 0
                let snz = snx == 0 && sny == 0 ? (dz >= 0 ? 1 : -1) : 0
                return Hit(x: bx, y: by, z: bz, nx: snx, ny: sny, nz: snz, distance: t)
            }
            lastAir = p
            t += step
        }
        return nil
    }
}

@inline(__always)
func floorDiv(_ a: Int, _ b: Int) -> Int {
    if a >= 0 { return a / b }
    return (a - b + 1) / b
}

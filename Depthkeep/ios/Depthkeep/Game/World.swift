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
        if id != .air, getBlock(x: x, y: y, z: z) == .bedrock { return false }
        ensureChunk(cx: floorDiv(x, World.chunkSize), cz: floorDiv(z, World.chunkSize))
        let key = chunkKey(x: x, z: z)
        guard let chunk = chunks[key] else { return false }
        let lx = x - key.cx * World.chunkSize
        let lz = z - key.cz * World.chunkSize
        if chunk.get(lx, y, lz) == .bedrock && id != .bedrock { return false }
        chunk.set(lx, y, lz, id)
        return true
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
        for key in Array(chunks.keys) where !needed.contains(key) {
            chunks[key]?.node?.removeFromParentNode()
            chunks.removeValue(forKey: key)
        }
    }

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

                // Trees
                let treeChance = noise.noise2D(Float(wx) * 0.7 + 9, Float(wz) * 0.7 + 3)
                if treeChance > 0.86 && abs(wx) + abs(wz) > 8 {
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

        // Spawn keep courtyard near origin
        if cx == 0 && cz == 0 {
            placeKeep(in: chunk)
        }

        chunks[ChunkKey(cx: cx, cz: cz)] = chunk
    }

    private func placeKeep(in chunk: Chunk) {
        let cy = World.surfaceBase
        keepCore = SIMD3(0, cy, 0)
        for z in -4...4 {
            for x in -4...4 {
                let lx = x
                let lz = z
                if lx < 0 || lx >= World.chunkSize || lz < 0 || lz >= World.chunkSize { continue }
                chunk.set(lx, cy, lz, .plank)
                if abs(x) == 4 || abs(z) == 4 {
                    for y in 1...3 {
                        chunk.set(lx, cy + y, lz, .brick)
                    }
                }
            }
        }
        // Gate opening
        for y in 1...2 {
            chunk.set(0, cy + y, 4, .air)
            chunk.set(1, cy + y, 4, .air)
            chunk.set(-1, cy + y, 4, .air)
        }
        chunk.set(0, cy + 1, 0, .lantern)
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
        var positions: [SCNVector3] = []
        var normals: [SCNVector3] = []
        var colors: [SCNVector4] = []
        var indices: [Int32] = []

        let faces: [(Int, Int, Int, SCNVector3)] = [
            (0, 1, 0, SCNVector3(0, 1, 0)),   // +Y
            (0, -1, 0, SCNVector3(0, -1, 0)), // -Y
            (1, 0, 0, SCNVector3(1, 0, 0)),   // +X
            (-1, 0, 0, SCNVector3(-1, 0, 0)), // -X
            (0, 0, 1, SCNVector3(0, 0, 1)),   // +Z
            (0, 0, -1, SCNVector3(0, 0, -1)), // -Z
        ]

        for lz in 0..<World.chunkSize {
            for y in 0..<World.worldHeight {
                for lx in 0..<World.chunkSize {
                    let id = chunk.get(lx, y, lz)
                    guard id != .air, let def = BlockCatalog.def(id) else { continue }
                    let wx = lx
                    let wy = y
                    let wz = lz
                    for face in faces {
                        let nx = wx + face.0
                        let ny = wy + face.1
                        let nz = wz + face.2
                        let neighbor: BlockID
                        if nx >= 0, nx < World.chunkSize, nz >= 0, nz < World.chunkSize, ny >= 0, ny < World.worldHeight {
                            neighbor = chunk.get(nx, ny, nz)
                        } else {
                            let gx = chunk.cx * World.chunkSize + nx
                            let gz = chunk.cz * World.chunkSize + nz
                            neighbor = getBlock(x: gx, y: ny, z: gz)
                        }
                        if BlockCatalog.isOpaque(neighbor) { continue }
                        if neighbor != .air && BlockCatalog.isSolid(neighbor) && BlockCatalog.isOpaque(neighbor) { continue }
                        if neighbor == id && id == .leaves { continue }

                        let shade: Float
                        switch (face.0, face.1, face.2) {
                        case (0, 1, 0): shade = 1.0
                        case (0, -1, 0): shade = 0.45
                        case (1, 0, 0), (-1, 0, 0): shade = 0.75
                        default: shade = 0.85
                        }
                        let c = def.color
                        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
                        c.getRed(&r, green: &g, blue: &b, alpha: &a)
                        if id == .glass { a = 0.45 }
                        let color = SCNVector4(Float(r) * shade, Float(g) * shade, Float(b) * shade, Float(a))

                        let verts = faceVertices(x: Float(wx), y: Float(wy), z: Float(wz), normal: face.3)
                        let base = Int32(positions.count)
                        positions.append(contentsOf: verts)
                        normals.append(contentsOf: Array(repeating: face.3, count: 4))
                        colors.append(contentsOf: Array(repeating: color, count: 4))
                        indices.append(contentsOf: [base, base + 1, base + 2, base, base + 2, base + 3])
                    }
                }
            }
        }

        let node = SCNNode()
        guard !positions.isEmpty else { return node }

        let src = SCNGeometrySource(vertices: positions)
        let nrm = SCNGeometrySource(normals: normals)
        let colData = Data(bytes: colors, count: colors.count * MemoryLayout<SCNVector4>.size)
        let col = SCNGeometrySource(
            data: colData,
            semantic: .color,
            vectorCount: colors.count,
            usesFloatComponents: true,
            componentsPerVector: 4,
            bytesPerComponent: MemoryLayout<Float>.size,
            dataOffset: 0,
            dataStride: MemoryLayout<SCNVector4>.size
        )
        let element = SCNGeometryElement(indices: indices, primitiveType: .triangles)
        let geo = SCNGeometry(sources: [src, nrm, col], elements: [element])
        let mat = SCNMaterial()
        mat.lightingModel = .lambert
        mat.isDoubleSided = false
        mat.transparencyMode = .aOne
        geo.materials = [mat]
        node.geometry = geo
        return node
    }

    private func faceVertices(x: Float, y: Float, z: Float, normal: SCNVector3) -> [SCNVector3] {
        let x0 = x, x1 = x + 1
        let y0 = y, y1 = y + 1
        let z0 = z, z1 = z + 1
        if normal.y > 0.5 {
            return [SCNVector3(x0, y1, z0), SCNVector3(x0, y1, z1), SCNVector3(x1, y1, z1), SCNVector3(x1, y1, z0)]
        }
        if normal.y < -0.5 {
            return [SCNVector3(x0, y0, z1), SCNVector3(x0, y0, z0), SCNVector3(x1, y0, z0), SCNVector3(x1, y0, z1)]
        }
        if normal.x > 0.5 {
            return [SCNVector3(x1, y0, z0), SCNVector3(x1, y1, z0), SCNVector3(x1, y1, z1), SCNVector3(x1, y0, z1)]
        }
        if normal.x < -0.5 {
            return [SCNVector3(x0, y0, z1), SCNVector3(x0, y1, z1), SCNVector3(x0, y1, z0), SCNVector3(x0, y0, z0)]
        }
        if normal.z > 0.5 {
            return [SCNVector3(x0, y0, z1), SCNVector3(x1, y0, z1), SCNVector3(x1, y1, z1), SCNVector3(x0, y1, z1)]
        }
        return [SCNVector3(x1, y0, z0), SCNVector3(x0, y0, z0), SCNVector3(x0, y1, z0), SCNVector3(x1, y1, z0)]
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
                let nx = Int(floor(lastAir.x)) - bx
                let ny = Int(floor(lastAir.y)) - by
                let nz = Int(floor(lastAir.z)) - bz
                let snx = abs(nx) >= abs(ny) && abs(nx) >= abs(nz) ? (nx > 0 ? 1 : -1) : 0
                let sny = abs(ny) > abs(nx) && abs(ny) >= abs(nz) ? (ny > 0 ? 1 : -1) : 0
                let snz = snx == 0 && sny == 0 ? (nz >= 0 ? 1 : -1) : 0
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

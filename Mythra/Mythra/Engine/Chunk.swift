import Foundation
import SceneKit

struct ChunkCoord: Hashable, Codable {
    var x: Int
    var z: Int
}

final class Chunk {
    static let size = 16
    static let height = 48

    let coord: ChunkCoord
    private(set) var blocks: [BlockType]
    var node: SCNNode?
    var isDirty = true

    init(coord: ChunkCoord) {
        self.coord = coord
        self.blocks = Array(repeating: .air, count: Chunk.size * Chunk.height * Chunk.size)
    }

    private func index(_ x: Int, _ y: Int, _ z: Int) -> Int {
        (y * Chunk.size + z) * Chunk.size + x
    }

    func inBounds(_ x: Int, _ y: Int, _ z: Int) -> Bool {
        x >= 0 && x < Chunk.size && y >= 0 && y < Chunk.height && z >= 0 && z < Chunk.size
    }

    func block(at x: Int, y: Int, z: Int) -> BlockType {
        guard inBounds(x, y, z) else { return .air }
        return blocks[index(x, y, z)]
    }

    func setBlock(_ type: BlockType, at x: Int, y: Int, z: Int) {
        guard inBounds(x, y, z) else { return }
        blocks[index(x, y, z)] = type
        isDirty = true
    }

    func worldOrigin() -> SIMD3<Float> {
        SIMD3(Float(coord.x * Chunk.size), 0, Float(coord.z * Chunk.size))
    }
}

import SceneKit
import UIKit

enum MeshBuilder {
    private struct Face {
        let normal: SIMD3<Float>
        let corners: [SIMD3<Float>]
        let dx: Int
        let dy: Int
        let dz: Int
    }

    private static let faces: [Face] = [
        Face(normal: SIMD3(0, 1, 0), corners: [SIMD3(0,1,0), SIMD3(1,1,0), SIMD3(1,1,1), SIMD3(0,1,1)], dx: 0, dy: 1, dz: 0),
        Face(normal: SIMD3(0,-1,0), corners: [SIMD3(0,0,1), SIMD3(1,0,1), SIMD3(1,0,0), SIMD3(0,0,0)], dx: 0, dy: -1, dz: 0),
        Face(normal: SIMD3(0, 0, 1), corners: [SIMD3(0,0,1), SIMD3(0,1,1), SIMD3(1,1,1), SIMD3(1,0,1)], dx: 0, dy: 0, dz: 1),
        Face(normal: SIMD3(0, 0,-1), corners: [SIMD3(1,0,0), SIMD3(1,1,0), SIMD3(0,1,0), SIMD3(0,0,0)], dx: 0, dy: 0, dz: -1),
        Face(normal: SIMD3(1, 0, 0), corners: [SIMD3(1,0,1), SIMD3(1,1,1), SIMD3(1,1,0), SIMD3(1,0,0)], dx: 1, dy: 0, dz: 0),
        Face(normal: SIMD3(-1,0, 0), corners: [SIMD3(0,0,0), SIMD3(0,1,0), SIMD3(0,1,1), SIMD3(0,0,1)], dx: -1, dy: 0, dz: 0),
    ]

    static func buildNode(for chunk: Chunk, world: VoxelWorld) -> SCNNode {
        var positions: [SCNVector3] = []
        var normals: [SCNVector3] = []
        var colors: [Float] = []
        var indices: [UInt32] = []
        var vertexIndex: UInt32 = 0

        let origin = chunk.worldOrigin()

        for y in 0..<Chunk.height {
            for z in 0..<Chunk.size {
                for x in 0..<Chunk.size {
                    let type = chunk.block(at: x, y: y, z: z)
                    guard type.isSolid else { continue }

                    let wx = Int(origin.x) + x
                    let wz = Int(origin.z) + z

                    for face in faces {
                        let nx = x + face.dx
                        let ny = y + face.dy
                        let nz = z + face.dz
                        let neighbor: BlockType
                        if chunk.inBounds(nx, ny, nz) {
                            neighbor = chunk.block(at: nx, y: ny, z: nz)
                        } else {
                            neighbor = world.block(at: wx + face.dx, y: ny, z: wz + face.dz)
                        }
                        if neighbor.isSolid && !neighbor.isTransparent { continue }
                        if neighbor.isTransparent && type == neighbor { continue }

                        let shade: Float = face.dy == 1 ? 1.0 : (face.dy == -1 ? 0.55 : (abs(face.dx) == 1 ? 0.8 : 0.7))
                        let base = face.dy == 1 ? type.topColor : type.color
                        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
                        base.getRed(&r, green: &g, blue: &b, alpha: &a)
                        let rf = Float(r) * shade
                        let gf = Float(g) * shade
                        let bf = Float(b) * shade
                        let af = Float(a)

                        let basePos = SIMD3<Float>(Float(x), Float(y), Float(z))
                        for corner in face.corners {
                            let p = basePos + corner
                            positions.append(SCNVector3(p.x, p.y, p.z))
                            normals.append(SCNVector3(face.normal.x, face.normal.y, face.normal.z))
                            colors.append(contentsOf: [rf, gf, bf, af])
                        }
                        indices.append(contentsOf: [
                            vertexIndex, vertexIndex + 1, vertexIndex + 2,
                            vertexIndex, vertexIndex + 2, vertexIndex + 3
                        ])
                        vertexIndex += 4
                    }
                }
            }
        }

        let node = SCNNode()
        guard !positions.isEmpty else { return node }

        let source = SCNGeometrySource(vertices: positions)
        let normalSource = SCNGeometrySource(normals: normals)
        let colorData = Data(bytes: colors, count: colors.count * MemoryLayout<Float>.size)
        let colorSource = SCNGeometrySource(
            data: colorData,
            semantic: .color,
            vectorCount: positions.count,
            usesFloatComponents: true,
            componentsPerVector: 4,
            bytesPerComponent: MemoryLayout<Float>.size,
            dataOffset: 0,
            dataStride: MemoryLayout<Float>.size * 4
        )
        let element = SCNGeometryElement(indices: indices, primitiveType: .triangles)
        let geometry = SCNGeometry(sources: [source, normalSource, colorSource], elements: [element])
        let material = SCNMaterial()
        material.lightingModel = .constant
        material.isDoubleSided = false
        material.transparencyMode = .aOne
        geometry.materials = [material]
        node.geometry = geometry
        node.position = SCNVector3(origin.x, origin.y, origin.z)
        node.name = "chunk-\(chunk.coord.x)-\(chunk.coord.z)"
        return node
    }
}

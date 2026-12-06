import Foundation

/// Lightweight value noise for terrain heightmaps.
enum Noise {
    static func hash(_ x: Int, _ z: Int, seed: Int) -> Float {
        var n = x &* 374_761_393 &+ z &* 668_265_263 &+ seed &* 1_274_126_177
        n = (n ^ (n >> 13)) &* 1_274_126_177
        return Float(n & 0xFFFF) / Float(0xFFFF)
    }

    static func smooth(_ t: Float) -> Float {
        t * t * (3 - 2 * t)
    }

    static func value(_ x: Float, _ z: Float, seed: Int) -> Float {
        let x0 = Int(floor(x))
        let z0 = Int(floor(z))
        let xf = smooth(x - Float(x0))
        let zf = smooth(z - Float(z0))
        let v00 = hash(x0, z0, seed: seed)
        let v10 = hash(x0 + 1, z0, seed: seed)
        let v01 = hash(x0, z0 + 1, seed: seed)
        let v11 = hash(x0 + 1, z0 + 1, seed: seed)
        let x1 = v00 + (v10 - v00) * xf
        let x2 = v01 + (v11 - v01) * xf
        return x1 + (x2 - x1) * zf
    }

    static func fbm(_ x: Float, _ z: Float, seed: Int, octaves: Int = 4) -> Float {
        var amp: Float = 1
        var freq: Float = 1
        var sum: Float = 0
        var norm: Float = 0
        for i in 0..<octaves {
            sum += value(x * freq, z * freq, seed: seed &+ i &* 1013) * amp
            norm += amp
            amp *= 0.5
            freq *= 2
        }
        return sum / max(norm, 0.0001)
    }
}

import Foundation

/// Lightweight value-noise port used by world generation (from `web/js/noise.js` spirit).
struct ValueNoise {
    let seed: UInt32

    init(seed: UInt32) {
        self.seed = seed == 0 ? 1 : seed
    }

    private func hash(_ x: Int, _ z: Int) -> Float {
        var n = UInt32(bitPattern: Int32(x) &* 374_761_393)
        n = n &+ UInt32(bitPattern: Int32(z) &* 668_265_263)
        n = n &+ seed
        n = (n ^ (n >> 13)) &* 1_274_126_177
        return Float(n & 0xffff) / Float(0xffff)
    }

    func noise2D(_ x: Float, _ z: Float) -> Float {
        let x0 = floor(x)
        let z0 = floor(z)
        let fx = x - x0
        let fz = z - z0
        let sx = fx * fx * (3 - 2 * fx)
        let sz = fz * fz * (3 - 2 * fz)
        let n00 = hash(Int(x0), Int(z0))
        let n10 = hash(Int(x0) + 1, Int(z0))
        let n01 = hash(Int(x0), Int(z0) + 1)
        let n11 = hash(Int(x0) + 1, Int(z0) + 1)
        let ix0 = n00 + (n10 - n00) * sx
        let ix1 = n01 + (n11 - n01) * sx
        return ix0 + (ix1 - ix0) * sz
    }

    func fbm(_ x: Float, _ z: Float, octaves: Int = 4) -> Float {
        var amp: Float = 1
        var freq: Float = 1
        var sum: Float = 0
        var norm: Float = 0
        for _ in 0..<octaves {
            sum += noise2D(x * freq, z * freq) * amp
            norm += amp
            amp *= 0.5
            freq *= 2
        }
        return sum / max(norm, 0.0001)
    }
}

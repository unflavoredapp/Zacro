import SwiftUI
import SceneKit

struct GameSceneView: UIViewRepresentable {
    @ObservedObject var state: GameState
    @Binding var moveVector: SIMD2<Float>
    @Binding var lookDelta: SIMD2<Float>

    func makeUIView(context: Context) -> SCNView {
        let view = SCNView(frame: .zero)
        view.backgroundColor = UIColor(red: 0.45, green: 0.62, blue: 0.85, alpha: 1)
        view.antialiasingMode = .multisampling2X
        view.allowsCameraControl = false
        view.isPlaying = true
        view.preferredFramesPerSecond = 60

        let scene = SCNScene()
        scene.background.contents = Self.skyGradient()
        scene.rootNode.addChildNode(state.world.rootNode)

        let cameraNode = SCNNode()
        cameraNode.name = "camera"
        cameraNode.camera = SCNCamera()
        cameraNode.camera?.zFar = 220
        cameraNode.camera?.zNear = 0.05
        cameraNode.camera?.fieldOfView = 70
        scene.rootNode.addChildNode(cameraNode)
        view.pointOfView = cameraNode

        let sun = SCNNode()
        sun.light = SCNLight()
        sun.light?.type = .directional
        sun.light?.intensity = 900
        sun.light?.color = UIColor(white: 1.0, alpha: 1)
        sun.eulerAngles = SCNVector3(-0.9, 0.4, 0)
        scene.rootNode.addChildNode(sun)

        let ambient = SCNNode()
        ambient.light = SCNLight()
        ambient.light?.type = .ambient
        ambient.light?.intensity = 350
        ambient.light?.color = UIColor(red: 0.55, green: 0.62, blue: 0.75, alpha: 1)
        scene.rootNode.addChildNode(ambient)

        let lantern = SCNNode()
        lantern.name = "lantern"
        lantern.light = SCNLight()
        lantern.light?.type = .omni
        lantern.light?.intensity = 500
        lantern.light?.color = UIColor(red: 1.0, green: 0.9, blue: 0.7, alpha: 1)
        lantern.light?.attenuationEndDistance = 18
        cameraNode.addChildNode(lantern)

        state.world.updateAround(playerX: state.playerPosition.x, playerZ: state.playerPosition.z)
        let h = state.world.surfaceHeight(at: Int(state.playerPosition.x), z: Int(state.playerPosition.z))
        state.playerPosition.y = Float(h + 2)

        view.scene = scene
        context.coordinator.view = view
        context.coordinator.cameraNode = cameraNode
        context.coordinator.lantern = lantern
        context.coordinator.state = state
        context.coordinator.startLoop()
        return view
    }

    func updateUIView(_ uiView: SCNView, context: Context) {
        context.coordinator.state = state
        context.coordinator.moveVector = moveVector
        context.coordinator.pendingLook += lookDelta
        if lookDelta != .zero {
            DispatchQueue.main.async { lookDelta = .zero }
        }
        context.coordinator.lantern?.light?.intensity = state.lanternOn ? 500 : 0
    }

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    private static func skyGradient() -> UIImage {
        let size = CGSize(width: 4, height: 256)
        UIGraphicsBeginImageContext(size)
        defer { UIGraphicsEndImageContext() }
        guard let ctx = UIGraphicsGetCurrentContext() else { return UIImage() }
        let colors = [
            UIColor(red: 0.15, green: 0.18, blue: 0.28, alpha: 1).cgColor,
            UIColor(red: 0.45, green: 0.62, blue: 0.88, alpha: 1).cgColor,
            UIColor(red: 0.75, green: 0.82, blue: 0.92, alpha: 1).cgColor,
        ]
        let gradient = CGGradient(
            colorsSpace: CGColorSpaceCreateDeviceRGB(),
            colors: colors as CFArray,
            locations: [0, 0.45, 1]
        )!
        ctx.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: 0, y: size.height), options: [])
        return UIGraphicsGetImageFromCurrentImageContext() ?? UIImage()
    }

    final class Coordinator {
        weak var view: SCNView?
        weak var cameraNode: SCNNode?
        weak var lantern: SCNNode?
        weak var state: GameState?
        private var displayLink: CADisplayLink?
        private var lastTime: CFTimeInterval = 0
        private var frameCount = 0
        private var fpsTimer: CFTimeInterval = 0
        var moveVector = SIMD2<Float>(0, 0)
        var pendingLook = SIMD2<Float>(0, 0)

        func startLoop() {
            guard displayLink == nil else { return }
            let link = CADisplayLink(target: self, selector: #selector(tick))
            link.add(to: .main, forMode: .common)
            displayLink = link
        }

        @objc private func tick(_ link: CADisplayLink) {
            guard let state, let cameraNode else { return }
            let now = link.timestamp
            let dt = lastTime == 0 ? 1.0 / 60.0 : now - lastTime
            lastTime = now

            let look = pendingLook
            pendingLook = .zero
            state.yaw += look.x
            state.pitch = max(-1.2, min(1.2, state.pitch + look.y))

            let speed: Float = 6.5 * Float(dt)
            let forward = state.forwardVector()
            let right = state.rightVector()
            var pos = state.playerPosition
            pos.x += (forward.x * moveVector.y + right.x * moveVector.x) * speed
            pos.z += (forward.z * moveVector.y + right.z * moveVector.x) * speed

            let ground = Float(state.world.surfaceHeight(at: Int(floor(pos.x)), z: Int(floor(pos.z))) + 1)
            if pos.y > ground + 0.05 {
                pos.y -= Float(dt) * 12
                if pos.y < ground { pos.y = ground }
            } else {
                pos.y = ground
            }

            if state.world.block(at: Int(floor(pos.x)), y: Int(floor(pos.y + 0.2)), z: Int(floor(pos.z))).isSolid {
                pos.x = state.playerPosition.x
                pos.z = state.playerPosition.z
            }

            state.playerPosition = pos
            state.world.updateAround(playerX: pos.x, playerZ: pos.z)

            cameraNode.position = SCNVector3(pos.x, pos.y + 1.6, pos.z)
            cameraNode.eulerAngles = SCNVector3(state.pitch, state.yaw, 0)

            state.tick(delta: Float(dt))
            state.updateLookTarget()

            frameCount += 1
            fpsTimer += dt
            if fpsTimer >= 0.5 {
                state.fps = Int(round(Double(frameCount) / fpsTimer))
                frameCount = 0
                fpsTimer = 0
            }
        }
    }
}

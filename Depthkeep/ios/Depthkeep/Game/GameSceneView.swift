import SwiftUI
import SceneKit
import simd

/// SceneKit host — camera follow + look drag + game tick.
struct GameSceneView: UIViewRepresentable {
    @ObservedObject var engine: GameEngine

    func makeUIView(context: Context) -> SCNView {
        let view = SCNView()
        view.scene = engine.scene
        view.allowsCameraControl = false
        view.showsStatistics = false
        view.backgroundColor = UIColor(rgb: 0x87b5d9)
        view.isPlaying = true
        view.delegate = context.coordinator
        view.antialiasingMode = .multisampling4X
        view.autoenablesDefaultLighting = false

        let cam = SCNNode()
        cam.camera = SCNCamera()
        cam.camera?.zNear = 0.08
        cam.camera?.zFar = 90
        cam.camera?.fieldOfView = CGFloat(72)
        cam.camera?.wantsHDR = false
        engine.scene.rootNode.addChildNode(cam)
        context.coordinator.cameraNode = cam
        view.pointOfView = cam

        // First-person arms / held tool (screen-space child of camera)
        let arms = makeViewModel()
        cam.addChildNode(arms)
        context.coordinator.viewModel = arms

        let pan = UIPanGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handlePan(_:)))
        pan.maximumNumberOfTouches = 1
        view.addGestureRecognizer(pan)

        context.coordinator.engine = engine
        return view
    }

    func updateUIView(_ uiView: SCNView, context: Context) {
        context.coordinator.engine = engine
        uiView.scene = engine.scene
        if uiView.pointOfView !== context.coordinator.cameraNode {
            uiView.pointOfView = context.coordinator.cameraNode
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    private func makeViewModel() -> SCNNode {
        let root = SCNNode()
        root.name = "viewmodel"

        let armMat = SCNMaterial()
        armMat.diffuse.contents = UIColor(rgb: 0x2a3a55)
        armMat.lightingModel = .constant

        let left = SCNBox(width: 0.18, height: 0.45, length: 0.18, chamferRadius: 0)
        left.materials = [armMat]
        let leftNode = SCNNode(geometry: left)
        leftNode.position = SCNVector3(Float(-0.35), Float(-0.55), Float(-0.55))
        leftNode.eulerAngles = SCNVector3(Float(0.35), Float(0.15), Float(0.1))
        root.addChildNode(leftNode)

        let right = SCNBox(width: 0.18, height: 0.45, length: 0.18, chamferRadius: 0)
        right.materials = [armMat]
        let rightNode = SCNNode(geometry: right)
        rightNode.name = "rightArm"
        rightNode.position = SCNVector3(Float(0.38), Float(-0.52), Float(-0.5))
        rightNode.eulerAngles = SCNVector3(Float(0.4), Float(-0.2), Float(-0.15))
        root.addChildNode(rightNode)

        let toolMat = SCNMaterial()
        toolMat.diffuse.contents = UIColor(rgb: 0x8a5a32)
        toolMat.lightingModel = .constant
        let stick = SCNBox(width: 0.06, height: 0.55, length: 0.06, chamferRadius: 0)
        stick.materials = [toolMat]
        let tool = SCNNode(geometry: stick)
        tool.name = "tool"
        tool.position = SCNVector3(Float(0.42), Float(-0.25), Float(-0.75))
        tool.eulerAngles = SCNVector3(Float(0.9), Float(0.2), Float(0.3))
        root.addChildNode(tool)

        return root
    }

    final class Coordinator: NSObject, SCNSceneRendererDelegate {
        var engine: GameEngine?
        var cameraNode: SCNNode?
        var viewModel: SCNNode?
        private var lastTime: TimeInterval?
        private var lookGestureActive = false

        func renderer(_ renderer: SCNSceneRenderer, updateAtTime time: TimeInterval) {
            guard let engine else { return }
            let dt: Float
            if let last = lastTime {
                dt = Float(time - last)
            } else {
                dt = 1 / 60
            }
            lastTime = time
            let step = max(0, min(dt, 0.05))
            engine.update(dt: step)
            let p = engine.player
            guard let cam = cameraNode else { return }
            cam.simdPosition = p.eyePosition
            // Three.js YXZ euler(pitch, yaw, 0): yaw∘pitch — matches lookDirection / dig rays
            let yawQ = simd_quatf(angle: p.yaw, axis: SIMD3<Float>(0, 1, 0))
            let pitchQ = simd_quatf(angle: p.pitch, axis: SIMD3<Float>(1, 0, 0))
            cam.simdOrientation = yawQ * pitchQ

            // Bob viewmodel while moving
            if let vm = viewModel {
                let moving = abs(p.velocity.x) + abs(p.velocity.z) > 0.2
                let bob = moving ? sin(Float(time) * 8) * 0.015 : 0
                vm.position = SCNVector3(Float(0), bob, Float(0))
            }
        }

        @objc func handlePan(_ g: UIPanGestureRecognizer) {
            guard let engine, let view = g.view else { return }
            switch g.state {
            case .began:
                lookGestureActive = g.location(in: view).x >= view.bounds.width * 0.4
            case .changed:
                guard lookGestureActive else { return }
                let t = g.translation(in: view)
                g.setTranslation(.zero, in: view)
                // Raw UIKit deltas (right/down positive) — applyLook uses web signs
                let sens: Float = 0.005
                engine.player.applyLook(dx: Float(t.x) * sens, dy: Float(t.y) * sens)
            default:
                lookGestureActive = false
            }
        }
    }
}

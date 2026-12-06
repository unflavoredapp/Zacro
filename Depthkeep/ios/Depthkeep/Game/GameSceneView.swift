import SwiftUI
import SceneKit

/// SceneKit host — camera follow + look drag + game tick.
struct GameSceneView: UIViewRepresentable {
    @ObservedObject var engine: GameEngine

    func makeUIView(context: Context) -> SCNView {
        let view = SCNView()
        view.scene = engine.scene
        view.allowsCameraControl = false
        view.showsStatistics = false
        view.backgroundColor = .black
        view.isPlaying = true
        view.delegate = context.coordinator
        view.antialiasingMode = .multisampling2X

        let cam = SCNNode()
        cam.camera = SCNCamera()
        cam.camera?.zNear = 0.05
        cam.camera?.zFar = 80
        cam.camera?.fieldOfView = CGFloat(70)
        engine.scene.rootNode.addChildNode(cam)
        context.coordinator.cameraNode = cam
        view.pointOfView = cam

        let pan = UIPanGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handlePan(_:)))
        pan.maximumNumberOfTouches = 1
        view.addGestureRecognizer(pan)

        context.coordinator.engine = engine
        return view
    }

    func updateUIView(_ uiView: SCNView, context: Context) {
        context.coordinator.engine = engine
        uiView.scene = engine.scene
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    final class Coordinator: NSObject, SCNSceneRendererDelegate {
        var engine: GameEngine?
        var cameraNode: SCNNode?
        private var lastTime: TimeInterval?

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
            cameraNode?.position = SCNVector3(p.eyePosition.x, p.eyePosition.y, p.eyePosition.z)
            cameraNode?.eulerAngles = SCNVector3(p.pitch, p.yaw, 0)
        }

        @objc func handlePan(_ g: UIPanGestureRecognizer) {
            guard let engine, let view = g.view else { return }
            let t = g.translation(in: view)
            g.setTranslation(.zero, in: view)
            let sens: Float = 0.005
            engine.player.applyLook(dx: Float(t.x) * sens, dy: -Float(t.y) * sens)
        }
    }
}

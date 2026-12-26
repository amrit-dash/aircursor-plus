import AppKit
import SceneKit
import SwiftUI

/// What the 3D model is doing.
enum EarbudsState: Equatable {
    /// Gentle float and sway.
    case idle
    /// Looking for headphones: sonar pulses.
    case searching
    /// Motion is live: the earbuds mirror your head.
    case live
}

/// Which model to show.
enum EarbudsModel: Equatable {
    case earbuds
    case chargingCase
}

/// Original, stylized 3D earbuds and charging case built from primitives (no Apple assets), lit like a
/// product shot with physically based materials. When motion is live the earbuds follow your head.
@MainActor
final class EarbudsScene {
    let scene = SCNScene()

    private let floatNode = SCNNode()
    private let swayNode = SCNNode()
    private let pairNode = SCNNode()
    private let pulseRoot = SCNNode()
    private let shadowNode = SCNNode()
    private var leftBud: SCNNode?, rightBud: SCNNode?, caseLED: SCNNode?
    private var state: EarbudsState?
    private var baseline: (yaw: Double, pitch: Double)?
    private(set) var model: EarbudsModel?
    private(set) var family: AirPodsFamily = .pro
    private var lidNode: SCNNode?
    private var lidPoses: (open: (position: SCNVector3, angles: SCNVector3), closed: (position: SCNVector3, angles: SCNVector3))?
    private var lidOpen = false

    /// Opens or closes the case lid (realistic model only), e.g. while setup asks you to open it.
    func setLidOpen(_ open: Bool, animated: Bool = true) {
        guard open != lidOpen || !animated else { return }
        lidOpen = open
        guard let lid = lidNode, let poses = lidPoses else { return }
        let pose = open ? poses.open : poses.closed
        guard animated else { lid.position = pose.position; lid.eulerAngles = pose.angles; return }
        let turn = SCNAction.rotateTo(x: pose.angles.x, y: pose.angles.y, z: pose.angles.z, duration: open ? 0.75 : 0.5, usesShortestUnitArc: true)
        let move = SCNAction.move(to: pose.position, duration: open ? 0.75 : 0.5)
        let both = SCNAction.group([turn, move])
        both.timingMode = open ? .easeOut : .easeIn
        lid.runAction(both, forKey: "lid")
    }
    private static let restTilt: CGFloat = 0.16

    init(model: EarbudsModel = .earbuds, family: AirPodsFamily = .pro) {
        buildLighting()
        buildCamera()
        buildShadow()

        scene.rootNode.addChildNode(floatNode)
        floatNode.addChildNode(swayNode)
        swayNode.addChildNode(pairNode)
        scene.rootNode.addChildNode(pulseRoot)
        setModel(model, family: family)

        // Float, with the shadow shrinking and fading as the model rises.
        let up = SCNAction.moveBy(x: 0, y: 0.1, z: 0, duration: 2.2)
        up.timingMode = .easeInEaseOut
        floatNode.runAction(.repeatForever(.sequence([up, up.reversed()])))
        let shrink = SCNAction.group([.scale(to: 0.86, duration: 2.2), .fadeOpacity(to: 0.55, duration: 2.2)])
        shrink.timingMode = .easeInEaseOut
        let grow = SCNAction.group([.scale(to: 1.0, duration: 2.2), .fadeOpacity(to: 0.85, duration: 2.2)])
        grow.timingMode = .easeInEaseOut
        shadowNode.runAction(.repeatForever(.sequence([shrink, grow])))
    }

    func setModel(_ newModel: EarbudsModel, family: AirPodsFamily = .pro) {
        guard newModel != model || family != self.family else { return }
        model = newModel
        self.family = family
        pairNode.childNodes.forEach { $0.removeFromParentNode() }
        leftBud = nil; rightBud = nil; caseLED = nil; lidNode = nil; lidPoses = nil
        // AirPods Pro use the detailed model when it's bundled; other AirPods use the built-in one.
        if family == .pro, let real = RealisticAirPods.load() {
            switch newModel {
            case .earbuds:
                let pair = real.earbuds
                pairNode.addChildNode(pair)
                for (bud, delay) in zip(pair.childNodes, [0.0, 0.9]) {
                    let lift = SCNAction.moveBy(x: 0, y: 0.035, z: 0, duration: 1.6)
                    lift.timingMode = .easeInEaseOut
                    bud.runAction(.sequence([.wait(duration: delay), .repeatForever(.sequence([lift, lift.reversed()]))]))
                }
            case .chargingCase:
                pairNode.addChildNode(real.chargingCase)
                lidNode = real.lid
                if let open = real.lidOpenPose, let closed = real.lidClosedPose { lidPoses = (open, closed) }
                setLidOpen(lidOpen, animated: false)
            }
            pairNode.eulerAngles = SCNVector3(Self.restTilt, 0, 0)
            return
        }
        switch newModel {
        case .earbuds:
            let right = makeEarbud(side: 1), left = makeEarbud(side: -1)
            pairNode.addChildNode(right); pairNode.addChildNode(left)
            rightBud = right; leftBud = left
            // The two buds bob a little out of step, so the pair feels alive rather than rigid.
            for (bud, delay) in [(right, 0.0), (left, 0.9)] {
                let lift = SCNAction.moveBy(x: 0, y: 0.035, z: 0, duration: 1.6)
                lift.timingMode = .easeInEaseOut
                bud.runAction(.sequence([.wait(duration: delay), .repeatForever(.sequence([lift, lift.reversed()]))]))
            }
        case .chargingCase:
            pairNode.addChildNode(makeCase())
        }
        pairNode.eulerAngles = SCNVector3(Self.restTilt, 0, 0)
    }

    // MARK: State

    func setState(_ newState: EarbudsState) {
        guard newState != state else { return }
        let previous = state
        state = newState

        pulseRoot.childNodes.forEach { $0.removeFromParentNode() }
        swayNode.removeAction(forKey: "sway")
        setLED(newState)

        switch newState {
        case .idle:
            startSway()
        case .searching:
            startSway()
            startPulses(color: .controlAccentColor)
        case .live:
            baseline = nil
            celebrate(fromSearching: previous != .live)
            if model == .chargingCase { startSway(gentle: true) }
        }
    }

    /// Mirrors the wearer's head. Angles in degrees, relative to when tracking began.
    func apply(_ live: LiveReadout, animated: Bool = true) {
        guard state == .live, live.hasData, model == .earbuds else { return }
        if baseline == nil { baseline = (live.yaw, live.pitch) }
        guard var base = baseline else { return }
        // Drift back to center over ~10 s so posture changes never leave the model askew.
        base.yaw += Self.wrap(live.yaw - base.yaw) * 0.01
        base.pitch += (live.pitch - base.pitch) * 0.01
        baseline = base

        let yaw = Self.clamp(Self.wrap(live.yaw - base.yaw), 70)
        let pitch = Self.clamp(live.pitch - base.pitch, 45)
        let roll = Self.clamp(live.relativeRoll, 40)

        SCNTransaction.begin()
        SCNTransaction.animationDuration = animated ? 0.12 : 0
        // Mirror view: you face the earbuds like a mirror.
        pairNode.eulerAngles = SCNVector3(
            CGFloat(Self.restTilt - Self.rad(pitch)),
            CGFloat(Self.rad(yaw)),
            CGFloat(-Self.rad(roll))
        )
        SCNTransaction.commit()
    }

    func recenter() { baseline = nil }

    // MARK: Animations

    private func startSway(gentle: Bool = false) {
        let angle: CGFloat = gentle ? 0.18 : 0.38
        let left = SCNAction.rotateTo(x: 0, y: angle, z: 0, duration: 2.8, usesShortestUnitArc: true)
        let right = SCNAction.rotateTo(x: 0, y: -angle, z: 0, duration: 2.8, usesShortestUnitArc: true)
        left.timingMode = .easeInEaseOut
        right.timingMode = .easeInEaseOut
        swayNode.runAction(.repeatForever(.sequence([left, right])), forKey: "sway")
    }

    private func celebrate(fromSearching: Bool) {
        swayNode.runAction(.rotateTo(x: 0, y: 0, z: 0, duration: 0.4, usesShortestUnitArc: true))
        guard fromSearching else { return }

        // Spin into place with a small bounce, plus a single green "connected" ring.
        let spin = SCNAction.rotateBy(x: 0, y: .pi * 2, z: 0, duration: 1.0)
        spin.timingMode = .easeOut
        swayNode.runAction(spin)

        let grow = SCNAction.scale(to: 1.1, duration: 0.2)
        grow.timingMode = .easeOut
        let settle = SCNAction.scale(to: 1.0, duration: 0.4)
        settle.timingMode = .easeInEaseOut
        floatNode.runAction(.sequence([grow, settle]))

        let ring = makeRing(color: .systemGreen)
        pulseRoot.addChildNode(ring)
        ring.scale = SCNVector3(0.6, 0.6, 0.6)
        ring.opacity = 0.9
        let expand = SCNAction.group([.scale(to: 2.0, duration: 1.0), .fadeOut(duration: 1.0)])
        expand.timingMode = .easeOut
        ring.runAction(.sequence([expand, .removeFromParentNode()]))
    }

    private func startPulses(color: NSColor) {
        for i in 0..<3 {
            let ring = makeRing(color: color)
            ring.opacity = 0
            pulseRoot.addChildNode(ring)
            let reset = SCNAction.run { node in
                node.scale = SCNVector3(0.55, 0.55, 0.55)
                node.opacity = 0.7
            }
            let expand = SCNAction.group([.scale(to: 1.9, duration: 2.4), .fadeOut(duration: 2.4)])
            expand.timingMode = .easeOut
            ring.runAction(.sequence([
                .wait(duration: Double(i) * 0.8),
                .repeatForever(.sequence([reset, expand])),
            ]))
        }
    }

    private func setLED(_ state: EarbudsState) {
        guard let led = caseLED, let m = led.geometry?.firstMaterial else { return }
        led.removeAllActions()
        let color: NSColor = state == .live ? NSColor(srgbRed: 0.25, green: 0.95, blue: 0.45, alpha: 1)
            : state == .searching ? NSColor(srgbRed: 1, green: 0.72, blue: 0.2, alpha: 1) : NSColor(white: 0.25, alpha: 1)
        m.emission.contents = color
        m.diffuse.contents = color
        if state != .idle {
            let dim = SCNAction.fadeOpacity(to: 0.35, duration: 0.9), lit = SCNAction.fadeOpacity(to: 1, duration: 0.9)
            dim.timingMode = .easeInEaseOut; lit.timingMode = .easeInEaseOut
            led.runAction(.repeatForever(.sequence([dim, lit])))
        } else {
            led.opacity = 1
        }
    }

    private func makeRing(color: NSColor) -> SCNNode {
        let torus = SCNTorus(ringRadius: 1.5, pipeRadius: 0.012)
        let m = SCNMaterial()
        m.lightingModel = .constant
        m.diffuse.contents = color
        m.emission.contents = color
        m.writesToDepthBuffer = false
        torus.materials = [m]
        let node = SCNNode(geometry: torus)
        node.eulerAngles = SCNVector3(CGFloat.pi / 2, 0, 0)
        node.position = SCNVector3(0, -1.2, 0)
        return node
    }

    // MARK: Geometry

    private static func node(_ geometry: SCNGeometry, _ material: SCNMaterial, at p: SCNVector3,
                             scale: SCNVector3 = SCNVector3(1, 1, 1), angles: SCNVector3 = SCNVector3(0, 0, 0)) -> SCNNode {
        geometry.firstMaterial = material
        let n = SCNNode(geometry: geometry)
        n.position = p; n.scale = scale; n.eulerAngles = angles
        return n
    }

    private static func sphere(_ r: CGFloat) -> SCNSphere { let s = SCNSphere(radius: r); s.segmentCount = 96; return s }

    /// One earbud, angled as in a product shot. `side` is +1 for the right bud, -1 for the left.
    /// The head is three overlapping ellipsoids, which blend into one bean-shaped shell.
    private func makeEarbud(side s: CGFloat) -> SCNNode {
        let bud = SCNNode()
        bud.position = SCNVector3(0.82 * s, 0.42, 0)
        bud.eulerAngles = SCNVector3(0.04, -0.5 * s, 0.14 * s)

        // Shell: main body, the rounded back toward the ear, and the chin the stem grows from.
        bud.addChildNode(Self.node(Self.sphere(0.36), Materials.pearl, at: SCNVector3(0, 0, 0), scale: SCNVector3(1.0, 0.9, 0.94)))
        bud.addChildNode(Self.node(Self.sphere(0.3), Materials.pearl, at: SCNVector3(-0.13 * s, 0.05, -0.04), scale: SCNVector3(1.0, 0.88, 0.95)))
        bud.addChildNode(Self.node(Self.sphere(0.19), Materials.pearl, at: SCNVector3(0.05 * s, -0.22, 0.07), scale: SCNVector3(0.92, 1.1, 0.9)))

        // Silicone ear tip with its dark mesh nozzle, pointing into the ear.
        let tip = Self.node(Self.sphere(0.2), Materials.silicone, at: SCNVector3(-0.37 * s, 0.07, -0.06), scale: SCNVector3(0.72, 0.95, 0.95))
        bud.addChildNode(tip)
        let nozzle = SCNCylinder(radius: 0.085, height: 0.03)
        bud.addChildNode(Self.node(nozzle, Materials.mesh, at: SCNVector3(-0.51 * s, 0.07, -0.06), angles: SCNVector3(0, 0, CGFloat.pi / 2)))

        // The vent grille across the top, and the small optical sensor.
        let grille = SCNCapsule(capRadius: 0.032, height: 0.2)
        bud.addChildNode(Self.node(grille, Materials.mesh, at: SCNVector3(0.06 * s, 0.25, 0.19),
                                   angles: SCNVector3(0.75, 0, CGFloat.pi / 2 - 0.25 * s)))
        bud.addChildNode(Self.node(Self.sphere(0.028), Materials.sensor, at: SCNVector3(0.2 * s, -0.02, 0.29)))

        // Stem: a gently tapered oval, angled forward, ending in a polished ring and a rounded tip.
        let stem = SCNNode()
        stem.position = SCNVector3(0.06 * s, -0.27, 0.1)
        stem.eulerAngles = SCNVector3(0.16, 0, -0.07 * s)
        bud.addChildNode(stem)
        let shaft = SCNCone(topRadius: 0.1, bottomRadius: 0.084, height: 0.98)
        shaft.radialSegmentCount = 72
        stem.addChildNode(Self.node(shaft, Materials.pearl, at: SCNVector3(0, -0.49, 0), scale: SCNVector3(0.84, 1, 1)))
        let ring = SCNCylinder(radius: 0.086, height: 0.05)
        ring.radialSegmentCount = 72
        stem.addChildNode(Self.node(ring, Materials.metal, at: SCNVector3(0, -0.93, 0), scale: SCNVector3(0.84, 1, 1)))
        stem.addChildNode(Self.node(Self.sphere(0.084), Materials.pearl, at: SCNVector3(0, -0.97, 0), scale: SCNVector3(0.84, 0.55, 1)))
        // The press sensor: a shallow flat strip on the stem's outer face.
        let strip = SCNBox(width: 0.012, height: 0.26, length: 0.07, chamferRadius: 0.006)
        stem.addChildNode(Self.node(strip, Materials.groove, at: SCNVector3(0.072 * s, -0.24, 0.02)))

        return bud
    }

    /// A rounded charging case: body and lid as two softened slabs, so the seam reads between them,
    /// with a status light on the front and a hinge at the back.
    private func makeCase() -> SCNNode {
        let root = SCNNode()
        root.position = SCNVector3(0, 0.2, 0)
        root.eulerAngles = SCNVector3(0.05, -0.32, 0)
        let width: CGFloat = 1.9, depth: CGFloat = 0.82, chamfer: CGFloat = 0.36
        let body = SCNBox(width: width, height: 1.02, length: depth, chamferRadius: chamfer)
        body.chamferSegmentCount = 24
        root.addChildNode(Self.node(body, Materials.pearl, at: SCNVector3(0, -0.3, 0)))
        let lid = SCNBox(width: width, height: 0.52, length: depth, chamferRadius: chamfer * 0.62)
        lid.chamferSegmentCount = 24
        root.addChildNode(Self.node(lid, Materials.pearl, at: SCNVector3(0, 0.42, 0)))
        // The seam: a dark band just inside the outline, visible through the gap between lid and body.
        let seam = SCNBox(width: width - 0.06, height: 0.05, length: depth - 0.06, chamferRadius: 0.2)
        root.addChildNode(Self.node(seam, Materials.mesh, at: SCNVector3(0, 0.17, 0)))
        // Status light.
        let led = Self.node(Self.sphere(0.035), Materials.led(), at: SCNVector3(0, -0.1, depth / 2 + 0.002), scale: SCNVector3(1, 1, 0.4))
        root.addChildNode(led)
        caseLED = led
        // Hinge at the back.
        let hinge = SCNCylinder(radius: 0.05, height: 0.42)
        root.addChildNode(Self.node(hinge, Materials.metal, at: SCNVector3(0, 0.17, -depth / 2 + 0.03), angles: SCNVector3(0, 0, CGFloat.pi / 2)))
        return root
    }

    // MARK: Lighting, shadow & camera

    private func buildShadow() {
        let plane = SCNPlane(width: 3.6, height: 1.3)
        let m = SCNMaterial()
        m.lightingModel = .constant
        m.diffuse.contents = Self.shadowImage()
        m.writesToDepthBuffer = false
        m.isDoubleSided = true
        plane.firstMaterial = m
        shadowNode.geometry = plane
        shadowNode.eulerAngles = SCNVector3(-CGFloat.pi / 2, 0, 0)
        shadowNode.position = SCNVector3(0, -1.32, 0)
        shadowNode.opacity = 0.85
        scene.rootNode.addChildNode(shadowNode)
    }

    private func buildLighting() {
        scene.background.contents = NSColor.clear
        scene.lightingEnvironment.contents = Self.studioEnvironment()
        scene.lightingEnvironment.intensity = 1.35

        func light(_ type: SCNLight.LightType, _ intensity: CGFloat, _ color: NSColor = .white, angles: SCNVector3 = SCNVector3(0, 0, 0)) {
            let l = SCNLight()
            l.type = type
            l.intensity = intensity
            l.color = color
            let n = SCNNode()
            n.light = l
            n.eulerAngles = angles
            scene.rootNode.addChildNode(n)
        }
        // Key from above-left, a cool fill from the right, a violet rim from behind, and a little ambient.
        light(.directional, 1050, NSColor(srgbRed: 1, green: 0.98, blue: 0.95, alpha: 1), angles: SCNVector3(-0.8, 0.55, 0))
        light(.directional, 380, NSColor(srgbRed: 0.8, green: 0.88, blue: 1, alpha: 1), angles: SCNVector3(-0.2, -0.9, 0))
        light(.directional, 650, NSColor(srgbRed: 0.62, green: 0.55, blue: 1, alpha: 1), angles: SCNVector3(0.35, .pi * 0.92, 0))
        light(.ambient, 90)
    }

    private func buildCamera() {
        let camera = SCNCamera()
        // Fit by width so the model is fully visible in tall, narrow panels.
        camera.projectionDirection = .horizontal
        camera.fieldOfView = 34
        camera.wantsHDR = true
        camera.wantsExposureAdaptation = false
        camera.bloomIntensity = 0.35
        camera.bloomThreshold = 0.85
        camera.bloomBlurRadius = 10
        camera.screenSpaceAmbientOcclusionIntensity = 0.7
        camera.screenSpaceAmbientOcclusionRadius = 0.18
        camera.vignettingIntensity = 0
        let node = SCNNode()
        node.camera = camera
        node.position = SCNVector3(0, 0.05, 6.4)
        node.look(at: SCNVector3(0, -0.2, 0))
        scene.rootNode.addChildNode(node)
    }

    /// A soft elliptical contact shadow.
    private static func shadowImage() -> NSImage {
        NSImage(size: NSSize(width: 256, height: 96), flipped: false) { rect in
            NSGradient(colors: [NSColor(white: 0, alpha: 0.55), NSColor(white: 0, alpha: 0.18), NSColor(white: 0, alpha: 0)],
                       atLocations: [0, 0.45, 1], colorSpace: .deviceRGB)?
                .draw(in: NSBezierPath(ovalIn: rect), relativeCenterPosition: .zero)
            return true
        }
    }

    /// Procedural studio reflection map: a dark room with two long softboxes and a violet bounce,
    /// which gives the gloss crisp highlights instead of a flat grey sheen.
    private static func studioEnvironment() -> NSImage {
        let size = NSSize(width: 1024, height: 512)
        return NSImage(size: size, flipped: false) { rect in
            NSGradient(colorsAndLocations:
                (NSColor(srgbRed: 0.05, green: 0.05, blue: 0.09, alpha: 1), 0.0),
                (NSColor(srgbRed: 0.18, green: 0.15, blue: 0.32, alpha: 1), 0.42),
                (NSColor(white: 0.55, alpha: 1), 0.6),
                (NSColor(white: 0.75, alpha: 1), 1.0)
            )?.draw(in: rect, angle: 90)
            NSColor.white.setFill()
            NSBezierPath(roundedRect: NSRect(x: 220, y: 380, width: 320, height: 70), xRadius: 35, yRadius: 35).fill()
            NSBezierPath(roundedRect: NSRect(x: 640, y: 330, width: 90, height: 150), xRadius: 30, yRadius: 30).fill()
            NSColor(srgbRed: 0.55, green: 0.45, blue: 1, alpha: 0.8).setFill()
            NSBezierPath(roundedRect: NSRect(x: 20, y: 250, width: 160, height: 120), xRadius: 40, yRadius: 40).fill()
            return true
        }
    }

    private enum Materials {
        static let pearl: SCNMaterial = {
            let m = make(white: 0.965, roughness: 0.2, clearCoat: 1)
            m.clearCoatRoughness.contents = 0.04
            return m
        }()
        static let silicone = make(white: 0.88, roughness: 0.62, clearCoat: 0.15)
        static let mesh = make(white: 0.06, roughness: 0.7, clearCoat: 0)
        static let sensor = make(white: 0.02, roughness: 0.1, clearCoat: 1)
        static let groove = make(white: 0.9, roughness: 0.45, clearCoat: 0.3)
        static let metal: SCNMaterial = {
            let m = make(white: 0.82, roughness: 0.18, clearCoat: 0)
            m.metalness.contents = 1.0
            return m
        }()
        static func led() -> SCNMaterial {
            let m = SCNMaterial()
            m.lightingModel = .constant
            m.diffuse.contents = NSColor(white: 0.25, alpha: 1)
            m.emission.contents = NSColor(white: 0.25, alpha: 1)
            return m
        }

        static func make(white: CGFloat, roughness: CGFloat, clearCoat: CGFloat) -> SCNMaterial {
            let m = SCNMaterial()
            m.lightingModel = .physicallyBased
            m.diffuse.contents = NSColor(white: white, alpha: 1)
            m.roughness.contents = roughness
            m.metalness.contents = 0.0
            m.clearCoat.contents = clearCoat
            m.clearCoatRoughness.contents = 0.08
            return m
        }
    }

    private static func rad(_ deg: Double) -> Double { deg * .pi / 180 }
    private static func clamp(_ v: Double, _ limit: Double) -> Double { min(max(v, -limit), limit) }
    private static func wrap(_ deg: Double) -> Double {
        var d = deg.truncatingRemainder(dividingBy: 360)
        if d > 180 { d -= 360 }
        if d < -180 { d += 360 }
        return d
    }
}

struct Earbuds3DView: NSViewRepresentable {
    var state: EarbudsState
    var live: LiveReadout
    var model: EarbudsModel = .earbuds
    var family: AirPodsFamily = .pro
    var lidOpen = false

    func makeCoordinator() -> EarbudsScene { EarbudsScene(model: model, family: family) }

    func makeNSView(context: Context) -> SCNView {
        let view = SCNView()
        view.scene = context.coordinator.scene
        view.backgroundColor = .clear
        view.antialiasingMode = .multisampling4X
        view.preferredFramesPerSecond = 60
        view.isPlaying = true
        view.allowsCameraControl = false
        context.coordinator.setState(state)
        return view
    }

    func updateNSView(_ view: SCNView, context: Context) {
        context.coordinator.setModel(model, family: family)
        context.coordinator.setLidOpen(lidOpen)
        context.coordinator.setState(state)
        context.coordinator.apply(live)
    }
}

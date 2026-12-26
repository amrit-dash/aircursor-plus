import AppKit
import SceneKit

/// Which kind of AirPods are paired, from Apple's Bluetooth product ID.
enum AirPodsFamily: String, Equatable {
    case pro, standard, max, unknown

    static let productIDs: [String: AirPodsFamily] = [
        "0x200e": .pro, "0x2014": .pro, "0x2024": .pro, "0x2027": .pro,
        "0x2002": .standard, "0x200f": .standard, "0x2013": .standard, "0x2019": .standard, "0x201b": .standard,
        "0x200a": .max, "0x201f": .max,
    ]

    /// The first Apple audio device's family, connected ones first, from `system_profiler`.
    static func detect() -> AirPodsFamily {
        let process = Process(), pipe = Pipe()
        process.executableURL = URL(fileURLWithPath: "/usr/sbin/system_profiler")
        process.arguments = ["SPBluetoothDataType", "-json", "-detailLevel", "basic"]
        process.standardOutput = pipe
        process.standardError = FileHandle.nullDevice
        guard (try? process.run()) != nil else { return .unknown }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let info = (root["SPBluetoothDataType"] as? [[String: Any]])?.first else { return .unknown }
        for key in ["device_connected", "device_not_connected"] {
            for entry in info[key] as? [[String: Any]] ?? [] {
                for case let device as [String: Any] in entry.values {
                    guard (device["device_vendorID"] as? String)?.lowercased() == "0x004c",
                          let product = (device["device_productID"] as? String)?.lowercased(),
                          let family = productIDs[product] else { continue }
                    return family
                }
            }
        }
        return .unknown
    }
}

/// The detailed AirPods Pro model (Apple's AR model, not part of this repository; see `DetailedModel`), split into the
/// pair of earbuds and the case with its hinged lid, each centered and scaled to the scene.
@MainActor
struct RealisticAirPods {
    let earbuds: SCNNode
    let chargingCase: SCNNode
    let lid: SCNNode?
    /// The lid's pose as Apple's model has it (open), and one resting shut on the body's rim.
    let lidOpenPose: (position: SCNVector3, angles: SCNVector3)?
    let lidClosedPose: (position: SCNVector3, angles: SCNVector3)?

    /// Fine placement of the shut lid, in model units.
    static var lidNudge = SCNVector3(0, -0.3, 0)
    /// Hero poses for the earbuds (left, right): position offset and rotation about each bud's own center.
    static var budPoses: [(offset: SCNVector3, angles: SCNVector3)] = [
        (SCNVector3(-0.2, 0.1, -0.2), SCNVector3(-0.25, 0.35, 0.3)),
        (SCNVector3(0.35, -0.25, 0.5), SCNVector3(-0.15, -0.25, -0.35)),
    ]
    /// The file the user added wins; otherwise one that was in Resources/ when this copy was built.
    static var modelURL: URL? { DetailedModel.isAdded ? DetailedModel.addedURL : DetailedModel.bundledURL }
    private static var cached: SCNScene?
    static func resetCache() { cached = nil }

    static func load() -> RealisticAirPods? {
        guard let url = modelURL else { return nil }
        if cached == nil { cached = try? SCNScene(url: url, options: [.checkConsistency: false]) }
        guard let source = cached else { return nil }
        // Named groups in the bundled model: the two earbuds, the case body, and the lid (its origin is the hinge).
        func find(_ name: String) -> SCNNode? { source.rootNode.childNode(withName: name, recursively: true) }
        guard let budA = find("BLvfImZvTRtJYtd"), let budB = find("bqtvQbjelRVbbzz"),
              let body = find("ZnPUFrNzvqVdFKc") else { return nil }
        let buds = [budA, budB]
        let lidSource = find("kpaqGvvhsGowTJD")
        let caseParts = [body] + (lidSource.map { [$0] } ?? [])
        let pair = SCNNode()
        for (index, bud) in buds.sorted(by: { $0.worldPosition.x < $1.worldPosition.x }).enumerated() {
            let copy = bud.clone()
            copy.transform = bud.worldTransform
            // Each bud turns about its own center and gets a wrapper so it can bob on its own.
            let (lo, hi) = copy.boundingBox
            let center = copy.convertPosition(SCNVector3((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, (lo.z + hi.z) / 2), to: nil)
            let posed = SCNNode()
            posed.position = center
            copy.position = SCNVector3(copy.position.x - center.x, copy.position.y - center.y, copy.position.z - center.z)
            posed.addChildNode(copy)
            if index < budPoses.count {
                let pose = budPoses[index]
                posed.position = SCNVector3(center.x + pose.offset.x, center.y + pose.offset.y, center.z + pose.offset.z)
                posed.eulerAngles = pose.angles
            }
            let holder = SCNNode()
            holder.addChildNode(posed)
            pair.addChildNode(holder)
        }
        let box = SCNNode()
        var lid: SCNNode?
        for part in caseParts {
            let copy = part.clone()
            copy.transform = part.worldTransform
            box.addChildNode(copy)
            if part === lidSource { lid = copy }
        }
        var openPose: (SCNVector3, SCNVector3)?, closedPose: (SCNVector3, SCNVector3)?
        if let lid, let bodyCopy = box.childNodes.first(where: { $0 !== lid }) {
            openPose = (lid.position, lid.eulerAngles)
            let (lo, hi) = lid.boundingBox, (bodyLo, bodyHi) = bodyCopy.boundingBox
            let bodyTop = bodyCopy.convertPosition(SCNVector3(0, bodyHi.y, 0), to: box).y
            let bodyMidZ = bodyCopy.convertPosition(SCNVector3(0, 0, (bodyLo.z + bodyHi.z) / 2), to: box).z
            // Shut: no tilt, its lower edge on the rim, centered front to back.
            closedPose = (SCNVector3(lid.position.x + lidNudge.x, bodyTop - lo.y + lidNudge.y, bodyMidZ - (lo.z + hi.z) / 2 + lidNudge.z), SCNVector3(0, lid.eulerAngles.y, lid.eulerAngles.z))
            lid.position = closedPose!.0
            lid.eulerAngles = closedPose!.1
        }
        return RealisticAirPods(earbuds: fit(pair, width: 3.3, turn: 0.0), chargingCase: fit(box, width: 2.3, turn: -0.35), lid: lid,
                                lidOpenPose: openPose.map { (position: $0.0, angles: $0.1) },
                                lidClosedPose: closedPose.map { (position: $0.0, angles: $0.1) })
    }

    /// Wraps a node so it is centered on the origin, `width` wide, facing the camera.
    private static func fit(_ node: SCNNode, width: CGFloat, turn: CGFloat) -> SCNNode {
        let (lo, hi) = node.boundingBox
        let scale = width / max(hi.x - lo.x, 0.001)
        node.position = SCNVector3(-(lo.x + hi.x) / 2, -(lo.y + hi.y) / 2, -(lo.z + hi.z) / 2)
        let scaled = SCNNode()
        scaled.scale = SCNVector3(scale, scale, scale)
        scaled.addChildNode(node)
        let outer = SCNNode()
        outer.eulerAngles = SCNVector3(0, turn, 0)
        outer.addChildNode(scaled)
        return outer
    }
}

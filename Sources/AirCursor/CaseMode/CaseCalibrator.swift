import Foundation

/// Learns which way the case turns for "right" and "up", without on-screen targets.
///
/// Relative pointing only needs those two directions, not the screen's edges, so calibration is three
/// held poses: pointing at the screen, then turned to the right, then tilted up. Each is captured once the
/// case has stayed still for a moment, so no button press is needed while both hands hold the case.
struct CaseCalibrator {
    enum Step: Equatable { case center, right, up, done }
    static let stillFor = 0.6, stillSpread = 1.5 * Double.pi / 180
    static let minimumTurn = 8 * Double.pi / 180, maximumTurn = 75 * Double.pi / 180

    private(set) var step = Step.center
    private(set) var center: Pose?, right: Pose?, up: Pose?
    private var window: [MotionFrame] = []

    var instruction: String {
        switch step {
        case .center: "Point the case at the middle of your screen and hold still."
        case .right: "Now turn it to the right, about a hand's width, and hold still."
        case .up: "Now tilt it up, about a hand's width, and hold still."
        case .done: "Calibrated."
        }
    }

    /// Feeds a pose. Returns true when this frame completed a step.
    mutating func feed(_ frame: MotionFrame) -> Bool {
        guard step != .done else { return false }
        window.append(frame)
        while let first = window.first, frame.t - first.t > Self.stillFor + 0.2 { window.removeFirst() }
        guard let first = window.first, frame.t - first.t >= Self.stillFor,
              let mean = Pose.mean(window.map(\.pose)),
              window.allSatisfy({ $0.pose.rotation(from: mean).length <= Self.stillSpread }) else { return false }
        switch step {
        case .center:
            center = mean
        case .right:
            guard let center, Self.turned(mean, from: center) else { return false }
            right = mean
        case .up:
            guard let center, let right, Self.turned(mean, from: center) else { return false }
            let a = right.rotation(from: center), b = mean.rotation(from: center)
            guard abs(a.dot(b)) / (a.length * b.length) <= 0.88 else { return false }
            up = mean
        case .done:
            return false
        }
        step = step == .center ? .right : step == .right ? .up : .done
        window.removeAll()
        return true
    }

    static func turned(_ pose: Pose, from center: Pose) -> Bool {
        let angle = pose.rotation(from: center).length
        return angle >= minimumTurn && angle <= maximumTurn
    }
}

import Foundation

/// Where pointer motion comes from.
public enum InputSource: String, Codable, CaseIterable, Identifiable, Sendable {
    /// Head tracking while wearing the AirPods (CoreMotion).
    case head
    /// The closed charging case held in the hand, with the AirPods inside it.
    case closedCase

    public var id: String { rawValue }
    public var displayName: String {
        switch self {
        case .head: "Head (wear AirPods)"
        case .closedCase: "Case (hold the closed case)"
        }
    }
}

/// A modifier key that, while held, switches what case motion does.
public enum HoldKey: String, Codable, CaseIterable, Identifiable, Sendable {
    case none
    case leftOption, rightOption
    case leftControl, rightControl
    case leftCommand, rightCommand
    case leftShift, rightShift
    case fn

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .none: "Off"
        case .leftOption: "Left ⌥ Option"
        case .rightOption: "Right ⌥ Option"
        case .leftControl: "Left ⌃ Control"
        case .rightControl: "Right ⌃ Control"
        case .leftCommand: "Left ⌘ Command"
        case .rightCommand: "Right ⌘ Command"
        case .leftShift: "Left ⇧ Shift"
        case .rightShift: "Right ⇧ Shift"
        case .fn: "fn / Globe"
        }
    }

    // CGEventFlags device-independent masks and the device-dependent side bits (IOLLEvent.h).
    static let shiftMask: UInt64 = 0x20000, controlMask: UInt64 = 0x40000
    static let optionMask: UInt64 = 0x80000, commandMask: UInt64 = 0x100000, fnMask: UInt64 = 0x800000

    var masks: (any: UInt64, side: UInt64)? {
        switch self {
        case .none: nil
        case .leftControl: (Self.controlMask, 0x01)
        case .leftShift: (Self.shiftMask, 0x02)
        case .rightShift: (Self.shiftMask, 0x04)
        case .leftCommand: (Self.commandMask, 0x08)
        case .rightCommand: (Self.commandMask, 0x10)
        case .leftOption: (Self.optionMask, 0x20)
        case .rightOption: (Self.optionMask, 0x40)
        case .rightControl: (Self.controlMask, 0x2000)
        case .fn: (Self.fnMask, 0)
        }
    }

    /// True if this key is down in raw `CGEventFlags` bits.
    public func isDown(inFlags raw: UInt64) -> Bool {
        guard let masks else { return false }
        return raw & masks.any != 0 && (masks.side == 0 || raw & masks.side != 0)
    }
}

/// Settings for pointing with the closed case.
public struct CaseSettings: Codable, Equatable, Sendable {
    /// The case is held in a hand that steadies far better than a head turns, so it gets its own
    /// pointer tuning: a slightly larger dead zone and more smoothing remove hand tremor.
    public var pointer: PointerSettings = {
        var p = PointerSettings()
        p.sensitivity = 1.2
        p.deadzone = 4.0
        p.smoothing = 0.6
        p.acceleration = 0.8
        return p
    }()
    /// A tap on the back of the case counts as its own trigger (right click by default).
    public var backTapEnabled: Bool = true
    /// How long to wait for a second or third tap before a single tap fires. Shorter is snappier;
    /// a single tap fires at once when double and triple taps do nothing.
    public var multiTapWindow: Double = 0.32
    /// Hold to scroll: the pointer stays put and moving the case scrolls.
    public var scrollHoldKey: HoldKey = .leftOption
    /// Hold to drag: the button goes down while held and comes up on release.
    public var dragHoldKey: HoldKey = .leftCommand
    /// A short click sound on each tap.
    public var tapSound: Bool = true

    public init() {}

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = CaseSettings()
        pointer = c.value(.pointer, default: d.pointer)
        backTapEnabled = c.value(.backTapEnabled, default: d.backTapEnabled)
        multiTapWindow = c.value(.multiTapWindow, default: d.multiTapWindow)
        scrollHoldKey = c.value(.scrollHoldKey, default: d.scrollHoldKey)
        dragHoldKey = c.value(.dragHoldKey, default: d.dragHoldKey)
        tapSound = c.value(.tapSound, default: d.tapSound)
    }
}

/// Groups front taps on the case into single, double and triple taps.
///
/// A tap that could still become a double or triple waits `window` seconds. When the longer
/// sequences do nothing, there is nothing to wait for and the tap fires at once.
public struct CaseTapSequencer: Sendable {
    private var count = 0
    private var last: TimeInterval = -.infinity

    public init() {}

    public mutating func reset() { count = 0; last = -.infinity }

    /// Registers a front tap. `longest` is the longest sequence bound to an action (1, 2 or 3).
    public mutating func tap(at time: TimeInterval, window: Double, longest: Int) -> Trigger? {
        count = time - last <= window ? count + 1 : 1
        last = time
        if count >= max(1, min(3, longest)) {
            let fired = Self.trigger(for: count)
            reset()
            return fired
        }
        return nil
    }

    /// Fires a waiting sequence once no further tap came in time.
    public mutating func poll(now: TimeInterval, window: Double) -> Trigger? {
        guard count > 0, now - last > window else { return nil }
        let fired = Self.trigger(for: count)
        reset()
        return fired
    }

    static func trigger(for count: Int) -> Trigger {
        switch count {
        case ...1: .caseTap
        case 2: .caseDoubleTap
        default: .caseTripleTap
        }
    }
}

/// A back push this soon after a front tap (or the reverse) is that tap's rebound.
public struct CaseTapArbiter: Sendable {
    public static let echo: TimeInterval = 0.35
    private var last: (back: Bool, time: TimeInterval)?

    public init() {}

    public mutating func accept(back: Bool, at time: TimeInterval) -> Bool {
        if let last, last.back != back, abs(time - last.time) < Self.echo { return false }
        last = (back, time)
        return true
    }
}

extension ActionMap {
    /// The longest front-tap sequence that does something, so single taps don't wait needlessly.
    public var longestCaseTapSequence: Int {
        if self[.caseTripleTap] != .none { return 3 }
        if self[.caseDoubleTap] != .none { return 2 }
        return 1
    }
}

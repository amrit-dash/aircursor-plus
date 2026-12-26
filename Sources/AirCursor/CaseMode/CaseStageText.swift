import CoreGraphics
import Foundation

enum SetupLink:Equatable {case idle,openLid,connecting,closeLid,turnUpright,holdStill,connected}

extension ClosedCaseStage {
    /// What to do now, in a few words, for the case setup panel.
    var instruction:(title:String,detail:String){
        switch self {
        case .off:return ("Not connected","Put both AirPods in the case and close it, then press Connect.")
        case .openLid:return ("Open the lid","Keep it open until you're asked to close it.")
        case .connecting:return ("Connecting…","Keep the lid open.")
        case .closeLid:return ("Close the lid","Then set the case down on a flat surface for a moment.")
        case .settling:return ("Turn the case upright","Hold it the way you'll point with it.")
        case .holding:return ("Hold still","Measuring the sensor's resting offset.")
        case .calibrating:return ("Calibrate","Point at the center of the screen, then aim right and up when asked.")
        case .ready:return ("Paused","Resume pointing from the menu bar or with the tracking shortcut.")
        case .pointing:return ("Pointing","Move the case to move the pointer. Tap the front to click.")
        }
    }
}

/// Offline check helper used by the case engine's built-in checks.
func selfCheck(_ condition:@autoclosure ()->Bool,_ message:String="",file:StaticString=#fileID,line:UInt=#line){
    if !condition(){fputs("Self-check failed at \(file):\(line) \(message)\n",stderr);exit(1)}
}
func screenPoint(_ normalized: CGPoint, bounds: CGRect) -> CGPoint {
    CGPoint(x: bounds.minX + 1 + normalized.x * (bounds.width - 2),
            y: bounds.minY + 1 + normalized.y * (bounds.height - 2))
}


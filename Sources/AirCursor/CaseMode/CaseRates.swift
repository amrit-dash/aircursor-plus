import Foundation

/// Turns two consecutive case orientations into turning rates along the calibrated screen axes.
///
/// `right` and `up` are the rotation vectors (radians, case frame) that aimed the case from the screen's
/// center toward its right and top edges during calibration. The rotation between the two poses, per
/// second, projected onto each, says how fast the aim moves right and up, in degrees per second.
/// Relative rates feed AirCursor's mapper and 120 Hz smoother, so tremor below the dead zone never moves
/// the pointer and nothing depends on the case pointing exactly where it was calibrated.
func caseScreenRates(from previous:[Double],to current:[Double],seconds dt:Double,right:[Double],up:[Double])->(horizontal:Double,vertical:Double)?{
    guard previous.count==4,current.count==4,right.count==3,up.count==3,dt>0.001,dt<0.25 else{return nil}
    // delta = previous⁻¹ · current, the turn in the case's own frame.
    let a=[previous[0],-previous[1],-previous[2],-previous[3]],b=current
    var d=[a[0]*b[0]-a[1]*b[1]-a[2]*b[2]-a[3]*b[3],
           a[0]*b[1]+a[1]*b[0]+a[2]*b[3]-a[3]*b[2],
           a[0]*b[2]-a[1]*b[3]+a[2]*b[0]+a[3]*b[1],
           a[0]*b[3]+a[1]*b[2]-a[2]*b[1]+a[3]*b[0]]
    if d[0]<0{d=d.map{-$0}}
    let n=(d[1]*d[1]+d[2]*d[2]+d[3]*d[3]).squareRoot()
    let angle=2*atan2(n,d[0])
    let axis=n<1e-12 ? [0.0,0,0]:[d[1]/n,d[2]/n,d[3]/n]
    let omega=axis.map{$0*angle/dt*180/Double.pi}
    func unit(_ v:[Double])->[Double]?{let l=(v[0]*v[0]+v[1]*v[1]+v[2]*v[2]).squareRoot();return l<1e-9 ? nil:v.map{$0/l}}
    guard let r=unit(right),let u=unit(up) else{return nil}
    let h=omega[0]*r[0]+omega[1]*r[1]+omega[2]*r[2],v=omega[0]*u[0]+omega[1]*u[1]+omega[2]*u[2]
    guard h.isFinite,v.isFinite else{return nil}
    return (h,v)
}

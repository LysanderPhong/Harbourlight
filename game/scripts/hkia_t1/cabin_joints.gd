extends RefCounted
# All visible parts feed the cabin's existing material and MultiMesh buckets.
# The walking surface is still the analytic height in Cabin.level().
static func finish(c):
 var seat=c.origin
 var toe=Vector3(0,c.drop,15.5)
 var tilt=Basis(Vector3.RIGHT,-atan(c.drop/15.5))
 # Two independent sill leaves overlap the central riser even on uphill ramps.
 c.box(toe-Vector3.UP*.173,Vector3(3.31,.288,.66),"2f3536",c.METAL)
 c.box(Vector3(0,-.183,.014),Vector3(3.3,.27,.25),"2f3536",c.METAL)
 c.box(toe+Vector3(0,.006,.186),Vector3(2.91,.013,.17),"9a968a",c.METAL)
 for j in 4:
  c.box(toe+Vector3(0,.014,.138+.033*j),Vector3(2.88,.005,.013),"33383a",c.PANEL)
 for side in [-1.,1.]:
  # Internal rubber boots cover the moving sleeve where the slope flattens.
  c.box(toe+Vector3(side*1.457,.145,.052),Vector3(.099,.382,.37),c.JOINT,c.PANEL)
  c.runner(side*1.437,.034,.036,.073,"26313b",c.FABRIC)
  # Chrome sill bolts catch the warm lamp light.
  for j in [0,3,6,9]:
   var z=j*15.5/9.
   for k in 6:
    c.part(0,c.run_at(side*(.19+.218*k),.014,z+.078),Vector3(.017,.005,.017),tilt,c.SILVER,c.METAL,.0)
  # Recessed foot-level wayfinding lenses, warm white rather than cyan.
  for j in 9:
   var z=(j+.5)*15.5/9.
   c.part(0,c.run_at(1.427*side,.113,z),Vector3(.015,.043,.136),tilt,"ffe8c9",c.BASIC,.95)
  c.box(Vector3(2.182,c.drop-.12,17.+side*.824),Vector3(2.26,.212,.255),c.JOINT,c.METAL)
 # Transfer plate inside the L1 door, with a recessed footwell and track.
 c.box(seat+Vector3(-1.976,-.129,0),Vector3(.884,.214,1.683),c.JOINT,c.METAL)
 c.box(seat+Vector3(-1.726,.008,0),Vector3(.127,.012,1.444),"b9b6aa",c.METAL)
 for k in [-1,1]:
  c.box(seat+Vector3(-1.726+k*.038,.015,0),Vector3(.011,.009,1.41),c.JOINT,c.PANEL)
 # Low aisle marker lights at each cross-passage. Offset from the carpet trims.
 var end=c.length_m()
 for z in [1.14,12.84,lerpf(14.,end-2.65,.5),end-2.31]:
  for side in [-1.,1.]:
   var base=seat+Vector3(.851*side,.01,z)
   c.box(base,Vector3(.266,.009,.091),c.JOINT,c.METAL)
   for j in [-1,0,1]:
    c.box(base+Vector3(j*.074,.006,0),Vector3(.046,.006,.023),"ffe2b4",c.BASIC,.0,.85)
 # Note: overhead passenger service units now live on the bin soffit in
 # cabin.gd (three reading-light / gasper modules per bin), which aligns
 # them with the seat rows instead of a second flush ceiling panel.

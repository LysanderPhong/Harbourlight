extends RefCounted
# Passenger pose offsets, relative to the cushion origin. Leave walking,
# bus and rail rigs unchanged. Positive local Z is aft in the cabin.
static func rest(h,base:Vector3,load0:float,seconds:float):
 var breath=sin(seconds*1.28)
 var sway=sin(seconds*.49)
 var lean=1.-load0
 h.position=base+Vector3(.0,.504+.026*lean-(h.base.y-.113)*h.scale.y,.006-.018*lean)
 h.rig.set_bone_pose_position(h.bones.root,h.base+Vector3(0,.0016*breath,0))
 h.rot("Spine",-.139+.102*lean+.004*breath,.012*sway,.009)
 h.rot("Chest",-.078+.065*lean-.003*breath,-.015*sway,-.015)
 h.rot("Head",.183-.079*lean+.007*breath,-.052+.089*sway,.052+.013*sway)
 for side in [-1.,1.]:
  var k="L" if side>0. else "R"
  h.rot("Thigh"+k,-1.467+.023*side,.036*side,.046*side)
  h.rot("Shin"+k,1.36+.046*side)
  h.rot("Foot"+k,.107-.061*side)
  h.rot("Arm"+k,-.207+.012*side+.108*lean,.024*side,-.077*side)
  h.rot("Elbow"+k,-.502+.025*side,-.315*side)
  h.rot("Hand"+k,-.026,-.262*side,.045*side)

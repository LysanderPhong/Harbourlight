extends RefCounted
# Position and optics for the waterfront at the eastern end of the Avenue of Stars.
const RAIL=Vector3(261.51,.079,195.96)
const EAST=.081
const FRAME=-.963
const TILT=.1104
const ANGLE=35.92
const DISTANCE=.95
var offset=Vector3.ZERO
var aim=.61
var low=1.318
var gap=.401
var depth=DISTANCE
var azimuth=FRAME
var tilt=TILT
var lens=ANGLE
var f=.036
var anchor=Transform3D.IDENTITY
var focus:CameraAttributesPractical
var clock=.0
func footing():
 return RAIL+Basis(Vector3.UP,EAST)*Vector3(.714,.0,-gap)
func pose(man,t:float):
 # The visitor faces across the harbour with weight shifted onto the nearer arm.
 var breathe=sin(t*1.279)
 var drift=sin(t*.497)
 man.pov(false)
 man.sling.show(false)
 man.visible=true
 man.rotation.y=EAST-.084
 man.rig.set_bone_pose_position(man.bones.root,man.base+Vector3(.019,-.017,.0))
 man.rig.set_bone_pose_rotation(man.bones.root,Quaternion.from_euler(Vector3(.101,-.014,.023)))
 man.rot("Spine",.137+.007*breathe,-.037,.043)
 man.rot("Chest",.106+.006*breathe,.036,.012)
 man.rot("Head",-.338+.016*breathe,-.457+.053*drift,-.036+.013*drift)
 for s in [-1.,1.]:
  var k="L" if s>0. else "R"
  man.rot("Thigh"+k,-.241+.071*s)
  man.rot("Shin"+k,.261)
  man.rot("Foot"+k,-.121-.071*s)
  man.rot("Arm"+k,-.998,-.155*s,.234*s)
  man.rot("Elbow"+k,-.759-.033*s,-.507*s,-.206*s)
  man.rot("Hand"+k,.475+.031*drift,.028*s,.013*s)
 if man.pulse:man.pulse.visible=false
 if man.suit and man.suit.get_blend_shape_count()>=3:
  var lid=fposmod(t,4.34)-3.715
  man.suit.set_blend_shape_value(0,.924*smoothstep(-.087,.0,lid)*(1.-smoothstep(.0,.128,lid)))
  man.suit.set_blend_shape_value(1,.711)
  man.suit.set_blend_shape_value(2,.593)
func frame(g,show=true):
 var p=footing()
 g.player.position=p
 g.avatar.position=Vector3.ZERO
 pose(g.avatar,clock)
 g.avatar.visible=show
 g.avatar.reset_physics_interpolation()
 var view=Vector3(sin(azimuth),.0,cos(azimuth))
 var right=Vector3(-view.z,.0,view.x)
 var eye=p+Vector3.UP*low-view*depth-right*aim+offset
 g.cam.position=eye
 g.cam.look_at(eye+view+Vector3.UP*tan(tilt),Vector3.UP)
 g.cam.fov=lens
 anchor=g.cam.transform
 g.cam.reset_physics_interpolation()
 if f>.0 and g.quality>0 and show:
  focus=CameraAttributesPractical.new()
  focus.dof_blur_near_enabled=true
  focus.dof_blur_near_distance=1.689
  focus.dof_blur_near_transition=1.428
  focus.dof_blur_amount=f
  g.cam.attributes=focus
 else:g.cam.attributes=null
func continuous(g,t:float):
 clock=t
 pose(g.avatar,t)
 var x=sin(.168*t)
 var y=sin(.245*t)
 var glide=Vector3(.026*x,.014*y,-.018*x)
 var swing=Basis(Vector3.UP,.0073*x)*Basis(Vector3.RIGHT,.0046*y)
 g.cam.transform=Transform3D(anchor.basis*swing,anchor.origin+anchor.basis*glide)
func seaward(g):
 var eye=Vector3(260.7,1.48,205.3)
 g.cam.position=eye
 g.cam.look_at(eye+Vector3(sin(FRAME),tan(TILT),cos(FRAME)),Vector3.UP)
 g.cam.fov=ANGLE
 g.cam.attributes=null
 g.cam.reset_physics_interpolation()
func clear(g):
 if g.cam.attributes==focus:g.cam.attributes=null
 g.avatar.pov(false)
 g.avatar.sling.show(not g.avatar.first_person)
 g.avatar.animate(.016,.0,false,false,.0)
 focus=null
 clock=.0

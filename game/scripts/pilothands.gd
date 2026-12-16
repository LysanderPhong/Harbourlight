extends RefCounted
# Both cameras solve the two shoulder-elbow-palm chains against their own
# steering ring. The wrist offset is in the character's bind pose, measured
# between the thumb and the three bent fingers, not at the wrist joint.
var rig:Skeleton3D
var skin:MeshInstance3D
var body:Node3D
var upper:int
var lower:int
var neck:int
var arms=[]
var drive_time=.0
var center=Vector3.ZERO
var tilt=.0
var radius=.0
var outer:Transform3D
var inv:Transform3D
var owner=false
var inside=false
var touch=[Vector3.ZERO,Vector3.ZERO]
var last_reach=.0
var angle=.0
var last_turn=5.
var cloth:Node3D
var legs=[]
var shoe_shift=.0
var gas=.0
var stop=.0
var pads=[]
var soles=[Vector3.ZERO,Vector3.ZERO]
const PEDALS=[Vector3(-.181,-.963,-.886),Vector3(.025,-.996,-.886),Vector3(.142,-1.017,-.886)]
const MAX_TRAVEL=Vector3(.0,-.011,-.029)
const FLIP=Basis(Vector3(-1,0,0),Vector3(0,1,0),Vector3(0,0,-1))

static func socket(t:int,spec:Array)->Vector3:
 if t>6:return Vector3(.468,1.396,-spec[0]*.5+.568)
 return Vector3(spec[1]*.211,spec[2]-.598,-.417-(.403 if t==5 else .0))

static func column_frame(t:int,spec:Array)->Transform3D:
 var pose=Basis(Vector3.RIGHT,-.816 if t>6 else -.328)
 return Transform3D(pose.scaled_local(Vector3.ONE*(1.126 if t>6 else 1.)),socket(t,spec))

func measure(node:Node3D,bones:Skeleton3D,mesh:MeshInstance3D,main:bool,cabin=false):
 rig=bones
 body=node
 skin=mesh
 owner=main
 inside=cabin
 upper=rig.find_bone("Chest")
 lower=rig.find_bone("Spine")
 neck=rig.find_bone("Head")
 for signum in [-1.,1.]:
  var key="L" if signum>0. else "R"
  var i=rig.find_bone("Arm"+key)
  var j=rig.find_bone("Elbow"+key)
  var k=rig.find_bone("Hand"+key)
  var h=rig.get_bone_pose_position(j)
  var a=rig.get_bone_pose_position(k)
  var pressure=.714 if main else .0
  if main and skin.get_blend_shape_count()>=3:skin.set_blend_shape_value(1 if signum<.0 else 2,pressure)
  arms.append({"i":i,"j":j,"k":k,"u":h.normalized(),"v":a.normalized(),"a":h.length(),"b":a.length(),"root":rig.get_bone_pose_position(i),"s":signum,"grip":Vector3(-signum*(.054 if main else .019),-.076 if main else -.082,.019)})
 return self

func seat(t:int,spec:Array):
 outer=column_frame(t,spec)
 center=outer.origin
 tilt=-.816 if t>6 else -.328
 radius=.174*(1.126 if t>6 else 1.)
 inv=body.transform.affine_inverse()
 last_turn=5.
 animate(.0,.0,.0,.0)

func sleeves(parent:Node3D,actor,library=null):
 cloth=preload("res://people/driverseat.glb").instantiate()
 parent.add_child(cloth)
 var skeleton=cloth.find_child("Skeleton3D",true,false)
 var garment:MeshInstance3D=cloth.find_child("Costume",true,false)
 garment.set_surface_override_material(0,actor.tweed)
 garment.set_surface_override_material(1,actor.suit.get_active_material(1))
 garment.set_surface_override_material(2,actor.skin)
 garment.layers=4
 garment.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 measure(cloth,skeleton,garment,true,true)
 cloth.rotation.y=PI
 cloth.position=Vector3(.0,-.643-rig.get_bone_pose_position(0).y,.0645)
 center=Vector3(.0,-.383,-.468)
 tilt=-.328
 radius=.1735
 inv=body.transform.affine_inverse()
 for slot in 2:
  var name_tag="L" if slot==0 else "R"
  var thigh=rig.find_bone("Thigh"+name_tag)
  var shin=rig.find_bone("Shin"+name_tag)
  var boot=rig.find_bone("Foot"+name_tag)
  var t=rig.get_bone_pose_position(shin)
  var l=rig.get_bone_pose_position(boot)
  legs.append({"i":thigh,"j":shin,"k":boot,"hip":rig.get_bone_global_pose(thigh).origin,"u":t.normalized(),"v":l.normalized(),"a":t.length(),"b":l.length(),"pole":Vector3(.172 if slot==0 else -.172,1.,.12)})
  if library:
   var pedal=library.instance("pedal"+str(slot+1),parent,PEDALS[slot+1])
   pedal.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   pedal.layers=4
   pads.append(pedal)
 pedal_pose(.0,false,.0)
 animate(.0,.0,.0,.0)
 return self

# Target the front of the boot's measured sole, then solve back to the hip.
# This keeps the ankle low when crossing from the accelerator to the brake.
func place_boot(slot:int,point:Vector3,rake:float):
 var bone:Dictionary=legs[slot]
 var lean=Basis(Vector3.RIGHT,-rake)
 var contact=Vector3(-.0109 if slot==0 else .0109,-.0635,.2088)
 var goal=inv*point-lean*contact
 var dir=goal-bone.hip
 var d=clampf(dir.length(),absf(bone.a-bone.b)+.001,bone.a+bone.b-.001)
 var unit=dir.normalized()
 var mid=(bone.a*bone.a-bone.b*bone.b+d*d)/(2.*d)
 var h=sqrt(maxf(.00001,bone.a*bone.a-mid*mid))
 var joint=unit*mid+bone.pole.slide(unit).normalized()*h
 var a=Quaternion(bone.u,joint.normalized())
 var b=Quaternion(bone.v,(unit*d-joint).normalized())
 rig.set_bone_pose_rotation(bone.i,a)
 rig.set_bone_pose_rotation(bone.j,(a.inverse()*b).normalized())
 rig.set_bone_pose_rotation(bone.k,(b.inverse()*lean.get_rotation_quaternion()).normalized())
 soles[slot]=point

func pedal_pose(dt:float,braking:bool,demand:float):
 if not inside:return
 var prev=shoe_shift
 var old_gas=gas
 var old_stop=stop
 shoe_shift=move_toward(shoe_shift,1. if braking else .0,dt*6.714)
 var push=smoothstep(.855,1.,shoe_shift)
 var power=absf(demand)*(1.-smoothstep(.0,.124,shoe_shift)) if not braking else .0
 gas=move_toward(gas,power,dt*(15.3 if power<gas else 8.7))
 stop=move_toward(stop,push,dt*16.24)
 if dt>.0 and prev==shoe_shift and old_gas==gas and old_stop==stop:return
 var point_a=PEDALS[2]+MAX_TRAVEL*gas
 var point_b=PEDALS[1]+MAX_TRAVEL*stop
 if not pads.is_empty():
  pads[0].position=point_b
  pads[1].position=point_a
 var lane=smoothstep(.0,1.,shoe_shift)
 var mid=sin(shoe_shift*PI)
 var pos=point_a.lerp(point_b,lane)+Vector3(.0,.012+.019*mid,.031+.048*mid)
 place_boot(1,pos,lerpf(.529-.051*gas,.628-.049*stop,lane)+mid*.032)
 if dt==.0:place_boot(0,PEDALS[0]+Vector3(.0,.002,.031),.713)

func flex(shoulder:Transform3D,arm:Dictionary,wrist:Vector3,hand:Basis):
 var start=shoulder*arm.root
 var arrow=wrist-start
 var length=clampf(arrow.length(),absf(arm.a-arm.b)+.002,arm.a+arm.b-.003)
 last_reach=maxf(last_reach,arrow.length()-length)
 var unit=arrow.normalized()
 var pole=Vector3(arm.s*.493,-1.,-.346)
 var mid=(arm.a*arm.a-arm.b*arm.b+length*length)/(2.*length)
 var r=sqrt(maxf(.00001,arm.a*arm.a-mid*mid))
 var joint=unit*mid+pole.slide(unit).normalized()*r
 var hand_vector=unit*length-joint
 var qa=Quaternion(arm.u,joint.normalized())
 var qb=Quaternion(arm.v,hand_vector.normalized())
 var parent=shoulder.basis.orthonormalized().get_rotation_quaternion()
 rig.set_bone_pose_rotation(arm.i,(parent.inverse()*qa).normalized())
 rig.set_bone_pose_rotation(arm.j,(qa.inverse()*qb).normalized())
 rig.set_bone_pose_rotation(arm.k,(qb.inverse()*hand.get_rotation_quaternion()).normalized())

func animate(dt:float,steer:float,lean:float,brake:float):
 drive_time+=dt
 if not owner and absf(steer-last_turn)<.035:return
 last_turn=steer
 var f=sin(drive_time*2.31)
 var acceleration=clampf(-brake*1.24,-.038,.076)
 var side=clampf(lean*.693,-.038,.038)
 rig.set_bone_pose_rotation(lower,Quaternion.from_euler(Vector3(.043+.009*f+acceleration,.034*steer,-side)))
 rig.set_bone_pose_rotation(upper,Quaternion.from_euler(Vector3(.029+.006*f+acceleration*.36,.042*steer,-side*.5)))
 if not inside:
  var attention=.024*sin(drive_time*.875)
  rig.set_bone_pose_rotation(neck,Quaternion.from_euler(Vector3(-.064-.017*f-acceleration,.174*steer+attention,.026*steer+side)))
  if owner and skin.get_blend_shape_count()>0:
   var n=fposmod(drive_time,4.573)
   var close=smoothstep(2.64,2.721,n)*(1.-smoothstep(2.75,2.817,n))
   skin.set_blend_shape_value(0,close)
 # On a tight bend the driver feeds the rim through the palms to avoid
 # crossing over the centre boss. Slip begins only beyond half a turn input.
 var shoulders=rig.get_bone_global_pose(upper)
 angle=steer*1.756
 var grip_turn=angle
 if absf(angle)>.526:grip_turn=signf(angle)*(.526+.156*tanh((absf(angle)-.526)/.156))
 var slope=Basis(Vector3.RIGHT,tilt)
 last_reach=.0
 var m=0
 for arm in arms:
  var a=grip_turn-arm.s*.394
  var wheel=slope*Basis(Vector3.BACK,a)
  var point=center+wheel*Vector3(-arm.s*radius,.0,.0)
  var wrist_axis=FLIP*wheel*FLIP*Basis(Vector3.RIGHT,-PI*.5)
  var local=inv*point-wrist_axis*arm.grip
  flex(shoulders,arm,local,wrist_axis)
  touch[m]=point
  m+=1

func offset()->float:
 var error=.0
 for m in 2:
  var joint=rig.get_bone_global_pose(arms[m].k)
  var grip=body.transform*(joint*arms[m].grip)
  error=maxf(error,grip.distance_to(touch[m]))
 return error

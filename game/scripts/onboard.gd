extends RefCounted
# Individual leisure poses. Geometric contacts are solved in each passenger's
# own skeleton reference space after the torso has moved, including on the train.
var activity=""
var item:MeshInstance3D
var clock=.0
var tempo=1.
var lean=Vector2.ZERO
var glance=Vector2.ZERO
var jitter=.0
var floor_level=.0
var spread=.0
var near=.0
var reached=.0
var pressure=.0
static var handset_data={}
static var carry_data={}
static var supports={}
var legs=[]
var shift=.0
var holding=false
var contact=[]
var holds=[]
var touch_level=.0
var articulated=false
func preset(row):
 return [Vector3(row[0],row[1],row[2]),Quaternion(row[3],row[4],row[5],row[6]).normalized(),row[7]]
func handset(p,arm,amount:float)->float:
 var q=holds[2] if arm.sign>0. else holds[0]
 var tap=.0 if arm.sign>.0 else amount
 var at=item.transform*(q[0].lerp(holds[1][0],tap))
 var finger=q[1].slerp(holds[1][1],tap)
 var orientation=(item.quaternion*finger).normalized()
 var chest=p.rig.get_bone_global_pose(p.bones.Chest)
 p.reach(arm,chest,at,.0,.0,orientation)
 var end_pose=p.rig.get_bone_global_pose(arm.k)
 reached=maxf(reached,end_pose.origin.distance_to(at))
 return lerpf(q[2],holds[1][2],tap)

func begin(p,b,action:String,foot_level:float,offset:float):
 activity=action
 floor_level=foot_level
 jitter=offset
 clock=17.31*offset+3.211*p.phase_offset
 tempo=.754+.574*offset
 spread=.043+.076*offset
 near=.076*sin(phase_of(p))
 p.workplace=[]
 p.work("aboard",-1,offset)
 if p.phone:
  p.phone.visible=false
  p.phone.queue_free()
  p.phone=null
 p.reading=false
 if activity=="chat" or activity=="article":
  item=b.instance("handset0" if action=="chat" else "handset1",p)
  if handset_data.is_empty():handset_data=JSON.parse_string(FileAccess.get_file_as_string("res://world/palms.hkd"))
  for a in handset_data.get(p.skin_id,[]):holds.append(preset(a))
  articulated=holds.size()==3 and p.suit and p.suit.get_blend_shape_count()>=7
 if activity in ["news","shop"]:
  if carry_data.is_empty():carry_data=JSON.parse_string(FileAccess.get_file_as_string("res://world/carriers.hkd"))
  if p.suit and p.suit.get_blend_shape_count()>=7:
   for data in carry_data.get(p.skin_id,{}).get(activity,[]):contact.append(preset(data))
 if activity=="news":item=b.instance("eveningpaper",p)
 if activity=="shop":
  item=b.instance("bookcarrier",p)
  if supports.is_empty():supports=JSON.parse_string(FileAccess.get_file_as_string("res://world/lapfit.hkd"))
  for row in supports.get(p.skin_id,[]):
   var points=[]
   for q in row:points.append([p.bones[q[0]],Vector3(q[1],q[2],q[3]),q[4]])
   legs.append(points)
  item.position=Vector3(-.034,p.base.y+.133,.234)
  item.rotation=Vector3(-.129,.066,.0)
 play(p,.0)

func phase_of(p):return p.phase_offset*TAU
func hands(p,arm,centre:Vector3,tilt:float,twist:float):
 # Target the interior of the fingers, leaving room for the edge of the prop.
 var hand=Quaternion(Vector3.BACK,arm.sign*twist)*Quaternion(Vector3.RIGHT,tilt)
 var dst=centre-hand*Vector3(-.013*arm.sign,-.073,.012)
 var shoulders=p.rig.get_bone_global_pose(p.bones.Chest)
 p.reach(arm,shoulders,dst,tilt,twist)
 var actual=p.rig.get_bone_global_pose(arm.k)*Vector3(-.013*arm.sign,-.073,.012)
 reached=maxf(reached,actual.distance_to(centre))

func sit(p):
 var root=p.rig.get_bone_global_pose(p.bones.root)
 var hip_rotation=root.basis.orthonormalized().get_rotation_quaternion()
 for d in p.leg_data:
  var s=d.side
  var rest=root*d.hip
  var corner=.072*s+near
  var gap=.04+.041*jitter
  var plane=(floor_level-p.position.y)/p.scale.y+d.rest.y
  var z=rest.z+d.a*(.89+.102*s*sin(4.671*jitter))+.039
  var ankle=Vector3(rest.x+s*gap,plane,z)
  p.steps.pose_leg(d,p.rig,rest,hip_rotation,ankle,s*(spread+.088),Quaternion(Vector3.UP,corner))

# Offline fitting stores only the few thigh vertices that can support the
# bottom of the bag. Project them after leg IK, before reaching for it.
func lap(p,delta:float):
 if not p.sitting or legs.is_empty():return
 var local=item.transform.affine_inverse()
 var top=-.18
 for row in legs:
  var k=Vector3.ZERO
  for f in row:k+=(p.rig.get_bone_global_pose(f[0])*f[1])*f[2]
  var v=local*k
  var h=v.y-1.31*maxf(.0,absf(v.x)-.141)-1.13*maxf(.0,absf(v.z)-.057)
  top=maxf(top,h)
 var target=(top-.002)/maxf(.8,item.basis.y.y)
 if not holding or delta<.0001:shift=target
 else:shift=lerpf(shift,target,1.-exp(-25.*delta))
 holding=true
 item.position.y+=shift

func play(p,delta:float):
 clock+=delta*tempo
 var t=clock
 var idle=sin(t*1.611+phase_of(p))
 var still=sin(t*.738+phase_of(p))
 var cross=.038*still+.019*idle
 var screen=activity=="chat" or activity=="article"
 var page=activity=="news"
 var resting=activity=="sleep"
 var books=activity=="shop"
 var touch=smoothstep(.311,.847,sin(t*1.537+.172*cos(t*.646)))
 var gaze=smoothstep(.781,.968,sin(t*.611+1.327))
 var nod=smoothstep(.486,.944,sin(t*.655)) if resting else .0
 var low=screen or page
 var roll=p.basis.orthonormalized().inverse()*Vector3(lean.x,.0,lean.y)
 if p.sitting:
  p.rig.set_bone_pose_position(p.bones.root,p.base+Vector3(.003*still,.002*idle,.005*idle))
  sit(p)
 var bend=.112 if screen else .081 if page else -.086 if resting else .034
 if not p.sitting:bend-=.023
 p.rot("Spine",bend+.013*idle+roll.z*.413,.036*still,-.016*still-roll.x*.441)
 p.rot("Chest",bend*.564+.012*idle+roll.z*.291,.061*still,-roll.x*.266)
 var head_angle=(.389 if screen else .267 if page else .034)*(.98-.919*gaze)+.037*idle
 var turn=.153*sin(t*.232)+.315*gaze
 if low:turn=turn*.43-.069 if page else turn*.74-.088
 if glance.y>.0001:
  head_angle=lerpf(head_angle,-.134,glance.y*.889)
  turn=lerpf(turn,glance.x,glance.y*.897)
 if resting:
  head_angle=-.139+nod*.473+.028*idle
  turn=.166+.031*still
  if p.suit and p.suit.get_blend_shape_count()>0:p.suit.set_blend_shape_value(0,.961)
 p.rot("Head",head_angle,turn,.016*idle+.112*nod+roll.x*.431)
 var grip=Vector3.ZERO
 var angle=.0
 var rotation=.0
 if screen:
  grip=Vector3(.008+.016*still,p.base.y+(.314 if p.sitting else .271)+.024*idle-.061*gaze,.396+.014*still)
  angle=.428+.074*still-.035*gaze
  rotation=.113*idle-.048
 elif page:
  grip=Vector3(.007*still,p.base.y+.365+.014*idle-.046*gaze,.361+.017*still)
  angle=.357+.064*still+.047*gaze
  rotation=.098*idle-.041*still
 if low:
  item.transform=Transform3D(Basis.from_euler(Vector3(angle,-.061+.071*still,rotation)),grip)
 if books:
  item.position=Vector3(-.01,p.base.y+.092,.296+.002*idle)
  item.rotation=Vector3(-.087+.016*idle,.05,.013*still)
  lap(p,delta)
 var tap=touch*smoothstep(-.861,.921,sin(13.326*t+.526*sin(4.72*t)))
 touch_level=tap
 if contact.size()==2:
  p.suit.set_blend_shape_value(5,contact[0][2])
  p.suit.set_blend_shape_value(6,.0)
 if articulated:
  # Both poses share the same wrist transforms. Only the distal thumb
  # slides, so an input gesture can never loosen the supporting fingers.
  p.suit.set_blend_shape_value(5,1.-tap)
  p.suit.set_blend_shape_value(6,tap)
 for arm in p.workplace:
  var s=arm.sign
  var pinch=.0
  if contact.size()==2:
   var end=contact[0 if s>0. else 1]
   var pin=item.transform*end[0]
   var hand=(item.quaternion*end[1]).normalized()
   p.reach(arm,p.rig.get_bone_global_pose(p.bones.Chest),pin,.0,.0,hand)
   reached=maxf(reached,p.rig.get_bone_global_pose(arm.k).origin.distance_to(pin))
  elif screen and holds.size()==3:
   pinch=handset(p,arm,tap)
  elif screen:
   var thumb=tap if s<.0 else .0
   var at=item.transform*Vector3((.042-.017*thumb)*s,-.011+.022*s+.017*thumb,-.003)
   hands(p,arm,at,-1.26-.162*thumb,.78+.143*thumb)
   pinch=.584+.212*thumb
  elif page:
   var offset=.018*sin(t*1.143)*s+.013*touch
   var at=item.transform*Vector3(.146*s,-.078+offset,.002)
   hands(p,arm,at,-1.519+.086*idle,.592)
   pinch=.674+.095*idle
  elif books:
   hands(p,arm,item.transform*Vector3(.127*s,.184,.021),-1.067,.621+.11*idle)
   pinch=.712
  elif p.sitting:
   var place=.104+.062*jitter if not resting else .052
   var arm_y=p.base.y+.059+(.026 if s>0. and resting else .0)+.009*idle
   var reach=.293+.050*s*still if not resting else .232
   hands(p,arm,Vector3(s*place,arm_y,reach),-1.077-.241*jitter,.71+.21*s*still)
   pinch=.273+.17*touch
  elif activity=="wait":
   var folded=.033*idle+.074*still
   var distance=.142+.017*s+.012*idle
   hands(p,arm,Vector3(.054*s+folded,p.base.y+.027+.026*s,distance),-.896,.883)
   pinch=.431
  if p.finger_control:p.suit.set_blend_shape_value(1 if s>0. else 2,pinch)

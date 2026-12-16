extends RefCounted
# Node interpolation moves the whole actor between physics ticks. The skin's
# bone palette also needs to be sampled at display time on a high-Hz monitor.
var a:Array[Quaternion]=[]
var b:Array[Quaternion]=[]
var x=Vector3.ZERO
var y=Vector3.ZERO
var alive=false
var step=0
var previous_display=-1.
var source:Array[Vector4]=[Vector4.ZERO,Vector4.ZERO,Vector4.ZERO,Vector4.ZERO]
var dest:Array[Vector4]=[Vector4.ZERO,Vector4.ZERO,Vector4.ZERO,Vector4.ZERO]
var contact:Array[float]=[.0,.0]
func reset():
 alive=false
 previous_display=-1.
func commit(h):
 var n=h.rig.get_bone_count()
 if a.size()!=n:
  a.resize(n)
  b.resize(n)
  alive=false
 var frame=Engine.get_physics_frames()
 if frame-step>1:alive=false
 step=frame
 var tmp=a
 a=b
 b=tmp
 var stash=source
 source=dest
 dest=stash
 for j in 2:
  var anchor=h.steps.anchors[j]
  var r=h.steps.angles[j]
  dest[2*j]=Vector4(anchor.x,h.steps.clearance[j],anchor.z,h.steps.force[j])
  dest[2*j+1]=Vector4(r.x,r.y,h.steps.planes[j],1. if h.balance.active else h.airtime)
  contact[j]=h.steps.force[j]
 x=y
 y=h.rig.get_bone_pose_position(h.bones.root)
 for i in n:
  b[i]=h.rig.get_bone_pose_rotation(i)
 if not alive:
  x=y
  for i in 4:source[i]=dest[i]
  for i in n:a[i]=b[i]
  alive=true
 previous_display=-1.
func blend(h,t:float):
 if not alive or previous_display==t:return
 previous_display=t
 var current=x.lerp(y,t)
 h.rig.set_bone_pose_position(h.bones.root,current)
 for i in b.size():
  h.rig.set_bone_pose_rotation(i,a[i].slerp(b[i],t))
 # An arc between two knee angles is not a straight foot path. Solve the
 # planted leg against the interpolated contact frame and true sole profile.
 var hip_rot=h.rig.get_bone_pose_rotation(h.bones.root)
 for j in 2:
  var p=source[2*j].lerp(dest[2*j],t)
  var r=source[2*j+1].lerp(dest[2*j+1],t)
  contact[j]=p.w
  if r.w>.00001:continue
  var leg=h.leg_data[j]
  var sole=h.steps.boot(r.x)*h.steps.leg_scale
  var goal=Vector3(p.x+sin(r.y)*sole.y,p.y+sole.x,p.z+cos(r.y)*sole.y)
  var orient=Quaternion(Vector3.UP,r.y)*Quaternion(Vector3.RIGHT,r.x)
  h.steps.pose_leg(leg,h.rig,current+hip_rot*leg.hip,hip_rot,goal,r.z,orient)
func display(h):
 if Engine.is_in_physics_frame() or not alive or not h.visible:return
 if Engine.get_physics_frames()-step>1:
  blend(h,1.)
  alive=false
 elif h.is_physics_interpolated_and_enabled():
  blend(h,clampf(Engine.get_physics_interpolation_fraction(),.0,1.))


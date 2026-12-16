extends RefCounted
# Two independent, local impressions per vehicle. Shared meshes stay immutable.
# Transfer records on claim and leave. Two cars can share the same paint code.
const CURRENT=4611686018427387807
const MAX_CARS=144
const PAD=[&"impression_a",&"impression_b"]
const STROKE=[&"strike_a",&"strike_b"]
var marks={}
var events=0
var fresh=[]

func transfer(a:int,b:int):
 if a==b:return
 for i in range(fresh.size()-1,-1,-1):
  if fresh[i].id in [a,b]:fresh.remove_at(i)
 marks.erase(b)
 if not marks.has(a):return
 var patches=marks[a]
 marks.erase(a)
 marks[b]=patches

func apply(obj:MeshInstance3D,code:int):
 if not marks.has(code):return
 var patches:Array=marks[code]
 for i in patches.size():
  var item:Array=patches[i]
  var q:Vector3=item[0]
  var n:Vector3=item[1]
  obj.set_instance_shader_parameter(PAD[i],Vector4(q.x,q.y,q.z,item[2]))
  obj.set_instance_shader_parameter(STROKE[i],Vector4(n.x,n.y,n.z,item[3]))

func advance(dt:float):
 for i in range(fresh.size()-1,-1,-1):
  var action=fresh[i]
  var obj=action.mesh.get_ref()
  var live=marks.get(action.id)
  if obj==null or not live or live.size()<=action.slot:
   fresh.remove_at(i)
   continue
  var stroke=live[action.slot]
  action.t+=dt
  var t=clampf((action.t-.013)/action.duration,.0,1.)
  var worn=lerpf(action.start,stroke[3],smoothstep(.0,1.,t))
  var n=stroke[1]
  obj.set_instance_shader_parameter(STROKE[action.slot],Vector4(n.x,n.y,n.z,worn))
  if t>=1.:fresh.remove_at(i)

func mark(cars,o,world:Vector3,inward:Vector3,loss:float):
 if loss<1.21 or not world.is_finite():return
 var model:int=cars.type_id if o==null else o.t
 if model<0 or model>=7:return
 var shape:Node3D=cars.actor if o==null else o.node
 var obj:MeshInstance3D=cars.body if o==null else o.graphics
 if not is_instance_valid(obj):return
 var code:int=CURRENT if o==null else o.id
 var size:Array=cars.specs[model]
 var axis=shape.basis.inverse()*inward.slide(Vector3.UP)
 if axis.length_squared()<.01:return
 axis=axis.normalized()
 var q=shape.to_local(world)
 # Contact manifolds give a corner at an arbitrary height on parallel boxes.
 # Clamp to the bumpers and door skins shared by both vehicles.
 var along=absf(axis.z)>absf(axis.x)
 var width:float=size[1]*.5
 var length:float=size[0]*.5
 q.x=clampf(q.x,-width*.891,width*.891) if along else -signf(axis.x)*width*.97
 q.z=-signf(axis.z)*length*.976 if along else clampf(q.z,-length*.927,length*.927)
 q.y=clampf(.554+(q.y-.569)*.269,.411,.723)
 var force=smoothstep(1.01,17.3,loss)
 var volume=.353+.702*sqrt(force)
 var depth=(.011+.216*force)*(1. if along else .642)
 if not marks.has(code):
  if marks.size()>=MAX_CARS:marks.erase(marks.keys()[0])
  marks[code]=[]
 var existing:Array=marks[code]
 var slot=-1
 for i in existing.size():
  var item:Array=existing[i]
  var distance=q.distance_to(item[0])
  if distance>(volume+item[2])*.31 or axis.dot(item[1])<.44:continue
  var alpha=minf(.71,depth/maxf(.015,depth+item[3]))
  q=item[0].lerp(q,alpha)
  axis=item[1].lerp(axis,alpha).normalized()
  depth=minf(.23,maxf(item[3],depth)+minf(item[3],depth)*.246)
  volume=minf(1.149,maxf(volume,item[2])+distance*.171)
  slot=i
  break
 var patch=[q,axis,volume,depth]
 var old_depth=.0
 if slot>=0:
  old_depth=existing[slot][3]
  existing[slot]=patch
 elif existing.size()<2:
  slot=existing.size()
  existing.append(patch)
 else:
  slot=0 if existing[0][3]<existing[1][3] else 1
  if existing[slot][3]>.98*depth:return
  existing[slot]=patch
 # Animate just the changed slot. A vehicle can acquire a second imprint
 # while the previous panel is still yielding, including a chain collision.
 for i in range(fresh.size()-1,-1,-1):
  var prior=fresh[i]
  if prior.id==code and prior.slot==slot:
   old_depth=lerpf(prior.start,old_depth,smoothstep(.0,prior.duration,maxf(.0,prior.t-.013)))
   fresh.remove_at(i)
 events+=1
 obj.set_instance_shader_parameter(PAD[slot],Vector4(q.x,q.y,q.z,volume))
 obj.set_instance_shader_parameter(STROKE[slot],Vector4(axis.x,axis.y,axis.z,old_depth))
 fresh.append({"id":code,"slot":slot,"mesh":weakref(obj),"t":.0,"start":old_depth,"duration":.059+.041*force})

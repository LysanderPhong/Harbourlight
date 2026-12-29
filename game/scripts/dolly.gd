extends RefCounted
# A steady unconstrained boom drives a separate, collision-safe boom. A pole
# should never make the rig forget the natural velocity of the camera.
#
# The hard stop is a swept sphere (camera body radius) along the boom: a
# single ray let corners, thin poles and protruding boxes pass beside the
# camera until the near plane or body was already inside them. The sweep is
# three-dimensional, so ceilings, floors and a camera starting inside a shape
# are covered by the same test. Vehicle anticipation, roof clearance, the
# sweep forecast and setback recovery remain in charge of feel.
var neutral=Vector3.ZERO
var previous=Vector3.ZERO
var aim=Vector3.ZERO
var velocity=Vector3.ZERO
var turn=Vector3.ZERO
var setback=.0
var anticipatory=.0
var return_speed=.0
var sweep_pull=.0
var valid=false
var probe_count=0
# Camera body clearance, in metres. The near plane is 0.061 m and its widest
# corner is ~0.11 m from the centre at 73 degrees FOV, so this also keeps the
# near plane out of geometry the boom centre never touches.
var clearance_radius=.22
var ball=SphereShape3D.new()
var cast=PhysicsShapeQueryParameters3D.new()
var overlap=PhysicsShapeQueryParameters3D.new()
var soft=preload("res://scripts/camera_clearance.gd").new()
var start_overlaps=0
# Identical empty predictions on successive frames are common during a
# straight sprint. Reuse those only, for at most three ticks. The present
# pose is always tested against the live physics space.
var stamp=32
var clock=PackedInt32Array()
var expire=PackedInt32Array()
var roots=PackedVector3Array()
var arms=PackedVector3Array()
var last_mask=0
func _init():
 clock.resize(32)
 expire.resize(32)
 roots.resize(32)
 arms.resize(32)
 ball.radius=clearance_radius
 cast.shape=ball
 cast.margin=.0
 cast.collide_with_areas=false
 cast.collide_with_bodies=true
 overlap.shape=ball
 overlap.margin=.0
 overlap.collide_with_areas=false
 overlap.collide_with_bodies=true

# Clear boom length for a swept camera sphere. `dir` is the full boom vector
# (its length is the unconstrained distance). Empty probes return `length`
# exactly so the forecast cache can reuse them. Jolt's cast_motion ignores
# shapes that already overlap at the origin, so that case is tested
# explicitly and stops the boom instead of tunnelling through the obstacle.
func distance_to_wall(space:PhysicsDirectSpaceState3D,from:Vector3,dir:Vector3,length:float,indoor:bool=false)->float:
 probe_count+=1
 var total=dir.length()
 if total<.0001:return length
 var xf=Transform3D(Basis.IDENTITY,from)
 overlap.transform=xf
 cast.transform=xf
 cast.motion=dir
 if not space.intersect_shape(overlap,1).is_empty():
  start_overlaps+=1
  return .0
 var result=space.cast_motion(cast)
 if result.size()<2:return length
 if result[0]>=.9995:return length
 return maxf(.055,total*result[0]-.014)

# Clear length taking both the collision layer and visual-only interior
# boxes into account. Keep the single entry point so the forecast cache sees
# the same combined answer as the hard stop.
func clear_distance(space:PhysicsDirectSpaceState3D,from:Vector3,dir:Vector3,length:float,indoor:bool=false)->float:
 var safe=distance_to_wall(space,from,dir,length,indoor)
 if safe<=.0:return .0
 if soft.active():
  var visual=soft.clear(from,dir,length)
  if visual<safe:safe=visual
 return safe

var omit:Array[RID]=[]
var passing=[]
func gather(cars,eye:Vector3,range_m:float):
 passing.clear()
 if not cars:return
 for entry in cars.moving:
  var node:CharacterBody3D=entry.node
  var pos=node.position
  if pos.distance_squared_to(eye)>range_m*range_m:continue
  var size:Vector3=cars.impacts.test_hulls[entry.t].size
  var box=AABB(Vector3(-size.x*.5,size.y*.0974625,-size.z*.5),size)
  if eye.y>pos.y+box.end.y+.235 and aim.y>-.117:continue
  var inv=node.transform.inverse()
  var local_velocity=inv.basis*cars.impacts.velocity(entry)
  var speed=local_velocity.length()
  var acceleration=.0
  if entry.recover<=.0:
   if entry.braking:acceleration=-8.91
   elif speed<entry.get("vmax",6.87)-.25:acceleration=2.61
  # The vehicle is sampled in its own frame. A little shoulder clearance
  # makes a bus edge graze the near plane gently as it starts moving.
  omit.append(node.get_rid())
  passing.append([inv,box.grow(.057),box.grow(.209),local_velocity,speed,acceleration])
 if not omit.is_empty():
  cast.exclude=omit
  overlap.exclude=omit

func approaching(origin:Vector3,arm:Vector3,length:float,at:float)->float:
 var result=length
 for item in passing:
  var inv:Transform3D=item[0]
  var offset:Vector3=item[3]*at
  var accel:float=item[5]
  if accel<.0:
   var brake_time=minf(at,item[4]/8.91)
   offset=item[3]*brake_time+Vector3.BACK*(4.455*brake_time*brake_time)
  elif accel>.0:offset.z-=.5*at*at*accel
  var p=inv*origin-offset
  var guard:AABB=item[2]
  if guard.has_point(p):continue
  var shape:AABB=item[1]
  var nearest=shape.intersects_segment(p,p+inv.basis*arm)
  if nearest!=null:result=minf(result,maxf(.17,p.distance_to(nearest)-.094))
 return result


var high_arm=.0
func clear_roof(cars,tgt:Vector3,goal:Vector3,dt:float,reset:bool):
 var want=.0
 var arm=goal-tgt
 var distance=arm.length()
 if distance<.01:return goal
 # Anticipate the rear view being occluded by nearby tall bodies. Stay
 # above the roof instead of interpolating through the passenger deck.
 for o in cars.moving+cars.parked.values():
  if o.t<5 or o.node.position.distance_squared_to(tgt)>400.:continue
  var spec=cars.specs[o.t]
  var local=o.node.to_local(tgt)
  var v=o.node.to_local(goal)
  var dims=Vector3(spec[1]+.42,spec[2]+.6,spec[0]+.7)
  var bounds=AABB(Vector3(-dims.x*.5,-.15,-dims.z*.5),dims)
  var hit=bounds.grow(.63).intersects_segment(local,local+(v-local)*(1.+2.54/distance))
  if hit==null:continue
  var scale=clampf(local.distance_to(hit)/distance,.53,1.28)
  var up=clampf((dims.y-.02-local.y)/scale-arm.y,.0,5.87)
  want=maxf(want,up*(1.-smoothstep(.99,1.28,scale)))
 high_arm=want if reset else move_toward(high_arm,want,dt*(23. if want>high_arm else 4.8))
 return goal+Vector3.UP*high_arm

func update(space:PhysicsDirectSpaceState3D,tgt:Vector3,goal:Vector3,dt:float,mask:int,reset:bool,driving:bool,cars=null,indoor:bool=false)->Vector3:
 probe_count=0
 start_overlaps=0
 cast.collision_mask=mask
 overlap.collision_mask=mask
 cast.exclude=[]
 overlap.exclude=[]
 omit.clear()
 stamp+=1
 var fresh=reset or not valid or previous.distance_squared_to(tgt)>25.
 if fresh or mask!=last_mask:clock.fill(0)
 last_mask=mask
 if fresh:
  neutral=goal
  previous=tgt
  velocity=Vector3.ZERO
  turn=Vector3.ZERO
  aim=neutral-tgt
  setback=.0
  anticipatory=.0
  return_speed=.0
  sweep_pull=.0
  valid=true
  return neutral
 else:
  # Keep the orbit centred on the player during fast mouse movement. A
  # linear blend between opposite views used to cut through the vehicle.
  var old_arm=neutral-previous
  var new_arm=goal-tgt
  var a=1.-exp(-(24. if driving else 31.)*dt)
  if old_arm.length_squared()<.01 or new_arm.length_squared()<.01:
   neutral=goal
  else:
   var from_dir=old_arm.normalized()
   var to_dir=new_arm.normalized()
   var angle=from_dir.angle_to(to_dir)
   var axis=from_dir.cross(to_dir)
   if axis.length_squared()<.0000001:axis=Vector3.UP
   neutral=tgt+from_dir.rotated(axis.normalized(),angle*a)*lerpf(old_arm.length(),new_arm.length(),a)
 var relative=neutral-tgt
 var total=relative.length()
 var per_sec=1./maxf(.001,dt)
 var k=1.-exp(-dt*47.)
 velocity=velocity.lerp((tgt-previous)*per_sec,k)
 var rot=aim.cross(relative)
 if rot.length_squared()>.000000001:
  var angular=minf(5.34,atan2(rot.length(),aim.dot(relative))*per_sec)
  turn=turn.lerp(rot.normalized()*angular,k)
 else:turn*=1.-k
 previous=tgt
 aim=relative
 if total<.031:
  setback=.0
  return tgt
 soft.track(tgt)
 var min_boom=.225 if indoor else .17
 var safe=clear_distance(space,tgt,relative,total,indoor)
 var hard_required=total-safe
 var sweep_required=.0
 var precaution=.0
 # Follow the lateral motion of both ends of the boom. Probe only while
 # sweeping across geometry or moving past an edge at shoulder height.
 var axis=relative/total
 var swing=turn.cross(relative)
 var a=velocity.slide(axis)
 var b=a+swing
 var side_sq=maxf(maxf(a.length_squared(),b.length_squared()),velocity.length()*.023)
 # Indoor cameras have a different physics space from street traffic.
 if not driving and not indoor:gather(cars,tgt,total+minf(6.,velocity.length()*.31)+10.)
 if side_sq>.082 or not passing.is_empty():
  var samples=clampi(roundi(.29/maxf(.001,dt)),6,19)
  var forecast=dt*float(samples+1)
  var along=velocity*forecast
  var limit=1.
  if along.length_squared()>.01:
   var stop=clear_distance(space,tgt,along,along.length(),indoor)
   limit=stop/along.length()
  var step=Basis.IDENTITY
  var rate=turn.length()
  if rate>.00033:step=Basis(turn/rate,rate*dt)
  var looks=relative
  for i in range(1,samples+1):
   var f=float(i)/float(samples+1)
   if f>limit:break
   var weight=1.-smoothstep(.0,1.,f)
   if weight*(total-min_boom)<=maxf(hard_required,sweep_required):break
   looks=step*looks
   var origin=tgt+along*f
   if not passing.is_empty():
    var touch=approaching(origin,looks,total,forecast*f)
    precaution=maxf(precaution,(total-touch)*weight)
   var slot=(stamp+i)&31
   if clock[slot]==stamp+i and expire[slot]>=stamp and roots[slot].distance_squared_to(origin)<.000051 and arms[slot].distance_squared_to(looks)<.000051:continue
   var free=clear_distance(space,origin,looks,total,indoor)
   if free==total:
    clock[slot]=stamp+i
    expire[slot]=stamp+3
    roots[slot]=origin
    arms[slot]=looks
   else:
    clock[slot]=0
    sweep_required=maxf(sweep_required,(total-free)*weight)
  if not omit.is_empty():
   omit.clear()
   passing.clear()
   cast.exclude=omit
   overlap.exclude=omit
 # Predicted motion is less certain when a bus is alternating between
 # braking and pulling away. Smooth the forecast, never today's hard stop.
 anticipatory=lerpf(anticipatory,precaution,1.-exp(-dt*11.71))
 if anticipatory<.001:anticipatory=.0
 sweep_pull=lerpf(sweep_pull,sweep_required,1.-exp(-dt*(14.5 if indoor else 26.)))
 if sweep_pull<.001:sweep_pull=.0
 var required=maxf(hard_required,maxf(sweep_pull,anticipatory))
 # Keep the hard stop on contact and bound the speed of recovery. Resolving
 # a one-frame obstruction no longer produces a sharp rebound one tick later.
 if required>=setback:
  setback=required if hard_required>=setback else lerpf(setback,required,1.-exp(-dt*(18.5 if indoor else 34.)))
  return_speed=.0
 else:
  var limit=minf(5.8 if indoor else 9.3,(setback-required)*(6.2 if indoor else 9.4))
  return_speed=move_toward(return_speed,limit,dt*(52. if indoor else 89.))
  setback=move_toward(setback,required,return_speed*dt)
 var length=maxf(min_boom,total-setback)
 # At hard contact the exact swept distance wins over the minimum boom: a
 # camera squeezed against a wall may be nearer than min_boom, down to a
 # near-plane-safe floor, instead of being left inside the wall.
 return tgt+axis*minf(length,maxf(.095,safe))

extends RefCounted
# Prevalidated routes in the directed left-hand lanes, sampled in metres.
# A separate controller follows each centreline without teleporting a body.
var table:PackedInt32Array
var vertices:PackedVector3Array
var sectors={}
var entries:PackedVector3Array
var host
var admitted=0
var yielded=0
var reservation={}
var epoch=0
var timer=.0
const ALL=23
const SPAN=72.
const FORECAST=5.1

func build(owner):
 host=owner
 var data=FileAccess.get_file_as_bytes("res://world/motorways.hkd")
 var raw=data.slice(4).decompress(data.decode_u32(0),FileAccess.COMPRESSION_DEFLATE)
 assert(raw.slice(0,4).get_string_from_ascii()=="RD02")
 var count=raw.decode_u32(4)
 var nv=raw.decode_u32(8)
 var ng=raw.decode_u32(12)
 var offset=20
 table=raw.slice(offset,offset+12*count).to_int32_array()
 offset+=12*count
 vertices=raw.slice(offset,offset+12*nv).to_vector3_array()
 offset+=12*nv
 for i in ng:
  var id=Vector2i(raw.decode_s32(offset),raw.decode_s32(offset+4))
  sectors[id]=Vector2i(raw.decode_u32(offset+8),raw.decode_u32(offset+12))
  offset+=16
 entries=raw.slice(offset).to_vector3_array()
 assert(entries.size()==raw.decode_u32(16))

static func flat(p:Vector3)->Vector3:return Vector3(p.x,.0,p.z)
static func plan(p:Vector3)->Vector2:return Vector2(p.x,p.z)

func candidates(pos:Vector3,initial:bool)->Vector3:
 var center=Vector2i(floori(pos.x/SPAN),floori(pos.z/SPAN))
 var limit=1 if initial else 2
 for i in 9:
  var id=center+Vector2i(randi_range(-limit,limit),randi_range(-limit,limit))
  if not sectors.has(id):continue
  var slice:Vector2i=sectors[id]
  var e=entries[slice.x+randi_range(0,slice.y-1)]
  var index=table[int(e.x)*3]+int(e.y)
  var p=vertices[index].lerp(vertices[index+1],e.z)
  var to=flat(p-pos)
  var distance=to.length_squared()
  if distance<(12.*12. if initial else 41.*41.) or distance>(136.*136. if initial else 161.*161.):continue
  if not initial and distance<88.*88. and host.impacts.observing and to.normalized().dot(host.impacts.sight)>.58:continue
  return e
 return Vector3.INF

func spawn(pos:Vector3,initial:bool):
 var seed_entry=candidates(pos,initial)
 if not seed_entry.is_finite():return
 var j=int(seed_entry.x)*3
 var base=table[j]
 var count=table[j+1]
 var from=int(seed_entry.y)
 var first=base+from
 var vec=vertices[first].lerp(vertices[first+1],seed_entry.z)
 var dir=flat(vertices[first+1]-vertices[first]).normalized()
 var here=host.d.grounded(vec.x,vec.z)
 for car in host.moving:
  if car.node.position.distance_squared_to(here)<13.5*13.5:return
 var kind=0 if randf()<.29 else randi_range(0,6)
 if table[j+2]==1 and randf()<.305:
  # Exclude long buses from the truncated outer graph, steep service
  # streets and locations where another double-decker is already queued.
  var margin=minf(minf(here.x-host.d.minimum.x,host.d.maximum.x-here.x),minf(here.z-host.d.minimum.y,host.d.maximum.y-here.z))
  var slope=absf(host.d.ground(here.x-dir.x*6.,here.z-dir.z*6.)-host.d.ground(here.x+dir.x*6.,here.z+dir.z*6.))
  var clear=margin>115. and slope<.841
  for other in host.moving:
   if other.t==7 and other.node.position.distance_squared_to(here)<88.*88.:clear=false
  if clear:kind=7
 var ang=atan2(-dir.x,-dir.z)
 if host.d.crossings.tramway.reserved(host.guide,here,ang,host.specs[kind]):return
 if not host.impacts.can_park(here,kind,ang):return
 var x=host.make_car(kind,host.moving_id,here,ang,true)
 host.moving_id-=1
 var path=PackedVector3Array()
 var cap=PackedFloat32Array()
 var tape=PackedFloat32Array()
 var length=.0
 for k in range(first,base+count):
  var v=vertices[k]
  var pt=host.d.grounded(v.x,v.z)
  if k>first:length+=flat(path[-1]-pt).length()
  cap.append(v.y)
  tape.append(length)
  path.append(pt)
 x.path=path
 x.limit=cap
 x.range_m=tape
 x.length=length
 x.progress=tape[1]*seed_entry.z
 x.i=1
 x.vmax=randf_range(7.54,9.21) if kind==7 else randf_range(8.4,11.58)
 x.speed=minf(5.2,minf(x.vmax,vec.y)*.61)
 x.agility=randf_range(.945,1.047)
 x.accel=.0
 x.leader_limit=40.
 x.corner_limit=40.
 x.reason=""
 x.lease=40.
 x.stop_distance=INF
 x.predict=PackedVector2Array()
 x.committed=false
 x.outside=.0
 x.cruise=0.
 x.retry=.0
 admitted+=1

static func segment(o,s:float)->int:
 var i:int=o.i
 while i>1 and o.range_m[i-1]>s:i-=1
 while i<o.path.size()-1 and o.range_m[i]<s:i+=1
 return i
static func sample(o,s:float)->Vector3:
 var i=segment(o,s)
 var use=clampf((s-o.range_m[i-1])/maxf(.001,o.range_m[i]-o.range_m[i-1]),.0,1.)
 return o.path[i-1].lerp(o.path[i],use)
static func forward(o,s:float)->Vector3:
 var front=sample(o,minf(o.length,s+1.27))
 var rear=sample(o,maxf(.0,s-1.27))
 return flat(front-rear).normalized()
static func limit_at(o)->float:
 var i:int=o.i
 var left:float=maxf(.0,o.range_m[i]-o.progress)
 var k:float=o.limit[i]
 var previous:float=o.limit[i-1]
 # Decelerate with distance to the turn, accelerate on exit.
 var cap=minf(sqrt(k*k+5.06*left),maxf(previous,k))
 return minf(o.vmax,cap*o.agility)

func forecast(o):
 var trace=PackedVector2Array()
 for i in 6:
  trace.append(plan(sample(o,minf(o.length,o.progress+FORECAST*i))))
  if o.progress+FORECAST*i>=o.length:break
 o.predict=trace
 o.lease=40.
 o.committed=false

# Yield decisions use predicted overlap of the actual curves rather than
# crossing infinite heading lines. A pair retains priority through the turn.
func resolve(a,b,next:Dictionary):
 var delta=plan(b.node.position-a.node.position)
 if delta.length_squared()>47.*47.:return
 # Never ask a car at the front of a queue to yield to its own tail.
 var fd=plan(a.node.basis.z)
 var bd=plan(b.node.basis.z)
 if fd.dot(bd)>.412 and (absf(delta.cross(fd))<2.28 or absf(delta.cross(bd))<2.28):return
 var car_a:PackedVector2Array=a.predict
 var car_b:PackedVector2Array=b.predict
 var len_a=host.specs[a.t][0]*.5
 var len_b=host.specs[b.t][0]*.5
 for i in car_a.size()-1:
  var u=car_a[i+1]-car_a[i]
  var ulen=u.length()
  if ulen<.14:continue
  u/=ulen
  for j in car_b.size()-1:
   if car_a[i].distance_squared_to(car_b[j])>144.:continue
   var v=car_b[j+1]-car_b[j]
   if v.length_squared()<.02:continue
   v=v.normalized()
   # Parallel traffic is handled by the normal following controller.
   if absf(u.dot(v))>.925:continue
   var pair=Geometry2D.get_closest_points_between_segments(car_a[i],car_a[i+1],car_b[j],car_b[j+1])
   if pair[0].distance_squared_to(pair[1])>3.31:continue
   var da=i*FORECAST+car_a[i].distance_to(pair[0])-len_a
   var db=j*FORECAST+car_b[j].distance_to(pair[1])-len_b
   var eta_a=da/maxf(2.32,a.speed)
   var eta_b=db/maxf(2.32,b.speed)
   if minf(eta_a,eta_b)>3.64 or (absf(eta_a-eta_b)>2.84 and minf(da,db)>3.17):return
   var key=Vector2i(mini(a.id,b.id),maxi(a.id,b.id))
   var winner=reservation.get(key,0)
   if da<.34 and db>.9:winner=a.id
   elif db<.34 and da>.9:winner=b.id
   elif (a.signal_limit<.38 or a.leader_limit<.18) and da>2.8:winner=b.id
   elif (b.signal_limit<.38 or b.leader_limit<.18) and db>2.8:winner=a.id
   elif winner==0:
    var finish_a=eta_a+.21*(1.-u.dot((car_a[1]-car_a[0]).normalized()))
    var finish_b=eta_b+.21*(1.-v.dot((car_b[1]-car_b[0]).normalized()))
    winner=a.id if finish_a<finish_b or (is_equal_approx(finish_a,finish_b) and a.id>b.id) else b.id
   next[key]=winner
   var wait=b if winner==a.id else a
   var dist=db if winner==a.id else da
   if dist<-.08:return
   wait.lease=minf(wait.lease,sqrt(maxf(.0,dist-2.16)*5.27))
   yielded+=1
   return

func traffic(dt:float):
 timer-=dt
 if timer>.0:return
 timer=.121
 var all=[]
 for v in host.moving:
  if v.has("range_m"):
   forecast(v)
   all.append(v)
 var next={}
 for i in all.size():
  for j in range(i+1,all.size()):resolve(all[i],all[j],next)
 reservation=next
 epoch+=1

func scan(o,space,solver,dir:Vector3):
 var half=host.specs[o.t][0]*.5
 var radius=host.specs[o.t][1]*.484
 var pos:Vector3=o.node.position
 var speed:float=o.speed
 o.leader_limit=40.
 o.signal_limit=host.d.crossings.approach(pos,dir,half,speed)
 # Sweep the centre and both front corners. Very near obstacles can
 # occupy a corner of a wide vehicle without intersecting its centre ray.
 var reach=half+minf(23.,4.12+speed*1.33+speed*speed/11.5)
 var right=Vector3(dir.z,.0,-dir.x)
 var origin=pos+Vector3.UP*.77
 var exclude=[o.node.get_rid()]
 for offset in [-radius,0.,radius]:
  var start=origin+right*offset
  var end=start+dir*reach
  var ray=PhysicsRayQueryParameters3D.create(start,end,ALL,exclude)
  var hit=space.intersect_ray(ray)
  if hit.is_empty():continue
  var gap=maxf(.0,(hit.position-start).dot(dir)-half)
  var car=solver.cars.get(hit.collider_id)
  var leader=.0
  var headway=.97
  if car!=null and car.travelling:
   leader=maxf(.0,solver.velocity(car).dot(dir))
   headway=1.43
  elif solver.actors.has(hit.collider_id) or (hit.collider==host.actor and not host.driving):
   headway=1.69
  # Bend-aware sight distance: a wall straight ahead past a turn
  # need not stop a car whose centreline peels away before the wall.
  var future=sample(o,minf(o.length,o.progress+gap+half))
  if gap>1.84 and flat(hit.position-future).length()>radius+1.32:continue
  var room=gap-headway
  var soft=leader+(.72 if leader>.05 else 1.61)*(room-leader*.964)
  var firm=sqrt(maxf(.0,leader*leader+6.64*room))
  o.leader_limit=minf(o.leader_limit,maxf(.0,minf(soft,firm)))
  if o.leader_limit<.04:break
 if not host.driving:
  var gap=flat(host.actor.position-pos)
  var ahead=dir.dot(gap)
  if ahead>.0 and ahead<half+10. and absf(right.dot(gap))<radius+.72 and absf(host.actor.position.y-pos.y)<1.9:
   o.leader_limit=minf(o.leader_limit,sqrt(maxf(.0,ahead-half-1.84)*6.21))
 if host.guide and host.guide.get("passenger",false) and pos.distance_squared_to(host.actor.position)<48.*48.:
  var rail=host.d.crossings.tramway
  var spec=host.specs[o.t]
  if not rail.reserved(host.guide,pos,o.ang,spec,39.):
   for step_m in [1.,3.,5.,8.,12.,16.]:
    if rail.reserved(host.guide,sample(o,o.progress+step_m),o.ang,spec,39.):
     o.leader_limit=minf(o.leader_limit,sqrt(maxf(.0,step_m-2.8)*7.8))
     break
 o.driver_check=.061+.007*posmod(o.id,5)

func step(o,eye:Vector3,dt:float,space,solver):
 var node:CharacterBody3D=o.node
 var to=flat(node.position-eye)
 var away=to.length_squared()
 var finished=o.length-o.progress<.41
 var dir=solver.heading(o.ang)
 o.driver_check-=dt
 if o.driver_check<=.0 and not finished:scan(o,space,solver,dir)
 var goal=.0 if finished else limit_at(o)
 var reason="terminal" if finished else "curve"
 if o.leader_limit<goal:
  goal=o.leader_limit
  reason="following"
 if o.lease<goal:
  goal=o.lease
  reason="junction"
 if o.signal_limit<goal:
  goal=o.signal_limit
  reason="signal"
 o.reason=reason
 var slowing=goal<o.speed-.17
 var desired=clampf((goal-o.speed)*3.47,-5.67,1.92 if o.t==7 else 2.54)
 o.accel=move_toward(o.accel,desired,dt*(13.15 if slowing else 6.96))
 var emergency=(goal<.27 and o.speed>1.1) or o.speed-goal>3.33
 if emergency:o.accel=minf(o.accel,-7.61)
 var ds=dt*o.accel
 if o.speed<goal:o.speed=clampf(o.speed+maxf(.0,ds),.0,goal)
 else:o.speed=maxf(goal,o.speed+minf(.0,ds))
 if o.speed<.107 and goal<.094:o.speed=.0
 o.braking=slowing or goal<.172
 var level=1. if o.braking else .0
 if level!=o.brake_level and o.t<7:
  o.brake_level=level
  o.graphics.set_instance_shader_parameter("braking",level)
 if o.speed<.124:
  o.wait+=dt
  var hidden=solver.observing and (node.position-solver.observer).dot(solver.sight)<.0
  var unseen=away>96.*96. or (hidden and away>27.*27.)
  if ((finished and o.wait>2.3) or o.wait>38.6) and (away>51.*51. or (hidden and away>18.*18.)) or (unseen and o.wait>12. and o.signal_limit>1.2 and o.lease<.2):
   host.remove_car(o)
   return
 else:o.wait=.0
 if o.speed>.012 and not finished:
  # A pushed vehicle recaptures the nearest few metres of its own
  # lane. Never orbit a waypoint that has already been passed.
  var aim=minf(o.length,o.progress+o.speed*dt)
  var center=sample(o,aim)
  var tangent=forward(o,aim)
  var error=flat(center-node.position)
  var right=Vector3(tangent.z,.0,-tangent.x)
  var yaw=atan2(-tangent.x,-tangent.z)
  var rate=1.07 if o.t<7 else .71
  var next=rotate_toward(o.ang,yaw,dt*rate)
  if absf(angle_difference(o.ang,next))>.00002:
   if solver.rotate_hull(node,next):o.ang=next
   elif absf(angle_difference(o.ang,yaw))>.156:
    o.speed=.0
    o.leader_limit=.0
    o.driver_check=.28
    return
  var move=error
  if error.length_squared()>(dt*o.speed+.043)**2:
   var recovery=tangent*o.speed+right*clampf(error.dot(right)*1.76,-1.21,1.21)
   move=recovery.limit_length(o.speed)*dt
  if not solver.sweep(o,move/dt,dt):
   var gap=flat(node.position-center)
   if gap.length_squared()<.058:o.progress=aim
   else:
    var best=INF
    var at=o.progress
    for k in range(maxi(o.i-6,1),mini(o.i+9,o.path.size())):
     var closest=Geometry3D.get_closest_point_to_segment(flat(node.position),flat(o.path[k-1]),flat(o.path[k]))
     var distance=flat(node.position-closest).length_squared()
     if distance<best:
      best=distance
      at=o.range_m[k-1]+flat(closest-o.path[k-1]).length()
    o.progress=at
   o.i=segment(o,o.progress)
  else:
   o.leader_limit=.0
   o.driver_check=.29
   o.accel=.0
  solver.orient(o,dt)
 elif absf(o.drop)+absf(o.sway)>.0001 or (o.bogie!=null and o.bogie.active):solver.orient(o,dt)

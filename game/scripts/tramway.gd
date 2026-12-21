extends RefCounted
# Distances are measured along the same centre lines as the tram grooves.
# No direct transform changes after spawning. A collision can still stop or
# deflect a car, which feeds back into the next swept motion.
const GRID=52.
const FRONT=2.547
const BACK=2.419
const RADIUS=1.561
var routes=[]
var cells={}
var built=0
var trains=0

func cell(p:Vector2)->Vector2i:
 return Vector2i((p/GRID).floor())

func build(streets):
 if not routes.is_empty():return
 for line in streets:
  var data=PackedVector2Array()
  var rulers=PackedFloat32Array()
  var previous=Vector2.INF
  var s=.0
  for i in range(0,line.size(),2):
   var v=Vector2(line[i],line[i+1])
   if previous.is_finite():
    var gap=v.distance_to(previous)
    if gap<.011:continue
    s+=gap
   previous=v
   data.append(v)
   rulers.append(s)
  if data.size()<=1:continue
  var id=routes.size()
  routes.append({"p":data,"s":rulers,"total":s})
  for j in data.size()-1:
   var a=data[j]
   var b=data[j+1]
   var low=cell(Vector2(minf(a.x,b.x),minf(a.y,b.y))-Vector2.ONE*RADIUS)
   var high=cell(Vector2(maxf(a.x,b.x),maxf(a.y,b.y))+Vector2.ONE*RADIUS)
   for x in range(low.x,high.x+1):
    for z in range(low.y,high.y+1):
     var key=Vector2i(x,z)
     if not cells.has(key):cells[key]=[]
     cells[key].append([a,b,id,j])
   built+=1

func refuge_clear(a:Vector2,b:Vector2)->bool:
 # A short approach on foot must not lead to waiting in a groove.
 if cells.is_empty():return true
 var low=cell(Vector2(minf(a.x,b.x),minf(a.y,b.y)))
 var high=cell(Vector2(maxf(a.x,b.x),maxf(a.y,b.y)))
 for x in range(low.x,high.x+1):
  for z in range(low.y,high.y+1):
   var key=Vector2i(x,z)
   if not cells.has(key):continue
   for segment in cells[key]:
    var p=segment[0]
    var q=segment[1]
    var nearest=Geometry2D.get_closest_points_between_segments(a,b,p,q)
    if nearest[0].distance_squared_to(nearest[1])<RADIUS*RADIUS:return false
 return true

static func at(line:Dictionary,t:float)->Vector2:
 if not is_finite(t) or t<=.0:return line.p[0]
 if t>=line.total:return line.p[-1]
 var i=clampi(line.s.bsearch(t),1,line.s.size()-1)
 var alpha=(t-line.s[i-1])/maxf(.0001,line.s[i]-line.s[i-1])
 return line.p[i-1].lerp(line.p[i],clampf(alpha,.0,1.))

static func axles(line:Dictionary,t:float)->Vector2:
 # Curves shorten the chord, but the wheelbase is rigid. Extend the two
 # arc lengths until the chord is the length between axle pins.
 var nose=minf(t+FRONT,line.total)
 var tail=maxf(t-BACK,.0)
 for pass_id in 5:
  var gap=FRONT+BACK-at(line,nose).distance_to(at(line,tail))
  if gap<.00051:break
  var push=minf(line.total-nose,maxf(gap*.5,gap-tail))
  nose+=push
  tail=maxf(.0,tail-(gap-push))
 return Vector2(nose,tail)

static func chassis(line:Dictionary,t:float)->Vector3:
 var stops=axles(line,t)
 var nose=at(line,stops.x)
 var tail=at(line,stops.y)
 var ctr=tail.lerp(nose,BACK/(FRONT+BACK))
 return Vector3(ctr.x,atan2(tail.x-nose.x,tail.y-nose.y),ctr.y)

static func axle_yaw(line:Dictionary,t:float)->float:
 var v=at(line,t-.169)-at(line,t+.169)
 return atan2(v.x,v.y)

func pivot(o):
 if not o.bogie or o.wheels.size()!=4:return
 var along=axles(o.line,o.cursor)
 var road=o.graphics.basis.transposed()*o.bogie.road
 for axle in 2:
  var turn=clampf(angle_difference(o.ang,axle_yaw(o.line,along[axle])),-.587,.587)
  var axis=Basis(Vector3.UP,turn)
  for i in range(axle*2,axle*2+2):
   var record=o.wheels[i]
   var node:Node3D=record[0]
   var anchor=o.bogie.anchors[i]
   var delta=(axis.x-Vector3.RIGHT)*anchor.x
   node.position+=road*delta
   var spin=Basis(Vector3.UP,PI if i%2==0 else .0)*Basis(Vector3.RIGHT,record[2])
   node.basis=(road*axis*spin).scaled_local(Vector3.ONE*anchor.y/.327)

func nearby(pos:Vector2,maximum:float):
 var low=cell(pos-Vector2.ONE*maximum)
 var high=cell(pos+Vector2.ONE*maximum)
 var choices={}
 for x in range(low.x,high.x+1):
  for z in range(low.y,high.y+1):
   var key=Vector2i(x,z)
   if not cells.has(key):continue
   for seg in cells[key]:
    var closest=Geometry2D.get_closest_point_to_segment(pos,seg[0],seg[1])
    var ds=closest.distance_to(pos)
    if ds>maximum:continue
    var id=seg[2]
    var segment=seg[3]
    var t=routes[id].s[segment]+seg[0].distance_to(closest)
    # One route may run out and return along the same street.
    var index=Vector2i(id,floori(t/252.))
    if choices.has(index) and ds>=choices[index][0]:continue
    choices[index]=[ds,id,t]
 var parts=choices.values()
 parts.sort_custom(func(a,b):return a[0]<b[0])
 return parts

func board(host,id:int,along:float,first:bool=false):
 if not is_finite(along):return null
 var route=routes[id]
 if along<3. or along>=route.total-15.:return null
 var pt=chassis(route,along)
 var pos=host.d.grounded(pt.x,pt.z)
 var tram_vel=Vector3(-sin(pt.y),.0,-cos(pt.y))*7.91
 if not host.spawn_clear(pos,tram_vel,first and not host.driving,false):return null
 if not host.impacts.can_park(pos,8,pt.y):return null
 if not schedules.is_empty():
  for other in host.moving:
   if other.node.position.distance_squared_to(pos)<(51.*51. if other.t==8 else 8.9*8.9):return null
  var hit=match_train(Vector2(pos.x,pos.z),pt.y)
  if hit.is_empty():return null
  var v=host.make_car(8,host.moving_id,pos,pt.y,true)
  host.moving_id-=1
  return assign_train(v,schedules[hit[0]],hit[1],hit[0],.0)
 for other in host.moving:
  if other.node.position.distance_squared_to(pos)<76.:return null
 var o=host.make_car(8,host.moving_id,pos,pt.y,true)
 host.moving_id-=1
 o.path=PackedVector3Array([pos])
 o.i=0
 o.line=route
 o.cursor=along
 o.vmax=6.78
 o.speed=4.53
 o.gong=null
 o.rattle=null
 o.sound_cool=.0
 o.was_waiting=.0
 o.rung=false
 o.node.reset_physics_interpolation()
 trains+=1
 return o

var schedules=[]
var departures=0
var dispatch=0
func assign_train(o,line,at_s,service_id,rest):
 o.path=PackedVector3Array([o.node.position])
 o.i=0
 o.line=line
 o.cursor=at_s
 o.vmax=7.91
 o.speed=0. if rest>0. else 4.17
 o.gong=null
 o.rattle=null
 o.sound_cool=.0
 o.was_waiting=.0
 o.rung=false
 o.service_id=service_id
 o.halt=rest
 o.stop_idx=0
 o.held=false
 o.turning=false
 o.wait=.0
 if line.has("stops"):
  while o.stop_idx<line.stops.size() and line.stops[o.stop_idx][3]<at_s+1.:o.stop_idx+=1
 o.node.reset_physics_interpolation()
 trains+=1
 return o

func after_exit(host,id,pos,yaw,guide):
 var o=host.make_car(8,id,pos,yaw,true)
 var service=guide.get("service",-1)
 assign_train(o,guide.line,guide.cursor,service,3.56)
 departures+=1
 return o

func match_train(p:Vector2,yaw:float):
 var candidates=[]
 for id in schedules.size():
  var line=schedules[id]
  for k in line.p.size()-1:
   var a=line.p[k]
   var b=line.p[k+1]
   if absf(a.x-p.x)>480. and absf(b.x-p.x)>480.:continue
   var q=Geometry2D.get_closest_point_to_segment(p,a,b)
   if p.distance_squared_to(q)>1.83:continue
   var at_s=line.s[k]+a.distance_to(q)
   if at_s<line.stops.front()[3]-2. or at_s>line.stops.back()[3]-6.:continue
   if absf(angle_difference(chassis(line,at_s).y,yaw))>.44:continue
   candidates.append([id,at_s])
   break
 if candidates.is_empty():return []
 dispatch+=1
 return candidates[dispatch%candidates.size()]

func run_local(o,dt,solver,gap):
 if dt<=.00001 or not is_finite(dt) or not is_instance_valid(o.node):return
 var host=solver.host
 var node=o.node
 var line=o.line
 rail_sound(host,o,dt,gap)
 if gap<2352.:chime(host,o,dt,gap)
 if o.halt>.0 or o.held:
  o.speed=.0
  if not o.held:o.halt=maxf(.0,o.halt-dt)
  solver.orient(o,dt)
  pivot(o)
  return
 var finish=line.total-FRONT-.065
 if line.has("stops") and o.stop_idx<line.stops.size():
  finish=minf(finish,line.stops[o.stop_idx][3])
 var delta=finish-o.cursor
 if delta<.12:
  o.speed=.0
  if finish>=line.total-FRONT-.14:
   # On a stub, use the other driving end and follow the same rails
   # back until the street streams out. Never jump to the next block.
   var points=line.p.duplicate()
   points.reverse()
   var meters=line.s.duplicate()
   meters.reverse()
   for j in meters.size():meters[j]=line.total-meters[j]
   var back={"p":points,"s":meters,"total":line.total,"stops":[]}
   for j in range(line.get("stops",[]).size()-1,-1,-1):
    var s=line.stops[j].duplicate()
    s[3]=line.total-s[3]
    back.stops.append(s)
   o.line=back
   o.cursor=line.total-o.cursor
   o.turning=not o.turning
   o.service_id=-1
   o.stop_idx=0
   while o.stop_idx<back.stops.size() and back.stops[o.stop_idx][3]<o.cursor+8.:o.stop_idx+=1
   o.halt=1.65
  else:
   o.stop_idx+=1
   o.halt=3.46
  return
 var goal=minf(o.vmax,sqrt(4.*delta))
 var bend=chassis(line,minf(finish,o.cursor+7.2))
 var dir=o.ang+PI if o.turning else o.ang
 var angle=absf(angle_difference(dir,bend.y))
 goal=minf(goal,clampf(1.46/maxf(.01,angle),1.9,7.91))
 var front=Vector3(-sin(dir),.0,-cos(dir))
 var eye=node.position+Vector3.UP*1.21
 var far=4.87+o.speed*.82
 o.driver_check-=dt
 if o.driver_check<=.0:
  o.driver_check=.092
  o.braking=false
  for dx in [0.,.884,-.884]:
   var origin=eye+node.basis.x*dx
   var hit=node.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(origin,origin+front*far,22,[node.get_rid()]))
   if not hit.is_empty():
    o.braking=true
    break
 if o.braking:goal=.0
 o.speed=move_toward(o.speed,goal,dt*(7.84 if goal<o.speed else 2.15))
 var t=minf(finish,o.cursor+o.speed*dt)
 var tr=chassis(line,t)
 var dest=host.d.grounded(tr.x,tr.z)
 dest.y=move_toward(node.position.y,dest.y,dt*3.)
 var prior=node.collision_mask
 node.collision_mask=22
 var obstruction=node.move_and_collide(dest-node.position,true,.001,true) if o.speed>.001 else null
 node.collision_mask=prior
 if obstruction:o.speed=.0
 if o.speed<.001:
  o.wait+=dt
  var hidden=solver.observing and (node.position-solver.observer).dot(solver.sight)<.0
  if o.wait>18. and not host.protected_view(o.node.position) and (gap>(152.*152. if host.driving else 65.*65.) or (hidden and gap>42.*42.)):host.remove_car(o)
  return
 o.wait=.0
 o.cursor=t
 o.ang=wrapf(tr.y+(PI if o.turning else .0),-PI,PI)
 node.position=dest
 node.rotation.y=o.ang
 solver.orient(o,dt)
 pivot(o)

func launch(host,pos:Vector3,first:bool)->bool:
 if not pos.is_finite():return false
 if host.guide and host.guide.get("passenger",false):return false
 var needed=1 if host.config==0 else 2
 for vehicle in host.moving:
  if vehicle.t==8:needed-=1
 if needed<=0:return false
 var v=Vector2(pos.x,pos.z)
 if first and not host.driving:
  var picks_init=nearby(v,91.)
  var count_init=0
  for p in picks_init:
   for n in [-37.8,45.,-66.]:
    var t=p[2]+n
    var gap=at(routes[p[1]],t).distance_to(v)
    if gap<18.9 or gap>132.:continue
    count_init+=1
    if board(host,p[1],t,true)!=null:return true
    if count_init>7:return false
  return false
 var fmin=host.traffic_forward_min()
 var fmax=host.traffic_outer_max()
 var picks=[]
 if host.driving:
  var fwd=host.primary_forward()
  var ahead=v+Vector2(fwd.x,fwd.z)*(fmin+34.)
  picks=nearby(ahead,118.)
  for extra in nearby(v,136.):
   if picks.size()<10:picks.append(extra)
 else:
  picks=nearby(v,128.)
 var offsets=[-32.,32.,-74.,74.,-118.,118.,-172.,172.,-216.,216.] if host.driving else [-76.,-104.,86.,-132.,116.]
 var count=0
 for p in picks:
  var route=routes[p[1]]
  for n in offsets:
   var t=p[2]+n
   if t<3. or t>=route.total-15.:continue
   var pt=chassis(route,t)
   var gap=Vector2(pt.x,pt.z).distance_to(v)
   if gap>fmax:continue
   var tram_vel=Vector3(-sin(pt.y),.0,-cos(pt.y))*7.91
   if not host.spawn_clear(Vector3(pt.x,pos.y,pt.z),tram_vel,false,false):continue
   count+=1
   if board(host,p[1],t,false)!=null:return true
   if count>9:return false
 return false

func rail_sound(host,o,dt:float,ds:float):
 var play=ds<1963. and o.speed>.19 and host.audio_fx and not host.audio_fx.muted and host.audio_fx.bank.has("steelrail")
 if not o.rattle and not play:return
 if not o.rattle:
  o.rattle=AudioStreamPlayer3D.new()
  o.rattle.stream=host.audio_fx.bank["steelrail"]
  o.rattle.unit_size=3.89
  o.rattle.max_distance=46.
  o.rattle.panning_strength=.783
  o.rattle.position=Vector3(.0,.48,-.231)
  o.rattle.volume_db=-60.
  o.node.add_child(o.rattle)
 if play and not o.rattle.playing:o.rattle.play(fposmod(o.cursor/6.21,8.))
 o.rattle.pitch_scale=clampf(o.speed/6.21,.475,1.64)
 var level=-12.3+linear_to_db(.286+.714*sqrt(o.speed/6.21)) if play else -60.
 o.rattle.volume_db=move_toward(o.rattle.volume_db,level,dt*114.)
 if not play and o.rattle.volume_db< -56.:o.rattle.stop()

func chime(host,o,dt:float,ds:float):
 o.sound_cool=maxf(.0,o.sound_cool-dt)
 var restart=false
 if o.speed<.15:o.was_waiting+=dt
 elif o.speed>.87:
  restart=o.was_waiting>2.91
  o.was_waiting=.0
 if o.sound_cool>.0 or ds>984. or o.speed<.52:return
 if not host.audio_fx or host.audio_fx.muted:return
 if not o.rung or restart:
  if not o.gong:
   o.gong=AudioStreamPlayer3D.new()
   o.gong.stream=host.audio_fx.bank["trambell"]
   o.gong.unit_size=4.875
   o.gong.max_distance=58.
   o.gong.panning_strength=.956
   o.gong.volume_db=-10.
   o.gong.position=Vector3(.0,1.028,-3.992)
   o.node.add_child(o.gong)
  o.gong.pitch_scale=.98+.012*posmod(o.id,4)
  o.gong.play()
  o.rung=true
  o.sound_cool=9.27

func step(o,observer:Vector3,dt:float,space,solver):
 if dt<=.00001 or not is_finite(dt) or not is_instance_valid(o.node):return
 var host=solver.host
 var gap=observer.distance_squared_to(o.node.position)
 if o.has("service_id"):
  run_local(o,dt,solver,gap)
  return
 if o.cursor>=o.line.total-FRONT-.041:
  if o.rattle:o.rattle.stop()
  var hidden_end=solver.observing and (o.node.position-solver.observer).dot(solver.sight)<.0
  if gap>(148.*148. if host.driving and not hidden_end else 34.*34.) and not host.protected_view(o.node.position):host.remove_car(o)
  else:o.speed=.0
  return
 var node:CharacterBody3D=o.node
 var half=host.specs[8][0]*.5
 var dir=-node.basis.z
 var origin=node.position+Vector3.UP*.868
 o.driver_check-=dt
 if o.driver_check<=.0:
  var f=half+1.371+.93*o.speed
  o.braking=false
  for dx in [.0,.848,-.848]:
   var eye=origin+node.basis.x*dx
   var q=PhysicsRayQueryParameters3D.create(eye,eye+dir*f,23,[node.get_rid()])
   if not space.intersect_ray(q).is_empty():
    o.braking=true
    break
  o.driver_check=.097+.007*posmod(o.id,4)
  o.signal_limit=host.d.crossings.approach(node.position,dir,half,o.speed)
 var goal=.0 if o.braking else minf(o.signal_limit,o.vmax)
 var bend=chassis(o.line,minf(o.cursor+3.,o.line.total-FRONT))
 var spin=absf(angle_difference(o.ang,bend.y))
 if spin>.052:goal=minf(goal,clampf(.831/maxf(.01,spin),1.3,5.91))
 o.speed=move_toward(o.speed,goal,dt*(7.91 if o.speed>goal else 1.927))
 rail_sound(host,o,dt,gap)
 if gap<2352.:chime(host,o,dt,gap)
 if o.speed<.06:
  o.wait+=dt
  var hidden_wait=solver.observing and (o.node.position-solver.observer).dot(solver.sight)<.0
  if o.wait>39.6 and not host.protected_view(o.node.position) and (gap>(148.*148. if host.driving and not hidden_wait else 40.*40.)):host.remove_car(o)
  else:
   solver.orient(o,dt)
   pivot(o)
  return
 o.wait=.0
 var travel=o.speed*dt
 var t=minf(o.cursor+travel,o.line.total-FRONT)
 var target=chassis(o.line,t)
 var delta=Vector3(target.x-node.position.x,.0,target.z-node.position.z)
 var maximum=travel+dt*1.82
 delta=delta.limit_length(maximum)
 var angle=rotate_toward(o.ang,target.y,dt*1.138)
 if absf(angle_difference(o.ang,angle))>.000007:
  if not solver.rotate_hull(node,angle):
   o.speed=.0
   o.braking=true
   return
  o.ang=angle
 if not solver.sweep(o,delta/dt,dt):
  var rest=Vector2(node.position.x-target.x,node.position.z-target.z).length()
  if rest<.167:o.cursor=t
 solver.orient(o,dt)
 pivot(o)

# When boarded in traffic, the same route can be driven from either end.
# Use the direction encoded by the original survey when the car is facing
# that way. For a parked tram facing the opposite direction use a reverse
# copy so the asymmetric wheelbase still lands on the two rail heads.
func capture(pos:Vector3,yaw:float):
 if routes.is_empty():return null
 var point=Vector2(pos.x,pos.z)
 var options=nearby(point,1.528)
 var best=1.884
 var result=null
 for q in options:
  var line=routes[q[1]]
  if q[2]<3. or q[2]>line.total-3.:continue
  var tr=chassis(line,q[2])
  var shift=absf(angle_difference(tr.y,yaw))
  var score=q[0]+minf(shift,PI-shift)*2.15
  if score>=best:continue
  var s=q[2]
  if shift>PI*.5:
   var pts=line.p.duplicate()
   pts.reverse()
   var tape=line.s.duplicate()
   tape.reverse()
   for i in tape.size():tape[i]=line.total-tape[i]
   line={"p":pts,"s":tape,"total":line.total}
   s=line.total-s
  best=score
  result={"line":line,"cursor":s,"route":q[1],"tolerance":.0}
 return result

func recover(host,p:Vector3):
 var options=nearby(Vector2(p.x,p.z),149.)
 for row in options:
  var path=routes[row[1]]
  for jump in [9.,-9.,23.,-23.,41.,-41.,.0,67.,-67.]:
   var t=row[2]+jump
   if t<3.1 or t>path.total-3.1:continue
   var tr=chassis(path,t)
   var pos=host.d.grounded(tr.x,tr.z)
   if host.impacts.can_park(pos,8,tr.y,false):return tr
 return null

# Reserve only the next section of the active rail service. Use points in
# the other vehicle's local frame so a tram on the parallel line can pass.
static func reserved(guide,here:Vector3,yaw:float,spec,span=INF)->bool:
 if not guide or not guide.get("passenger",false):return false
 var chain=guide.get("chain",PackedVector2Array())
 var p=Vector2(here.x,here.z)
 var left=Vector2(cos(yaw),-sin(yaw))
 var side=spec[1]*.5+1.19
 var half=spec[0]*.5+1.7
 var r=side*side+half*half
 for i in mini(chain.size(),int((span+12.)*.5) if is_finite(span) else chain.size()):
  var v=chain[i]-p
  if v.length_squared()>r:continue
  if absf(left.dot(v))<side and absf(left.cross(v))<half:return true
 return false

static func reserve(host):
 var g=host.guide
 if g.has("anchor") and absf(g.cursor-g.anchor)<4.:return
 g.anchor=g.cursor
 var chain=PackedVector2Array()
 for i in range(-3,55):chain.append(at(g.line,g.cursor+i*2.))
 g.chain=chain
 # Retire conflicting ambient spawns during boarding / at stream distance.
 # Authored changes to the player's parked fleet stay in the parking ledger.
 for o in host.moving.duplicate()+host.parked.values():
  if not is_instance_valid(o.node):continue
  var q=o.node.position
  var dist=q.distance_squared_to(host.actor.position)
  if dist>117.*117. or dist<70.*70. and g.has("started"):continue
  if reserved(g,q,o.ang,host.specs[o.t]):
   host.remove_car(o)
 g.started=true

func driver(host,dt:float)->bool:
 if dt<=.00001 or not is_finite(dt):return false
 var guide=host.guide
 var car:CharacterBody3D=host.actor
 var solver=host.impacts
 var route=guide.line
 var start=guide.cursor
 var signum=signf(host.speed)
 var terminal=route.total-FRONT-.002 if signum>0. else BACK+.002
 var remain=absf(terminal-start)
 var max_speed=sqrt(2.*5.45*remain)
 var ahead=chassis(route,clampf(start+signum*4.43,BACK,route.total-FRONT))
 var curve=absf(angle_difference(host.yaw,ahead.y))
 max_speed=minf(max_speed,sqrt(11.92/maxf(.01,curve)))
 if absf(host.speed)>max_speed:
  host.speed=move_toward(host.speed,signum*max_speed,dt*9.4)
  host.brake=true
 var t=clampf(start+dt*host.speed,BACK+.002,route.total-FRONT-.002)
 if remain<.005:host.speed=.0
 var tr=chassis(route,t)
 var correction=angle_difference(host.yaw,tr.y)
 var angle=rotate_toward(host.yaw,tr.y,dt*1.394)
 var shift=angle_difference(host.yaw,angle)
 host.angular=shift/maxf(dt,.000001)
 host.steering=.0
 solver.player_spin=.0
 solver.player_slide=Vector3.ZERO
 if guide.get("passenger",false):
  # Surveyed alignments supply the roadbed. Test the whole carriage against
  # vehicles and pedestrians without catching merged kerb / island colliders.
  var pos=host.d.grounded(tr.x,tr.z)
  pos.y=move_toward(car.position.y,pos.y,dt*2.94)
  var delta=pos-car.position
  var hit=null
  if delta.length_squared()>.0000001:
   var mask=car.collision_mask
   car.collision_mask=20
   hit=car.move_and_collide(delta,true,.001,true)
   car.collision_mask=mask
  if hit:
   var id=hit.get_collider_id()
   var hold=guide.get("hold",.0)+dt
   guide.hold=hold
   if solver.actors.has(id):
    solver.repel(solver.actors[id],-hit.get_normal(),car.position,1.8,true,host.yaw)
   elif solver.cars.has(id) and hold>2.1:
    # Recycle a stranded ambient car. Streamed parking entries reappear
    # when the reservation clears, just as they do on leaving a district.
    host.remove_car(solver.cars[id])
    guide.hold=.0
   host.speed=.0
   host.brake=true
   return true
  guide.hold=.0
  car.position=pos
  host.yaw=tr.y
  car.rotation.y=tr.y
  guide.cursor=t
  guide.tolerance=.0
  return false
 if absf(correction)>.000009:
  if solver.rotate_hull(car,angle):host.yaw=angle
  else:
   host.speed=.0
   host.brake=true
   return true
 var drift=Vector3(tr.x-car.position.x,.0,tr.z-car.position.z)
 # Recover from a deflection through a second swept move rather than
 # snapping onto the rail through the side of a stopped car.
 var length=absf(host.speed)*dt
 var command=drift.limit_length(length+dt*1.471)
 var hit=solver.sweep(null,command/dt,dt)
 var gap=Vector2(tr.x-car.position.x,tr.z-car.position.z).length()
 if not hit and gap<.087:guide.cursor=t
 if gap>.36:host.speed=move_toward(host.speed,.0,dt*7.349)
 if hit:host.brake=true
 guide.tolerance=gap
 return hit

func driver_wheels(host):
 var guide=host.guide
 var along=axles(guide.line,guide.cursor)
 var spring=host.dampers
 var road=host.player_vehicle.basis.transposed()*spring.road
 for axle in 2:
  var heading=angle_difference(host.yaw,axle_yaw(guide.line,along[axle]))
  var axis=Basis(Vector3.UP,clampf(heading,-.587,.587))
  for j in range(axle*2,axle*2+2):
   var pivot:Node3D=host.wheel_set[j][0]
   var anchor=spring.anchors[j]
   pivot.position+=road*(axis.x-Vector3.RIGHT)*anchor.x
   pivot.basis=road*axis


extends RefCounted
# Prevalidated routes in the directed left-hand lanes, sampled in metres.
# A separate controller follows each centreline without teleporting a body.
var table:PackedInt32Array
var vertices:PackedVector3Array
var sectors={}
var entries:PackedVector3Array
var host
var links={}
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
 links=JSON.parse_string(FileAccess.get_file_as_string("res://world/road_links.hkd"))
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
 # The last 3.6 m sample of these Sha Tin cul-de-sacs puts the nose
 # inside Street_10_-54. Stop one sample earlier and retain the brake ramp.
 for end in [[9400,748547,62,1882.711,-9610.043],[9401,748609,33,1882.449,-9609.748],[10896,887591,81,1917.532,-9635.586]]:
  var row=int(end[0])*3
  if row+2>=table.size() or links.has(str(end[0])):continue
  if table[row]!=end[1] or table[row+1]!=end[2]:continue
  var last=table[row]+table[row+1]-1
  if last>=vertices.size() or plan(vertices[last]).distance_to(Vector2(end[3],end[4]))>.02:continue
  if vertices[last].y!=0.:continue
  table[row+1]-=1
  for i in range(last-1,table[row]-1,-1):
   var v=vertices[i]
   v.y=minf(v.y,sqrt(5.06*flat(vertices[i+1]-v).length()+pow(vertices[i+1].y,2.))) if i<last-1 else .0
   vertices[i]=v
 assert(entries.size()==raw.decode_u32(16))
 preload("res://scripts/traffic_clearance.gd").adjust(self)
 if is_instance_valid(owner.d.kai_tak):owner.d.kai_tak.Streets.trim_traffic(self,owner.d.kai_tak)

static func flat(p:Vector3)->Vector3:return Vector3(p.x,.0,p.z)
static func plan(p:Vector3)->Vector2:return Vector2(p.x,p.z)

func candidates(pos:Vector3,initial:bool)->Vector3:
 if not pos.is_finite():return Vector3.INF
 if initial and not host.driving:
  var center=Vector2i(floori(pos.x/SPAN),floori(pos.z/SPAN))
  for i in 9:
   var id=center+Vector2i(randi_range(-1,1),randi_range(-1,1))
   if not sectors.has(id):continue
   var slice:Vector2i=sectors[id]
   if slice.y<=0:continue
   var e=entries[slice.x+randi_range(0,slice.y-1)]
   var index=table[int(e.x)*3]+int(e.y)
   if index<0 or int(e.y)+1>=table[int(e.x)*3+1] or index+1>=vertices.size():continue
   var p=vertices[index].lerp(vertices[index+1],e.z)
   var distance=flat(p-pos).length_squared()
   if distance<12.*12. or distance>136.*136.:continue
   return e
  return Vector3.INF
 var fwd=host.primary_forward()
 var base_ang=atan2(fwd.x,fwd.z)
 var fmin=host.traffic_forward_min()
 var fmax=host.traffic_outer_max()
 var spd=absf(host.speed) if host.driving else Vector2(host.impacts.oncoming.x,host.impacts.oncoming.z).length()
 var fast_mode=host.driving or spd>2.
 var side_min=(82.+spd*.5) if fast_mode else 46.
 var side_max=minf(235.,fmax)
 var attempts=14 if fast_mode else 10
 var fwd_slots=9 if fast_mode else 5
 var best=-INF
 var choice=Vector3.INF
 var accepted=0
 for i in attempts:
  var ang:float
  var r:float
  if i<fwd_slots:
   ang=base_ang+randf_range(-1.12,1.12)
   r=randf_range(fmin+4.,maxf(fmin+12.,fmax-3.))
  else:
   ang=base_ang+randf_range(1.18,TAU-1.18)
   r=randf_range(side_min,maxf(side_min+14.,side_max))
  var id=Vector2i(floori((pos.x+sin(ang)*r)/SPAN),floori((pos.z+cos(ang)*r)/SPAN))
  if not sectors.has(id):continue
  var slice:Vector2i=sectors[id]
  if slice.y<=0:continue
  var e=entries[slice.x+randi_range(0,slice.y-1)]
  var index=table[int(e.x)*3]+int(e.y)
  if index<0 or int(e.y)+1>=table[int(e.x)*3+1] or index+1>=vertices.size():continue
  var p=vertices[index].lerp(vertices[index+1],e.z)
  var d2=flat(p-pos).length_squared()
  if d2>fmax*fmax:continue
  var seg_dir=flat(vertices[index+1]-vertices[index])
  if seg_dir.length_squared()<.0001:continue
  var heading=seg_dir.normalized()
  if not host.spawn_clear(p,heading*11.6,false,false):continue
  # Rank safe samples by how close the lane comes to the observer's
  # direction of travel. Keep a few side entries to feed cross traffic.
  var offset=flat(p-pos)
  var relative=heading*8.-fwd*spd
  var eta=clampf(-offset.dot(relative)/maxf(relative.length_squared(),.1),.0,10.)
  var score=-(offset+relative*eta).length()+offset.normalized().dot(fwd)*25.
  if score>best:
   best=score
   choice=e
  accepted+=1
  if accepted>=(4 if fast_mode else 2):break
 return choice

# Avoid feeding a blocked approach. Test against the sampled lane instead
# of the straight sight ray so parked vehicles around a bend are included.
func blocked(first:int,last:int,origin:Vector3,kind:int)->bool:
 var blockers=[]
 for car in host.parked.values():
  if car.node.position.distance_squared_to(origin)<149.*149.:blockers.append(car)
 for car in host.moving:
  if car.wait>2.5 and car.node.position.distance_squared_to(origin)<149.*149.:
   blockers.append(car)
 if blockers.is_empty():return false
 var positions=PackedVector2Array()
 for car in blockers:positions.append(plan(car.node.position))
 var start=plan(origin)
 var radius=host.specs[kind][1]*.5+.14
 var distance=.0
 for k in range(first+1,last):
  var end=plan(vertices[k])
  var edge=end-start
  var length=edge.length()
  if length<.01:continue
  var tangent=edge/length
  for j in positions.size():
   var v=positions[j]-start
   var along=v.dot(tangent)
   if along< -4. or along>length+4. or absf(v.cross(tangent))>6.:continue
   var car=blockers[j]
   var axis=plan(car.node.basis.z)
   var spec=host.specs[car.t]
   var closest=v-tangent*clampf(along,.0,length)
   if absf(closest.dot(axis))>spec[0]*.5+radius or absf(closest.cross(axis))>spec[1]*.5+radius:continue
   if absf(v.cross(tangent))<radius+.5*(spec[0]*absf(axis.cross(tangent))+spec[1]*absf(axis.dot(tangent))):return true
  distance+=length
  if distance>135.:break
  start=end
 return false

func spawn(pos:Vector3,initial:bool):
 var seed_entry=candidates(pos,initial)
 if not seed_entry.is_finite():return
 var j=int(seed_entry.x)*3
 var base=table[j]
 var count=table[j+1]
 var from=int(seed_entry.y)
 var first=base+from
 if first<0 or first+1>=base+count or base+count>vertices.size():return
 # Do not seed a dead end in the visible driving area.
 if flat(vertices[base+count-1]-pos).length_squared()<168.*168. and not links.has(str(int(seed_entry.x))):return
 var vec=vertices[first].lerp(vertices[first+1],seed_entry.z)
 var raw_dir=flat(vertices[first+1]-vertices[first])
 if raw_dir.length_squared()<.0001:return
 var dir=raw_dir.normalized()
 var here=host.d.grounded(vec.x,vec.z)
 if not host.spawn_clear(here,dir*11.6,initial and not host.driving,false):return
 for car in host.moving:
  if is_instance_valid(car.node) and car.node.position.distance_squared_to(here)<13.5*13.5:return
 var kind=0 if randf()<.29 else randi_range(0,6)
 if table[j+2]==1 and randf()<.305:
  # Exclude long buses from the truncated outer graph, steep service
  # streets and locations where another double-decker is already queued.
  var margin=minf(minf(here.x-host.d.minimum.x,host.d.maximum.x-here.x),minf(here.z-host.d.minimum.y,host.d.maximum.y-here.z))
  var slope=absf(host.d.ground(here.x-dir.x*6.,here.z-dir.z*6.)-host.d.ground(here.x+dir.x*6.,here.z+dir.z*6.))
  var clear=margin>115. and slope<.841
  for other in host.moving:
   if other.t==7 and is_instance_valid(other.node) and other.node.position.distance_squared_to(here)<88.*88.:clear=false
  if clear:kind=7
 var ang=atan2(-dir.x,-dir.z)
 if host.d.crossings.tramway.reserved(host.guide,here,ang,host.specs[kind]):return
 if not host.impacts.can_park(here,kind,ang):return
 if blocked(first,base+count,here,kind):return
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
  if length>=620. and k>first+2:break
 x.route=int(seed_entry.x)
 x.next_vertex=first+path.size()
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
 var n:int=o.path.size()
 if n<2 or not is_finite(s):return 1
 var i:int=clampi(o.i,1,n-1)
 while i>1 and o.range_m[i-1]>s:i-=1
 while i<n-1 and o.range_m[i]<s:i+=1
 return i
static func sample(o,s:float)->Vector3:
 var i=segment(o,s)
 var use=clampf((s-o.range_m[i-1])/maxf(.001,o.range_m[i]-o.range_m[i-1]),.0,1.)
 return o.path[i-1].lerp(o.path[i],use)
static func forward(o,s:float)->Vector3:
 var front=sample(o,minf(o.length,s+1.27))
 var rear=sample(o,maxf(.0,s-1.27))
 var d=flat(front-rear)
 if d.length_squared()<.000001:return Vector3(-sin(o.ang),.0,-cos(o.ang))
 return d.normalized()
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
 if not is_instance_valid(a.node) or not is_instance_valid(b.node):return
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
   elif a.wait>1.8 and b.wait>1.8 and minf(da,db)>.34:
    # Pairwise ETA reservations can form a three-way cycle after a queue
    # stops. Use a consistent order until one driver starts moving. A red
    # signal or a blocked exit still outranks age; never bypass the sweep.
    var ready_a=a.signal_limit>.38 and a.leader_limit>.18
    var ready_b=b.signal_limit>.38 and b.leader_limit>.18
    if ready_a!=ready_b:winner=a.id if ready_a else b.id
    elif absf(a.wait-b.wait)>1.2:winner=a.id if a.wait>b.wait else b.id
    else:winner=maxi(a.id,b.id)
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

# Adopt a proven parallel path only across a clear, straight stretch.
# The leader in the other lane must already be beyond the merge envelope.
var changes=0
func merge(o,all:Array)->bool:
 if o.t>=7 or o.speed<3. or o.speed>9. or o.leader_limit>o.speed-.8 or o.signal_limit<12. or o.lease<12.:return false
 if o.length-o.progress<55. or epoch<o.get("retry_at",0):return false
 o.retry_at=epoch+19
 var p=o.node.position
 var dir=forward(o,o.progress)
 var side=Vector3(dir.z,.0,-dir.x)
 if forward(o,o.progress+28.).dot(dir)<.998:return false
 for lead in all:
  if lead==o or lead.speed<o.speed+1. or lead.length-lead.progress<50.:continue
  var shift=lead.node.position-p
  var gap=shift.dot(dir)
  if gap<30. or gap>46. or absf(shift.dot(side))<2.85 or absf(shift.dot(side))>3.93:continue
  var start=lead.progress-gap
  if start<.0 or forward(lead,start).dot(dir)<.999 or forward(lead,start+26.).dot(dir)<.999:continue
  var offset=sample(lead,start)-p
  if absf(offset.y)>.32 or absf(offset.dot(dir))>.55 or absf(offset.dot(side)-shift.dot(side))>.32:continue
  if host.driving:
   var player_delta=host.actor.position-p
   var along=player_delta.dot(dir)
   if along> -maxf(16.,absf(host.speed)*2.3) and along<31. and absf((player_delta-offset).dot(side))<2.8:continue
  var clear=true
  for car in all:
   if car==o:continue
   var rel=car.node.position-p
   var d0=rel.dot(dir)
   if d0> -maxf(14.,car.speed*2.2) and d0<28. and absf((rel-offset).dot(side))<2.51:
    clear=false
    break
  if not clear:continue
  var path=PackedVector3Array([p])
  var tape=PackedFloat32Array([.0])
  var cap=PackedFloat32Array([o.speed])
  var length=.0
  for i in range(1,13):
   var dist=i*2.
   var here=sample(o,o.progress+dist)
   var to=sample(lead,start+dist)
   if (to-here-offset).length()>.48:
    clear=false
    break
   var point=here.lerp(to,smoothstep(.0,24.,dist))
   var delta=point-path[-1]
   var yaw=atan2(-delta.x,-delta.z)
   if host.d.crossings.tramway.reserved(host.guide,point,yaw,host.specs[o.t]) or (i>=3 and not host.impacts.can_park(point,o.t,yaw)):
    clear=false
    break
   length+=flat(delta).length()
   path.append(point)
   tape.append(length)
   cap.append(minf(8.,o.vmax))
  if not clear:continue
  for k in range(segment(lead,start+24.),lead.path.size()):
   var step_m=flat(lead.path[k]-path[-1]).length()
   if step_m<.12:continue
   length+=step_m
   path.append(lead.path[k])
   tape.append(length)
   cap.append(lead.limit[k])
  o.route=lead.get("route",-1)
  o.next_vertex=lead.get("next_vertex",-1)
  o.path=path
  o.range_m=tape
  o.limit=cap
  o.length=length
  o.progress=.0
  o.i=1
  o.retry_at=epoch+102
  o.driver_check=.0
  changes+=1
  return true
 return false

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
 # Cache world positions once, keeping pair order stable for right-of-way.
 var points=PackedVector2Array()
 for car in all:points.append(plan(car.node.position))
 for i in all.size():
  for j in range(i+1,all.size()):
   if points[i].distance_squared_to(points[j])<=2209.:resolve(all[i],all[j],next)
 reservation=next
 epoch+=1
 if epoch%3==0:
  for car in all:
   if merge(car,all):break

func scan(o,space,solver,dir:Vector3):
 var half=host.specs[o.t][0]*.5
 var radius=host.specs[o.t][1]*.484
 var pos:Vector3=o.node.position
 var speed:float=o.speed
 o.leader_limit=40.
 o.signal_limit=host.d.crossings.approach(pos,dir,half,speed)
 # Sweep the centre and both front corners. Very near obstacles can
 # occupy a corner of a wide vehicle without intersecting its centre ray.
 var reach=half+minf(30.,6.4+speed*1.5+speed*speed/10.2)
 var right=Vector3(dir.z,.0,-dir.x)
 # A centre ray can start inside the leader when a queue compresses.
 # Check same-direction vehicles independently of the physics broad phase.
 for ahead_car in host.moving:
  if ahead_car==o or not is_instance_valid(ahead_car.node):continue
  var gap3=ahead_car.node.position-pos
  if absf(gap3.y)>1.55 or gap3.length_squared()>121.:continue
  var ahead=gap3.dot(dir)
  if ahead<.05 or absf(gap3.dot(right))>(radius+host.specs[ahead_car.t][1]*.47):continue
  if -ahead_car.node.basis.z.dot(dir)<.88:continue
  var room=ahead-half-host.specs[ahead_car.t][0]*.5-1.16
  if ahead>7. and flat(sample(o,minf(o.length,o.progress+ahead))-ahead_car.node.position).length()>1.74:continue
  var lead_v=maxf(.0,ahead_car.speed)
  o.leader_limit=minf(o.leader_limit,maxf(.0,minf(lead_v+room*.96,sqrt(maxf(.0,lead_v*lead_v+6.3*room)))))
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
   headway=1.61 if o.t==7 else 1.35
  elif solver.actors.has(hit.collider_id) or (hit.collider==host.actor and not host.driving):
   headway=1.69
  # Bend-aware sight distance: a wall straight ahead past a turn
  # need not stop a car whose centreline peels away before the wall.
  var future=sample(o,minf(o.length,o.progress+gap+half))
  if gap>1.84 and flat(hit.position-future).length()>radius+1.32:continue
  var room=gap-headway
  var soft=leader+(.89 if leader>.05 else 1.61)*(room-leader*(.88+.027*posmod(o.id,6)+.29*clampf(host.b.rainfall,.0,1.)+.18*float(o.t==7)))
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

# Join another validated sample of this carriageway before the baked tape ends.
var joined=0
func continue_lane(o):
 o.end_check=o.length
 var route=o.get("route",-1)
 if route<0:return
 var last=table[route*3]+table[route*3+1]
 var first=o.next_vertex
 if first>=last:
  var link=links.get(str(route))
  if link==null or link.size()!=3:return
  route=int(link[0])
  if o.t==7 and table[route*3+2]!=1:return
  first=int(link[1])
  last=table[route*3]+table[route*3+1]
  var keep=o.path.size()-int(link[2])
  if keep<2 or o.range_m[keep-1]<o.progress+3.:return
  o.path.resize(keep)
  o.limit.resize(keep)
  o.range_m.resize(keep)
  o.length=o.range_m[-1]
 o.route=route
 var start=o.length
 for n in range(first,last):
  var v=vertices[n]
  var p=host.d.grounded(v.x,v.z)
  var length=flat(p-o.path[-1]).length()
  if length<.06:continue
  if absf(p.y-o.path[-1].y)>maxf(.65,length*.34):break
  o.next_vertex=n+1
  o.path.append(p)
  o.limit.append(v.y)
  o.length+=length
  o.range_m.append(o.length)
  if o.length-start>240.:break
 if o.length>start+10.:joined+=1
 else:o.end_check=o.length

func step(o,eye:Vector3,dt:float,space,solver):
 if dt<=.00001 or not is_finite(dt) or not is_instance_valid(o.node):return
 var node:CharacterBody3D=o.node
 var to=flat(node.position-eye)
 var away=to.length_squared()
 if o.length-o.progress<28. and o.get("end_check",-.1)!=o.length and o.path.size()<720:continue_lane(o)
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
 # Let each driver react to the queue moving off at a slightly different time.
 if o.speed<.13 and goal<.15:
  o.launch_delay=.19+.047*posmod(o.id,8)+(.21 if o.t==7 else .0)
 elif o.get("launch_delay",.0)>.0:
  o.launch_delay=maxf(.0,o.launch_delay-dt)
  goal=.0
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
  var unseen=away>(164.*164. if host.driving else 96.*96.) or (hidden and away>27.*27.)
  var min_clear=150. if host.driving and not hidden else 51.
  if ((finished and o.wait>2.3) or o.wait>38.6) and (away>min_clear*min_clear or (hidden and away>18.*18.)) or (unseen and o.wait>12. and o.signal_limit>1.2 and o.lease<.2):
   if not host.protected_view(node.position):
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

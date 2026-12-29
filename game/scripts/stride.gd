extends RefCounted
# Six registered performances. Physical displacement drives a shared phase.
# Pelvis translation and sole / support data remain in reference-rig metres.
const CLIPS=6
const SIZE=192
const ITEMS=15
const UNIT=.9022757
const IDLE_ANKLE=.07662
const IDENTITY4=Vector4(0.,0.,0.,1.)
static var ranges:PackedVector4Array
static var tracks:PackedVector4Array
static var sole_profile:PackedVector2Array
var fields:PackedVector4Array
var anchors:Array[Vector3]=[Vector3.ZERO,Vector3.ZERO]
var force:Array[float]=[.0,.0]
var shoes:Array[Quaternion]=[Quaternion.IDENTITY,Quaternion.IDENTITY]
var planes:Array[float]=[.0,.0]
var clearance:Array[float]=[.0,.0]
var angles:Array[Vector2]=[Vector2.ZERO,Vector2.ZERO]
var position_delta=Vector3.ZERO
var leg_scale=1.
var blend_position=-1.
var left=0
var right=0
var rate=0.
var cycle=0.
var distance=0.
var hz=0.
var phase=0.
var stride=1.131
var start=.224
var finish=.366
var speed=0.
var intensity=0.
var offset=Vector3.ZERO
var registered=false
var landing_side=1.
var dominant=1.
var pulse=false
var airborne=false
var last_speed=0.
var drive=0.
var release=0.
var lateral=0.
var heading=Vector3.BACK
var terrain=Vector2.ZERO
var terrain_goal=Vector2.ZERO
var stop_time=-1.
var first_foot=0
var gathering_from:Array[Vector3]=[Vector3.ZERO,Vector3.ZERO]
var gathering_rot:Array[Vector2]=[Vector2.ZERO,Vector2.ZERO]
var reaching=0.

func reset():
 registered=false
 stop_time=-1.
 reaching=.0
 phase=.0
 release=.0
 drive=.0
 cycle=.0
 speed=.0
 last_speed=.0
 airborne=false
 blend_position=-1.
 position_delta=Vector3.ZERO
 terrain=Vector2.ZERO
 terrain_goal=Vector2.ZERO
 for i in 2:
  anchors[i]=Vector3.ZERO
  force[i]=.0

func surface(city,h,dt:float):
 # Sample the same compact ramp used by the collision controller. Limit the
 # reach to a curb, so a landing near a quay never reaches for the seabed.
 var p:Vector3=h.get_parent().position
 for i in 2:
  var y=.0
  if city!=null:
   var sole=p+h.basis*(anchors[i] if cycle>.05 else h.leg_data[i].rest)
   y=clampf(city.street_y(sole.x,sole.z,p.y-.082)+.082-p.y,-.141,.141)
  terrain_goal[i]=y
  terrain[i]=move_toward(terrain[i],y,dt*1.36)

static func read():
 if not ranges.is_empty():return
 var raw=FileAccess.get_file_as_bytes("res://world/locomotion.hkd")
 assert(raw.size()==16+CLIPS*(16+SIZE*ITEMS*16)+1025*8)
 assert(raw.slice(0,4).get_string_from_ascii()=="HKG3")
 assert(raw.decode_u32(4)==CLIPS and raw.decode_u32(8)==SIZE and raw.decode_u32(12)==ITEMS)
 var k=16
 for c in CLIPS:
  var h=raw.slice(k,k+16).to_float32_array()
  ranges.append(Vector4(h[0],h[1],h[2],h[3]))
  k+=16
  tracks.append_array(raw.slice(k,k+SIZE*ITEMS*16).to_vector4_array())
  k+=SIZE*ITEMS*16
 sole_profile=raw.slice(k).to_vector2_array()

func _init():
 read()
 fields.resize(ITEMS)
 fields[0]=Vector4(.0,.977,-.004,.0)
 for i in range(1,11):fields[i]=IDENTITY4

func measure(legs:Array):
 leg_scale=(legs[0].a+legs[0].b+legs[1].a+legs[1].b)*.5/UNIT

func set_speed(v:float,dt:float):
 var n=0
 while n<CLIPS-2 and v>ranges[n+1].x:n+=1
 left=n
 right=n+1
 # Preserve a true double-support walk through the brisk indoor pace.
 # Do not mix in an airborne jog until the walk/run transition.
 var mix_val=clampf((v-ranges[n].x)/(ranges[n+1].x-ranges[n].x),0.,1.)
 if n==2:mix_val=clampf((v-1.991)/(ranges[n+1].x-1.991),.0,1.)
 # Even a sudden obstruction cannot swap a running recovery leg for a
 # walking contact in a single tick. Limit the change in registered cycles.
 var destination=n+mix_val
 if blend_position<.0 or dt<=.0:blend_position=destination
 else:
  var limit=13.62 if destination>blend_position else 10.7
  if destination<=1.99 and blend_position<=1.99:limit=14.617
  blend_position=move_toward(blend_position,destination,dt*limit)
 left=clampi(floori(blend_position),0,CLIPS-2)
 right=left+1
 mix_val=clampf(blend_position-left,.0,1.)
 if mix_val<.00074:mix_val=.0
 if mix_val>.99926:
  left=right
  mix_val=.0
 rate=mix_val
 var tuning=ranges[left].lerp(ranges[right],rate)
 stride=tuning.y
 start=tuning.z
 finish=tuning.w
 intensity=clampf(speed/.92,.0,1.)
 stride*=lerpf(.634,1.,intensity)
func sample(t:float):
 var a=fposmod(t,1.)*SIZE
 var h=int(a)%SIZE
 var f=a-floorf(a)
 var i=(left*SIZE+h)*ITEMS
 var j=(left*SIZE+(h+1)%SIZE)*ITEMS
 if rate<=.0:
  for n in ITEMS:
   fields[n]=tracks[i+n].lerp(tracks[j+n],f)
 else:
  var offset2=SIZE*ITEMS
  for n in ITEMS:
   var x=tracks[i+n].lerp(tracks[j+n],f)
   var y=tracks[i+n+offset2].lerp(tracks[j+n+offset2],f)
   fields[n]=x.lerp(y,rate)
func q(k:int)->Quaternion:
 var x=fields[k]
 return Quaternion(x.x,x.y,x.z,x.w).normalized()
func boot(pitch:float)->Vector2:
 var c=clampf((pitch+.921)*301.88679245,.0,1023.999)
 var i=int(c)
 return sole_profile[i].lerp(sole_profile[i+1],c-i)

func update(h,dt:float,pace:float,flying:bool,turn:float,read_tracks:bool=true):
 var normalized=pace/maxf(.45,leg_scale*h.scale.y)
 var goal=smoothstep(.051,.817,normalized)
 var was=cycle
 # A critically damped acceleration of the pose weights leaves the physical
 # controller free to react immediately to a collision or a released key.
 if not registered or dt<=.0:
  speed=normalized
  cycle=goal
  phase=h.phase/TAU
  registered=true
 else:
  var k=1.-exp(-dt*(23.31 if normalized>speed else 15.86))
  speed=lerpf(speed,normalized,k)
  if absf(normalized-speed)<.008:speed=normalized
  var t=dt*(22.7 if goal>cycle else 19.6)
  var a=cycle-goal
  var b=t*(a+release)
  cycle=clampf(goal+(a+b)*exp(-t),.0,1.)
  release=(release-b)*exp(-t)
  if absf(cycle-goal)<.00036 and absf(release)<.001:
   cycle=goal
   release=.0
 # Stopping is a short step in its own right. Carry the unloaded foot
 # into stance before shifting weight and bringing the other one in.
 if h.is_local and not flying and dt>.0:
  if normalized>.694:
   stop_time=-1.
  elif stop_time>=.0:
   stop_time+=dt
   if stop_time>.42:stop_time=-1.
  elif last_speed>.694 and was>.23:
   stop_time=.0
   first_foot=0 if (force[0]<force[1]-.24 or (force[0]<=force[1]+.24 and anchors[0].length_squared()>anchors[1].length_squared())) else 1
   for i in 2:
    gathering_from[i]=anchors[i]
    gathering_rot[i]=angles[i]
 else:stop_time=-1.
 # Suppress acceleration spikes from grid precision and landing frames.
 var delta_v=(normalized-last_speed)/maxf(.0001,dt)
 if flying or airborne or dt<=.0:delta_v=.0
 elif h.is_local:delta_v=clampf(delta_v,-18.,13.)*smoothstep(.45,2.,absf(delta_v))
 reaching=lerpf(reaching,clampf(-delta_v*.047,.0,1.),1.-exp(-dt*23.))
 last_speed=normalized
 drive=lerpf(drive,clampf(delta_v*.006,-.091,.118),1.-exp(-dt*11.86))
 var before=phase+start
 set_speed(lerpf(speed,normalized,.416 if normalized>speed else .211),dt)
 # The last capture spans 3.69 m per cycle. Let the local runner
 # complete a full cycle at sprint speed without changing NPC cadence.
 var cadence=2.18 if h.is_local else 1.986
 hz=clampf(normalized/stride,.0,cadence)
 if h.is_local and normalized>.692 and reaching>.0 and not flying:
  hz=lerpf(hz,minf(cadence,maxf(1.408,hz+.264)),reaching*smoothstep(.8,2.6,normalized))
 if flying:
  if not airborne:
   dominant=-1. if cos(phase*TAU-.617)>.0 else 1.
  hz*=lerpf(1.,.235,h.airtime)
 if h.is_local and normalized>.12 and was<.016 and not flying:
  # Start out of double support. The free leg moves forward first.
  phase=floorf(phase)+(.157 if sin(phase*TAU)>=.0 else .657)
  before=phase+start
 phase+=dt*hz
 if phase>512.:
  phase-=512.
  before-=512.
 pulse=not flying and normalized>.4 and floori(2.*before)<floori(2.*(phase+start))
 if pulse:landing_side=1. if posmod(floori(2.*(phase+start)),2)==0 else -1.
 airborne=flying
 distance+=normalized*dt
 if not read_tracks:return
 if cycle>.0:sample(phase)
 if cycle<.004:
  force[0]=.0
  force[1]=.0
 var target=Vector3.BACK
 if h.is_local and h.walk_dir.length_squared()>.0015:
  target=h.walk_dir.normalized()
 # The body yaw catches up to the real direction of travel. Limit lateral
 # excursion at hard reversals and shorten crossover steps in a strafe.
 heading=target
 lateral=absf(target.x)
 offset=position_delta
 position_delta=Vector3.ZERO

func pelvis()->Vector3:
 var p=fields[0]
 return Vector3(p.x,p.y-.977,p.z)*leg_scale

func foot(h,d,index:int,dt:float,turn:float,local_player:bool)->Vector3:
 var side=d.side
 var rest:Vector3=d.rest
 var weight=cycle
 var value:Vector4=fields[11+index*2]
 var detail:Vector4=fields[12+index*2]
 var slope=value.w
 var dir=heading
 var crossed=clampf(-dir.x*side*signf(value.z),.0,1.)
 var rear=smoothstep(.14,.853,-dir.z)
 var sideways=smoothstep(.0,1.,lateral)
 var pitch=slope*lerpf(1.,-.653,rear)*(1.-.73*sideways)
 var yaw=detail.x*weight+.057*side*(1.-weight)
 yaw+=clampf(dir.x,-.779,.779)*.298
 var b0=boot(slope)
 var b1=boot(pitch*weight)
 var wide=1.-.486*sideways*crossed
 var run_dir=Vector3(dir.x*wide,.0,dir.z)
 var datum=Vector3(.0,.0,value.z-cos(detail.x)*b0.y)
 datum=run_dir*datum.z*lerpf(.634,1.,intensity)
 datum.x+=value.x-sin(detail.x)*b0.y+.044*side*sideways
 datum*=leg_scale
 datum.x=side*maxf(.038*leg_scale,side*datum.x)
 datum=Vector3(rest.x,0.,rest.z).lerp(datum,weight)
 var roll=Vector3(sin(yaw),.0,cos(yaw))*b1.y*leg_scale
 # Advance the leading shoe during the first half of a push-off.
 if local_player and weight>.0 and weight<1. and drive>.0:
  datum.z+=.124*smoothstep(.0,.218,datum.z)*smoothstep(.0,.042,drive)*smoothstep(.0,.41,weight)*(1.-smoothstep(.672,1.,weight))
 var lock=smoothstep(.184,.932,detail.z)*smoothstep(.495,.989,weight)*(1.-h.airtime)
 lock*=1.-smoothstep(.0012,.021,detail.w)
 if detail.w<.002 and detail.z>.845 and weight>.999 and h.airtime<=.0:lock=1.
 if local_player and dt>.0 and turn!=INF:
  var tracked=Basis(Vector3.UP,-turn)*anchors[index]-offset
  var diff=tracked-datum
  # Horizontal pressure centre is held through toe-off. Ease the final
  # correction only at the edge of the leg's reach or in a hard pivot.
  var loaded=minf(smoothstep(.0,.83,lock),smoothstep(.192,.821,force[index]))
  loaded*=smoothstep(.37,.843,weight)
  var radius=Vector2(tracked.x,tracked.z).length()
  # Pivots release before the knees can cross, whereas rolling onto the
  # front of the shoe allows the contact point to pass the ankle.
  var release_range=smoothstep(.691,.847,radius)
  var cross_limit=smoothstep(.046,.182,-tracked.x*side)
  var tolerance=1.-maxf(cross_limit,release_range)
  datum+=diff.limit_length(.487)*loaded*tolerance
 var settle=.0
 if local_player and stop_time>=.0:
  var t=clampf((stop_time-(.0 if index==first_foot else .143))/.197,.0,1.)
  var mix_step=smoothstep(.0,1.,t)
  gathering_from[index]=Basis(Vector3.UP,-turn)*gathering_from[index]-offset
  var goal=Vector3(rest.x,.0,rest.z)
  settle=sin(t*PI)*clampf(gathering_from[index].distance_to(goal)*.233,.012,.083)
  datum=gathering_from[index].lerp(goal,mix_step)
  var tilt=gathering_rot[index].lerp(Vector2(.0,side*.057),mix_step)
  pitch=tilt.x/maxf(.001,weight)
  yaw=tilt.y
  b1=boot(tilt.x)
  roll=Vector3(sin(yaw),.0,cos(yaw))*b1.y*leg_scale
  lock=(1.-smoothstep(.001,.019,settle))*lock

 anchors[index]=datum
 force[index]=lock
 var lift=b1.x*leg_scale+(rest.y-IDLE_ANKLE*leg_scale)*maxf(.0,cos(pitch*weight))
 var free=maxf(.0,detail.w)*weight*leg_scale
 if stop_time>=.0:free=maxf(free,settle)
 var pos=datum+roll
 pos.y=lift+free+terrain[index]*(1.-h.airtime)
 planes[index]=lerpf(.111*side,detail.y,weight)+dir.x*.273
 pitch*=weight
 var fold=h.airtime
 if fold>.0001:
  var jump=(Vector3(.118*side,.396,.317) if side==dominant else Vector3(side*.133,.457,-.483))*leg_scale
  pos=pos.lerp(jump,fold)
  pitch=lerpf(pitch,-.147 if side==dominant else .923,fold)
  yaw=lerpf(yaw,side*.143,fold)
 angles[index]=Vector2(pitch,yaw)
 clearance[index]=pos.y-boot(pitch).x*leg_scale
 shoes[index]=Quaternion(Vector3.UP,yaw)*Quaternion(Vector3.RIGHT,pitch)
 return pos

func solve(d,rig:Skeleton3D,hip:Vector3,rot:Quaternion,goal:Vector3,index:int):
 pose_leg(d,rig,hip,rot,goal,planes[index],shoes[index])

func pose_leg(d,rig:Skeleton3D,hip:Vector3,rot:Quaternion,goal:Vector3,knee_x:float,shoe_rot:Quaternion):
 var line=goal-hip
 var length=clampf(line.length(),.074,d.a+d.b-.00032)
 var axis=line.normalized()
 var advance=(length*length+d.a*d.a-d.b*d.b)/maxf(.01,2.*length)
 var bend=sqrt(maxf(.0,d.a*d.a-advance*advance))
 var pole=Vector3(knee_x,.0,1.).slide(axis)
 if pole.length_squared()<.00001:pole=Vector3(d.side,.0,.0).slide(axis)
 var thigh=axis*advance+pole.normalized()*bend
 var top=Quaternion(d.u,thigh.normalized())
 var shin=Quaternion(d.v,(axis*length-thigh).normalized())
 rig.set_bone_pose_rotation(d.i,rot.inverse()*top)
 rig.set_bone_pose_rotation(d.j,top.inverse()*shin)
 rig.set_bone_pose_rotation(d.k,shin.inverse()*shoe_rot)


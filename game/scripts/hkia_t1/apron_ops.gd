extends RefCounted
# Remote-stand ground movement. Every moving airframe remains visible at
# presence=1: it is pushed nose-out by its tow tractor, swung onto the
# outbound taxilane, taxis a one-way apron circuit, then turns onto its own
# stand's lead-in line and parks. Only one airframe moves at a time so no
# taxiing pair can meet; all other aircraft, tractors and baggage carts stay
# inside their own 86 m stand strip. Roster rolls happen only while the old
# airframe is completely outside the camera frustum.
const GATES=["511","512","513","514","515","520","521","522","523","524","516","517","518","519","525"]
const LEVEL=-14.262
const PERIOD=98.
const PUSH_TIME=36.
const SWING_TIME=8.
const TAXI_TIME=54.
const TAXI_Z=-640.
const TURN_R=50.
const RUN=126.
const ACCEL_FRACTION=.18
const SWAP_TIME=59.
const TUG_REACH=5.4
const CART_SIDE=45.
const CART_BASE=18.
const CART_TRAVEL=5.
const LENGTHS=[47.8,53.6,44.6,42.8,37.57,44.51]
const WING_RADIUS=32.4
var bays={}
var reserves=[]
var movable=[]
var elapsed=0.
var pinned=-1
var active_code=""
var active_slot=-1
var phase_origin=0.

static func portal(code):
 return Transform3D(Basis(Vector3.UP,PI),Vector3(500.+86.*GATES.find(code),LEVEL,-528.))

func reserve(field,jet,number):
 var home=jet.transform
 if jet.visible:
  jet.set_instance_shader_parameter("presence",1.)
  reserves.append([jet,home,number*37.])

func traffic(field,dt):
 # Exterior reserve aircraft are stored on marked maintenance stands. They
 # never fade: real scheduled apron motion is driven by advance() in T1.
 if field.local_flight:return
 for slot in reserves:
  var jet=slot[0]
  if is_instance_valid(jet):
   if jet.transform!=slot[1]:jet.transform=slot[1]
   if not jet.visible:jet.visible=true

func setup(t):
 bays.clear()
 for code in GATES:
  var rows=[]
  for i in t.schedule.size():
   if t.schedule[i][4]==code:rows.append(i)
  if rows.is_empty():continue
  var tractor=t.b.instance("gse_tractor",t.apron,Vector3.ZERO,0.,Vector3.ONE,2)
  var cart=t.b.instance("gse_carriage",t.apron,Vector3.ZERO,0.,Vector3.ONE,2)
  bays[code]={"code":code,"rows":rows,"index":-1,"jet":null,"home":Transform3D.IDENTITY,"model":0,
   "tug":tractor,"cart":cart,"cycle":0,"occupied":true,"first":0,"swapped":false,"pending":false}

func _publish_bay(t,bay):
 t.day_picks[bay.code]=bay.index
 for other in t.stands.RELIEF:
  if t.stands.RELIEF[other]==bay.code and not bays.has(other):t.day_picks[other]=bay.index
 t.update_gate(bay.code)
 for other in t.stands.RELIEF:
  if t.stands.RELIEF[other]==bay.code and not bays.has(other):t.update_gate(other)
 if t.boards:t.boards.roster_changed()

func _use_row(t,bay,idx):
 var st=t.stands
 if is_instance_valid(bay.jet):
  st.assigned.erase(bay.index)
  st.release_plane(bay.jet)
  bay.jet=null
 var row=t.schedule[idx]
 var kind=st.model_id(row)
 bay.index=idx
 bay.model=kind
 bay.home=st.stand(portal(bay.code),kind)
 var jet=st.acquire(t,kind,st.carrier(row))
 st.repaint(jet,row)
 jet.visible=true
 jet.set_instance_shader_parameter("presence",1.)
 jet.set_instance_shader_parameter("docking",1. if idx==pinned else 0.)
 jet.transform=bay.home
 bay.jet=jet
 st.assigned[idx]=["R"+bay.code,jet]
 bay.occupied=true

func select(t):
 pinned=t.flight_pick
 elapsed=0.
 phase_origin=0.
 active_code=""
 active_slot=-1
 var st=t.stands
 var start=st.minutes(t.schedule[pinned])
 var held_code=str(t.schedule[pinned][4])
 movable.clear()
 for code in GATES:
  if not bays.has(code):continue
  var bay=bays[code]
  bay.first=0
  var best=1441
  for j in bay.rows.size():
   var delta=posmod(st.minutes(t.schedule[bay.rows[j]])-start,1440)
   if delta<best:
    best=delta
    bay.first=j
  if code==held_code:
   bay.first=bay.rows.find(pinned)
  else:
   movable.append(code)
  bay.cycle=0
  bay.swapped=false
  bay.pending=false
  var idx=pinned if code==held_code else bay.rows[bay.first]
  _use_row(t,bay,idx)
  bay.tug.transform=Transform3D(bay.home.basis,bay.home.origin-bay.home.basis.z*TUG_REACH)
  _place_cart(bay)
  bay.occupied=true
 for code in bays:_publish_bay(t,bays[code])

func _place_cart(bay):
 var home=bay.home
 var phase=elapsed*.28+float(GATES.find(bay.code))*1.37
 var journey=.5+.5*sin(phase)
 var back=CART_BASE+CART_TRAVEL*smoothstep(.12,.88,journey)
 bay.cart.transform=Transform3D(home.basis,Vector3(home.origin.x+CART_SIDE,home.origin.y,home.origin.z-back))

func _park(t,bay):
 bay.jet.transform=bay.home
 bay.jet.visible=true
 bay.jet.set_instance_shader_parameter("presence",1.)
 bay.jet.set_instance_shader_parameter("docking",1. if bay.index==pinned else 0.)
 bay.tug.transform=Transform3D(bay.home.basis,bay.home.origin-bay.home.basis.z*TUG_REACH)
 _place_cart(bay)
 bay.occupied=true

func _taxi_length(home,model):
 var d=LENGTHS[model]*.5
 var centre=home.origin+home.basis.z*d
 return RUN+PI*TURN_R+(RUN-TURN_R)+PI*TURN_R*.5+(centre.z-(TAXI_Z-TURN_R))

func _taxi_distance(t0,leng):
 var ramp=TAXI_TIME*ACCEL_FRACTION
 var speed=leng/(TAXI_TIME-ramp)
 var tt=clampf(t0,0.,TAXI_TIME)
 if tt<ramp:return .5*(speed/ramp)*tt*tt
 if tt>TAXI_TIME-ramp:
  var left=TAXI_TIME-tt
  return leng-.5*(speed/ramp)*left*left
 return .5*speed*ramp+speed*(tt-ramp)

func _taxi_pose(home,model,s):
 var d=LENGTHS[model]*.5
 var c0=home.origin+home.basis.z*d
 var cx=c0.x
 var cy=home.origin.y
 var hz=c0.z
 var x=s
 var yaw=-PI*.5
 var at=Vector3.ZERO
 var side_len=PI*TURN_R
 var west_len=RUN-TURN_R
 var corner_len=PI*TURN_R*.5
 if x<=RUN:
  at=Vector3(cx+x,cy,TAXI_Z)
 elif x<=RUN+side_len:
  var phi=(x-RUN)/TURN_R
  at=Vector3(cx+RUN+TURN_R*sin(phi),cy,TAXI_Z-TURN_R+TURN_R*cos(phi))
  yaw=-PI*.5+phi
 elif x<=RUN+side_len+west_len:
  at=Vector3(cx+RUN-(x-RUN-side_len),cy,TAXI_Z-2.*TURN_R)
  yaw=PI*.5
 elif x<=RUN+side_len+west_len+corner_len:
  var phi=(x-RUN-side_len-west_len)/TURN_R
  at=Vector3(cx+TURN_R-TURN_R*sin(phi),cy,TAXI_Z-TURN_R-TURN_R*cos(phi))
  yaw=PI*.5+phi
 else:
  var along=x-RUN-side_len-west_len-corner_len
  at=Vector3(cx,cy,TAXI_Z-TURN_R+along)
  yaw=PI
 var basis=Basis(Vector3.UP,yaw)
 return Transform3D(basis,at-basis.z*d)

func _air_pose(bay,local_t):
 var home=bay.home
 var d=LENGTHS[bay.model]*.5
 var c0=home.origin+home.basis.z*d
 var cy=home.origin.y
 if local_t<PUSH_TIME:
  var dist=c0.z-TAXI_Z
  var k=smoothstep(0.,1.,local_t/PUSH_TIME)
  var basis=Basis(Vector3.UP,PI)
  return Transform3D(basis,Vector3(c0.x,cy,c0.z-dist*k)-basis.z*d)
 if local_t<PUSH_TIME+SWING_TIME:
  var k=smoothstep(0.,1.,(local_t-PUSH_TIME)/SWING_TIME)
  var basis=Basis(Vector3.UP,PI+PI*.5*k)
  return Transform3D(basis,Vector3(c0.x,cy,TAXI_Z)-basis.z*d)
 var taxi_t=local_t-PUSH_TIME-SWING_TIME
 var path_len=_taxi_length(home,bay.model)
 var s=_taxi_distance(taxi_t,path_len)
 return _taxi_pose(home,bay.model,s)

func _outside_view(t,bay):
 if DisplayServer.get_name()=="headless":return true
 var cam=t.g.cam
 if cam==null or not is_instance_valid(cam):return true
 var jet=bay.jet
 if not is_instance_valid(jet) or not jet.is_visible_in_tree():return true
 var span=17.9 if bay.model>=4 else WING_RADIUS if bay.model in [0,1] else 30.4
 var length=LENGTHS[bay.model]
 for p in [Vector3(0,2,0),Vector3(0,2,length),Vector3(-span,2,length*.5),Vector3(span,2,length*.5)]:
  if cam.is_position_in_frustum(jet.global_transform*p):return false
 return true

func _next_roster(t,bay):
 bay.cycle+=1
 bay.swapped=true
 bay.pending=false
 var idx=bay.rows[(bay.first+bay.cycle)%bay.rows.size()]
 if idx==bay.index:return false
 _use_row(t,bay,idx)
 _publish_bay(t,bay)
 return true

func advance(t,dt=0.):
 if pinned<0 or bays.is_empty():return
 elapsed+=dt
 if movable.is_empty():
  for code in bays:_place_cart(bays[code])
  return
 var slot=floori(elapsed/PERIOD)
 if slot!=active_slot:
  if active_slot>=0 and bays.has(active_code):
   var prior=bays[active_code]
   _park(t,prior)
   if not prior.swapped:prior.pending=true
  active_slot=slot
  active_code=movable[slot%movable.size()]
  var fresh=bays[active_code]
  fresh.swapped=false
  # Assignment, parking and changes of slot own these uniforms. The
  # physical taxi pose must still be integrated on every catch-up tick.
  fresh.jet.set_instance_shader_parameter("presence",1.)
  fresh.jet.set_instance_shader_parameter("docking",0.)
 var local_t=clampf(elapsed-slot*PERIOD,0.,PERIOD)
 for code in GATES:
  if not bays.has(code):continue
  var bay=bays[code]
  if code!=active_code:
   # select() and the slot transition above already parked the jet
   # and tug. Only the baggage cart keeps moving between handovers.
   if bay.pending and not bay.swapped and _outside_view(t,bay) and _next_roster(t,bay):
    _park(t,bay)
   else:_place_cart(bay)
   continue
  var pose=_air_pose(bay,local_t)
  bay.jet.transform=pose
  if not bay.jet.visible:bay.jet.visible=true
  bay.tug.transform=Transform3D(pose.basis,pose.origin-pose.basis.z*TUG_REACH)
  _place_cart(bay)
  bay.occupied=pose.origin.distance_to(bay.home.origin)<.4
  if local_t>=SWAP_TIME and not bay.swapped and _outside_view(t,bay):
   if _next_roster(t,bay):
    pose=_air_pose(bay,local_t)
    bay.jet.transform=pose
    bay.jet.visible=true
    bay.jet.set_instance_shader_parameter("presence",1.)
    bay.tug.transform=Transform3D(pose.basis,pose.origin-pose.basis.z*TUG_REACH)
   bay.occupied=pose.origin.distance_to(bay.home.origin)<.4

extends Node3D
const WORLD=Vector3(-24378.035,3.697,-2173.425)
const ROT=-2.80822572
var planes=[]
var bank
var local_flight=false
var timer=0.
var jets=[]
var bridge
var ground_ops=[]
var shadows=[]
var apron_objects
var runway_exit=Curve3D.new()
var lineup=Curve3D.new()
var mobile_shapes=[]
const EQUIPMENT={"tractor":Vector3(2.18,2.03,4.42),"highlift":Vector3(2.58,5.47,8.46),"carriage":Vector3(1.93,1.714,3.19),"bus":Vector3(2.91,2.716,12.38)}
var route=Curve3D.new()
var tick0=0
var last_camera=Vector3.INF
const CURB_Z=[-47.41,25.93,101.12]
var vestibules=[]
var entrance_time=-1.
func ground_centre():
 # Two half-size poles outside entrance B, below the 5.2 m canopy.
 var flags=preload("res://scripts/civic.gd").flags(self,Vector3(-317.184,.0,31.226),-PI*.5)
 flags.scale=Vector3.ONE*.497
 bank.instance("landside",self,Vector3.ZERO,.0,Vector3.ONE,2)
 var barriers=StaticBody3D.new()
 barriers.name="Landside"
 add_child(barriers)
 for c in JSON.parse_string(FileAccess.get_file_as_string("res://world/curb.hkd")):
  equipment(barriers,Transform3D(Basis.IDENTITY,Vector3(c[0],.0,c[1])),Vector3(c[2],c[4],c[3]))
 for z in CURB_Z:
  var pair=[]
  for s in [-1.,1.]:
   var panel=bank.instance("curbdoor",self,Vector3(-304.51,.0,z+s*1.071),.0,Vector3.ONE,2)
   pair.append(panel)
  vestibules.append({"z":z,"pair":pair,"aperture":.0})
func slide_entrances(cam,seconds):
 var dt=clampf(seconds-entrance_time,.0,.119)
 entrance_time=seconds
 for item in vestibules:
  var target=1. if absf(cam.z-item.z)<3.172 and absf(cam.x+304.51)<5.53 else .0
  if is_equal_approx(target,item.aperture):continue
  item.aperture=move_toward(item.aperture,target,dt*(2.77 if target>.0 else 1.521))
  var dist=1.071+1.992*smoothstep(.0,1.,item.aperture)
  item.pair[0].position.z=item.z-dist
  item.pair[1].position.z=item.z+dist
func terminal_near(pos:Vector3,heading=Vector3.ZERO):
 if local_flight or pos.distance_squared_to(WORLD)>352800.:return -1
 var p=to_local(pos)
 if absf(p.y)>1.846 or p.x< -311.07 or p.x> -303.22:return -1
 var walking=heading!=Vector3.ZERO
 if walking and (p.x< -305.11 or (global_basis.inverse()*heading).x<.31):return -1
 for j in 3:
  if absf(CURB_Z[j]-p.z)<(1.802 if walking else 4.352):return j
 return -1
func terminal_enter(e,j:int):
 var m=e.metro
 var gate=m.gate_id(int(m.codes.AIR))
 for i in m.stops[int(m.codes.AIR)].gates:
  if m.doors[i].ref=="ABC"[j]:gate=i
 m.opener(e,gate)
 if not e.interior or e.current!=7:return
 var a=e.interior
 e.last_visited[str(772085062)]=true
 a.landside=j
 a.look=-PI*.5
 a.tilt=-.048
 a.start=a.p(29.743,.036,.0)
 a.position_player()
 e.back_position=to_global(Vector3(-308.091,.071,CURB_Z[j]))
 e.back_yaw=wrapf(ROT+PI*.5,-PI,PI)
 e.back_pitch=-.068
 e.g.notice("T1  ·  "+"ABC"[j]+" 入口     离港大堂   /   Departures")
func assemble(lib,indoor=false):
 bank=lib
 local_flight=indoor
 transform=Transform3D(Basis(Vector3.UP,ROT),WORLD) if not indoor else Transform3D(Basis.IDENTITY,Vector3(.0,-14.262,.0))
 lib.airside()
 if not indoor:
  lib.instance("cheklapkok",self,Vector3.ZERO,.0,Vector3.ONE,2)
  lib.instance("terminal_shell",self,Vector3.ZERO,.0,Vector3.ONE,2)
 var tarmac=lib.instance("airside",self,Vector3.ZERO,.0,Vector3.ONE,2)
 tarmac.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 if not indoor:lib.instance("north_link",self,Vector3.ZERO,.0,Vector3.ONE,2)
 lib.instance("apron_env",self,Vector3.ZERO,.0,Vector3.ONE,2)
 lib.instance("gatefit",self,Vector3.ZERO,.0,Vector3.ONE,2)
 lib.instance("gate_support",self,Vector3.ZERO,.0,Vector3.ONE,2)
 if not indoor:
  ground_centre()
  apron_objects=StaticBody3D.new()
  apron_objects.name="RampEquipment"
  add_child(apron_objects)
  for col in JSON.parse_string(FileAccess.get_file_as_string("res://world/pier_shapes.hkd")):
   equipment(apron_objects,Transform3D(Basis(Vector3.UP,col[2]),Vector3(col[0],-.051,col[1])),Vector3(col[3],col[4],col[5]))
 var parked=JSON.parse_string(FileAccess.get_file_as_string("res://world/ramp.hkd"))
 for k in ["tractor","bus","highlift","carriage"]:
  var list=[]
  for o in parked:
   if k!=o[0] or (indoor and (o[1]>821. or o[1]< -148.)):continue
   list.append(Transform3D(Basis(Vector3.UP,o[3]),Vector3(o[1],-.056,o[2])))
   if not indoor:equipment(apron_objects,list.back(),EQUIPMENT[k])
  if list.is_empty():continue
  var fleet=MultiMesh.new()
  fleet.transform_format=MultiMesh.TRANSFORM_3D
  fleet.mesh=lib.model("gse_"+k)
  fleet.instance_count=list.size()
  for i in list.size():fleet.set_instance_transform(i,list[i])
  var node=MultiMeshInstance3D.new()
  node.layers=2
  node.multimesh=fleet
  add_child(node)
 for i in range(6):
  var veh=lib.instance("gse_bus" if i%3==0 else "gse_tractor",self,Vector3.ZERO,.0,Vector3.ONE,2)
  ground_ops.append(veh)
  if not indoor:
   var body=AnimatableBody3D.new()
   body.sync_to_physics=false
   body.collision_mask=0
   add_child(body)
   equipment(body,Transform3D.IDENTITY,EQUIPMENT.bus if i%3==0 else EQUIPMENT.tractor)
   mobile_shapes.append(body)
 bridge=lib.instance("airbridges",self,Vector3.ZERO,.0,Vector3.ONE,2)
 for p in JSON.parse_string(FileAccess.get_file_as_string("res://world/hkia.hkd")):
  if indoor and (p[3]< -142. or p[3]>1080.):continue
  var air=plane(p[1],int(p[2]))
  air.name=p[0]
  if p[0]=="S31":air.set_instance_shader_parameter("pheasant",1.)
  air.position=Vector3(p[3],0.,p[4])
  air.rotation.y=p[5]
  if not indoor:
   var obstacle=StaticBody3D.new()
   obstacle.position=air.position
   obstacle.rotation.y=p[5]
   add_child(obstacle)
   for s in [[0.,5.2,31.,5.2,5.4,55.],[-10.,2.87,24.,3.6,3.6,5.],[10.,2.87,24.,3.6,3.6,5.],[.0,1.97,5.5,1.29,3.98,2.],[-5.,1.27,32.,2.,2.6,3.],[5.,1.27,32.,2.,2.6,3.],[-21.,3.32,-6.,1.72,7.,1.78]]:
    var node=CollisionShape3D.new()
    var shape=BoxShape3D.new()
    shape.size=Vector3(s[3],s[4],s[5])
    node.shape=shape
    node.position=Vector3(s[0],s[1],s[2])
    obstacle.add_child(node)
 for info in [["a359",0],["b77w",0],["a333",0]]:
  var m=plane(info[0],info[1])
  jets.append(m)
  m.set_instance_shader_parameter("power",.85)
  var silhouette=MeshInstance3D.new()
  var quad=PlaneMesh.new()
  quad.size=Vector2(174.,174.)
  quad.material=bank.roll_material()
  silhouette.mesh=quad
  silhouette.layers=2
  silhouette.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  add_child(silhouette)
  shadows.append(silhouette)
 var network=JSON.parse_string(FileAccess.get_file_as_string("res://world/taxilines.hkd"))
 for line in 3:
  var r=[route,runway_exit,lineup][line]
  r.bake_interval=1.114
  for q in network[line]:r.add_point(Vector3(q[0],.0,q[1]))

func equipment(parent:CollisionObject3D,pose:Transform3D,size:Vector3):
 var node=CollisionShape3D.new()
 var shape=BoxShape3D.new()
 shape.size=size
 node.shape=shape
 pose.origin+=Vector3.UP*size.y*.5
 node.transform=pose
 parent.add_child(node)

func imprint(i:int,origin:Vector3,cam:Vector3,yaw:float,pitch:float,opacity=1.,taxi=false):
 var m=shadows[i]
 var sun=Vector3(.829,.236,-.548) if local_flight else Vector3(.971,.228,.073)
 var base=Vector3(-31.,.0,18.) if local_flight else Vector3(-42.,.0,.0)
 var contact=origin-sun*(origin.y/sun.y)
 var d=cam.distance_to(contact)
 var reach=192. if local_flight else bank.sunlight_range
 var fade=smoothstep(reach*.625,reach,d)
 var mix0=bank.mats.ramp.get_shader_parameter("amber")
 var mist=bank.mats.ramp.get_shader_parameter("showers")
 var power=(float(mix0) if mix0!=null else .0)*(1.-.867*(float(mist) if mist!=null else .0))
 var altitude=opacity*(1.-smoothstep(14.,153.,origin.y))
 m.visible=jets[i].visible and power>.02 and fade>.001 and altitude>.0 and d<6410.
 if not m.visible:return
 m.position=contact+base+Vector3.UP*.044
 var index:float
 var limit:int
 var frame_id=135 if local_flight else 0
 if taxi:
  index=90.+clampf((fposmod(yaw,TAU)-PI*.5)*36./PI,.0,36.)
  limit=126
 elif i==0:
  index=72.+6.*clampf(pitch/.181,.0,1.)
  limit=78
 elif i==1:
  index=79.+3.*(1.-clampf(pitch/.064,.0,1.))+clampf((-yaw-PI*.5)/.094,.0,7.)
  limit=89
 else:
  index=fposmod(yaw,TAU)*72./TAU
  limit=71
 var lo=floori(index)
 var hi=lo+1 if lo<limit else (0 if i==2 else limit)
 m.set_instance_shader_parameter("frames",Vector4(frame_id+lo,frame_id+hi,index-lo,fade*power))
 m.set_instance_shader_parameter("attenuation",Vector2(altitude,.018*origin.y))

func plane(key:String,id:int):
 var m=bank.instance(key+"_2",self,Vector3.ZERO,.0,Vector3.ONE,2)
 m.set_instance_shader_parameter("carrier",float(id))
 m.set_instance_shader_parameter("registration",float(planes.size()))
 planes.append([m,key,2])
 return m
func place(m,origin:Vector3,yaw:float,pitch:float,r:float,alt:float,opacity=1.,landing=false):
 var b=Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,pitch)
 m.transform=Transform3D(b,origin-b.z*r)
 m.set_instance_shader_parameter("aloft",smoothstep(.0,60.,alt))
 m.set_instance_shader_parameter("gear",1. if landing else 1.-smoothstep(22.,107.,alt))
 m.set_instance_shader_parameter("presence",opacity)
 m.visible=opacity>.001
func update(eye:Vector3,seconds:float,force=false):
 var cam=to_local(eye)
 if not local_flight:slide_entrances(cam,seconds)
 # Buses and tractors share a constant headway. The markings flare out at
 # the two ends of the service lane to accommodate the turning circle.
 for i in ground_ops.size():
  var veh=ground_ops[i]
  veh.transform=service_pose(i,seconds)
  if not local_flight:mobile_shapes[i].transform=veh.transform

 # B10 to runway centreline, brake to a stop and wait for clearance.
 # The distance reference is the main landing gear, also used for lift-off.
 var lead=lineup.get_baked_length()
 const TAXI=8.277
 const SLOW=4.6
 const HOLD=3.8
 var inbound=lead/TAXI+SLOW*.5+HOLD
 var t=fposmod(seconds+28.+inbound,138.+inbound)-inbound
 var dist=85.5/74.*clampf(t,.0,37.)**2+maxf(t-37.,.0)*85.5
 var alt=maxf(t-37.,.0)
 var climb=10.8*alt*smoothstep(-1.,7.,alt)
 var start=Vector3(65.+dist,climb,806.31)
 var rotation0=.181*smoothstep(32.1,39.,t)
 var heading0=-PI*.5
 if t<.0:
  var remaining=maxf(.0,-t-HOLD)
  var at=lead-TAXI*(maxf(.0,remaining-SLOW)+.5*minf(remaining,SLOW)**2/SLOW)
  start=lineup.sample_baked(at,true)
  var point=lineup.sample_baked(at+10.,true)-lineup.sample_baked(maxf(.0,at-7.),true)
  heading0=atan2(-point.x,-point.z)
 var phase=smoothstep(.0,8.,t+inbound)*(1.-smoothstep(115.,133.,t))
 place(jets[0],start,heading0,rotation0,33.29,climb,phase)
 imprint(0,start,cam,heading0,rotation0,phase,t<.0)
 # J4 and then J1 beyond the remote stands. Blend in on final approach.
 var finish=40.692+(runway_exit.get_baked_length()-.15)/11.449
 var u=fposmod(seconds+54.,finish+96.)-96.
 var sink=maxf(.0,-u*3.941)*smoothstep(-.1,4.,-u)
 var decel=clampf(u,.0,40.692)
 var run=72.*minf(.0,u)+72.*decel-.744*decel*decel+maxf(.0,u-40.692)*11.449
 var end=Vector3(1038.+run,sink,-729.69)
 var turn=-PI*.5
 if run>1698.98:
  var at=run-1698.98
  end=runway_exit.sample_baked(at,true)
  var point=runway_exit.sample_baked(at+6.,true)-runway_exit.sample_baked(maxf(.0,at-5.),true)
  turn=lerp_angle(-PI*.5,atan2(-point.x,-point.z),smoothstep(.0,12.,at))
 var flare=.064*(1.-smoothstep(.6,4.1,u))
 var visibility=smoothstep(-96.,-79.,u)*(1.-smoothstep(finish-7.8,finish,u))
 place(jets[1],end,turn,flare,37.11,sink,visibility,true)
 imprint(1,end,cam,turn,flare,visibility)
 var arc=route.get_baked_length()
 var q=fposmod(164.+seconds*7.42,arc)
 var pp=route.sample_baked(q,false)
 var front=route.sample_baked(fposmod(q+16.,arc),true)
 var back=route.sample_baked(fposmod(q-9.,arc),true)
 var heading=(front-back).normalized()
 var dir=atan2(-heading.x,-heading.z)
 place(jets[2],pp,dir,.0,26.2,.0)
 imprint(2,pp,cam,dir,.0)

 tick0+=1
 if not force and tick0%9!=0 and last_camera.distance_squared_to(cam)<92.:return
 last_camera=cam
 for item in planes:
  var m=item[0]
  var r=cam.distance_to(m.position+m.basis.z*31.)
  var lod=0 if r<183. else 1 if r<532. else 2
  if lod!=item[2]:
   m.mesh=bank.model(item[1]+"_"+str(lod))
   item[2]=lod
  m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if r<413. else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# Distances are in metres. Radius exceeds the wheelbase of a 12 m bus.
func service_pose(i:int,seconds:float)->Transform3D:
 const WEST=55.
 const EAST=578.
 const LINE=EAST-WEST
 const R=9.862
 const HALF=LINE+PI*R
 var z0=(-1.171 if i%2==0 else 72.465)
 var arc=fposmod(seconds*4.96+float(i/2)*2.*HALF/3.+(45. if i%2==0 else 207.),2.*HALF)
 var axis=1. if arc<HALF else -1.
 var q=fposmod(arc,HALF)
 var p=Vector3((WEST+EAST)*.5,-.056,z0)
 var yaw=axis*PI*.5
 if q<LINE:
  var dist=minf(q,LINE-q)
  var w=clampf(dist/34.,.0,1.)
  var lateral=lerpf(R,2.033,smoothstep(.0,1.,w))
  var slope=(2.033-R)*6.*w*(1.-w)/34.*(1. if q<LINE*.5 else -1.)
  p.x+=axis*(q-LINE*.5)
  p.z+=axis*lateral
  yaw-=atan(slope)
 else:
  var ang=(q-LINE)/R
  p.x+=axis*(LINE*.5+sin(ang)*R)
  p.z+=axis*cos(ang)*R
  yaw+=ang
 return Transform3D(Basis(Vector3.UP,yaw),p)

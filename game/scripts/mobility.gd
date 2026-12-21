extends Node3D
# Moving traffic, pedestrian routes and the player's vehicle all use the same local coordinates.
const Hands=preload("res://scripts/pilothands.gd")
const Human=preload("res://scripts/human.gd")
const LARGE_DISTANCE=[38.,63.,88.]
const DETAIL_DISTANCE=[21.,32.,46.]
const PARKED_RANGE=[81.,112.,154.]
const PARKED_LIMIT=[7,12,17]
const BEAM_COUNT=[1,4,6]
const STYLES=[0,1,2,1,2,2,0]
const FLEET=["市区的士","银湾 GT","港蓝旅行车","赤霞轿跑","曜石行政车","沙白客货车","海松轿车","双层巴士","港岛电车"]
const RESIDENTS=["yan","ho","lin","wai","chi","cho","wan","kwan","yat","wing"]
var specs:Array
var d
var b
var config=2
var parked:Dictionary={}
var moving:Array=[]
var people:Array=[]
var changed:Array=[]
var gone:Dictionary={}
var wheel_set=[]
var headlights=[]
var passing=[]
var fill:OmniLight3D
var player_vehicle:Node3D
var body:MeshInstance3D
var cab:Node3D
var handwheel:MeshInstance3D
var seat_actor:Node3D
var outer_ring:MeshInstance3D
var first_arms
var dials=[]
var cab_lamp:OmniLight3D
var front_anchor=Vector3.ZERO
var mirror_cam:Camera3D
var rear_port:SubViewport
var mirror_tick=0
var wings=preload("res://scripts/blindspot.gd").new()
const Dashboard=preload("res://scripts/consolemap.gd")
const Wipers=preload("res://scripts/wiper.gd")
var gears=preload("res://scripts/powerunit.gd").new()
var dash:Dashboard
var wipers:Wipers
var human
var actor:CharacterBody3D
var shape:CollisionShape3D
var type_id:int=-1
var chassis_code=0
var parked_cars={}
const PIGMENTS=["214350","7f2821","a9acb4","2c313a","d2cebf","295354","ad9379","f1f0e6","374c65","342837","232838","877560"]
const TRIMS=[[], [0, 1, 3, 9], [7, 0, 5, 6], [5, 4, 8], [2, 3, 4, 1], [5, 2, 8], [6, 0, 7, 10]]
const MARQUES=["比亚迪", "Tesla", "Mercedes-Benz", "BMW", "Audi", "Volkswagen", "问界 · 鸿蒙智行", "小鹏", "Toyota", "Lexus", "Nissan"]
func variant(t,code):
 var line=TRIMS[t]
 return line[posmod((code>>4)^code,line.size())]
func brand(t,code):
 if t<1 or t>6:return FLEET[t]
 return MARQUES[variant(t,code)]+" "+["","GT","SUV","Sport","行政","MPV","轿车"][t]
func finish_coach(t:int,instance:MeshInstance3D,plate_no:int,active:bool):
 if t>=7:
  preload("res://scripts/campaigns.gd").wrap(instance,t,plate_no)
  return
 if t>0:
  var id=variant(t,plate_no)
  var profile=[Vector4(.965,.021,.009,.0),Vector4(.919,-.067,.063,.15),Vector4(1.017,.0,-.007,.0),Vector4(.968,.07,.013,.0),Vector4(.951,-.052,.041,.0),Vector4(1.03,.021,-.015,.0),Vector4(1.056,-.047,.029,.0),Vector4(.953,-.072,.048,.0),Vector4(1.04,.068,.006,.0),Vector4(.924,.067,.032,.0),Vector4(.98,.0,-.018,.0)][id]
  instance.set_instance_shader_parameter("profile_id",profile)
  if not instance.get_parent() is MeshInstance3D:
   var details=b.instance("trim_"+str(t)+"_"+str(id),instance)
   details.layers=17
   details.visibility_range_end=43.
   details.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 instance.set_instance_shader_parameter("registration",float(posmod(plate_no*43+19,256)))
 instance.set_instance_shader_parameter("motor",1. if active else .0)
 var dye=Vector4(.0,.0,.0,.0)
 if t!=0 and posmod(plate_no,5)>=2:
  var paint=Color(PIGMENTS[posmod(plate_no*107+23,PIGMENTS.size())]).srgb_to_linear()
  dye=Vector4(paint.r,paint.g,paint.b,.957)
 instance.set_instance_shader_parameter("livery",dye)
 var hub:Array=specs[t][3]
 instance.set_instance_shader_parameter("wheel_gauge",Vector4(hub[0][2],hub[-1][2],hub[0][1],float(posmod(plate_no*6619+107,991))/991.))
var vehicle_data={}
var speed=0.
var yaw=0.
var steering=0.
var angular=0.
var odometer=0.
var motor_timer=0.
var recycle_timer=.0
var rail_timer=.0
var released=null
var people_timer=0.
var parked_eye=Vector3(99999.,0.,0.)
var stream_eye=Vector3(99999.,0.,0.)
var moving_id=-1
var driving=false
var brake=false
var reverse=false
var controlled=false
var last_safe=Vector3.ZERO
var fake_shadow:ShaderMaterial
var mark_car:PlaneMesh
var player_mark:MeshInstance3D
var contact_sizes=[]
var lane_street=""
var lane_t=0.
var tyre_delay=.0
var audio_fx
var impact=0.
var cooldown=0.
var skid=0.
const RoadMotion=preload("res://scripts/suspension.gd")
var dampers:RoadMotion
var wear=preload("res://scripts/panelwear.gd").new()
var impacts=preload("res://scripts/impacts.gd").new()
var guide
var upper_view=false
var deck=preload("res://scripts/topdeck.gd").new()
var waiting=preload("res://scripts/stoplife.gd").new()
var street_cast=[]
var motors=preload("res://scripts/motorways.gd").new()
var walks=preload("res://scripts/walknet.gd").new()
var empty_bays={}
var moved_bays={}
var last_tick_pos=Vector3.INF
var next_bulb=0.
var parked_budget=[]
var parked_next=0
var parked_quota=0
var standby={}
var ready_riders:Node3D
var initialized_drivers=0
var repeat_drivers=0
var traffic_cool=.0

func build(district,lib,player:CharacterBody3D,collider:CollisionShape3D,avatar,n:int):
 d=district
 b=lib
 actor=player
 shape=collider
 human=avatar
 config=n
 specs=JSON.parse_string(FileAccess.get_file_as_string("res://world/vehicles.hkd"))
 walks.setup(d)
 motors.build(self)
 var bays=b.json_file("res://world/bays.hkd")
 for id in bays.empty:empty_bays[int(id)]=true
 for id in bays.moved:moved_bays[int(id)]=bays.moved[id]
 impacts.setup(self)
 for i in 9:b.model("auto"+str(i))
 for i in 9:b.model("body"+str(i))
 b.model("rim")
 b.model("column")
 b.model("drive_rim")
 b.model("trolleywheel")
 b.model("trolleywheeld")
 for j in 7:b.model("compact"+str(j))
 for j in [7,8]:b.model("express"+str(j))
 for j in 3:
  b.model("rim"+str(j))
  b.model("rimlite"+str(j))
 for f in ["wing","chi","ho","wai","yan"]:b.model("frames_"+f)
 for f in RESIDENTS:
  Human.cast_library[f]=load("res://people/"+f+".glb")
 mark_car=PlaneMesh.new()
 mark_car.size=Vector2(1.,1.)
 fake_shadow=ShaderMaterial.new()
 fake_shadow.shader=load("res://shaders/contact.gdshader")
 mark_car.material=fake_shadow
 for car in specs:contact_sizes.append(Vector3(car[1]*1.422,1.,car[0]*1.16))
 for i in range(6):
  var lamp=SpotLight3D.new()
  lamp.visible=false
  lamp.light_color=Color("cfeaff") if i%2==1 else Color("ffe1bd")
  lamp.spot_angle=32.
  lamp.spot_attenuation=1.03
  lamp.spot_angle_attenuation=.78
  lamp.spot_range=19.8
  lamp.light_specular=.044
  lamp.shadow_enabled=false
  add_child(lamp)
  lamp.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
  passing.append(lamp)
 # Warm a small, hidden cast so an approaching vehicle does not need
 # to create a rig mid-frame. Reset both arm chains for each dashboard.
 ready_riders=Node3D.new()
 ready_riders.visible=false
 ready_riders.name="Standby"
 add_child(ready_riders)
 for j in RESIDENTS.size():
  var rider=driver(0,ready_riders,j)
  standby[rider.skin_id]=[rider]
 fill=OmniLight3D.new()
 fill.omni_range=4.4
 fill.omni_attenuation=.75
 fill.light_color=Color("cfe3ff")
 fill.light_specular=.024
 fill.visible=false
 add_child(fill)
 waiting.warm(self)
 deck.warm(self)
 walker_shape()

func street_lights(pos:Vector3):
 fill.visible=b.day_mix>.52 and not driving
 if fill.visible:
  fill.position=pos+Vector3(.9,3.02,-.5)
  fill.light_energy=.757*b.day_mix
 var candidates=[]
 var limit=mini(passing.size(),BEAM_COUNT[config])
 if b.day_mix>.18 and limit>0:
  for v in moving:
   var ds=pos.distance_squared_to(v.node.position)
   if ds>=72.*72. or (candidates.size()==limit and ds>=candidates[-1][0]):continue
   var rank=candidates.size()
   while rank>0 and ds<candidates[rank-1][0]:rank-=1
   candidates.insert(rank,[ds,v])
   if candidates.size()>limit:candidates.pop_back()
 for i in passing.size():
  var lamp=passing[i]
  lamp.visible=i<candidates.size() and i<BEAM_COUNT[config]
  if not lamp.visible:continue
  var obj=candidates[i][1]
  var n=obj.node
  lamp.position=n.to_global(Vector3(.0,.796,-specs[obj.t][0]*.5-.191))
  lamp.rotation=n.rotation+Vector3(-.167,0.,0.)
  lamp.light_energy=(2.+b.day_mix*5.9)*(1.+.16*b.rainfall*b.day_mix)*(1.-smoothstep(45.,72.,sqrt(candidates[i][0])))

func walker_shape():
 var c=CapsuleShape3D.new()
 c.radius=.304
 c.height=1.73
 shape.shape=c
 shape.position=Vector3(0,.908,0)
 actor.rotation=Vector3.ZERO
 actor.collision_mask=21
 actor.collision_layer=2

func mounted_shape(t:int):
 var c=BoxShape3D.new()
 c.size=impacts.test_hulls[t].size
 shape.shape=c
 shape.position=Vector3(0.,specs[t][2]*.51,0.)
 actor.collision_layer=2
 actor.collision_mask=21

func contact(parent:Node3D,t:int)->MeshInstance3D:
 var mi=MeshInstance3D.new()
 mi.mesh=mark_car
 mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 mi.position.y=.023
 mi.scale=contact_sizes[t]
 var dims:Vector3=contact_sizes[t]
 var wheels:Array=specs[t][3]
 mi.set_instance_shader_parameter("tyres",Vector4(wheels[1][0],wheels[0][2],wheels[-1][2],wheels[0][1]))
 mi.set_instance_shader_parameter("extent",Vector4(dims.x,dims.z,wheels[2][2],1. if wheels.size()>4 else .0))
 parent.add_child(mi)
 return mi

func road_angle(p:Vector3,ang:float,l:float=4.) -> Vector3:
 var sine=sin(ang)
 var cosine=cos(ang)
 var zdir=Vector3(sine,0,cosine)*(l*.4)
 var side=Vector3(cosine,0,-sine)
 var h1=d.ground(p.x+zdir.x,p.z+zdir.z)
 var h2=d.ground(p.x-zdir.x,p.z-zdir.z)
 var h3=d.ground(p.x+side.x,p.z+side.z)
 var h4=d.ground(p.x-side.x,p.z-side.z)
 if h1==h2 and h3==h4:return Vector3(.0,ang,.0)
 return Vector3(clampf(-atan((h1-h2)/(.8*l)),-.42,.42),ang,clampf(atan((h3-h4)*.5),-.24,.24))

func driver(t:int,graphics:Node3D,variant:int,owner=false):
 var rider=Human.new()
 graphics.add_child(rider)
 if not owner:initialized_drivers+=1
 rider.build("evan" if owner else RESIDENTS[posmod(variant,RESIDENTS.size())],true)
 if not owner and posmod(variant,4)>1:rider.accessorise(b)
 rider.sitting=true
 rider.animate(.016,0.,false,false,.0)
 rider.wheel_pose=Hands.new().measure(rider,rider.rig,rider.suit,owner)
 seat_driver(rider,t)
 for j in [-1.,1.]:
  var k="L" if j>0. else "R"
  rider.rot("Thigh"+k,-1.61,.061*j,.024*j)
  rider.rot("Shin"+k,.91)
  rider.rig.set_bone_pose_scale(rider.bones["Shin"+k],Vector3.ONE*.77)
  rider.rot("Foot"+k,.31)
 return rider

func seat_driver(rider:Human,t:int):
 var h=specs[t][2]
 var f=clampf((h-.022)/maxf(.72,rider.base.y+.456),.918,.997)
 rider.scale=Vector3.ONE*f
 rider.position=Vector3(specs[t][1]*.211,h-.923-rider.base.y*f,-.043-(.403 if t==5 else .0))
 if t>=7:
  rider.scale=Vector3.ONE*.943
  rider.position=Vector3(.468,1.113-rider.base.y*.943,-specs[t][0]*.5+.944)
 rider.rotation.y=PI
 rider.wheel_pose.seat(t,specs[t])

func hire(o:Dictionary):
 var key=RESIDENTS[posmod(o.id,RESIDENTS.size())]
 var waiting:Array=standby[key]
 if waiting.is_empty():
  o.driver=driver(o.t,o.graphics,o.id)
 else:
  repeat_drivers+=1
  var actor_in_seat:Human=waiting.pop_back()
  actor_in_seat.reparent(o.graphics,false)
  seat_driver(actor_in_seat,o.t)
  if posmod(o.id,4)>1:actor_in_seat.accessorise(b)
  if actor_in_seat.specs_node:actor_in_seat.specs_node.visible=posmod(o.id,4)>1
  actor_in_seat.reset_physics_interpolation()
  o.driver=actor_in_seat

func stand_down(o:Dictionary):
 if not o.driver:return
 var active:Human=o.driver
 var free_list:Array=standby[active.skin_id]
 if free_list.size()<2:
  active.reparent(ready_riders,false)
  free_list.append(active)
 else:
  active.visible=false
  active.queue_free()
 o.driver=null

func rim_key(t:int,lite=false):
 if t==8:return "trolleywheeld" if lite else "trolleywheel"
 return ("rimlite" if lite else "rim")+str(STYLES[t]) if t<7 else "rim"

func car_detail(o:Dictionary,p:Vector3,initial:bool=false):
 if o.get("held",false):return
 var d2=p.distance_squared_to(o.node.position)
 var large:bool=o.t>=7
 var begin:float=LARGE_DISTANCE[config] if large else DETAIL_DISTANCE[config]
 if o.get("full",false):begin+=3.
 var high=d2<begin*begin
 if !initial and o.full==high:return
 o.full=high
 if high and (not large or o.travelling):
  if o.column==null:
   o.column=b.instance("column",o.graphics)
   o.column.layers=17
   o.column.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   o.column.transform=Hands.column_frame(o.t,specs[o.t])
  else:o.column.visible=true
 elif o.column!=null:o.column.visible=false
 if not large or o.travelling:
  o.graphics.mesh=b.model(("body" if high else ("express" if large else "compact"))+str(o.t))
 if not large:wear.apply(o.graphics,o.id)
 for tire in o.wheels:tire[0].mesh=b.model(rim_key(o.t,!high))
 if o.travelling:
  if high and not o.driver:hire(o)
  elif not high and o.driver:stand_down(o)

func make_car(t:int,id:int,here:Vector3,ang:float,travelling:bool) ->Dictionary:
 var m=CharacterBody3D.new()
 m.motion_mode=CharacterBody3D.MOTION_MODE_FLOATING
 m.safe_margin=.006
 m.collision_mask=23
 m.collision_layer=4
 add_child(m)
 m.position=here
 m.rotation.y=ang
 var graphics=b.instance(("body" if travelling or t<7 else "auto")+str(t),m)
 graphics.layers=17
 var code=int(parked_cars.get(id,absi(id*19+t*37+11)))
 if id<=-905200 and id>=-905219:code=absi(id)
 finish_coach(t,graphics,code,travelling)
 if code>=905200 and code<=905219:service_kit(graphics,t)
 var grades=road_angle(here,ang,specs[t][0])
 graphics.rotation=Vector3(grades.x,.0,grades.z)
 var tires=[]
 if travelling or t<7:
  for wheel in specs[t][3]:
   var side=signf(wheel[0])
   var pivot=b.instance(rim_key(t),graphics,Vector3(wheel[0],wheel[1],wheel[2]),PI if side<0 else .0,Vector3.ONE*float(wheel[1])/.327)
   pivot.layers=17
   tires.append([pivot,side/wheel[1],.0])
 graphics.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
 var mark=contact(m,t)
 mark.rotation=graphics.rotation
 var c=CollisionShape3D.new()
 c.shape=impacts.test_hulls[t]
 c.position=Vector3(0.,specs[t][2]*.518,0.)
 m.add_child(c)
 var obj={"node":m,"t":t,"id":id,"travelling":travelling,"speed":0.,"wait":0.,"ang":ang,"frozen":false}
 obj.code=code
 obj.graphics=graphics
 obj.mark=mark
 obj.wheels=tires
 obj.bogie=null
 obj.driver=null
 obj.column=null
 car_detail(obj,actor.position,true)
 impacts.register_car(obj)
 if not travelling and t<7 and m.position.distance_squared_to(actor.position)<28.*28.:
  var stationary=RoadMotion.new().setup(specs[t],false)
  stationary.traffic(self,obj,1./60.,Vector3.ZERO)
 m.reset_physics_interpolation()
 if travelling:moving.append(obj)
 else:parked[id]=obj
 return obj

func remove_car(car,claiming=false):
 if car.t>=7:deck.release(self,car.graphics)
 stand_down(car)
 impacts.remove_car(car,claiming)
 var m=car.node
 m.collision_layer=0
 m.visible=false
 m.queue_free()
 if car.travelling:
  moving.erase(car)
 else:parked.erase(car.id)

var test_spheres={}
var pedestrian_query:PhysicsShapeQueryParameters3D

# Use the full walking envelope, including the head and shins. A waist
# sphere misses low awnings and kerb barriers that intersect the model.
func walker_clear(p:Vector3,step:Vector3=Vector3.ZERO)->bool:
 if not d.is_land(p.x,p.z):return false
 if pedestrian_query==null:
  pedestrian_query=PhysicsShapeQueryParameters3D.new()
  pedestrian_query.shape=impacts.capsule
  pedestrian_query.margin=.024
  pedestrian_query.collision_mask=23
 var space=get_world_3d().direct_space_state
 pedestrian_query.transform=Transform3D(Basis.IDENTITY,p+Vector3.UP*.856)
 pedestrian_query.motion=Vector3.ZERO
 if not space.intersect_shape(pedestrian_query,1).is_empty():return false
 if step==Vector3.ZERO:return true
 pedestrian_query.motion=step
 return space.cast_motion(pedestrian_query)[0]>=.999

func parking_target()->int:
 # At speed, keep the existing kerbside cars until they leave view.
 # Spend less work filling distant bays the driver has already passed.
 if driving and absf(speed)>4.:return [5,8,11][config]
 return PARKED_LIMIT[config]

func can_fit(p:Vector3,r:float,except=null):
 if not d.is_land(p.x,p.z):return false
 var near=PhysicsShapeQueryParameters3D.new()
 if not test_spheres.has(r):
  var sp=SphereShape3D.new()
  sp.radius=r
  test_spheres[r]=sp
 near.shape=test_spheres[r]
 near.transform=Transform3D(Basis.IDENTITY,p+Vector3.UP*maxf(.84,r+.03))
 near.collision_mask=21
 if except!=null:near.exclude=[except.get_rid()]
 return get_world_3d().direct_space_state.intersect_shape(near,1).is_empty()

func fill_parked(pos:Vector3,force=false):
 if not pos.is_finite():return
 if not force and pos.distance_squared_to(parked_eye)<(529. if driving else 155.):return
 parked_eye=pos
 parked_budget.clear()
 parked_next=0
 parked_quota=0
 var max_dist=maxf(PARKED_RANGE[config],traffic_outer_max()-8.) if driving else PARKED_RANGE[config]
 var cull_dist=maxf(max_dist+29.,275. if driving else .0)
 var fwd=primary_forward()
 for id in parked.keys():
  var obj=parked[id]
  if not is_instance_valid(obj.node):
   parked.erase(id)
   continue
  var rel=obj.node.position-pos
  var d=rel.length()
  if d>cull_dist or (driving and parked.size()>=maxi(4,PARKED_LIMIT[config]-4) and rel.dot(fwd)<-95. and not protected_view(obj.node.position)):
   remove_car(obj)
 if parked.size()>=parking_target():return
 var picks=[]
 var initial_foot=force and not driving
 for k in d.neighbors(pos,2 if driving else 1):
  for c in d.zones.get(k,{}).get("car",[]):
   var id=int(c[4])
   if parked.has(id) or gone.has(id) or empty_bays.has(id):continue
   if moved_bays.has(id):
    c[0]=moved_bays[id][0]
    c[1]=moved_bays[id][1]
   var dist=(pos.x-c[0])**2+(pos.z-c[1])**2
   if dist>=max_dist*max_dist or dist<=3.89:continue
   if not initial_foot and not spawn_clear(Vector3(c[0],pos.y,c[1]),Vector3.ZERO,false,true):continue
   picks.append([dist,c])
 for row in changed:
  var id=int(row[4])
  if parked.has(id):continue
  var dist=(pos.x-row[0])**2+(pos.z-row[1])**2
  if dist>=max_dist*max_dist:continue
  if not initial_foot and not spawn_clear(Vector3(row[0],pos.y,row[1]),Vector3.ZERO,false,true):continue
  picks.append([dist,row])
 picks.sort_custom(func(a,b):return a[0]<b[0])
 parked_budget=picks
 parked_quota=100 if force else 3
 spawn_parked(pos,force)

func spawn_parked(pos:Vector3,force:bool=false):
 var work=0
 var live_pos=actor.position if is_instance_valid(actor) else pos
 var initial_foot=force and not driving
 var work_limit=2 if driving and not force else 5
 while parked_next<parked_budget.size() and parked_quota>0 and parked.size()<parking_target():
  if work>=work_limit and not force:return
  var choice=parked_budget[parked_next]
  parked_next+=1
  work+=1
  var v=choice[1]
  var id=int(v[4])
  if parked.has(id):continue
  var here=d.grounded(v[0],v[1])
  # Keep player-moved cars, but do not saturate one row of neighbouring bays.
  if id>=0 and not gone.has(id) and not moved_bays.has(id):
   if d.crossings.blocks_crossing(here,v[2],specs[int(v[3])]):continue
   var occupied=0
   for other in parked.values():
    if other.node.position.distance_squared_to(here)<14.*14.:occupied+=1
   if occupied>=2:continue
  if not initial_foot and not spawn_clear(here,Vector3.ZERO,false,true):continue
  if not driving and live_pos.distance_squared_to(here)<32.:
   var local=Basis(Vector3.UP,-v[2])*(live_pos-here)
   var spec=specs[int(v[3])]
   if absf(local.x)<spec[1]*.5+.49 and absf(local.z)<spec[0]*.5+.49:continue
  if d.crossings.tramway.reserved(guide,here,v[2],specs[int(v[3])]):continue
  if not impacts.can_park(here,int(v[3]),v[2]):continue
  make_car(int(v[3]),id,here,v[2],false)
  parked_quota-=1
  if not force:return
 parked_budget.clear()
 parked_next=0
 parked_quota=0

func choose_route(pos:Vector3,group:String):
 var k=d.cell(pos.x,pos.z)
 for attempt in 9:
  var n=k+(Vector2i(randi_range(-1,1),randi_range(-1,1)) if attempt<6 and randf()>.46 else Vector2i.ZERO)
  var rows=d.zones.get(d.key(n),{}).get(group,[])
  if rows.size()>0:return rows.pick_random()
 return null

func points_on(points:Array):
 var coords=PackedVector3Array()
 for i in range(0,points.size(),2):coords.append(d.grounded(points[i],points[i+1]))
 return coords

# The storefront collision ends at the doorstep. Hand the shopper off there.
func shop_trip(pos:Vector3,initial:bool)->bool:
 var center=Vector2(pos.x,pos.z)
 var q=Vector2i((center/d.DOOR_CELL).floor())
 var gates=d.main_gates.get(q+Vector2i(randi_range(-1,1),randi_range(-1,1)),[])
 if gates.is_empty():return false
 for attempt in mini(5,gates.size()):
  var gate=gates.pick_random()
  var normal:Vector2=gate[2]
  var door:Vector2=gate[1]+normal*.92
  if door.distance_squared_to(center)>4900. or d.public_front.has(gate[0]):continue
  var id=walks.nearest(door+normal*3.,5.)
  if id<0:continue
  var pavement=walks.point[id]
  if (pavement-door).dot(normal)<1.21:continue
  var a=d.grounded(door.x,door.y)
  var b0=d.grounded(pavement.x,pavement.y)
  if absf(a.y-b0.y)>.57 or not walker_clear(a,b0-a):continue
  var into=randf()<.5
  var path=[pavement.x,pavement.y,door.x,door.y] if into else [door.x,door.y,pavement.x,pavement.y]
  var w=add_person(pos,initial,path,-4)
  if w==null:continue
  if into:w.into_shop=true
  else:w.destination=id
  return true
 return false

func shoppers(pos:Vector3,initial:bool):
 var limit=[3,6,9][config] if initial else 1
 if people.size()<[7,16,25][config] and shop_trip(pos,initial):limit-=1
 for i in (32 if initial else 3):
  if limit<=0 or people.size()>=[7,16,25][config]:break
  if add_person(pos,initial,null,-2)!=null:limit-=1

func add_person(pos:Vector3,initial=false,arr=null,nearby=-1):
 var destination=-1
 var st=0
 var path:PackedVector3Array
 var here:Vector3
 if arr==null:
  var id=walks.pick(pos,initial,nearby==-2)
  if id<0:return
  var p=walks.point[id]
  for person in people:
   if Vector2(person.body.position.x,person.body.position.z).distance_squared_to(p)<8.1:return
  var plan=walks.route(id)
  if plan.is_empty():return
  path=plan[0]
  destination=plan[1]
  here=path[0].lerp(path[1],randf_range(.04,.54))
 else:
  if arr.size()<4:return
  path=points_on(arr)
  st=maxi(0,nearby)
  here=path[st] if nearby==-4 else path[st].lerp(path[st+1],randf_range(.07,.61))

 var dist=here.distance_to(pos)
 var min_ped=2.8 if nearby==-3 else 5. if initial else 19.
 if driving and not initial and nearby!=-3 and absf(speed)>6.:
  var to_ped=Vector3(here.x-pos.x,.0,here.z-pos.z)
  if to_ped.length_squared()>.01 and to_ped.normalized().dot(primary_forward())>.42:
   min_ped=maxf(min_ped,minf(54.,24.+absf(speed)*1.1))
 if dist<min_ped or dist>85. or not walker_clear(here):return
 for who in people:
  if who.m.position.distance_squared_to(here)<(1.986 if nearby==-3 else 6.25):return
 var n
 if street_cast.is_empty():
  n=Human.new()
  add_child(n)
  n.build(RESIDENTS.pick_random(),false)
 else:
  n=street_cast.pop_back()
  n.visible=true
  n.stumble=.0
  n.cycle=.0
 n.weather(b,b.rainfall)
 n.position=here
 var step=1
 var target=st+1
 var diff=path[target]-here
 n.rotation.y=atan2(diff.x,diff.z)
 var who={"m":n,"path":path,"i":target,"s":step,"speed":randf_range(.89,1.65),"hold":0.,"timer":0.,"seed":randf()*TAU}
 who.destination=destination
 who.arrived=false
 who.crowd=Vector3.ZERO
 who.room=1.
 who.pace=who.speed
 n.reset_stride()
 impacts.add_person(who)
 walks.spawned+=1
 who.gait=who.speed
 n.cycle=.971
 n.quick=.0
 n.animate(.017,who.speed,false,false,.0)
 n.reset_physics_interpolation()
 people.append(who)
 return who

func release_person(who):
 if who.m.onboard:who.m.stop_reading()
 impacts.remove_person(who)
 people.erase(who)
 if street_cast.size()<29:
  who.m.visible=false
  street_cast.append(who.m)
 else:who.m.queue_free()

func shoulder_room(who):
 # The pavement controller already steers around oncoming walkers. A
 # crossing trajectory also needs time for the other person's stride.
 # Recheck only when walknet has reset this walker's pace and steering.
 if who.arrived or who.hold>.0 or who.cool>.0 or who.has("cross_at"):return
 var p:Vector3=who.body.position
 var dir:Vector3=(who.path[who.i]-p).slide(Vector3.UP).normalized()
 for other in people:
  if other.lane==who.lane:continue
  var shift:Vector3=other.body.position-p
  if shift.length_squared()>4.84 or dir.dot(shift)<.0:continue
  var vel:Vector3=other.m.basis.z*other.pace-dir*who.pace
  var eta=clampf(-shift.dot(vel)/maxf(.01,vel.length_squared()),.0,.67)
  var clearance=(shift+vel*eta).length_squared()
  if clearance>.82*.82:continue
  var same=dir.dot(other.m.basis.z)
  if same<-.52:
   # Pass on the left without forcing a pair to stop nose to nose.
   var side=Vector3(dir.z,.0,-dir.x)
   if absf(shift.dot(side))<.24:
    who.crowd=(who.crowd+side*.46).limit_length(.92)
   continue
  if same>.52 or other.hold>.0 or other.has("cross_at") or who.lane>other.lane:
   who.room=minf(who.room,lerpf(.23,.91,smoothstep(.68,1.62,shift.length())))

func add_traffic(pos:Vector3,initial=false,tram=false):
 if tram:
  d.crossings.tramway.launch(self,pos,initial)
  return
 motors.spawn(pos,initial)

func population(pos:Vector3,first=false):
 if first:waiting.scan(self,pos,true)
 fill_parked(pos,first)
 if first:
  station_crowd(pos)
  d.crossings.people(self,pos,true)
  shoppers(pos,true)
  for i in range(105):
   if people.size()<[7,16,25][config]:add_person(pos,true)
   if moving.size()<[10,18,27][config]:add_traffic(pos,true,i%8==0)
  stream_eye=pos
  deck.scan(self,pos)

func forward_dirs()->Array:
 var out=[]
 if driving:
  var h=impacts.heading(yaw)
  out.append(-h if speed<-.75 else h)
  if speed<-.75:out.append(h)
  var v=impacts.velocity(null)
  v.y=.0
  if v.length_squared()>.25:out.append(v.normalized())
 else:
  var mv=impacts.oncoming
  mv.y=.0
  if mv.length_squared()>.25:out.append(mv.normalized())
  if is_instance_valid(human):
   var av=Vector3(sin(human.rotation.y),.0,cos(human.rotation.y))
   if av.length_squared()>.01:out.append(av.normalized())
 var vp=get_viewport() if is_inside_tree() else null
 var viewer=vp.get_camera_3d() if vp else null
 if is_instance_valid(viewer):
  var cf=Vector3(-viewer.global_basis.z.x,.0,-viewer.global_basis.z.z)
  if cf.length_squared()>.001:out.append(cf.normalized())
 elif impacts.observing:
  var sf=Vector3(impacts.sight.x,.0,impacts.sight.z)
  if sf.length_squared()>.001:out.append(sf.normalized())
 if out.is_empty():out.append(Vector3.FORWARD)
 return out

func primary_forward()->Vector3:
 if driving:
  var h=impacts.heading(yaw)
  return -h if speed<-1. else h
 var dirs=forward_dirs()
 return dirs[0]

func traffic_forward_min()->float:
 var spd=absf(speed) if driving else Vector2(impacts.oncoming.x,impacts.oncoming.z).length()
 if driving or spd>2.:return 148.+spd*2.8
 return 68.

func traffic_outer_max()->float:
 var spd=absf(speed) if driving else Vector2(impacts.oncoming.x,impacts.oncoming.z).length()
 if driving or spd>2.:return maxf(245.,148.+spd*2.8+65.)
 return 176.

func spawn_clear(candidate_pos:Vector3,candidate_vel:Vector3=Vector3.ZERO,initial:bool=false,is_parked:bool=false)->bool:
 if not candidate_pos.is_finite():return false
 var p0=actor.position if is_instance_valid(actor) else candidate_pos
 var to=Vector3(candidate_pos.x-p0.x,.0,candidate_pos.z-p0.z)
 var d2=to.length_squared()
 if not is_finite(d2):return false
 if initial and not driving:
  return d2>(3.89 if is_parked else 12.*12.)
 if d2<1.:return false
 var dist=sqrt(d2)
 var dir_to=to/dist
 var max_dot=-1.
 for f in forward_dirs():max_dot=maxf(max_dot,dir_to.dot(f))
 var spd=absf(speed) if driving else Vector2(impacts.oncoming.x,impacts.oncoming.z).length()
 var fast_mode=driving or spd>2.
 if fast_mode:
  var req_fwd=148.+spd*2.8
  var cv_flat=Vector3(candidate_vel.x,.0,candidate_vel.z)
  if not is_parked and cv_flat.length_squared()>.01:
   var c_len=cv_flat.length()
   if (cv_flat/c_len).dot(primary_forward())<-.25:
    req_fwd=maxf(req_fwd,(spd+maxf(c_len,11.5))*4.5)
  # Forward 138-degree safety & sight cone (cos 69 deg = 0.3584, wider than 130 deg).
  if max_dot>.0 and dist<145.:return false
  if max_dot>.358 and dist<req_fwd:return false
  if dist<78.+spd*.5:return false
 else:
  if max_dot>.358 and dist<68.:return false
  if dist<(36. if is_parked else 44.):return false
 var p_vel=impacts.velocity(null) if driving else impacts.oncoming
 p_vel.y=.0
 var c_vel=Vector3(candidate_vel.x,.0,candidate_vel.z)
 var vel_samples=[p_vel]
 if driving:vel_samples.append(primary_forward()*maxf(spd,9.5))
 var rp=Vector2(to.x,to.z)
 var safe_r=(34.+spd*.65) if fast_mode else 16.
 var safe_r2=safe_r*safe_r
 for pv in vel_samples:
  var rv=Vector2(c_vel.x-pv.x,c_vel.z-pv.z)
  var rv2=rv.length_squared()
  var t_star=clampf(-rp.dot(rv)/rv2,.0,4.5) if rv2>.01 else .0
  if (rp+rv*t_star).length_squared()<safe_r2:return false
 return true

func protected_view(here:Vector3)->bool:
 var rel=here-actor.position
 rel.y=.0
 if rel.length_squared()<44.*44.:return true
 var limit=maxf(275.,traffic_outer_max()+26.) if driving else 144.
 if rel.length_squared()>limit*limit:return false
 for f in forward_dirs():
  if f.dot(rel)>.0:return true
 return false

func recycle_traffic(here:Vector3):
 # Unlike map streaming, traffic keeps leaving the area while the player
 # stands still. Recycle outgoing cars, keeping inbound traffic and trams.
 var rear_limit=132. if driving else 112.
 var outer=maxf(275.,traffic_outer_max()+26.)
 var visible_range=maxf(167.,traffic_outer_max()+8.) if traffic_outer_max()>196. else 167.
 var dirs=forward_dirs()
 for car in moving.duplicate():
  if not car.has("range_m") or car.get("held",false) or not is_instance_valid(car.node):continue
  if impacts.awake.has(car.position_id):continue
  var rel:Vector3=car.node.position-here
  rel.y=.0
  var distance=rel.length_squared()
  if distance<rear_limit*rear_limit:continue
  if distance>outer*outer:
   remove_car(car)
   continue
  if rel.dot(-car.node.basis.z)<.0 and car.speed>1.:continue
  var behind=true
  for axis in dirs:
   if axis.dot(rel)>0.:
    behind=false
    break
  if behind or (not driving and distance>visible_range*visible_range):remove_car(car)

func clear_beyond(here:Vector3):
 var cull_car=maxf(275.,traffic_outer_max()+26.) if driving else 275.
 for car in moving.duplicate():
  if car.get("held",false):continue
  if not is_instance_valid(car.node):
   moving.erase(car)
   continue
  var rel=car.node.position-here
  if Vector2(rel.x,rel.z).length_squared()>cull_car*cull_car:remove_car(car)
 for who in people.duplicate():
  if not is_instance_valid(who.m) or who.m.position.distance_to(here)>105.:
   release_person(who)

var lod_eye=Vector3.INF
func tick(delta:float,pos:Vector3):
 if delta<=.00001 or not is_finite(delta) or not pos.is_finite():return
 d.crossings.advance(delta)
 waiting.advance(self,pos,delta)
 if pos.distance_squared_to(lod_eye)>6.25:
  lod_eye=pos
  for car in parked.values():
   if is_instance_valid(car.node):car_detail(car,pos)
 impact=move_toward(impact,0.,delta*4.3)
 cooldown=maxf(0.,cooldown-delta)
 people_timer-=delta
 motor_timer-=delta
 recycle_timer-=delta
 if recycle_timer<=.0:
  recycle_timer=.53
  recycle_traffic(pos)
 if pos.distance_squared_to(stream_eye)>95.:
  clear_beyond(pos)
  stream_eye=pos
  fill_parked(pos)
 elif parked_quota>0:
  spawn_parked(pos)
 if people_timer<0.:
  people_timer=.096
  if people.size()<[7,16,25][config]:
   var action=randf()
   if action<.235:d.crossings.people(self,pos,false)
   elif action<.54:shoppers(pos,false)
   else:add_person(pos)
 rail_timer-=delta
 if rail_timer<=0.:
  rail_timer=1.75
  if pos.y> -4. and pos.z>310. and pos.z<3000. and pos.x> -4650. and pos.x<6300.:
   add_traffic(pos,false,true)
 if motor_timer<0.:
  motor_timer=.083
  var delayed=0
  for vehicle in moving:
   if vehicle.wait>4. and vehicle.get("reason","")!="signal":delayed+=1
  motor_timer=.17+.08*mini(delayed,6)
  if moving.size()<[11,18,25][config]-mini(9,delayed*2):add_traffic(pos,false,randf()<.14)
 impacts.advance(delta)
 walks.prepare(self)
 for who in people:
  if not is_instance_valid(who.body):continue
  if (who.lane+impacts.pose_no)%6==0 and who.body.position.distance_squared_to(pos)<32.*32.:
   shoulder_room(who)
  impacts.people_step(who,pos,delta)
 var phy=get_world_3d().direct_space_state
 d.crossings.occupancy(people)
 motors.traffic(delta)
 for o in moving.duplicate():
  if not is_instance_valid(o.node) or o.get("held",false):continue
  car_detail(o,pos)
  impacts.traffic_step(o,pos,delta,phy)
  if is_instance_valid(o.node) and o.driver and o.bogie!=null and o.column!=null:
   var feed=clampf(o.bogie.turn*2.21,-1.,1.)
   var grip=o.driver.wheel_pose
   var stride=1 if o.node.position.distance_squared_to(pos)<324. else 3
   o.hand_dt=o.get("hand_dt",.0)+delta
   if posmod(o.id+impacts.pose_no,stride)!=0:continue
   grip.animate(minf(.09,o.hand_dt),feed,.0,.0)
   o.hand_dt=.0
   o.column.basis=grip.outer.basis*Basis(Vector3.BACK,grip.angle)
 deck.advance(self,pos,delta)
 street_lights(pos)

func near_car(p:Vector3,range_to_door:float=2.85):
 var best=null
 var best_sq=range_to_door*range_to_door
 for o in parked.values()+moving:
  var t:int=o.t
  var m=o.node
  if m.position.distance_squared_to(p)>92.:continue
  var rel=m.to_local(p)
  var dx=maxf(absf(rel.x)-specs[t][1]*.5,0.)
  var dz=maxf(absf(rel.z)-specs[t][0]*.49,0.)
  var dist=dx*dx+dz*dz
  if dist<best_sq:
   var from=p+Vector3.UP
   var to=m.position+Vector3.UP
   if not get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from,to,1)).is_empty():continue
   best=o;best_sq=dist
 return best

func claim(obj):
 if obj==null or driving:return false
 var p:Vector3=obj.node.position
 var t=int(obj.t)
 var id=int(obj.id)
 if id>=0:gone[id]=true
 for i in range(changed.size()-1,-1,-1):
  if changed[i][4]==id:changed.remove_at(i)
 yaw=obj.ang
 speed=0.
 wear.transfer(id,wear.CURRENT)
 remove_car(obj,true)
 return enter(t,p,yaw,obj.code)

func on_track():
 guide=d.crossings.tramway.capture(actor.position,yaw) if type_id==8 else null
 upper_view=false

func enter(t:int,p:Vector3,angle:float,paint_id=0):
 chassis_code=paint_id
 impacts.clear_player()
 human.pov(false)
 type_id=t
 gears.start(t)
 brake=false
 reverse=false
 yaw=angle
 driving=true
 speed=0.
 steering=0.
 angular=0.
 skid=0.
 human.visible=false
 actor.position=p
 actor.rotation.y=yaw
 on_track()
 mounted_shape(t)
 player_vehicle=Node3D.new()
 player_vehicle.name="PlayerVehicle"
 actor.add_child(player_vehicle)
 body=b.instance("body"+str(t),player_vehicle)
 body.layers=17
 finish_coach(t,body,chassis_code,true)
 if chassis_code>=905200 and chassis_code<=905219:service_kit(body,t)
 if t<7:wear.apply(body,wear.CURRENT)
 seat_actor=driver(t,body,0,true)
 outer_ring=b.instance("drive_rim",body)
 outer_ring.layers=17
 outer_ring.transform=Hands.column_frame(t,specs[t])
 player_mark=contact(player_vehicle,t)
 wheel_set=[]
 for wheel in specs[t][3]:
  var pivot=Node3D.new()
  player_vehicle.add_child(pivot)
  pivot.position=Vector3(wheel[0],wheel[1],wheel[2])
  var rim=b.instance(rim_key(t),pivot,Vector3.ZERO,PI if wheel[0]<0 else 0.,Vector3.ONE*float(wheel[1])/.327)
  rim.layers=17
  wheel_set.append([pivot,rim,signf(wheel[0])])
 headlights=[]
 for s in [-1.,1.]:
  var h=SpotLight3D.new()
  h.light_color=Color("fff1d8")
  h.light_energy=6.37
  h.light_specular=.06
  h.spot_range=27.
  h.spot_angle=36.
  h.spot_attenuation=1.128
  h.position=Vector3(specs[t][1]*.33*s,.72,-specs[t][0]*.5-.09)
  h.rotation.x=-.13
  player_vehicle.add_child(h)
  headlights.append(h)
 var tail=OmniLight3D.new()
 tail.light_color=Color("ff3023")
 tail.omni_range=3.2
 tail.light_energy=.5
 tail.position=Vector3(0.,.69,specs[t][0]*.5+.17)
 player_vehicle.add_child(tail)
 headlights.append(tail)
 dampers=RoadMotion.new().setup(specs[t],t>=7)
 dampers.player(self,.016)
 last_safe=p
 if type_id>=7:deck.scan(self,p)
 actor.reset_physics_interpolation()
 return true

func prepare_mirror():
 rear_port=SubViewport.new()
 rear_port.own_world_3d=false
 rear_port.disable_3d=false
 rear_port.canvas_cull_mask=0
 rear_port.positional_shadow_atlas_size=0
 rear_port.size=Vector2i(416,112) if config==2 else Vector2i(288,80)
 rear_port.render_target_update_mode=SubViewport.UPDATE_DISABLED
 add_child(rear_port)
 mirror_cam=Camera3D.new()
 mirror_cam.cull_mask=1|8
 mirror_cam.current=true
 mirror_cam.fov=22.59
 mirror_cam.near=.21
 mirror_cam.far=495.
 rear_port.add_child(mirror_cam)
 b.mats.rear.set_shader_parameter("image",rear_port.get_texture())
 mirror_tick=0

func prepare_cabin():
 if not rear_port:prepare_mirror()
 if not dash:dash=Dashboard.new().install(self)
 cab=Node3D.new()
 player_vehicle.add_child(cab)
 var large=type_id>6
 var size=specs[type_id]
 front_anchor=Vector3(.47 if large else .328,1.873 if large else size[2]*.801,-size[0]*.364 if large else -.074)
 cab.position=front_anchor
 var inside=b.instance("dashvan" if large else "dashcar",cab)
 inside.layers=4
 inside.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 wipers=Wipers.new().install(self,large)
 if not large:b.instance("bonnet"+str(type_id),cab).layers=4
 handwheel=b.instance("drive_rim",cab,Vector3(.0,-.383,-.468))
 handwheel.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 handwheel.layers=4
 first_arms=Hands.new().sleeves(cab,seat_actor,b)
 dials.clear()
 for s in [-1,1]:
  var arm=b.instance("needle",cab,Vector3(s*.083,-.252,-.545))
  arm.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  arm.layers=4
  dials.append(arm)
 cab_lamp=OmniLight3D.new()
 cab_lamp.light_color=Color("dfeed4") if type_id<7 else Color("d9e9f8")
 cab_lamp.light_cull_mask=4
 cab_lamp.omni_range=1.78
 cab_lamp.light_specular=.43
 cab_lamp.omni_attenuation=.94
 cab_lamp.position=Vector3(-.25,.093,-.075)
 cab.add_child(cab_lamp)
 cab.visible=false

func cockpit(yes:bool):
 if not driving:return
 if yes and not is_instance_valid(cab):prepare_cabin()
 if not is_instance_valid(cab):return
 if yes!=cab.visible:
  mirror_tick=0
  cab.visible=yes
  if yes:
   dash.tick(.0,true)
   wipers.reset(b.rainfall)
  else:
   dash.idle()
   wings.halt()
  body.visible=not yes
  for wheel in wheel_set:wheel[0].visible=not yes
 if yes:
  first_arms.animate(.0,steering,dampers.current.z-dampers.support.z,dampers.current.x-dampers.support.x)
  handwheel.basis=Basis(Vector3.RIGHT,-.328)*Basis(Vector3.BACK,first_arms.angle)
  dials[0].rotation.z=2.43-4.86*clampf(gears.speed/220.,0.,1.)
  dials[1].rotation.z=2.43-4.86*gears.tach
  b.mats.cluster.set_shader_parameter("kph",absf(speed)*3.6)
  cab_lamp.light_energy=.43-.165*b.day_mix
  if mirror_tick%[5,3,2][config]==0:
   var off=Vector3(0.,front_anchor.y*1.06,specs[type_id][0]*.53)
   mirror_cam.global_transform=Transform3D(actor.basis*Basis(Vector3.UP,PI)*Basis(Vector3.RIGHT,-.037),actor.to_global(off))
   rear_port.render_target_update_mode=SubViewport.UPDATE_ONCE
  wings.tick(self)
  mirror_tick+=1

func leave(teleport=false):
 if not driving:return true
 var p=actor.position
 var exit=null
 if not teleport:
  for radius in ([1.38,1.76,2.35,2.8,3.46,4.1] if type_id>=7 else [1.57,1.29,.84,2.,2.8]):
   for side in ([-1.,1.] if type_id>=7 else [1.,-1.]):
    for dz in ([-3.4,-2.9,-1.5,-4.4,.0,1.5,2.9,4.4] if type_id==8 else [.317,.8,-.54,-1.5] if type_id==7 else [.37,.73,-.47,1.4,-1.5]):
     var off=Vector3((specs[type_id][1]*.5+radius)*side,0.,dz)
     var q=p+Basis(Vector3.UP,yaw)*off
     var candidate=d.grounded(q.x,q.z)
     if d.in_shell(candidate):continue
     var ray=PhysicsRayQueryParameters3D.create(p+Vector3.UP,candidate+Vector3.UP,1)
     if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty():continue
     if can_fit(candidate,.44) and absf(candidate.y-p.y)<1.15:
      exit=candidate
      break
    if exit!=null:break
   if exit!=null:break
  if exit==null:return false
 var cid=moving_id
 moving_id-=1
 wear.transfer(wear.CURRENT,cid)
 parked_cars[cid]=chassis_code
 released=null
 if type_id==8 and guide:
  if not teleport:released=d.crossings.tramway.after_exit(self,cid,p,yaw,guide)
  parked_cars.erase(cid)
 else:
  changed.append([p.x,p.z,yaw,type_id,cid])
  released=make_car(type_id,cid,p,yaw,false)
 if type_id>=7:deck.release(self,body)
 player_vehicle.visible=false
 player_vehicle.queue_free()
 player_vehicle=null
 player_mark=null
 outer_ring=null
 first_arms=null
 wipers=null
 if dash:dash.idle()
 wings.halt()
 seat_actor=null
 dampers=null
 cab=null
 dials.clear()
 impacts.clear_player()
 human.visible=true
 walker_shape()
 if exit!=null:actor.position=exit
 actor.reset_physics_interpolation()
 driving=false
 guide=null
 upper_view=false
 speed=.0
 type_id=-1
 wheel_set.clear()
 headlights.clear()
 return true

func drive(delta:float,throttle:float,turn:float,handbrake:bool):
 var t=type_id
 var large=t>=7
 var wet=.0 if guide else clampf(b.rainfall,.0,1.)
 var traction=1.-wet*.23
 tyre_delay=maxf(.0,tyre_delay-delta)
 var cap=[35.,52.,37.,47.,43.,30.,38.,22.,17.][t]
 var pull=[7.2,11.5,8.4,11.,8.5,6.5,7.98,4.23,3.85][t]
 if guide:cap=10.53;pull=2.269
 var dir=signf(speed)
 brake=handbrake or (dir*throttle<-.1)
 reverse=speed<-.15
 if handbrake:
  speed=move_toward(speed,0.,delta*17.3*traction)
 elif throttle!=0.:
  var force=(15.7 if brake else (pull if throttle>0. else pull*.87))*absf(throttle)
  var target=cap if throttle>0. else -8.5
  speed=move_toward(speed,target,delta*force*clampf(1.15-absf(speed)/cap*.83,.3,1.) if not brake else delta*force*traction)
 else:speed=move_toward(speed,0.,delta*(1.27+speed*speed*.00183))
 steering=move_toward(steering,turn,delta*(4.7 if turn==0. else 3.51))
 var rot=(1.35 if not large else .89)*tanh(speed/6.2)*steering
 rot*=lerpf(1.,.56,clampf(absf(speed)*.026,0.,1.))
 if handbrake:rot*=1.49
 if not guide:
  var ceiling=(8.3 if large else 12.6)*traction*(.84 if brake else 1.)/maxf(1.,absf(speed))
  rot=clampf(rot,-ceiling,ceiling)
  if audio_fx and tyre_delay<=.0 and brake and absf(speed)>8.:
   audio_fx.cue("airbrake" if large else "wetbrake" if wet>.3 else "scrub",-2.,clampf(absf(speed)*.053,.84,1.19))
   tyre_delay=1.24
 angular=lerpf(angular,rot,1.-exp(-delta*9.*traction))
 var before=actor.position
 var prior_speed=speed
 var collision=d.crossings.tramway.driver(self,delta) if guide else impacts.player_drive(delta,turn,handbrake)
 if not guide and audio_fx and absf(prior_speed)-absf(speed)>3.2:
  audio_fx.cue("bump",minf(3.,absf(prior_speed)*.34-4.))
 dampers.player(self,delta)
 if guide:d.crossings.tramway.driver_wheels(self)
 var grip=seat_actor.wheel_pose
 gears.step(delta,speed,throttle,brake)
 if is_instance_valid(cab) and cab.visible:
  first_arms.drive_time+=delta
  first_arms.pedal_pose(delta,brake,throttle)
  wipers.tick(delta,b.rainfall,speed,audio_fx)
  dash.tick(delta)
 grip.animate(delta,steering,dampers.current.z-dampers.support.z,dampers.current.x-dampers.support.x)
 outer_ring.basis=grip.outer.basis*Basis(Vector3.BACK,grip.angle)
 for i in 2:headlights[i].light_energy=.5+8.5*b.day_mix
 if type_id<7:body.set_instance_shader_parameter("braking",1. if brake else .0)
 headlights[2].light_energy=(2.76 if brake else .29)*maxf(b.day_mix,.2)
 odometer+=before.distance_to(actor.position)
 return collision

# Curated boarding streams use the same actor, pedestrian avoidance and contact
# model as a street route. The rest of the journey joins the nearest walk graph.
func station_crowd(pos:Vector3):
 var m=d.metro
 var gate=m.near(Vector2(pos.x,pos.z))
 if gate<0:return
 var en=m.doors[gate]
 var station=m.stops[int(en.mid)]
 if station.code!="TST" or en.ref!="E":return
 var v=Vector2(en.x,en.z)
 var right=Vector2(en.axis.y,-en.axis.x)
 var paths=[
  [[-.666,.825],[-.674,2.219],[-.983,3.229],[-2.193,4.291],[-2.53,9.267],[-2.044,19.281]],
  [[-2.463,-2.913],[-2.584,.288],[-2.636,3.271],[-2.832,6.474],[-2.315,14.917]],
  [[-3.351,7.281],[-3.332,6.148],[-3.047,4.139],[-3.325,-2.448],[-2.639,-12.231],[-2.53,-19.117]],
  [[-1.472,9.452],[-1.451,7.915],[.676,4.332],[.658,2.815],[.574,.429]],
  [[-3.241,-8.376],[-3.144,-5.236],[-3.219,2.287],[-3.197,7.881],[-2.424,17.323]],
  [[-1.216,12.544],[-1.02,11.395],[-1.22,7.215],[-1.896,4.013],[-2.233,1.356],[-2.477,-6.51],[-2.239,-18.946]],
  [[-2.273,17.423],[-2.319,15.254],[-2.516,7.131],[-2.388,4.961],[.572,3.221],[.592,.436]],
 ]
 for i in [3,5,7][config]:
  var a=[]
  for t in paths[i]:
   var pt=v+right*t[0]+en.axis*t[1]
   a.append(pt.x)
   a.append(pt.y)
  var who=add_person(pos,true,a,-3)
  if who!=null:
   var q=who.body.position
   q.y+=m.outdoor_tread(q.x,q.z)
   who.body.position=q
   who.m.position=q
   who.m.reset_physics_interpolation()
   if i==3 or i==6:who.into_station=true

func service_kit(root,t):
 for j in 3:
  var bar=MeshInstance3D.new()
  bar.mesh=BoxMesh.new()
  bar.mesh.size=Vector3(1.13,.106,.28) if j==0 else Vector3(.46,.118,.23)
  bar.position=Vector3(0 if j==0 else (j*2-3)*.288,specs[t][2]+(-.01 if j==0 else .096),.0)
  bar.layers=17
  var m=StandardMaterial3D.new()
  m.albedo_color=Color("202428") if j==0 else Color("ff9d12")
  if j!=0:
   m.emission_enabled=true
   m.emission=Color("ff9506")
   m.emission_energy_multiplier=2.
  bar.material_override=m
  root.add_child(bar)
 for side in [-1.,1.]:
  var board=Label3D.new()
  board.text="AIRFIELD   /   "+("01" if t==5 else "02")
  board.font_size=64
  board.pixel_size=.00245
  board.outline_size=16
  board.modulate=Color("ffe745")
  board.position=Vector3(side*(specs[t][1]*.5+.012),.84,.0)
  board.rotation.y=side*PI*.5
  board.layers=17
  root.add_child(board)

func apron_pool(point,heading,index):
 var basis0=Basis(Vector3.UP,heading)
 for i in 2:
  var id=-(905000+index*10+i)
  if parked.has(id):continue
  for dist in [7.,10.,13.,16.,19.]:
   var at=point+basis0*Vector3((2*i-1)*3.45,0,-dist)
   var pos=d.grounded(at.x,at.z)
   var t=5 if i==0 else 2
   if not d.is_land(at.x,at.z) or d.in_shell(pos) or not impacts.can_park(pos,t,heading):continue
   if near_car(pos,2.5)!=null:continue
   make_car(t,id,pos,heading,false)
   break

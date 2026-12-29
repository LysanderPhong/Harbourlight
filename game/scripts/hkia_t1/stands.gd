extends RefCounted
const Ops=preload("res://scripts/hkia_t1/apron_ops.gd")
const Cabin=preload("res://scripts/hkia_t1/cabin.gd")
const KEYS=["a359","b77w","a333","b789","a20n","a21n","b744","a343","a388"]
# Supplementary sightseeing services. Keep published indices stable.
const SPECIAL=[
 ["07:47","CA 9747","北京首都","Beijing Capital","29","Air China","PEK","J","PEK","T1",1,"747-400 · 凤凰"],
 ["08:47","CI 9747","台北桃園","Taipei Taoyuan","66","China Airlines","TPE","F","TPE","T1",2,"747-400 · 梅花"],
 ["09:47","CI 9165","台北桃園","Taipei Taoyuan","66","China Airlines","TPE","F","TPE","T1",3,"747-400 · B-165"],
 ["10:40","LH 9340","法蘭克福","Frankfurt","29","Lufthansa","FRA","F","FRA","T1",4,"A340-300 · 经典"],
 ["11:40","LH 9341","法蘭克福","Frankfurt","29","Lufthansa","FRA","F","FRA","T1",5,"A340-300 · 星空联盟"],
 ["12:40","LX 9340","蘇黎世","Zurich","27","SWISS","ZRH","F","ZRH","T1",6,"A340-300 · 阿尔卑斯"],
 ["13:40","W5 9340","德黑蘭","Tehran","27","Mahan Air","IKA","F","IKA","T1",7,"A340-300 · 马汉"],
 ["14:38","EK 9380","迪拜","Dubai","62","Emirates","DXB","G","DXB","T1",8,"A380-800 · 阿联酋"],
 ["15:38","NH 9380","東京成田","Tokyo Narita","64","All Nippon Airways","NRT","E","NRT","T1",9,"A380-800 · 蓝海龟"],
 ["16:38","EY 9380","阿布扎比","Abu Dhabi","66","Etihad Airways","AUH","K","AUH","T1",10,"A380-800 · 金色沙丘"],
 ["17:37","EY 9789","阿布扎比","Abu Dhabi","29","Etihad Airways","AUH","K","AUH","T1",11,"787-9 · McLaren"]]
static func scheme(row):
 return int(row[10]) if row.size()>10 else 0
static func add_services(schedule):
 for f in SPECIAL:
  if f[10]==5 and not FileAccess.file_exists("res://art/livery_titles/alliance.svg.hkd"):continue
  if f[10]==7 and not FileAccess.file_exists("res://art/livery_titles/mahan.png.hkd"):continue
  schedule.append(f)
 # Append after all existing services so saved flight indices stay stable.
 var pairs=load("res://scripts/hkia_t1/kai_departures.gd").new()
 pairs.setup(load("res://scripts/hkia_t1/kai_tak.gd"))
 pairs.append_inbound(schedule)

const extensions=["13","16","19","23","24","35","36"]
func port_key(id):
 var num=int(id)
 return str(13+3*((num-13)/3)) if num>=13 and num<=21 else id
var exits={}
var caps={}
var seal_mesh
var static_fleet=[]
var parked_service={}
# Unscheduled counters share the adjacent pier's services, without adding
# fictitious departures or rewriting the published gate on the timetable.
const RELIEF={"25":"26","220":"219","221":"218","222":"217","223":"216","224":"227","225":"228","226":"229",
 "516":"515","517":"511","518":"512","519":"513","525":"524"}
var current=""
var cabin
var boarding_plane
var locks=[]
var gate=""
func init(t):
 for step in sections(t):step.call()

# Preserve stand order across frames. In particular the two passes share
# 'taken' so no slot is filled twice and adjacent clearances stay valid.
func sections(t):
 var tasks=[seal_exits.bind(t)]
 if not t.apron:return tasks
 tasks.append(register_bays.bind(t))
 var taken={}
 for start in range(0,t.apron.planes.size(),10):
  tasks.append(park_existing.bind(t,taken,t.apron.planes.slice(start,start+10)))
 var parked=[]
 var codes=t.extra_ports.keys()
 for start in range(0,codes.size(),8):
  tasks.append(park_extension.bind(t,taken,parked,codes.slice(start,start+8)))
 tasks.append(sky_stands.bind(t,parked))
 return tasks

func seal_exits(t):
 seal_mesh=BoxMesh.new()
 seal_mesh.size=Vector3(3.16,2.87,.12)
 var mat=StandardMaterial3D.new()
 mat.albedo_color=Color("45525b")
 mat.metallic=.35
 mat.roughness=.35
 seal_mesh.material=mat
 exits=t.extra_ports.duplicate()
 exits.merge(t.public_hall.thresholds)
 for code in exits:
  var tf=exits[code]
  var cap=StaticBody3D.new()
  cap.transform=tf.translated_local(Vector3.UP*1.39)
  var mesh=MeshInstance3D.new()
  mesh.mesh=seal_mesh
  mesh.layers=2
  cap.add_child(mesh)
  var shape=CollisionShape3D.new()
  shape.shape=BoxShape3D.new()
  shape.shape.size=seal_mesh.size
  cap.add_child(shape)
  t.add_child(cap)
  var lab=t.text3(code+"    等候登機   Stand by",tf*Vector3(0,1.6,-.084),.171,"fff2ce",tf.basis.get_euler().y+PI,2.65)
  lab.shaded=false
  lab.visibility_range_end=28.
  caps[code]=[cap,lab]

func register_bays(t):
 t.apron.ops.setup(t)
 for code in RELIEF:
  if int(code)<511:t.day_picks[code]=t.day_picks[RELIEF[code]]

func park_existing(t,taken,aircraft):
 for item in aircraft:
  var jet=item[0]
  if jet in t.apron.jets:continue
  if str(jet.name).begins_with("Reserve_"):continue
  var key=str(jet.name).substr(1)
  if not exits.has(key):key+="A"
  var model=KEYS.find(item[1])
  if model>=0 and exits.has(key) and not taken.has(key):
   var code=str(int(key))
   if t.day_picks.has(code):
    var row=t.schedule[t.day_picks[code]]
    model=model_id(row)
    item[1]=KEYS[model]
    preload("res://scripts/hkia_t1/aircraft_lights.gd").attach(jet,model)
    jet.mesh=t.b.model(item[1]+"_"+str(item[2]))
    jet.set_instance_shader_parameter("carrier",float(carrier(row)))
    repaint(jet,row)
    jet.set_instance_shader_parameter("pheasant",0.)
   var tr=stand(exits[key],model)
   var clear=jet.position.distance_to(tr.origin)<52.
   for other in static_fleet:
    if (other.position+other.basis.z*32.).distance_to(tr*Vector3(0,0,32.))<72.:clear=false
   if clear:
    jet.transform=tr
    sleeve(jet,exits[key],model)
    taken[key]=true
    if t.day_picks.has(code):parked_service[code]=t.day_picks[code]
   else:
    jet.visible=false
    continue
  static_fleet.append(jet)
 # A widebody occupies two adjacent 47 m stands. Reserve the intervening
 # positions rather than clipping wings on both sides of the concourse.
func park_extension(t,taken,parked,codes):
 for code in codes:
  if code in extensions:continue
  if taken.has(code):continue
  var tf=exits[code]
  var row=t.schedule[t.day_picks[code]]
  var type=model_id(row)
  var tail=carrier(row)
  var pos=stand(tf,type)
  var center=pos*Vector3(0,0,32.)
  var clear=true
  for other in static_fleet:
   if (other.position+other.basis.z*32.).distance_to(center)<(46. if int(code)>=305 and int(code)<=352 else 72.):
    clear=false
    break
  if not clear:continue
  var jet=t.apron.plane(KEYS[type],tail)
  repaint(jet,row)
  jet.transform=pos
  sleeve(jet,tf,type)
  static_fleet.append(jet)
  parked.append(code)
  parked_service[code]=t.day_picks[code]

func sky_stands(t,parked):
 # One shared widebody at the satellite. Side stands leave the Sky Bridge axis clear.
 for i in 3:
  var tf=exits["16"]
  var row=t.schedule[t.day_picks["16"]]
  var model=model_id(row)
  var pos=stand(tf,model) if i==0 else Transform3D(Basis.IDENTITY,Vector3(t.sky_x(294.)+(-67. if i==1 else 67.),0.,t.MID+309.))
  var clear=true
  for other in static_fleet:
   if (other.position+other.basis.z*32.).distance_to(pos*Vector3(0,0,32.))<72.:clear=false
  if clear:
   var jet=t.apron.plane(KEYS[[model,2,3][i]],[carrier(row),4,1][i])
   if i==0:repaint(jet,row)
   jet.transform=pos
   if i==0:
    sleeve(jet,tf,model)
    parked_service["16"]=t.day_picks["16"]
   static_fleet.append(jet)
 if t.g.test_run:print("APRON extra stands ",parked)
func stand(tf,type):
 var tr=tf.translated_local(Vector3(Cabin.AXIS,0,Cabin.DEPTH-Cabin.DOOR[type]))
 tr.origin.y=0.
 return tr
func close(t):
 if t.kai_service.is_empty():t.e.release_staged()
 if not current.is_empty():
  caps[current][0].visible=true
  caps[current][0].collision_layer=1
  caps[current][1].visible=true
 if is_instance_valid(cabin):
  cabin.body.collision_layer=0
  cabin.visible=false
  cabin.queue_free()
 cabin=null
 if is_instance_valid(boarding_plane):
  release_plane(boarding_plane)
 boarding_plane=null
 for jet in locks:jet.visible=true
 locks.clear()
 current=""
var dock_type=0
var assigned={}
var staged=[]
var pools={}
func release_plane(jet):
 jet.visible=false
 if jet.get_meta("type")==3:jet.material_override=null
 for child in jet.get_children():
  if child.has_meta("extension"):child.visible=false
 var kind=jet.get_meta("type")
 if not pools.has(kind):pools[kind]=[]
 pools[kind].append(jet)
func acquire(t,kind,line):
 var jet
 if pools.has(kind) and not pools[kind].is_empty():
  jet=pools[kind].pop_back()
  jet.visible=true
  jet.set_instance_shader_parameter("carrier",float(line))
  jet.set_instance_shader_parameter("docking",0.)
  jet.set_instance_shader_parameter("presence",1.)
 else:
  jet=t.apron.plane(KEYS[kind],line)
  jet.set_meta("type",kind)
 return jet
func minutes(row):
 return int(row[0].left(2))*60+int(row[0].right(2))
func carrier(row):
 if row.size()>15 and (row[9]=="KAI" or row[6]=="KAI"):return row[13]
 return preload("res://scripts/flights.gd").paint(row[1].left(2))
# Fictional assignment in the published in-game timetable. Edition zero clears pooled jets.
const EDITIONS={"JX 234":1,"JX 236":2,"CI 602":3,"CI 910":3,"CX 255":4,"CX 105":4,"CX 880":4,"CX 524":4,
 "UO 616":5,"UO 854":5,"UO 676":5,"UO 618":5,"HX 606":6,"HX 616":6,"HX 452":6,"5J 115":7,"5J 273":7,
 "5J 243":7,"HB 352":8,"HB 2386":8,"CI 934":9,"CI 920":9, "CI 904":10, "CI 916":10, "BR 892":11, "BR 852":11}
const THEMES=["","空山基 · 银","空山基 · 金","碳纤维","翠峰维港","星夜","紫荆","群岛","白海豚","梅园","春日花海","云端派对"]
# Heritage, Star Alliance, Alps, Flying Honu, Golden Dunes and McLaren.
static func is_painted(row):
 return (row.size()>15 and (row[14]>0 or row[13]>=91)) or EDITIONS.has(row[1]) or scheme(row) in [3,5,6,9,10,11]
func aircraft_label(row):
 var id=model_id(row)
 var type="B777-300ER" if id==1 else Cabin.TYPES[id]
 var paint=row[11].get_slice(" · ",1) if scheme(row) else THEMES[EDITIONS.get(row[1],0)]
 return type if paint.is_empty() else type+" · "+paint
func apply_special(t,jet,row,flying=false):
 var id=scheme(row)
 if not id:return
 var airport=t.apron if t.apron else t.g.city.airport
 jet.material_override=airport.west_paint
 jet.set_instance_shader_parameter("scheme_id",float(id))
 if id==11:
  if flying:
   # Leave the 787's canopy and flight deck on their native materials.
   jet.material_override=null
   jet.set_surface_override_material(0,airport.west_paint)
   jet.set_instance_shader_parameter("open_glass",1.)
  return
 if not jet.has_meta("visor"):
  var glass=t.b.instance(KEYS[model_id(row)]+"_glass",jet,Vector3.ZERO,.0,Vector3.ONE,2)
  glass.material_override=airport.west_glass
  glass.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  jet.set_meta("visor",glass)
 jet.get_meta("visor").visible=flying
 jet.set_instance_shader_parameter("open_glass",1. if flying else .0)
func repaint(jet,row):
 if row.size()>15 and (row[9]=="KAI" or row[6]=="KAI"):
  if not scheme(row):jet.set_instance_shader_parameter("edition",float(row[14]))
  return
 jet.set_instance_shader_parameter("edition",float(EDITIONS.get(row[1],0)))
func model_id(row):
 if row.size()>15 and (row[9]=="KAI" or row[6]=="KAI"):return row[12]
 var id=scheme(row)
 if id:return 6 if id<=3 else 7 if id<=7 else 8 if id<=10 else 3
 var code=row[1].left(2)
 var gate=int(row[4])
 # Midfield contact gates 201-227: UO flies the A321neo; HX/HB the A320neo.
 # These now get the real narrowbody exterior + the 2-2/3-3 single-aisle cabin.
 if row[1] in ["BR 892","BR 852"]:return 1
 if gate>=301 and gate<=304:return 5
 if gate>=305 and gate<=352:return 5 if code=="UO" else 4
 if gate>=201 and gate<=227 and code in ["UO","HX","HB"]:
  return 5 if code=="UO" else 4
 # T1 contact stands and the four published 5J bus stands.
 if code=="5J" and (gate<100 or gate in [511,515,521,523]):return 5
 return {"CX":0,"CA":1,"MU":2,"BR":3,"CI":0,"SQ":0,"JX":0,"JL":3,"NH":3,"BA":3,"QF":2,"AY":0}.get(code,int(row[4])%4)
func prepare(t,relief=""):
 if not t.apron or exits.is_empty():return
 close(t)
 for jet in staged:release_plane(jet)
 staged.clear()
 assigned.clear()
 var focus=t.flight_pick
 var start=minutes(t.schedule[focus])
 var active=[focus]
 for j in range(1,t.schedule.size()):
  var i=posmod(focus-j,t.schedule.size())
  if not scheme(t.schedule[i]) and posmod(start-minutes(t.schedule[i]),1440)<=45:active.append(i)
 t.day_picks.clear()
 for i in range(t.schedule.size()):
  var index=posmod(focus+i,t.schedule.size())
  var code=t.schedule[index][4]
  if scheme(t.schedule[index]) and index!=focus:continue
  if not t.day_picks.has(code):t.day_picks[code]=index
 for code in RELIEF:
  if not t.day_picks.has(code):t.day_picks[code]=t.day_picks[RELIEF[code]]
 t.day_picks.merge(parked_service,true)
 t.apron.ops.select(t)
 var centres=[]
 var remote=0
 for i in active:
  var row=t.schedule[i]
  if int(row[4])>=511:continue
  var key=relief if i==focus and relief!="" else port_key(row[4])
  if not exits.has(key):key+="A"
  var kind=model_id(row)
  var bridge=exits.has(key)
  var pose=Transform3D.IDENTITY
  if bridge:
   pose=stand(exits[key],kind)
   for c in centres:
    if c.distance_to(pose*Vector3(0,0,32.))<(46. if pose.origin.x>2300. else 85. if dock_type==8 else 75.):
     bridge=false
     break
  if not bridge:
   var clear=false
   while not clear:
    var side=1. if remote%2 else -1.
    var slot=remote/2
    pose=Transform3D(Basis(Vector3.UP,0. if side>0 else PI),Vector3(880.+(slot%10)*86.,0.,side*(405.-(slot/10)*80.)))
    remote+=1
    clear=true
    for c in centres:
     if c.distance_to(pose*Vector3(0,0,32.))<75.:clear=false
  var center=pose*Vector3(0,0,32.)
  centres.append(center)
  if i==focus and bridge:
   dock(t,key)
   assigned[i]=[key,boarding_plane]
   continue
  for jet in static_fleet:
   if jet.visible and (jet.position+jet.basis.z*32.).distance_to(center)<(46. if pose.origin.x>2300. else 75.):
    jet.visible=false
    locks.append(jet)
  var jet=acquire(t,kind,carrier(row))
  repaint(jet,row)
  jet.transform=pose
  if bridge:sleeve(jet,exits[key],kind)
  staged.append(jet)
  assigned[i]=[key if bridge else "R"+str(remote),jet]
 if t.boards:t.boards.assignments=assigned
 var shown={}
 for i in active:
  var code=t.schedule[i][4]
  if not shown.has(code) and int(code)<511:
   t.day_picks[code]=i
   shown[code]=true
 if relief!="":t.day_picks[relief]=focus
 for code in t.gate_labels:t.update_gate(code)
func dock(t,key):
 current=key
 var tf=exits[key]
 var row=t.traveller()
 var type=model_id(row)
 var line=carrier(row)
 if t.apron:
  var pos=stand(tf,type)
  for other in static_fleet:
   var center=other.position+other.basis.z*32.
   if center.distance_to(pos.origin+pos.basis.z*32.)<(46. if type in [4,5] and tf.origin.x>2300. else 85. if type==8 else 73.) or center.distance_to(tf.origin)<(42. if tf.origin.x>2300. else 57.):
    other.visible=false
    locks.append(other)
  boarding_plane=acquire(t,type,line)
  apply_special(t,boarding_plane,row)
  repaint(boarding_plane,row)
  boarding_plane.transform=pos
  boarding_plane.set_instance_shader_parameter("docking",1.)
  waiting_link=sleeve(boarding_plane,tf,type)
 dock_type=type
func open(t,key):
 if current==key and is_instance_valid(cabin):return
 if not exits.has(key):return
 if current!=key:
  close(t)
  dock(t,key)
  assigned[t.flight_pick]=[key,boarding_plane]
 var tf=exits[key]
 var type=dock_type
 if is_instance_valid(waiting_link):waiting_link.visible=false
 caps[key][0].visible=false
 caps[key][0].collision_layer=0
 caps[key][1].visible=false
 cabin=t.e.claim_staged(t.traveller(),key,tf)
 if not cabin:cabin=Cabin.new()
 cabin.link(t,key,tf,type)
func nearby(t):
 var p=t.local()
 if absf(p.y-t.h)>1.65 or (p.x<30. and p.x> -258.):return ""
 for key in exits:
  var tr=exits[key]
  if tr.origin.distance_squared_to(p)>25.:continue
  var v=tr.affine_inverse()*p
  if absf(v.x)>1.65 or v.z< -4. or v.z>.1:continue
  var selected=t.schedule[t.flight_pick][4]
  if port_key(selected)==key or selected==str(int(key)):return selected
  return str(int(key))
 return ""
func board(t,code):
 gate=code
 if RELIEF.has(code):prepare(t,code)
 var key=port_key(code)
 if exits.has(code+"B") and exits[code+"B"].origin.distance_to(t.local())<5.:key=code+"B"
 open(t,key if exits.has(key) else code+"A")
func tick(t):
 if not cabin or not current.ends_with("A") and not current.ends_with("B"):return
 var p=t.local()
 for suffix in ["A","B"]:
  var id=gate+suffix
  if id==current or not exits.has(id):continue
  var v=exits[id].affine_inverse()*p
  if absf(v.x)<1.5 and v.z> -9. and v.z<-.5 and absf(v.y)<1.6:
   open(t,id)
   return
# Closed extension shares the open cabin's door datum and grade.
var waiting_link
var materials={}
var cube=BoxMesh.new()
var closed_links={}
# Bake the closed bridge once per rise. The open ramp retains its own
# collision and moving cap. A parked A320 adds one renderer, not 26.
func closed_narrow(node,tf,drop):
 var key=roundi(drop*1000.)
 if not closed_links.has(key):
  var batch=SurfaceTool.new()
  batch.begin(Mesh.PRIMITIVE_TRIANGLES)
  var src=cube.get_mesh_arrays()
  preload("res://scripts/hkia_t1/boarding_nb.gd").closed(self,node,tf,drop)
  for piece in node.get_children():
   var normal=piece.basis.inverse().transposed()
   batch.set_color(piece.material_override.albedo_color)
   for i in src[Mesh.ARRAY_INDEX]:
    batch.set_normal((normal*src[Mesh.ARRAY_NORMAL][i]).normalized())
    batch.add_vertex(piece.transform*src[Mesh.ARRAY_VERTEX][i])
   piece.free()
  var mat=StandardMaterial3D.new()
  mat.vertex_color_use_as_albedo=true
  mat.vertex_color_is_srgb=true
  mat.metallic=.34
  mat.roughness=.42
  batch.set_material(mat)
  closed_links[key]=batch.commit()
 var model=MeshInstance3D.new()
 model.layers=2
 model.mesh=closed_links[key]
 node.add_child(model)

func skin_piece(root,pos,size,color,angle=.0):
 var part=MeshInstance3D.new()
 part.layers=2
 part.mesh=cube
 if not materials.has(color):
  var mat=StandardMaterial3D.new()
  mat.albedo_color=Color(color)
  mat.roughness=.42
  mat.metallic=.34
  materials[color]=mat
 part.material_override=materials[color]
 part.position=pos
 part.rotation.x=angle
 part.scale=size
 root.add_child(part)
func sleeve(jet,tf,type):
 for child in jet.get_children():
  if child.has_meta("extension") and child.get_meta("extension")==tf.origin.y:
   child.transform=jet.transform.affine_inverse()*tf
   child.position+=Vector3.UP*14.262
   child.visible=true
   return child
 var node=Node3D.new()
 node.set_meta("extension",tf.origin.y)
 jet.add_child(node)
 node.transform=jet.transform.affine_inverse()*tf
 node.position+=Vector3.UP*14.262
 var drop=Cabin.LEVEL[type]-.31-14.262-tf.origin.y
 if type in [4,5]:
  closed_narrow(node,tf,drop)
  return node
 var angle=-atan(drop/15.5)
 var length=15.5/cos(angle)
 for y in [-.08,2.63]:
  skin_piece(node,Vector3(0,drop*.5+y,7.75),Vector3(3.34,.17,length+.12),"d8dddd",angle)
 for side in [-1.,1.]:
  skin_piece(node,Vector3(1.54*side,drop*.5+1.29,7.75),Vector3(.1,2.75,length+.4),"426371",angle)
  for i in 7:
   skin_piece(node,Vector3(1.61*side,drop*i/6.+1.29,15.5*i/6.),Vector3(.12,2.74,.14),"e6e6e4")
 skin_piece(node,Vector3(0,drop+1.27,16.96),Vector3(3.32,2.76,3.08),"dedfdc")
 skin_piece(node,Vector3(2.12,drop+1.24,17.),Vector3(1.18,2.58,2.17),"35424a")
 for z in [3.,12.]:
  var height=tf.origin.y+14.262+drop*z/15.5
  skin_piece(node,Vector3(0,drop*z/15.5-height*.5,z),Vector3(.46,height,.46),"717f86")
 return node

func remote_tf(t):
 return Ops.portal(t.traveller()[4])
func remote_board(t):
 if is_instance_valid(cabin):return
 var jet=assigned[t.flight_pick][1]
 jet.set_instance_shader_parameter("docking",1.)
 var tf=remote_tf(t)
 cabin=t.e.claim_staged(t.traveller(),"remote",tf)
 if not cabin:cabin=preload("res://scripts/hkia_t1/mobile_steps.gd").new()
 cabin.link(t,"remote",tf,model_id(t.traveller()))

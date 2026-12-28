extends SceneTree
# Run against a full game tree with an isolated user profile.
# godot --headless --path game --script <absolute path>/tools/test_t2_streets.gd -- --quality=2
# No editor, reference build, external dumps or Python packages required.
const THROUGH=[16150,15230,21468,15375,21034,21471,21472,14442,9130,17271,17272,15578,14468]
# Independent local survey. Do not read the exclusion list from kai_streets.
const PIER=AABB(Vector3(-604.,-1.,-479.),Vector3(144.,2.,343.))
const TAXI=AABB(Vector3(-646.,-1.,-443.),Vector3(43.,2.,307.))
const DRIVE=[
 Vector3(-356.,0.,26.),Vector3(-356.,0.,-489.),
 Vector3(-596.,0.,-489.),Vector3(-596.,0.,-158.),Vector3(-512.,0.,-158.)
]
var g
var checks=0
var failures=0
var ends={}

func _initialize():
 call_deferred("run")

func check(ok,label,detail):
 checks+=1
 if not ok:failures+=1
 print("PASS " if ok else "FAIL ",label," ",detail)
 return ok

func run():
 g=load("res://scenes/main.tscn").instantiate()
 root.add_child(g)
 g.test_run=true
 g.set_process_input(false)
 g.last_save={}
 seed(721518)
 Engine.max_fps=0
 while not g.loaded:await process_frame
 g.begin(false)
 g.grounded=true
 g.set_physics_process(false)
 g.set_process(false)
 g.city.air_traffic(Vector3(-25640.,0.,-2211.),.0,true)
 var airport=g.city.airport
 if check(is_instance_valid(airport),"HKIA assembled",null):
  var m=g.cars.motors
  audit_routes(m,airport)
  await service_road(airport)
  await spawn_probe(m,airport)
 print("T2_STREETS ",checks," checks ",failures," failures")
 if failures>0:quit(1)
 else:g.shutdown()

func crosses(a:Vector3,b:Vector3)->bool:
 return PIER.intersects_segment(a,b)!=null or TAXI.intersects_segment(a,b)!=null

func audit_routes(m,airport):
 # RD02 encodes speed in Y. Compare all three components, including braking.
 var packed=FileAccess.get_file_as_bytes("res://world/motorways.hkd")
 var raw=packed.slice(4).decompress(packed.decode_u32(0),FileAccess.COMPRESSION_DEFLATE)
 if not check(raw.slice(0,4).get_string_from_ascii()=="RD02","motorways format",raw.size()):return
 var count=raw.decode_u32(4)
 var vertices=20+count*12
 var base=raw.slice(20,vertices).to_int32_array()
 var changes=[]
 for route in THROUGH:
  var i=route*3
  var first=base[i]
  var end=first+base[i+1]
  if m.table.slice(i,i+3)!=base.slice(i,i+3) or m.vertices.slice(first,end).to_byte_array()!=raw.slice(vertices+first*12,vertices+end*12):
   changes.append(route)
 check(changes.is_empty(),"through routes unchanged",[THROUGH.size(),changes])
 var links=[]
 for id in m.links:
  var link=m.links[id]
  var j=int(link[0])*3
  if j<0 or j+1>=m.table.size() or link[1]<m.table[j] or link[1]+1>=m.table[j]+m.table[j+1]:links.append(id)
 check(links.is_empty(),"lane links",[m.links.size(),links.slice(0,5)])
 var spawns=0
 var invalid=0
 var active={}
 for span in m.sectors.values():
  for i in range(span.x,span.x+span.y):
   var e=m.entries[i]
   var id=int(e.x)
   active[id]=true
   if id<0 or id*3+1>=m.table.size() or e.y<0. or e.y+1.>=m.table[id*3+1]:invalid+=1
   spawns+=1
 check(invalid==0 and spawns>0,"spawn indices",[spawns,invalid])
 var inv=airport.global_transform.affine_inverse()
 var bad=[]
 var total=0
 var braking=[]
 for route in m.table.size()/3:
  var index=route*3
  var start=m.table[index]
  var stop=start+m.table[index+1]
  if stop-start<2 or m.vertices[start].x> -21500.:continue
  var p=inv*m.vertices[start]
  p.y=.0
  for j in range(start+1,stop):
   var q=inv*m.vertices[j]
   q.y=.0
   total+=1
   if crosses(p,q):
    bad.append(route)
    break
   p=q
  if index<base.size() and stop<base[index]+base[index+1]:
   ends[route]=Vector2(p.x,p.z)
   if m.vertices[stop-1].y!=0. or m.links.has(str(route)):braking.append(route)
 check(total>0 and bad.is_empty(),"airport segments / routes entering closed apron",[total,bad])
 check(braking.is_empty(),"shortened lane ends at rest",[ends.size(),braking])
 print("T2 new stops in airport coordinates ",ends)
 var lost=[]
 for route in THROUGH:
  if not active.has(route):lost.append(route)
 check(lost.is_empty(),"through routes retain spawn entries",lost)

func service_road(airport):
 var point=airport.to_global(Vector3(-520.,0.,-320.))
 g.warp(point.x,point.z,.0)
 for i in 4:await physics_frame
 var query=PhysicsShapeQueryParameters3D.new()
 query.shape=BoxShape3D.new()
 query.shape.size=Vector3(2.06,1.67,4.45)
 query.collision_mask=1
 var world=g.get_world_3d().direct_space_state
 # Control: an unloaded or disabled apron must not pass as an empty road.
 query.transform=Transform3D(airport.global_basis,airport.to_global(Vector3(-488.5,1.,-301.)))
 var hit=world.intersect_shape(query,1)
 check(not hit.is_empty() and hit[0].collider.name=="RampEquipment","pier collision loaded",hit.size())
 var blocked=[]
 var total=0
 for i in range(1,DRIVE.size()):
  var a=DRIVE[i-1]
  var delta=DRIVE[i]-a
  var dir=delta.normalized()
  var axes=airport.global_basis*Basis.looking_at(dir)
  for d in int(delta.length())+1:
   var local=a+dir*d
   var at=airport.to_global(local)
   at.y=g.city.street_y(at.x,at.z)+.975
   query.transform=Transform3D(axes,at)
   hit=world.intersect_shape(query,1)
   if not hit.is_empty():blocked.append([local,hit[0].collider.get_path()])
   total+=1
 check(blocked.is_empty(),"service road vehicle samples / hits",[total,blocked.size(),blocked.slice(0,3)])

func spawn_probe(m,airport):
 # Report actual admissions near a cluster of new road ends and on its
 # approach. Traffic is random by design so only the safety rule is asserted.
 var unsafe=[]
 for local in [Vector3(-647.,0.,-325.),Vector3(-752.,0.,-165.)]:
  var at=airport.to_global(local)
  var prior={}
  for car in g.cars.moving:prior[car.id]=true
  g.warp(at.x,at.z,.0)
  await physics_frame
  var eye=g.player.position
  var here=airport.to_local(eye)
  var admitted=0
  var clipped=[]
  # warp() can fill the traffic pool before the first manual request.
  for i in 128:m.spawn(eye,true)
  for car in g.cars.moving:
   if prior.has(car.id) or not car.has("route"):continue
   admitted+=1
   if not ends.has(car.route):continue
   clipped.append(car.route)
   if ends[car.route].distance_to(Vector2(here.x,here.z))<167.99:unsafe.append(car.route)
  print("T2 initial spawns at ",here," admitted ",admitted," approaching cut lanes ",clipped)
 check(unsafe.is_empty(),"no spawns at nearby dead ends",unsafe)

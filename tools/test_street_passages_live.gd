extends SceneTree
# Run with --headless and --script against an imported game tree. Unlike
# the bulk geometry audit this also loads street props and shop colliders.
var g
var tile={}
var failed=0
const CASES=[53,80,88,235,292,313,314,213,422,428,435,248,42,39,93,95,204]
func _initialize():call_deferred("run")
func run():
 g=load("res://scenes/main.tscn").instantiate()
 root.add_child(g)
 g.test_run=true
 g.set_process_input(false)
 g.last_save={}
 seed(721518)
 while not g.loaded:await process_frame
 g.begin(false)
 g.grounded=true
 g.set_physics_process(false)
 g.set_process(false)
 var fp=FileAccess.open(get_script().resource_path.get_base_dir()+"/street_mouths.csv",FileAccess.READ)
 fp.get_csv_line()
 var city=g.city
 var last=-1
 var count=0
 var total={}
 while fp.get_position()<fp.get_length():
  var data=fp.get_csv_line()
  if data.size()!=11:continue
  var pt=Vector3(float(data[1]),float(data[4]),float(data[2]))
  var id=int(data[0])
  if id not in CASES:continue
  var along=Vector3(float(data[8])-float(data[6]),0.,float(data[9])-float(data[7])).normalized()
  var n=along.cross(Vector3.UP)
  if last!=id or pt.distance_to(g.player.position)>75.:
   g.warp(pt.x,pt.z,0.)
   await physics_frame
   await physics_frame
   last=id
  if not tile.has(data[10]):tile[data[10]]=city.library.mesh_from("res://world/"+data[10]).generate_triangle_mesh()
  var geo=tile[data[10]]
  var space=g.player.get_world_3d().direct_space_state
  var vis=0
  var phys=0
  var solid=0
  var hits={}
  var high=city.street_y(pt.x,pt.z)
  var lod=0
  for dx in [-.95,0.,.95]:
   var q=pt+dx*along
   if city.in_shell(q+Vector3.UP*.079):solid+=1
   for dy in [.85,2.1,4.3]:
    var a=q+Vector3.UP*dy-n*.82
    var b=a+n*1.64
    var ray=PhysicsRayQueryParameters3D.create(a,b,1,[g.player.get_rid()])
    ray.hit_back_faces=true
    var h=space.intersect_ray(ray)
    if not h.is_empty():
     phys+=1
     hits[str(h.collider.get_parent().name)+"/"+str(h.collider.name)]=true
    if not geo.intersect_segment(a,b).is_empty():vis+=1
  if phys+vis+solid>0:failed+=1
  if phys+vis+solid>0:print("BLOCKED ",id," ",pt," h=%.2f"%high," land=",city.is_land(pt.x,pt.z)," moved=%.1f"%g.player.position.distance_to(pt)," phys=",phys," in=",solid," vis=",vis," ",hits.keys())
  var sums=total.get(id,[0,0,0,0])
  sums[0]+=1
  sums[1]+=int(phys>0)
  sums[2]+=int(solid>0)
  sums[3]+=int(vis>0)
  total[id]=sums
  count+=1
 print("SURVEY ",count," ",total)
 for id in [312192719,312192901,312192866,183005388,184761789,155738167,25608721,200726114,221072462,1415166820,183005390]:
  if not city.fronts.has(id) or not city.accessible.has(id):
   print("MISSING ",id)
   failed+=1
   continue
  var row=city.fronts[id]
  var head=Basis(Vector3.UP,row[3]).z
  var loc=Vector3(row[1],0.,row[2])+head*.79
  var door=city.grounded(loc.x,loc.z)
  var ok=city.gate(door,-head)==id
  print("ENTRANCE ",id," ",door," gate=",ok," blocked=",city.in_shell(door))
  if not ok or (city.in_shell(door)):failed+=1
 print("ACTIVE cases=",total.size()," mouths=",count," failed=",failed)
 quit(int(failed>0 or total.size()!=16 or count!=61))

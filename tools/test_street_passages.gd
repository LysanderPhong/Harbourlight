extends SceneTree
# Run against an imported project, e.g. godot --headless --path game
# --script /abs/tools/test_street_passages.gd -- --quality=2
var g
var mesh_cache={}
var failed=0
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
 var path=get_script().resource_path.get_base_dir().path_join("street_mouths.csv")
 var fp=FileAccess.open(path,FileAccess.READ)
 fp.get_csv_line()
 var total=0
 var walls=0
 var solids=0
 var seen={}
 var bad={}
 var nearby={}
 var render_blocked=0
 var samples=[]
 while fp.get_position()<fp.get_length():
  var data=fp.get_csv_line()
  if data.size()!=11:continue
  var pt=Vector3(float(data[1]),float(data[4]),float(data[2]))
  var along=Vector3(float(data[8])-float(data[6]),0.,float(data[9])-float(data[7])).normalized()
  var norm=along.cross(Vector3.UP)
  samples.append([int(data[0]),pt,along,norm,data[10]])
  seen[int(data[0])]=true
  var cell=g.city.cell(pt.x,pt.z)
  for dx in range(-1,2):
   for dz in range(-1,2):nearby[cell+Vector2i(dx,dz)]=true
 # Only static street shells, excluding parked cars, NPCs and the player.
 var level=StaticBody3D.new()
 level.collision_layer=65536
 root.add_child(level)
 for k in nearby:
  if not g.scenery.shell_data.has(k):continue
  var faces=g.scenery.shell_data[k]
  if faces.is_empty():continue
  var shape=ConcavePolygonShape3D.new()
  shape.backface_collision=true
  shape.set_faces(faces)
  var node=CollisionShape3D.new()
  node.shape=shape
  level.add_child(node)
 await physics_frame
 await physics_frame
 var space=level.get_world_3d().direct_space_state
 for sample in samples:
  var id=sample[0]
  var p=sample[1]
  var t=sample[2]
  var n=sample[3]
  var tag=sample[4]
  if not mesh_cache.has(tag):
   var mesh=g.city.library.mesh_from("res://world/"+tag)
   var bvh=mesh.generate_triangle_mesh()
   mesh_cache[tag]=bvh
  var geometry=mesh_cache[tag]
  var hits=0
  var inside=0
  var visual=0
  for dx in [-.95,0.,.95]:
   for dy in [.85,2.1,4.3]:
    var a=p+t*dx+Vector3.UP*dy-n*.82
    var b=a+n*1.64
    var ray=PhysicsRayQueryParameters3D.create(a,b,65536)
    ray.hit_back_faces=true
    if not space.intersect_ray(ray).is_empty():hits+=1
    if not geometry.intersect_segment(a,b).is_empty():visual+=1
   if g.city.in_shell(p+t*dx+Vector3.UP*.079):inside+=1
  if hits>0:walls+=1
  if inside>0:solids+=1
  if visual>0:render_blocked+=1
  if hits+inside+visual>0:
   bad[id]=true
   failed+=1
   print("BLOCKED ",id," ",p," physics=",hits," footprint=",inside," mesh=",visual)
  total+=1
 print("MOUTHS ",total," lots=",seen.size()," physics=",walls," footprint=",solids," mesh=",render_blocked," affected=",bad.size()," failed=",failed)
 quit(int(failed>0 or total==0))

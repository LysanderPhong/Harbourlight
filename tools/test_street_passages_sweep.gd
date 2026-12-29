extends SceneTree
# Run with --headless and --script against an imported game tree. Unlike
# the bulk geometry audit this also loads street props and shop colliders.
var g
var tile={}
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
 var count=0
 var total={}
 var passes={53:[[0,1]],80:[[0,1],[0,2]],88:[[0,1]],235:[[0,1],[2,3]],292:[[0,1]],313:[[0,1]],314:[[0,1]],213:[[0,4],[1,3],[2,5]],422:[[0,1]],428:[[0,1],[2,3],[4,8],[5,9],[6,7],[10,11],[12,14],[13,15]],435:[[0,1]]}
 var probes=0
 var nf=0
 while fp.get_position()<fp.get_length():
  var data=fp.get_csv_line()
  if data.size()!=11:continue
  var pt=Vector3(float(data[1]),float(data[4]),float(data[2]))
  var id=int(data[0])
  if not passes.has(id):continue
  if not total.has(id):total[id]=[]
  total[id].append(pt)
  if not tile.has(data[10]):tile[data[10]]=city.library.mesh_from("res://world/"+data[10]).generate_triangle_mesh()
  var geo=tile[data[10]]
  var space=g.player.get_world_3d().direct_space_state

  for pair in passes[id]:
   if total[id].size()<=pair[1] or pair[1]!=total[id].size()-1:continue
   var start=total[id][pair[0]]
   var end=total[id][pair[1]]
   var mid=(start+end)*.5
   g.warp(mid.x,mid.z,0.)
   await physics_frame
   await physics_frame
   var length=start.distance_to(end)
   var side=(end-start).cross(Vector3.UP).normalized()
   var body=0
   var walls=0
   var ink=0
   var names={}
   var steps=ceili(length*.5)
   for i in steps:
    for dx in [-.7,.0,.7]:
     var from=start.lerp(end,float(i)/steps)+side*dx
     var to=start.lerp(end,float(i+1)/steps)+side*dx
     from.y=city.street_y(from.x,from.z)
     to.y=city.street_y(to.x,to.z)
     if city.in_shell(to+Vector3.UP*.079):walls+=1
     for dy in [.85,2.1,4.3]:
      var a=from+Vector3.UP*dy
      var b=to+Vector3.UP*dy
      var ray=PhysicsRayQueryParameters3D.create(a,b,1,[g.player.get_rid()])
      ray.hit_back_faces=true
      var h=space.intersect_ray(ray)
      if not h.is_empty():
       body+=1
       var shape=h.collider.shape_owner_get_shape(h.collider.shape_find_owner(h.shape),0)
       if names.size()<3:names[str(h.position)]=str(shape.size if shape is BoxShape3D else shape)
      var vr=geo.intersect_segment(a,b)
      if not vr.is_empty():
       ink+=1
       if names.size()<3:names[str(vr.position)]=str(vr.face_index)
      probes+=1
   print("SWEEP ",id," ",pair," ",length," m ",body," ",walls," ",ink," ",names)
   if body+walls+ink>0:nf+=1
   count+=1
 print("THROUGH ",count," routes ",probes," probes ",nf," failed")
 quit(int(nf>0 or count!=22))

extends SceneTree

# External headless probe for motor_audit.py. The wrapper puts saves,
# diagnostics and outputs outside res:// and never opens an existing save.
var g
var dest
func _initialize():
 call_deferred("start")

func start():
 var opt=OS.get_cmdline_user_args()
 if opt.size()<2 or not opt[0].is_absolute_path() or DisplayServer.get_name()!="headless":
  push_error("Run through tools/motor_audit.py")
  quit(2)
  return
 dest=opt[0]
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
 if opt[1]=="probe":await probe()
 else:extract()
 g.shutdown()

func frames(n):
 for i in n:await physics_frame

func write(name,bytes):
 var file=FileAccess.open(dest.path_join(name),FileAccess.WRITE)
 file.store_buffer(bytes)
 file.close()

func extract():

 var m=g.cars.motors
 var city=g.city
 write("table.bin",m.table.to_byte_array())
 write("verts.bin",m.vertices.to_byte_array())
 var spawn=PackedVector3Array()
 for k in m.sectors:
  var a=m.sectors[k]
  spawn.append_array(m.entries.slice(a.x,a.x+a.y))
 write("spawns.bin",spawn.to_byte_array())
 # Match the long bus spawn gate (margin and slope). Live traffic and
 # intermittent player visibility are deliberately not used for this bound.
 var coaches=PackedByteArray()
 coaches.resize(spawn.size())
 for i in spawn.size():
  var e=spawn[i]
  var id=int(e.x)*3
  if m.table[id+2]!=1:continue
  var idx=m.table[id]+int(e.y)
  var p=m.vertices[idx].lerp(m.vertices[idx+1],e.z)
  var delta=m.flat(m.vertices[idx+1]-m.vertices[idx]).normalized()*6.
  if minf(minf(p.x-city.minimum.x,city.maximum.x-p.x),minf(p.z-city.minimum.y,city.maximum.y-p.z))<=115.:continue
  if absf(city.ground(p.x-delta.x,p.z-delta.z)-city.ground(p.x+delta.x,p.z+delta.z))<.841:coaches[i]=1
 write("coach.bin",coaches)
 write("specs.json",JSON.stringify(g.cars.specs).to_utf8_buffer())
 write("links.json",JSON.stringify(m.links).to_utf8_buffer())
 var districts=[]
 for i in 16:districts.append([g.explore.AREA_NAMES[i],city.stops[i][1],city.stops[i][2]])
 for i in range(26,g.explore.metro.stops.size()):
  var w=g.explore.metro.where(i)
  districts.append([g.explore.metro.stops[i].cn,w.x,w.y])
 for row in g.explore.EXTRAS:districts.append([row[0],row[1],row[2]])
 write("places.json",JSON.stringify(districts).to_utf8_buffer())
 var lots=[]
 for block in city.buildings.values():
  for b in block.get("b",[]):
   lots.append([b[5],b[4],b[2],b[6]])
 write("buildings.json",JSON.stringify(lots).to_utf8_buffer())
 print("LOTS ",lots.size()," tapes ",m.table.size()/3," verts ",m.vertices.size()," spawns ",spawn.size())
 var fp=FileAccess.open(dest.path_join("faces.bin"),FileAccess.WRITE)
 var count=0
 for k in g.scenery.shell_data:
  var faces=g.scenery.shell_data[k]
  var kai=city.Kai.coords(k.x*180.+90.,k.y*180.+90.)
  var on_field=(kai.x> -730. and kai.x<1040. and kai.y<485. and kai.y> -930.) or (kai.x>=-165. and kai.x<3680. and absf(kai.y)<360.)
  if on_field or Vector2(k*180).distance_to(Vector2(1491.,-4410.))<640.:
   var filtered=PackedVector3Array()
   for j in range(0,faces.size(),3):
    var skip=false
    for v in [faces[j],faces[j+1],faces[j+2]]:
     if city.lot_cut(v.x,v.z) or city.Kai.reserved(city.Kai.coords(v.x,v.z)) or city.cleared_for_hill(v.x,v.z):
      skip=true
      break
    if not skip:
     for h in 3:filtered.append(faces[j+h])
   faces=filtered
  fp.store_buffer(faces.to_byte_array())
  count+=faces.size()/3
 fp.close()
 print("TRIANGLES ",count)
 var h=PackedFloat32Array()
 h.resize(m.vertices.size()*2)
 for i in range(0,m.table.size(),3):
  var base=m.table[i]
  for j in m.table[i+1]:
   var p=m.vertices[base+j]
   h[(base+j)*2]=city.street_y(p.x,p.z)+.079
   h[(base+j)*2+1]=city.ground(p.x,p.z)
 write("height.bin",h.to_byte_array())
 print("HEIGHT ",h.size()/2)


func probe():

 var city=g.city
 var hits=JSON.parse_string(FileAccess.get_file_as_string(dest.path_join("hits.json")))
 hits.sort_custom(func(a,b):return a.spot<b.spot)
 var spot=-1
 var q=PhysicsShapeQueryParameters3D.new()
 q.collision_mask=1
 q.margin=.0
 var n=0
 var confirmed=0
 for hit in hits:
  var t=int(hit.t)
  var p=city.grounded(hit.x,hit.z)
  if spot!=hit.spot:
   spot=hit.spot
   city.update_area(p,true)
   g.scenery.spread(p,true)
   g.districts.update_area(g,p,true)
   await frames(2)
  var space=g.get_world_3d().direct_space_state
  var basis=Basis(Vector3.UP,hit.yaw)
  var y=city.street_y(hit.x,hit.z,p.y-.079)+.079
  var loc=p
  loc.y=y
  q.shape=g.cars.impacts.test_hulls[t]
  q.transform=Transform3D(basis,loc+Vector3.UP*g.cars.specs[t][2]*.518)
  var answer=space.intersect_shape(q,20)
  var labels=[]
  var shell=false
  for entry in answer:
   var obj=entry.collider
   var node=obj.shape_owner_get_owner(obj.shape_find_owner(entry.shape))
   if node and node is CollisionShape3D:
    labels.append([str(obj.get_parent().name),node.shape.get_class(),entry.shape])
    if node.shape is ConcavePolygonShape3D:shell=true
  hit["contacts"]=labels
  hit["shell"]=shell
  hit["actual_y"]=y
  hit["recovery"]=city.in_shell(loc)
  hit["land"]=city.is_land(hit.x,hit.z)
  if shell:confirmed+=1
  n+=1
 var f=FileAccess.open(dest.path_join("confirmed.json"),FileAccess.WRITE)
 f.store_string(JSON.stringify(hits))
 f.close()
 print("AUDIT ",n," predicted shell contacts  ",confirmed," physics hits ")

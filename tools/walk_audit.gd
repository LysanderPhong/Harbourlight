extends SceneTree

# godot --headless --path game --script ../tools/walk_audit.gd -- --small --quality=2
# Run with an isolated user directory. FW01 node pairs cross the city/outer
# survey seam at Kowloon Tong, Chai Wan and Lai Chi Kok.
const PAIRS=[[1112918,1114155],[1114155,1112918],[1319676,1319889],
 [1328774,1329021],[1329021,1328774],[1328395,1329021],[1328142,1329021],[961424,961502]]
var g
var cells={}
var segments={}
var failures=0
var routes=0

func _initialize():
 call_deferred("run")

func include_link(a:Vector2,b:Vector2):
 segments[Vector4(a.x,a.y,b.x,b.y)]=true
 for p in [a,b]:
  var cell=g.city.cell(p.x,p.y)
  if not cells.has(cell):
   g.scenery.load_cell(cell)
   cells[cell]=true

func run():
 if DisplayServer.get_name()!="headless":
  quit(2)
  return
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
 var net=g.cars.walks
 var guide=g.atlas.foot
 for n in net.blocked:
  var target=net.nearest(net.point[n],9.,-1,true)
  if target<0 or net.blocked.has(target):
   failures+=1
   print("No usable anchor for ",n)
 for pair in PAIRS:
  guide.clear()
  for i in 300:
   guide.update(net,net.point[pair[0]],net.point[pair[1]],true)
   if guide.queue.is_empty():break
  if guide.path.size()<2:
   failures+=1
   print("No route ",pair)
   continue
  routes+=1
  for i in range(1,guide.path.size()):include_link(guide.path[i-1],guide.path[i])
 for n in net.Clearance.MOVES:
  if net.blocked.has(n):continue
  for j in range(net.offsets[n],net.offsets[n+1]):
   var k=net.neighbors[j]
   if net.blocked.has(k) or net.blocked_link.has(j):continue
   include_link(net.point[n],net.point[k])
   include_link(net.point[k],net.point[n])
 await physics_frame
 await physics_frame
 var probe=PhysicsShapeQueryParameters3D.new()
 probe.shape=g.cars.shape.shape
 probe.collision_mask=g.player.collision_mask
 probe.margin=g.player.safe_margin
 probe.exclude=[g.player.get_rid()]
 var world=g.player.get_world_3d().direct_space_state
 for seg in segments:
  var a=g.city.grounded(seg.x,seg.y)
  var b=g.city.grounded(seg.z,seg.w)
  probe.transform=Transform3D(Basis.IDENTITY,a+g.cars.shape.position)
  probe.motion=Vector3.ZERO
  var overlap=not world.intersect_shape(probe,1).is_empty()
  probe.motion=b-a
  var ratio=world.cast_motion(probe)[0]
  if overlap or ratio<.9999 or g.city.in_shell(a) or g.city.in_shell(b):
   failures+=1
   print("Obstruction ",seg," overlap ",overlap," sweep ",ratio)
 print("WALK AUDIT routes ",routes," anchors ",net.blocked.size()," sweeps ",segments.size()," failures ",failures)
 await g.shutdown()
 if failures:quit(1)

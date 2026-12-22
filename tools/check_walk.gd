# Run with --headless --path game --script <absolute path> -- --walk-audit --small
extends SceneTree

var g
var passed=0
var failed=0

func check(ok,label,detail=null):
 if ok:passed+=1
 else:failed+=1
 print("PASS " if ok else "FAIL ",label," ",detail if detail!=null else "")

func frames(n):
 for i in n:await process_frame

func key(k):
 var ev=InputEventKey.new()
 ev.keycode=k
 ev.physical_keycode=k
 ev.pressed=true
 g._input(ev)
 ev.pressed=false
 g._input(ev)

func _initialize():
 call_deferred("run")

func run():
 seed(721518)
 g=load("res://scenes/main.tscn").instantiate()
 root.add_child(g)
 g.test_run=true
 g.set_process_input(false)
 g.last_save={}
 while not g.loaded:await process_frame
 g.begin(false)
 g.grounded=true
 g.air.set_weather(0)
 g.change_time(1,false)
 g.set_process(false)
 g.set_physics_process(false)
 await tests()
 print("WALK CHECK passed=",passed," failures=",failed)
 g.shutdown()
 await process_frame
 quit(int(failed>0))

func tests():
 var zone=g.districts
 zone.restore({})
 var net=g.cars.walks
 g.visit(3)
 await frames(6)
 for i in 44:g.clocked(1./60.)
 var pos=Vector2(g.player.position.x,g.player.position.z)
 var start=net.nearest(pos,10.)
 print("START ",pos," ",start)
 if start<0:
  start=net.nearest(pos,45.)
  if start>=0:
   pos=net.point[start]
   g.warp(pos.x,pos.y,0.)
   await frames(4)
 var route=g.atlas.foot
 for i in 24:
  var id=net.nearest(pos+Vector2.from_angle(.7854*(i%8))*(105.+floor(i/8.)*60.),21.)
  if id<0:continue
  g.point_way=net.point[id]
  g.atlas.set_point(pos,g.point_way,true)
  for j in 180:
   g.atlas.guide(g,pos)
   if route.queue.is_empty():break
  if route.path.size()>4:break
 print("WALK ",route.path.size()," ",route.cue," ",route.distance)
 check(g.atlas.on_foot(),"walking route")
 if route.path.size()>1:
  var valid=true
  for i in range(1,route.path.size()):
   var u=net.nearest(route.path[i-1],.3)
   var v=net.nearest(route.path[i],.3)
   if u<0 or v<0 or not net.neighbors.slice(net.offsets[u],net.offsets[u+1]).has(v):valid=false
  check(valid,"pavement edges")
  g.hide_hud=false
  g.hud.visible=true
  g.update_camera(.016)
  g.hud.queue_redraw()
  route.update(net,pos,g.point_way,false)
  check(not g.atlas.on_foot(),"drive resets")
  route.update(net,pos,pos+Vector2(2000.,0),true)
  check(route.path.is_empty() and route.queue.is_empty(),"long trip fallback")
 g.point_way=Vector2.INF
 g.atlas.set_point(pos,g.point_way,true)
 var m=g.explore.metro
 for stop in ["TAP","TUM","SUN","TAW","LHP","FAN","TKO"]:
  var gate=m.gate_id(int(m.codes[stop]))
  var p=m.arrival_point(gate)
  g.warp(p.x,p.z,m.sight(gate))
  await frames(4)
  for j in 32:g.clocked(1./60.)
  zone.update_area(g,g.player.position,true)
  g.avatar.visible=false
  g.shadow.visible=false
  var shop=zone.stall
  if not shop:continue
  var tf=shop.counter
  var n=shop.neighbour
  check(n.customer!=null,"neighbour "+stop)
  if not n.customer:continue
  g.air.set_weather(2 if stop in ["TAW","SUN"] else 0)
  g.player.position=tf*Vector3(1.89*n.side,0,2.54)
  for j in 34:zone.tick(g,.016)
  print("CUSTOMER ",stop," ",n.customer.global_position," ",zone.hint(g)," ",n.customer.social)
  check(n.customer.social>.05,"gaze "+stop)
  key(KEY_Z)
  check(n.state==n.ASK,"favour "+stop)
  key(KEY_Z)
  check(n.state==n.BROWSE,"cancel "+stop)
  key(KEY_Z)
  var x=.54 if n.item else -.54
  g.player.position=tf*Vector3(-x,0,1.4)
  key(KEY_Z)
  check(shop.choice<0 and n.state==n.ASK,"wrong order "+stop)
  g.player.position=tf*Vector3(x,0,1.4)
  key(KEY_Z)
  for i in 90:zone.tick(g,.016)
  check(shop.tray.visible,"wrapped "+stop)
  key(KEY_Z)
  check(n.state==n.PICKED,"pickup "+stop)
  g.player.position=tf*Vector3(1.89*n.side,0,2.54)
  for j in 24:zone.tick(g,.016)
  check(n.reach>.97,"reach "+stop)
  key(KEY_Z)
  for j in 34:zone.tick(g,.016)
  check(n.parcel.position.distance_to(n.customer.palm("L")-Vector3.UP*.235)<.007,"hand contact "+stop)
  if g.air.showers>.7:check(n.customer.cover and n.customer.cover.visible,"umbrella "+stop)
  check(zone.memory.has("neighbour_"+stop) and n.parcel.visible,"done "+stop)
  var save=zone.progress()
  zone.restore(save)
  check(not n.parcel.visible and zone.memory.has("neighbour_"+stop),"restore "+stop)
  g.player.position=tf*Vector3(0,0,1.4)
  key(KEY_Z)
  check(zone.memory.get("order","").left(3)==stop,"original errands "+stop)
  zone.restore(save)
 check(zone.memory.size()==7,"seven stores",zone.memory)
 var record=zone.progress()
 for loop in 2:
  for stop in ["TAP","TUM","SUN","TAW","LHP","FAN","TKO"]:
   var p=m.arrival_point(m.gate_id(int(m.codes[stop])))
   zone.update_area(g,p,true)
   var kit=zone.kit
   for i in 6:zone.update_area(g,p,true)
   check(kit==zone.kit and zone.get_child_count()==1 and zone.progress()==record,"reentry "+stop)
 g.visit(3)
 g.warp(NAN,INF,NAN)
 check(g.player.position.is_finite() and is_finite(g.yaw),"invalid warp")
 g.yaw=NAN
 g.clocked(.016)
 check(g.player.position.is_finite() and is_finite(g.yaw),"recover invalid yaw")
 g.clocked(NAN)
 check(g.player.position.is_finite() and is_finite(g.time),"invalid delta")
 zone.restore({"neighbour_TAP":1,"neighbour_XYZ":true})
 check(zone.memory.is_empty(),"malformed")

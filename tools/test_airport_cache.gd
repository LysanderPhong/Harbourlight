extends SceneTree
# Run on the complete game tree with a separate test user profile.
# godot --headless --path game --script <absolute path>/tools/test_airport_cache.gd -- --small --quality=2
# Timings are CPU costs of calls, not GPU or displayed-frame measurements.
var g
var e
var m
var cache
var total=0
var failed=0

func _initialize():
 call_deferred("run")

func check(ok,label,detail=null):
 total+=1
 if not ok:failed+=1
 print("PASS " if ok else "FAIL ",label," ",detail if detail!=null else "")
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
 g.air.set_weather(0)
 g.change_time(1,false)
 g.set_physics_process(false)
 g.set_process(false)
 g.tutorial=.0
 g.fade=.0
 g.hide_hud=true
 g.hud.visible=false
 e=g.explore
 m=e.metro
 cache=e.airport_cache
 await train()
 await interruptions()
 await shortcuts()
 print("AIRPORT_CACHE ",total," checks ",failed," failures")
 if failed>0:quit(1)
 else:g.shutdown()

func shortcuts():
 var original=g.player.position
 var old_render=root.disable_3d
 g.hud.visible=true
 g.hide_hud=false
 g.set_process(true)
 g.quick_journey.residence(g)
 if g.panel=="journey":
  await process_frame
  g.quick_journey.cancel(g)
 check(root.disable_3d==old_render and g.panel=="" and g.player.position.distance_to(original)<.01,"estate cancellation preserves source")
 for i in 2:
  g.airport_menu.open(g)
  g.airport_menu.click(g,4104)
  if not check(g.panel=="journey" and e.current<0,"F3 starts without switching room"):return
  for j in 2400:
   await process_frame
   if g.panel!="journey" or (i==0 and cache.next>=12):break
  if i==0:
   var abandoned=cache.room
   g.quick_journey.cancel(g)
   await settle()
   check(not is_instance_valid(abandoned) and g.panel=="" and root.disable_3d==old_render and e.current<0 and g.player.position.distance_to(original)<.01,"F3 cancellation restores source and renderer")
 if not check(e.current==7 and e.stop==m.codes.AIR and g.panel=="" and root.disable_3d==old_render,"retry reaches terminal and restores renderer"):return
 var t=e.interior
 complete(t)
 var count=e.occupants.size()
 t.hall_passengers(e.ORIGIN+Vector3(-380.,-4.,36.))
 check(t.concourse==2 and t.masked_passengers.size()>0,"separate indoor crowds")
 var masked=t.masked_passengers.duplicate()
 t.hall_passengers(e.ORIGIN+Vector3(143.,-4.,36.))
 check(masked.all(func(actor):return actor.visible) and e.occupants.size()==count,"visibility restored in open concourse")
 g.set_process(false)

func settle():
 await physics_frame
 await physics_frame

func depart(source,target):
 m.opener(e,m.gate_id(source))
 m.pick(e,target)
 check(m.destination()==target,"direct metro leg",[source,target,m.destination()])
 e.start_rail(target)

func arrive():
 var start=Time.get_ticks_usec()
 e.finish_ride()
 if g.boarding.busy:g.boarding.finish(g)
 print("Arrive ",e.stop," ",(Time.get_ticks_usec()-start)*.001," ms")

func surface():
 var exit_id=m.exit_number
 var start=Time.get_ticks_usec()
 m.surface(e)
 print("Surface ",exit_id," ",(Time.get_ticks_usec()-start)*.001," ms")
 check(e.current<0 and g.player.position.distance_to(m.arrival_point(exit_id))<.3,"correct exit",exit_id)

# Test the live physics space. Merely hiding a room can leave invisible walls.
func collisions(body):
 var query=PhysicsShapeQueryParameters3D.new()
 query.collision_mask=1
 query.shape=BoxShape3D.new()
 query.shape.size=Vector3(500.,150.,230.)
 query.transform=Transform3D(Basis.IDENTITY,e.ORIGIN+Vector3(120.,.0,111.))
 var hits=0
 for row in g.get_world_3d().direct_space_state.intersect_shape(query,2048):
  if row.collider==body:hits+=1
 return hits

func complete(t):
 return check(t.primitives==52644 and t.wings.size()==8 and t.flight_crowd and t.attendants.size()==883 and t.gate_at.has("352"),"intact terminal and satellite",[t.primitives,t.wings.size(),t.attendants.size()])

func train():
 depart(m.codes.HOK,m.codes.AIR)
 var coach=e.room
 var riders=e.occupants
 var route=m.service
 var far=g.cam.far
 var retained=true
 var peak=0
 var sum=0
 var task=""
 for i in 300:
  var start=Time.get_ticks_usec()
  cache.frame(e)
  var cost=Time.get_ticks_usec()-start
  if cost>peak:
   peak=cost
   task=cache.tasks[cache.next-1].get_method() if cache.next>0 and cache.next<cache.tasks.size() else "finish / exterior"
  sum+=cost
  if e.room!=coach or e.occupants!=riders or m.service!=route or g.cam.far!=far:retained=false
  await process_frame
 await settle()
 print("Preparation ",cache.tasks.size()," sections, ",sum*.001," ms, peak ",peak*.001," ms at ",task)
 check(retained and e.ride_id==0,"train context retained")
 if not check(cache.room and not cache.room.visible and cache.next==cache.tasks.size(),"fully staged"):return
 var t=cache.hall
 check(collisions(t.body)==0,"no staging collisions")
 arrive()
 await settle()
 check(e.stop==m.codes.AIR and e.current==7 and t==e.interior,"activate AIR")
 complete(t)
 var count=collisions(t.body)
 check(count>0,"live AIR collision",count)
 var passengers=e.occupants.size()
 for id in m.stops[m.codes.AIR].gates:
  t.ticket=t.flight_pick
  t.screened=true
  t.bag_accepted=true
  t.entry_ok=true
  g.airport_menu.remember(t)
  surface()
  await settle()
  cache.frame(e)
  check(cache.room and not cache.room.visible and not t.can_process() and collisions(t.body)==0,"dormant and nonblocking",id)
  var start=Time.get_ticks_usec()
  m.opener(e,id)
  print("Reopen ",id," ",(Time.get_ticks_usec()-start)*.001," ms")
  await settle()
  check(e.interior==t and e.occupants.size()==passengers and t.can_process() and collisions(t.body)==count,"same hall and restored collision",id)
  check(not t.screened and not t.bag_accepted and t.ticket<0 and not t.entry_ok and not t.public_hall.riding,"fresh visit",id)
  g.airport_menu.restore_trip(e)
  check(t.screened and t.ticket==t.flight_pick and t.bag_accepted and t.entry_ok,"explicit ticket restoration",id)
 m.pick(e,m.codes.AWE)
 e.start_rail(m.codes.AWE)
 for i in 45:
  cache.frame(e)
  await process_frame
 check(not cache.room and not is_instance_valid(t),"released on departure")
 arrive()
 await settle()
 check(e.stop==m.codes.AWE,"AWE arrival")
 surface()
 await settle()

func interruptions():
 var air=int(m.codes.AIR)
 depart(m.codes.AWE,air)
 for i in 20:cache.frame(e)
 var abandoned=cache.room
 check(cache.next==20 and not abandoned.visible,"partial staging")
 e.ride_id=-1
 e.leave(false)
 cache.frame(e)
 await settle()
 check(not is_instance_valid(abandoned),"cancelled partial room")
 depart(m.codes.HOK,air)
 for i in 6:cache.frame(e)
 arrive()
 await settle()
 var t=e.interior
 complete(t)
 var old_id=t.get_instance_id()
 surface()
 await settle()
 var outside=g.city.airport
 check(outside.visible and outside.ground_routes.chunks.is_empty() and outside.ground_routes.contact.has("352"),"complete exterior")
 outside.terminal_enter(e,3)
 await settle()
 check(e.interior==t and t.xy().x< -413.,"T2 entrance")
 t.t2_exit()
 cache.frame(e)
 await settle()
 outside.terminal_enter(e,1)
 await settle()
 check(e.interior==t and t.landside==1 and absf(t.xy().x-36.5)<.08,"T1 entrance")
 t.t1_exit(1)
 cache.deadline=Time.get_ticks_msec()-1
 cache.frame(e)
 await settle()
 check(not is_instance_valid(t) and not cache.room,"expired")
 m.opener(e,m.gate_id(air))
 t=e.interior
 complete(t)
 check(t.get_instance_id()!=old_id and t.ticket<0 and t.gate_state==0,"cold entrance after expiry")
 e.leave()
 var id=m.gate_id(m.codes.YUL)
 var p=m.arrival_point(id)
 g.warp(p.x,p.z,m.sight(id))
 cache.frame(e)
 await settle()
 check(not is_instance_valid(t) and not cache.room,"teleport eviction")

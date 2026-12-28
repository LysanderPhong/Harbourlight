extends SceneTree
# Run with a separate test user directory. The game writes preferences on exit.
# godot --headless --path game --script <path>/test_airport_warm.gd -- --small --quality=2
var g
var k
var total=0
var failed=0
var worst=0.
func _initialize():
 call_deferred("run")

func check(ok,label,detail=null):
 total+=1
 if not ok:
  failed+=1
  print("FAIL ",label," ",detail)
 return ok

func key(code):
 var ev=InputEventKey.new()
 ev.keycode=code
 ev.physical_keycode=code
 ev.pressed=true
 g._input(ev)
 ev.pressed=false
 g._input(ev)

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
 if "--small" not in OS.get_cmdline_user_args():
  await streets()
  await garden()
 await kai()
 await hkg()
 print("AIRPORT_WARM ",total," checks ",failed," failures. Worst Kai Tak preparation step ",worst," ms")
 if failed>0:quit(1)
 else:g.shutdown()

func board_inside(t,c,bus):
 if bus:
  var v=t.public_hall
  if not check(v.riding and c.code=="remote","shuttle boarding"):return
  v.skip()
  key(KEY_E)
  if not check(v.remote and not v.riding,"shuttle exit"):return
 var pt=c.transform*Vector3(0.,0.,16.91)
 t.land(Vector2(pt.x,pt.z-t.MID),c.level(pt),c.transform.basis.get_euler().y+PI)
 key(KEY_E)
 check(t.terminal_zone()=="takeoff","L1 entry "+c.flight[1])

func kai():
 g.visit(13)
 var e=g.explore
 var k=g.city.kai_tak
 var ops=k.departures
 k.traffic(k.THR,121.,false)
 for idx in range(ops.rows.size()):
  ops.selected=idx
  ops.schedule_mode=false
  ops.click(g,0)
  await physics_frame
  var old_far=g.cam.far
  # One interrupted load and one immediate interaction exercise the cold path.
  var frames=6 if idx==8 else (0 if idx==22 else 25)
  for j in frames:
   var u=Time.get_ticks_usec()
   e.warm_kai()
   worst=maxf(worst,(Time.get_ticks_usec()-u)*.001)
   await process_frame
  var c=e.staged_cabin
  var step=c.loading_step if c else -1
  if frames:
   check(c and c.body.collision_layer==0 and not c.visible and old_far==g.cam.far,"inert warm-up "+str(idx))
   if frames>6:check(c and step==c.READY_STEP,"completed warm-up "+str(idx))
  var start=Time.get_ticks_usec()
  key(KEY_E)
  var ms=(Time.get_ticks_usec()-start)*.001
  await physics_frame
  if not check(is_instance_valid(e.interior),"terminal activation"):return
  var a=e.interior
  var act=a.stands.cabin
  if not check(act and act.flight[1]==ops.rows[idx][1] and act.visible and act.body.collision_layer==1 and e.staged_cabin==null,"activate "+str(idx)):return
  print("KAI ",act.flight[4]," step ",step," E ",ms," ms, shapes ",act.body.get_shape_owners().size())
  if c:check(c==act,"reuse "+str(idx))
  board_inside(a,act,idx>=10)
  e.leave(false)
  await process_frame
  await process_frame
  check(not is_instance_valid(act),"release "+str(idx))

func hkg():
 var e=g.explore
 e.suites.arrive(g,24)
 await physics_frame
 e.request_entry()
 for j in 60:
  if e.crossing<=0.:break
  e.at_door(.01667)
 await physics_frame
 g.update_camera(.016)
 var a=e.interior
 if not check(a and a.has_method("choose"),"HKIA terminal"):return
 for flight in ["5J 149","5J 115"]:
  var idx=a.schedule.find_custom(func(r):return r[1]==flight)
  if not check(idx>=0,"timetable "+flight):return
  a.choose(idx)
  var code=a.traveller()[4]
  var bus=int(code)>=511
  if bus:
   key(KEY_F3)
   g.airport_menu.click(g,4112)
  else:
   var tf=a.stands.exits[a.stands.current]
   a.land(Vector2(tf.origin.x-27.,tf.origin.z-a.MID),a.h,0.)
  for j in 25:
   a.tick(.0167)
   await process_frame
  var c=e.staged_cabin
  check(c and c.loading_step==c.READY_STEP,"prepared "+flight)
  var u=Time.get_ticks_usec()
  if bus:key(KEY_E)
  else:
   key(KEY_F3)
   g.airport_menu.click(g,4112)
  print("HKG ",code," gate action ",(Time.get_ticks_usec()-u)*.001," ms")
  var act=a.stands.cabin
  if not check(act and c==act,"prepared transfer "+flight):return
  board_inside(a,act,bus)
  key(KEY_E)
  if not check(a.trip.active,"departure "+flight):return
  key(KEY_Q)
  await physics_frame
  check(not a.trip.active,"return "+flight)

func frames(n):
 for i in n:await physics_frame

func ramp(x,from,to):
 var start_pos=k.at(x,0.,from)
 g.warp(start_pos.x,start_pos.z,0.)
 await frames(3)
 g.yaw=0.
 g.motion=Vector3.ZERO
 var axis=Vector2(k.R.x,k.R.z)*signf(to-from)
 var q=k.coords(g.player.position.x,g.player.position.z)
 for i in 1800:
  if (to-q.y)*signf(to-from)<=.0:break
  g.walking(1./60.,axis,true)
  q=k.coords(g.player.position.x,g.player.position.z)
 check(absf(q.y-to)<.15 and absf(q.x-x)<2.,"walk "+str([x,from,to]),[q,g.player.position])
func streets():
 k=g.city.kai_tak
 check(g.city.airport_lots.size()>=608,"airfield footprints",g.city.airport_lots.size())
 var stalled=[]
 for zone in g.city.zones.values():
  for c in zone.get("car",[]):
   if k.site(k.coords(c[0],c[1])):stalled.append(c[4])
 check(stalled.is_empty(),"old parking at ramp and apron",stalled.slice(0,10))
 var n=0
 var bad=[]
 for x in [-365.,-362.,-359.,180.,220.,476.,479.,482.]:
  var before=.08
  for w in range(-687,-561):
   var p=k.at(x,.0,w)
   var h=g.city.street_y(p.x,p.z)
   if not g.city.is_land(p.x,p.z) or g.city.in_shell(p) or absf(h-before)>.1:bad.append([x,w,h,before])
   before=h
   n+=1
 check(bad.is_empty(),"road and MTR slopes "+str(n),[bad.size(),bad.slice(0,3)])
 bad=[]
 for x in range(-225,692):
  var p=k.at(x,0.,220.)
  var h=g.city.street_y(p.x,p.z)
  if absf(h-.201)>.01 or not g.city.is_land(p.x,p.z) or g.city.in_shell(p):bad.append([x,h])
 check(bad.is_empty(),"south road 917 m",[bad.size(),bad.slice(0,3)])
 var m=g.cars.motors
 check(k.has_meta("kai_lane_changes"),"traffic rebuilt",k.get_meta("kai_lane_changes",Vector2i.ZERO))
 check(m.table[-2]==491,"forecourt loop",m.table[-2])
 var seen={}
 for cell in m.sectors:
  var mid=(Vector2(cell)+Vector2(.5,.5))*m.SPAN
  var q=k.coords(mid.x,mid.y)
  if q.x< -1050. or q.x>3960. or q.y< -1230. or q.y>800.:continue
  var sector=m.sectors[cell]
  for i in range(sector.x,sector.x+sector.y):seen[int(m.entries[i].x)]=true
 var conflicts=[]
 var count=0
 for route in seen:
  if route*3==m.table.size()-3:continue
  var id=route*3
  var base=m.table[id]
  var prev=Vector3.ZERO
  for j in m.table[id+1]:
   var p=m.vertices[base+j]
   p.y=k.THR.y
   var at=k.AXES.transposed()*(p-k.THR)
   if j>0:
    for bounds in k.Streets.CLOSED:
     if bounds.intersects_segment(prev,at)!=null:
      conflicts.append([route,j,prev,at])
      break
    count+=1
   prev=at
 check(conflicts.is_empty(),"legacy traffic segments "+str(count),[conflicts.size(),conflicts.slice(0,3)])
 for x in [-362.,479.]:
  await ramp(x,-688.,-540.)
  await ramp(x,-540.,-688.)

func garden():
 k=g.city.kai_tak
 check(k.get_meta("garden_trees",0)>40,"Garden trees",k.get_meta("garden_trees",0))
 var m=g.cars.motors
 var errors_link=[]
 var invalid=[]
 var bad=[]
 for id in m.links:
  var l=m.links[id]
  var base=int(l[0])*3
  if l[1]<m.table[base] or l[1]>=m.table[base]+m.table[base+1]:
   errors_link.append([id,l])
 for cell in m.sectors:
  var sector=m.sectors[cell]
  for i in range(sector.x,sector.x+sector.y):
   var e=m.entries[i]
   if e.y<0 or e.y+1>=m.table[int(e.x)*3+1]:
    invalid.append([cell,e])
 check(errors_link.is_empty(),"link IDs",[errors_link.size(),errors_link.slice(0,3)])
 check(invalid.is_empty(),"inactive spawn index",[invalid.size(),invalid.slice(0,3)])
 var query=PhysicsShapeQueryParameters3D.new()
 query.shape=BoxShape3D.new()
 query.shape.size=Vector3(4.45,1.5,2.08)
 query.collision_mask=1
 var n=0
 for x in [-362.,-150.,80.,320.,520.,702.]:
  var pt=k.at(x,0.,-540.)
  g.warp(pt.x,pt.z,.0)
  await frames(3)
  var world=g.get_world_3d().direct_space_state
  for j in range(m.table[-3],m.table[-3]+m.table[-2]):
   var p=m.vertices[j]
   var q=k.coords(p.x,p.z)
   if absf(q.x-x)>120.:continue
   p.y=g.city.street_y(p.x,p.z)+.88
   query.transform=Transform3D(k.AXES,p)
   n+=1
   var hit=world.intersect_shape(query,1)
   if not hit.is_empty():bad.append([q,hit[0].collider.name])
 check(bad.is_empty(),"roadway loop full car clear "+str(n),[bad.size(),bad.slice(0,5)])
 var mt=[]
 for x in [180.,220.]:
  var start_pos=k.at(x,0.,-688.)
  g.warp(start_pos.x,start_pos.z,0.)
  await frames(3)
  g.yaw=0.
  g.motion=Vector3.ZERO
  var axis=Vector2(k.R.x,k.R.z)
  var q=k.coords(g.player.position.x,g.player.position.z)
  for i in 2200:
   if q.y>=-490.:break
   g.walking(1./60.,axis,true)
   q=k.coords(g.player.position.x,g.player.position.z)
  if q.y< -490.:mt.append([x,q])
 check(mt.is_empty(),"MTR ramp 198m",mt)
 var cuts=preload("res://scripts/hkia_t1/kai_blocks.gd").ROAD_CUTS
 var adjusted=0
 var removed=0
 for row in g.bank.json_file("res://world/kai_blocks.hkd")[0]:
  var key=Vector2i(roundi(row[0]*100.),roundi(row[1]*100.))
  if not cuts.has(key):continue
  if cuts[key]==Vector2.ZERO:removed+=1
  else:adjusted+=1
 check(adjusted==41 and removed==38,"infill plan cuts keyed by cm",[adjusted,removed,k.get_meta("kai_infill")])
 var miss=[]
 for gate in g.city.main_gates.values():
  for row in gate:
   if g.city.airport_lots.has(row[0]):miss.append(row[0])
 for block in g.city.buildings.values():
  for row in block.get("b",[]):
   if g.city.airport_polygon(row[6]):miss.append(row[5])
 check(miss.is_empty(),"remaining lots or doors inside airport",[miss.size(),miss.slice(0,4)])
 var leaks=[]
 var checked=0
 for point in [Vector2(-386.7,-628.2),Vector2(-303.3,-616.8)]:
  var ref=k.at(point.x,.0,point.y)
  var ix=Vector2i((Vector2(ref.x,ref.z)/56.).floor())
  var sample=PackedFloat32Array([1.,.0,.0,ref.x,.0,1.,.0,43.,.0,.0,1.,ref.z])
  if not g.city.trim_detail(sample,12,ix).is_empty():leaks.append(point)
  checked+=1
 check(leaks.is_empty(),"detached rooftop transforms "+str(checked),leaks)

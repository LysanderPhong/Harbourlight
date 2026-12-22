# Run with a separate test profile from the repository root:
# godot --headless --path game --script <absolute path to this file> -- --walk-audit --quality=2
extends SceneTree

var g
var a
var failed=0

func check(ok:bool,label:String,detail=null):
 if not ok:failed+=1
 print("PASS " if ok else "FAIL ",label," ",detail if detail!=null else "")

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
 g.set_physics_process(false)
 g.set_process(false)
 var e=g.explore
 e.suites.arrive(g,24)
 for i in 3:await physics_frame
 e.request_entry()
 for i in 60:
  if e.crossing<=.0:break
  e.at_door(1./60.)
 for i in 3:await physics_frame
 a=e.interior
 check(e.current==7 and is_instance_valid(a) and a.trace_layout=="metro_air","Airport station")
 if not failed:
  check_terminal()
  check_west_apron()
  check_gear_and_tips()
  check_boarding()
  check_t2()
  check_satellite()
  check_apron_routes()
  check_cabin_clearance()
  check_harbour_slots()
  check_kai_tak()
  var flights=preload("res://scripts/flights.gd")
  for code in ["CZ","CA"]:
   var rows=a.schedule.filter(func(row):return row[1].begins_with(code+" "))
   var mismatched=rows.filter(func(row):
    var expected=2 if code=="CZ" else (6 if row[1]=="CA 9747" or row[6]=="KAI" else 1)
    return a.stands.carrier(row)!=flights.paint(code) or a.stands.model_id(row)!=expected)
   check(not rows.is_empty() and mismatched.is_empty(),code+" fleet",[rows.size(),mismatched.size()])
  var img=Image.new()
  check(img.load_svg_from_string(FileAccess.get_file_as_string("res://art/livery_titles/CZ_wordmark.svg.hkd"))==OK and img.get_size()==Vector2i(841,284),"CZ atlas source")
 print("AIRPORT CHECK failures=",failed)
 g.shutdown()
 if failed:quit(1)

func check_harbour_slots():
 var point=Vector3(-838.,1.65,1016.)
 var sky=preload("res://scripts/hkia_t1/harbour_traffic.gd").new()
 root.add_child(sky)
 sky.setup(g.bank)
 var worst=.0
 var gap=INF
 var floor_y=INF
 for t in range(1,3601,2):
  sky.update(point,float(t),false)
  var nearest=INF
  for i in sky.fleet.size():
   var jet=sky.fleet[i]
   if not jet.visible:continue
   nearest=minf(nearest,point.distance_to(jet.position))
   for j in i:
    var other=sky.fleet[j]
    if other.visible:gap=minf(gap,other.position.distance_to(jet.position))
  worst=maxf(worst,nearest)
  sky.update(point,float(t),true)
  for jet in sky.fleet:
   if jet.visible:floor_y=minf(floor_y,jet.position.y)
 var before=sky.epoch
 sky.update(point,.0,true)
 check(sky.epoch==before,"no schedule rewind on forced refresh")
 check(worst<2200.,"Central traffic coverage, one hour",worst)
 check(gap>1100.,"opposing traffic separation",gap)
 check(floor_y>=1360. and is_finite(floor_y),"protected cruise levels",floor_y)
 sky.free()

func check_terminal():

 var coverage=0
 var miss=0
 var bad=0
 var rail=g.explore.rail
 var old=rail.time
 var samples=0
 for gate in a.door_wings:
  coverage+=gate.candidates.size()
 for guest in a.attendants:
  for t in guest.lengths:
   for u in [t,t+.01,t-.01,t+guest.loop]:
    var d=fposmod(u,guest.loop)
    var i=0
    while i<guest.lengths.size()-1 and guest.lengths[i]<d:i+=1
    var prev=.0 if i==0 else guest.lengths[i-1]
    var q=guest.route[i].lerp(guest.route[(i+1)%guest.route.size()],(d-prev)/maxf(.001,guest.lengths[i]-prev))
    if not q.is_equal_approx(a.interpolate_guest(guest,u)):bad+=1
    samples+=1
 check(bad==0,"path samples",[samples,bad])
 check(a.attendants.size()>=267 and g.explore.occupants.size()>=294,"all guests")
 check(coverage<a.door_wings.size()*a.attendants.size(),"bounded door tests",[coverage,a.door_wings.size()*a.attendants.size()])
 for pos in [Vector2(45,0),Vector2(96,30),Vector2(-380,0),Vector2(0,0)]:
  a.land(pos,a.h,.0)
  a.tick(.016)
  for i in 140:
   g.clocked(1./60.)
   if i%7:continue
   for gate in a.door_wings:
    for guest in a.attendants:
     var rel=guest.actor.position-gate.at
     if absf(rel.y)<1.66 and absf(rel.z)<1.384 and absf(rel.x)<gate.w*.67 and not gate.candidates.has(guest):miss+=1
 check(miss==0,"gate candidate omissions",miss)
 check(not is_equal_approx(old,rail.time),"rail advances",[old,rail.time])
 var opened=0
 for gate in a.door_wings:
  a.handle_gates(gate.at,1.)
  if gate.u==1. and gate.leaves[0].scale.x<.05:opened+=1
 check(opened==a.door_wings.size(),"opens on player",opened)

func check_west_apron():
 var field=a.apron
 var paint=field.west_paint
 check(paint==g.city.airport.west_paint,"shared west paint")
 var sky=g.air
 var saved=[sky.clock_id,sky.weather]
 for hour in 4:
  sky.set_time(hour)
  check(paint.get_shader_parameter("sky_tex")==sky.sky_mat.get_shader_parameter("panorama"),"aircraft panorama "+str(hour))
  check(paint.get_shader_parameter("solar").is_equal_approx(sky.sun.global_basis.z.normalized()),"aircraft sun "+str(hour))
  check(is_equal_approx(paint.get_shader_parameter("night"),sky.night),"aircraft night "+str(hour))
  if hour==1:check(paint.get_shader_parameter("mountain_sky")!=null and paint.get_shader_parameter("amber")==1.,"aircraft sunset")
  else:check(paint.get_shader_parameter("amber")==.0,"sunset reset "+str(hour))
 sky.set_weather(2)
 check(paint.get_shader_parameter("showers")==1.,"wet sky on airframes")
 sky.set_time(saved[0])
 sky.set_weather(saved[1])
 var bounds={"b744":Vector3(64.44,19.41,70.67),"a343":Vector3(60.3,16.91,63.66),"a388":Vector3(79.75,24.09,72.73)}
 var ids={}
 var count=0
 var clear=true
 for pair in field.planes:
  var plane=pair[0]
  if not plane.has_meta("airframe_label"):continue
  var id=roundi(plane.get_instance_shader_parameter("scheme_id"))
  ids[id]=true
  count+=1
  for lod in 3:
   var mesh=field.bank.model(pair[1]+"_"+str(lod))
   var box=mesh.get_aabb()
   var size_ok=not bounds.has(pair[1]) or box.size.distance_to(bounds[pair[1]])<.075
   check(size_ok and absf(box.position.y)<.05,"west dimensions "+str([id,lod]),box.size)
   if lod!=0:continue
   var world_box=plane.transform*box
   for other in field.planes:
    if other[0]==plane or not other[0].visible:continue
    if world_box.intersects(other[0].transform*other[0].get_aabb()):clear=false
  if count==1:
   for key in ["mahan","alliance","heritage","ocean","EK_calligraphy","emblems"]:
    check(plane.material_override.get_shader_parameter(key)!=null,"west artwork "+key)
 check(count==11 and ids.size()==11 and not ids.has(0),"west schemes",ids.keys())
 check(clear,"west parking clearance")

func check_boarding():
 var old=a.flight_pick
 var desk=preload("res://scripts/airport_board.gd").new()
 desk._mode=desk.LIVERIES
 desk._sort_rows(a.schedule,old)
 var painted={}
 for n in desk._order:painted[a.schedule[n][1]]=true
 check(painted.size()==desk._order.size(),"unique liveries")
 for code in a.stands.EDITIONS:check(painted.has(code),"scheduled livery "+code)
 var extra=["CI 9813","CI 9165","LH 9341","LX 9340","NH 9380","EY 9380","EY 9789"]
 for row in a.schedule:
  var expected_paint=a.stands.EDITIONS.has(row[1]) or row[1] in extra or (row[6]=="KAI" and row[15] not in [0,7,11,12,15,16,19,23])
  check(painted.has(row[1])==expected_paint,"livery filter "+row[1])
  var types=["A350-900","B777-300ER","A330-300","B787-9","A320neo","A321neo","747-400","A340-300","A380-800"]
  check(a.stands.aircraft_label(row).get_slice(" · ",0)==types[a.stands.model_id(row)],"board type "+row[1])
 desk._mode=5
 desk._sort_rows(a.schedule,old)
 var numbers=[]
 for n in desk._order:numbers.append(a.schedule[n][1])
 var returns=g.city.kai_tak.departures.rows
 var slots={}
 check(numbers.size()==24 and returns.size()==24,"Kai Tak timetable",numbers)
 for idx in desk._order:
  var r=a.schedule[idx]
  var back=returns[r[15]]
  var slot=r[15]
  check(not slots.has(slot) and numbers.count(r[1])==1,"Kai pair "+r[1],slot)
  slots[slot]=true
  check(back[1].left(2)==r[1].left(2) and r[10]==back[10] and r.slice(12)==back.slice(12) and back[6]=="HKG","return equipment "+r[1])
  a.choose(idx)
  var st=a.stands
  check(st.assigned.has(idx) and st.exits.has(st.assigned[idx][0]) and st.model_id(r)==back[12],"assigned "+r[1],r[4])
  var outbound=preload("res://scripts/hkia_t1/kai_outbound.gd").new()
  var plan=outbound.plan(slot,a.trip.LEVER[r[12]])
  var turn=outbound.push(outbound.duration)
  check(plan[0].distance_to(turn[0])<.01 and turn[1].dot(plan[0].direction_to(plan[1]))>.999,"push continuity "+back[4])
 check(slots.size()==24,"all Kai stands")
 desk._mode=desk.FLEET
 desk._sort_rows(a.schedule,old)
 check(desk._order.size()==22,"featured timetable",desk._order.size())
 for index in desk._order:
  var row=a.schedule[index]
  var st=a.stands
  var id=st.scheme(row)
  a.choose(index)
  var assigned=st.assigned.get(index,[])
  var contact=not assigned.is_empty() and st.exits.has(assigned[0])
  check(contact,"contact stand "+row[1])
  if not contact:continue
  var expected=[-1,6,6,6,7,7,7,7,8,8,8,3][id]
  check(st.model_id(row)==expected,"flight type "+row[1])
  var jet=assigned[1]
  check(roundi(jet.get_instance_shader_parameter("scheme_id"))==id,"airframe "+row[1])
  if id not in [1,8] or row[6]=="KAI":continue
  st.board(a,row[4])
  var c=st.cabin
  var prev=.0
  var passed=true
  for i in c.Upper.N:
   var z=c.Upper.START+(i+.5)*c.Upper.RUN
   var q=c.transform*(c.origin+Vector3(0,prev,z))
   var level=c.level(q)-c.transform.origin.y-c.drop
   passed=passed and level>prev and level-prev<.18
   prev=level
  check(passed and is_equal_approx(prev,c.deck_rise()),"stairs "+row[1])
  st.close(a)
 a.choose(old)

func check_t2():
 var old=a.flight_pick
 var outside=g.city.airport.ground_routes
 var remote=a.schedule.filter(func(r):return int(r[4])>=511)
 check(remote.size()==18,"retained coach services",remote.size())
 for i in 4:
  var code=str(301+i)
  var id=["UO 522","UO 598","UO 716","UO 822"][i]
  var idx=a.schedule.find_custom(func(r):return r[1]==id)
  check(idx>=0 and a.schedule[idx][4]==code and a.schedule[idx][9]=="T2","T2 roster "+code)
  check(outside.schedule.any(func(r):return r[1]==id and r[4]==code),"airfield roster "+code)
  if idx<0:continue
  a.choose(idx)
  check(a.goal_station()==1 and a.stands.model_id(a.traveller())==5,"APM and A321neo "+code)
  check(a.gate_at.has(code) and a.stands.exits.has(code),"T2 contact "+code)
  if not a.gate_at.has(code):continue
  a.land(a.check_spot(idx),a.h,0.)
  a.interact()
  check(a.ticket==idx,"T2 check-in "+code)
  a.land(Vector2(-318.,2.17),a.h,0.)
  a.interact()
  check(a.screened,"T2 screening "+code)
  a.land(a.gate_at[code]+Vector2.LEFT*2.16,a.h,-PI*.5)
  a.tick(.016)
  check(a.terminal_zone()=="scan"+code,"gate reader "+code)
  a.interact()
  check(a.terminal_zone()=="takeoff","T2 cabin "+code)
  a.action()
 a.choose(old)

func check_satellite():
 var old=a.flight_pick
 var field=g.city.airport.ground_routes
 var served={}
 var types={}
 for row in a.schedule:
  var n=int(row[4])
  if not a.Satellite.has_gate(n):continue
  var type=a.stands.model_id(row)
  if row[9]=="T2" and type in [4,5]:served[row[4]]=row
  types[type]=true
 check(served.size()==48 and types.size()==2,"satellite timetable",served.size())
 check(field.contact.size()==52,"T2 exterior stands",field.contact.size())
 var aligned=0
 for code in served:
  if not (a.extra_ports.has(code) and field.contact.has(code) and a.gate_at.has(code)):continue
  var tf=a.extra_ports[code]
  tf.origin.z-=a.MID
  var pose=a.stands.stand(tf,a.stands.model_id(served[code]))
  if pose.origin.distance_to(field.contact[code].position)<.01 and pose.basis.z.dot(field.contact[code].basis.z)>.999:aligned+=1
 check(aligned==48,"aligned satellite aircraft",aligned)
 for n in [305,322,335,352]:
  var code=str(n)
  if not served.has(code):continue
  a.choose(a.schedule.find(served[code]))
  var dir=a.Satellite.side(n)
  a.land(a.gate_at[code]-Vector2(dir*1.92,0.),a.h,-dir*PI*.5)
  a.tick(.016)
  check(a.goal_station()==5 and a.terminal_zone()=="scan"+code,"satellite reader "+code)
  a.interact()
  check(a.terminal_zone()=="takeoff","satellite boarding "+code)
  a.action()
 for i in 4:
  var port=a.extra_ports[str(301+i)]
  check(absf(a.height_at(port*Vector3(.0,.0,-.25))-a.h)<.01,"fixed pier seam "+str(301+i))
 a.choose(old)

func check_apron_routes():
 var tr=preload("res://scripts/hkia_t1/harbour_flight.gd").new()
 var field=g.city.airport.ground_routes
 var inv=tr.field.affine_inverse()
 var obstacles=[]
 for k in field.contact:
  var plane=field.contact[k]
  var center=plane.transform*Vector3(0,0,21.)
  obstacles.append(Vector2(center.x,center.z))
 var total=0
 var closest=INF
 var wing=INF
 var hot=Vector3.ZERO
 for k in field.contact:
  var row=a.schedule[a.schedule.find_custom(func(r):return r[4]==k)]
  tr.gate=k
  tr.flight_no=row[1]
  tr.model=a.stands.model_id(row)
  tr.plan(field.contact[k].transform)
  var sep=INF
  var wall=INF
  var side_slip=.0
  var end=tr._wheel_frame(tr._taxi_len)
  var seam=(end[0]+end[1]*tr.LEVER[tr.model]).distance_to(tr.local_air(tr.TAKEOFF_START_X,0.,806.31))
  for j in range(2,int(tr._taxi_len)-2,4):
   var wheel=tr._wheel_frame(j)
   var move=tr._wheel_frame(j+1.)[0]-tr._wheel_frame(j-1.)[0]
   side_slip=maxf(side_slip,absf(move.dot(wheel[1].cross(Vector3.UP))))
   var axle=inv*wheel[0]
   if axle.z>600. or (axle.x> -154. and axle.x<2140.):continue
   for h in obstacles:sep=minf(sep,Vector2(axle.x,axle.z).distance_to(h))
  check(side_slip<.05 and seam<.03,"wheel tracking "+k,[side_slip,seam])
  for j in range(0,int(tr.taxi.get_baked_length()),6):
   var q=inv*tr.taxi.sample_baked(j,true)
   if q.z>600.:break
   if q.x> -154. and q.x<2140.:continue
   var here=Vector2(q.x,q.z)
   total+=1
   for h in obstacles:sep=minf(sep,here.distance_to(h))
   for b in [Rect2(2531.,-338.,38.,676.),Rect2(3031.,-338.,38.,676.),Rect2(2569.,-12.,462.,24.),Rect2(-547.,-466.,39.,318.)]:
    var d=here.distance_to(here.clamp(b.position,b.end))
    if d<wing:hot=q
    wall=minf(wall,d)
    wing=minf(wing,d)
  closest=minf(closest,sep)
  check(sep>54. and wall>33.,"taxi "+k,[sep,wall])
 print("TAXI AUDIT ",total," min ",closest," shell ",wing," at ",hot)
 for m in 9:
  tr.model=m
  tr._plan_takeoff()
  tr.cruise=tr.take+tr._to_T
  check_runway_time(tr,m)

func check_runway_time(tr,m):
 # Numerically integrate thrust up to the same physical runway end.
 var elapsed=0.
 var remaining=tr.TAKEOFF_START_X-tr.RUNWAY_END_X
 var vel=tr.TAXI_TO_V
 var rotate=-1.
 var lift=-1.
 while remaining>.0 and elapsed<100.:
  var step=.002
  if rotate<0. and vel>=tr.TO_VR[m]:rotate=elapsed
  if lift<0. and rotate>=0. and elapsed>=rotate+tr.TO_ROT[m]*.66:lift=elapsed
  var delta=tr.TO_ACC[m]*step*(.5 if lift>=.0 else smoothstep(0.,tr.SPOOL_RAMP,elapsed+step*.5))
  remaining-=(vel+delta*.5)*step
  vel+=delta
  elapsed+=step
 check(absf(tr.cruise-tr.take-elapsed)<.008 and absf(tr.liftoff_at-tr.take-lift)<.006 and absf(tr.rotate_at-tr.take-rotate)<.004,"integrated runway end, lift and rotation "+str(m),[elapsed,tr.cruise-tr.take])

func check_cabin_clearance():
 var old=a.flight_pick
 for number in ["CI 9165","NH 9380","UO 522","CX 105","MU 766","CA 794","LH 9341","HX 606","EY 9789"]:
  var idx=a.schedule.find_custom(func(row):return row[1]==number)
  if idx<0:
   check(false,"missing flight "+number)
   continue
  a.choose(idx)
  a.stands.board(a,a.traveller()[4])
  var c=a.stands.cabin
  var leaf=c.get_node_or_null("OpenL1")
  check(is_instance_valid(leaf) and leaf.position.z<16.5,"open bridge leaf "+number)
  # On twin decks the fixed end of a jetway is above the upper floor.
  # Walk the whole ramp, including the first centimetres of the joint.
  var ramp_ok=true
  for j in 161:
   var z=j*.1
   var feet=Vector3(0.,.033+c.drop*minf(1.,z/15.5),z)
   var lens=c.inverse*c.camera_fit(c.transform*(feet+Vector3(.0,1.65,.14)),c.transform*feet)
   if lens.distance_to(feet+Vector3(.0,1.65,.14))>.08:ramp_ok=false
  check(ramp_ok,"fixed bridge stays on lower route "+number)
  var sill=Vector3(-2.77 if c.is_widebody() else -1.8,1.505,.0)
  var back=sill+Vector3(-2.68,.126,.31)
  check(c.trim_lens(sill,back).distance_to(back)<.01,"clear camera arm across L1 "+number)
  # The ceiling is a separate visual mesh, outside the box sweep above.
  var cove=c.get_node_or_null("CurvedCove")
  var open_header=is_instance_valid(cove)
  if open_header:
   for vertex in cove.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
    var v=vertex-c.origin
    if v.x< -1. and v.y<1.91 and v.z<.86:
     open_header=false
     break
  check(open_header,"L1 cove clears eye height "+number)
  var eye=Vector3(0.,1.36,.0)
  var side=c.trim_lens(eye,eye+Vector3.RIGHT*3.6)
  check(side.x>1. and side.x<2.83,"R1 wall "+number,side.x)
  var valid=true
  for point in [Vector3(1.13 if c.is_widebody() else .0,1.53,14.18),Vector3(1.09,c.deck_rise()+1.53,9.) if c.twin() else Vector3(.0,1.53,.0)]:
   for i in 72:
    var arm=Basis(Vector3.UP,TAU*i/36.)*Basis(Vector3.RIGHT,.86*cos(i*.31))*Vector3(0,0,2.87)
    var pos=c.trim_lens(point,point+arm)
    for box in c.lens_rows.get(floori(pos.z),[]):
     if box.grow(-.094).has_point(pos):valid=false
  check(valid,"camera sweep "+number)
  var model=c.model
  a.stands.close(a)
  var steps=preload("res://scripts/hkia_t1/mobile_steps.gd").new()
  steps.link(a,"remote",Transform3D(Basis.IDENTITY,Vector3(0.,-14.262,0.)),model)
  var panel=steps.get_node("OpenL1")
  var envelope=panel.transform*panel.get_aabb()
  check(envelope.end.z<16.22 and envelope.end.x<steps.LIMITS[model] and envelope.position.y>steps.drop,"mobile leaf clear "+number,envelope.end)
  var height=steps.level(steps.transform*Vector3(0.,0.,17.))
  check(absf(height+14.262-steps.drop)<.01,"mobile sill "+number)
  steps.free()
 a.choose(old)

# World-space planar separation of conservative rectangles. The rectangle
# includes both tips and the full tail, even in the two tightest turns.
func check_kai_tak():
 var field=g.city.kai_tak
 var tile=g.bank.mesh_from("res://world/territory/b1108.hkm")
 for j in tile.get_surface_count():
  var ar=tile.surface_get_arrays(j)
  var invalid=0
  for n in ar[Mesh.ARRAY_INDEX]:
   if ar[Mesh.ARRAY_VERTEX][n].y>296.5:invalid+=1
  check(invalid==0,"Sha Tin hillside "+tile.surface_get_name(j),invalid)
 for m in 9:
  var test_jet=MeshInstance3D.new()
  test_jet.mesh=g.bank.model(a.stands.KEYS[m]+"_0")
  var panel=preload("res://scripts/hkia_t1/spoiler_panels.gd").mount(test_jet,m)
  check(panel!=null and panel.mesh.get_aabb().size.x>15.,"spoiler panels "+str(m))
  test_jet.free()
 var sim=load("res://scripts/hkia_t1/harbour_flight.gd").new()
 var gear=preload("res://scripts/hkia_t1/gear_detail.gd")
 for row in field.departures.rows:
  var k=row[15]
  sim.model=row[12]
  var arm=sim.LEVER[sim.model]
  var op=preload("res://scripts/hkia_t1/kai_outbound.gd").new()
  sim.outbound_kai=op
  op.bake(op.plan(k,arm),sim.taxi)
  sim._taxi_len=sim.taxi.get_baked_length()
  sim._build_track()
  var outside=0
  for j in range(-100,ceili(sim._taxi_len)):
   var frame=op.push((100.+j)*op.duration/100.) if j<0 else sim._wheel_frame(j)
   var main=frame[0]
   var front=main+frame[1]*(arm-gear.FRONT[sim.model])
   var across=frame[1].cross(Vector3.UP)*gear.TRACK[sim.model]
   for pt in [front,main+across,main-across]:
    var q=field.coords(pt.x,pt.z)
    if not field.site(q) or q.x< -520. or (q.x>832. and q.y< -115.):outside+=1
  check(outside==0,"Kai wheel footprint "+row[4],outside)
 check(g.city.checker_sites.size()==13,"Checkerboard Hill footprints",g.city.checker_sites.size())
 # Compare a conservative canopy envelope with the 13 glide plane.
 # Include wing sweep across the bend plus 12 m vertical bank allowance.
 var stand_count=0
 var in_lane=0
 var clearance=INF
 for node in field.get_children():
  if not node is MultiMeshInstance3D or node.multimesh.mesh!=g.bank.model("treetop"):continue
  var mm=node.multimesh
  var trees=g.city.region.woods.sources["kai"+str(node.get_instance_id())][1]
  stand_count+=mm.instance_count
  for n in range(0,trees.size(),16):
   var pos=Vector3(trees[n+3],trees[n+7],trees[n+11])
   var c=field.at(-field.EXIT)+field.R*field.RADIUS
   var rel=pos-c
   var theta=clampf(atan2(-rel.dot(field.D),-rel.dot(field.R)),.0,field.TURN)
   var at=field.bend(theta)
   var longitudinal=(at-pos).dot(field.D.rotated(Vector3.UP,theta))
   var distance=field.EXIT+field.FLARE+theta*field.RADIUS+longitudinal
   if absf((at-pos).dot(field.R.rotated(Vector3.UP,theta)))>54.:continue
   in_lane+=1
   var gap=field.THR.y+.052408*distance-pos.y-trees[n+5]*1.45-12.*smoothstep(.0,.35,theta)
   clearance=minf(clearance,gap)
 check(stand_count>9000 and in_lane>0 and clearance>2.,"13 tree clearance",[stand_count,in_lane,clearance])
 field.traffic(field.THR,57.,true)
 check(field.jets.size()==24 and not field.outbound.visible and not field.jets.back().visible,"Kai Tak arrival clearance")
 var rects=[]
 for i in field.jets.size()-1:
  var plane=field.jets[i]
  var bounds=plane.get_aabb()
  rects.append([plane.transform*bounds.get_center(),bounds.size*.5])
 for pair in [[1,37.11],[6,33.35],[7,32.55],[0,33.29],[2,31.55]]:
  var mesh=g.bank.model(a.stands.KEYS[pair[0]]+"_0")
  var hull=mesh.get_aabb()
  var size=hull.size*.5
  var gap=INF
  var start=1750.
  var length0=field.taxi_length(start,pair[1])
  for i in range(ceili(length0)+1):
   var pose=field.taxi_sample(minf(i,length0),start,pair[1])
   var basis=Basis.looking_at(pose[1],Vector3.UP)
   var center=pose[0]+basis*hull.get_center()
   for parked in rects:
    var delta=parked[0]-center
    if delta.length_squared()>180.*180.:continue
    var dist=-INF
    for axis in [field.D,field.R,basis.x,basis.z]:
     var own=absf(axis.dot(basis.x))*size.x+absf(axis.dot(basis.z))*size.z
     var other=absf(axis.dot(field.D))*parked[1].x+absf(axis.dot(field.R))*parked[1].z
     dist=maxf(dist,absf(delta.dot(axis))-own-other)
    gap=minf(gap,dist)
  check(gap>3. and is_finite(gap),"Kai taxi separation "+str(pair[0]),gap)
 field.traffic(field.THR,57.,false)
 check(field.outbound.visible and field.jets.back().visible,"Kai Tak runway released")

func check_gear_and_tips():
 # Inspect indexed faces only. Unused source vertices survive a mesh upgrade.
 for model in ["a20n","a21n","b744","a388"]:
  for tier in 3:
   var key=model+"_"+str(tier)
   var mesh=g.bank.model(key).surface_get_arrays(0)
   var points=mesh[Mesh.ARRAY_VERTEX]
   var tags=mesh[Mesh.ARRAY_TEX_UV2]
   var coords=mesh[Mesh.ARRAY_TEX_UV]
   var stray=0
   var panels=0
   var tyres=0
   var start=INF
   var finish=-INF
   var small=model in ["a20n","a21n"]
   for i in mesh[Mesh.ARRAY_INDEX]:
    var v=points[i]
    var part=roundi(tags[i].x)
    if small:
     if part==2 and v.y<.78 and absf(v.z-17.71)<.17:stray+=1
     if part==12 and coords[i].x< -2. and coords[i].x> -4.:panels+=1
     if part==13:tyres+=1
    elif part==3 and v.y>(8.055 if model=="b744" else 8.89):
     start=minf(start,v.z)
     finish=maxf(finish,v.z)
   if small:
    check(stray==0 and panels>0 and tyres>0,key+" folding gear",[stray,panels,tyres])
   else:
    var target=1.24 if model=="b744" else .37
    check(absf(finish-start-target)<.1,key+" tip chord",finish-start)

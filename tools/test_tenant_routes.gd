extends SceneTree
# In-engine smoke test. The same front IDs and movement code are used in play.
var g
var passed=0
var failures=0

func _initialize():call_deferred("run")
func check(value:bool,what:String):
 if value:passed+=1
 else:
  failures+=1
  print("FAIL ",what," @ ",g.player.position)

func walk_to(target:Vector3):
 g.yaw=.0
 var still=0
 for i in 1500:
  var before=g.player.position
  var d=target-before
  d.y=0.
  if d.length()<.132:break
  g.walking(1./60.,Vector2(d.x,d.z).normalized(),true)
  if before.distance_to(g.player.position)<.0004:still+=1
  else:still=0
  if still>45:break
 g.motion=Vector3.ZERO
 var distance=target-g.player.position
 distance.y=.0
 return distance.length()<.151

func run():
 seed(431617)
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
 for link in [[1813.812,-9667.697,1837.449,-9703.165],[1825.826,-9665.172,1846.918,-9693.620]]:
  g.warp(link[0],link[1],.0)
  await physics_frame
  await physics_frame
  check(walk_to(g.city.grounded(link[2],link[3])),"Sha Tin outbound")
  check(walk_to(g.city.grounded(link[0],link[1])),"Sha Tin return")
 for tag in [1467369753,500446311,157655584,1298784947,25589595]:
  e.door=g.city.accessible[tag]
  e.name_door()
  e.enter(int(e.door[3]),e.show_door)
  await physics_frame
  await physics_frame
  if tag==25589595:
   var l=e.interior
   check(l.floors==88,"IFC 88 floors")
   for floor_number in range(1,l.floors+1):
    check(l.tenant_at(floor_number) in [0,1,2],"directory "+str(floor_number))
   l.summon(0)
   for i in 150:l.tick(1./60.)
   g.player.position=e.ORIGIN+Vector3(l.lifts[0].x,.033,l.bank_z-1.42)
   e.interact()
   check(g.panel=="lift","IFC call")
   g.hud.choice=65
   g.hud.keyboard(KEY_RIGHT)
   g.hud.keyboard(KEY_ENTER)
   for i in 280:
    if e.interior!=l:break
    l.tick(1./60.)
   await physics_frame
   check(e.suites.upper_floor and e.upper_number==67,"67F")
   if e.suites.upper_floor:e.suites.lift(e)
  elif is_instance_valid(e.interior) and e.interior.has_method("lift_zone"):
   var levels=e.interior.level_count
   print("MALL ",tag," ",levels)
   for j in levels:
    var a=e.interior
    var on_floor=str(tag)+" "+str(j)
    check(a.level==j,"arrive "+on_floor)
    var lane=(a.width-4.28)*.62
    var st=a.stalls[0]
    for p in [Vector3(-lane,0.,a.start.z),Vector3(-lane,0.,st.centre.z),st.centre]:
     check(walk_to(e.ORIGIN+p),"shop aisle "+on_floor)
    g.f_key()
    check(a.open_shop==0,"visit "+on_floor)
    if a.open_shop==0:
     e.interact()
     check(e.souvenirs.has(a.stamp_key(0)),"stamp "+on_floor)
    if e.current<0:break
    for p in [Vector3(-lane,0.,st.centre.z),Vector3(-lane,0.,a.start.z),a.start]:
     check(walk_to(e.ORIGIN+p),"lift aisle "+on_floor)
    if levels>1:
     check(a.lift_zone(),"lift "+on_floor)
     if not a.lift_zone():break
     e.interact()
     await physics_frame
     await physics_frame
   check(e.market_level==0,"round trip "+str(tag))
  else:check(false,"wrong routing "+str(tag))
  if e.current>=0:e.leave(false)
  await physics_frame
  await physics_frame
 await estate_routes(e)
 await park_routes()
 print("TENANT ROUTES ",passed," passed ",failures," failed")
 quit(1 if failures else 0)

func estate_routes(e):
 var base=preload("res://scripts/yuen_park.gd").BASE
 var entrance=[Vector2(78,15),Vector2(78,24),Vector2(82.4,29.1)]
 var spurs=[
  [Vector2(45.6,28),Vector2(51.1,28)],
  entrance+[Vector2(88,28),Vector2(92.7,28)],
  entrance+[Vector2(83,38),Vector2(76,46),Vector2(77,54),Vector2(78,61),Vector2(79,61)],
  entrance+[Vector2(83,38),Vector2(76,46),Vector2(94,47),Vector2(107,52),Vector2(110,60),Vector2(111.1,61)]]
 for i in 4:
  var path=spurs[i]
  var start=path.front()+base
  g.warp(start.x,start.y,0.)
  await physics_frame
  await physics_frame
  for v in path:
   var p=base+v
   check(walk_to(g.city.grounded(p.x,p.y)),"front path "+str(i)+" "+str(v))
  var tag=e.Estate.FIRST+i
  for level in range(2,e.Estate.BLOCKS[i][2]+1):
   e.probe(g.player.position,true)
   check(e.door!=null and int(e.door[5])==tag,"home door "+str(tag))
   if e.door==null or int(e.door[5])!=tag:break
   if level>2:g.f_key()
   check(e.estate_level==level,"floor selector "+str(level))
   e.interact()
   await physics_frame
   await physics_frame
   if not is_instance_valid(e.interior):
    check(false,"apartment entry")
    break
   var r=e.interior
   check(r.floor_no==level and r.tower==i and r.plan==(i+level)%2,"unit "+str(tag)+" "+str(level))
   check(walk_to(e.ORIGIN+Vector3(.57,0.,r.sit_z)),"lounge")
   g.f_key()
   check(r.cycle==1,"change channel")
   check(walk_to(e.ORIGIN+Vector3(.57,0.,-3.665)),"balcony")
   g.f_key()
   check(r.watered,"watering")
   check(walk_to(e.ORIGIN+Vector3(.57,0.,3.24)),"front hall")
   e.interact()
   await physics_frame
   await physics_frame
   check(e.current<0,"return to court")
  path.reverse()
  for v in path:
   var p=base+v
   check(walk_to(g.city.grounded(p.x,p.y)),"return path "+str(i)+" "+str(v))

func park_routes():
 # Use the actual streamed lot and its neighbours so a regression can catch
 # both leftover shells and misplaced benches on the public paths.
 g.visit(23)
 await physics_frame
 await physics_frame
 check(g.cars.can_fit(g.player.position,.32),"map landing")
 var cell=Vector2i(-83,-93)
 var park=g.scenery.groups[cell].get_node_or_null("TerraceGardens")
 check(park!=null,"stream public gardens")
 if not park:return
 var paths=[]
 for row in park.route:
  if row[0]==row[1]:continue
  if paths.is_empty() or paths[-1][-1]!=row[0]:paths.append([row[0]])
  paths[-1].append(row[1])
 check(paths.size()==7,"park walks")
 for path in paths:
  var start=park.origin+path.front()
  g.warp(start.x,start.y,.0)
  await physics_frame
  await physics_frame
  for direction in 2:
   var reached=true
   for local in path:
    var p=park.origin+local
    if not walk_to(g.city.grounded(p.x,p.y)):
     reached=false
     print("Blocked at ",p)
     break
   check(reached,"park path "+str(start)+" "+str(direction))
   path.reverse()

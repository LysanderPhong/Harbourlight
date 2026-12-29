extends SceneTree
# godot --headless --path game --script <path-to-tools>/test_residential.gd -- --small --quality=2
# Use an isolated Godot user profile. Test actual street geometry, the player
# capsule and key handlers without random pedestrian contacts or GPU rendering.
var g
var e
var checks=0
var failed=0
var routes=0
var floors=0
var homes=0
var probes=0
var walked=0.
var gap=0.
var rise=0.
var where=""
var poses={}
var entrances=0

func _initialize():call_deferred("run")
func check(ok,what,more=[]):
 checks+=1
 if not ok:
  print("FAIL ",where," ",what," ",more)
  failed+=1
 return ok

func tap(code,shift=false):
 var key=InputEventKey.new()
 key.keycode=code
 key.shift_pressed=shift
 key.pressed=true
 g._input(key)
 key.pressed=false
 g._input(key)

func here():
 var p=g.player.position
 return Vector2(p.x,p.z)

func walk(target:Vector2,tolerance=.128):
 g.yaw=.0
 var aim=target-here()
 var budget=ceili(aim.length()*20)+62
 for i in budget:
  if aim.length()<tolerance:break
  var prior=g.player.position
  g.walking(1./60.,aim.normalized(),true)
  var step=g.player.position-prior
  if e.current<0:
   if step.length()>.36 or not g.grounded:
    return check(false,"walk discontinuity",[prior,step,g.grounded])
   rise=maxf(rise,absf(step.y))
   walked+=step.length()
  aim=target-here()
 g.motion=Vector3.ZERO
 if aim.length()<tolerance:return true
 var c=g.player.move_and_collide(Vector3(aim.x,.0,aim.y).normalized()*.27,true)
 return check(false,"walk blocked",[target,g.player.position,c.get_collider().get_path() if c and c.get_collider() else null])

# Read the actual paving paths, including bends produced by Curve2D baking.
func paths(garden):
 var result=[]
 for row in garden.route:
  if row[0]==row[1]:continue
  if row[0]==Vector2.ZERO:result.append([Vector2.ZERO])
  result[-1].append(row[1])
 return result

func trim(path,distance):
 while path.size()>1:
  var length=path[-1].distance_to(path[-2])
  if length>distance:
   path[-1]=path[-1].move_toward(path[-2],distance)
   return
  path.pop_back()
  distance-=length

func path_test(site,path,mesh):
 routes+=1
 var ok=true
 for i in range(1,path.size()):
  var a=path[i-1]
  var c=path[i]
  var n=ceili(a.distance_to(c)/.43)
  for k in n:
   var v=a.lerp(c,(k+.5)/n)
   var w=site.centre+v
   var y=g.walk_level(w.x,w.y,g.player.position.y-.082)-.082
   var pt=Vector3(v.x,y,v.y)
   var hit=mesh.intersect_segment(pt+Vector3.UP*1.5,pt-Vector3.UP*1.5)
   probes+=1
   if hit.is_empty():
    if ok:check(false,"pavement missing",[w,y])
    ok=false
    continue
   var dist=absf(y+.082-hit.position.y)
   gap=maxf(gap,dist)
   if not g.city.is_land(w.x,w.y) or g.city.in_shell(Vector3(w.x,y+.082,w.y)) or dist>.14:
    if ok:check(false,"pavement mismatch",[w,y,dist])
    ok=false
  if not walk(site.centre+c):return false
 return ok

func tour(room):
 # Walk through actual openings from the foyer to each activity and back.
 var waypoints=[
  [[.47,3.84,0],[-1.58,3.84,2],[.47,3.84],[.47,.28,4],[-3.48,.28,1],[.47,.28],[.47,-4.6,3],[.47,.28]],
  [[-.28,2.21,2],[-.34,-.62,4],[.78,-.62,1],[-.9,-.62],[-.9,-2.03,5],[-.9,-.62],[-.31,.12]],
  [[.59,2.72,0],[-.52,2.72,2],[.59,1.59],[1.79,1.59,1],[.59,1.59],[.59,-.08,6],[-.48,-.08,4],[.59,-.08]]
 ]
 var anchor=Vector2(e.ORIGIN.x,e.ORIGIN.z)
 for p in waypoints[room.plan]:
  if not walk(anchor+Vector2(p[0],p[1]),.074):return
  if p.size()<3:continue
  var z=room.zone()
  if not check(z==p[2],"room zone",[room.local(),z,p[2]]):continue
  tap(KEY_F)
  room.tick(.1)
  check([room.dim,room.closed,is_instance_valid(room.teacup),room.watered,room.channel==1,room.lowered,room.painting==1][z],"indoor use",[z,room.local()])
  poses[z]=true
 walk(anchor+Vector2(room.start.x,room.start.z))

func door_test(h):
 var f=Vector2.DOWN.rotated(-h.angle)
 var tag=h.entry[5]
 var outward=Vector3(f.x,.0,f.y)
 var space=g.player.get_world_3d().direct_space_state
 for axis in [outward,-outward,outward.cross(Vector3.UP),outward.cross(Vector3.DOWN)]:
  var extent=h.dim.y if absf(axis.dot(outward))>.5 else h.dim.x
  var edge=Vector3(h.at.x,h.base+1.,h.at.y)+axis*extent
  var ray=PhysicsRayQueryParameters3D.create(edge+axis*.44,edge-axis*.44,1,[g.player.get_rid()])
  var hit=space.intersect_ray(ray)
  check(not hit.is_empty() and hit.position.distance_to(edge)<.04,"outside wall",[edge,hit])
 e.probe(g.player.position,true)
 if not check(e.door!=null and e.door[5]==tag and e.poi<0,"door prompt",[g.player.position,e.show_door]):return
 var low=mini(h.floors,2)
 for level in range(low,h.floors+1):
  floors+=1
  check(e.estate_level==level and e.estate_id==tag,"floor number",[level,e.estate_level])
  var y=h.base+(.11 if h.plan==0 else 3.93+(level-2)*h.pitch)
  check(absf(e.estate_window.y-y)<.01 and e.estate_window.y<h.base+h.h,"floor window",[level,e.estate_window,y])
  if level<h.floors:tap(KEY_F)
 if h.floors>1:
  tap(KEY_F)
  check(e.estate_level==2,"floor wrap",e.estate_level)
  for i in h.floors-2:tap(KEY_F)
 var front=g.player.position
 g.yaw=h.angle
 tap(KEY_E)
 for k in 40:
  if e.crossing<=0.:break
  e.at_door(1./60.)
 await physics_frame
 await physics_frame
 if not check(e.current==1 and is_instance_valid(e.interior) and e.interior.get_script().resource_path=="res://scripts/court_home.gd","enter",[e.current,e.room_name,g.panel]):
  if e.current>=0:e.leave()
  return
 var room=e.interior
 check(room.plan==h.plan and room.floor_no==h.floors and room.seed0==tag,"matching residence",[room.plan,room.floor_no])
 check(room.local().distance_to(room.start)<.03,"entry point",room.local())
 tap(KEY_Q)
 check(room.dim,"lights")
 tap(KEY_Q)
 check(not room.dim,"restore lights")
 tour(room)
 tap(KEY_E)
 await process_frame
 await physics_frame
 if not check(e.current<0 and g.player.position.distance_to(front)<.13,"return",[front,g.player.position]):
  if e.current>=0:e.leave()
 else:homes+=1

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
 g.player.collision_mask&=~16
 e=g.explore
 var res=g.scenery.residences
 check(res.sites.size()==13,"site count",res.sites.size())
 var count=0
 for site in res.sites:
  count+=site.homes.size()
  where=site.title
  tap(KEY_M,true)
  var first=site.homes[0]
  var destination=first.door+Vector2.DOWN.rotated(-first.angle)*8.3
  if not check(here().distance_to(destination)<.1 and g.panel=="","Shift+M",[here(),destination]):continue
  # Shift+M uses asynchronous neighbour streaming. Give it one second
  # of simulated ticks to build the site without a forced spread.
  var cell=g.city.cell(site.centre.x,site.centre.y)
  for k in 60:
   if g.scenery.groups.has(cell) and (not g.scenery.pending or g.scenery.pending_cell!=cell):break
   g.scenery.tick(1./60.,g.player.position)
  await physics_frame
  await physics_frame
  var area=g.scenery.groups.get(cell)
  var garden=area.get_node_or_null("Garden_"+str(site.id)) if area else null
  if not check(is_instance_valid(garden),"garden streamed"):continue
  var mesh
  for child in garden.get_children():
   if child is MeshInstance3D and child.material_override==garden.finishers.aggregate:mesh=child.mesh.generate_triangle_mesh()
  var ways=paths(garden)
  if not check(mesh!=null and ways.size()==site.homes.size()+1,"paved paths",ways.size()):continue
  var start_door=first.door+Vector2.DOWN.rotated(-first.angle)*1.3
  if walk(start_door):
   e.probe(g.player.position,true)
   if check(e.door!=null and e.door[5]==first.entry[5],"direct walk from Shift+M",e.show_door):entrances+=1
  var main=ways[0]
  # Don't begin on the public sidewalk where unrelated actors spawn.
  trim(main,1.5)
  main.reverse()
  var entry=site.centre+main[0]
  g.warp(entry.x,entry.y,site.yaw)
  await physics_frame
  await physics_frame
  check(here().distance_to(entry)<.05,"street approach")
  path_test(site,main,mesh)
  for j in site.homes.size():
   var h=site.homes[j]
   where=h.entry[4]
   var path=ways[j+1]
   trim(path,1.15)
   path_test(site,path,mesh)
   await door_test(h)
   path.reverse()
   for p in path:
    if not walk(site.centre+p):break
  print("SITE ",site.title," homes=",homes," failures=",failed)
 tap(KEY_M,true)
 check(res.next_stop==1 and here().distance_to(res.sites[0].centre)<50.,"Shift+M cycle")
 check(entrances==13,"direct entrances",entrances)
 check(poses.size()==7,"action coverage",poses)
 check(count==43 and homes==count and routes==res.sites.size()+count,"coverage",[homes,count,routes])
 print("RESIDENTIAL ",checks," checks ",failed," failed ",homes," homes ",floors," floor prompts ",routes," routes ",probes," paving samples ",walked," m walked, max rise ",rise," m, max gap ",gap," m, actions ",poses)
 quit(int(failed!=0))

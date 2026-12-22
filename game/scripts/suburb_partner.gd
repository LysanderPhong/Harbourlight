extends Node3D
# The sole owner of the currently streamed street. No input or file IO.
const CODES=["TUC","YUL","SHT"]
const Stalls=preload("res://scripts/suburb_partner/street_stalls.gd")
const Errands=preload("res://scripts/suburb_partner/errands.gd")
var press=preload("res://scripts/suburb_partner/press.gd").new()
var caller
const Trip=preload("res://scripts/suburb_partner/day_trip.gd")
var trip
var stall
var anchors={}
var entries={}
var kit
var active=""
var timer=0.
var memory={}
var enabled=false

func setup(g) -> void:
 shutdown()
 var m=g.explore.metro
 var dir=get_script().resource_path.get_base_dir().path_join("suburb_partner")
 for code in CODES:
  if not m.codes.has(code):continue
  var v=m.arrival_point(m.gate_id(int(m.codes[code])))
  anchors[code]=Vector2(roundf(v.x),roundf(v.z))
  entries[code]=load(dir.path_join(code.to_lower()+".gd"))
 for code in Stalls.SITES.keys()+Errands.ROUTES.keys():
  if m.codes.has(code):
   var v=m.arrival_point(m.gate_id(int(m.codes[code])))
   anchors[code]=Vector2(v.x,v.z)
 entries.common=load(dir.path_join("street.gd"))
 enabled=true
 update_area(g,g.player.position,true)

func update_area(g,pos:Vector3,force:bool=false) -> void:
 if not enabled:return
 timer=.24
 var target=""
 for code in anchors:
  var reach=410.
  if code in Errands.ROUTES:reach=56.
  elif code in Stalls.SITES:reach=335. if code in ["LHP","TUM","FAN"] else 165.
  if active==code and not force:reach+=40.
  if anchors[code].distance_squared_to(Vector2(pos.x,pos.z))<reach*reach:
   target=code
   break
 if active==target:return
 clear_area()
 if target=="":return
 active=target
 kit=entries.common.new()
 kit.name="Walk_"+active
 add_child(kit)
 kit.init(g,anchors[active])
 if Stalls.SITES.has(active):
  var m=g.explore.metro
  var gate=m.gate_id(int(m.codes[active]))
  stall=Stalls.new()
  stall.build(kit,g,active,m.arrival_point(gate),m.doors[gate].yaw)
  if active in ["LHP","TUM","FAN"]:
   preload("res://scripts/suburb_partner/outer_walks.gd").new().build(kit,g,active,m.arrival_point(gate),m.doors[gate].yaw)
  if active in Trip.SPOTS:
   trip=Trip.new()
   trip.build(kit,active,m.doors[gate].yaw)
 elif active in Errands.ROUTES:
  var m=g.explore.metro
  var gate=m.gate_id(int(m.codes[active]))
  caller=Errands.new()
  caller.meet(kit,g,active,m.arrival_point(gate),m.doors[gate].yaw)
  press.build(kit,g,active,m.arrival_point(gate),m.doors[gate].yaw)
 else:entries[active].new().build(kit)
 kit.finish()

func clear_area():
 press.leave()
 trip=null
 caller=null
 stall=null
 if is_instance_valid(kit):
  remove_child(kit)
  kit.free()
 kit=null
 active=""

func tick(g,dt:float) -> void:
 if not enabled:return
 timer-=dt
 if timer<=0.:update_area(g,g.player.position)
 if trip:trip.tick(g,dt)
 if stall:stall.tick(g,dt)
 if caller:
  caller.tick(g,dt)
  press.tick(g,dt)
 if kit!=null and not kit.decks.is_empty() and g.explore.current<0 and not g.cars.driving:
  kit.follow(g)

func street_y(x:float,z:float,ref:float,original:float) -> float:
 return kit.height_at(x,z,ref,original) if kit!=null and not kit.decks.is_empty() else original

func nearby(g):
 if not enabled or kit==null or g.explore.current>=0 or g.cars.driving:return ""
 if trip and trip.nearby(g.player.position):return "outing"
 if stall and stall.nearby(g):return active
 var event=press.near(g)
 if event!="":return event
 if stall:return ""
 var p=g.player.position
 for id in kit.spots:
  var q=p-kit.spots[id]
  # Recipients greet visitors at the surveyed station spawn, 1.84 m away.
  if absf(q.y)<1.35 and q.x*q.x+q.z*q.z<(4.84 if caller else 3.3):return id
 return ""

func hint(g) -> String:
 var local_key=nearby(g)
 if local_key in ["desk","frame"]:return press.hint(g,local_key)
 if caller:return caller.hint(g) if local_key!="" else ""
 if stall:
  var key=local_key
  if key=="outing":return trip.hint()
  if key=="brief":return "查看采访单  ·  "+press.brief(g)
  if key=="":return ""
  return stall.hint(g)
 match local_key:
  "TUC":return "重看东涌印记" if memory.has("TUC") else "盖下东涌旅途印记"
  "info":return "查看昂坪方向步行图"
  "YUL":return "再尝一块老婆饼" if memory.has("YUL") else "拿取试食老婆饼"
  "SHT":return "在花荫下休息，听晚风"
 return ""

func interact(g) -> bool:
 var key=nearby(g)
 if key=="":return false
 if key=="brief":
  g.notice(press.brief(g),3.)
  return true
 if key in ["desk","frame"]:
  press.act(g,key)
  return true
 if key=="outing":
  trip.visit(g,memory)
  return true
 if stall:
  stall.serve(g,memory)
  return true
 if caller:
  caller.serve(g)
  return true
 var again=memory.has(key)
 match key:
  "info":g.notice("沿橙色路標經 A 出口，繞過站房西端，到山景印台。",4.)
  "TUC":g.notice("東涌  ·  山影晚風　印記已在冊" if again else "旅途印記  01　東涌  ·  山影晚風",3.2)
  "YUL":g.notice("店主添了試食，趁熱食！　餅印已收藏" if again else "取了一塊老婆餅，酥皮還暖。　收錄元朗餅印",3.2)
  "SHT":g.notice("樹葉沙沙，歇一會再走。　已留下沙田記憶" if again else "在花蔭下歇腳。　收錄沙田的晚風",3.2)
 memory[key]=true
 return true

func progress() -> Dictionary:
 return memory.duplicate(true)

func restore(data:Dictionary) -> void:
 memory.clear()
 Errands.restore(memory,data)
 press.restore(data,memory)
 for code in Trip.SPOTS:
  var name0="visit_"+code
  if typeof(data.get(name0))==TYPE_BOOL and data[name0]:memory[name0]=true
 if trip and trip.worker:
  trip.ready=.0
  trip.display.visible=false
 if caller:caller.reset()
 if stall:
  stall.reset_order()
  stall.errands.reset()
  stall.neighbour.reset()
 for code in Stalls.SITES:
  var favour="neighbour_"+code
  if typeof(data.get(favour))==TYPE_BOOL and data[favour]:memory[favour]=true
  for i in 2:
   var tag=code+str(i)
   if typeof(data.get(tag))==TYPE_BOOL and data[tag]:memory[tag]=true
 for key in ["info","TUC","YUL","SHT"]:
  if typeof(data.get(key))==TYPE_BOOL and data[key]:memory[key]=true

func shutdown() -> void:
 enabled=false
 clear_area()
 entries.clear()
 anchors.clear()

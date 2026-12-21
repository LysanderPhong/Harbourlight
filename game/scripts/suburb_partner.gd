extends Node3D
# The sole owner of the currently streamed street. No input or file IO.
const CODES=["TUC","YUL","SHT"]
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
 entries.common=load(dir.path_join("street.gd"))
 enabled=true
 update_area(g,g.player.position,true)

func update_area(g,pos:Vector3,force:bool=false) -> void:
 if not enabled:return
 timer=.24
 var target=""
 for code in anchors:
  if anchors[code].distance_squared_to(Vector2(pos.x,pos.z))<pow(450. if active==code and not force else 410.,2):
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
 entries[active].new().build(kit)
 kit.finish()

func clear_area():
 if is_instance_valid(kit):
  remove_child(kit)
  kit.free()
 kit=null
 active=""

func tick(g,dt:float) -> void:
 if not enabled:return
 timer-=dt
 if timer<=0.:update_area(g,g.player.position)
 if kit!=null and not kit.decks.is_empty() and g.explore.current<0 and not g.cars.driving:
  kit.follow(g)

func street_y(x:float,z:float,ref:float,original:float) -> float:
 return kit.height_at(x,z,ref,original) if kit!=null and not kit.decks.is_empty() else original

func nearby(g):
 if not enabled or kit==null or g.explore.current>=0 or g.cars.driving:return ""
 var p=g.player.position
 for id in kit.spots:
  var q=p-kit.spots[id]
  if absf(q.y)<1.35 and q.x*q.x+q.z*q.z<3.3:return id
 return ""

func hint(g) -> String:
 match nearby(g):
  "TUC":return "重看东涌印记" if memory.has("TUC") else "盖下东涌旅途印记"
  "info":return "查看昂坪方向步行图"
  "YUL":return "再尝一块老婆饼" if memory.has("YUL") else "拿取试食老婆饼"
  "SHT":return "在花荫下休息，听晚风"
 return ""

func interact(g) -> bool:
 var key=nearby(g)
 if key=="":return false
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
 for key in ["info","TUC","YUL","SHT"]:
  if typeof(data.get(key))==TYPE_BOOL and data[key]:memory[key]=true

func shutdown() -> void:
 enabled=false
 clear_area()
 entries.clear()
 anchors.clear()

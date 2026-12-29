extends Node3D
# Door lookup, rooms and transfers. Each doorway returns to its exact street coordinate.
const Scenery=preload("res://scripts/scenery.gd")
const ROOMS=["茶餐厅","写字楼大堂","酒店大堂","便利店","书店与艺廊","海景公寓","海港茶室","铁路站台","车厢"]
const SHOP=["南風冰室","金海茶餐廳","榕記麵家","海岸咖啡","港匯大廈","雲庭中心","景泰商業","明川大廈","山海旅館","璟灣酒店","海風賓館","灣岸酒店","昌盛百貨","友利便利店","合興士多","好日鮮果","銀河唱片","浮光畫廊","半島書屋","拾光藝廊","海景大廈","東昇樓","寧安閣","翠園大廈","海港茶室","海鷗餅家","天際餐廳","海風小築"]
var STOP_NAMES=["尖沙咀","中环","金钟","湾仔","铜锣湾","北角","上环","坚尼地城","旺角","红磡","九龙","观塘","太古","佐敦","西营盘","筲箕湾","中环码头","尖沙咀码头","湾仔码头","北角码头","西隧 · 港岛","西隧 · 九龙","红隧 · 港岛","红隧 · 九龙","东隧 · 港岛","东隧 · 九龙"]
const AREA_NAMES=["尖沙咀","中环","金钟","湾仔","铜锣湾","北角","上环","坚尼地城","旺角","红磡","西九龙","观塘","太古","佐敦","西营盘","筲箕湾"]
const EXTRAS=[["启德机场",2735,-3642],["九龙湾",4620,-3600],["何文田",1003,-2033],["九龙城",1505,-3722],["黄埔",1807,-1425],["鲤鱼门",7454,-300],["油麻地",85,-1730],["油塘",6933,-520],["深水埗",-990,-3747],["太子",-174,-3210],["土瓜湾",1890,-2451],["跑马地",1266,2792],["山顶",-2087,2660],["鰂鱼涌",3998,791],["天后",2306,1335],["小西湾",7842,2912],["西湾河",5490,1494]]
const ORIGIN=Vector3(0.,-170.,0.)
var g
var city
var b
var room:Node3D
const Venue=preload("res://scripts/venue.gd")
var venue=""
var market_level=0
const Estate=preload("res://scripts/yuen_estate.gd")
var estate_id=-1
var estate_level=2
var estate_plan=0
var estate_window=Vector3.ZERO
var estate_yaw=PI
var souvenirs={}
var hotel=preload("res://scripts/registration.gd").new()
var current=-1
var room_name=""
var shapes
var back_position:Vector3
var back_yaw:float
var back_pitch:float
var stop=-1
var gate_id=-1
var metro
var last_step=0.
var nearby:Array=[]
var door=null
var poi=-1
var home_timer=0.
var destination=-1
const Gallery=preload("res://scripts/galleria.gd")
var exhibit=false
var ride_id=-1
var ride_time=0.
var ride_total=0.
var ride_path:Curve3D
var vessel:Node3D
var cam_az=0.
var cam_el=-.11
var ride_label=""
var cafe_count=0
var slow=0.
var interior_lights=[]
var boarding=0.
var deck_view=false
var deck_lights=[]
var close_boat=34.
var tea_set:Node3D
var threshold
var tea_light:OmniLight3D
var terrace:MeshInstance3D
var skyline:ShaderMaterial
var contour_data:Texture2D
var sky_state=-1234
var lookout_pos=Vector3.ZERO
var viewer_side=0
var viewer_fov=22.
var viewer_home=Vector2.ZERO
const TERRACE_OFFSET=5.36
const TERRACE_EYE=1.736
var seated_at=Vector3(4.299,.864,1.496)
var building_data=[]
var last_visited={}
var last_pos=Vector3(0,99999,0)
var show_door=""
var interior=null
var wek_zone="hall"
var wek_spot=Vector3.INF
var wek_yaw=.0
var wek_route=-1
var wek_coach=2
var wek_side=-1.
var wek_index=-1
var wek_elapsed=.0
var wek_board=[]
var wek_speed=.0
var wek_way_back=false
var wek_bags=0
var wek_ticket=0
var wek_visits={}
var wektime=.0
var wek_gifts=0
var lift_return=-1
var lift_number=-1
var upper_number=0
var crossing_tag=-1
var stride_in=false
var approach_origin=Vector3.ZERO
var step_inside=Vector3.ZERO
var until_clear=false
var return_lock=.0
var parked_outside=-1
var landing=.0
var signs={}
var station_panels=0
var rail_scenic=false
var rail
var occupants=[]
var suites=preload("res://scripts/suites.gd").new()
var STATION_TILES=["9c7649","ae2d2f","20568b","4c9475","956153","33627b","957340","397b70","8b3f39","4a835a","477394","9c5248","44787a","438565","996046","2b7680"]

func build(game):
 g=game
 city=g.city
 b=g.bank
 metro=city.metro
 STOP_NAMES.resize(metro.stops.size())
 STATION_TILES.resize(metro.stops.size())
 for i in metro.stops.size():
  if metro.valid(i):
   STOP_NAMES[i]=metro.stops[i].cn
   STATION_TILES[i]=metro.stops[i].tile
 suites.read()
 suites.transport_page(metro)
 shapes=JSON.parse_string(FileAccess.get_file_as_string("res://world/rooms.hkd"))

func name_at(p:Vector3):
 if current>=0:return room_name
 if Vector2(p.x+476.,p.z+996.).length_squared()<153.*153.:return "西九龙  ·  高铁站"
 var best=1e32
 var title="维多利亚港"
 var place=Vector2(p.x,p.z)
 for i in 16:
  var row=city.stops[i]
  var dist=place.distance_squared_to(Vector2(row[1],row[2]))
  if dist<best:
   title=AREA_NAMES[i]
   best=dist
 for i in range(26,metro.stops.size()):
  var dist=place.distance_squared_to(metro.where(i))
  if dist<best:
   best=dist
   title=metro.stops[i].cn
 for item in EXTRAS:
  var dist=place.distance_squared_to(Vector2(item[1],item[2]))
  if dist<best:
   best=dist
   title=item[0]
 if place.distance_to(Vector2(-834.,1032.))<196.:return "中环海滨"
 if place.distance_to(Vector2(243.,169.))<190.:return "星光大道"
 return title

var airport_gate=-1
func probe(p:Vector3,force=false):
 if current>=0:
  poi=-1
  door=null
  return
 if not force and p.distance_squared_to(last_pos)<.11:return
 last_pos=p
 var pp=Vector2(p.x,p.z)
 var in_car=g.cars.driving
 var best=1e7
 poi=-1
 airport_gate=city.airport.terminal_near(p) if not in_car and is_instance_valid(city.airport) else -1
 if airport_gate>=0:
  door=null
  gate_id=-1
  return
 gate_id=-1 if in_car else metro.near(pp)
 if gate_id>=0:
  poi=int(metro.doors[gate_id].mid)
  best=pp.distance_squared_to(metro.coord(gate_id))
 for i in range(16,26):
  var row=city.stops[i]
  var dd=pp.distance_squared_to(Vector2(row[1],row[2]))
  if int(row[6])==2 and not in_car:continue
  if int(row[6])!=2 and in_car:continue
  if dd<best and dd<([44.,64.,243.][int(row[6])]):
   best=dd
   poi=i
 door=null
 if in_car:return
 if g.scenery.residences.probe(self,p):return
 if Estate.probe(self,p):return
 var auto_door=city.on_threshold(pp)
 if auto_door>=0 and (poi<0 or best>1.238):
  poi=-1
  door=city.accessible.get(auto_door)
  name_door()
  return
 if (p-Scenery.WHEEL_POS).length()<39.:
  var local=Basis(Vector3.UP,-Scenery.WHEEL_YAW)*(p-Scenery.WHEEL_POS)
  if abs(local.z)<17.8 and abs(local.x)<25.9:
   poi=999
 if poi!=-1:return
 if absf(p.x+406.)<14. and absf(p.z+997.)<14.:
  var q=Basis(Vector3.UP,-1.745567)*(p-Vector3(-406.06,.079,-996.715))
  if absf(q.x)<7.84 and q.z>-.35 and q.z<6.21:
   door=city.accessible.get(623740603)
   name_door()
   return
 var wall_dist=3.25*3.25
 for entry in city.doors_at(pp):
  var box:Rect2=entry[0]
  if not box.has_point(pp):continue
  var building=entry[1]
  var v=building[6]
  var a=Vector2(v[-2],v[-1])
  for i in range(0,v.size(),2):
   var end=Vector2(v[i],v[i+1])
   if pp.x>minf(a.x,end.x)-3.46 and pp.x<maxf(a.x,end.x)+3.46 and pp.y>minf(a.y,end.y)-3.46 and pp.y<maxf(a.y,end.y)+3.46:
    var q=Geometry2D.get_closest_point_to_segment(pp,a,end)
    var ds=q.distance_squared_to(pp)
    if ds<wall_dist:
     wall_dist=ds
     door=building
   a=end
 var local=city.units.nearest(pp,wall_dist)
 if local!=null:door=local
 name_door()

func name_door():
 if door!=null:
  var index=city.shop_id(int(door[5]),int(door[3]))
  show_door=SHOP[index]
  if int(door[3])==2:show_door="灣岸酒店"
  if int(door[5])==295407372:show_door="環球商場 · 写字楼大堂"
  if int(door[5])==31821670:show_door="中環碼頭 · 海港茶室"
  if door[4]!="" and int(door[3]) in [1,2,5]:
   var address=str(door[4])
   if address.unicode_at(0)>1000:address=address.get_slice(" ",0)
   var space="入口大堂" if city.public_front.has(int(door[5])) else ROOMS[int(door[3])]
   show_door=address.left(20)+" · "+space
  show_door=suites.building_name(int(door[5]),show_door)
  if int(door[3])==1 and Gallery.matches(door) and city.fronts.has(int(door[5])):
   show_door="K11 MUSEA · 中庭" if int(door[5])==Gallery.MUSEA else str(door[4])+" · 商场入口"

  if int(door[5])==city.units.MARKET+13:show_door="裕記餅家"
  if int(door[5])>=city.units.SHOP_BASE and int(door[5])<city.units.BASE:
   show_door+=" · "+str(int(door[5])%100+1)+"号"
  var kind=Venue.category(door)
  if kind!="":show_door=Venue.display(door,kind)

func label():
 if is_instance_valid(interior):return interior.label()
 if exhibit:return "返回 K11 中庭"
 if current==1 and wek_zone=="wait":return "返回离港大堂"
 if current==1 and suites.upper_floor:return "乘电梯回大堂"
 if current==7:return "选择列车目的地"
 if current>=0:return "回到街上"
 if airport_gate==3:return "进入  二号客运大楼  ·  T2"
 if airport_gate>=4:return "前往登机梯  ·  "+city.airport.ops.GATES[airport_gate-4]
 if airport_gate>=0:return "进入  一号客运大楼  ·  "+"ABC"[airport_gate]+" 门"
 if poi==999:return "乘坐摩天轮"
 if poi>=20 and poi<26:return "驾车过海  ·  "+STOP_NAMES[poi ^ 1]
 if poi>=16 and poi<20:return "乘渡轮  ·  "+STOP_NAMES[poi]
 if poi>=0:
  var hint=metro.doors[gate_id].ref if gate_id>=0 else ""
  return "进入  "+STOP_NAMES[poi]+"站  "+hint
 if door!=null:return "进入  "+show_door
 return ""

# At a modelled entrance, the two glass leaves part as the camera advances.
# The remaining accessible stretches of the wall retain their direct E prompt.
var crossing=.0
var length_to_cross=.0
var approach_camera=Transform3D.IDENTITY
var approach_offset=Vector3.ZERO
func follow_gate(move:Vector3,dt:float):
 return_lock=maxf(.0,return_lock-dt)
 if until_clear:
  if move.length_squared()<.02 or return_lock<=.0:until_clear=false
  return
 if g.cars.driving or not g.grounded or g.avatar.balance.active or crossing>.0 or current>=0 or ride_id>=0 or g.armed:return
 var p=g.player.position
 if move.length_squared()>.018:
  if is_instance_valid(city.airport):
   var term=city.airport.terminal_near(p,move.normalized())
   if term>=0:
    city.airport.terminal_enter(self,term)
    return
   # The airport express entrance overlaps the signed T1–T2 crossing.
   # Leave E available for the station without capturing through pedestrians.
   var curb=city.airport.to_local(p)
   if curb.x> -370. and curb.x< -304. and absf(curb.z-25.93)<3.:return
  var hit=metro.near(Vector2(p.x,p.z),Vector2(move.x,move.z).normalized())
  if hit>=0:
   metro.opener(self,hit)
   return
 var tag=city.gate(p,move)
 if tag<0:return
 walk_gate(tag,move,p)

func walk_gate(tag:int,move:Vector3,p:Vector3):
 var a=g.scenery.architecture
 var leaf=a.doors.sense(p,a.grid(p.x,p.z),true)
 crossing_tag=tag
 poi=-1
 door=city.accessible[tag]
 name_door()
 var site=city.fronts[tag]
 var normal=Basis(Vector3.UP,site[3]).z
 var forward=-normal
 var gap=clampf((p-Vector3(site[1],p.y,site[2])).dot(normal),.36,2.9)
 stride_in=true
 crossing=.52 if tag==623740603 else maxf(.345,.596-.27*leaf.t if leaf else .437)
 length_to_cross=crossing
 approach_camera=g.cam.global_transform
 approach_origin=p
 step_inside=forward*(.85 if tag==623740603 else minf(gap+.27,1.146))
 approach_offset=step_inside*(.968 if g.first else 1.474)
 g.avatar.rotation.y=atan2(forward.x,forward.z)
 g.motion=Vector3.ZERO
 g.release_controls()
 g.sound.cue("click",-5.,.841)

func request_entry():
 if crossing>.0:return
 stride_in=false
 crossing_tag=-1
 if current<0 and not g.cars.driving:
  var p=g.player.position
  probe(p,true)
  if poi<0 and door!=null:
   var a=g.scenery.architecture
   var leaf=a.doors.sense(p,a.grid(p.x,p.z),true)
   if leaf!=null:
    crossing=.236+.281*(1.-leaf.t)
    length_to_cross=crossing
    approach_camera=g.cam.global_transform
    var forward=-approach_camera.basis.z
    var distance=(leaf.tf.origin-approach_camera.origin).dot(forward)
    var aim=clampf(forward.dot(-leaf.tf.basis.z),.0,1.)
    approach_offset=forward*clampf(distance-1.233,.0,.746 if g.first else 1.133)*aim
    g.jump_buffer=.0
    g.release_controls()
    g.sound.cue("click",-4.,.82)
    return
 interact()

func cancel_entry():
 if stride_in:g.player.position=approach_origin
 stride_in=false
 crossing_tag=-1
 crossing=.0
 g.camera_reset=true
 g.fade=.0

func at_door(dt:float):
 var a=g.scenery.architecture
 var p=g.player.position
 a.doors.tick(p,a.grid(p.x,p.z),dt,false)
 g.scenery.tick(dt,p)
 crossing=maxf(.0,crossing-dt)
 var u=1.-crossing/length_to_cross
 if stride_in:
  g.player.position=approach_origin+step_inside*smoothstep(.0,.91,u)
  g.avatar.animate(dt,1.94,false,false,.0)
 g.cam.global_transform=approach_camera.translated(approach_offset*smoothstep(.0,1.,u))
 if u>.568:
  g.fade_length=.316
  g.fade=g.fade_length*smoothstep(.568,.986,u)
 if crossing<=.0:
  if stride_in and crossing_tag>=0:
   var tag=crossing_tag
   g.player.position=approach_origin
   last_visited[str(tag)]=true
   door=city.accessible[tag]
   name_door()
   enter(int(door[3]),show_door)
   back_yaw=wrapf(city.fronts[tag][3]+PI,-PI,PI)
   stride_in=false
   crossing_tag=-1
  else:interact()

func move_west(phase:String):
 if ride_id>=0 or current!=1 or suites.name_key!="westhall":return
 wek_zone=phase
 wek_speed=.0
 g.air.threshold=null
 suites.assign("westhall")
 make_room(1)
 if not is_instance_valid(interior):return
 interior.position_player()
 room_name=suites.entry_name if phase=="hall" else wek_board[1]+"   /   换乘候车区" if phase=="terminal" else wek_board[0]+("    /    复兴号" if wek_board[6]==1 else "    /    动感号")
 g.camera_reset=true
 g.avatar.visible=true
 g.shadow.visible=true
 g.fade_in(.264)
 g.notice(interior.detail)
 g.sound.cue("chime",-4.)

func west_lounge(entering:bool):
 if ride_id>=0 or current!=1 or suites.name_key!="westhall":return
 wek_zone="wait" if entering else "hall"
 g.air.threshold=null
 suites.assign("westhall")
 make_room(1)
 room_name=suites.entry_name+("  /  候车室" if entering else "")
 if entering:suites.position(self)
 else:interior.position_player()
 g.motion=Vector3.ZERO
 g.grounded=true
 g.jump_buffer=.0
 g.fall=.0
 g.camera_reset=true
 g.player.reset_physics_interpolation()
 g.sound.cue("door",-4.)
 g.fade_in(.312)
 g.notice("候车室    /    Q  坐下候车" if entering else "B3    /    离港大堂")
 
func interact():
 if exhibit:
  switch_musea(false)
  return
 if current==1 and wek_zone=="wait":
  west_lounge(false)
  return
 if is_instance_valid(interior):
  interior.interact()
  return
 if current==1 and suites.upper_floor:
  suites.lift(self)
  return
 if current==7:
  stop_select(0)
  return
 if current>=0:
  leave()
  return
 probe(g.player.position,true)
 if airport_gate>=0:city.airport.terminal_enter(self,airport_gate)
 elif poi==999:start_wheel()
 elif poi>=20 and poi<26:start_tunnel(poi)
 elif poi>=16 and poi<20:
  stop=poi
  stop_select(1)
 elif poi>=0:
  metro.opener(self,gate_id if gate_id>=0 else metro.gate_id(poi))
 elif door!=null:
  var k=int(door[3])
  var id=int(door[5])
  last_visited[str(id)]=true
  enter(k,show_door)
 else:g.notice("靠近建筑外墙或交通入口再按 E")

func stop_select(mode:int):
 if mode==0:
  metro.show(self)
  return
 g.open_panel("rail" if mode==0 else "ferry")
 g.hud.choice=1 if stop==0 else (17 if stop==16 else 16 if mode==1 else 0)

var kai_boarding=[]
var airport_cache=preload("res://scripts/hkia_t1/terminal_cache.gd").new()
func enter(idx:int,place:String):
 if current>=0 or g.cars.driving:return
 back_position=g.player.position
 back_yaw=g.yaw
 back_pitch=g.pitch
 market_level=0
 building_data=door if door!=null else []
 # Both automatic and manual entry pass through this point. Never classify
 # a transport arrival using an old door from a previous street.
 venue=Venue.category(building_data) if idx<7 and building_data.size()>5 and int(building_data[3])==idx else ""
 if venue!="":place=Venue.display(building_data,venue)
 if venue=="hotel":idx=2
 elif venue=="mall":idx=1
 elif venue!="":idx=1
 current=idx
 room_name=place
 lift_return=-1
 lift_number=-1
 wek_zone="hall"
 wek_spot=Vector3.INF
 wek_route=-1
 wek_coach=2
 wek_side=-1.
 wek_gifts=0
 wek_bags=0
 wektime=.0
 wek_speed=.0
 upper_number=0
 suites.choose(self,idx)
 hotel.arrive(self)
 g.clear_targets()
 # Kai Tak boards directly from the street scene. Leave its city tree
 # attached to the renderer throughout the hand-over to the cabin.
 if kai_boarding.is_empty():
  g.city.visible=false
  g.scenery.visible=false
 g.cars.visible=false
 # make_room sets indoor_id before applying the lighting preset once.
 make_room(idx)
 g.player.position=ORIGIN+Vector3(.0,.06,4.34 if idx!=7 else 2.09)
 g.yaw=0.
 g.pitch=-.071
 g.motion=Vector3.ZERO
 g.fall=0.
 g.grounded=true
 g.jump_buffer=.0
 g.avatar.rotation.y=PI
 if is_instance_valid(interior):interior.position_player()
 elif suites.active():suites.position(self)
 g.player.reset_physics_interpolation()
 g.armed=false
 g.camera_reset=true
 g.sound.cue("door")
 var label_text=str(suites.plan.title) if suites.active() else ROOMS[idx]
 var caption=label_text if room_name.is_empty() else room_name if label_text.begins_with(room_name) else room_name+"  /  "+label_text
 if is_instance_valid(interior):caption=room_name+"    /    "+interior.detail
 g.notice(caption+("   ·   F  去办公室" if idx==1 and interior==null and not suites.special_room() else ""))
 g.fade_in(.35)

func add_passenger(model:String,pt:Vector3,face:float,seated:bool,reading=false,family=null):
 var p=preload("res://scripts/human.gd").new()
 if family==null:
  room.add_child(p)
  occupants.append(p)
 else:family.add_child(p)
 p.build(model,false)
 p.accessorise(b)
 p.rotation.y=face
 p.position=pt
 p.sitting=seated
 p.reading=reading
 if seated:
  p.position.y-=(p.base.y-.113)*p.scale.y
  p.animate(.016,0.,false,false,0.)
  if reading:
   b.print_sheet("railprops","",.527,.988)
   p.journey_read(b,"article" if p.phase_offset>.51 else "chat",.003,p.phase_offset)
   p.animate(.016,0.,false,false,0.)

 if family==null and current==7:
  p.set_deck(.021 if ride_id==0 else .0,pt.y if seated else .0)
 if family==null and ride_id!=0:person_body(pt,face,seated)
 return p

func person_body(pt:Vector3,face:float,seated:bool):
 var body=StaticBody3D.new()
 body.collision_layer=16
 body.collision_mask=0
 var shape=CollisionShape3D.new()
 var capsule=CapsuleShape3D.new()
 capsule.radius=.302 if seated else .264
 capsule.height=1.266 if seated else 1.767
 shape.shape=capsule
 body.add_child(shape)
 room.add_child(body)
 body.position=Vector3(pt.x,capsule.height*.5+.018,pt.z)
 if seated:body.position+=Basis(Vector3.UP,face).z*.166
 return body

func rail_sign(tag:int,where:Vector3,size:Vector2):
 var key="rail"+str(tag)+"-"+str(size.x)
 if not signs.has(key):
  var panel=QuadMesh.new()
  panel.size=size
  var mat=StandardMaterial3D.new()
  var id=tag-128
  mat.albedo_texture=b.tex("metroboard.png")
  mat.uv1_scale=Vector3(1./9.-.001,1./12.-.001,1.)
  mat.uv1_offset=Vector3(float(id%9)/9.+.0005,float(int(id/9))/12.+.0005,0.)

  mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
  preload("res://scripts/display_finish.gd").printed(mat,mat.albedo_texture,.21)
  panel.material=mat
  signs[key]=panel
 var display=MeshInstance3D.new()
 display.mesh=signs[key]
 display.position=where
 display.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 room.add_child(display)
 station_panels+=1

func indoor_y(p:Vector3):
 return ORIGIN.y+.033+(interior.height_at(p-ORIGIN) if is_instance_valid(interior) else .0)

func mount_room(node):
 interior=node
 room.add_child(node)
 node.setup(self)

func change_market_level(n:int):
 if venue!="mall" or current!=1 or not is_instance_valid(interior) or suites.tag==Gallery.MUSEA:return
 if n<0 or n>=interior.level_count or n==market_level:return
 market_level=n
 g.sound.cue("chime",-6.)
 make_room(1)
 interior.position_player()
 g.fade_in(.22)
 g.notice(interior.detail)

func switch_musea(show:bool):
 if current!=1 or suites.tag!=Gallery.MUSEA or ride_id>=0 or exhibit==show:return
 exhibit=show
 make_room(1)
 if show:suites.position(self)
 else:
  interior.position_player()
  g.player.position=ORIGIN+Vector3(.0,.033,5.8-interior.depth)
  g.yaw=PI
  g.avatar.rotation.y=.0
 g.motion=Vector3.ZERO
 g.fall=.0
 g.grounded=true
 g.jump_buffer=.0
 g.camera_reset=true
 g.player.reset_physics_interpolation()
 g.fade_in(.24)
 g.notice("工艺展厅    ·    Q  欣赏展品    E  返回中庭" if show else "K11 MUSEA    /    中庭")

func make_room(idx:int):
 airport_cache.hold(self)
 if kai_boarding.is_empty():release_staged()
 if is_instance_valid(threshold):
  threshold.close()
  threshold=null
  g.air.threshold=null
 interior=null
 if room!=null:
  room.visible=false
  room.queue_free()
  room=null
 rail=null
 occupants.clear()
 # Kai Tak borrows the airport station controller solely for boarding.
 # No platform, train, route atlases or tunnel shaders are used at the gate.
 var court=idx==1 and preload("res://scripts/residential.gd").owns(suites.tag)
 var redesigned=false if court or suites.active() or not kai_boarding.is_empty() else b.room_materials(idx)
 g.air.indoor_id=idx
 g.air.mode_inside(true)
 interior_lights.clear()
 room=Node3D.new()
 add_child(room)
 room.position=ORIGIN
 if court:
  mount_room(preload("res://scripts/court_home.gd").new())
  return
 if idx==1 and suites.tag>=Estate.FIRST and suites.tag<Estate.FIRST+Estate.BLOCKS.size():
  mount_room(preload("res://scripts/estate_home.gd").new())
  return
 if hotel.floor_open and hotel.available:
  mount_room(preload("res://scripts/guest_floor.gd").new())
  return
 if idx==2 and hotel.available and not hotel.landmark and hotel.building_id>0 and not suites.active():
  mount_room(preload("res://scripts/guest_lobby.gd").new())
  return
 if idx==1 and suites.upper_floor and city.fronts.has(suites.tag) and building_data.size()>=6:
  mount_room(preload("res://scripts/office_floor.gd").new())
  return
 if idx==1 and venue!="" and venue!="mall":
  mount_room(Venue.new())
  return
 if idx==1 and suites.tag==623740603 and wek_zone=="terminal":
  mount_room(preload("res://scripts/express_return.gd").new())
  return
 if idx==1 and suites.tag==623740603 and wek_zone=="cabin":
  mount_room(preload("res://scripts/express_cabin.gd").new())
  return
 if idx==1 and suites.tag==623740603 and wek_zone=="hall":
  mount_room(preload("res://scripts/west_concourse.gd").new())
  return
 if idx==1 and not exhibit and not suites.upper_floor and city.fronts.has(suites.tag) and (venue=="mall" or Gallery.matches(building_data)):
  if suites.tag==Gallery.MUSEA:
   mount_room(Gallery.new())
  else:
   mount_room(preload("res://scripts/market_halls.gd").new())
  return
 if idx==1 and not suites.upper_floor and not suites.special_room() and city.fronts.has(suites.tag) and not building_data.is_empty():
  mount_room(preload("res://scripts/atrium.gd").new())
  return
 if suites.active():
  suites.stock(self)
  return
 if idx==7:
  station_panels=0
  var id=stop if metro.valid(stop) else 0
  if not metro.valid(stop):stop=id
  if not metro.on_line(id,metro.service):metro.service=int(metro.stops[id].lines[0])
  if metro.primary<0 or int(metro.doors[metro.primary].mid)!=id:
   metro.primary=metro.gate_id(id)
   metro.exit_number=metro.primary
   metro.arrival=false
   metro.via_walk=false
  if not kai_boarding.is_empty():
   mount_room(preload("res://scripts/terminal.gd").new())
   return
  if metro.stops[id].code=="AIR" and airport_cache.activate(self):return
  rail=preload("res://scripts/railway.gd").new()
  room.add_child(rail)
  rail.station_start(self,id)
  if metro.stops[id].code=="AIR":mount_room(preload("res://scripts/terminal.gd").new())
  else:mount_room(preload("res://scripts/metro_hall.gd").new())
  return
 var path="railcar" if idx==8 else "room"+str(idx)
 var world_mesh=b.instance(path,room)
 if redesigned:
  world_mesh.layers=2
  threshold=preload("res://scripts/threshold.gd").new()
  room.add_child(threshold)
  threshold.build(self,idx,b.mats.citypane)
  g.air.threshold=threshold
 station_panels=0
 if idx==8:
  rail=preload("res://scripts/railway.gd").new()
  room.add_child(rail)

  rail_sign(128+destination,Vector3(0.,2.18,-11.44),Vector2(1.514,.349))
  rail.saloon_start(self)
  var leisure=["news","chat","rest","sleep","article","rest","shop","chat","article","sleep"]
  var m=0
  for row in [["yan",1.,1.677],["wai",-1.,-2.665],["lin",1.,-3.129],["ho",-1.,-6.482],["wing",1.,-8.405],["chi",1.,6.47],["kwan",-1.,7.943],["yat",1.,2.641],["ming",-1.,1.218],["cho",1.,-6.962]]:
   var person=add_passenger(row[0],Vector3(1.267*row[1],.497,row[2]),-row[1]*PI*.5,true,false)
   person.journey_read(b,leisure[m],.022,fposmod(m*.473+.217,.983))
   m+=1
  rail.traveller(self,"ho",-.616,-1.435,-8,1.)
  rail.traveller(self,"wan",.623,1.617,-16,-1.)
  rail.traveller(self,"chi",.642,1.387,-4,-1.)
  rail.traveller(self,"wing",-.611,-1.713,7,1.)
 if idx!=8:
  var sb=StaticBody3D.new()
  room.add_child(sb)
  sb.collision_layer=1
  sb.collision_mask=0
  var counter=-1
  for c in shapes[str(idx)]:
   counter+=1


   g.scenery.add_box(sb,Vector3(c[0],c[1],c[2]),Vector3(c[3],c[4],c[5]),c[6])
 var col=Color("fce1b6") if idx not in [1,3,4,7,8] else Color("e2f2ff")
 for s in [-1.,1.]:
  for t in [-1.,1.]:
   var lamp=OmniLight3D.new()
   lamp.position=Vector3((3.86 if idx<7 else 7.61 if idx==7 else .66)*s,3.21 if idx!=8 else 2.23,3.24*t)
   lamp.light_color=col
   lamp.light_energy=1.516 if idx<7 else 1.727 if idx==7 else .939
   lamp.light_specular=.32 if idx<7 else .037
   lamp.omni_range=8.46 if idx<7 else 10.85 if idx==7 else 5.79
   lamp.omni_attenuation=1.18
   room.add_child(lamp)
   interior_lights.append(lamp)
 var light=OmniLight3D.new()
 light.omni_range=10.83
 light.light_energy=2.221 if idx==7 else .726 if idx==8 else 1.134
 light.light_specular=.23 if idx<7 else .04
 light.position=Vector3(.0,3.5 if idx!=8 else 2.37,.0)
 light.light_color=col
 light.shadow_enabled=(g.quality>=1 and idx!=8)
 light.shadow_bias=.065
 light.shadow_opacity=.6
 room.add_child(light)
 if idx<=6:
  var inside_tag=SHOP.find(room_name.get_slice(" · ",1) if room_name.contains(" · ") else room_name)
  if inside_tag<0:inside_tag=idx*4
  var loc=Node3D.new()
  room.add_child(loc)
  loc.position=[Vector3(2.11,2.96,-7.36),Vector3(0.,2.709,-7.523),Vector3(0.,2.709,-7.523),Vector3(-3.671,2.64,-7.76),Vector3(-3.671,2.64,-7.76),Vector3(0.,3.966,-7.34),Vector3(2.11,2.96,-7.36)][idx]
  var panel=QuadMesh.new()
  panel.size=Vector2(5.41,1.14) if idx in [0,1,2,6] else Vector2(4.33,1.02) if idx in [3,4] else Vector2(2.25,.43)
  var sign_mesh=MeshInstance3D.new()
  var mat=StandardMaterial3D.new()
  mat.albedo_texture=b.tex("signs.png")
  mat.uv1_scale=Vector3(.249,.0618,1.)
  mat.uv1_offset=Vector3(float(inside_tag%4)*.25+.0005,float(int(inside_tag/4))*.0625+.0003,0.)
  preload("res://scripts/display_finish.gd").printed(mat,mat.albedo_texture,.21)
  panel.material=mat
  if not signs.has(inside_tag):signs[inside_tag]=panel
  sign_mesh.mesh=signs[inside_tag]
  sign_mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  loc.add_child(sign_mesh)
  if redesigned:sign_mesh.visible=false
  if idx in [0,1,2,3,4,6]:
   var clerk=preload("res://scripts/human.gd").new()
   room.add_child(clerk)
   clerk.build("ho" if idx in [1,2] else "yan" if idx in [0,6] else "wai")
   clerk.position=[Vector3(1.79,.02,-5.87),Vector3(.0,.02,-5.81),Vector3(.0,.02,-5.81),Vector3(-3.4,.02,-5.63),Vector3(-3.4,.02,-5.63),Vector3.ZERO,Vector3(3.12,.02,-5.89)][idx]
   clerk.name="Host"
   person_body(clerk.position,.0,false)
   occupants.append(clerk)
 if idx in [0,6]:
  add_passenger("wai",Vector3(-4.66,.524,1.123),.13,true,true)
  add_passenger("ho",Vector3(-4.66,.524,2.746),PI-.14,true)
  add_passenger("lin",Vector3(-3.80,.524,4.22),-.21,true,true)
  add_passenger("yan",Vector3(-4.66,.524,-.335),PI-.26,true)
  if redesigned:
   tea_set=Node3D.new()
   room.add_child(tea_set)
   tea_set.position=seated_at
  else:
   tea_set=b.instance("teaset",room,seated_at)
  var steam=QuadMesh.new()
  steam.size=Vector2(.168,.342)
  steam.material=b.mats.steam
  var cloud=MeshInstance3D.new()
  cloud.mesh=steam
  cloud.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  cloud.position=Vector3(.128,.239,-.176)
  cloud.rotation.y=1.34
  tea_set.add_child(cloud)
  tea_light=OmniLight3D.new()
  tea_set.add_child(tea_light)
  tea_light.light_color=Color("ffd9ad")
  tea_light.light_energy=.56
  tea_light.omni_range=1.41
  tea_light.omni_attenuation=1.21
  tea_light.light_specular=.37
  tea_light.position=Vector3(.131,.663,.30)
  tea_light.shadow_enabled=g.quality>=1
  tea_light.shadow_bias=.017
  tea_light.shadow_opacity=.64
 if redesigned and idx<7:
  var slug=b.PLACES[idx]
  preload("res://scripts/shop_interior.gd").furnish(self,slug,b.mats[slug],b.SHELLS[idx])
 if redesigned and idx in [1,2]:
  add_passenger("wan",Vector3(-4.933,.512,4.554),PI-.068,true,true)
  add_passenger("chi",Vector3(4.933,.512,1.902),.132,true)
  add_passenger("lin" if idx==1 else "yan",Vector3(3.25,.02,-5.872),PI-.069,false)


func leave(remember=true):
 release_staged()
 venue=""
 exhibit=false
 hotel.available=false
 hotel.floor_open=false
 if current<0:return
 # Pause > Central and the local guide can leave an active flight without
 # going through Q. The aircraft and window live outside the room subtree.
 if current==7 and is_instance_valid(interior) and interior.has_method("goal_station"):
  if interior.trip.active:interior.trip.finish(false)
  if not interior.kai_service.is_empty():interior.release_kai()
  if interior.apm.active:interior.apm.reset(interior)
  if interior.public_hall and interior.public_hall.riding:interior.public_hall.release_rail()
  if g.indoor_cart():interior.carts.reset()
 if g.boarding.busy and g.boarding.subway:
  g.boarding.busy=false
  g.boarding.rail=null
  g.first=g.boarding.held_view
 airport_cache.hold(self)
 interior=null
 until_clear=true
 return_lock=.972
 if current==7 or suites.name_key=="westhall":g.sound.leave_station()
 wek_speed=.0
 wek_zone="hall"
 current=-1
 suites.finish_visit(self)
 suites.reset()
 if is_instance_valid(threshold):
  threshold.close()
  threshold=null
 g.air.threshold=null
 rail=null
 occupants.clear()
 if room!=null:
  room.visible=false
  room.queue_free()
  room=null
 g.air.mode_inside(false)
 g.city.visible=true
 g.scenery.visible=true
 g.cars.visible=true
 door=null
 poi=-1
 airport_gate=-1
 if remember:
  g.player.position=g.street_recovery(back_position)
  g.yaw=back_yaw
  g.pitch=back_pitch
  g.avatar.rotation.y=g.yaw+PI
  g.camera_reset=true
  g.motion=Vector3.ZERO
  g.fall=0.
  g.sound.cue("door")
  g.fade_in(.32)
  g.notice("已返回  "+name_at(back_position))
 last_pos=Vector3(0,99999,0)

func activity():
 if current<0:return
 if is_instance_valid(interior):
  interior.action()
  return
 if current==7:
  leave()
  return
 cafe_count+=1
 if suites.action(self):return
 match current:
  0,6:
   start_break()
   return
  1:
   start_terrace()
   return
  2:g.change_time(posmod(g.air.clock_id+1,4));g.notice("在酒店休息到  "+g.air.LABELS[g.air.clock_id])
  3:g.notice("带走了一瓶冻柠茶")
  4:g.sound.radio();g.notice("试听唱片  ·  "+("开始播放" if g.sound.radio_on else "停止播放"))
  5:g.change_time(0);g.notice("拉开窗帘，新的一天开始了")
 g.sound.cue("chime")
 g.fade_in(.59)

func start_break():
 ride_id=5
 ride_time=0.
 ride_total=38.
 ride_label=room_name+"    /    菠萝油与热奶茶"
 cam_az=.0
 cam_el=.0
 g.clear_targets()
 g.avatar.visible=false
 g.shadow.visible=false
 g.sound.cue("chime",-3.)
 g.fade_in(.49)
 tick(.0)

# Horizontal eye path on the observation terrace. The lift housing and both
# optical stands meet the rear and front railings, respectively. The signed
# bounds include the visitor's radius. Use small steps for sliding corners.
static func deck_space(x:float,z:float)->bool:
 if absf(x)>2.921 or absf(z)>3.451:return false
 if z>1.716 and absf(x)<2.226:return false
 if z< -2.411 and absf(x)>2.077:return false
 return true

static func deck_slide(at:Vector3,delta:Vector3)->Vector3:
 var steps=clampi(ceili(delta.length()/.087),1,128)
 var piece=delta/float(steps)
 for i in steps:
  var x=clampf(at.x+piece.x,-2.92,2.92)
  var z=clampf(at.z+piece.z,-3.45,3.45)
  if deck_space(x,at.z):at.x=x
  if deck_space(at.x,z):at.z=z
 return at

func nearby_viewer()->int:
 if ride_id!=4:return 0
 var d=Vector2(absf(lookout_pos.x)-2.63,lookout_pos.z+3.03)
 if d.length_squared()>1.81:return 0
 return -1 if lookout_pos.x<0. else 1

func switch_viewer():
 if ride_id!=4:return
 if viewer_side!=0:
  viewer_side=0
  cam_az=viewer_home.x
  cam_el=viewer_home.y
 else:
  viewer_side=nearby_viewer()
  if viewer_side==0:
   g.notice("走近前排两侧的望远镜")
   return
  viewer_home=Vector2(cam_az,cam_el)
  cam_az=terrace.rotation.y+viewer_side*-.063
  cam_el=-.186
  viewer_fov=22.
 tick(0.)
 g.cam.reset_physics_interpolation()

func viewer_motion(dx:float,dy:float):
 var heading=terrace.rotation.y
 var scale=viewer_fov/62.
 cam_az=clampf(cam_az-dx*scale,heading-1.09,heading+1.09)
 cam_el=clampf(cam_el-dy*scale,-.42,.281)

func terrace_hills():
 if not contour_data:
  var data=FileAccess.get_file_as_bytes("res://world/highland.hkd")
  if data.size()<12:return
  var field=data.slice(12).decompress(data.decode_u32(0),FileAccess.COMPRESSION_DEFLATE)
  var source=Image.create_from_data(data.decode_u32(4),data.decode_u32(8),false,Image.FORMAT_RGBA8,field)
  contour_data=ImageTexture.create_from_image(source)
 var layer=MeshInstance3D.new()
 layer.name="OutlyingIslands"
 layer.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 layer.ignore_occlusion_culling=true
 layer.layers=1<<18
 layer.extra_cull_margin=815.
 var rect=QuadMesh.new()
 rect.size=Vector2(2.,2.)
 layer.mesh=rect
 skyline=ShaderMaterial.new()
 skyline.shader=preload("res://shaders/longview.gdshader")
 skyline.set_shader_parameter("coast_elevation",contour_data)
 skyline.set_shader_parameter("wind",b.tex("flow.png"))
 skyline.render_priority=117
 rect.material=skyline
 sky_state=-1234
 terrace.add_child(layer)

func sky_time():
 if not skyline:return
 var a=g.air
 var key=int(a.clock_id)+4*int(a.weather)+16*int(a.vapour.mist)+64*int(a.quality)
 if key==sky_state:return
 sky_state=key
 skyline.set_shader_parameter("rain",a.showers)
 skyline.set_shader_parameter("night",a.night)
 skyline.set_shader_parameter("dusk",1. if a.clock_id==2 else .0)
 skyline.set_shader_parameter("sundown",1. if a.clock_id==1 else .0)
 skyline.set_shader_parameter("solar",a.sun.global_basis.z.normalized())
 skyline.set_shader_parameter("amount",[.617,1.,1.351][a.vapour.mist])
 skyline.set_shader_parameter("steps",[44,73,105][a.quality])

func start_terrace():
 ride_id=4
 viewer_side=0
 ride_time=0.
 ride_total=120.
 var anchor=Vector3(back_position.x,back_position.y+53.,back_position.z)
 if building_data.size()>2:
  anchor=Vector3(building_data[0],building_data[2]+TERRACE_OFFSET,building_data[1])
  anchor.y=maxf(anchor.y,city.ground(anchor.x,anchor.z)+22.)
 var seek=Vector3(-226.,51.,533.)
 if anchor.x>1760.:seek=Vector3(852.,53.,108.)
 if anchor.x< -2600.:seek=Vector3(-758.,51.,572.)
 cam_az=atan2(anchor.x-seek.x,anchor.z-seek.z)
 cam_el=-clampf(.12+anchor.y*.00037,.12,.316)
 ride_label=room_name+"    /    天台   "+str(roundi(anchor.y))+" m"
 g.clear_targets()
 g.avatar.visible=false
 g.shadow.visible=false
 room.visible=false
 g.cars.visible=false
 g.city.visible=true
 g.scenery.visible=true
 g.air.mode_inside(false)
 terrace=b.instance("terrace",self,anchor,cam_az)
 terrace_hills()
 lookout_pos=Vector3(.0,TERRACE_EYE,-2.946)
 g.sound.cue("ticket")
 g.fade_in(.64)
 tick(.0)

func start_rail(dest:int):
 if dest==stop or not metro.valid(dest):return
 g.close_panel()
 g.sound.leave_station()
 ride_id=0
 destination=dest
 ride_time=0.
 ride_total=31.6 if rail_scenic else 12.4
 cam_az=.0
 cam_el=.0
 ride_label=STOP_NAMES[stop]+"站   →   "+STOP_NAMES[dest]+"站"
 make_room(8)
 g.avatar.visible=false
 g.shadow.visible=false
 g.fade_in(.56)

func start_ferry(dest:int):
 if dest==stop:return
 g.close_panel()
 ride_id=1
 destination=dest
 ride_time=0.
 ride_path=Scenery.boat_route(stop-16,dest-16)
 ride_total=clampf(ride_path.get_baked_length()/15.,38.,170.)
 ride_label=STOP_NAMES[stop]+"   →   "+STOP_NAMES[dest]
 vessel=b.instance("boat",self,Vector3.ZERO,0.,Vector3.ONE,10)
 deck_view=false
 close_boat=36.
 for i in [-1.,1.]:
  for z in [-10.1,.0,10.1]:
   var lamp=OmniLight3D.new()
   vessel.add_child(lamp)
   lamp.position=Vector3(3.56*i if z==.0 else 1.57*i,5.26,z if z==.0 else z*1.264)
   lamp.light_color=Color("ffca92")
   lamp.light_specular=.26
   lamp.light_energy=1.16
   lamp.omni_range=6.89
   lamp.omni_attenuation=1.19
   deck_lights.append(lamp)
 g.avatar.visible=false
 g.shadow.visible=false
 g.sound.cue("hornship")
 g.fade_in(.51)
 cam_az=.48
 cam_el=-.18

func start_wheel():
 ride_id=2
 ride_time=0.
 ride_total=58.
 ride_label="中环摩天轮   /   海港观景"
 cam_az=-.1
 cam_el=-.279
 g.avatar.visible=false
 g.shadow.visible=false
 g.sound.cue("chime")
 g.fade_in(.53)
 boarding=(round((-PI/2-g.scenery.wheel_angle)*36./TAU)*TAU/36.)

func start_tunnel(i:int):
 ride_id=3
 stop=i
 ride_time=.0
 ride_total=1.42
 destination=i^1
 ride_label=STOP_NAMES[i]+"   →   "+STOP_NAMES[destination]
 g.cars.speed=0.
 g.sound.cue("door")
 g.fade_in(1.49)

func deck():
 if ride_id!=1:return
 deck_view=!deck_view
 cam_az=0. if deck_view else .48
 cam_el=-.032 if deck_view else -.18
 g.fade_in(.24)

func finish_ride():
 var old=ride_id
 ride_id=-1
 ride_time=0.
 if old==4 or old==5:
  suites.finish_visit(self)
  if old==4:
   viewer_side=0
   if is_instance_valid(terrace):terrace.queue_free()
   terrace=null
   skyline=null
   room.visible=true
   g.city.visible=false
   g.cars.visible=false
   g.scenery.visible=false
   g.air.mode_inside(true)
  g.camera_reset=true
  g.avatar.visible=not g.first
  g.shadow.visible=not g.first
  g.motion=Vector3.ZERO
  g.notice("回到  "+room_name)
  g.update_camera(.0)
 elif old==0:
  metro.reach(self,destination)

 elif old==1:
  b.mats.sea.set_shader_parameter("wake_power",0.)
  deck_view=false
  deck_lights.clear()
  if vessel:vessel.queue_free();vessel=null
  var spot=city.stops[destination]
  g.warp(spot[4],spot[5],spot[3]+PI,false)
  g.notice("已抵达  "+STOP_NAMES[destination])
 elif old==2:
  g.avatar.visible=not g.first
  g.camera_reset=true
  g.notice("已回到摩天轮入口")
 elif old==3:
  var spot=city.stops[destination]
  g.warp(spot[4],spot[5],spot[3],true)
  g.notice("已通过海底隧道  ·  "+STOP_NAMES[destination])
 g.fade_in(.63)
 g.camera_reset=true

# Kai Tak is part of the street scene until the passenger enters the
# bridge. Prepare the selected aircraft while walking through the hall.
var staged_cabin
var staged_frame=-1

func release_staged():
 if is_instance_valid(staged_cabin):staged_cabin.queue_free()
 staged_cabin=null

func claim_staged(row,key,tf):
 var c=staged_cabin
 staged_cabin=null
 if not is_instance_valid(c):return null
 if c.flight==row and c.code==key and c.transform.is_equal_approx(tf):return c
 c.queue_free()
 return null

func prepare_gate(row,key,tf,kind):
 if staged_frame==Engine.get_process_frames():return
 staged_frame=Engine.get_process_frames()
 if is_instance_valid(staged_cabin):
  if staged_cabin.flight==row and staged_cabin.code==key and staged_cabin.transform.is_equal_approx(tf):
   staged_cabin.stage_next()
   return
  release_staged()
 if not city.Kai.Bridge.warm_aircraft(b,kind):return
 staged_cabin=preload("res://scripts/hkia_t1/mobile_steps.gd").new() if key=="remote" else city.Kai.Bridge.new()
 staged_cabin.stage_aircraft(self,row,key,tf,kind)

func warm_kai():
 if not is_instance_valid(city.kai_tak) or not is_instance_valid(city.kai_tak.hall):
  if staged_cabin:release_staged()
  return
 var site=city.kai_tak
 var flights=site.departures
 if not flights.local_airport(g):
  if staged_cabin:release_staged()
  return
 var i=flights.selected
 var row=flights.rows[i]
 var kind=row[12]
 var pos=city.Kai.coords(g.player.position.x,g.player.position.z)
 if i>=site.jets.size() or pos.distance_squared_to(flights.gate_spot(site,i))>11664.:
  if staged_cabin:release_staged()
  city.Kai.Bridge.warm_aircraft(b,kind)
  return
 prepare_gate(row,"remote" if i>=10 else row[4],flights.door_transform(site,i),kind)

func tick(dt:float):
 if not room:warm_kai()
 if room:
  if is_instance_valid(interior) and ride_id<0:interior.tick(dt)
  if suites.active() and not is_instance_valid(interior):
   suites.daylight(g)
   suites.smoke(self)
   suites.update_exhibit(self,dt)
  if is_instance_valid(interior) and occupants.size()>22:interior.stationary_passengers(dt)
  else:
   for n in occupants:n.animate(dt,0.,false,false,0.)
  if current==7 and ride_id<0 and rail:
   # Both trains, doors, sounds and platform collisions keep running.
   # No passenger skeleton in the enclosed station is visible from the piers.
   var pose_riders=true
   if is_instance_valid(interior) and interior.trace_layout=="metro_air":
    var at=g.player.position-ORIGIN
    pose_riders=absf(at.x)<26. and absf(at.z)<92. and room.visible
   rail.update_station(dt,pose_riders)
   metro.station_tick(self,dt)
 if ride_id<0:return
 ride_time+=dt
 if ride_id==4:ride_time=minf(ride_time,ride_total-.005)
 if ride_time>=ride_total:
  finish_ride()
  return
 var u=ride_time/ride_total
 var cam:Camera3D=g.cam
 if ride_id==5:
  if suites.active() and suites.plan.has("seat"):
   suites.visit_seat(self,cam)
   return
  var head=ORIGIN+seated_at+Vector3(.641+.025*sin(ride_time*.269),.373+.004*sin(ride_time*1.24),.041+.032*sin(ride_time*.54))
  var point=ORIGIN+seated_at+Vector3(.043,.103,-.062)
  cam.position=head
  cam.look_at(point,Vector3.UP)
  cam.rotate_y(cam_az)
  cam.rotate_object_local(Vector3.RIGHT,cam_el)
  cam.fov=46.
 elif ride_id==4:
  sky_time()
  var v=Vector3(g.down(KEY_D)-g.down(KEY_A),0.,g.down(KEY_S)-g.down(KEY_W)).limit_length(1.)
  if viewer_side!=0:
   cam.position=terrace.to_global(Vector3(viewer_side*2.63,1.49,-3.391))
   cam.fov=viewer_fov
  else:
   var move=(Basis(Vector3.UP,cam_az-terrace.rotation.y)*v)*minf(dt,.12)*2.216
   lookout_pos=deck_slide(lookout_pos,move)
   cam.position=terrace.to_global(lookout_pos)
   cam.fov=62.
  cam.rotation=Vector3(cam_el,cam_az,0.)
 elif ride_id==0:
  rail.journey(self,u,ride_time)
 elif ride_id==1:
  var pathlen=ride_path.get_baked_length()
  var dist=clampf((u-.048*sin(TAU*u))*pathlen,0.,pathlen)
  var p=ride_path.sample_baked(dist,true)
  var q=ride_path.sample_baked(minf(pathlen,dist+8.),true)
  var ang=atan2(p.x-q.x,p.z-q.z)
  vessel.position=p+Vector3.UP*(.149*sin(ride_time*.87))
  vessel.rotation=Vector3(.007*cos(ride_time*.953),ang,.019*sin(ride_time*.79))
  var dir=Basis.from_euler(Vector3(cam_el,cam_az+ang,0.))
  b.mats.sea.set_shader_parameter("wake",Vector4(p.x,p.z,sin(ang),cos(ang)))
  b.mats.sea.set_shader_parameter("wake_power",minf(minf(u*15.,(1.-u)*15.),1.))
  for lamp in deck_lights:lamp.light_energy=.19+b.day_mix*1.18
  if deck_view:
   cam.position=vessel.to_global(Vector3(.0,4.97,-14.09))
   cam.rotation=Vector3(cam_el+vessel.rotation.x,cam_az+ang,vessel.rotation.z*.85)
   cam.fov=70.
  else:
   var eye=p+Vector3.UP*5.31
   cam.position=eye+dir.z*close_boat
   cam.position.y=maxf(.19,cam.position.y)
   cam.look_at(eye,Vector3.UP)
   cam.fov=56.
  city.update_area(p)
  if u<.23 or u>.79:g.scenery.spread(p)
 elif ride_id==2:
  var next=-PI*.5+u*TAU
  g.scenery.wheel_angle=next-boarding
  g.scenery.rotor.rotation.z=g.scenery.wheel_angle
  for n in g.scenery.cabins:n.rotation.z=-g.scenery.wheel_angle
  var c=g.scenery.wheel_node.to_global(Vector3(26.14*cos(next),29.57+26.14*sin(next),-3.23))
  cam.position=c
  cam.rotation=Vector3(cam_el,cam_az,0.)
  cam.fov=65.

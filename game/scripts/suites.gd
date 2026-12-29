extends RefCounted
# Tenant plans are local, measured rooms. Changing storeys keeps the entered
# street address and return camera, and releases only the current room.
var plans={}
var promenade=[]
var windows={}
var name_key=""
var plan={}
var tenant=-1
var tag=-1
var size=Vector3.ZERO
var upper_floor=false
var since=.0
var steam_meshes=[]
var world_clocks=[]
var watch_time=.0
var departure_board:ShaderMaterial
var aperture
var show_control
var recent=[]
var room_shader:ShaderMaterial
var page_shader:ShaderMaterial
var platter:MeshInstance3D
var platter_speed=.0
var previous_music=false
var audition=false
var opened=0
var paging=0
var flip_elapsed=.0
var entry_name=""
var original_tag=-1
const LANDMARKS={
 37664699:["estuary","香港藝術館"],
 184731572:["planetarium","香港太空館 · 天象厅"],
 37664428:["planetarium","香港太空館 · 天象厅"],
 120833435:["hotelcourt","半島酒店 · 大堂"],
 152073879:["hotelcourt","半島酒店 · 大堂"],
 1044263638:["museashop","K11 人文購物藝術館"],
 545997140:["xiquopera","戲曲中心"],
 623740603:["westhall","香港西九龍站"]
}
func building_name(i:int,original:String):
 return LANDMARKS[i][1] if LANDMARKS.has(i) and plans.has(LANDMARKS[i][0]) else original
func special_room() -> bool:
 return LANDMARKS.has(tag) and plans.has(LANDMARKS[tag][0])
const TABLE={
 1:"goldenpan",2:"wingnoodle",3:"coastline",
 12:"cheongshing",13:"yaulei24",14:"hophings",15:"sunny",
 16:"cosmovinyl",17:"dayframe",18:"peninsula",19:"hourglass",
 25:"seagull",26:"altitude",27:"tea"
}
func read():
 windows=preload("res://scripts/library.gd").json_file("res://world/vistas.hkd")
 promenade=JSON.parse_string(FileAccess.get_file_as_string("res://world/promenade.hkd"))
 for station in promenade:
  if int(station[1])==1044263638:station[8]="中庭金球、楼上回廊与工艺展厅"
  if int(station[1])==25589595:station[8]="穿过门厅，在电梯前按 F 叫梯"
  if int(station[1])!=623740603:continue
  station[4]=-400.959
  station[5]=-997.615
  station[8]="走入正门  ·  免税店与高铁月台"
 if FileAccess.file_exists("res://world/tenants.hkd"):
  plans=JSON.parse_string(FileAccess.get_file_as_string("res://world/tenants.hkd"))
func transport_page(metro):
 var route=preload("res://scripts/flights.gd")
 var at=route.WORLD+Basis(Vector3.UP,route.ROT)*Vector3(-310.372,.0,route.CURB_Z[1])
 var angle=wrapf(route.ROT-PI*.5,-PI,PI)
 promenade.append([7,772085062,"香港機場 T1","赤鱲角",at.x,at.z,angle,"离港","走进 B 门，到值机柜台办登机牌","t1door"])
 var guide=[
  ["AIR","赤鱲角","机场快线","沿通道走进站厅，或到对面 T1"],
  ["TST","尖沙咀","荃湾线","从街口步行下楼，穿过闸机去月台"],
  ["ADM","金钟","换乘站","进入站厅，按 M 选择去向"],
  ["KWT","观塘","观塘线","从 A1 入口上楼看高架月台"],
  ["HFC","东区","港岛线","走进站内，看窗外的小区与山景"],
  ["UNI","沙田","东铁线","在露天月台等一班列车"],
  ["DIS","大屿山","迪士尼线","转身向左，沿步道走到城堡前庭"]]
 for record0 in guide:
  var k=int(metro.codes[record0[0]])
  var gate=metro.doors[metro.gate_id(k)]
  promenade.append([7,-98000-k,metro.stops[k].zh+"站",record0[1],gate.spawn[0],gate.spawn[1],gate.yaw,record0[2],record0[3],"gate_"+record0[0]])
func choose(e,idx:int):
 upper_floor=false
 tag=int(e.building_data[5]) if e.building_data.size()>=6 else -1
 tenant=int(e.city.shop_id(tag,idx)) if e.venue.is_empty() and tag>=0 and idx>=0 and idx<7 else -1
 entry_name=e.room_name
 original_tag=tenant
 var next=""
 if special_room():
  next=LANDMARKS[tag][0]
  entry_name=LANDMARKS[tag][1]
  e.room_name=entry_name
 elif TABLE.has(tenant):next=TABLE[tenant]
 assign(next)
func assign(key):
 name_key=key if plans.has(key) else ""
 plan=plans.get(name_key,{})
 size=vec(plan.size) if not plan.is_empty() else Vector3.ZERO
 since=.0
 steam_meshes.clear()
 world_clocks.clear()
 watch_time=.0
 departure_board=null
 platter=null
 platter_speed=.0
 page_shader=null
 room_shader=null
 aperture=null
 show_control=null
 opened=0
 paging=0
 flip_elapsed=.0
func vec(data:Array)->Vector3:
 return Vector3(data[0],data[1],data[2])
func active()->bool:
 return not plan.is_empty()
func fit(p:Vector3,y:float):
 # The finance suite has a video wall in front of the rear collision slab.
 # Keep the camera on the room side, including when leaving the lift.
 if upper_floor and name_key=="highmark":p.z=minf(p.z,size.z-1.18)
 return Vector3(clampf(p.x,.16-size.x,size.x-.16),clampf(p.y,y+.227,y+size.y-.141),clampf(p.z,.167-size.z,size.z-.167))
func position(e):
 var point=plan.start
 e.g.player.position=e.ORIGIN+vec(point)
 e.g.yaw=point[3]
 e.g.pitch=-.089
 e.g.avatar.rotation.y=e.g.yaw+PI
func retain(b,slug):
 # Leave only the last three visited room meshes resident. Dereferencing the
 # library entries does not touch meshes still in a camera or viewport.
 recent.erase(slug)
 recent.push_back(slug)
 while recent.size()>3:
  var victim=recent.pop_front()
  b.models.erase(victim)
  b.mats.erase(victim)
  b.texture_cache.erase(victim+"_r.png")
  b.texture_cache.erase(victim+"_l.jpg")
  for sheet in plans[victim].graphics:
   if sheet in ["briefs","dinerart","marketart","grocer","register","yaulei"]:continue
   var keep=false
   for other in recent:
    if sheet in plans[other].graphics:keep=true
   if not keep:
    b.mats.erase(sheet)
    b.texture_cache.erase(sheet+".png")
  if victim=="planetarium":b.mats.erase("dome")
  if victim=="museashop":b.mats.erase("mobilerain")
  if victim=="xiquopera":
   b.mats.erase("xiquveil")
   b.texture_cache.erase("inkcoast.png")
   for label in b.models.keys():
    if str(label).begins_with("opera_"):b.models.erase(label)
  if victim=="gazette":b.mats.erase("copyglass")
  if victim=="highmark":b.mats.erase("ledgerpane")
  if victim=="westhall":
   b.mats.erase("westboard")
   b.texture_cache.erase("departures.png")
  if victim=="cosmovinyl":b.models.erase("platter")
  if victim=="peninsula":
   b.mats.erase("storyleaf")
   b.texture_cache.erase("leaves.png")
func daylight(g):
 if not room_shader:return
 room_shader.set_shader_parameter("grade",1. if g.air.clock_id==1 else .0)
 var power=(1. if g.air.clock_id==1 else .48 if g.air.clock_id==0 else .0)*(1.-g.air.showers)
 if aperture:aperture.update(g,power)
func stock(e):
 var b=e.b
 var g=e.g
 var item=plan
 var slug=name_key
 var probe=vec(item.probe)
 var lower=Vector3(-size.x,0.,-size.z)
 retain(b,slug)
 room_shader=b.interior(slug,probe,lower,size,item.gain,item.bounce)
 b.glass_skin("coverglass",.846)
 if plan.has("window"):
  var sunlit=name_key not in ["yaulei24","cheongshing","sunny","hophings"]
  var intensity=1. if plan.window[1]<0 else (.84 if sunlit else .221)
  aperture=preload("res://scripts/windowlight.gd").new()
  aperture.mount(e,room_shader,plan,intensity)
 daylight(g)
 for art in item.graphics:
  b.print_sheet(art,"",.583,1.01)
 if slug=="peninsula":
  if not b.mats.has("storyleaf"):
   b.create("storyleaf",preload("res://shaders/folio.gdshader"),{"paper":b.tex("leaves.png")})
  page_shader=b.mats.storyleaf
  page_shader.set_shader_parameter("opening",0)
  page_shader.set_shader_parameter("moving",false)
  page_shader.set_shader_parameter("phase",.0)
 if "gazetteart" in item.graphics:
  if not b.mats.has("copyglass"):b.create("copyglass",preload("res://shaders/copyglass.gdshader"),{"sheet":b.tex("gazetteart.png")})
 if "quoteart" in item.graphics:
  if not b.mats.has("ledgerpane"):b.create("ledgerpane",preload("res://shaders/ledgerpane.gdshader"),{"sheet":b.tex("quoteart.png")})
 if "briefs" in item.graphics:
  if not b.mats.has("workglass"):b.create("workglass",preload("res://shaders/workglass.gdshader"),{"sheet":b.tex("briefs.png")})
 if not b.mats.has("citypane"):
  b.create("citypane",preload("res://shaders/threshold.gdshader"),{"patina":b.tex("flow.png")})
 var door=b.mats.citypane
 door.set_shader_parameter("upper",size)
 door.set_shader_parameter("lower",lower)
 door.set_shader_parameter("eye",probe)
 door.set_shader_parameter("night",b.day_mix)
 door.set_shader_parameter("live",false)
 door.set_shader_parameter("panorama",b.tex(slug+"_r.png"))
 if preload("res://scripts/tenant_rooms.gd").lease(e,self,door):return
 if slug=="westhall":
  if not b.mats.has("westboard"):b.create("westboard",preload("res://shaders/westboard.gdshader"),{"schedule":b.tex("wk_schedule.png"),"hall":b.tex("westhall_r.png")})
  departure_board=b.mats.westboard
  departure_board.set_shader_parameter("now_minutes",float([870,1101,1134,1270][posmod(g.air.clock_id,4)]))
  departure_board.set_shader_parameter("seconds",.0)
 if slug=="museashop":
  if not b.mats.has("mobilerain"):b.create("mobilerain",preload("res://shaders/raincolumn.gdshader"),{"panorama":b.tex("museashop_r.png")})
 if slug=="xiquopera":
  show_control=preload("res://scripts/stageplayers.gd").new()
  show_control.setup(e,b)
 if slug=="planetarium":
  show_control=preload("res://scripts/roomshows.gd").new()
  show_control.load_show(e,b,slug)
 if upper_floor and slug in ["kingway","gazette","highmark"] and tag not in [25589595,112685826,200238336,295407372,148554945]:
  var partitions=preload("res://scripts/workrooms.gd").new()
  e.room.add_child(partitions)
  var previous_far=g.cam.far
  partitions.setup(e)
  g.cam.far=previous_far
 var mesh=b.instance(slug,e.room)
 mesh.layers=2
 if item.has("window"):
  e.threshold=preload("res://scripts/threshold.gd").new()
  e.room.add_child(e.threshold)
  e.threshold.build(e,e.current,door,item.window)
  g.air.threshold=e.threshold
 var walls=StaticBody3D.new()
 e.room.add_child(walls)
 walls.collision_layer=1
 walls.collision_mask=0
 for c in item.walls:
  g.scenery.add_box(walls,vec(c),Vector3(c[3],c[4],c[5]),c[6])
 for c in item.lights:
  var lamp=OmniLight3D.new()
  lamp.position=vec(c)
  lamp.light_color=Color(c[3])
  lamp.light_energy=c[4]*.862
  lamp.light_size=.073
  lamp.shadow_enabled=g.quality>=2 and e.interior_lights.size()<2 and lamp.position.y>1.78 and slug!="planetarium"
  lamp.shadow_normal_bias=.415
  lamp.shadow_opacity=.466
  lamp.shadow_bias=.041
  lamp.shadow_blur=1.77
  lamp.light_specular=c[6]*(.472 if slug=="museashop" else .87)
  lamp.omni_range=c[5]
  lamp.omni_attenuation=1.128
  e.room.add_child(lamp)
  e.interior_lights.append(lamp)
 for row in item.fx:
  if row[0]=="clock":
   var clock=preload("res://scripts/faceclock.gd").new()
   e.room.add_child(clock)
   clock.setup(Vector3(row[1],row[2],row[3]),row[4])
   clock.advance(g.air.clock_id,.0)
   world_clocks.append(clock)
  if row[0]=="platter":
   platter=b.instance("platter",e.room,Vector3(row[1],row[2],row[3]),float(row[4].angle),Vector3.ONE,2)
   platter_speed=1. if g.sound.radio_on else .0
  if row[0]=="steam":
   var plume=MeshInstance3D.new()
   var vapour=QuadMesh.new()
   var h=float(row[4].get("height",.285))
   vapour.size=Vector2(h*.474,h)
   vapour.material=b.mats.steam
   plume.mesh=vapour
   plume.layers=2
   plume.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   e.room.add_child(plume)
   plume.position=Vector3(row[1],row[2]+h*.5-.015,row[3])
   steam_meshes.append(plume)
 for row in item.staff:
  var sit=row[5] in ["type","mouse","meeting","discuss","phone","sit","dine","book","study"]
  var person=e.add_passenger(row[0],Vector3(row[1],row[2],row[3]),row[4],sit,row[5]=="phone")
  person.name=row[0]+"_"+row[5]
  person.work("watch" if row[5]=="sit" and slug=="planetarium" else row[5],row[6],row[7])
 if show_control:return
 preload("res://scripts/shop_interior.gd").furnish(e,slug,room_shader,size)
 var env=g.air.env
 var luxury=slug in ["museashop","hotelcourt","estuary","mantle"]
 env.ambient_light_color=Color("c3d4e9" if upper_floor else "d5e1e9" if luxury else "e1e8f2")
 env.ambient_light_energy=.298 if upper_floor else .257 if luxury else .31
 env.adjustment_contrast=1.088
 env.adjustment_saturation=.996
 env.glow_hdr_threshold=1.131
 env.glow_intensity=.347
 env.ssao_radius=1.725
 env.ssao_power=1.69
 env.ssao_intensity=3.683
 env.ssao_detail=2.668
 env.ssao_light_affect=.786
 env.ssil_enabled=g.quality==2 and not OS.get_cmdline_user_args().has("--no-ssil")
 env.ssil_radius=2.856
 env.ssil_intensity=1.614
 env.ssil_normal_rejection=.874
 env.ssil_sharpness=.826
 if g.quality>0 and DisplayServer.get_name()!="headless" and not OS.get_cmdline_user_args().has("--no-foyer-gloss"):
  var plate=preload("res://scripts/roomfloor.gd").new()
  e.room.add_child(plate)
  plate.install(e,mesh,room_shader,.703 if luxury else .352 if not upper_floor else .241)
func smoke(e):
 if not steam_meshes.is_empty():
  var p=e.g.cam.position-e.ORIGIN
  for cloud in steam_meshes:
   var flat=p-cloud.position
   cloud.rotation.y=atan2(flat.x,flat.z)
func office_at() -> String:
 # The tenant follows the entered address, even after returning via the roof.
 if tag==112685826:return "kingway"
 var financial=tag in [25589595,148554945,32530560,148554953,148554950,107324767,107336261,233135907,233135925,1324863902]
 var media=tag in [200238336,148859038,152073851]
 if media and plans.has("gazette"):return "gazette"
 if financial and plans.has("highmark"):return "highmark"
 var bucket=posmod((tag>>3)+tag*193+13,9)
 if plans.has("gazette") and bucket in [0,3,7]:return "gazette"
 if plans.has("highmark") and bucket in [1,6,8]:return "highmark"
 return "kingway"

func lift(e,destination=""):
 if e.current!=1 or not plans.has("kingway") or e.ride_id>=0 or special_room():return
 if is_instance_valid(e.threshold):
  e.threshold.close()
  e.threshold=null
 e.g.air.threshold=null
 e.g.city.visible=false
 e.g.scenery.visible=false
 e.g.cars.visible=false
 upper_floor=not upper_floor
 if upper_floor:
  assign(office_at() if destination=="" else destination)
  e.room_name=entry_name.get_slice(" · ",0)+"  ·  "+str(maxi(1,e.upper_number))+"F"
 else:
  assign("")
  e.lift_return=maxi(0,e.lift_number)
  e.room_name=entry_name
 e.make_room(1)
 if is_instance_valid(e.interior):e.interior.position_player()
 elif upper_floor:position(e)
 else:
  e.g.player.position=e.ORIGIN+Vector3(.0,.047,1.735)
  e.g.yaw=.0
  e.g.pitch=-.05
  e.g.avatar.rotation.y=PI
 e.g.camera_reset=true
 e.g.motion=Vector3.ZERO
 e.g.fall=.0
 e.g.grounded=true
 e.g.jump_buffer=.0
 e.g.armed=false
 e.g.player.reset_physics_interpolation()
 e.g.sound.cue("chime",-4.)
 e.g.notice(e.room_name)
 e.g.fade_in(.399)
func reset():
 assign("")
 upper_floor=false
 tenant=-1
 tag=-1
func hints(idx:int):
 if name_key=="westhall":return "F   返回离港大堂   ·   Q   候车"
 if active() and plan.has("hint"):return "Q   "+str(plan.hint)
 if special_room():return "E   离开"
 if idx==1:
  if upper_floor:return "F   查看工作简报    ·    Q   天台"
  var next_office=office_at()
  var destination="去研究部" if next_office=="highmark" else "去编辑部" if next_office=="gazette" else "去设计室"
  return "F   "+destination+"    ·    Q   天台"
 return "Q   "+["坐下吃菠萝油","搭电梯去天台","休息到下一时段","买一杯冻柠茶","试听唱片","休息到白天","坐下喝奶茶","离开车站","离开车厢"][idx]


func finish_visit(e):
 if audition:
  e.g.sound.radio_on=previous_music
  audition=false
func toggle_listen(e):
 if not audition:return
 e.g.sound.radio()
 e.ride_label="銀河唱片  ·  失重夜航   /   "+("播放中" if e.g.sound.radio_on else "已暂停")
func action(e)->bool:
 if not active():return false
 var g=e.g
 var verb=plan.get("action","")
 if verb=="" or verb=="office":return false
 if plan.has("seat"):
  if verb=="vinyl":
   previous_music=g.sound.radio_on
   audition=true
   g.sound.radio_on=true
  e.start_break()
  e.ride_label=plan.get("break",e.room_name)
  if audition:
   e.ride_total=300.
   e.ride_label="銀河唱片  ·  失重夜航   /   播放中"
  if plan.has("views"):
   e.ride_total=600.
   art_title(e)
  if page_shader!=null:
   e.ride_total=300.
   page_title(e)
  return true
 var captions={"soda":"带走了一盒冻柠茶","market":"买了一袋水果和鲜奶","fruit":"买了一袋鲜橙","shop":"买了一瓶汽水","book":"翻开一本《维港散步》","pastry":"带走了一对新鲜出炉的蛋挞"}
 g.notice(plan.get("receipt",captions.get(verb,e.room_name)))
 g.sound.cue("chime",-4.)
 return true
func page_title(e):
 var headings=["渡轮靠岸之前","沿着斜路走","在最后一班船上"]
 e.ride_label="《维港散步》   "+str(opened+1)+" / 3    "+headings[opened]
func art_title(e):
 e.ride_label=str(plan.title)+"   ·   "+str(opened+1)+" / "+str(plan.views.size())+"    "+str(plan.captions[opened])
func page(e,direction:int):
 if plan.has("views") and e.ride_id==5:
  opened=posmod(opened+direction,plan.views.size())
  e.cam_az=.0
  e.cam_el=.0
  e.ride_time=.0
  art_title(e)
  e.g.fade_in(.207)
  return
 if page_shader==null or e.ride_id!=5 or paging!=0:return
 paging=direction
 flip_elapsed=.0
 page_shader.set_shader_parameter("opening",opened if direction==1 else posmod(opened-1,3))
 page_shader.set_shader_parameter("phase",.0 if direction==1 else 1.)
 page_shader.set_shader_parameter("moving",true)
 e.ride_time=fmod(e.ride_time,123.)
 e.g.sound.cue("ticket",-11.)
func update_exhibit(e,dt:float):
 if show_control:show_control.advance(dt,opened)
 if not world_clocks.is_empty():
  watch_time+=dt
  for watch in world_clocks:
   if is_instance_valid(watch):watch.advance(e.g.air.clock_id,watch_time)
 if departure_board:departure_board.set_shader_parameter("seconds",watch_time)
 if is_instance_valid(platter):
  var desired=1. if e.g.sound.radio_on else .0
  var velocity=4.16 if desired>.5 else 2.447
  var ramp=minf(dt,absf(desired-platter_speed)/velocity)
  var final_speed=move_toward(platter_speed,desired,velocity*dt)
  var spin=(platter_speed+final_speed)*.5*ramp+final_speed*(dt-ramp)
  platter.rotate_y(-TAU*spin*(5./9.))
  platter_speed=final_speed
 if page_shader==null or paging==0:return
 flip_elapsed+=dt
 var t=minf(1.,flip_elapsed/.616)
 if t>=1.:
  opened=posmod(opened+paging,3)
  paging=0
  if e.ride_id==5:page_title(e)
  page_shader.set_shader_parameter("opening",opened)
  page_shader.set_shader_parameter("moving",false)
  page_shader.set_shader_parameter("phase",.0)
 else:
  page_shader.set_shader_parameter("phase",t if paging>0 else 1.-t)

func visit_seat(e,cam:Camera3D):
 var p=plan.views[opened] if plan.has("views") else plan.seat
 var head=e.ORIGIN+vec(p)+(.177 if page_shader!=null or plan.has("views") or audition else 1.)*Vector3(.019*sin(e.ride_time*.218),.003*sin(e.ride_time*1.147),0.)
 var at=e.ORIGIN+Vector3(p[3],p[4],p[5])
 cam.position=head
 cam.look_at(at,Vector3.UP)
 cam.rotate_y(e.cam_az)
 cam.rotate_object_local(Vector3.RIGHT,e.cam_el)
 cam.fov=p[6]


func arrive(g,index:int):
 if index<0 or index>=promenade.size():return
 var row=promenade[index]
 if g.panel!="":g.close_panel()
 g.warp(row[4],row[5],row[6],false)
 g.point_way=Vector2.INF
 g.atlas.set_point(Vector2.ZERO,g.point_way)
 g.sound.cue("ticket")
 g.tutorial=0.
 var key=str(row[9]) if row.size()>=10 else ""
 var clue="按 E 进楼" if LANDMARKS.has(int(row[1])) else "按 E 进店"
 if key in ["kingway","highmark","gazette"]:clue="E "+str(row[8])
 if key=="westhall":
  g.pitch=.179
  clue="向前走进正门，或按 E"
 if key=="t1door":
  g.pitch=-.03
  clue="向前走进 B 门，或按 E"
 elif key.begins_with("gate_"):clue="向前走进车站，或按 E"
 g.notice(row[2]+"   /   "+clue,3.8)


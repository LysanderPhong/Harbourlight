extends "res://scripts/guest_layout.gd"
const EDGES=[-11.2,-5.,3.18,13.02]
const Fittings=preload("res://scripts/floor_interiors.gd")
var home=0
var portals=[]
var sun
var panorama
const Cloth=preload("res://scripts/linen.gd")
var drapes=[[],[],[]]
var closed=[false,false,false]
var room_lamps=[[],[],[]]
var service=preload("res://scripts/room_service.gd").new()
var reading_lights=[true,true,true]
func build():
 home=Fittings.house(e)
 detail=str(e.hotel.floor_number)+"F    酒店客房层"
 scheme=e.hotel.layout()
 if scheme>=0:
  floor_plan(self)
  room_view()
  sun=daylight()
  adapt()
  return
 bevel_panels=true
 trace_layout="guest12"
 deck(.0,Vector4(4.26,4.8,4.1,.682),"edcca4")
 start=Vector3(.0,.046,3.176)
 var centre=Vector3(.91,0.,-3.8)
 block(centre-Vector3.UP*.119,Vector3(24.44,.238,16.4),["786052","a88362","8b745b","593f36","826754","aa9579"][home],WOOD)
 box(centre+Vector3.UP*3.616,Vector3(24.43,.144,16.41),"d6ccb8",PANEL)
 for x in [EDGES[0],EDGES[3]]:
  block(Vector3(x,1.8,-3.8),Vector3(.16,3.6,16.4),"574137",WOOD)
 for x in [EDGES[1],EDGES[2]]:block(Vector3(x,1.79,-6.),Vector3(.17,3.6,12.),"c7bcaa",PANEL)
 block(Vector3(.91,1.84,4.311),Vector3(24.48,3.68,.18),"513729",WOOD)
 box(Vector3(.91,.009,2.118),Vector3(24.,.018,3.03),Fittings.INKS[home],FABRIC)
 for z in [.743,3.484]:
  for n in 3:box(Vector3(.91,.0191,z+n*.027),Vector3(24.,.003,.012),BRASS,METAL)
  strip(Vector3(.91,3.482,z),Vector3(24.,.048,.043),"ffe3a3",2.34)
 for x in [-10.,-6.4,-3.8,2.7,5.77,9.3,12.4]:
  post(Vector3(x,3.491,2.),.111,.076,BRASS,METAL)
  post(Vector3(x,3.44,2.),.083,.01,"fff2ca",PANEL,3.2)
  lamp(Vector3(x,3.1,1.73),"ffe0b0",1.8,5.)
  box(Vector3(x,1.82,4.195),Vector3(.062,3.51,.055),BRASS,METAL)
 for x in [-.515,.515]:box(Vector3(x,1.27,4.128),Vector3(1.017,2.54,.12),"98856e",METAL)
 text3("12    /    LOBBY   ↓",Vector3(.0,2.818,4.099),.221,PAPER,PI,2.636)
 for i in 3:bedroom(i)
 if not publish_surfaces and DisplayServer.get_name()!="headless":Fittings.new().guest(self,home)
 room_view()
 for x in [-10.21,11.81]:plant(Vector3(x,.0,3.19),1.834)
 sun=daylight()
 adapt()
func bedroom(i):
 var x=axes[i]
 var door_z=fronts[i]
 var family=(home+i)%Fittings.INKS.size()
 var tone=Fittings.INKS[family]
 var timber=Fittings.LACQUER[home]
 var a=edges[i]+.094
 var b0=edges[i+1]-.094
 var w=b0-a
 for side in [-1.,1.]:
  var stop=x+side*.736
  var end=b0 if side>.0 else a
  var at=Vector3((end+stop)*.5,1.774,door_z)
  block(at,Vector3(absf(end-stop),3.545,.206),"c4ad8b",PANEL)
  box(Vector3(stop,1.32,door_z+.052),Vector3(.083,2.64,.239),"453329",WOOD)
  box(Vector3(stop,1.31,door_z+.182),Vector3(.026,2.62,.031),BRASS,METAL)
 block(Vector3(x,3.068,door_z),Vector3(1.532,.923,.214),"69462b",WOOD)
 box(Vector3(x-1.21,1.621,door_z+.139),Vector3(.671,.382,.052),tone,PANEL)
 text3(str(e.hotel.room_number(i)),Vector3(x-1.21,1.62,door_z+.181),.18,PAPER,.0,.538)
 strip(Vector3(x-1.21,1.411,door_z+.142),Vector3(.65,.022,.047),"ffdc9a",1.945)
 strip(Vector3(x,2.65,door_z+.147),Vector3(1.413,.031,.045),"ffdc9a",2.4)
 var door=MeshInstance3D.new()
 var material=StandardMaterial3D.new()
 material.albedo_color=Color(timber)
 material.albedo_texture=b.tex("wood_table_diff.jpg")
 material.roughness=.461
 door.mesh=BoxMesh.new()
 door.mesh.size=Vector3(1.462,2.621,.079)
 door.material_override=material
 door.position=Vector3(x,1.315,door_z)
 door.layers=2
 add_child(door)
 portals.append(door)
 for sign0 in [-1.,1.]:
  var handle=MeshInstance3D.new()
  handle.mesh=BoxMesh.new()
  handle.mesh.size=Vector3(.238,.041,.14)
  var brass=StandardMaterial3D.new()
  brass.albedo_color=Color(BRASS)
  brass.metallic=.76
  handle.material_override=brass
  handle.position=Vector3(-.439,-.28,sign0*.081)
  door.add_child(handle)
 var middle=(a+b0)*.5
 hull(Vector3(middle,1.614,-11.71),Vector3(w,3.27,.15))
 box(Vector3(middle,1.767,-11.719),Vector3(w,3.518,.017),"a6c7d2",GLASS)


 for j in 6:box(Vector3(a+w*j/5.,1.764,-11.661),Vector3(.047,3.563,.104),"403a35",METAL)
 box(Vector3(middle,.14,-11.562),Vector3(w,.28,.38),"4a332b",WOOD)
 for side in [-1.,1.]:
  if not publish_surfaces:
   for curtain in 5:
    var node=Cloth.add(self,Cloth.drape(),Vector3(middle+side*(w*.5-.488),0.,-11.297+.043*curtain),Basis.IDENTITY,"c7b6a0","967d54",3)
    drapes[i].append([node,side,w,middle,curtain])
  if side<0.:rod(Vector3(a,3.548,-11.051),Vector3(b0,3.548,-11.051),.023,BRASS)
  var xx=middle+side*(w*.5-.22)
  box(Vector3(xx,3.414,-5.923+door_z*.5),Vector3(.412,.253,11.64+door_z),"c9b495",WOOD)
  strip(Vector3(xx-side*.212,3.429,-5.93+door_z*.5),Vector3(.022,.058,11.593+door_z),"ffd694",2.618)
 if scheme>=0:
  furnish(self,i,a,b0,family)
  return
 # Alcove shower, vanity and luggage console flank an unobstructed entry.
 var bath=a+1.07
 block(Vector3(bath,1.386,-3.078),Vector3(2.14,2.772,.106),"b9b0a2",MARBLE)
 block(Vector3(a+2.124,1.29,-2.451),Vector3(.078,2.58,1.244),"a4c8ca",GLASS)
 block(Vector3(a+.311,.481,-1.392),Vector3(.619,.961,1.916),"cebda3",MARBLE)
 box(Vector3(a+.108,1.728,-1.43),Vector3(.042,1.226,1.582),"a3b7bf",METAL)
 strip(Vector3(a+.17,2.369,-1.43),Vector3(.086,.036,1.62),"fff3da",2.262)
 post(Vector3(a+.389,1.011,-1.41),.241,.157,WHITE,MARBLE)
 post(Vector3(a+1.17,2.356,-2.782),.17,.031,SILVER,METAL)
 block(Vector3(b0-.386,.412,-1.191),Vector3(.742,.822,1.893),"774824",WOOD)
 box(Vector3(b0-.398,.847,-1.191),Vector3(.784,.048,1.953),"cfc4ab",MARBLE)
 cups(Vector3(b0-.427,.886,-1.19))
 # Wall-mounted shower set, folded towels, pump bottles and stone ledge.
 var rail=Vector3(a+1.17,.0,-2.941)
 rod(rail+Vector3.UP*.914,rail+Vector3.UP*2.354,.018,SILVER)
 rod(rail+Vector3.UP*2.354,Vector3(a+1.17,2.354,-2.782),.018,SILVER)
 for k in 3:
  var bottle=Vector3(a+.327,.965,-1.846+k*.132)
  post(bottle+Vector3.UP*.077,.045,.154,["314742","573321","cbae83"][k],METAL)
  post(bottle+Vector3.UP*.171,.018,.044,BRASS,METAL)
  post(bottle+Vector3.UP*.077,.046,.069,"e7d9c6",PANEL)
  if not publish_surfaces:Cloth.pillow(self,Vector3(a+.382,1.014+.093*k,-.784),Vector3(.37,.101,.441),Basis.IDENTITY,"eee4d5","d5c5aa")
 for j in 7:
  box(Vector3(b0-.418,.493,-1.956+j*.255),Vector3(.737,.047,.065),BRASS,METAL)
 box(Vector3(middle,3.477,-10.928),Vector3(w,.179,.114),"816448",WOOD)
 var head=a+.143
 box(Vector3(head,1.049,-5.519),Vector3(.186,2.093,4.329),tone,FABRIC)
 for j in 17:box(Vector3(head+.106,1.134,-7.506+j*.248),Vector3(.026,1.902,.015),"977a57",METAL)
 strip(Vector3(head+.016,2.131,-5.519),Vector3(.121,.036,4.341),"ffcf84",2.58)
 box(Vector3(head+2.136,.011,-5.548),Vector3(4.189,.022,4.736),Fittings.RUGS[family],FABRIC)
 for j in 3:
  var m=.052+j*.044
  var c=tone if j==1 else "d6bc8e"
  for side in [-1.,1.]:
   box(Vector3(head+2.136,.025,-5.548+side*(2.36-m)),Vector3(4.189-2.*m,.004,.019),c,FABRIC)
   box(Vector3(head+2.136+side*(2.09-m),.025,-5.548),Vector3(.02,.004,4.736-2.*m),c,FABRIC)
 for k in 6:
  var dz=-7.126+k*.642
  box(Vector3(head+.121,1.28,dz),Vector3(.048,1.602,.617),tone,FABRIC)
  if not publish_surfaces:
   Cloth.pillow(self,Vector3(head+.16,1.314,dz),Vector3(1.47,.123,.59),Basis(Vector3.BACK,PI*.5),tone,"ba9d73")
 # Keep the solid backing and retain the old relief's lightmap indices.
 box(Vector3(head,2.793,-5.519),Vector3(.114,1.077,3.65),"655542",WOOD)
 box(Vector3(head+.064,2.793,-5.519),Vector3(.021,1.018,3.593),"c5b399",PANEL)
 invisible_proxy=true
 for j in 74:
  var f=j/73.
  var h=.211+.23*absf(sin(f*6.2+i))+.068*sin(f*31.)+.046*sin(f*71.)
  var pos=Vector3(head+.084,2.356,-7.241+3.441*f)
  box(pos+Vector3.UP*h*.5,Vector3(.024,h,.048),tone,PANEL)
  box(pos+Vector3(.022,.107,.0),Vector3(.034,.095+.062*sin(f*17.),.046),"9d8867",METAL)
 part(1,Vector3(head+.128,3.042,-6.277),Vector3(.289,.032,.289),Basis(Vector3.BACK,PI*.5),BRASS,METAL,.12)
 invisible_proxy=false
 for j in (2 if i==1 else 1):
  var z=-5.538 if i!=1 else -4.636-j*1.832
  var bw=1.353 if i==1 else 2.15
  var base=Vector3(head+1.337,.0,z)
  block(base+Vector3.UP*.193,Vector3(2.292,.33,bw-.072),"40312d",WOOD)
  box(base+Vector3.UP*.341,Vector3(2.361,.079,bw+.03),tone,FABRIC)
  hull(base+Vector3.UP*.532,Vector3(2.39,.427,bw+.086))
  # Irradiance proxies keep the bedding footprint in the offline bake.
  invisible_proxy=true
  box(base+Vector3.UP*.537,Vector3(2.362,.321,bw),WHITE,FABRIC)
  box(base+Vector3(.19,.723,.0),Vector3(1.968,.125,bw+.047),WHITE,FABRIC)
  invisible_proxy=false
  if not publish_surfaces:
   Cloth.pillow(self,base+Vector3.UP*.519,Vector3(2.32,.346,bw-.048),Basis.IDENTITY,"efede3","d9d3c6")
   Cloth.dress(self,base,bw,tone)
 for s in [-1.,1.]:
  var p0=Vector3(head+.477,.0,-5.519+s*1.931)
  block(p0+Vector3.UP*.293,Vector3(.617,.586,.471),timber,WOOD)
  post(p0+Vector3.UP*.814,.031,.468,BRASS,METAL)
  post(p0+Vector3.UP*1.075,.179,.298,"ffe0b7",FABRIC,1.082)
  for dy in [.919,1.229]:post(p0+Vector3.UP*dy,.185,.017,BRASS)
  post(p0+Vector3.UP*.607,.116,.029,BRASS)
  for j in 18:
   var angle=TAU*j/18.
   post(p0+Vector3(.179*sin(angle),1.075,.179*cos(angle)),.006,.296,"eed5a1",FABRIC)
  magazines(p0+Vector3(.181,.595,.01),.04,2)
  lamp(p0+Vector3.UP*1.237,"ffbd79",.917,3.05)
  box(p0+Vector3(.316,-.02+.379,.0),Vector3(.028,.056,.192),BRASS,METAL)
 box(Vector3(b0-.119,1.68,-5.416),Vector3(.219,3.36,3.91),"5d4836",WOOD)
 for j in 32:
  box(Vector3(b0-.237,1.76,-7.281+j*.12),Vector3(.039,3.26,.047),"88684d",WOOD)
 for h in [.178,2.979]:
  strip(Vector3(b0-.258,h,-5.416),Vector3(.014,.016,3.762),"f4c799",1.03)
 box(Vector3(b0-.279,1.671,-5.416),Vector3(.106,1.174,2.092),"101720",METAL)
 preload("res://scripts/display_finish.gd").lcd(self,Vector3(b0-.337,1.671,-5.416),-PI*.5,2.063,1.153,4,i)
 block(Vector3(b0-.354,.326,-5.416),Vector3(.691,.65,3.129),"b9a48c",MARBLE)
 magazines(Vector3(b0-.49,.651,-4.412),.096,4)
 post(Vector3(b0-.501,.801,-6.494),.126,.303,tone,MARBLE)
 for j in 8:
  var tip=Vector3(b0-.531+.121*sin(j*1.9),1.101+.077*cos(j*1.82),-6.498+.162*cos(j*1.611))
  rod(Vector3(b0-.5,.934,-6.494),tip,.004,"384f34",BASIC)
  part(2,tip,Vector3(.105,.071,.095),Basis.IDENTITY,"e5bcbd" if j%2 else WHITE,FABRIC,.04)
 plant(Vector3(a+1.,.0,-10.364),1.724)
 salon(Vector3(b0-1.123,.0,-9.38),-PI*.5,2 if i!=2 else 3,tone,"705040")
 # A clear top leaves room for the tray. Keep its support in the light bake.
 var table=Vector3(b0-2.339,.0,-9.4)
 hull(table+Vector3.UP*.231,Vector3(.756,.479,.75))
 post(table+Vector3.UP*.028,.229,.056,CHARCOAL)
 post(table+Vector3.UP*.224,.095,.412,BRASS)
 post(table+Vector3.UP*.412,.399,.039,BRASS)
 post(table+Vector3.UP*.448,.399,.052,"e8d5ae",MARBLE)
 if not publish_surfaces:service.register(self,i,table+Vector3.UP*.474)
 if i==2:
  salon(Vector3(b0-3.53,.0,-9.49),PI*.5,2,"916a49","5b4036")
  block(Vector3(a+2.9,.301,-10.01),Vector3(2.18,.601,1.053),WHITE,MARBLE)
  box(Vector3(a+2.9,.614,-10.01),Vector3(1.987,.028,.848),"76b2be",GLASS)
  post(Vector3(a+1.662,.44,-10.01),.033,.883,BRASS,METAL)
  block(Vector3(x-.596,1.396,-7.193),Vector3(2.326,2.791,.132),"634432",WOOD)
  for j in 14:box(Vector3(x-1.65+j*.16,1.403,-7.112),Vector3(.048,2.77,.056),BRASS,METAL)
 else:
  block(Vector3(a+.531,.364,-8.773),Vector3(.975,.732,1.72),"824d39",WOOD)
  magazines(Vector3(a+.46,.761,-8.699))
 for z in [-1.778,-5.316,-9.233]:
  room_lamps[i].append(lamp(Vector3(x,3.045,z),"ffdfb8",1.087,5.42,z==-5.316))
  post(Vector3(x,3.472,z),.162,.102,"ffdcab",METAL,1.22)
 # Cove and soft wall washers, off the main axis.
 lamp(Vector3(a+1.596,2.971,-5.516),"ffd4a4",.643,3.8)
 lamp(Vector3(b0-1.274,2.842,-8.884),"edc999",.547,3.24)
func adapt():
 super.adapt()
 if not sun:return
 var clock=g.air.clock_id
 sun.rotation=Basis.looking_at(Vector3(-.356,-.244,1.).normalized(),Vector3.UP).get_euler()
 mood(.782)
 sun.light_energy=[2.15,2.61,.56,.0][clock]
 sun.light_color=Color("ffdbb0")
 if panorama:panorama.set_shader_parameter("night",g.air.night)
func room_view():
 if publish_surfaces or DisplayServer.get_name()=="headless":return
 var view=MeshInstance3D.new()
 view.mesh=QuadMesh.new()
 view.mesh.size=Vector2(26.6,3.67)
 view.mesh.center_offset=Vector3(0.,1.82,-11.847)
 view.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 view.layers=2
 panorama=ShaderMaterial.new()
 panorama.shader=preload("res://shaders/threshold.gdshader")
 panorama.set_shader_parameter("upper",Vector3(13.3,3.64,11.847))
 panorama.set_shader_parameter("lower",Vector3(-13.3,0,-11.847))
 panorama.set_shader_parameter("patina",b.tex("flow.png"))
 panorama.set_shader_parameter("panorama",b.tex("coveview1.png"))
 view.material_override=panorama
 add_child(view)
 e.threshold=preload("res://scripts/threshold.gd").new()
 e.room.add_child(e.threshold)
 e.threshold.build(e,12,panorama,[3.64,-1])
 if scheme>=0 and e.threshold.running:
  e.threshold.centre.y+=e.hotel.view_height()-39.54
  e.threshold.elevated=e.hotel.view_height()>3.
 g.air.threshold=e.threshold

func room_id():
 var q=local()
 var i=0 if q.x<edges[1] else 1 if q.x<edges[2] else 2
 return -1 if q.z>fronts[i]-.219 else i
func tick(dt:float):
 total+=dt
 var q=local()
 var active_room=room_id()
 detail=str(e.hotel.floor_number)+"F    "+("酒店客房层" if active_room<0 else str(e.hotel.room_number(active_room))+"    "+e.hotel.NAMES[active_room])
 for i in 3:
  for entry in drapes[i]:
   var row=entry[0]
   var spread=(entry[2]*.5-.54)*entry[4]/4. if closed[i] else .043*entry[4]
   var target=entry[3]+entry[1]*(entry[2]*.5-.49-spread)
   row.position.x=move_toward(row.position.x,target,dt*2.32)
  for l in room_lamps[i]:l.light_energy=move_toward(l.light_energy,1.087 if reading_lights[i] else .013,dt*2.71)
  var near=absf(q.x-axes[i])<1.64 and absf(q.z-fronts[i])<2.65
  portals[i].position.x=move_toward(portals[i].position.x,axes[i]+(1.438 if near else 0.),dt*5.67)
func fit(q:Vector3):
 var i=room_id()
 if i>=0 and q.z<fronts[i]:q.x=clampf(q.x,edges[i]+.16,edges[i+1]-.16)
 return Vector3(clampf(q.x,-10.97,12.8),clampf(q.y,.127,3.38),clampf(q.z,-11.46,rear-.2))
func label()->String:
 var id=room_id()
 if id<0:return "乘电梯回大堂"
 if not e.hotel.owns(id):return "入住  "+str(e.hotel.room_number(id))+"    "+e.hotel.NAMES[id]
 return "在房内休息"
func hints()->String:
 if room_id()<0:return "走近门牌参观三间客房    ·    Q 返回大堂"
 var i=room_id()
 if service.near(i,local()):return service.hint(i)+"    ·    Q 返回大堂"
 if local().z< -7.1:return ("F  拉开窗帘" if closed[i] else "F  合上窗帘")+"    ·    Q 返回大堂"
 return ("F  休息灯光" if reading_lights[i] else "F  明亮灯光")+"   ·   窗边可拉帘   ·   Q 回大堂"
func interact():
 var id=room_id()
 if id<0:e.hotel.move(e,false)
 elif not e.hotel.owns(id):
  e.hotel.reserve(id)
  g.sound.cue("chime")
  g.notice("已入住  "+str(e.hotel.room_number(id))+"    "+e.hotel.NAMES[id])
 else:
  e.hotel.rested+=1
  g.fade_in(.82)
  g.sound.cue("chime")
  g.notice("休息完毕    "+e.hotel.NAMES[id]+"    仍保留黄昏时段")
func use():
 var i=room_id()
 if i<0:interact()
 elif service.near(i,local()):
  g.notice(service.cycle(i))
  g.sound.cue("chime",-7.)
 elif local().z< -7.1:
  closed[i]=not closed[i]
  g.sound.cue("door",-12.)
 else:
  reading_lights[i]=not reading_lights[i]
  g.sound.cue("click",-8.)
func action():e.hotel.move(e,false)

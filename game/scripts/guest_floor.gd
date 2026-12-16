extends "res://scripts/hospitality.gd"
const EDGES=[-11.2,-5.,3.18,13.02]
const HUES=["284552","746054","314c45"]
var portals=[]
var sun
var panorama
func build():
 detail="12F    酒店客房层"
 trace_layout="guest12"
 deck(.0,Vector4(4.26,4.8,4.1,.682),"edcca4")
 start=Vector3(.0,.046,3.176)
 var centre=Vector3(.91,0.,-3.8)
 block(centre-Vector3.UP*.119,Vector3(24.44,.238,16.4),"9a7656",WOOD)
 box(centre+Vector3.UP*3.616,Vector3(24.43,.144,16.41),"f3e4cf",PANEL)
 for x in [EDGES[0],EDGES[3]]:
  block(Vector3(x,1.8,-3.8),Vector3(.16,3.6,16.4),"574137",WOOD)
 for x in [EDGES[1],EDGES[2]]:block(Vector3(x,1.79,-6.),Vector3(.17,3.6,12.),"e0cdb2",PANEL)
 block(Vector3(.91,1.84,4.311),Vector3(24.48,3.68,.18),"513729",WOOD)
 box(Vector3(.91,.009,2.118),Vector3(24.,.018,3.03),"39434a",FABRIC)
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
 room_view()
 for x in [-10.21,11.81]:plant(Vector3(x,.0,3.19),1.834)
 sun=daylight()
 adapt()
func bedroom(i):
 var x=e.hotel.AXES[i]
 var tone=HUES[i]
 var a=EDGES[i]+.094
 var b0=EDGES[i+1]-.094
 var w=b0-a
 for side in [-1.,1.]:
  var stop=x+side*.736
  var end=b0 if side>.0 else a
  var at=Vector3((end+stop)*.5,1.774,.0)
  block(at,Vector3(absf(end-stop),3.545,.206),"c4ad8b",PANEL)
  box(Vector3(stop,1.32,.052),Vector3(.083,2.64,.239),"453329",WOOD)
  box(Vector3(stop,1.31,.182),Vector3(.026,2.62,.031),BRASS,METAL)
 block(Vector3(x,3.068,.0),Vector3(1.532,.923,.214),"69462b",WOOD)
 box(Vector3(x-1.21,1.621,.139),Vector3(.671,.382,.052),tone,PANEL)
 text3("120"+str(i+1),Vector3(x-1.21,1.62,.181),.18,PAPER,.0,.538)
 strip(Vector3(x-1.21,1.411,.142),Vector3(.65,.022,.047),"ffdc9a",1.945)
 strip(Vector3(x,2.65,.147),Vector3(1.413,.031,.045),"ffdc9a",2.4)
 var door=MeshInstance3D.new()
 var material=StandardMaterial3D.new()
 material.albedo_color=Color("744d37")
 material.albedo_texture=b.tex("wood_table_diff.jpg")
 material.roughness=.461
 door.mesh=BoxMesh.new()
 door.mesh.size=Vector3(1.462,2.621,.079)
 door.material_override=material
 door.position=Vector3(x,1.315,0.)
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
  for j in 10:
   post(Vector3(middle+side*(w*.5-.089-.099*j),1.811,-11.31+.043*(j%2)),.075,3.541,"c4b398" if j%2==0 else "eddfca",FABRIC)
  var xx=middle+side*(w*.5-.22)
  box(Vector3(xx,3.414,-5.923),Vector3(.412,.253,11.64),"c9b495",WOOD)
  strip(Vector3(xx-side*.212,3.429,-5.93),Vector3(.022,.058,11.593),"ffd694",2.618)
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
 var head=a+.143
 box(Vector3(head,1.049,-5.519),Vector3(.186,2.093,4.329),tone,FABRIC)
 for j in 17:box(Vector3(head+.106,1.134,-7.506+j*.248),Vector3(.026,1.902,.015),"977a57",METAL)
 strip(Vector3(head+.016,2.131,-5.519),Vector3(.121,.036,4.341),"ffcf84",2.58)
 box(Vector3(head+2.136,.013,-5.548),Vector3(4.189,.026,4.736),"b69d79",FABRIC)
 for j in (2 if i==1 else 1):
  var z=-5.538 if i!=1 else -4.636-j*1.832
  var bw=1.353 if i==1 else 2.15
  var base=Vector3(head+1.337,.0,z)
  block(base+Vector3.UP*.231,Vector3(2.394,.417,bw+.06),"624137",WOOD)
  box(base+Vector3.UP*.524,Vector3(2.356,.275,bw),WHITE,FABRIC)
  box(base+Vector3(.193,.683,0),Vector3(1.984,.163,bw+.072),"f5eddf",FABRIC)
  for j0 in range(13):
   box(base+Vector3(.14,.753,-bw*.48+j0*bw*.08),Vector3(1.703,.039,.016),"f9f3ec",FABRIC)
  box(base+Vector3(.729,.791,.0),Vector3(.428,.051,bw+.098),tone,FABRIC)
  for s in [-1.,1.]:
   part(0,base+Vector3(-.857,.811,s*bw*.237),Vector3(.536,.217,bw*.446),Basis(Vector3.BACK,-.341),"fff7e6",FABRIC,.0)
   part(0,base+Vector3(-.497,.892,s*bw*.206),Vector3(.291,.346,.356),Basis(Vector3.BACK,-.444),tone,FABRIC,.0)
 for s in [-1.,1.]:
  var p0=Vector3(head+.477,.0,-5.519+s*1.931)
  block(p0+Vector3.UP*.293,Vector3(.617,.586,.471),"72452b",WOOD)
  post(p0+Vector3.UP*.814,.031,.468,BRASS,METAL)
  post(p0+Vector3.UP*1.075,.179,.298,"ffe0b7",FABRIC,1.082)
  lamp(p0+Vector3.UP*1.237,"ffbd79",1.347,3.34)
 box(Vector3(b0-.119,1.68,-5.416),Vector3(.219,3.36,3.91),"805839",WOOD)
 box(Vector3(b0-.279,1.671,-5.416),Vector3(.106,1.174,2.092),"101720",METAL)
 preload("res://scripts/display_finish.gd").lcd(self,Vector3(b0-.337,1.671,-5.416),-PI*.5,2.063,1.153,4,i)
 block(Vector3(b0-.354,.326,-5.416),Vector3(.691,.65,3.129),"b9a48c",MARBLE)
 plant(Vector3(a+1.,.0,-10.364),1.724)
 salon(Vector3(b0-1.123,.0,-9.38),-PI*.5,2 if i!=2 else 3,tone,"705040")
 table_low(Vector3(b0-2.339,.0,-9.4),.798,"e8d5ae")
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
  lamp(Vector3(x,3.045,z),"ffdaaa",1.736,5.897)
  post(Vector3(x,3.472,z),.162,.102,"ffdcab",METAL,1.596)
func adapt():
 super.adapt()
 if not sun:return
 var clock=g.air.clock_id
 sun.rotation=Basis.looking_at(Vector3(-.356,-.244,1.).normalized(),Vector3.UP).get_euler()
 sun.light_energy=[2.42,3.15,.62,.0][clock]
 sun.light_color=Color("ffce94")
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
 g.air.threshold=e.threshold

func room_id():
 var q=local()
 if q.z>-.219:return -1
 return 0 if q.x<EDGES[1] else 1 if q.x<EDGES[2] else 2
func tick(dt:float):
 total+=dt
 var q=local()
 for i in 3:
  var near=absf(q.x-e.hotel.AXES[i])<1.64 and absf(q.z)<2.65
  portals[i].position.x=move_toward(portals[i].position.x,e.hotel.AXES[i]+(1.438 if near else 0.),dt*5.67)
func fit(q:Vector3):
 var i=room_id()
 if i>=0 and q.z<.0:q.x=clampf(q.x,EDGES[i]+.16,EDGES[i+1]-.16)
 return Vector3(clampf(q.x,-10.97,12.8),clampf(q.y,.127,3.38),clampf(q.z,-11.46,4.112))
func label()->String:
 var id=room_id()
 if id<0:return "乘电梯回大堂"
 if id!=e.hotel.booked():return "入住  120"+str(id+1)+"    "+e.hotel.NAMES[id]
 return "在房内休息"
func hints()->String:
 if room_id()<0:return "走近门牌参观三间客房    ·    Q 返回大堂"
 return "沿房门返回走廊    ·    Q 返回大堂"
func interact():
 var id=room_id()
 if id<0:e.hotel.move(e,false)
 elif id!=e.hotel.booked():
  e.hotel.reservations[e.hotel.address]=id
  g.sound.cue("chime")
  g.notice("已入住  120"+str(id+1)+"    "+e.hotel.NAMES[id])
 else:
  e.hotel.rested+=1
  g.fade_in(.82)
  g.sound.cue("chime")
  g.notice("休息完毕    "+e.hotel.NAMES[id]+"    仍保留黄昏时段")
func use():interact()
func action():e.hotel.move(e,false)

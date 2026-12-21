extends RefCounted

# Destinations are independent of the ordered goods on the station cart.
const SPOTS={
 "LHP":[153.46,109.69,1.36,"海岸望远镜"],
 "TUM":[-86.,43.45,PI-.169,"栗子档"],
 "FAN":[19.22,98.44,-PI*.5,"果栏"],
 "SUN":[12.8,25.2,PI*.5,"夕照亭"]
}
const GOLD="ecab5b"
const DARK="34282a"
const WHITE="fff1d5"
var code:String
var anchor:Transform3D
var worker
var display
var elapsed=.0
var ready=.0
var tone

func build(k,id,heading):
 code=id
 var pt=SPOTS[id]
 var pos=Basis(Vector3.UP,heading)*Vector3(pt[0],0,pt[1])
 k.at(pos.x,pos.z,heading+pt[2])
 anchor=k.global_transform*k.frame
 match code:
  "LHP","SUN":
   # Face out over the water. At Sunny Bay use the gap between two benches.
   if code=="SUN":
    k.frame=k.frame.translated_local(Vector3(.96,0,1.71))
    k.frame.basis=k.frame.basis*Basis(Vector3.UP,-.602)
    k.frame.origin.y=k.ground(k.frame.origin)
    anchor=k.global_transform*k.frame
   lookout(k)
  "TUM","FAN":
   if id=="TUM":roaster(k)
   else:
    k.box(0,1.111,.961,1.061,.24,.034,"752e1a")
    k.words(0,1.115,.988,"試 食    •    TASTING",.084)
   worker=preload("res://scripts/human.gd").new()
   k.add_child(worker)
   worker.build("ho" if id=="TUM" else "cho",false)
   worker.transform=k.frame.translated_local(Vector3(0,0,-.549))
   worker.position.y=k.ground(worker.position)
   worker.work("chef" if id=="TUM" else "till",2,.51)
   for mesh in worker.find_children("*","MeshInstance3D",true,false):
    mesh.layers=2
    mesh.visibility_range_end=54.
    mesh.visibility_range_end_margin=6.
   worker.animate(.016,.0,false,false,.0)
   display=MeshInstance3D.new()
   display.mesh=BoxMesh.new()
   display.mesh.size=Vector3(.265,.211,.169)
   tone=StandardMaterial3D.new()
   tone.albedo_color=Color("dfa467" if id=="TUM" else "ffba45")
   display.mesh.material=tone
   display.transform=k.frame.translated_local(Vector3(.529,1.045,.67) if id=="TUM" else Vector3(0,1.239,.69))
   display.layers=2
   display.visible=false
   k.add_child(display)
   preload("res://scripts/suburb_partner/errands.gd").decorate(display)

func lookout(k):
 var jade="1f615f"
 k.bar(Vector3.ZERO,Vector3.UP*.094,.241,jade)
 k.post(0,0,1.33,.071,jade)
 k.bar(Vector3(0,1.11,0),Vector3(0,1.336,0),.126,GOLD)
 k.bar(Vector3(-.207,1.31,0),Vector3(.207,1.31,0),.113,jade)
 for s in [-1.,1.]:
  k.bar(Vector3(s*.17,1.31,0),Vector3(s*.17,1.555,0),.032,jade)
  k.bar(Vector3(s*.074,1.549,-.286),Vector3(s*.074,1.549,.255),.07,jade)
  k.bar(Vector3(s*.074,1.549,.198),Vector3(s*.074,1.549,.27),.079,GOLD)
  k.bar(Vector3(s*.074,1.549,.234),Vector3(s*.074,1.549,.276),.053,"122d3e")
  k.bar(Vector3(s*.074,1.549,-.314),Vector3(s*.074,1.549,-.212),.045,DARK)
 k.box(0,1.55,0,.355,.091,.25,jade)
 k.box(0,1.089,-.091,.411,.193,.057,jade)
 k.words(0,1.091,-.125,"觀 景 鏡",.074,WHITE,PI)

func roaster(k):
 var red="932e1a"
 k.block(k.frame.translated_local(Vector3(0,.536,0)),Vector3(2.13,1.19,1.647))
 k.box(0,.481,.375,2.08,.791,.791,red,false,"metal")
 k.box(0,.897,.375,2.12,.066,.852,"bfa885",false,"metal")
 k.box(0,.531,.791,1.98,.556,.044,DARK)
 k.words(0,.627,.819,"炭 火 炒 栗 子",.212)
 k.words(0,.384,.819,"HOT  CHESTNUTS",.125,GOLD)
 for x in [-.882,.882]:
  k.bar(Vector3(x,.138,-.02),Vector3(x,.138,.771),.186,DARK)
  k.post(x,-.244,2.407,.046,DARK)
 k.box(0,2.363,.097,2.44,.125,1.804,red)
 k.box(0,2.18,.946,2.44,.31,.102,red)
 k.words(0,2.18,1.011,"即 炒 即 賣    /    栗 子",.162)
 k.box(0,2.076,.856,2.39,.041,.084,WHITE,false,"lit")
 var centre=Vector3(-.418,.937,.347)
 k.bar(centre,centre+Vector3.UP*.161,.409,DARK)
 k.bar(centre+Vector3.UP*.136,centre+Vector3.UP*.168,.423,GOLD)
 for i in 88:
  var phi=i*2.4
  var r=.37*sqrt(i/88.)
  var p=centre+Vector3(r*cos(phi),.258-.205*r,r*sin(phi))
  k.add("fruit",k.frame.translated_local(p).scaled_local(Vector3(.096,.087,.108)),["622916","93351b","a9622c"][i%3],65)
 k.light(0,2.016,.78,3.77,1.31,"ffbe85")

func nearby(p):
 var v=anchor.affine_inverse()*p
 if absf(v.y)>1.19:return false
 if worker==null:return Vector2(v.x,v.z).length()<1.95
 return absf(v.x)<1.45 and v.z>.67 and v.z<2.56

func tick(g,dt):
 if worker==null:return
 if ready>0.:
  ready=maxf(0.,ready-dt)
  if ready==0.:display.visible=true
 if worker.global_position.distance_squared_to(g.player.position)>3364.:return
 elapsed+=dt
 if elapsed<.06:return
 worker.animate(elapsed,.0,false,false,.0)
 elapsed=.0

func hint():
 if worker==null:return "在夕照亭远眺山景" if code=="SUN" else "用海岸望远镜看海"
 if ready>0.:return "等店主装袋"
 if display.visible:return "拿一袋热栗子" if code=="TUM" else "拿一份鲜果试食"
 return "请师傅炒一袋栗子" if code=="TUM" else "试试今日鲜果"

func visit(g,memory):
 if worker==null:
  g.start_photo()
  g.fixed_origin=anchor*Vector3(0,1.55,.44)
  g.cam.position=g.fixed_origin
  g.photo_yaw=anchor.basis.get_euler().y+PI
  g.photo_pitch=-.028
  g.photo_fov=32.
  g.update_camera(.016)
  g.notice(("山景取景" if code=="SUN" else "海岸取景")+"   ·   滚轮变焦    F12 留影    P 返回",3.8)
 elif ready>0.:
  g.notice("等多陣，就快好喇。",1.2)
  return
 elif not display.visible:
  ready=1.7 if code=="TUM" else .93
  g.notice("炒到爆口先至香！" if code=="TUM" else "試吓今日嘅生果。",1.7)
  return
 else:
  display.visible=false
  g.notice("小心熱！牛皮紙袋裡還有炭火香。" if code=="TUM" else "爽脆清甜。店主又給你添了一塊。",3.1)
 memory["visit_"+code]=true

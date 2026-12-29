extends "res://scripts/stationkit.gd"
# Independent buffers keep metro_air primitive IDs stable.
const BLUE="092952"
const SUN="ffcd3a"
const SEA="00675e"
const DOORS=[-25.,25.,65.,105.]
var hall
var leaves=[]
var meal=false
var case_node
var case_t=0.
var selected=-1
var riding=false
var bus_return=Vector2.ZERO
var bus_time=0.
var thresholds={}
var controls={}
func install(t,key):
 hall=t
 t.add_child(self)
 if t.preparing:
  begin_interior(t.e)
  t.subtasks.append_array(sections())
  t.subtasks.append(finish_interior)
 else:
  setup(t.e)
  t.g.cam.far=3430.
func p(x,y,z):return hall.p(x,y,z)
func build():
 for section in sections():section.call()

func sections():
 if not hall.kai_service.is_empty():return [coach]
 deck(hall.h,Vector4(7.45,6.3,11.,.72),"d0dbee")
 return [frontage,northern,mezzanine,departure_deck,amenities,coach,gangway_portals]

func gangway_portals():
 for lane in hall.gangways:
  var end=Vector3(lane[0],hall.h+.177-.632*lane[3]/hall.RUNS[lane[4]],lane[2]+lane[1]*lane[3])
  thresholds[lane[4]]=Transform3D(Basis(Vector3.UP,PI if lane[1]<0 else 0.),end)
  var mid=(end.z+lane[2])*.5
  for s in [-1.,1.]:
   hull(Vector3(lane[0]+s*1.54,hall.h+1.,mid),Vector3(.12,3.4,lane[3]))
  var last=Vector3(lane[0],hall.h,lane[2])
  beam(last+Vector3.UP*2.76,end+Vector3.UP*2.58,3.21,.14,SHELL,PANEL)
  beam(last+Vector3.UP*.055,end-Vector3.UP*.122,3.21,.19,STEEL,METAL)
  for i in range(8,int(lane[3]),14):
   var foot=last.lerp(end,i/lane[3])
   var lift=foot.y+14.262-.23
   post(foot-Vector3.UP*(lift*.5+.22),.228,lift,STEEL)
   box(foot-Vector3.UP*.185,Vector3(3.16,.226,.531),STEEL,METAL)
  for s in [-1.,1.]:
   var offset=Vector3(1.51*s,1.29,0)
   beam(last+offset,end+offset-Vector3.UP*.177,.065,2.81,"90b9cf",GLASS)
   beam(last+offset,end+offset-Vector3.UP*.177,.11,.111,SILVER,METAL)
   for i in range(1,int(lane[3]/3.)):
    var center=last.lerp(end,i*3./lane[3])+offset
    box(center,Vector3(.12,2.81,.113),SHELL,PANEL)
func glass_wall(x,a,c):
 if c<=a:return
 var z=(a+c)*.5
 var w=c-a
 hull(p(x,2.,z),Vector3(.14,4.,w))
 box(p(x,2.09,z),Vector3(.052,4.18,w),"9bc2d5",GLASS)
 for y in [.16,1.04,1.18,3.95]:
  box(p(x,y,z),Vector3(.094,.063,w),SILVER,METAL)
 var count=ceili(w/2.7)
 for i in count+1:
  box(p(x,2.09,a+i*w/count),Vector3(.122,4.18,.095),STEEL,METAL)
func frontage():
 for span in [[-48.,-2.59],[2.59,128.]]:
  var a=span[0]
  var c=span[1]
  var mid=(a+c)*.5
  floorplate(20.52,32.,hall.MID+a,hall.MID+c,hall.h,"89949d",false)
  box(p(22.11,.003,mid),Vector3(3.14,.013,c-a),"424b54",PANEL)
  # The back of the airport station meets the elevated kerb at a sealed
  # acoustic facade. The central link remains clear in both directions.
  block(p(20.55,-.89,mid),Vector3(.29,14.54,c-a),"344351",METAL)
  var bays=ceili((c-a)/2.63)
  var size_z=(c-a)/bays
  for bay in bays:
   var zz=a+size_z*(bay+.5)
   box(p(20.712,2.62,zz),Vector3(.046,4.29,size_z-.026),"b8c7cc" if bay%3 else "b3c3c8",PANEL)
   for yy in [1.22,3.68]:box(p(20.744,yy,zz),Vector3(.022,.026,size_z),"4d6470",METAL)
   for slat in 8:
    box(p(20.744,5.+slat*.17,zz),Vector3(.13,.069,size_z-.035),"73868e",METAL)
  strip(p(20.79,4.71,mid),Vector3(.08,.078,c-a),WARM,1.43)
  box(p(20.763,.238,mid),Vector3(.134,.476,c-a),STEEL,METAL)
  for z in DOORS:
   if z<a or z>c:continue
   var no=DOORS.find(z)+1
   var zz=a+3.+roundf((z-a-3.)/6.)*6.
   zz=zz+3. if zz<z else zz-3.
   panel(p(20.85,2.46,zz),4.51,"一號客運大樓    離港","Terminal 1    /    Departures     "+str(no),PI*.5,SUN,1.18,BLUE)
   box(p(20.846,1.49,zz),Vector3(.096,.43,4.51),SEA,PANEL)
   text3("機場快綫   Airport Express   "+("→" if zz>0 else "←"),p(20.912,1.49,zz),.202,SHELL,PI*.5,4.18).shaded=false
  for end in [a,c]:
   if absf(end)>3.:block(p(26.26,3.79,end),Vector3(11.52,5.17,.12),BLUE,PANEL)
  for end in [a,c]:block(p(26.28,.61,end),Vector3(11.5,1.22,.12),STEEL,METAL)
  box(p(26.3,6.44,mid),Vector3(11.5,.23,c-a),SHELL,PANEL)
  for i in int((c-a)/6.):
   var z=a+3.+i*6.
   strip(p(26.2,6.29,z),Vector3(8.8,.06,.132),WARM,1.83)
   box(p(23.78,.017,z),Vector3(.114,.013,5.45),SUN)
   post(p(21.2,3.18,z),.154,6.36,STEEL)
   if i%2==0:lamp(p(28.,5.82,z),WARM,2.4,11.)
  var cut=a
  for z in DOORS:
   if z<a or z>c:continue
   glass_wall(32.,cut,z-2.1)
   vestibule(z,DOORS.find(z)+1)
   cut=z+2.1
  glass_wall(32.,cut,c)
 for z in range(49,128,3):
  box(p(32.,9.67,z),Vector3(.06,10.99,3.),"a7c5d7",GLASS)
  box(p(32.,9.67,z),Vector3(.162,11.,.119),STEEL,METAL)
 for y in [4.18,6.5,8.8,11.1,13.4,15.1]:
  box(p(32.,y,88.),Vector3(.22,.117,80.),STEEL,METAL)
 for z in [-18.,18.,54.,90.,126.]:
  for x in [43.,79.,115.]:
   post(p(x,14.43,z),.55,1.21,SHELL,PANEL)
   for s in [-1.,1.]:
    rod(p(x,13.56,z),p(x,16.58,z+2.86*s),.126,SHELL)
 for i in 12:
  var x=32.+i*7.66667
  for j in 15:
   var z=97.+2.*j
   var a=hall.wings.aisles.ceiling(z,false)
   var c=hall.wings.aisles.ceiling(z+2.,false)
   beam(p(x,a-.22,z),p(x+7.67,c-.22,z+2.),.099,.129,"3b4a50",METAL)
func vestibule(z,id):
 for side in [-1.,1.]:
  var edge=z+side*2.21
  block(p(30.12,1.58,edge),Vector3(3.86,3.16,.09),"89acbd",GLASS)
  for xx in [28.2,30.1,32.]:box(p(xx,1.58,edge),Vector3(.117,3.16,.128),SILVER,METAL)
  for y in [.12,1.,3.08]:box(p(30.1,y,edge),Vector3(3.9,.087,.113),STEEL,METAL)
  post(p(25.1,.5,z+side*2.42),.117,1.,SILVER,METAL)
 box(p(30.08,3.24,z),Vector3(4.09,.17,4.64),SHELL,PANEL)
 box(p(30.12,.013,z),Vector3(4.2,.022,4.27),"273848",FABRIC)
 for x in [28.22,32.]:
  box(p(x,2.95,z),Vector3(.271,.41,4.45),STEEL,METAL)
  strip(p(x-.148,2.89,z),Vector3(.041,.057,1.19),JADE)
  for side in [-1.,1.]:
   var leaf=Node3D.new()
   add_child(leaf)
   leaf.position=p(x,0.,z+side*1.04)
   leaves.append([leaf,z,side])
   var mesh=BoxMesh.new()
   mesh.size=Vector3(.052,2.74,2.054)
   var mat=StandardMaterial3D.new()
   mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
   mat.albedo_color=Color(.48,.73,.85,.28)
   mat.roughness=.13
   mesh.material=mat
   var mi=MeshInstance3D.new()
   mi.mesh=mesh
   mi.layers=2
   mi.position.y=1.37
   leaf.add_child(mi)
   for y in [.15,1.11,1.22,2.68]:
    var bar=MeshInstance3D.new()
    bar.mesh=BoxMesh.new()
    bar.mesh.size=Vector3(.077,.048,2.05)
    bar.layers=2
    bar.position.y=y
    leaf.add_child(bar)
 panel(p(28.,3.61,z),4.52,str(id)+"   一號客運大樓","Terminal 1    •    Departures",-PI*.5,SUN,.88,BLUE)
 if z==25.:
  panel(p(32.42,3.53,z),5.1,"出口 B    ↑    T2","Terminal 2    /    511 – 525",PI*.5,SUN,.94,BLUE)
 else:panel(p(32.42,3.53,z),4.3,"出口   "+str(id),"Exit    /    Road",PI*.5,SUN,.81,BLUE)
func northern():
 # Explicit north check point. A common cross corridor behind the exit
 # desks leads south to the East Hall without crossing passenger queues.
 for span in [[48.,58.],[70.,128.]]:
  var z=(span[0]+span[1])*.5
  var w=span[1]-span[0]
  block(p(106.,2.46,z),Vector3(.31,4.92,w),"b3c8d1",GLASS)
  for y in [.15,1.16,4.82]:box(p(106.,y,z),Vector3(.47,.13,w),STEEL,METAL)
 for x in [106.,112.8,118.6]:
  var title=["離港  北","Departures North"] if x<110. else (["保安檢查","Security"] if x<115. else ["出境檢查","Immigration"])
  panel(p(x,3.57,64.),11.85,title[0],title[1],-PI*.5,SUN,1.26,BLUE)
  for z in [59.,69.]:rod(p(x,4.19,z),p(x,5.38,z),.038,SILVER)
 box(p(112.,5.43,64.),Vector3(15.8,.19,12.33),SHELL,PANEL)
 for x in range(106,121,2):
  strip(p(x,5.28,64.),Vector3(.27,.071,11.9),WHITE)
  if x%4==0:lamp(p(x,4.7,64.),WHITE,3.,9.)
 for z in [60.,64.,68.]:
  for s in [-1.,1.]:
   var k=z+s*.83
   for x in [106.,118.6]:
    block(p(x,.54,k),Vector3(2.04,1.08,.37),SILVER,METAL)
    box(p(x,1.31,k),Vector3(.16,.55,.32),BLACK,PANEL)
    strip(p(x-.12,1.33,k),Vector3(.071,.3,.209),JADE)
   block(p(112.8,1.24,k),Vector3(1.15,2.48,.216),SHELL,PANEL)
   strip(p(112.2,1.23,k),Vector3(.026,2.4,.031),JADE)
  box(p(112.8,2.49,z),Vector3(1.15,.21,1.9),SHELL,PANEL)
  block(p(112.8,.446,z+1.95),Vector3(6.62,.89,1.44),SILVER,METAL)
  box(p(112.8,1.41,z+1.95),Vector3(2.53,1.1,1.55),SHELL,PANEL)
  for s in [-1.,1.]:
   box(p(112.8+s*1.28,1.28,z+1.95),Vector3(.045,.76,1.21),BLACK,FABRIC)
   for i in 12:box(p(112.8+s*(1.38+i*.157),.913,z+1.95),Vector3(.12,.06,1.36),BLADE,METAL)
   box(p(112.8+s*2.29,1.013,z+1.95),Vector3(.75,.15,.88),"6796ab",PANEL)
  person("ho",p(116.,0,z+1.73),PI*.5)
 # The north exit faces apron glazing. Put the turn on the sightline
 # first, then repeat it in the direction of travel.
 for z in [60.,64.,68.]:
  panel(p(123.69,2.06,z),3.56,"←  登機閘口  ·  捷運","All gates   /   APM",-PI*.5,SUN,.86,BLUE)
 for v in [58.,39.,21.]:
  panel(p(122.03,3.22,v),3.36,"↑  登機閘口","East Hall  •  Gates",0.,SUN,.87,BLUE)
  for x in [120.91,123.15]:rod(p(x,3.65,v),p(x,5.46,v),.036,SILVER)
 for k in range(13,63,3):
  strip(p(123.62,.64,k),Vector3(.074,.077,2.94),JADE,.48)
  for side in [-1,1]:
   beam(p(122.04+side*.34,.024,k+.34),p(122.04,.024,k-.31),.096,.012,SUN,PANEL)
 panel(p(122.03,3.28,11.8),3.48,"登機閘口  →","Gates  /  APM",0.,SUN,.96,BLUE)
 for z in [56.,72.,88.,104.,120.]:
  for j in range(2):
   var q=p(50.,0.,z+j*1.4)
   block(q+Vector3.UP*.59,Vector3(.61,1.18,.93),SILVER,METAL)
   box(q+Vector3.UP*1.46,Vector3(.14,.56,.89),BLACK,PANEL)
   panel(q+Vector3(-.093,1.46,0.),.838,"自助登記","Check-in",-PI*.5,JADE,.399,BLUE)
   strip(q+Vector3(-.316,.837,0.),Vector3(.04,.043,.471),JADE)
  var screen_z=98. if z==104. else z
  var screen=p(38.,3.12,screen_z)
  block(screen,Vector3(.25,3.83,7.5),BLACK,METAL)
  for k in [-2.8,2.8]:post(p(38.,.61,screen_z+k),.091,1.22,SILVER)
  if hall.boards:hall.boards.place(screen-Vector3.RIGHT*.15,-PI*.5,7.36,3.69)
 for z in [-40.,-24.,-8.,8.,24.,40.,56.,72.,88.,104.,120.]:
  var x=52.8
  var row=hall.ROWS1[roundi((z+40.)/16.)]
  var base=p(x,1.,z)
  block(base,Vector3(.66,2.,1.21),hall.row_color(row),PANEL)
  panel(base+Vector3(-.36,.45,0.),1.16,row+"   行李託運","Bag drop",-PI*.5,SUN,.62,BLUE)
  strip(base+Vector3(-.345,.928,0.),Vector3(.064,.054,1.05),JADE)
  controls[row]=Vector2(51.65,z)
  block(p(54.13,.47,z),Vector3(1.88,.94,1.18),STEEL,METAL)
  box(p(54.13,.95,z),Vector3(1.89,.043,1.),BLACK,FABRIC)
  if row in ["A","B","C"]:
   var kiosk=p(64.,0.,z-6.98)
   block(kiosk+Vector3.UP*.536,Vector3(.84,1.072,.57),SEA,PANEL)
   box(kiosk+Vector3.UP*1.39,Vector3(.923,.54,.23),BLACK,METAL)
   panel(kiosk+Vector3(0,1.39,.142),.89,row+"  自助登記","Cathay Pacific",0.,JADE,.451,SEA)
   strip(kiosk+Vector3(0,.849,.306),Vector3(.35,.037,.04),JADE)


func mezzanine():
 stairs(97.,hall.MID+67.,hall.MID+94.,hall.h,hall.h+9.36,3.6,true,"838d91")
 floorplate(89.,105.6,hall.MID+94.,hall.MID+124.,hall.h+9.36,"bbc1bf")
 for x in [89.,105.6]:
  block(p(x,9.93,109.),Vector3(.09,1.16,30.),"89b8ca",GLASS)
  box(p(x,10.54,109.),Vector3(.11,.11,30.),SILVER,METAL)
  for z in [95.,108.,123.]:
   post(p(x,4.64,z),.263,9.29,SHELL,PANEL)
   hull(p(x,1.,z),Vector3(.49,2.,.49))
 for x in [95.12,98.88]:
  hull(p(x,4.9,80.5),Vector3(.09,11.,27.))
  beam(p(x,1.1,67.),p(x,10.46,94.),.114,.104,SILVER,METAL)
 for x in [92.,102.27]:block(p(x,9.93,94.),Vector3(6.15,1.16,.08),"a5bfce",GLASS)
 block(p(97.3,9.94,124.),Vector3(16.67,1.18,.12),"91b9c7",GLASS)
 panel(p(97.,3.28,66.3),4.44,"餐飲  ↑  L8","Restaurants",PI,SUN,.96,BLUE)
 for x in [91.8,102.5]:
  for z in [98.,103.,108.,113.]:
   post(p(x,9.75,z),.111,.78,STEEL)
   post(p(x,10.17,z),.824,.086,"be966c",WOOD)
   hull(p(x,9.76,z),Vector3(1.54,.84,1.54))
   for s in [-1.,1.]:seats(p(x,9.36,z+s*1.39),2,PI if s>0 else 0.,"366d67")
 block(p(97.,9.93,117.),Vector3(12.,1.15,1.45),"b08455",WOOD)
 block(p(97.,11.44,121.),Vector3(14.,4.15,.4),"38251a",WOOD)
 panel(p(97.,12.65,119.5),10.7,"港式茶餐廳","Milk tea    •    Noodles    •    Bakery",PI,SUN,1.13,"234f45")
 for j in 9:
  box(p(92.2+j*1.18,11.44,120.66),Vector3(1.,1.19,.14),"fff3ca",PANEL,0.,.81)

 for j in 3:
  var cx=93.+4.*j
  panel(p(cx,11.53,120.39),3.68,["菠蘿油","雲吞麵","凍奶茶"][j],["Pineapple bun   $26","Wonton noodles   $58","Milk tea   $24"][j],PI,SUN,.84,"213932")
  for k in 4:
   var dish=p(cx+(k-1.5)*.51,10.54,116.62)
   post(dish,.202,.042,"efe5d5",PANEL)
   post(dish+Vector3.UP*.081,.146,.135,["c48935","dad2bd","855331"][j],PANEL)
 for x in [94.,100.]:
  person("lei",p(x,9.36,118.),PI)
  lamp(p(x,13.07,116.),WARM,3.,9.)
func amenities():
 panel(p(88.7,hall.LOWER+3.42,32.),6.24,"接機大堂  B","Arrivals B   /   Airport Express",PI*.5,JADE,1.21,BLUE)
 for z in [12.,30.]:
  var root0=p(99.25 if z==30. else 96.,hall.LOWER,z)
  block(root0+Vector3.UP*.529,Vector3(1.3,1.058,4.),SHELL,PANEL)
  panel(root0+Vector3(.68,.65,0.),3.61,"旅客諮詢","Information",PI*.5,JADE,.69,SEA)
  person("lei",root0-Vector3.RIGHT*1.35,PI*.5)
 for x in [181.,292.,481.,646.]:
  var a=p(x,0.,6.9)
  block(a+Vector3.UP*.568,Vector3(3.7,1.136,.742),STEEL,METAL)
  for j in range(-2,3):
   var at=a+Vector3(j*.65,1.18,0.)
   box(at,Vector3(.32,.106,.26),BLACK,METAL)
   strip(at+Vector3.UP*.061,Vector3(.2,.015,.084),JADE)
  panel(a+Vector3(0,.7,-.39),3.45,"充電   •   飲用水","Charging    /    Water",PI,SUN,.751,BLUE)
  post(a+Vector3(1.48,1.42,0),.062,.65,SILVER)
  box(a+Vector3(1.48,1.73,-.14),Vector3(.108,.09,.42),SILVER,METAL)
 lounge_build()
var admitted=-1
var order_ready=false
func lounge_build():
 const OAK="936340"
 const JADE0="133e3c"
 var q=p(612.,0.,-31.)
 for side in [-1.,1.]:
  block(q+Vector3(side*15.4,2.32,-1.1),Vector3(.18,4.64,15.8),OAK,WOOD)
  block(q+Vector3(side*8.8,2.26,6.8),Vector3(13.22,4.52,.12),"92b6c2",GLASS)
  for j in 8:
   post(q+Vector3(side*(2.22+j*1.88),2.25,6.8),.061,4.5,"ac905c",METAL)
  strip(q+Vector3(side*8.8,3.21,6.77),Vector3(13.2,.063,.12),WARM,1.3)
 box(q+Vector3(0,4.71,-1.1),Vector3(31.,.22,16.),JADE0,PANEL)
 box(q+Vector3(0,.007,-1.1),Vector3(30.6,.014,15.65),"374644",FABRIC)
 for j in 49:
  var x0=(j-24)*.625
  box(q+Vector3(x0,4.47,-1.1),Vector3(.238,.31,15.7),OAK,WOOD)
  if j%7==3:
   strip(q+Vector3(x0,4.27,-1.1),Vector3(.094,.048,15.),WARM,1.6)
   lamp(q+Vector3(x0,3.9,-1.),"ffdea1",2.46,8.6)
 panel(q+Vector3(0,3.84,6.92),10.8,"西大堂    •    貴賓室","West Hall    /    The Lounge",0.,SUN,1.14,JADE0)
 block(q+Vector3.UP*.55,Vector3(4.,1.1,.9),OAK,WOOD)
 box(q+Vector3.UP*1.13,Vector3(4.12,.105,1.02),SHELL,MARBLE)
 box(q+Vector3(.69,1.44,0),Vector3(.77,.48,.092),STEEL,METAL)
 strip(q+Vector3(0,.165,.468),Vector3(3.86,.042,.022),WARM,1.62)
 person("yan",q-Vector3.BACK*1.15,0.)
 for x in [600.,604.,608.]:
  for z in [-28.,-34.]:
   var center=p(x,.0,z)
   post(center+Vector3.UP*.33,.13,.66,STEEL)
   post(center+Vector3.UP*.69,.74,.074,"e6d9bf",MARBLE)
   post(center+Vector3(.25,.811,.0),.078,.159,SHELL,PANEL)
   post(center+Vector3(.25,.894,.0),.063,.012,"663916",PANEL)
   hull(center+Vector3.UP*.38,Vector3(1.35,.76,1.35))
   for side in [-1.,1.]:
    var seat=center+Vector3(0,0,side*1.42)
    block(seat+Vector3.UP*.248,Vector3(1.45,.47,.88),JADE0,FABRIC)
    box(seat+Vector3(0,.696,side*.37),Vector3(1.46,.722,.19),"37615d",FABRIC)
    for arm in [-1.,1.]:box(seat+Vector3(arm*.68,.584,0),Vector3(.134,.28,.85),OAK,WOOD)
    if side<0. and x==600.:person("chi" if z< -30. else "ho",seat,0.,true)
 for j in 3:
  var pos=p(624.,.0,-28.-j*3.85)
  block(pos+Vector3.UP*.54,Vector3(1.24,1.08,3.82),OAK,WOOD)
  box(pos+Vector3.UP*1.12,Vector3(1.42,.109,3.82),SHELL,MARBLE)
  panel(pos+Vector3(2.86,2.36,0),3.72,["茶點","雲吞麵","飲品"][j],["Dim Sum","Noodle Bar","Drinks"][j],-PI*.5,SUN,.97,JADE0)
  for i in 5:
   var dish=pos+Vector3(0,1.2,(i-2)*.67)
   post(dish,.258,.062,SHELL,PANEL)
   post(dish+Vector3.UP*.084,.193,.116,["edbe76","cf964a","968375"][j],PANEL)
   post(dish+Vector3.UP*2.56,.019,1.44,BLACK)
   post(dish+Vector3.UP*1.794,.196,.19,"b58049",METAL)
   strip(dish+Vector3.UP*1.686,Vector3(.21,.037,.21),WARM,1.8)
 person("wan",p(625.63,0.,-32.),-PI*.5)
 if hall.boards:hall.boards.place(p(597.,2.46,-32.),PI*.5,6.4,2.68)
func claim_near(v):
 for z in [5.93,14.193,29.31,37.66]:
  if absf(v.x-125.)<8.6 and absf(absf(v.y-z)-2.22)<.77:return true
 return false
func level(q):
 var z=q.z-hall.MID
 if q.y<hall.h-.5:return NAN
 if absf(q.x-46.15)<1.91 and z>=74. and z<94.:
  var step=hall.h+(z-74.)*.328
  if q.y>=step-.24:return step
 if q.y>hall.h+6.16 and z>=94. and z<=124.1 and q.x>=44.2 and q.x<87.1 and (q.x>=47.98 or z<=99.):return hall.h+6.56
 if absf(q.x-97.)<1.88 and z>=67. and z<94.:
  var y=hall.h+(z-67.)*9.36/27.
  if q.y>=y-.18:return y
 if q.x>=88.98 and q.x<=105.65 and z>=94. and z<=124.1 and q.y>hall.h+8.95:return hall.h+9.36
 return NAN
func zone(v):
 if riding:return "bus_seat"
 if remote:
  var point=hall.stands.cabin.inverse*hall.local()
  if point.z< -3.4:return "remote_return"
  var on_platform=point.z>15.91 and point.z<18.4 and absf(point.x)<3.38 and absf(point.y-hall.stands.cabin.drop)<.42
  return "remote_door" if on_platform else "remote_cabin"
 var dy=hall.local().y-hall.h
 if (absf(dy)<.52 or absf(dy-6.56)<.52) and v.distance_to(Vector2(50.,112.4))<1.62:return "northlift"
 if absf(dy-6.56)<.6 and v.x>48. and v.x<87. and v.y>=94. and v.y<124.:
  if v.x>54. and v.x<83. and v.y>114.8 and v.y<117.65:return "check"
  return "express"
 if hall.local().y>hall.h+8.95 and v.distance_to(Vector2(97.,115.3))<1.68:return "meal"
 if dy>8.95 and v.x>89. and v.x<106. and v.y>=94. and v.y<124.:return "foodcourt"
 if absf(hall.local().y-hall.h)>.78:return ""
 if v.x>621.6 and v.x<623.6 and v.y< -26. and v.y> -37.7:return "buffet"
 if v.distance_to(Vector2(612.,-29.7))<1.28:return "lounge"
 for x in [181.,292.,481.,646.]:
  if absf(v.x-x)<1.92 and v.y>4.99 and v.y<6.4:return "refresh"
 if v.x>51.02 and v.x<52.43 and absf(v.y-hall.check_spot(hall.flight_pick).y)<.65:return "t1bag"
 return ""
func act(k):
 if k=="lounge":
  admitted=hall.flight_pick
  order_ready=false
  g.notice(hall.traveller()[1]+"   已登记    左侧休息区    右侧自助餐")
  return
 if k=="buffet":
  if admitted!=hall.flight_pick:
   g.notice("请先在贵宾室前台登记所选航班")
   return
  order_ready=true
  g.notice("已领取 "+("茶点" if hall.xy().y> -30. else "云吞面" if hall.xy().y> -34. else "饮品")+"    ·    "+hall.traveller()[1]+"  "+hall.traveller()[4]+" 号口")
  return
 if k=="meal":meal=true
 if k=="t1bag":
  if hall.ticket<0 or hall.screened or hall.schedule[hall.ticket][9]!="T1":
   g.notice("请先在一号客运大楼办理值机")
   return
  if hall.bag_accepted or case_t>0.:
   g.notice("行李已受理")
   return
  if not case_node:case_node=b.instance("carryon2",self,Vector3.ZERO,0.,Vector3.ONE,2)
  selected=hall.ticket
  case_t=2.2
  case_node.visible=true
 g.sound.cue("ticket")
 g.notice({"meal":"已取餐　港式奶茶与菠萝包","lounge":"贵宾室接待处　请出示邀请函","refresh":"已补充饮用水并为手机充电","t1bag":"正在读取行李标签"}[k])
func advance(dt):
 var v=hall.xy()
 if riding and bus_time>0.:
  bus_time=maxf(.0,bus_time-dt)
  var u=1.-bus_time/duration
  # Four-second acceleration and braking, constant cruise speed in between.
  var r=(1.65 if kai_path else 4.)/duration
  var f=u*u/(2.*r) if u<r else u-r*.5 if u<=1.-r else 1.-r-(1.-u)*(1.-u)/(2.*r)
  var ratio=1.-f/(1.-r) if returning else f/(1.-r)
  shuttle.position=road(ratio)
  var tangent=road(ratio+.004)-road(ratio-.004)
  var pitch=atan2(tangent.y,Vector2(tangent.x,tangent.z).length())
  shuttle.rotation=Vector3(0.,atan2(-tangent.z,tangent.x),pitch)
  position_rider()
  if bus_time==0.:
   shuttle.doors(true,shuttle.basis.z.dot(g.city.Kai.R)<0. if kai_path else not returning)
   g.sound.cue("chime")
   g.notice("已到候车厅    E 下车" if returning else "已到 "+hall.traveller()[4]+" 号机位    E 下车登机")
 for item in leaves:
  var leaf=item[0]
  var close=absf(v.y-item[1])<3.18 and absf(v.x-30.)<5.6
  leaf.position.z=move_toward(leaf.position.z,hall.MID+item[1]+item[2]*(2.86 if close else 1.04),dt*3.8)
 if case_t>0.:
  case_t=maxf(0.,case_t-dt)
  var same=selected==hall.ticket
  if not same:case_t=0.
  case_node.position=p(53.5+1.05*(1.-case_t/2.2),.987,hall.check_spot(selected).y)
  if case_t==0.:
   case_node.visible=false
   if same:
    hall.bag_accepted=true
    g.notice("已托运一件行李")


const Ops=preload("res://scripts/hkia_t1/apron_ops.gd")
var shuttle
var remote=false
var returning=false
var duration=24.
var departure=281.
var destination=500.
var offset=Vector3.ZERO
var gripping=false
const GROUND=Ops.LEVEL
func coach():
 shuttle=preload("res://scripts/hkia_t1/shuttle.gd").new()
 add_child(shuttle)
 shuttle.rotation=Vector3.ZERO
 shuttle.position=road(0.)
 shuttle.radius=3430.
 shuttle.setup(hall.e)
 shuttle.doors(true)
 if not hall.kai_service.is_empty():return
 var end_x=Ops.portal(Ops.GATES.back()).origin.x
 for j in ceili((end_x+24.-389.)/10.):
  var a=lane(389.+j*10.)
  var b0=lane(399.+j*10.)
  var cx=(a+b0)*.5
  var slope=Basis(Vector3.BACK,atan2(b0.y-a.y,10.))
  part(0,cx-Vector3.UP*.355,Vector3(a.distance_to(b0)+.02,.34,13.),slope,"545c63",PANEL,.0)
  if j<10:
   # Continuous downstand on both sides of the elevated part of the ramp.
   for k in 5:
    var foot=lane(390.+10.*j+2.*k)
    var thick=maxf(.03,foot.y-GROUND-.265)
    box(Vector3(foot.x,GROUND+thick*.5,foot.z),Vector3(2.002,thick,12.59),"929998",PANEL)
  for side in [-1.,1.]:
   part(0,cx+Vector3(0,-.16,side*4.38),Vector3(a.distance_to(b0),.018,.143),slope,SUN,PANEL,.0)
   if j<10:
    part(0,cx+Vector3(0,.18,side*6.),Vector3(10.1,.7,.21),slope,"b4babb",PANEL,.0)
  if j%5==2:
   post(cx+Vector3(0,3.38,5.8),.074,7.,SILVER)
   strip(cx+Vector3(0,6.88,5.41),Vector3(.62,.08,1.13),WARM,2.)
 for code in Ops.GATES:
  var tf=Ops.portal(code)
  box(tf*Vector3(0,-.312,126.5),Vector3(85.99,.64,262.),"747775",PANEL)
  box(tf*Vector3(5.16,.022,65.),Vector3(.19,.02,111.),SUN,PANEL)
  for side in [-1.,1.]:
   box(tf*Vector3(41.*side,.022,46.),Vector3(.16,.025,88.),SHELL,PANEL)
   box(tf*Vector3(2.45*side,.022,1.),Vector3(.16,.025,8.),SUN,PANEL)
  for k in 7:box(tf*Vector3(0,.021,-5.6+k*1.31),Vector3(2.16,.03,.54),SHELL,PANEL)
  var placard=tf*Vector3(-3.75,2.18,3.6)
  post(placard-Vector3.UP*1.18,.084,2.31,STEEL)
  panel(placard,2.91,"R"+code,"BOARDING",0.,SUN,1.17,BLUE)
  b.instance("gse_highlift",self,tf*Vector3(-10.,0.,11.),PI*.5,Vector3.ONE,2)
 # One-way apron taxi circuit markings on the extended concrete apron.
 box(Vector3(944.84,-14.238,Ops.TAXI_Z),Vector3(900.,.02,.18),"f3c543",PANEL)
 box(Vector3(944.84,-14.238,Ops.TAXI_Z-2.*Ops.TURN_R),Vector3(800.,.02,.18),"f3c543",PANEL)
func lane(x):
 return Vector3(x,lerpf(hall.h,GROUND+.19,smoothstep(389.,489.,x)),hall.MID-555.5)
var kai_path
func kai_bus(site,i,c):
 kai_path=Curve3D.new()
 kai_path.bake_interval=.5
 var goal=site.remote_stand(i-10)-c.AXIS
 var lane=126. if i<17 else 336.
 var dir=signf(goal-lane)
 var z=site.coords(c.position.x,c.position.z).y-8.61
 var turn=minf(21.,absf(goal-lane)*.46)
 var points=[Vector2(lane,-397.),Vector2(lane,z-turn-32.),Vector2(lane,z-turn)]
 for j in range(1,10):
  var a=j*PI/18.
  points.append(Vector2(lane+dir*turn*(1.-cos(a)),z-turn+turn*sin(a)))
 points.append(Vector2(goal,z))
 for pt in points:kai_path.add_point(site.at(pt.x,.14,pt.y)-hall.e.ORIGIN)
 duration=kai_path.get_baked_length()/11.+1.65
 ride(false)
 kai_pose(.0)
 g.yaw=shuttle.rotation.y-PI*.5
 g.camera_reset=true
 g.fade_in(.12)
 g.update_camera(.0)

func kai_pose(ratio):
 var d=road(ratio+.001)-road(ratio-.001)
 shuttle.rotation=Vector3(0.,atan2(-d.z,d.x),0.)

func road(t):
 if kai_path:return kai_path.sample_baked(kai_path.get_baked_length()*clampf(t,0.,1.),true)
 var q=lane(lerpf(departure,destination,clampf(t,0.,1.)))
 q.z+=6.2*(1.-smoothstep(departure,departure+40.,q.x))
 return q
func dock_at(code,counter=""):
 if riding or remote:return
 if counter=="":counter=code
 departure=227.+27.*floori((int(counter)-511)/3.)
 shuttle.service(hall.traveller()[1],code,false)
 destination=Ops.portal(code).origin.x
 duration=(destination-departure)/12.5+4.
 shuttle.rotation=Vector3.ZERO
 shuttle.position=road(0.)
 shuttle.doors(true)
func reset_bus():
 release_rail()
 if remote or returning:shuttle.service(hall.traveller()[1],hall.traveller()[4],false)
 if hall.stands.cabin and hall.stands.cabin.code=="remote":
  hall.stands.close(hall)
  hall.passed=false
 riding=false
 returning=false
 remote=false
 gripping=false
 bus_time=0.
 shuttle.rotation=Vector3.ZERO
 shuttle.position=road(0.)
 shuttle.doors(true)
func bus_trip(counter):
 bus_return=hall.xy()
 dock_at(hall.traveller()[4],counter)
 hall.stands.remote_board(hall)
 ride(false)
func wait_at_stand():
 # Walking in from the service road and disembarking share the same
 # coach state. The apron doors face the steps, opposite the hall doors.
 riding=false
 remote=true
 returning=false
 bus_time=0.
 shuttle.position=road(1.)
 shuttle.rotation=Vector3.ZERO
 shuttle.service(hall.traveller()[1],hall.traveller()[4],true)
 shuttle.doors(true,true)
func ride(back):
 shuttle.service(hall.traveller()[1],hall.traveller()[4],back)
 returning=back
 riding=true
 remote=false
 gripping=false
 offset=Vector3.ZERO
 stride=Vector3.ZERO
 bus_time=duration
 shuttle.position=road(1. if back else 0.)
 shuttle.doors(false)
 if kai_path:kai_pose(1. if back else .0)
 hall.land(Vector2(shuttle.position.x,shuttle.position.z-hall.MID),shuttle.position.y,PI*.5 if back else -PI*.5)
 g.notice(("返回候车厅" if back else "前往 "+hall.traveller()[4]+" 号机位    "+hall.traveller()[1])+"    ·    空格跳过")
func position_rider():
 g.player.position=hall.e.ORIGIN+shuttle.transform*offset+Vector3.UP*.033
var grip_gap=0.
var stride=Vector3.ZERO
var arm={}
func hold_rail(a):
 var r=a.rig
 if arm.is_empty():
  var i=a.bones.ArmR
  var j=a.bones.ElbowR
  var k=a.bones.HandR
  var u=r.get_bone_pose_position(j)
  var v=r.get_bone_pose_position(k)
  arm={"i":i,"j":j,"k":k,"u":u.normalized(),"v":v.normalized(),"a":u.length(),"b":v.length(),"rest":r.get_bone_pose_position(i),"sign":-1.}
 var chest=r.get_bone_global_pose(a.bones.Chest)
 var shoulder=r.to_global(chest*arm.rest)
 var pin=shuttle.to_local(shoulder)
 pin.x=clampf(roundf((offset.x-1.)*.5)*2.+1.,-3.,3.)
 pin.z=signf(offset.z)*.9
 pin.y=clampf(pin.y+.014,1.265,1.438)
 var contact=shuttle.to_global(pin)
 var hand=Quaternion(Vector3.RIGHT,-PI*.5)*Quaternion(Vector3.UP,-.76)
 var palm=Vector3(0,-.075,.012)
 a.reach(arm,chest,r.to_local(contact)-hand*palm,-1.57,.0,hand)
 if a.suit and a.suit.get_blend_shape_count()>=3:a.suit.set_blend_shape_value(2,.9)
 grip_gap=r.to_global(r.get_bone_global_pose(arm.k)*palm).distance_to(contact)
func release_rail():
 gripping=false
 stride=Vector3.ZERO
 if not arm.is_empty() and g.avatar.suit and g.avatar.suit.get_blend_shape_count()>=3:g.avatar.suit.set_blend_shape_value(2,.0)
 arm={}
func aisle(dt,axis):
 g.jump_buffer=.0
 g.grounded=true
 var old=offset
 if not gripping:
  var want=Basis(Vector3.UP,g.yaw-shuttle.rotation.y)*Vector3(axis.x,0.,axis.y).limit_length()*1.64
  stride=stride.move_toward(want,dt*11.7)
  offset=(offset+stride*dt).clamp(Vector3(-5.36,0.,-.38),Vector3(5.36,0.,.38))
 g.motion=shuttle.basis*(offset-old)/maxf(.0001,dt)
 position_rider()
 var a=g.avatar
 var speed=g.motion.length()
 if gripping:a.rotation.y=shuttle.rotation.y+(.0 if offset.z>0. else PI)
 elif speed>.025:a.rotation.y=rotate_toward(a.rotation.y,atan2(g.motion.x,g.motion.z),dt*11.)
 elif g.first:a.rotation.y=rotate_toward(a.rotation.y,g.yaw+PI,dt*13.)
 a.pov(g.first)
 a.move_torso(a.basis.inverse()*g.motion*dt,dt,.0)
 a.steps.surface(null,a,dt)
 a.position.y=-.003
 g.shadow.position.y=-.028
 g.shadow.rotation.y=a.rotation.y
 if a.animate(dt,speed,false,false,g.pitch) and g.footsteps_cd<0:
  g.footsteps_cd=.25
  g.sound.step(.24)
 if gripping:hold_rail(a)
func skip():
 if bus_time>0.:
  bus_time=.001
  advance(.01)
  g.camera_reset=true
  g.player.reset_physics_interpolation()
func leave_bus():
 if bus_time>0.:
  gripping=not gripping
  if gripping:
   offset.x=clampf(roundf((offset.x-1.)/2.)*2.+1.,-3.,3.)
   offset.z=.37 if offset.z>=0. else -.37
   offset.x+=signf(offset.z)*.177
   stride=Vector3.ZERO
   position_rider()
  else:release_rail()
  g.notice("已扶稳    E 松手" if gripping else "可在车内走动    E 扶稳")
  return
 release_rail()
 if kai_path:
  if returning:
   hall.return_kai()
   return
  riding=false
  remote=true
  var portal=hall.stands.cabin.transform
  var exit0=portal*Vector3(.0,.0,-2.6)
  hall.land(Vector2(exit0.x,exit0.z-hall.MID),exit0.y,portal.basis.get_euler().y+PI)
  g.notice("沿黄色扶手登梯    ·    平台 E 进舱")
  return
 if returning:
  reset_bus()
  hall.land(bus_return,hall.h,PI)
  return
 wait_at_stand()
 hall.land(Vector2(destination,-522.6-hall.MID),GROUND,0.)
 g.notice("沿黄色扶手登梯    ·    平台 E 进舱    ·    车旁 E 返回")
var express_logos=[]
func refresh_express():
 var row=hall.schedule[hall.flight_pick]
 var code=row[1].left(2) if row[9]=="T1" else "CX"
 if code!="W5" and not ResourceLoader.exists("res://art/checkin/"+code+".png"):code="CX"
 for sign0 in express_logos:sign0.material_override=hall.carrier_material(code)

func departure_deck():
 const Y=6.56
 stairs(46.15,hall.MID+74.,hall.MID+94.,hall.h,hall.h+Y,3.75,true,"82959f")
 panel(p(46.15,3.42,72.7),5.28,"旅客登記    ↑    L7","Check-in    •    All T1 airlines",PI,SUN,1.15,BLUE)
 for x in [44.25,48.05]:
  hull(p(x,3.9,84.),Vector3(.09,8.,20.))
  beam(p(x,.49,74.),p(x,Y+.49,94.),.091,1.15,"87acba",GLASS)
  beam(p(x,1.1,74.),p(x,Y+1.1,94.),.09,.096,SILVER,METAL)
 for rect in [[48.,87.,94.,124.],[44.25,48.,94.,99.]]:
  floorplate(rect[0],rect[1],hall.MID+rect[2],hall.MID+rect[3],hall.h+Y,"bbc1bf")
  box(p((rect[0]+rect[1])*.5,Y-.195,(rect[2]+rect[3])*.5),Vector3(rect[1]-rect[0],.36,rect[3]-rect[2]),SHELL,PANEL)
 for r in [[67.5,94.,39.,.09],[67.5,124.,39.,.09],[87.,109.,.09,30.],[48.,111.5,.09,25.],[44.25,96.5,.09,5.],[46.125,99.,3.75,.09]]:
  block(p(r[0],Y+.57,r[1]),Vector3(r[2],1.15,r[3]),"8bb8cb",GLASS)
  box(p(r[0],Y+1.17,r[1]),Vector3(r[2]+.03,.086,r[3]+.03),SILVER,METAL)
 for x in [57.,84.]:
  for z in [104.,120.]:
   post(p(x,3.05,z),.23,6.12,SHELL,PANEL)
   hull(p(x,1.,z),Vector3(.47,2.,.47))
 for z in [96.,100.,108.,112.,116.,122.]:
  strip(p(67.5,6.15,z),Vector3(36.,.07,.16),"fff1da",1.62)
 for x in [57.,70.,82.]:lamp(p(x,5.86,112.),"fff0dc",3.8,14.)
 block(p(50.,5.01,109.7),Vector3(3.23,10.02,3.21),STEEL,METAL)
 for y in [0.,Y]:
  for side in [-1.,1.]:
   box(p(50.+side*.546,y+1.23,111.32),Vector3(1.07,2.46,.08),SILVER,METAL)
  panel(p(50.,y+2.91,111.45),3.11,"升降機    "+("↓   L6" if y>0. else "↑   L7"),"Departures",0.,SUN,.76,BLUE)
  strip(p(51.33,y+1.31,111.36),Vector3(.12,.2,.04),"79ffe5",1.2)
 block(p(68.4,Y+2.42,121.2),Vector3(29.,4.84,.38),SEA,PANEL)
 box(p(68.4,Y+4.74,118.88),Vector3(29.,.35,5.),"af8152",WOOD)
 for j in 51:box(p(54.4+j*.56,Y+2.32,120.91),Vector3(.063,4.64,.2),"bb956f",WOOD)
 for j in 8:
  var x=56.+j*3.55
  block(p(x,Y+.532,118.),Vector3(2.26,1.064,1.22),SHELL,PANEL)
  box(p(x,Y+1.118,118.),Vector3(2.36,.09,1.35),STEEL,MARBLE)
  box(p(x,Y+1.42,118.17),Vector3(.63,.47,.1),BLACK,PANEL)
  box(p(x+1.72,Y+.29,119.03),Vector3(.95,.58,3.5),STEEL,METAL)
  for k in 9:box(p(x+1.72,Y+.61,117.48+k*.18),Vector3(.91,.056,.121),SILVER,METAL)
  box(p(x,Y+3.55,117.65),Vector3(2.81,1.17,.16),BLUE,PANEL)
  strip(p(x,Y+2.98,117.55),Vector3(2.77,.054,.05),"66ffd7",1.48)
  for y in [3.55,.54]:express_logos.append(hall.logo_board(p(x,Y+y,117.36 if y<1. else 117.55),PI,1.92,.53))
  strip(p(x,Y+4.54,118.4),Vector3(2.97,.08,.23),"fff5df",2.)
  if j%2==0:
   person(["chi","wan","lei","ho"][j/2],p(x,Y,119.29),PI)
   lamp(p(x,Y+4.32,117.8),"fff0dc",3.,8.)
 for x in [59.,68.,77.]:
  for side in [-1.,1.]:seats(p(x,Y,99.+side*.47),7,PI if side<0 else 0.,"206b69",true)
 panel(p(68.,Y+3.5,103.),9.,"一號客運大樓    •    旅客登記","T1    Check-in     /     L7",PI,SUN,1.31,BLUE)
 for x in [64.,72.]:post(p(x,Y+1.55,103.),.068,3.1,SILVER)
 refresh_express()

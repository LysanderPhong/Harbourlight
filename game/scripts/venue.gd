extends "res://scripts/hospitality.gd"

# Classify the address once it reaches a door. Keep the authored landmark and
# promenade IDs ahead of keyword matches in mixed-use buildings.
const GalleryPlan=preload("res://scripts/galleria.gd")
const Suites=preload("res://scripts/suites.gd")
# The named map stop for South Wind Cafe is a street-level concession
# in the Star Ferry car park. Keep that shop independent of its host.
const PRIORITY=[148784076,112685826,388818441,295407399,1215615570,388818482,1066424688,388818469,1021818252,388818480,388818451,1022525181,1215615618,1210302094,1022525173,1022525179,1210302035,25589595,200238336,295407372,148554945,31821670]
const TYPES={
 "tower":["鐘樓展室","CLOCK  TOWER","883b25","舊站鐘樓","HARBOUR  RAILWAY","转动时针","钟面已校至"],
 "security":["公眾接待處","PUBLIC  ENQUIRIES","1c364c","接待及查詢","RECEPTION","领取轮候票","查询处   ·   轮候号"],
 "medical":["登記大堂","REGISTRATION","246562","登記及等候","REGISTRATION","领取登记号","登记处   ·   等候号"],
 "campus":["訪客中心","VISITOR  CENTRE","294c42","校園開放日","OPEN  DAY","领取参观证","开放日   ·   访客证"],
 "library":["閱覽室","READING  ROOM","5a3d2e","館藏選讀","COLLECTIONS","借阅本月选书","借阅记录   ·   维港散步"],
 "services":["公眾大堂","PUBLIC  HALL","365263","服務櫃位","INFORMATION","领取轮候票","服务处   ·   轮候号"],
 "wash":["公共設施","PUBLIC FACILITIES","34575a","洗手間","WASHROOMS","查看入口告示","访客前室"],
 "private":["訪客前室","ACCESS  CONTROL","454849","非請勿進","STAFF  ONLY","查看入口告示","设备区不开放参观"],
 "heritage":["展覽前廳","LOCAL  HERITAGE","783426","城市記憶","CITY  MEMORIES","领取纪念票","展览   ·   纪念票"]
}
const HINTS={
 "wash":["公廁","洗手間","toilet"],
 "private":["變電站","發電站","電力站","配水庫","集站","垃圾站","抽水站","泵房","水泵","電機房","處理廠","機樓","機房","墳場","骨庫","貨倉","油庫","通風大樓","車場","倉庫","變壓站","變壓房","substation","reservoir","car park"],
 "security":["警署","警察","消防局","救護站","海關大樓","警務處","police station","fire station"],
 "medical":["醫院","診所","診療所","健康院","護理安老院","醫療中心","hospital","clinic"],
 "library":["圖書館","閱覽室","library"],
 "campus":["幼稚園","幼兒園","學校","小學","中學","大學","書院","學院","校舍","教學樓","校園","學術樓","講堂","school","college","university","kindergarten"],
 "hotel":["酒店","旅館","賓館","旅舍","hotel","hostel"],
 "heritage":["博物館","展覽館","紀念館","文物館","古廟","藝術館","天后廟","寺院","教堂","museum"],
 "services":["會堂","體育館","泳池","游泳館","郵政局","政府合署","社區中心","服務中心","康樂中心","市政大廈","市政局","文娛中心","法庭","公共圖書","市民中心","市政大樓","體育場","運動場","公園管理處","郵局","post office","sports centre"]
}
static func category(row:Array)->String:
 if row.size()<6:return ""
 var id=int(row[5])
 if id==37664321:return "tower"
 if id in PRIORITY or Suites.LANDMARKS.has(id):return ""
 var address=str(row[4]).strip_edges().to_lower()
 if address.is_empty():return "mall" if GalleryPlan.retail_block(row) else ""
 if GalleryPlan.matches(row):return "mall"
 for kind in HINTS:
  for token in HINTS[kind]:
   if address.contains(token):return kind
 if GalleryPlan.retail_block(row):return "mall"
 return ""
static func display(row:Array,kind:String)->String:
 var title=GalleryPlan.retail_name(row) if kind=="mall" else str(row[4]).strip_edges()
 if title.unicode_at(0)>1000:title=title.get_slice(" ",0)
 var tail="商场入口" if kind=="mall" else ("酒店大堂" if kind=="hotel" else TYPES[kind][0])
 return title.left(22)+" · "+tail

var kind=""
var spec=[]
var counter=Vector3(.0,.0,-2.42)
var hands=[]
var minute=18*60+21
var issued=""
var board
var span=6.2
var length_m=6.45

func build():
 kind=e.venue
 spec=TYPES[kind]
 var tower=kind=="tower"
 if tower:name="ClockHall"
 var secure=kind in ["private","wash"]
 var reading=kind in ["campus","library","heritage"]
 if tower or secure:
  span=3.68 if tower else 2.82
  length_m=4.02 if tower else 3.64
  counter.z=-1.34
 var h=6.8 if tower else (3.49 if secure else 4.64)
 var tone=spec[2]
 var masonry="795042" if tower else ("a1a5a1" if secure else "e2dccb")
 var coating=BRICK if tower else PANEL
 detail="G    /    "+spec[1]
 start=Vector3(.0,.05,length_m-1.85)
 tilt=.104 if tower else -.048
 deck(.0,Vector4(3.4,3.8,h,.43),"ffdbad")
 surface.set_shader_parameter("hall",b.tex("court_r.png"))
 box(Vector3(0,-.12,0),Vector3(2*span,.24,2*length_m),"966549" if reading else "b4a993",WOOD if reading else FLOOR)
 box(Vector3(0,h+.08,0),Vector3(2*span,.16,2*length_m),"d2cabc",PANEL)
 for s in [-1.,1.]:
  block(Vector3(s*(span+.1),h*.5,.0),Vector3(.2,h,length_m*2.),masonry,coating)
  block(Vector3(.0,h*.5,s*(length_m+.1)),Vector3(span*2.,h,.2),masonry,coating)
  box(Vector3(s*(span-.058),.48,.0),Vector3(.105,.96,length_m*2.),tone,WOOD)
  box(Vector3(s*(span-.087),.967,.0),Vector3(.143,.04,length_m*2.),BRASS,METAL)
  for x in [-1.,1.]:
   box(Vector3(x*(span-.52),.006,s*length_m*.5),Vector3(.022,.012,length_m),BRASS,METAL)
  var edge=Vector3(s*.692,1.29,length_m-.084)
  box(edge,Vector3(1.369,2.58,.131),tone,WOOD)
  box(edge+Vector3(.0,.286,-.073),Vector3(1.068,1.546,.021),"49565a",METAL)
  box(edge+Vector3(-s*.48,-.03,-.121),Vector3(.036,.58,.074),BRASS,METAL)
  for j in range(-2,3):
   var z=j*length_m*.42
   if s<0.:box(Vector3(.0,h-.14,z),Vector3(span*2.,.25,.16),"493729" if reading or tower else "9b9c93",WOOD)
   strip(Vector3(s*span*.49,h-.276,z),Vector3(span*.62,.023,.069),"ffe6bd",2.46)
  lamp(Vector3(s*span*.47,3.03,.72),"ffe6c5",1.29,6.72)
  plant(Vector3(s*(span-.71),.0,length_m-.922),1.34,tone)
 panel(Vector3(.0,2.921,length_m-.137),2.73,"出 口","EXIT",PI,"78b499",.536,"1a4d3e")
 if tower:
  clock_face()
 elif secure:
  restricted()
 else:
  reception(reading)
 adapt()

func reception(reading):
 var tone=spec[2]
 var wall=Vector3(.0,2.058,-length_m+.164)
 box(wall,Vector3(7.28,4.1,.279),tone,WOOD)
 for j in 46:
  box(wall+Vector3((j-22.5)*.155,.0,.151),Vector3(.034,4.062,.056),"765941" if reading else tone,METAL)
 box(wall+Vector3(.0,.437,.196),Vector3(5.716,1.675,.106),tone,PANEL)
 text3(spec[3],wall+Vector3(.0,.647,.26),.463,PAPER,.0,5.2)
 text3(spec[4],wall+Vector3(.0,.097,.26),.166,"edcc98",.0,4.9)
 strip(wall+Vector3(.0,1.354,.33),Vector3(6.,.034,.088),"ffdaa4",2.16)
 for side in [-1.,1.]:
  var p=Vector3(side*4.5,1.332,-length_m+.1)
  box(p,Vector3(1.538,2.663,.113),"4a4338",WOOD)
  box(p+Vector3(.0,.338,.067),Vector3(.9,.681,.04),"647474",METAL)
  text3("職員專用",p+Vector3(.0,.339,.096),.119,PAPER)
  block(Vector3(side*3.65,1.22,-4.198),Vector3(.096,2.44,3.7),"cadcdf",GLASS)
  for z in [-5.96,-4.4,-2.41]:
   box(Vector3(side*3.65,1.28,z),Vector3(.09,2.58,.1),BRASS,METAL)
  salon(Vector3(side*5.11,0,1.083),-side*PI*.5,3,tone,"856244","ho" if side>0. else "lei","book" if reading else "news")
  table_low(Vector3(side*4.15,.0,.973),.789,"b8a889")
  if reading:
   var base=Vector3(side*3.086,.0,3.756)
   block(base+Vector3.UP*.52,Vector3(2.36,1.04,.693),"503932",WOOD)
   for row in 2:
    for j in 26:
     var bh=.216+.097*absf(sin(j*.42+row))
     box(base+Vector3((j-12.5)*.081,.139+.442*row+bh*.5,-.346),Vector3(.076,bh,.193),["734135","174443","e3bc82","a78856"][posmod(j*7+row,4)],PANEL)
   magazines(base+Vector3(.0,1.047,.0),.0,5)
  else:
   seats(Vector3(side*3.36,.0,3.562),3,PI,tone,true)
  lamp(Vector3(side*3.267,3.072,-3.98),"cdebff" if not reading else "ffdaa6",1.69,6.5)
 block(counter+Vector3.UP*.521,Vector3(7.374,1.042,.852),tone,WOOD)
 box(counter+Vector3.UP*1.063,Vector3(7.474,.081,.967),"e1d9c7",MARBLE)
 strip(counter+Vector3(.0,.967,.442),Vector3(7.34,.038,.025),"ffdfad",2.31)
 for j in range(-1,2):
  var p=counter+Vector3(j*2.34,.0,.0)
  monitor(p+Vector3(.53,1.11,-.14),PI)
  magazines(p+Vector3(-.712,1.113,.143),.06,3)
  text3("0"+str(j+2),p+Vector3(.0,.538,.449),.253,PAPER)
  if j!=0:visitor("chi" if j<0 else "ho",p+Vector3(.0,.0,-.872),.0,"host")
  rod(p+Vector3(.0,2.94,.0),p+Vector3(.0,4.61,.0),.014,BRASS)
  post(p+Vector3(.0,2.86,.0),.372,.19,tone,WOOD)
  post(p+Vector3(.0,2.754,.0),.352,.026,PAPER,PANEL,2.57)
 board=text3(spec[5],counter+Vector3(.0,1.389,.201),.124,PAPER,.0,1.61)
 box(counter+Vector3(.0,1.327,.16),Vector3(1.818,.439,.058),"102635",PANEL)
 box(Vector3(.0,.011,1.412),Vector3(2.903,.021,5.446),"894e40" if reading else tone,FABRIC)
 for j in 2:
  strip(Vector3((j-.5)*2.625,.024,1.412),Vector3(.014,.006,5.441),"c2ae81",.276)
 if kind in ["campus","library","heritage"]:
  for side in [-1.,1.]:
   var wall_art=Vector3(side*(span-.133),1.962,1.081)
   var angle=-side*PI*.5
   var tf=Transform3D(Basis(Vector3.UP,angle),wall_art)
   box(wall_art,Vector3(3.378,1.732,.149),"735a40",WOOD,angle)
   box(tf*Vector3(.0,.0,.082),Vector3(3.274,1.633,.039),tone,PANEL,angle)
   text3("校園活動   /   OPEN DAY" if kind=="campus" else "今期推介   /   PICKS",tf*Vector3(.0,.543,.117),.169,PAPER,angle)
   for j in 4:
    var tab=Vector3((j-1.5)*.741,-.129,.113)
    box(tf*tab,Vector3(.614,.87,.017),["e8c186","e9e4d3","e2ac87","bbccc6"][j],PANEL,angle)
    text3(["A","B","C","D"][j],tf*(tab+Vector3(.0,.156,.015)),.291,BLACK,angle)
    for k in 5:box(tf*(tab+Vector3(.0,-.141-k*.046,.014)),Vector3(.343+.111*cos(k*3.),.009,.004),CHARCOAL,PANEL,angle)
 if kind=="medical":
  for k in 2:box(Vector3(.0,.537,-1.958),Vector3(.122 if k==0 else .451,.451 if k==0 else .122,.03),WHITE,PANEL)
 if kind=="security":
  for j in [-1.,1.]:
   block(counter+Vector3(j*2.32,1.872,-.022),Vector3(2.31,1.54,.049),"c5d5d4",GLASS)
   box(counter+Vector3(j*1.158,1.872,-.022),Vector3(.067,1.612,.087),SILVER,METAL)
 lamp(Vector3(.0,3.57,-.97),"ffe8cb",1.276,6.,true)

func restricted():
 if kind=="wash":
  for k in [-1.,1.]:
   var q=Vector3(k*1.224,1.313,-length_m+.12)
   box(q,Vector3(1.616,2.63,.173),"325550",PANEL)
   box(q+Vector3(-k*.562,-.092,.133),Vector3(.047,.468,.039),BRASS,METAL)
   text3("男   /   MEN" if k<0. else "女   /   WOMEN",q+Vector3(.0,.417,.094),.169,PAPER,.0,1.438)
   box(q+Vector3(.0,-.113,.091),Vector3(1.04,.24,.049),"6e4a31",WOOD)
   text3("清潔中",q+Vector3(.0,-.107,.126),.114,PAPER)
  panel(Vector3(.0,2.967,-length_m+.187),3.214,"洗手間","WASHROOMS",.0,JADE,.588,"284548")
  lamp(Vector3(0,2.841,-1.),"f4f1da",1.23,4.17)
  return
 var at=Vector3(.0,1.39,-length_m+.131)
 for s in [-1.,1.]:
  box(at+Vector3(.764*s,.0,.0),Vector3(1.517,2.78,.18),"536061",METAL)
  for i in 11:box(at+Vector3(.764*s,-1.221+i*.047,.112),Vector3(1.29,.018,.103),BLACK,METAL)
  box(at+Vector3(.11*s,-.15,.14),Vector3(.047,.51,.081),SILVER,METAL)
 panel(at+Vector3(0,.391,.123),2.42,spec[3],spec[4],.0,AMBER,.733,"35383a")
 for i in 17:
  box(Vector3((i-8)*.27,.008,-2.09),Vector3(.234,.016,.305),AMBER if i%2 else BLACK,WARNING,.262)
 lamp(Vector3(0,2.841,-1.),"f4f1da",1.23,4.17)

func clock_face():
 var centre=Vector3(0,3.727,-length_m+.3)
 var basis=Basis(Vector3.RIGHT,PI*.5)
 for a in [[3.92,.0,"392720"],[3.783,.11,BRASS],[3.59,.18,"e8d7ad"]]:
  part(1,centre+Vector3.BACK*a[1],Vector3(a[0],.14,a[0]),basis,a[2],METAL if a[1]<.17 else PANEL,.36)
 for i in 60:
  var t=TAU*i/60.
  var r=Vector3(sin(t),cos(t),.0)
  beam(centre+r*1.682+Vector3.BACK*.265,centre+r*(1.517 if i%5==0 else 1.59)+Vector3.BACK*.265,.041 if i%5==0 else .015,.034,"2d2926")
  if i%5==0:text3(str(i/5 if i else 12),centre+r*1.31+Vector3.BACK*.278,.274,"362e26")
 for i in 2:
  var pivot=Node3D.new()
  add_child(pivot)
  pivot.position=centre+Vector3.BACK*(.311+.065*i)
  var needle=MeshInstance3D.new()
  needle.mesh=BoxMesh.new()
  var reach=.914 if i==0 else 1.367
  needle.mesh.size=Vector3(.103 if i==0 else .054,reach+.24,.057)
  needle.position.y=(reach-.24)*.5
  needle.layers=2
  var finish=StandardMaterial3D.new()
  finish.albedo_color=Color("291d17")
  needle.material_override=finish
  pivot.add_child(needle)
  hands.append(pivot)
 set_time()
 for side in [-1.,1.]:
  for j in 3:
   var xyz=Vector3(side*3.219,3.2,-3.41+j*3.038)
   box(xyz,Vector3(.548,6.4,.561),"795444",BRICK)
   for y in [.49,2.273,5.915,6.263]:box(Vector3(xyz.x,y,xyz.z),Vector3(.763,.167,.757),"c5a380",MARBLE)
  for j in 9:
   var ang=j*PI/18.
   var p=Vector3(side*2.937*cos(ang),3.32+2.939*sin(ang),-3.18)
   var q=Vector3(side*2.937*cos(ang+.17454),3.32+2.939*sin(ang+.17454),-3.18)
   beam(p,q,.381,.282,"927260" if j%2 else "dbb893",MARBLE)
  lamp(Vector3(side*2.424,2.441,-1.674),"ffca89",2.049,5.92)
 block(counter+Vector3.UP*.491,Vector3(3.1,.982,.914),"4e2d20",WOOD)
 box(counter+Vector3.UP*1.004,Vector3(3.21,.086,.966),BRASS,METAL)
 text3("九 廣 鐵 路    /    K C R",counter+Vector3(.0,.561,.467),.173,PAPER)
 text3("尖沙咀鐘樓    ·    鐘面模型",Vector3(.0,1.224,-length_m+.139),.228,PAPER)
 for i in 3:
  var p=counter+Vector3((i-1)*.741,1.091,.0)
  post(p,.266,.08,BRASS,METAL)
  for j in 16:
   var t=j*TAU/16.
   box(p+Vector3(.274*sin(t),.0,.274*cos(t)),Vector3(.047,.064,.058),BRASS,METAL,t)
  post(p+Vector3.UP*.063,.073,.114,BLACK,METAL)
 lamp(Vector3(0,5.2,-1.706),"ffdfa3",1.621,5.1,true)
func set_time():
 hands[0].rotation.z=-TAU*minute/720.
 hands[1].rotation.z=-TAU*minute/60.
func adapt():
 super.adapt()
 mood(.86)
func fit(p:Vector3):
 return Vector3(clampf(p.x,.22-span,span-.22),clampf(p.y,.25,4.94 if kind=="tower" else 3.24),clampf(p.z,.25-length_m,length_m-.25))
func label()->String:return "返回街面"
func hints()->String:
 return "F  "+spec[5]+"    ·    Q  离开" if local().distance_to(counter)<3.65 or kind in ["private","wash"] else "靠近前方展台" if kind=="tower" else "靠近前方柜位查看详情" if kind!="private" else "F  查看入口告示"
func action():e.leave()
func use():
 if kind=="wash":
  g.notice("清洁中   ·   仅开放前室")
  return
 if kind=="private":
  g.notice("访客止步   ·   仅开放入口前室")
  return
 if local().distance_to(counter)>3.65:
  g.notice("请靠近展台" if kind=="tower" else "请靠近接待处")
  return
 if kind=="tower":
  minute=(minute+15)%1440
  set_time()
  g.notice("展品钟面   ·   %02d:%02d" % [minute/60,minute%60])
 else:
  if issued.is_empty():
   issued="%03d"%posmod(e.suites.tag,999)
   board.text="A "+issued+"   /   02"
  g.notice(spec[6]+"   A"+issued)
 g.sound.cue("chime",-6.)

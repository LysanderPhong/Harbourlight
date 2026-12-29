extends "res://scripts/hospitality.gd"

const TENANTS=[
 ["經緯建築設計","KINGWAY   /   ARCHITECTURE","8d5a39","263938","西環碼頭更新方案","留出海邊步道和渡輪視線。","會議室旁的模型為最新方案。"],
 ["灣岸日報","BAYSIDE   /   NEWSROOM","84372b","49382a","晚班編輯會議","頭版用中環電車專題。","截稿前補一張下班時段的街景。"],
 ["海衡資本","HIGHMARK   /   RESEARCH","31536a","313739","港島交通客流研究","核對渡輪與鐵路的到站時間。","明天早會在海景會議室。"],
 ["南岸顧問","SOUTH BANK   /   ADVISORY","43564a","ab895a","西九文化區考察","帶齊訪客證和場地平面圖。","在戲曲中心門外集合。"],
 ["晴窗設計","LUMEN   /   STUDIO","88573d","485e61","上環店面樣板","櫥窗改用低反射玻璃。","記得檢查黃昏時的色溫。"],
 ["山海出版","HILLSIDE   /   PRESS","416655","522e21","《維港散步》二校","補上天星碼頭的手繪插頁。","樣書送往海岸書屋。"],
 ["東橋資產","EAST BRIDGE   /   ASSETS","364253","755840","季度會議準備","明早接待九龍的同事。","請確認會議室視頻連線。"],
 ["海港工程","PORTSIDE   /   ENGINEERING","81623f","35494d","公共空間無障礙檢查","巡查天橋出口和升降機。","把量度記錄交給前台。"]
]
var index=0
var company=[]
var role=0
var outer=22.
var inner=11.
var core=8.
var ht=3.
var deep=11.
var floor_no=0
var glazing
var leaves=[]
var entry_x=.0
var opening=.0
var wood=""
var brand=""
var large=false
var conf_x=.0
var board_pos:Vector3
var slides=[]
var slide_index=0
var board_screens=[]
var presenter_screens=[]
const Display=preload("res://scripts/display_finish.gd")
const Fittings=preload("res://scripts/floor_interiors.gd")
var studio=0
var variant=0
var join_right=false
var join_left=false
var open_face=false
var satellite=false
var lease=0
var unit=""
func suite_number():return str(floor_no)+"0"+str(lease+1)
# Presentation sequences use the same artwork as the corresponding desks.
const DECKS=[[0,2,1],[0,2,4,1],[0,3,1,5],[2,0,1]]
const SCREENS=[9,10,11,9]

func place(k,tenant,edge,structure,ring,height,level):
 index=k
 studio=tenant
 company=TENANTS[tenant]
 role=tenant%4
 outer=edge
 inner=ring
 core=structure
 ht=height
 floor_no=level
 deep=outer-inner
 large=deep>=12.47
 brand=company[2]
 wood=company[3]
 conf_x=-inner
 entry_x=.0

func identity_type():
 var letters=preload("res://scripts/shop_letters.gd")
 if role==1 or studio==4:return letters.written(company[0])
 if role==2:return letters.literary()
 return FONT

func subtitle():return company[1]
func section():return suite_number()+"    "+company[0]+(" · "+unit if satellite else "")
func brief():return company.slice(4,7)

func build():
 radius=123.
 variant=posmod((e.suites.tag>>5)+floor_no+studio*3+index,6)
 # Landmark wings and the compact module have fixed footprints. Match
 # exact dimensions before reusing per-face irradiance data.
 if open_face:trace_layout=""
 elif is_equal_approx(outer,26.73) and is_equal_approx(ht,3.07):trace_layout="harbour"+str(role)
 elif is_equal_approx(outer,16.42):trace_layout="city"+str(role)
 if not trace_layout.is_empty():
  invisible_proxy=true
  box(Vector3(-deep*.5,ht+.079,-inner-deep*.5),Vector3(outer+inner,.158,deep),"dedacf",PANEL)
  invisible_proxy=false

 deck(.0,Vector4(3.2,3.84,ht,.29),"f8e5ce")
 surface.set_shader_parameter("hall",b.tex("kingway_r.png"))
 arrange()
 shell()
 if open_face:open_front()
 else:storefront()
 meeting()
 pantry()
 desks()
 fitout()
 if not publish_surfaces and DisplayServer.get_name()!="headless":
  var fittings=Fittings.new()
  if satellite:
   fittings.attach(self)
   fittings.workbench(self,variant)
   fittings.conference(self)
   fittings.bake()
  else:fittings.office(self,studio,variant)
func shell():
 var span=outer+inner
 var mid=-deep*.5
 var cz=-inner-deep*.5
 # Each suite occupies one complete perimeter bay and one corner.
 box(Vector3(mid,.008,cz),Vector3(span,.016,deep),["7b7d72","88665a","535f67","857663","7d7869","516966","434854","70675d"][studio],FABRIC)
 var partition=3.66 if join_right else deep
 block(Vector3(inner,ht*.5,cz),Vector3(.162,ht,partition),"b1a99d",PANEL)
 if join_right:
  for s in [-1.,1.]:
   var end=Vector3(inner,ht*.5,cz+s*partition*.5)
   box(end,Vector3(.193,ht,.082),wood,WOOD)
   strip(end+Vector3(.0,.0,s*.047),Vector3(.047,ht-.26,.014),"ffe1ac",1.42)
 for j in range(-1,2,2):
  box(Vector3(mid,.022,cz+j*(deep*.5-.229)),Vector3(span-.42,.008,.032),brand,METAL)
 for j in range(1,ceili(deep/1.25)):
  box(Vector3(mid,ht-.008,-inner-j*1.25),Vector3(span,.016,.017),"868985",METAL)
 for j in range(1,ceili(span/1.25)):
  box(Vector3(inner-j*1.25,ht-.008,cz),Vector3(.018,.016,deep),"848988",METAL)
 var n=ceili(span/3.08)
 for j in n:
  var x=inner-(j+.5)*span/n
  for row in (4 if large else 3):
   var z=-inner-(row+.5)*deep/(4 if large else 3)
   var p=Vector3(x,ht-.038,z)
   if row==1 and j%3==0:
    box(p,Vector3(1.24,.044,.411),"808484",METAL)
    for k in 6:box(p+Vector3(.0,-.026,k*.059-.145),Vector3(1.15,.016,.022),"434746",METAL)
   else:
    var size=Vector3(1.761,.028,.089) if role!=1 else Vector3(1.209,.028,.324)
    box(p,size+Vector3(.076,.009,.063),"757e80",METAL)
    strip(p-Vector3.UP*.023,size,"f9f3e4" if role!=2 else "e1efff",1.684)
   if j%2==0 and row in [0,2]:lamp(p-Vector3.UP*.31,"ffe6c8" if role in [0,3] else "e9f1ff",1.156,6.51)
 # Floor-to-ceiling curtain wall, deep mullions, sun shelf and convectors.
 var count0=roundi(2.*outer/1.57)
 hull(Vector3(.0,ht*.5,-outer),Vector3(2.*outer,ht,.201))
 for i in count0+1:
  var x=lerpf(-outer,outer,float(i)/count0)
  var col=i%6==0
  var w=.337 if col else .081
  box(Vector3(x,ht*.5,-outer+.128),Vector3(w,ht,.286 if col else .231),"404c50",METAL)
  box(Vector3(x,ht*.5,-outer+.286),Vector3(w*.86,ht,.042),"858e8d",METAL)
 for y in [.19,ht-.139]:
  box(Vector3(.0,y,-outer+.17),Vector3(outer*2.,.279,.364),"808583",METAL)
 for j in 4:
  box(Vector3(.0,.338,-outer+.11+j*.073),Vector3(outer*2.,.016,.037),"485055",METAL)
 for j in 4:
  box(Vector3(.0,ht-.365-j*.052,-outer+.239),Vector3(outer*2.,.027,.103),"b6b6aa",METAL)
 if DisplayServer.get_name()=="headless":return
 var screen=MeshInstance3D.new()
 var quad=QuadMesh.new()
 quad.size=Vector2(2.*outer,ht)
 quad.center_offset=Vector3(.0,ht*.5,-outer+.013)
 screen.mesh=quad
 screen.layers=2
 screen.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 glazing=ShaderMaterial.new()
 glazing.shader=preload("res://shaders/threshold.gdshader")
 glazing.set_shader_parameter("upper",Vector3(outer,ht,outer))
 glazing.set_shader_parameter("lower",Vector3(-outer,.0,-outer))
 glazing.set_shader_parameter("eye",Vector3(.0,1.62,-inner))
 glazing.set_shader_parameter("patina",b.tex("flow.png"))
 glazing.set_shader_parameter("panorama",b.tex("kingway_r.png"))
 screen.material_override=glazing
 add_child(screen)

func divider(p:Vector3,length:float,yaw:float):
 var axis=Basis(Vector3.UP,yaw)
 var n=maxi(1,roundi(length/1.58))
 block(p+Vector3.UP*ht*.5,Vector3(length,ht,.047),"b8d7db",GLASS,yaw)
 for j in n+1:
  var q=p+axis.x*length*(float(j)/n-.5)
  box(q+Vector3.UP*ht*.5,Vector3(.046,ht,.116),"272e30",METAL,yaw)
 for y in [.071,ht-.067]:
  box(p+Vector3.UP*y,Vector3(length,.131,.109),"323535",METAL,yaw)
 for i in 4:
  box(p+Vector3.UP*(1.056+i*.058),Vector3(length,.018,.059),"b8d3cf",PANEL,yaw)

func storefront():
 for side in [-1.,1.]:
  var w=inner-1.32
  divider(Vector3(side*(1.32+w*.5),.0,-inner),w,.0)
  for i in 2:
   var x=side*(inner-.782-i*.64)
   box(Vector3(x,ht*.5,-inner+.08),Vector3(.569,ht,.158),wood,WOOD)
  var door=Node3D.new()
  add_child(door)
  var pane=MeshInstance3D.new()
  pane.mesh=BoxMesh.new()
  pane.mesh.size=Vector3(1.319,ht-.168,.028)
  var mat=StandardMaterial3D.new()
  mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
  mat.albedo_color=Color(.63,.78,.81,.146)
  mat.roughness=.129
  pane.material_override=mat
  pane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  pane.layers=2
  pane.position.y=(ht-.168)*.5
  door.add_child(pane)
  for i in 3:
   var item=MeshInstance3D.new()
   item.mesh=BoxMesh.new()
   item.mesh.size=Vector3(.037,ht-.13,.044) if i==0 else Vector3(1.32,.031,.037)
   item.position=Vector3(-side*.637,(ht-.13)*.5,0.) if i==0 else Vector3(.0,1.121+.089*i,0.)
   var trim=StandardMaterial3D.new()
   trim.albedo_color=Color("696353" if i==0 else "bdceca")
   trim.metallic=.54
   item.material_override=trim
   item.layers=2
   door.add_child(item)
  leaves.append([door,side])
  var id_plate=Vector3(side*1.883,1.537,-inner+.072)
  box(id_plate,Vector3(.896,.683,.055),brand,PANEL)
  text3(str(floor_no)+"0"+str(index+1),id_plate+Vector3(.0,.048,.037),.237,PAPER)
  text3("SUITE   /   "+"ABCD"[index],id_plate+Vector3(.0,-.182,.037),.087,"dcbf90")
 slide(Vector3.ZERO,.0)
 box(Vector3(.0,ht-.135,-inner+.068),Vector3(3.94,.27,.198),wood,WOOD)
 strip(Vector3(.0,ht-.278,-inner+.155),Vector3(3.94,.022,.021),PAPER,2.06)
 for i in [-1.,1.]:
  var p=Vector3(i*minf(inner-1.,4.83),.0,-inner+1.5)
  strip(p+Vector3.UP*(ht-.044),Vector3(3.88,.021,.073),PAPER,2.023)
  lamp(p+Vector3.UP*(ht-.347),"ffe1ba",1.176,5.474)
 front_desk()

func open_front():
 # A continuous opening facing the lift gallery. No automatic glass
 # leaves, false thresholds, or invisible collision planes here.
 var strip_at=Vector3(.0,ht-.071,-inner+.09)
 box(strip_at,Vector3(2.*inner,.142,.43),wood,WOOD)
 strip(strip_at-Vector3.UP*.079,Vector3(2.*inner-.04,.017,.099),"ffe3bf",2.)
 for side in [-1.,1.]:
  var p=Vector3(side*(inner-.54),ht*.5,-inner)
  block(p,Vector3(.819,ht,.221),wood,WOOD)
  for j in range(-2,3):
   box(p+Vector3(j*.144,.0,.13),Vector3(.039,ht,.073),BRASS,METAL)
 if not satellite:
  front_desk()
  return
 # Department studio in place of a duplicated reception desk. A low
 # library island leaves a view to the windows and a clear middle aisle.
 var island=Vector3(-4.12,.0,-inner-1.58)
 var length=3.76
 block(island+Vector3.UP*.444,Vector3(length,.888,.86),wood,WOOD)
 box(island+Vector3.UP*.918,Vector3(length+.08,.062,.934),"d2b78f",MARBLE)
 for s in [-1.,1.]:
  for j in 8:
   var p=island+Vector3((j-3.5)*.46,.48,s*.436)
   box(p,Vector3(.438,.709,.03),brand,PANEL)
   box(p+Vector3(.0,.221,.024*s),Vector3(.154,.019,.022),BRASS,METAL)
 for j in 3:
  var c=island+Vector3((j-1)*1.26,.955,.0)
  magazines(c,.1*j,3)
  if j==0:continue
  for n in 7:
   var d=c+Vector3((n-3)*.08,.0,-.254)
   var high=.21+.096*absf(cos(j*12+n))
   box(d+Vector3.UP*high*.5,Vector3(.069,high,.181),[brand,wood,"a87953","959575"][n%4],FABRIC)
   box(d+Vector3(.0,high*.61,.092),Vector3(.051,.041,.006),PAPER,PANEL)
 for s in [-1.,1.]:
  var hanger=island+Vector3(s*1.273,2.29,.0)
  rod(hanger,hanger+Vector3.UP*(ht-2.29),.011,BRASS)
 box(island+Vector3.UP*2.298,Vector3(3.277,.413,.091),brand,PANEL)
 text3(unit+"   /   "+company[1].get_slice("   /   ",1),island+Vector3(.0,2.308,.053),.138,PAPER,.0,3.09,true,identity_type())
 strip(island+Vector3.UP*2.071,Vector3(3.245,.047,.088),"ffe0b3",1.92)
 var corner=Vector3(4.38,.0,-inner-1.96)
 match role:
  0:review_table(corner)
  1,2:bulletin(corner)
  3:
   salon(corner-Vector3.RIGHT*1.26,PI*.5,2,brand,wood,"ho","news")
   salon(corner+Vector3.RIGHT*1.26,-PI*.5,2,"35635d",wood)
   table_low(corner,.98,"cec5aa")
   lantern_post(corner+Vector3(-1.29,.0,1.22))
 lamp(island+Vector3.UP*2.02,"ffe1be",1.37,4.5)

# Design studio. A client can walk right round the model, under an oak
# acoustic cloud. Keep the two ends of the mock-up inside a 1.8 m drum.
func review_table(c:Vector3):
 post(c+Vector3.UP*.034,1.86,.029,"514b43",FABRIC)
 post(c+Vector3.UP*.053,1.773,.014,"926344",FABRIC)
 post(c+Vector3.UP*.483,.672,.852,wood,WOOD)
 post(c+Vector3.UP*.116,.693,.052,BRASS)
 post(c+Vector3.UP*.889,.895,.071,BRASS)
 post(c+Vector3.UP*.946,.926,.066,"e9d6b8",MARBLE)
 post(c+Vector3.UP*.997,.803,.038,"23494a",PANEL)
 hull(c+Vector3.UP*.54,Vector3(1.566,.96,1.566))
 for j in 32:
  var a=j*TAU/32.
  box(c+Vector3(.677*sin(a),.498,.677*cos(a)),Vector3(.096,.716,.041),"b4895b",WOOD,a)
 for k in 13:
  var p=c+Vector3((k-6)*.101,1.019,-.026+.168*cos(k*.56))
  var high=.124+.376*pow(.5+.5*sin(k*1.79),2.)+(.319 if k==8 else .0)
  box(p+Vector3.UP*.033,Vector3(.102,.068,.381),"ccaf7b",WOOD)
  box(p+Vector3.UP*(.068+.5*high),Vector3(.089,high,.135),"f1ebe0",PANEL)
  for j in range(1,int(high/.039)):
   box(p+Vector3(.0,.068+j*.039,.0),Vector3(.09,.01,.138),"7e887e",METAL)
  if k%3==1:post(p+Vector3(.0,.099,.306),.024,.166,"e7d499",WOOD)
 var crown=c+Vector3.UP*(ht-.113)
 for j in range(-11,12):
  var span=2.*sqrt(3.15-pow(j*.154,2.))
  box(crown+Vector3(j*.154,-.04,.0),Vector3(.101,.19,span),"a77a4f",WOOD)
 for j in 32:
  var a=j*TAU/32.
  var p=c+Vector3(1.188*sin(a),2.297,1.188*cos(a))
  box(p,Vector3(.237,.082,.061),BRASS,METAL,a)
  strip(p-Vector3.UP*.047,Vector3(.237,.022,.053),"ffdfa5",2.73,a)
  if j%8==0:rod(p,p+Vector3.UP*(ht-2.297),.008,CHARCOAL)
 plant(c+Vector3(1.92,.0,.16),1.49,"9d805b")
 lamp(c+Vector3.UP*2.18,"ffe2b3",1.42,3.54)

# Editorial desk / research feed. Two staggered fascias leave the view
# through the centre and the passage by the pantry open from both sides.
func bulletin(c:Vector3):
 var az=-.393 if role==1 else .287
 var tf=Transform3D(Basis(Vector3.UP,az),c)
 var hue="ae482c" if role==1 else "186563"
 var tier="校樣台    /    PROOFS" if role==1 else "市場資訊    /    RESEARCH"
 var cover="303a3c"
 block(tf*Vector3(.0,.458,.0),Vector3(3.636,.916,.791),cover,WOOD,az)
 box(tf*Vector3(.0,.936,.0),Vector3(3.712,.066,.954),"d1c3ac",MARBLE,az)
 for s in [-1.,1.]:
  var face=az if s>0. else az+PI
  for n in 7:
   var tile=tf*Vector3((n-3)*.514,.473,s*.406)
   box(tile,Vector3(.49,.729,.022),wood,WOOD,az)
   box(tile+tf.basis*Vector3(.0,.186,.017*s),Vector3(.131,.018,.021),BRASS,METAL,az)
  strip(tf*Vector3(.0,.857,.434*s),Vector3(3.597,.026,.014),"ffd681",1.62,az)
  for n in 3:
   var p=tf*Vector3((n-1)*1.156,1.431,.061*s)
   box(p,Vector3(1.143,.667,.112),CHARCOAL,METAL,az)
   Display.lcd(self,p+tf.basis.z*.059*s,face,1.091,.614,SCREENS[role],n+3*int(s<0.))
   if role==1:
    var sheet=tf*Vector3((n-1)*1.156,.992,s*.274)
    box(sheet,Vector3(.414,.044,.266),WHITE,PANEL,az)
    print_proof(sheet+Vector3.UP*.024,.411,face,1,n)
   else:cups(tf*Vector3((n-1)*1.156,.972,.261*s),face)
  text3(tier,tf*Vector3(.0,1.941,.102*s),.149,PAPER,face,2.817)
 box(tf*Vector3(.0,1.941,.0),Vector3(3.551,.286,.189),hue,PANEL,az)
 hull(tf*Vector3(.0,1.497,.0),Vector3(3.551,1.186,.19),az)
 for s in [-1.,1.]:
  box(tf*Vector3(s*1.743,1.39,.0),Vector3(.051,.86,.229),cover,METAL,az)
  rod(tf*Vector3(s*1.543,1.971,.0),tf*Vector3(s*1.543,ht,.0),.018,CHARCOAL)
  box(tf*Vector3(s*1.543,2.419,.0),Vector3(.076,.067,1.58),CHARCOAL,METAL,az)
  strip(tf*Vector3(.0,2.259,.563*s),Vector3(3.944,.042,.075),"fff0d8",2.03,az)
 for j in range(-5,6):
  box(tf*Vector3(.0,2.36,j*.149),Vector3(4.049,.169,.067),cover if j%3 else hue,FABRIC,az)
 plant(tf*Vector3(2.363,.0,.0),1.243,"bdb9a1")
 lamp(tf*Vector3(.0,2.1,.482),"ffe9be",1.26,3.71)

func front_desk():
 var c=reception
 block(c+Vector3.UP*.506,Vector3(3.69,1.013,.829),wood,WOOD)
 box(c+Vector3.UP*1.026,Vector3(3.791,.087,.926),["dfc49f","423f3c","c5c9c7","cfa87a","dbc8ad","b79b72","b0977f","434d51"][studio],MARBLE)
 for k in 41:
  box(c+Vector3((k-20)*.088,.517,.426),Vector3(.018,.895,.03),BRASS,METAL)
 box(c+Vector3(.0,.53,.457),Vector3(2.481,.482,.055),brand,PANEL)
 text3(company[0],c+Vector3(.0,.546,.491),.249,PAPER,.0,2.278,true,identity_type())
 strip(c+Vector3(.0,.13,.448),Vector3(3.69,.026,.026),"ffd79e",2.191)
 monitor(c+Vector3(-.988,1.07,.057),PI,.489,9,1)
 magazines(c+Vector3(.931,1.076,.043),-.172)
 visitor("chi" if index%2==0 else "ho",c+Vector3(0.,.0,-.871),.0,"host")
 var at=c+Vector3(.0,ht*.5,-1.671 if large else -1.219)
 block(at,Vector3(4.659,ht,.161),brand,[WOOD,PANEL,MARBLE,WOOD,PANEL,WOOD,MARBLE,METAL][studio])
 text3(company[0],at+Vector3(-.493,.658,.094),.333,WHITE,.0,2.943,true,identity_type())
 text3(subtitle(),at+Vector3(-.493,.288,.096),.134,"e7cca6",.0,2.981)
 strip(at+Vector3(.0,ht*.5-.119,.187),Vector3(4.482,.044,.151),PAPER,1.86)
 lamp(c+Vector3(.0,ht-.286,-.611),"ffdbaf",1.293,4.46,true)
 plant(c+Vector3(-2.241,.0,-.542),1.471,wood)
 if role==0 or role==3:
  hull(lounge*Vector3(.0,.81,-.59),Vector3(2.426,1.62,.164),lounge.basis.get_euler().y)
 salon(lounge.origin,lounge.basis.get_euler().y,3,brand,wood)
 table_low(lounge*Vector3(.0,.0,1.087),.879,"c7ac8c")
 plant(Vector3(6.699 if role==0 else 6.446,.0,-inner-1.159),1.417,wood)

func slide(q:Vector3,dt:float):
 var near=absf(q.x)<2.174 and absf(q.z+inner)<2.76
 opening=move_toward(opening,1. if near else .0,dt*3.813)
 for entry in leaves:
  entry[0].position=Vector3(entry[1]*(.66+opening*1.34),.0,-inner-.112)
func meeting():
 var cz=-inner-deep*.5
 # Conference room has a 2.2 m doorway and floor-to-ceiling glass.
 for s in [-1.,1.]:
  if join_left:continue
  var n=(deep-2.2)*.5
  divider(Vector3(conf_x,.0,cz+s*(1.1+n*.5)),n,PI*.5)
 if not join_left:text3("會議室   /   BOARDROOM",Vector3(conf_x+.12,1.689,cz+2.31),.119,PAPER,PI*.5,2.18)
 var t=meeting_frame
 var p=t.origin
 var yaw=t.basis.get_euler().y
 var len0=board_length-1.082 if role==3 else board_length
 if role==3:
  for s in [-1.,1.]:
   hull(t*Vector3(s*(len0*.5+.334),.739,.0),Vector3(.677,.111,1.29),yaw)
 block(p+Vector3.UP*.739,Vector3(len0,.111,board_width),["b5956e","62453e","333d47","825b39","b39370","a37c53","443b36","765742"][studio],WOOD,yaw)
 for s in [-1.,1.]:
  box(t*Vector3(s*minf(1.318,len0*.385),.38,.0),Vector3(.179,.72,1.16),CHARCOAL,METAL,yaw)
  var count0=5 if large else 4
  for j in count0:
   var chair=t*Vector3((j-(count0-1)*.5)*.871,.0,s*(board_width*.5+.534))
   desk_chair(chair,yaw+(PI if s>0 else .0),true)
   if j==0 and s<0. and role in [1,3]:visitor("lin",chair,yaw,"meeting",2,true)
  for i in [-1.,1.]:
   magazines(t*Vector3(i*.934,.806,s*.462),yaw+.121,2)
   post(t*Vector3(i*.651,.883,s*.51),.039,.164,"99b6bd",METAL)
 for j in 2:
  var at=t*Vector3((j-.5)*1.73,ht-.577,.0)
  for s in [-1.,1.]:rod(at+t.basis.x*s*.496,at+t.basis.x*s*.496+Vector3.UP*.593,.008,BLACK)
  box(at,Vector3(1.575,.059,.259),brand,METAL if role==2 else WOOD,yaw)
  strip(at-Vector3.UP*.041,Vector3(1.531,.036,.214),PAPER,2.135,yaw)
 lamp(p+Vector3.UP*(ht-.788),"ffe4c3",1.634,6.51)
 var screen=Vector3(p.x,1.53,-inner-.149)
 box(screen,Vector3(3.046,1.737,.174),BLACK,METAL,PI)
 board_pos=screen-Vector3.BACK*.091
 slides=DECKS[role]
 if not publish_surfaces and DisplayServer.get_name()!="headless":
  for id in slides:
   var panel=Display.lcd(self,board_pos,PI,2.976,1.671,SCREENS[role],id,0,.0,true)
   panel.visible=board_screens.is_empty()
   board_screens.append(panel)
 if join_left:return
 for s in [-1.,1.]:plant(screen+Vector3(s*2.57,-1.53,-.907),1.722,wood)

func next_slide():
 slide_index=(slide_index+1)%slides.size()
 for k in board_screens.size():board_screens[k].visible=k==slide_index
 for k in presenter_screens.size():presenter_screens[k].visible=k==slide_index
 return company[4]+"    /    "+str(slide_index+1)+"  /  "+str(slides.size())

func pantry():
 var center=Vector3(inner-.51,.0,-inner-deep*.493)
 var tf=Transform3D(Basis(Vector3.UP,-PI*.5),center)
 var counter=3.31 if join_right else 5.196
 block(center+Vector3.UP*.461,Vector3(.827,.922,counter),wood,WOOD)
 box(center+Vector3.UP*.954,Vector3(.901,.074,counter+.03),"dfceac",MARBLE)
 var count0=5 if join_right else 8
 for k in count0:
  var x=(k-.5*(count0-1))*.642
  box(tf*Vector3(x,.486,.431),Vector3(.617,.797,.045),"937658",WOOD,-PI*.5)
  box(tf*Vector3(x,.801,.481),Vector3(.309,.026,.058),BRASS,METAL,-PI*.5)
  box(tf*Vector3(x,2.167,-.151),Vector3(.619,.721,.54),wood,WOOD,-PI*.5)
 strip(tf*Vector3(.0,1.796,.092),Vector3(.047,.025,counter-.04),"ffdfa8",2.362)
 text3("茶水間   /   PANTRY",tf*Vector3(.0,2.121,.166),.131,PAPER,-PI*.5,2.52)
 for j in 3:cups(tf*Vector3(j*.649,.992,.124),-PI*.5)
 box(tf*Vector3(-1.249,1.252,.0),Vector3(.432,.52,.534),BLACK,METAL)
 box(tf*Vector3(-1.249,1.413,.269),Vector3(.058,.143,.394),SILVER,METAL)
 post(tf*Vector3(-1.249,1.067,.283),.069,.149,WHITE,PANEL)
 if large and not join_right:
  var table=center-Vector3.RIGHT*2.333
  block(table+Vector3.UP*.941,Vector3(.911,.089,4.03),"936c49",WOOD)
  for s in [-1.,1.]:
   box(table+Vector3(.0,.453,s*1.48),Vector3(.737,.916,.174),BLACK,METAL)
   cups(table+Vector3(.0,.991,s*.871),.04)
   for j in [-1.,1.]:
    var pt=table+Vector3(s*.799,.0,j*.838)
    post(pt+Vector3.UP*.379,.042,.713,CHARCOAL,METAL)
    post(pt+Vector3.UP*.705,.242,.103,brand,FABRIC)
    post(pt+Vector3.UP*.041,.221,.071,BLACK,METAL)
    hull(pt+Vector3.UP*.362,Vector3(.43,.75,.43))
  for j in 3:
   var at=table+Vector3(.0,2.18,(j-1)*1.237)
   rod(at,at+Vector3.UP*(ht-2.18),.013,BLACK)
   post(at,.223,.172,BRASS,METAL)
   post(at-Vector3.UP*.093,.209,.025,PAPER,PANEL,1.87)
 lamp(center+Vector3(-1.28,2.536,.0),"ffdda6",1.664,4.88)
# Keep the same number and ordering of chairs, desks and screens as the
# baked suite. A single frame moves each group, including seated occupants,
# screen quads and collision shapes. Depth is measured from the storefront.
var banks=[]
var reception:Vector3
var lounge:Transform3D
var meeting_frame:Transform3D
var board_length:float
var board_width:float

func arrange():
 reception=Vector3(-3.985,.0,-inner-(1.695 if large else 1.774))
 var wait_x=[5.49,3.89,4.54,2.862][role]
 var wait_z=[1.953,1.29,1.243,1.951][role]
 var face=[-PI*.5,PI,PI,PI*.5][role]
 lounge=Transform3D(Basis(Vector3.UP,face),Vector3(wait_x,.0,-inner-wait_z))
 var center=Vector3(-outer+deep*.471,.0,-inner-deep*.5)
 var az=[.0,PI*.5,.0,PI*.5][role]
 meeting_frame=Transform3D(Basis(Vector3.UP,az),center)
 board_length=4.76 if large else 3.81
 board_width=[1.87,1.52,1.413,1.684][role]
 for side in [-1,1]:
  for row in (2 if large else 1):
   var x=side*(4.264 if large else 3.68)
   var z=6.05+maxf(0.,deep-8.226)*.387
   var angle=.0
   var pitch=1.534
   var project=side>0 and row==0 and role!=2
   if large:z=6.106+row*4.024
   if project:
    # Accessible from the pantry and the aisle. The model, proofs and
    # sample stools need different amounts of standing room.
    x=[4.337,4.693,0.,3.788][role] if large else 3.693
    z=[5.381,5.71,0.,5.11][role] if large else z-.611
   elif role==0:
    # Longitudinal drafting spine, facing banks of designers.
    angle=PI*.5
    pitch=1.252 if large else 1.469
    z=6.18+row*3.917 if large else z
    x=side*(4.341 if large else 4.213)
   elif role==1:
    # Proof readers turn towards the print island. Copy desks run
    # crosswise next to the newsroom and its overhead page rail.
    if large and row:
     angle=side*PI*.5
     pitch=1.29
     z=9.899
     x=side*4.471
    elif not large:x=-3.432
   elif role==2:
    # Four parallel trading benches with a wide central spine.
    x=side*((4.061 if row else 4.46) if large else 3.25)
    if large:z=6.09+row*4.016
   else:
    # Small consulting teams, paired on a shallow chevron.
    angle=(.158 if large else .135)*(1 if row else -1)*side
    pitch=1.374 if large else 1.467
    if large:
     z=6.21+row*3.899
     x=side*(3.904 if row else 4.653)
   if satellite and large:
    # Shared studios use the space freed up by the private huddle rooms.
    # Retain a straight central route from the lift to the curtain wall.
    if role==0:
     if row:
      angle=.0
      pitch=1.49
      z=10.087
      x=-7.9 if side<0 else 3.47
     elif project:x=4.634
     else:x=-7.49
    elif role==1:
     if row:
      angle=.0
      pitch=1.448
      x=side*4.13
      z=10.073
     elif project:x=5.898
     else:x=-6.982
    elif role==2:
     x=side*3.694 if row else (-7.063 if side<0 else 5.062)
     z=9.92 if row else 5.854
   var pose=Transform3D(Basis(Vector3.UP,angle),Vector3(x,.0,-inner-z))
   banks.append({"pose":pose,"yaw":angle,"pitch":pitch,"project":project,"side":side,"row":row})

func desks():
 var n=3 if large else 2
 for bay in banks:
  var t:Transform3D=bay.pose
  var p=t.origin
  var pitch:float=bay.pitch
  var az:float=bay.yaw
  var j:int=bay.row
  if bay.project:
   project_bench(p,4.18 if large else 3.06)
   continue
  var length=n*pitch
  block(p+Vector3.UP*.742,Vector3(length,.074,1.552),"ddd4c6" if role!=0 else "a0825f",WOOD,az)
  for end in [-1.,1.]:
   for dz in [-.675,.675]:
    box(t*Vector3(end*(length*.5-.085),.352,dz),Vector3(.054,.709,.068),CHARCOAL,METAL,az)
  box(p+Vector3.UP*.864,Vector3(length,.603,.047),brand,FABRIC,az)
  for row in [-1.,1.]:
   var yaw=az+(.0 if row==1. else PI)
   var axis=Basis(Vector3.UP,yaw)
   for k in n:
    var x=(k-(n-1)*.5)*pitch
    var place=t*Vector3(x,.779,row*.23)
    var screen_no=posmod(k+2*j+int(row>0)+index,5)
    monitor(place-axis.x*(.176 if role==2 else .0),yaw,.575,SCREENS[role],screen_no)
    if role==2:monitor(place+axis.x*.39,yaw,.49,11,(screen_no+2)%6)
    else:magazines(place-axis.x*.466+axis.z*.207,.137+yaw,3)
    var seat=t*Vector3(x,.0,row*1.199)
    desk_chair(seat,yaw+PI)
    if k==(index+j)%n and row==bay.side:
     visitor(["ho","lin","chi","wan"][posmod(index+j+int(row>0.),4)],seat,yaw+PI,"type",k,true)
    if k==0:post(place+axis*Vector3(-.504,.063,.46),.046,.124,WHITE,PANEL)

# Paper proofs use room illumination and the same artwork as the workstations.
func print_proof(p:Vector3,w:float,angle:float,kind:int,page_no:int):
 if publish_surfaces or DisplayServer.get_name()=="headless":return
 var file=["briefs.png","gazetteart.png","railprops.png","railprops.png"][kind]
 var art=b.tex(file)
 var origin=Vector2(339,11) if kind==0 else Vector2(4.+760.*(page_no%3),591.+431.*floorf(page_no/3.))
 var size=Vector2(714,428) if kind==0 else Vector2(751,422)
 if kind>=2:
  origin=[Vector2(498,2),Vector2(827,2),Vector2(2,500)][page_no%3]
  size=Vector2(325,422)
 var mat=StandardMaterial3D.new()
 mat.albedo_texture=art
 mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
 mat.uv1_offset=Vector3(origin.x/art.get_width(),origin.y/art.get_height(),.0)
 mat.uv1_scale=Vector3(size.x/art.get_width(),size.y/art.get_height(),1.)
 mat.roughness=.71
 var page=MeshInstance3D.new()
 page.layers=2
 page.mesh=QuadMesh.new()
 page.mesh.size=Vector2(w,w*size.y/size.x)
 page.mesh.material=mat
 page.position=p
 page.basis=Basis(Vector3.UP,angle)*Basis(Vector3.RIGHT,.0 if kind==2 else -PI*.5)
 page.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 page.visibility_range_end=18.
 add_child(page)

func project_bench(p:Vector3,length:float):
 var top=p+Vector3.UP*.917
 var half=length*.5
 block(top-Vector3.UP*.046,Vector3(length,.092,1.486),"b9936a" if role==0 else "e4d8c4",WOOD)
 for side in [-1.,1.]:
  var leg=p+Vector3(side*(half-.293),.0,.0)
  for edge in [-1.,1.]:
   beam(leg+Vector3(.0,.04,.664*edge),leg+Vector3(.0,.838,.238*edge),.093,.088,CHARCOAL,METAL)
  box(leg+Vector3.UP*.262,Vector3(.084,.087,1.124),BRASS,METAL)
  hull(leg+Vector3.UP*.422,Vector3(.12,.846,1.21))
  rod(p+Vector3(side*(half-.45),ht,.0),p+Vector3(side*(half-.45),2.151,.0),.009,BLACK)
 box(p+Vector3.UP*2.157,Vector3(length-.414,.106,.186),CHARCOAL,METAL)
 strip(p+Vector3.UP*2.099,Vector3(length-.473,.014,.158),"fff0d6",1.83)
 lamp(p+Vector3.UP*1.989,"ffeac6",.77,2.93)
 if role==0:
  # A pier study, with a line of steel trusses over an extended deck.
  box(top+Vector3(-.397,.018,.0),Vector3(1.784,.036,1.17),"285760",PANEL)
  box(top+Vector3(-.397,.051,.0),Vector3(1.653,.032,.781),"e9debf",WOOD)
  for j in 9:
   var at=top+Vector3(-1.133+j*.184,.067,.0)
   for side in [-1.,1.]:
    var foot=at+Vector3(.0,.0,.29*side)
    var joint=foot+Vector3(.0,.305,.064*side)
    rod(foot,joint,.012,WHITE,METAL)
    rod(joint,at+Vector3(.0,.432,.0),.014,WHITE,METAL)
    if j<8:
     rod(joint,joint+Vector3(.184,.0,.0),.009,SILVER,METAL)
     if j%2==0:rod(foot,joint+Vector3(.184,.0,.0),.008,BRASS)
  rod(top+Vector3(-1.133,.499,.0),top+Vector3(.339,.499,.0),.012,BRASS)
  print_proof(top+Vector3(.95,.004,.199),.851,-.081,0,0)
  for j in 3:
   var at=top+Vector3(.943,.044,-.494+.099*j)
   rod(at-Vector3.RIGHT*.443,at+Vector3.RIGHT*.443,.044,WHITE,PANEL)
   rod(at-Vector3.RIGHT*.013,at+Vector3.RIGHT*.013,.045,brand)
 elif role==1:
  # Printed proofs clipped to a review rail, with flat layouts below.
  var n=4 if large else 3
  for k in n:
   var point=top+Vector3((k-(n-1)*.5)*.86,.0,.0)
   box(point+Vector3.UP*.353,Vector3(.843,.706,.043),"5b5247",FABRIC)
   for side in [-1.,1.]:
    var az=.0 if side>0 else PI
    var sheet=point+Vector3(.0,.072,.381*side)
    box(sheet-Vector3.UP*.036,Vector3(.664,.072,.435),PAPER,PANEL,az)
    if k%2==0:
     for j in [-1.,1.]:print_proof(sheet+Vector3(.155*j,.003,.0),.294,az,3,k+int(j>0))
    else:print_proof(sheet+Vector3.UP*.003,.65,az,1,k+int(side<0))
    for page_no in 2:
     var flyer=point+Vector3(.368*(page_no-.5),.374,side*.029)
     box(flyer,Vector3(.329,.463,.01),PAPER,PANEL)
     print_proof(flyer+Vector3(.0,-.003,.007*side),.317,az,2,2*k+page_no+int(side<0))
     box(flyer+Vector3(.0,.219,.014*side),Vector3(.044,.047,.014),BRASS,METAL)
 else:
  # Material library for project reviews and client meetings.
  var n=7 if large else 5
  for k in n:
   var at=top+Vector3((k-(n-1)*.5)*.445,.0,.0)
   var sample=["83512f","bfa174","3b5254","b6b8ad","82766b","e3d9c2","32373a"][k]
   var finish=[WOOD,METAL,FABRIC,MARBLE,TILE,PANEL,METAL][k]
   box(at+Vector3.UP*.088,Vector3(.398,.176,.307),wood,WOOD)
   part(0,at+Vector3(.0,.353,-.064),Vector3(.371,.537,.053),Basis(Vector3.RIGHT,-.18),sample,finish,.0)
   for side in [-1.,1.]:
    box(at+Vector3(.0,.017,.438*side),Vector3(.341,.034,.367),sample,finish)
    box(at+Vector3(.0,.038,.574*side),Vector3(.201,.008,.057),WHITE,PANEL)
  for side in [-1.,1.]:
   var stool=p+Vector3(.856*side,.0,-1.07)
   post(stool+Vector3.UP*.324,.039,.626,BLACK)
   post(stool+Vector3.UP*.628,.207,.081,brand,FABRIC)
   post(stool+Vector3.UP*.021,.189,.042,BLACK)
   hull(stool+Vector3.UP*.336,Vector3(.408,.672,.409))

func desk_chair(p:Vector3,yaw:float,executive=false):
 var t=Transform3D(Basis(Vector3.UP,yaw),p)
 hull(t*Vector3(.0,.418,-.065),Vector3(.557,.841,.521),yaw)
 post(p+Vector3.UP*.238,.042,.391,SILVER)
 for j in 5:
  var tip=p+Vector3(.32*sin(j*TAU/5.),.072,.32*cos(j*TAU/5.))
  rod(p+Vector3.UP*.124,tip,.019,BLACK)
  post(tip,.039,.081,BLACK)
 var finish=["385651","843e32","304055","856444","795242","35494e","4c4640","435449"][studio] if executive else "2c363a"
 box(t*Vector3(.0,.438,.0),Vector3(.513,.119,.481),finish,FABRIC,yaw)
 var tilt0=t.basis*Basis(Vector3.RIGHT,-.13)
 part(0,t*Vector3(.0,.812,-.27),Vector3(.483,.722,.091),tilt0,finish,FABRIC,.0)
 for j in (6 if executive else 3):
  var p0=t*Vector3(.0,.631+.093*j,-.212-.012*j)
  part(0,p0,Vector3(.433,.091,.072),tilt0,finish,FABRIC,.0)
 box(t*Vector3(.0,.671,-.328),Vector3(.056,.437,.056),SILVER,METAL,yaw)
 if executive:
  part(0,t*Vector3(.0,1.161,-.312),Vector3(.432,.176,.125),tilt0,finish,FABRIC,.0)
 for i in [-1.,1.]:
  box(t*Vector3(i*.273,.662,.0),Vector3(.049,.049,.276),BLACK,METAL,yaw)
  box(t*Vector3(i*.273,.548,-.071),Vector3(.032,.224,.044),BLACK,METAL,yaw)
func fitout():
 for j in range(0,4 if large else 2):
  var pos=Vector3(inner-1.488-j*1.354,.0,-outer+.853)
  block(pos+Vector3.UP*.387,Vector3(1.343,.774,.545),"9f907d",WOOD)
  box(pos+Vector3.UP*.788,Vector3(1.342,.039,.555),"c8beaa",MARBLE)
  for h in 2:
   box(pos+Vector3(.0,.248+h*.318,.277),Vector3(1.301,.296,.037),wood,WOOD)
   box(pos+Vector3(.0,.334+h*.318,.304),Vector3(.312,.025,.04),SILVER,METAL)
  if j%2:magazines(pos+Vector3(.0,.814,.0),.02,3)
  else:
   for n in 6:
    box(pos+Vector3(.094*n-.37,.981,.0),Vector3(.084,.345,.231),brand if n%2 else "918579",PANEL)
    box(pos+Vector3(.094*n-.37,1.044,.118),Vector3(.061,.126,.01),PAPER,PANEL)
 if not large or satellite:return
 # A second glazed room for small, quiet conversations. A 1.48 m gap in
 # the side wall opens onto the passage behind the workstations.
 var pod=Vector3(-inner+2.592,.0,-outer+2.174)
 divider(pod+Vector3(.0,.0,1.807),4.953,.0)
 divider(pod+Vector3(2.476,.0,-1.14),2.053,PI*.5)
 box(pod+Vector3(.0,2.3,1.862),Vector3(2.139,.267,.059),brand,PANEL)
 text3("小會議室   /   HUDDLE",pod+Vector3(.0,2.302,1.897),.124,PAPER,.0,1.932)
 post(pod+Vector3.UP*.371,.114,.741,BRASS)
 post(pod+Vector3.UP*.753,.731,.065,"b99166",WOOD)
 hull(pod+Vector3.UP*.381,Vector3(1.41,.77,1.41))
 magazines(pod+Vector3(.0,.792,.0),.27,3)
 for k in [-1.,1.]:
  desk_chair(pod+Vector3(k*1.162,.0,.0),-k*PI*.5)
  cups(pod+Vector3(.447*k,.796,.077))
 var p=Vector3(-inner+2.642,.0,-inner-2.142)
 if role==0:
  block(p+Vector3.UP*.45,Vector3(2.947,.91,1.037),wood,WOOD)
  box(p+Vector3.UP*.923,Vector3(2.977,.044,1.058),PAPER,MARBLE)
  for j in 15:
   var h=.173+.76*pow(absf(sin(j*2.928+4.1)),3.)
   var at=p+Vector3((j-7)*.177,.957,-.108)
   box(at+Vector3.UP*h*.5,Vector3(.117,h,.173),WHITE,PANEL)
   for k in floori(h/.058):box(at+Vector3(.0,k*.058+.024,.088),Vector3(.11,.013,.008),"697673",METAL)
   box(at+Vector3(.0,.067,.264),Vector3(.137,.138,.148),PAPER,PANEL)
 elif role==1:
  block(p+Vector3.UP*.442,Vector3(3.146,.884,1.042),wood,WOOD)
  for j in 8:magazines(p+Vector3((j%4-1.5)*.647,.899,(j/4-.5)*.481),.064,5)
 else:
  salon(p,.0,3,brand,wood,"ho","news")
  table_low(p+Vector3(.0,.0,1.027),.707,"ded1c3")
 plant(Vector3(inner-1.314,.0,-outer+2.132),1.349,wood)

var served=null
func new_coffee():
 if is_instance_valid(served):served.queue_free()
 served=Node3D.new()
 add_child(served)
 served.position=Vector3(inner-(2.84 if large and not join_right else .64),.992,-inner-deep*.5+.424)
 for k in 3:
  var node=MeshInstance3D.new()
  var cup=CylinderMesh.new()
  cup.top_radius=[.118,.059,.054][k]
  cup.bottom_radius=[.091,.048,.054][k]
  cup.height=[.014,.114,.007][k]
  var mat=StandardMaterial3D.new()
  mat.albedo_color=Color("51291c" if k==2 else "e7e2d9")
  cup.material=mat
  node.mesh=cup
  node.layers=2
  node.position.y=[.009,.073,.131][k]
  served.add_child(node)

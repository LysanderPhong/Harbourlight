extends "res://scripts/hospitality.gd"

const Wing=preload("res://scripts/office_wing.gd")
const Lookout=preload("res://scripts/office_view.gd")
const LETTERS=["A","B","C","D"]
const LABELS=["建築設計","編輯部","金融研究","顧問服務","品牌設計","出版策劃","資產管理","工程顧問"]
const FloorPlan=preload("res://scripts/office_plan.gd")
var plan
var gallery

static func directory(tag:int,storey:int,tenant:int)->String:
 var layout=FloorPlan.kind(tag,storey)
 if layout==0:return ["开放设计事务所","开放编辑部","开放金融研究院"][clampi(tenant,0,2)]
 return FloorPlan.NAMES[layout]
var wings=[]
var windows=[]
var edge=24.
var core=8.6
var ring=11.6
var clear=3.1
var tenants=[]
var zone=-1
var page=0
var sun
var top=1
var last_coffee=-10.

func build():
 var tag=e.suites.tag
 var row=e.city.fronts[tag]
 top=maxi(1,e.upper_number)
 # Gross area includes the lift bank, public galleries and service cores.
 # At IFC2 the four perimeter suites total ~2140 m2 before partitions.
 edge=clampf(sqrt(maxf(80.,row[9]))*.469,16.42,26.65)
 if tag==25589595:edge=26.73
 if tag==148554945:edge=25.54
 core=edge*.499-3.07
 ring=core+3.07
 clear=3.3 if tag==25589595 and top<36 else 2.91 if edge<22. else 3.07
 start=Vector3(.0,.047,.666)
 tilt=-.019
 radius=123.
 plan=FloorPlan.new(tag,top)
 gallery=preload("res://scripts/office_gallery.gd").new(tag,top)
 var first=maxi(0,["kingway","gazette","highmark"].find(e.suites.name_key))
 var variant=posmod((tag>>4)+top,2)
 var offset=1 if variant==0 else 2
 tenants=[first,(first+offset)%3+4,(first+3-offset)%3,3+variant*4]
 deck(.0,Vector4(3.,4.,clear,.54),"f9e4ca")
 surface.set_shader_parameter("hall",b.tex("stone_lobby_r.png"))
 box(Vector3(0,-.113,0),Vector3(edge*2.,.226,edge*2.),gallery.tone[0],FLOOR)
 box(Vector3(0,clear+.09,0),Vector3(2.*edge,.18,2.*edge),gallery.tone[6],PANEL)
 for k in 4:
  var angle=-k*PI*.5
  var wing=Wing.new()
  wing.rotation.y=angle
  add_child(wing)
  wing.place(k,tenants[k],edge,core,ring,clear,top)
  plan.attach(wing,k,tenants)
  wing.setup(e)
  wings.append(wing)
  if not publish_surfaces and DisplayServer.get_name()!="headless":
   var pane=Lookout.new()
   add_child(pane)
   pane.mount(e,wing.glazing,edge,clear,angle)
   windows.append(pane)
 for i in [-1.,1.]:
  for j in [-1.,1.]:
   if plan.pier(i,j):service_core(i,j)
   else:plan.lounge(self,i,j)
 # A clear central sightline from the lifts to every suite entrance.
 for k in 4:
  var tf=Basis(Vector3.UP,-k*PI*.5)
  for sign_s in [-1.,1.]:
   var off=sign_s*(core+1.53)
   box(tf*Vector3(off,.004,-ring*.5),Vector3(.039,.008,ring),"9c8761",METAL,-k*PI*.5)
   strip(tf*Vector3(sign_s*1.548,clear-.025,-(ring+1.89)*.5),Vector3(.056,.04,ring-1.89),gallery.tone[5],1.548,-k*PI*.5)
  var descriptor=LETTERS[k]+"   /   "+wings[k].suite_number()
  var ats=tf*Vector3(.0,clear-.337,-core+.39)
  box(ats,Vector3(3.34,.443,.094),"182629",METAL,-k*PI*.5)
  text3("↑   "+descriptor+"    "+(wings[k].unit if wings[k].satellite else LABELS[tenants[k]]),ats+tf.z*.055,.182,PAPER,-k*PI*.5,3.02)
  for s in [-1.,1.]:rod(ats+tf.x*s*1.454,ats+tf.x*s*1.454+Vector3.UP*.34,.013,BLACK)
  lamp(tf*Vector3(.0,clear-.371,-core*.6),"ffe1bd",1.253,6.47)
 gallery.cross_hall(self)
 sun=daylight(true)
 sun.rotation=Basis.looking_at(Vector3(-.42,-.229,.91).normalized(),Vector3.UP).get_euler()
 if not windows.is_empty():
  e.threshold=self
  g.air.threshold=self
 adapt()
 detail=str(top)+"F    /    公共电梯厅"
 print("OFFICE ",tag,"  ",top,"F  edge=",edge,"  tenant m2=",4.*(edge*edge-ring*ring),"  tenants=",tenants)

func service_core(i:float,j:float):
 var hall=2.25
 var width=core-hall
 var mid=(hall+core)*.5
 var c=Vector3(mid*i,clear*.5,mid*j)
 block(c,Vector3(width,clear,width),gallery.tone[1],MARBLE)
 var face=-i*PI*.5
 var num=2 if width>5. else 1
 var metal=gallery.tone[3]
 for index in num:
  var at=Vector3((hall-.086)*i,.0,(mid+(index-(num-1)*.5)*2.58)*j)
  box(at+Vector3.UP*1.208,Vector3(1.819,2.416,.168),"252628",METAL,face)
  for side in [-1.,1.]:
   box(at+Vector3(-i*.096,1.184,.365*side),Vector3(.718,2.354,.055),metal,METAL,face)
   box(at+Vector3(-i*.112,1.192,.846*side),Vector3(.092,2.39,.162),"ad9472",METAL,face)
  box(at+Vector3(-i*.105,2.559,.0),Vector3(.634,.226,.047),BLACK,PANEL,face)
  text3("▼   "+str(top),at+Vector3(-i*.134,2.559,.0),.153,"f7d9a2",face)
  box(at+Vector3(-i*.04,1.148,1.055),Vector3(.117,.519,.064),BLACK,METAL,face)
  text3("▼",at+Vector3(-i*.077,1.131,1.055),.077,PAPER,face)
  strip(at+Vector3(-i*.192,clear-.061,.0),Vector3(1.92,.028,.048),PAPER,2.,face)
 var dir=PI if j>0. else .0
 var panel_pt=Vector3(i*mid,1.466,j*(hall-.046))
 box(panel_pt,Vector3(width-.06,2.889,.074),gallery.tone[7],WOOD,dir)
 gallery.core_face(self,i,j,mid,width)
 var end_pt=Vector3(mid*i,1.242,(core+.04)*j)
 var out_dir=0. if j>0 else PI
 box(end_pt,Vector3(1.39,2.487,.076),"474541",WOOD,out_dir)
 box(end_pt+Vector3(.44,.0,j*.09),Vector3(.054,.578,.074),BRASS,METAL)
 text3("後勤  /  SERVICE" if i<0. else "洗手間  /  WC",end_pt+Vector3(.0,.476,.065*j),.117,PAPER,out_dir,1.17)
 for p in [Vector3(i*(core+1.6),clear-.481,j*mid),Vector3(i*mid,clear-.481,j*(core+1.6))]:
  lamp(p,"f7e6d5",1.074,5.16)
 var line_pt=Vector3(i*(core+.06),1.394,j*mid)
 box(line_pt,Vector3(.11,2.782,width-.133),gallery.tone[7],WOOD)
 for n in 13:
  box(line_pt+Vector3(i*.071,.0,(n-6)*width/13.),Vector3(.024,2.756,.034),BRASS,METAL)
 plant(Vector3(i*(core+.69),0.,j*(core+.64)),1.338,"66625b")

func adapt():
 super.adapt()
 mood(.954,false,.00084 if g.air.clock_id==1 else .0)
 g.air.env.ambient_light_energy=.331
 g.air.env.ambient_light_color=Color("cbddeb")
 for wing in wings:wing.surface.set_shader_parameter("room",Vector4(.0,g.air.night,g.air.clock_id,.0))
 if sun:
  sun.light_energy=[1.91,3.36,.46,.0][g.air.clock_id]*(1.-.76*g.air.showers)
  sun.light_color=Color("ffd29e")
  sun.light_volumetric_fog_energy=.91
 for wing in wings:
  if wing.glazing:wing.glazing.set_shader_parameter("night",g.air.night)
func update(force=false):
 if not visible or not is_visible_in_tree() or not g.air.indoors:return
 var shown=false
 for pane in windows:
  if pane.draw_if_visible(force):shown=true
 if g.city.visible!=shown:
  g.city.visible=shown
  g.cars.visible=shown
  g.scenery.visible=shown
 g.air.water.visible=shown
func close():
 for pane in windows:pane.close()
func fit(p:Vector3):
 return Vector3(clampf(p.x,.217-edge,edge-.217),clampf(p.y,.24,clear-.192),clampf(p.z,.217-edge,edge-.217))
func tick(dt:float):
 total+=dt
 var p=local()
 var next=-1
 for k in 4:
  var office=wings[k]
  var q=office.basis.inverse()*p
  office.slide(q,dt)
  if q.z< -ring and q.x<=ring:next=k
 if next!=zone:
  zone=next
  page=0
  detail=str(top)+"F    /    公共电梯厅" if zone<0 else wings[zone].section()
func label()->String:return "乘电梯回大堂" if zone<0 else "查看楼层索引" if page!=1 else "收起楼层索引"
func pantry_near():
 if zone<0:return false
 var q=wings[zone].basis.inverse()*local()
 return q.distance_to(Vector3(ring-1.65,.0,-(ring+edge)*.5))<2.66
func in_boardroom()->bool:
 if zone<0:return false
 var q=wings[zone].basis.inverse()*local()
 return q.x< -ring-.24 and q.z< -ring
func hints()->String:
 if in_boardroom():return "F  切换会议演示    ·    Q  天台"
 if pantry_near():return "F  冲一杯咖啡    ·    Q  天台"
 if zone<0:return "F  楼层索引    ·    "+FloorPlan.NAMES[plan.layout]+"    ·    Q  天台"
 return "F  "+("收起简报" if page==2 else "查看公司简报")+"    ·    Q  天台"
func interact():
 if zone<0:e.suites.lift(e)
 else:page=0 if page==1 else 1
func use():
 if in_boardroom():
  page=0
  g.notice(wings[zone].next_slide())
  g.sound.cue("click",-9.)
  return
 if pantry_near():
  if total-last_coffee>3.:
   last_coffee=total
   var wing=wings[zone]
   wing.new_coffee()
   g.sound.cue("chime",-8.)
  g.notice("咖啡已放到吧台   /   "+wings[zone].company[0])
  return
 if zone<0:page=0 if page else 1
 else:page=0 if page==2 else 2
 g.sound.cue("click",-7.)
func action():
 page=0
 e.start_terrace()
func draw_card(u):
 if page==0:return
 var x=u.w-476.
 var y=116.
 u.fill(x,y,426.,349.,Color("091b22f5"))
 u.fill(x,y,426.,4.,u.GOLD)
 if page==2 and zone>=0:
  var tenant=wings[zone]
  u.txt(tenant.section(),x+26.,y+39.,25,u.PAPER,u.BOLD,0,376.)
  u.txt(tenant.subtitle(),x+26.,y+79.,17,u.ICE,u.REG)
  u.txt("18:21     /     交接便笺",x+26.,y+134.,22,u.GOLD,u.BOLD)
  for i in 3:u.txt(tenant.brief()[i],x+26.,y+185.+i*38.,18,u.PAPER,u.REG,0,373.)
  u.txt("F    收起",x+26.,y+311.,17,u.ICE,u.BOLD)
  return
 floor_plan(u,x-342.,y)
 u.txt(str(top)+"F     /     "+FloorPlan.NAMES[plan.layout],x+25.,y+44.,26,u.GOLD,u.BOLD)
 for k in 4:
  var wing=wings[k]
  u.txt(LETTERS[k]+"   "+wing.section(),x+26.,y+96.+k*53.,19,u.ICE if k==zone else u.PAPER,u.BOLD,0,374.)
  u.txt(wing.subtitle(),x+61.,y+118.+k*53.,14,u.MUTED,u.REG)
 u.txt("沿吊牌前往 A – D 区    ·    电梯厅 E 回大堂",x+26.,y+312.,17,u.GOLD,u.REG,0,378.)

func floor_plan(u,x,y):
 u.fill(x,y,334.,349.,Color("071921f5"))
 u.fill(x,y,334.,4.,u.ICE)
 u.txt("樓層平面圖   /   "+str(top)+"F",x+22.,y+36.,20,u.PAPER,u.BOLD)
 var o=Vector2(x+167.,y+192.)
 var scale0=124./edge
 var margin=ring*scale0
 var inner=core*scale0
 var c=2.25*scale0
 u.fill(o.x-124.,o.y-124.,248.,248.,Color("466264"))
 for k in 4:
  var angle=k*PI*.5
  var a=Vector2(-124.,-124.).rotated(angle)
  var b0=Vector2(margin,-margin).rotated(angle)
  var low=o+Vector2(minf(a.x,b0.x),minf(a.y,b0.y))
  var team=plan.owners[k]
  var linked_area=zone>=0 and team==plan.owners[zone]
  var tone=Color("8e633d") if linked_area else Color(FloorPlan.SHADES[team])
  u.fill(low.x+1.,low.y+1.,absf(a.x-b0.x)-2.,absf(a.y-b0.y)-2.,tone)
  # Joined corners have real walk-through aisles either side of a
  # short screen wall. The opaque marks show the remaining wall.
  var corner=o+Vector2(margin,(-124.-margin)*.5).rotated(angle)
  var halfspan=(124.-margin)*.5
  var axis=Vector2(0.,1.).rotated(angle)
  if plan.linked(k):
   u.line(corner-axis*(halfspan-1.),corner+axis*(halfspan-1.),tone,3.)
   halfspan=1.83*scale0
  u.line(corner-axis*halfspan,corner+axis*halfspan,Color("10242a"),2.3)
  var mid=o+Vector2(.0,-94.).rotated(angle)
  u.txt(LETTERS[k],mid.x,mid.y,21,u.PAPER,u.BOLD,1)
  var door_at=o+Vector2(.0,-margin).rotated(angle)
  if wings[k].open_face:
   var across=Vector2(margin*.75,0.).rotated(angle)
   u.line(door_at-across,door_at+across,u.GOLD,2.)
  else:u.cx(door_at.x,door_at.y,3.4,u.GOLD)
  var q=Vector2(c,c).rotated(angle)
  var t=Vector2(inner,inner).rotated(angle)
  if plan.pier(q.x,q.y):u.fill(o.x+minf(q.x,t.x),o.y+minf(q.y,t.y),inner-c,inner-c,Color("14242c"))
  else:
   var centre=o+(q+t)*.5
   u.cx(centre.x,centre.y,(inner-c)*.26,Color("b18d69"))
 var p=local()
 var here=o+Vector2(p.x,p.z)*scale0
 u.cx(here.x,here.y,6.,u.PAPER)
 u.cx(here.x,here.y,3.6,Color("12c2ad"))
 u.line(here,here+Vector2(-sin(g.yaw),-cos(g.yaw))*14.,u.PAPER,2.)

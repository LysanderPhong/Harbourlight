extends "res://scripts/west_people.gd"
# Scaled station layout. Identifiers on the sign, ticker, ticket and the
# corresponding coach are all resolved from this one service table.
const SERVICES=[
 ["G 8901","福田","Futian",11,0,14,0],
 ["G 8935","深圳北","Shenzhenbei",14,1,18,0],
 ["G 6516","虎门","Humen",8,2,28,1],
 ["G 6588","广州南","Guangzhou South",6,3,34,1],
 ["G 8969","广州东","Guangzhou East",15,4,37,1],
 ["G 6590","深圳北","Shenzhenbei",7,1,24,0],
 ["G 8981","福田","Futian",18,0,18,0]]
const SERVICE_ZH=["福田","深圳北","虎門","廣州南","廣州東"]
const WAYPOINT_ZH=["深圳福田","深圳北","东莞虎门","广州南","广州东"]
const TRAIN_X=5.773
const BORE=-307.36
const PIT=-1.449
const LIGHTWELL=4.955
const PLATFORM_START=-48.44
const STATIONSIGN="22343d"
const ROOFWHITE="d2d3cf"
var rail_fleet=[]
var car_system=null
var boarding_spots=[]
var platform_signage=[]
var hsr_table={}
var concourse_clocks=[]
var station_near=-1
var station_step=0
var platform_beacons=[]
var rail_glow=[]
var rail_services=[]

func platform_side(platform:int):
 for i in PAIRS.size():
  var row=PAIRS[i]
  if platform in row:return [ISLANDS[i],-1. if row[0]==platform else 1.,i]
 return []
func line_of(platform:int):
 for i in SERVICES.size():
  if SERVICES[i][3]==platform:return i
 return -1

func platform_number(p:Vector3,yaw:float,left,right):
 var a=Basis(Vector3.UP,yaw)
 var v=p+Vector3.UP*3.416
 var w=5.624
 for s in [-1.,1.]:
  rod(v+a.x*s*1.411,Vector3(v.x+s*1.411*a.x.x,5.365,v.z),.031,STEEL)
  var pos=v+a.x*(s*1.583)
  var face=pos+a.z*.173
  var info=left if s<0. else right
  var lane=line_of(info)
  var en="Standby"
  var text0="暫停服務"
  var accent=BLADE
  if lane>=0:
   var route=SERVICES[lane]
   en=route[0]+"    "+route[2]
   text0=SERVICE_ZH[route[4]]
   accent=AMBER
  box(pos,Vector3(3.126,.937,.264),STATIONSIGN,BASIC,yaw,.541)
  var flag=face+a.x*s*.99
  box(flag,Vector3(.86,.866,.057),accent,BASIC,yaw,.86)
  text3("%02d"%info,flag+a.z*.042,.54,"101e27",yaw,.817)
  var to=face-a.x*.469*s
  text3(text0,to+Vector3.UP*.142,.322,PAPER,yaw,2.)
  text3(en,to-Vector3.UP*.232,.174,GLINT,yaw,1.994)
  strip(pos-a.y*.492,Vector3(3.121,.054,.311),PAPER,1.924,yaw)
func station_beam(at:Vector3,rail_id:int,ix:int):
 var w=.782
 var a=ENAMEL
 block(at+Vector3.UP*2.672,Vector3(w,5.437,w-.108),SILVER,METAL)
 for y in [.178,4.242]:
  box(at+Vector3.UP*y,Vector3(w+.049,.157,w-.063),CHARCOAL,METAL)
  strip(at+Vector3.UP*(y+.106),Vector3(w+.048,.039,w-.059),WARM,1.873)
 box(at+Vector3.UP*1.547,Vector3(w+.047,2.211,w-.063),a,BASIC,.0,.21)
 for s in [-1.,1.]:
  var yaw=PI if s<0. else .0
  var v=Basis(Vector3.UP,yaw)
  var face=at+v.z*.384
  text3("香港西九龍",face+Vector3.UP*2.293,.149,WHITE,yaw,.774)
  text3("West Kowloon",face+Vector3.UP*2.068,.083,BLADE,yaw,.755)
  text3("%02d"%ix,face+Vector3.UP*1.572,.462,AMBER,yaw,.721)
  text3("車廂   /   Car",face+Vector3.UP*1.165,.12,LIGHT,yaw,.731)
  strip(face+Vector3.UP*.852,Vector3(.641,.033,.023),AMBER,1.473)
 var p=at+Vector3(0.,2.973,.0)
 box(p,Vector3(5.886,.131,.086),STEEL,METAL)
func guide_lights(x:float,a:float,c:float):
 var z=(a+c)*.5
 var ln=absf(a-c)
 for s in [-1.,1.]:
  for k in 6:
   var offset=.43+k*.586
   box(Vector3(x+s*offset,5.128,z),Vector3(.189,.248,ln),ROOFWHITE if k%2 else GLINT,PANEL)
   if k%3==2:strip(Vector3(x+s*offset,4.973,z),Vector3(.086,.069,ln),LIGHT,1.667)
  box(Vector3(x+s*3.731,4.892,z),Vector3(.316,.293,ln),BLADE,METAL)
  strip(Vector3(x+s*3.731,4.701,z),Vector3(.116,.065,ln),WARM,2.213)
func platform_edge(x:float,side:float,platform:int):
 var service=line_of(platform)
 var rail_center=x+side*TRAIN_X
 var midway=(BORE+PLATFORM_START)*.5
 var length0=PLATFORM_START-BORE
 var y=PIT+.228
 box(Vector3(rail_center,PIT-.101,midway),Vector3(3.528,.412,length0),"3a4040",BRICK)
 for s in [-1.,1.]:
  var at=Vector3(rail_center+s*.721,y,midway)
  box(at,Vector3(.164,.16,length0),"57463d",METAL)
  strip(at+Vector3.UP*.093,Vector3(.091,.055,length0),"aaafad",.098)
 for k in 3:
  var y1=4.271+k*.266
  box(Vector3(rail_center+(k-1.)*.544,y1,midway),Vector3(.112,.087,length0),"3d4041",METAL)
 var cen=(DEEP+PLATFORM_START)*.5
 var ln=PLATFORM_START-DEEP
 box(Vector3(x+side*(EDGE-.123),-.868,cen),Vector3(.174,1.31,ln),"676662",BRICK)
 box(Vector3(x+side*(EDGE-.627),.011,cen),Vector3(.047,.017,ln),BLACK,METAL)
 box(Vector3(x+side*(EDGE-.924),.01,cen),Vector3(.041,.016,ln),"ae3630",PANEL)
 for i in 15:
  var z=-52.2-11.*i
  var at=Vector3(x+side*3.767,.021,z)
  box(at,Vector3(.131,.016,1.178),"b28b31",BASIC)
  for s in [-1.,1.]:
   var pos=Vector3(x+side*3.144,.021,z+s*.411)
   beam(pos,pos+Vector3(-side*.249,.0,s*.25),.081,.017,WHITE,BASIC,.232)
  if i%3==0:
   strip(at-Vector3(side*.167,.015,.0),Vector3(.081,.021,.617),JADE if service>=0 else WARM,1.474)
 if service>=0:
  var line=SERVICES[service]
  rail_fleet.append([rail_center,side,service,platform,x])
  for i in 7:
   var z= -84.912-20.676*i
   if z<DEEP+2.:continue
   boarding_spots.append([Vector3(x+side*3.259,.0,z),service,i+2,side,platform])
   for d in [-1.,1.]:
    var u=Vector3(x+side*2.72,.021,z+1.092*d)
    box(u,Vector3(1.996,.02,.084),AMBER,BASIC)
   box(Vector3(x+side*2.819,.019,z),Vector3(.589,.033,1.628),AREA_BLUE,PANEL)
   strip(Vector3(x+side*3.831,.019,z),Vector3(.098,.041,1.669),JADE,1.273)
   var mark=Vector3(x+side*3.678,3.665,z)
   var f=-side*PI*.5
   var a=Basis(Vector3.UP,f)
   rod(mark,mark+Vector3.UP*1.175,.026,SILVER)
   box(mark,Vector3(2.552,.596,.118),AREA_BLUE,BASIC,f,.561)
   text3(str(i+2)+"   車廂    /    CAR  "+str(i+2),mark+a.z*.075,.267,WHITE,f,2.182)
   strip(mark-Vector3.UP*.308,Vector3(2.551,.036,.119),WARM,1.421,f)

func depot():
 # The platform and tubes extend beyond the upper floor footprint. Seal
 # the soffit, wall and buffer ends without plugging any stair openings.
 var mid=(PLATFORM_START+BORE)*.5
 var ln=PLATFORM_START-BORE
 var shade="3d4549"
 box(Vector3(.0,1.938,PLATFORM_START+.127),Vector3(112.1,7.631,.259),shade,PANEL)
 box(Vector3(.0,1.984,BORE-.129),Vector3(111.5,7.67,.292),"171e23",BRICK)
 box(Vector3(.0,5.743,(END+BORE)*.5),Vector3(111.667,.625,END-BORE+.318),shade,PANEL)
 box(Vector3(.0,-1.487,mid),Vector3(113.42,.436,ln+.227),"1a2021",BRICK)
 for s in [-1.,1.]:
  box(Vector3(53.817*s,1.868,mid),Vector3(.321,7.536,ln+.312),shade,BRICK)
  for k in 5:
   box(Vector3(53.521*s,k*.527-.172,mid),Vector3(.282,.243,ln+.241),STEEL,METAL)
  for i in 14:
   var p=Vector3(s*53.322,1.643,-60.-12.138*i)
   if i%2==0:poster(p,-PI*.5*s,7.26,2.744,i%3,"香港西九龍站","Hong Kong West Kowloon Station")
   else:panel(p,7.517,"香 港 西 九 龍 站","Hong Kong West Kowloon Station",-PI*.5*s,AMBER,1.647,ENAMEL)
 for j in 22:
  var z=-84.61-9.664*j
  box(Vector3(.0,5.274,z),Vector3(107.,.251,.662),"788181",METAL)
  for k in range(-3,4):
   var at=Vector3(PITCH*k,4.892,z)
   for s in [-1.,1.]:
    var p=at+Vector3(s*5.811,.0,.0)
    rod(p,p-Vector3.UP*.961,.034,BLACK)
    rod(p-Vector3(.876,.941,.0),p+Vector3(.824,-.941,.0),.034,STEEL)
 for i in ISLANDS.size():
  var x=ISLANDS[i]
  var pair=PAIRS[i]
  guide_lights(x,-81.026,DEEP)
  guide_lights(x,-48.633,-66.886)
  for j in 12:
   var z=-87.992-10.294*j
   var p=Vector3(x,4.258,z)
   var shadow=j%5==1 and i==3
   var l=lamp(p,["ffeaca","d9eaff","ebf2ff"][j%3],3.491,11.07,shadow,.027)
   rail_glow.append(l)
   for sign0 in [-1.,1.]:
    var u=Vector3(x+sign0*2.376,4.876,z)
    strip(u,Vector3(.468,.095,2.273),LIGHT,2.189)
  for j in 4:
   var z=-95.3-31.221*j
   platform_number(Vector3(x,.0,z),.0,pair[0],pair[1])
   platform_number(Vector3(x,.0,z-.336),PI,pair[1],pair[0])
   if j%2==0:
    var p=Vector3(x+1.169,.0,z-5.241)
    seats(p,5,-PI*.5,ENAMEL)
    seats(p+Vector3(.961,.0,.0),5,PI*.5,ENAMEL)
  for j in 7:
   var z=-91.393-20.685*j
   if z<DEEP+2.:continue
   station_beam(Vector3(x-1.27,.0,z),i,j+2)
  var end=Vector3(x,.0,DEEP+.073)
  guardline(DEEP+.17,.0,x-EDGE,x+EDGE,[])
  var top=end+Vector3.UP*1.819
  panel(top,6.228,"本 地 段 終 點     /     請 勿 進 入","End of platform    •    No entry",.0,"da3927",1.098,STATIONSIGN)
  for s in [-1.,1.]:rod(top+Vector3(s*2.417,.531,.0),top+Vector3(s*2.417,3.381,.0),.017,SILVER)
  for side in [-1.,1.]:
   var num=pair[0] if side<0. else pair[1]
   platform_edge(x,side,num)
   var c=Vector3(x+side*TRAIN_X,.0,-50.872)
   box(c+Vector3.UP*1.892,Vector3(3.296,6.832,.721),"677071",PANEL)
   for s in [-1.,1.]:
    var point=c+Vector3(s*.747,.15,-.432)
    box(point,Vector3(.364,1.849,.637),BLACK,METAL)
    strip(point+Vector3(.0,.669,-.323),Vector3(.326,.278,.116),"ff321d",2.137)
  # Floor-level finish at the back of each ramp and the return route.
  box(Vector3(x,1.437,-72.287),Vector3(5.656,2.838,.187),CEILING,PANEL)
  panel(Vector3(x,1.471,-72.402),5.498,"香 港 西 九 龍 站","Hong Kong West Kowloon Station",PI,AMBER,1.372)
  hull(Vector3(x,1.117,-72.118),Vector3(5.658,2.347,.114))
  for z0 in [-78.,-70.]:
   for s in [-1.,1.]:
    box(Vector3(x+s*3.765,.011,z0),Vector3(.253,.021,7.791),"d5b05b",WARNING)
  # Under the escalator there is no passenger circulation.
  for sign0 in [-1.,1.]:
   hull(Vector3(x+sign0*2.799,1.096,-76.215),Vector3(.186,2.191,7.762))
  box(Vector3(x,2.774,-49.146),Vector3(8.264,5.483,.247),ROOFWHITE,PANEL)
  poster(Vector3(x,2.942,-49.376),PI,6.934,3.584,(i+1)%4,"香港西九龍站","Hong Kong West Kowloon Station")
  strip(Vector3(x,4.894,-49.408),Vector3(6.922,.071,.143),WARM,1.971)

func by_door(q:Vector3,reach=2.25):
 if q.y>1.117:return -1
 for i in boarding_spots.size():
  var row=boarding_spots[i]
  if absf(q.z-row[0].z)>reach:continue
  var delta=q-row[0]
  if absf(delta.x)<reach and absf(delta.z)<reach*.827:return i
 return -1

func choose_service(idx:int):
 if idx<0 or idx>=SERVICES.size():return
 var booked=SERVICES[idx]
 e.wek_route=idx
 e.wek_ticket+=1
 g.close_panel()
 g.sound.cue("ticket")
 g.notice(booked[0]+"   往 "+booked[1]+"   ·   请步行前往 B4  "+str(booked[3])+" 号站台",4.5)

func screen():
 g.open_panel("express")
 g.hud.choice=maxi(0,e.wek_route)
func platform_hint(q:Vector3):
 if e.wek_route<0:return ""
 var next=SERVICES[e.wek_route]
 var lane=platform_side(next[3])
 var x=lane[0]
 var dx=x-q.x
 var dest=next[1]+"   /   "+str(next[3])+" 号站台"
 if current_deck>=2:return dest+"  ·  前往 B3 检票闸口"
 if current_deck==1:
  if absf(dx)<2.:return dest+"  ·  沿扶梯下至 B4"
  var v0=Vector3(x,B3,-62.1)-q
  var v=Basis(Vector3.UP,-g.yaw)*v0
  var dir=("←" if v.x<.0 else "→") if absf(v.x)>absf(v.z)*.527 else ("↑" if v.z<.0 else "↓")
  return dest+"   "+dir+"    闸口 "+str(roundi(v0.length()))+" 米"
 if absf(dx)>5.436:return "请返回 B3 转到 "+str(next[3])+" 号站台"
 var near_id=by_door(q)
 if near_id>=0 and boarding_spots[near_id][1]==e.wek_route:return next[0]+"    ·    "+dest
 var point=Vector3.INF
 var dist=1.e7
 for row in boarding_spots:
  if row[1]!=e.wek_route:continue
  var d=q.distance_to(row[0])
  if d<dist:
   dist=d
   point=row[0]
 var step=Basis(Vector3.UP,-g.yaw)*(point-q)
 var arrow=("←" if step.x<.0 else "→") if absf(step.x)>absf(step.z)*.617 else ("↑" if step.z<.0 else "↓")
 return next[0]+"   "+dest+"    "+arrow+"    "+str(roundi(dist))+" 米"
func board_here(idx:int,force=false):
 if idx<0 or not e.wek_zone=="hall":return
 var gate=boarding_spots[idx]
 var id=gate[1]
 if e.wek_route>=0 and e.wek_route!=id and not force:
  var wrong=SERVICES[e.wek_route]
  g.notice("当前列车往 "+SERVICES[id][1]+"    ·    车票为 "+str(wrong[3])+" 号站台，按 F 改签",3.531)
  return
 e.wek_route=id
 e.wek_spot=gate[0]+Vector3(-gate[3]*.771,.033,.0)
 e.wek_yaw=gate[3]*PI*.5
 e.wek_index=idx
 e.wek_coach=gate[2]
 e.wek_side=-gate[3]
 e.wek_board=SERVICES[id].duplicate()
 e.wek_way_back=false
 e.wek_elapsed=.0
 e.move_west("cabin")

func guide_label():
 var p=local()
 var idx=by_door(p)
 if idx>=0:
  var row=boarding_spots[idx]
  return "登车   "+SERVICES[row[1]][1]+"   /   "+str(row[2])+" 车"
 var desk=customer_desk(p)
 if desk==2:return "行李服务"
 if desk==1:return "选择班次   /   取票"
 if desk==0:return "查询高铁车次"
 if p.z>PORT-2.76 and p.y>G-1.:return "返回街上"
 return "高铁班次   /   站台指引"
func guide_action():
 var p=local()
 var idx=by_door(p)
 if idx>=0:
  board_here(idx)
  return
 var desk=customer_desk(p)
 if desk==2:
  e.wek_bags=1-e.wek_bags
  g.sound.cue("ticket")
  g.notice("已寄存随身行李    ·    凭证 HK "+str(318+e.wek_gifts) if e.wek_bags else "已取回随身行李")
  return
 if p.z>PORT-2.76 and p.y>G-1.:e.leave()
 else:screen()
func check_boarding(dt:float):
 var p=local()
 if p.y>1.11:return
 var idx=by_door(p,.727)
 if idx<0:return
 var gate=boarding_spots[idx]
 if g.motion.x*gate[3]>.724 and (p.x-gate[0].x)*gate[3]>.315 and absf(p.z-gate[0].z)<.555:
  if e.wek_route<0 or e.wek_route==gate[1]:board_here(idx)

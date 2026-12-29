extends "res://scripts/hospitality.gd"

const MUSEA=1044263638
const STEP=5.7
const STAIR=10.35
const BASE_Z=5.65
const TOP_Z=-6.25
const UMBER="3b2923"
const COPPER="ba8252"
const LINEN="edd9b6"
const STORES=["ATELIER  08","L A G U N E","九 窯   /   KILN","A R C H I V E","C O L E U S","HARBOUR  TEA","海 岸 書 屋","O R B I T"]
const GOODS=["手縫提包","海鹽香氛","手拉陶器","旁軸相機","植物香水","烏龍茶禮","維港散步","唱片音響"]
const COMPUTE=["硬件專門店","H I - F I   香港","電競配件","數碼影像","影音世界","芯 片 行","PORT  852","記憶體專門店"]
var stalls=[]
var open_shop=-1
var album=false
var musea=false
var compact=false
var computers=false
var width=21.
var depth=26.
var ceiling=32.
var theme_metal=COPPER
var fascia="50322a"
var title=""
var skylight
var bays=5
var tiers=5

static func matches(building:Array)->bool:
 if building.size()<7:return false
 var tag=int(building[5])
 # A utility building can include its host mall in the address.
 var address=str(building[4]).strip_edges().to_lower()
 if "變電站" in address or "substation" in address or "電機房" in address or "泵房" in address:return false
 return tag in [MUSEA,1415166820,41498903,26469269,755914808,102411832,628515212,112453139] or "商場" in address or "購物中心" in address or " mall" in address or "shopping centre" in address or "形點" in address or "新城市廣場" in address

static func retail_block(row:Array)->bool:
 # Class 3 also covers a single tenancy. Measure the host polygon rather
 # than the width of its door. Don't convert small stand-alone shops.
 if row.size()<7 or int(row[3])!=3 or row[6].size()<6 or row[6].size()%2!=0:return false
 for word in ["戲院","酒家","食堂","餐廳","教會","油站","加油","物業"]:
  if word in str(row[4]):return false
 var outline=row[6]
 var origin=Vector2(row[0],row[1])
 var last=Vector2(outline[-2],outline[-1])-origin
 var bounds=Rect2(last,Vector2.ZERO)
 var area=.0
 for i in range(0,outline.size(),2):
  var corner=Vector2(outline[i],outline[i+1])-origin
  bounds=bounds.expand(corner)
  area+=last.cross(corner)
  last=corner
 return absf(area)>=2400. and bounds.size.length()>=55. and minf(bounds.size.x,bounds.size.y)>=18.

static func retail_name(row:Array)->String:
 match int(row[5]):
  1467369753:return "新城市廣場一期"
  157655572:return "新城市廣場三期"
 var address=str(row[4]).strip_edges()
 return address if not address.is_empty() else "社區商場"

func build():
 var tag=e.suites.tag
 var row=e.city.fronts[tag]
 musea=tag==MUSEA
 var height=e.building_data[2]-e.city.ground(row[1],row[2])
 var profile=posmod(tag,3)
 title="K11 MUSEA" if musea else str(e.building_data[4])
 if not musea:
  width=clampf(row[8]*.32,19.8,23.7)
  depth=clampf(sqrt(row[9])*.273,23.4,33.5)
  theme_metal=["ab9478","bb9362","95a69e"][profile]
  fascia=["373f44","4d3428","2c4641"][profile]
  # A neighbourhood arcade may occupy just the podium of a taller block.
  computers="電腦" in title
  compact=height<STEP*2.+.3 or row[8]<42. or row[9]<2350.
  if compact:
   arcade(row,height)
   return
  tiers=clampi(floori((height-.6)/STEP)-1,1,4)
  ceiling=STEP*(tiers+1)+.3
  bays=4 if depth<26. else 6
 else:
  trace_layout="musea"
  ceiling=34.2
 detail=title+"   /   "+("Opera Theatre" if musea else "G   中庭")
 radius=105.
 deck(0.,Vector4(6.,6.4,5.94,.93),LINEN)
 surface.set_shader_parameter("hall",b.tex("museashop_r.png"))
 polished_storeys=[0.,STEP]
 polish(.0,.38)
 box(Vector3(0,-.17,0),Vector3(width*2.,.34,depth*2.),"b4a18c",FLOOR)
 for j in range(-bays,bays+1):
  box(Vector3(0,.003,j*(depth-2.)/bays),Vector3(width*2.,.008,.032),theme_metal,METAL)
 for s in [-1.,1.]:
  block(Vector3(s*(width+.12),ceiling*.5,.0),Vector3(.24,ceiling,depth*2.),fascia,MARBLE)
  block(Vector3(.0,ceiling*.5,s*(depth+.1)),Vector3(width*2.,ceiling,.2),UMBER,WOOD)
  for j in [3.18,3.32,7.71,12.83,15.68]:
   box(Vector3(s*j,.006,.0),Vector3(.037,.009,depth*2.),theme_metal,METAL)
  storefronts(s)
  balcony(s)
  stairs(STAIR*s,BASE_Z,TOP_Z,0.,STEP,2.64,true,"c0aa8a")
  block(Vector3(STAIR*s,1.16,.04),Vector3(2.54,2.32,.09),fascia,WOOD)
  grove(Vector3(s*7.55,.0,9.18),4.86,"6c4b36",1,true)
  plant(Vector3(s*14.,STEP,10.36),1.82,UMBER)
  salon(Vector3(s*8.66,.0,-13.38),-s*.32,2,"87604d",theme_metal,"lin" if s<0 else "ho")
  table_low(Vector3(s*8.39,.0,-12.21),.82,UMBER)
  lamp(Vector3(s*7.,4.27,11.),"ffdeac",2.8,12.,false,.19)
  lamp(Vector3(s*7.,4.52,-10.),"ffdebd",2.23,12.,false,.135)
  lamp(Vector3(s*14.,9.,-3.),"ffdea8",2.45,14.)
 for s in [-1.,1.]:
  var z=s*(depth-.36)
  for j in range(-7,8):
   var x=j*2.2
   box(Vector3(x,2.31,z),Vector3(2.172,4.62,.18),"20323a" if abs(j)<2 else "875337",METAL if abs(j)<2 else WOOD)
   if abs(j)<2:
    box(Vector3(x,2.02,z-s*.12),Vector3(2.14,4.,.036),"cddddd",GLASS)
    for side in [-1.,1.]:
     rod(Vector3(x+side*.134,.8,z-s*.23),Vector3(x+side*.134,1.64,z-s*.23),.026,theme_metal)
   else:
    for n in 6:box(Vector3(x+(n-2.5)*.332,2.26,z-s*.154),Vector3(.12,4.5,.16),theme_metal,METAL)
  for hand in [-1.,1.]:
   var origin=Vector3(hand*8.91,STEP,z-2.29*s)
   salon(origin,PI if s>0 else .0,2,"366054",theme_metal)
   table_low(origin-Vector3.BACK*1.21*s,.81,UMBER,false)
   plant(origin+Vector3.RIGHT*2.03*hand,1.667,UMBER)
   lamp(origin+Vector3.UP*2.8,"ffdda8",2.13,8.)
  var yaw=PI if s>0 else .0
  var label0="梳士巴利道   /   EXIT" if s>0 and musea else "出口   /   EXIT" if s>0 else "工藝展廳   /   GALLERY" if musea else "禮賓處   /   CONCIERGE"
  text3(label0,Vector3(0,3.624,z-s*.232),.36,PAPER,yaw,6.33)
  text3(title,Vector3(0,7.74,z-s*.267),1.32,LINEN,yaw,15.)
  strip(Vector3(0,4.555,z-s*.231),Vector3(31.,.052,.148),LINEN,2.36)
  for j in [-12,-5,5,12]:
   plant(Vector3(j,.0,z-1.05*s),1.9,UMBER)
   lamp(Vector3(j,3.57,z-s*2.26),LINEN,1.71,7.51)
 if musea:
  for side in [-1.,1.]:
   var at=Vector3(6.94*side,.0,15.91)
   var rot=-side*.329
   var pose=Transform3D(Basis(Vector3.UP,rot),at)
   block(pose*Vector3(0,1.237,.0),Vector3(1.25,2.474,.36),UMBER,METAL,rot)
   box(pose*Vector3(.0,1.388,.197),Vector3(1.142,2.034,.042),"274345",PANEL,rot)
   for i in 5:
    var entry=["K11 MUSEA","1F    Gallery   ↑","G    Opera Theatre","G    Atelier   ↑","出口    Exit   ↓"][i]
    text3(entry,pose*Vector3(0.,2.118-i*.351,.23),.147 if i==0 else .089,PAPER,rot,1.023)
    strip(pose*Vector3(.0,1.958-i*.351,.228),Vector3(.96,.009,.01),COPPER,1.33,rot)
   lamp(pose*Vector3(.0,2.36,.926),LINEN,.814,3.86)
  visitor("cho",Vector3(-6.22,.0,15.04),.76,"news")
  visitor("wai",Vector3(5.34,.0,-7.87),-1.04,"chat")
  visitor("ming",Vector3(6.132,.0,-8.32),1.97,"discuss",2)
  visitor("lin",Vector3(-7.22,.0,-4.13),1.64,"news")
 vault()
 if musea:gold_ball()
 else:pendants()
 for j in 3:
  var lane=3.7+j*.832
  circulate(["wan","ming","wai"][j],[Vector3(-lane,.028,16.),Vector3(-lane,.028,-16.),Vector3(lane,.028,-16.),Vector3(lane,.028,16.)],.152+j*.31,1.14,j+1)
 visitor("yan",Vector3(-2.89,STEP,-17.1),.47,"chat")
 visitor("chi",Vector3(13.52,STEP,-3.),-1.27,"news")
 visitor("lin",Vector3(7.43,.0,7.08),1.792,"chat")
 skylight=daylight(true)
 skylight.rotation_degrees=Vector3(-73.,-27.,.0)
 adapt()
 start=Vector3(.0,.04,depth-4.52)
 tilt=.131 if musea else .035

func arcade(row:Array,height:float):
 width=clampf(row[8]*.397,7.25,11.8)
 depth=clampf(row[7]*.367,8.12,26.8)
 ceiling=clampf(height*.75,5.07,6.44)
 bays=clampi(floori((depth-3.4)*2./7.9),1,5)
 detail=title+"   /   G  商店街"
 radius=76.
 deck(.0,Vector4(4.,5.,4.,.9),LINEN)
 surface.set_shader_parameter("hall",b.tex("museashop_r.png"))
 polish(.0,.285)
 box(Vector3(0.,-.172,0.),Vector3(width*2.,.344,depth*2.),"c1b6a1",FLOOR)
 box(Vector3(0.,ceiling+.15,0.),Vector3(width*2.,.3,depth*2.),fascia,WOOD)
 var half=width-4.28
 for s in [-1.,1.]:
  block(Vector3((width+.118)*s,ceiling*.5,.0),Vector3(.236,ceiling,depth*2.),fascia,PANEL)
  block(Vector3(0.,ceiling*.5,(depth+.124)*s),Vector3(2.*width,ceiling,.248),fascia,WOOD)
  storefronts(s)
  for j in 8:
   var x=(j+.5)*half*.125*s
   box(Vector3(x,ceiling-.081,.0),Vector3(.108,.166,depth*1.986),theme_metal,METAL)
   if j%4==2:strip(Vector3(x,ceiling-.172,.0),Vector3(.082,.024,depth*1.978),LINEN,1.957)
  box(Vector3((half-1.36)*s,.003,.0),Vector3(.084,.01,depth*1.97),theme_metal,METAL)
  var z=s*(depth-.11)
  var yaw=PI if s>0. else .0
  box(Vector3(.0,1.71,z),Vector3(4.67,3.42,.204),"1e323b",METAL)
  for hand in [-1.,1.]:
   box(Vector3(hand*1.126,1.69,z-s*.118),Vector3(2.204,3.32,.022),"b8ccc5",GLASS)
   rod(Vector3(hand*.147,.8,z-s*.214),Vector3(hand*.147,1.656,z-s*.214),.024,theme_metal)
   plant(Vector3(hand*(half+.32),.0,z-s*.734),1.85,UMBER)
  text3("出口   /   EXIT" if s>0. else title,Vector3(.0,3.986,z-s*.162),.523,LINEN,yaw,half*1.82)
  strip(Vector3(.0,3.467,z-s*.146),Vector3(2.*half,.046,.069),LINEN,1.731)
  lamp(Vector3(0.,3.677,z-s*1.391),LINEN,1.89,8.12)
 var n=ceili(depth*.281)
 for j in n:
  var z=(2.*(j+.5)/n-1.)*depth
  lamp(Vector3(.0,ceiling-.481,z),"ffe7c3",2.241,10.62)
  box(Vector3(.0,ceiling-.115,z),Vector3(2.*width,.214,.084),theme_metal,METAL)
 var lane=minf(2.07,half*.51)
 circulate("wan",[Vector3(lane,.025,depth-3.),Vector3(lane,.025,3.-depth),Vector3(-lane,.025,3.-depth),Vector3(-lane,.025,depth-3.)],.317,1.12,1)
 start=Vector3(.0,.04,depth-2.6)
 tilt=.015
 adapt()

func shop_index(k:int,s:float)->int:
 return posmod(k+int(s>0)*bays+e.suites.tag,STORES.size())

func brand(idx:int,_s:float)->String:
 return COMPUTE[idx] if computers else STORES[idx]

func open_bay(_k:int,_s:float,_v:Transform3D,_w:float,_yaw:float,_idx:int,_name:String)->bool:
 return false

func storefronts(s:float):
 var span=(depth-3.4)*2./bays
 var yaw=-s*PI*.5
 var face=Basis(Vector3.UP,yaw)
 for k in bays:
  var idx=shop_index(k,s)
  var name0=brand(idx,s)
  var col=["334345","2c5357","82422d","584138","652638","334736","583627","283644"][idx]
  var base=Vector3((width-4.28)*s,0.,(k-(bays-1.)*.5)*span)
  var v=Transform3D(face,base)
  var w=span*.5
  stalls.append({"label":name0,"item":GOODS[idx] if not computers else "電腦與影音設備","centre":base,"half":w,"sku":idx})
  if open_bay(k,s,v,w,yaw,idx,name0):continue
  var finish="d2bda5" if idx%3==0 else ("435757" if idx%3==1 else "896346")
  var till=v*Vector3(.0,.0,-3.061)
  block(till+Vector3.UP*.503,Vector3(1.803,1.006,.618),finish,WOOD,yaw)
  box(till+Vector3.UP*1.021,Vector3(1.912,.074,.732),"cebda6",MARBLE,yaw)
  strip(till+face*Vector3(.0,.942,.337),Vector3(1.828,.023,.037),PAPER,1.78,yaw)
  box(till+face*Vector3(.0,.541,.323),Vector3(1.576,.323,.021),col,PANEL,yaw)
  text3("收 銀   /   CASHIER",till+face*Vector3(.0,.534,.345),.121,PAPER,yaw,1.374)
  monitor(till+face*Vector3(-.417,1.066,-.081),yaw+PI,.418)
  magazines(till+face*Vector3(.416,1.066,.0),yaw,2)
  text3(name0,v*Vector3(.0,2.88,-4.088),.332,PAPER,yaw,span*.78)
  text3(GOODS[idx] if not computers else "硬件及影音",v*Vector3(.0,2.336,-4.082),.128,"efd1ae",yaw,1.867)
  for hand in [-1.,1.]:
   var fix=v*Vector3(hand*minf(w*.563,2.279),3.174,-1.882)
   rod(fix,fix+Vector3.UP*.72,.013,CHARCOAL)
   post(fix,.18,.194,theme_metal,METAL)
   post(fix-Vector3.UP*.106,.157,.023,PAPER,PANEL,2.19)
   for bar in 6:
    box(v*Vector3(hand*(w-.182-bar*.093),1.89,-4.038),Vector3(.039,3.747,.174),theme_metal,METAL,yaw)
  box(v*Vector3(.0,.015,-1.467),Vector3(1.893,.028,2.26),col,FABRIC,yaw)
  block(v*Vector3(w,2.31,-2.1),Vector3(.17,4.62,4.31),UMBER,WOOD,yaw)
  box(v*Vector3(.0,2.369,-4.184),Vector3(span-.13,4.72,.127),col,WOOD,yaw)
  box(v*Vector3(.0,4.422,-1.92),Vector3(span-.02,1.184,4.72),col,MARBLE,yaw)
  text3(name0,v*Vector3(.0,4.373,.461),.429,LINEN,yaw,span*.78)
  strip(v*Vector3(.0,3.84,.393),Vector3(span-.04,.056,.074),LINEN,2.51,yaw)
  for side in [-1.,1.]:
   var dx=(w+1.08)*.5*side
   block(v*Vector3(dx,1.902,.081),Vector3(w-1.08,3.8,.035),"ebf2f2",GLASS,yaw)
   for x in [side*1.092,side*(w-.12)]:
    box(v*Vector3(x,1.927,.14),Vector3(.112,3.854,.112),theme_metal,METAL,yaw)
   block(v*Vector3(dx,.45,-.796),Vector3(w-1.55,.9,1.061),"d8c8ac",MARBLE,yaw)
   strip(v*Vector3(dx,.102,-.25),Vector3(w-1.611,.035,.032),LINEN,1.36,yaw)
   if computers:
    monitor(v*Vector3(dx-.311,.904,-.863),yaw,.652)
    var pc=v*Vector3(dx+.38,1.129,-.78)
    box(pc,Vector3(.249,.456,.41),"20272c",METAL,yaw)
    for n in range(-1,2):
     var centre=pc+face*Vector3(0,n*.139,.215)
     var light=["7eeadd","b5c4fe","f6a8a8"][posmod(idx+n,3)]
     for j in 12:
      var theta=j*TAU/12.
      strip(centre+face*Vector3(.056*cos(theta),.056*sin(theta),.0),Vector3(.029,.029,.009),light,1.28,yaw)
   if not computers:
    var count0=3 if w>3.06 else 2
    for i in count0:
     var px=dx+(i-(count0-1)*.5)*minf(.582,(w-1.763)/count0)
     var h=.07 if i!=1 else .191
     box(v*Vector3(px,.9+h*.5,-.706),Vector3(.456,h,.436),finish,MARBLE,yaw)
     product(v*Vector3(px,.901+h,-.706),yaw,idx,i+int(side>0.),true)
    text3(GOODS[idx],v*Vector3(dx,.539,-.244),.136,"3d3026",yaw,w-1.684,false)
   for row in 3:
    var y=.79+row*.649
    box(v*Vector3(dx,y,-3.76),Vector3(w-1.146,.058,.64),theme_metal,METAL,yaw)
    strip(v*Vector3(dx,y-.033,-3.501),Vector3(w-1.314,.021,.043),LINEN,2.146,yaw)
    var copies=clampi(floori((w-1.37)/.483),2,6)
    for i in copies:
     var px=dx+(i-(copies-1)*.5)*(w-1.464)/copies
     product(v*Vector3(px,y+.03,-3.699),yaw,idx,i+row*3,false)
  lamp(v*Vector3(.0,3.12,-1.563),"ffddb9",2.357,6.12)
  lamp(v*Vector3(.0,3.51,-3.268),"ffebce",1.037,4.41)
  if k%2==0:visitor("ho" if s>0 else "chi",v*Vector3(.116,.0,-3.72),yaw,"host")
  if compact:continue
  # Second-level windows and fluted bronze framing.
  for j in [-1,0,1]:
   var p=v*Vector3(j*span*.328,STEP+2.5,-.816)
   box(p,Vector3(span*.322,4.96,.185),col,PANEL,yaw)
   for i in range(-3,4):
    box(p+face*Vector3(i*.281,.26,.127),Vector3(.063,4.232,.192),theme_metal,METAL,yaw)
  var print0=["P H O T O","潮   /   TIDE","港 風","造 物","LIGHT","森  /  WOODS"][k]
  box(v*Vector3(0.,STEP+2.1,-.496),Vector3(span*.61,2.4,.208),col,MARBLE,yaw)
  text3(print0,v*Vector3(.0,STEP+2.32,-.345),.425,LINEN,yaw,span*.56)
  text3("G A L L E R Y     /     0"+str(k+1),v*Vector3(.0,STEP+1.774,-.34),.146,LINEN,yaw,span*.56)
  strip(v*Vector3(.0,STEP+3.31,-.345),Vector3(span*.61,.041,.117),LINEN,1.921,yaw)
  lamp(v*Vector3(.0,STEP+3.6,.614),"ffdaac",1.02,5.27)
  hull(v*Vector3(.0,STEP+2.,-.716),Vector3(span,4.,.192),yaw)

func guard(a:Vector3,c:Vector3):
 if a.distance_to(c)<.12:return
 railing(a,c,.118)
 beam(a+Vector3.UP*.55,c+Vector3.UP*.55,.052,1.09,"ccdddd",GLASS)
 beam(a+Vector3.UP*1.124,c+Vector3.UP*1.124,.106,.074,theme_metal)
 beam(a-Vector3.UP*.362,c-Vector3.UP*.362,.23,.732,fascia,WOOD)
 beam(a-Vector3.UP*.094,c-Vector3.UP*.094,.28,.043,LINEN,BASIC,1.56)
 var n=ceili(a.distance_to(c)/1.662)
 for i in n+1:
  var p=a.lerp(c,float(i)/n)
  post(p+Vector3.UP*.543,.032,1.146,theme_metal)

func balcony(s:float):
 var x=s*12.
 box(Vector3((width+12.)*.5*s,STEP-.297,0),Vector3(width-12.,.594,depth*2.),"b59c7e",MARBLE)
 box(Vector3(0.,STEP-.297,(depth+16.)*.5*s),Vector3(24.,.594,depth-16.),"c7ac8f",MARBLE)
 guard(Vector3(-12.,STEP,16.*s),Vector3(12.,STEP,16.*s))
 guard(Vector3(x,STEP,16.),Vector3(x,STEP,TOP_Z))
 guard(Vector3(x,STEP,-16.),Vector3(x,STEP,-9.64))
 var inner=STAIR-1.32
 box(Vector3((inner+12.)*.5*s,STEP-.236,(TOP_Z-9.64)*.5),Vector3(12.-inner,.472,9.64+TOP_Z),"cbb59a",MARBLE)
 guard(Vector3(x,STEP,-9.64),Vector3(inner*s,STEP,-9.64))
 guard(Vector3(inner*s,STEP,-9.64),Vector3(inner*s,STEP,TOP_Z))
 # The support grid follows the party walls, never the centre of a shop door.
 var piers=[-15.,-5.,5.,15.]
 var pier_x=15.74
 if not musea:
  piers.clear()
  pier_x=width-4.82
  for i in range(1,bays):piers.append((depth-3.4)*(2.*i/bays-1.))
 for j in piers:
  upright(Vector3(pier_x*s,0,j),STEP,.66,"957555",METAL)
  post(Vector3(pier_x*s,STEP-.86,j),.394,.06,LINEN,BASIC,2.2)
 for i in 3:
  strip(Vector3((12.6+.77*i)*s,STEP-.616,.0),Vector3(.044,.035,depth*1.96),LINEN,1.382)

func curve(u:float,k:int)->Vector3:
 var r=11.04+.55*sin(3.*u+k*.71)+.731*cos(2.*u-.65*k)+.38*k
 return Vector3(r*sin(u),k*STEP,1.29*r*cos(u))

func vault():
 var n=56
 for k in range(2,tiers+1):
  for i in n:
   var a=curve(TAU*i/n,k)
   var z=curve(TAU*(i+1)/n,k)
   var up=Vector3.UP
   beam(a-up*.47,z-up*.47,.48,.96,theme_metal,METAL)
   beam(a-up*.311,z-up*.311,.502,.248,fascia,WOOD)
   beam(a-up*.747,z-up*.747,.504,.08,"ffcb8a",BASIC,1.82)
   beam(a+up*.56,z+up*.56,.087,1.12,LINEN,GLASS)
   beam(a+up*1.163,z+up*1.163,.086,.087,theme_metal)
   post(a+up*.56,.035,1.214,theme_metal)
   var core=(a+z)*.5
   var out0=Vector3(core.x,.0,core.z).normalized()
   beam(core+out0*.14-up*.375,core+out0*16.-up*.375,4.,.73,fascia,WOOD)
   if i%2==0:
    strip(core+out0*1.34-up*.781,Vector3(.22,.06,.22),"ffdaa1",2.606)
    post(core+out0*5.+up*2.22,.138,4.972,theme_metal)
    beam(a+out0*4.88+up*3.28,z+out0*4.88+up*3.28,.16,.254,"ffe5ad",BASIC,1.37)
 box(Vector3(0,ceiling+.11,0),Vector3(width*2.,.21,depth*2.),"251e1c",WOOD)
 var r=7.41 if musea else 5.77
 var apex=Vector3(0,ceiling-.83,0)
 post(apex,r,.226,"f9e5cd",BASIC,1.97)
 for i in n:
  var angle=TAU*i/n
  var d=Vector3(sin(angle),0.,cos(angle))
  var c=apex-Vector3.UP*.16
  beam(c,c+d*r,.068,.122,UMBER)
  beam(c+d*r,c+d*(r+4.6)+Vector3.DOWN*2.16,.17,.26,theme_metal)
  for rad in [2.45,5.14,r,r+.27]:
   var q=Vector3(sin(angle+TAU/n),0.,cos(angle+TAU/n))
   beam(c+d*rad,c+q*rad,.135,.18,theme_metal)
 for j in (683 if musea else 172):
  var a=2.39996*j
  var p=Vector3(sin(a),0.,cos(a))*(2.413+8.21*absf(sin(j*2.761)))
  p.y=ceiling-1.743-(ceiling-11.)*(.5+.5*sin(a*.073+j*.023))
  if p.distance_to(Vector3(-3.65,11.38,-6.88))<5.3:continue
  part(2,p,Vector3.ONE*(.059+.056*absf(cos(a))),Basis.IDENTITY,"ffebc2",BASIC,3.93)

func pendants():
 for j in 7:
  var p=Vector3(3.61*sin(j*2.4),6.417+.52*j,4.153*cos(j*2.4))
  rod(p,Vector3(p.x,ceiling,p.z),.018,UMBER)
  post(p,.843,.09,theme_metal)
  post(p-Vector3.UP*.06,.79,.041,LINEN,BASIC,1.836)

func gold_ball():
 var centre=Vector3(-3.65,11.38,-6.88)
 var orb=MeshInstance3D.new()
 var sphere=SphereMesh.new()
 sphere.radial_segments=152
 sphere.rings=89
 sphere.height=10.
 sphere.radius=5.
 var gold=ShaderMaterial.new()
 gold.shader=preload("res://shaders/gold_pavilion.gdshader")
 gold.set_shader_parameter("arcade",b.tex("museashop_r.png"))
 sphere.material=gold
 orb.mesh=sphere
 orb.layers=2
 orb.position=centre
 add_child(orb)
 # A glazed link connects the elevated pavilion to the upper gallery.
 var approach=Vector3(-5.66,11.4,-18.)
 var toward=Vector3(-4.21,11.4,-9.3)
 beam(approach,toward,3.28,.56,UMBER,WOOD)
 for s in [-1.,1.]:
  var t=Vector3(s*1.629,.0,-.28*s)
  beam(approach+t,toward+t,.157,.67,COPPER)
  beam(approach+t+Vector3.UP*.813,toward+t+Vector3.UP*.813,.06,1.,LINEN,GLASS)
  beam(approach+t+Vector3.UP*1.331,toward+t+Vector3.UP*1.331,.119,.084,LINEN,BASIC,1.63)
 for i in 5:
  var p=centre+Vector3(cos(i*TAU/5.)*2.8,4.114,sin(i*TAU/5.)*2.8)
  rod(p,Vector3(p.x,ceiling,p.z),.026,"544331")
 # Braided bronze ribs rise out of the plinth before splitting into the galleries.
 var foot=Vector3(1.28,0.,-4.71)
 post(foot+Vector3.UP*.235,2.094,.47,"4a3a34",MARBLE)
 post(foot+Vector3.UP*.48,1.995,.033,LINEN,BASIC,1.98)
 hull(foot+Vector3.UP*1.21,Vector3(3.16,2.42,3.16))
 for j in 21:
  var p=foot+Vector3(sin(j*2.4),.472,cos(j*2.4))*1.34
  for i in range(1,25):
   var t=float(i)/24.
   var a=t*5.3+j*.299
   var spread=.78+2.745*t
   var to=foot+Vector3(4.4*sin(t*2.)+spread*sin(a),.48+t*(14.5+j%4*2.246),3.*sin(t*5.)+spread*cos(a))
   var ledge=curve(1.429+j*.029,3+j%2)
   to=to.lerp(ledge,smoothstep(.535,1.,t))
   rod(p,to,.055+.19*(1.-t),["c69256","915930","b57847"][j%3])
   if j%4==0:beam(p+Vector3(.0,.0,.16),to+Vector3(.0,.0,.16),.048,.04,"ffd395",BASIC,1.59)
   p=to
 lamp(centre+Vector3(.0,-5.74,3.93),"ffcf86",3.,14.4,false,.25)

func adapt():
 g.cam.far=radius
 if is_instance_valid(skylight):
  skylight.light_energy=1.57
  skylight.light_color=Color("ffe3b9")
 mood(.911,true,.0016)

func height_at(p:Vector3)->float:
 if compact:return .0
 var x=absf(p.x)
 if absf(x-STAIR)<1.32 and p.z>=TOP_Z and p.z<=BASE_Z:
  return STEP*(BASE_Z-p.z)/(BASE_Z-TOP_Z)
 if p.y>STEP-1. and (x>=11.96 or absf(p.z)>15.96 or (x>STAIR-1.36 and p.z<=TOP_Z+.05 and p.z> -9.69)):return STEP
 return .0

func fit(p:Vector3):
 p.x=clampf(p.x,.34-width,width-.34)
 p.y=clampf(p.y,.28,ceiling-.4)
 p.z=clampf(p.z,.34-depth,depth-.34)
 return p

func tick(dt:float):
 total+=dt
 traffic(dt)
 if open_shop>=0 and shop_at()!=open_shop:open_shop=-1
 if compact:return
 detail=title+("   /   1F  回廊" if local().y>STEP-.4 else "   /   G  中庭")
func label()->String:
 if open_shop>=0:return "收起店卡" if e.souvenirs.has(stamp_key(open_shop)) else "盖纪念章"
 if musea and local().z< -depth+5. and local().y<1.:return "进入工艺展厅"
 return "返回街面"
func hints()->String:
 if open_shop>=0:return "F  关闭店卡    ·    Q  纪念册"
 var stall=shop_at()
 if stall>=0:return "F  "+stalls[stall].label+"    ·    Q  纪念册"
 if compact:return "两侧可进店    ·    E  返回街面"
 return "F  精品店与流光之柱    ·    两侧楼梯通往 1F" if musea else "两侧楼梯通往 1F    ·    E  离开商场"
func interact():
 if open_shop>=0:
  var n=open_shop
  open_shop=-1
  if n==shop_at() and not e.souvenirs.has(stamp_key(n)):
   e.souvenirs[stamp_key(n)]=title+"   /   "+stalls[n].label
   g.notice("已收录   "+stalls[n].label+"   ·   纪念章 "+str(e.souvenirs.size()))
   g.sound.cue("chime",-4.)
  return
 if musea and local().z< -depth+5. and local().y<1.:use()
 else:e.leave()
func use():
 album=false
 if open_shop>=0:
  open_shop=-1
  return
 var n=shop_at()
 if n>=0:
  open_shop=n
  g.sound.cue("click",-7.)
  return
 if compact:g.notice("各店入口在橱窗之间，按 E 返回街面")
 elif musea:e.switch_musea(true)
 else:g.notice("从中庭两侧楼梯前往一楼回廊")
func action():
 open_shop=-1
 album=not album
func shop_at():
 var p=local()
 if p.y>1.38 or absf(p.x)<width-5.761:return -1
 for i in stalls.size():
  var st=stalls[i]
  if p.x*st.centre.x>0 and absf(p.z-st.centre.z)<st.half-.057:return i
 return -1
func stamp_key(n):return str(e.suites.tag)+"-"+str(n)
func draw_card(u):
 if open_shop<0 and not album:return
 var x=u.w-447.
 var y=124.
 u.fill(x,y,393.,308.,Color("071a21f5"))
 u.fill(x,y,393.,4.,u.GOLD)
 if album:
  u.txt("到访纪念册   /   "+str(e.souvenirs.size()),x+26.,y+39.,25,u.PAPER,u.BOLD)
  var stamps=e.souvenirs.values()
  if stamps.is_empty():u.txt("进店按 F 查看店卡，再按 E 盖章",x+26.,y+108.,19,u.ICE,u.REG)
  for j in mini(5,stamps.size()):u.txt(str(stamps[-1-j]),x+26.,y+86.+34.*j,17,u.ICE,u.REG,0,347.)
  u.txt("最近五站     ·     Q  收起",x+26.,y+272.,18,u.GOLD,u.BOLD)
 else:
  var stall=stalls[open_shop]
  u.txt(title,x+26.,y+42.,18,u.ICE,u.REG,0,342.)
  u.txt(stall.label,x+26.,y+97.,29,u.PAPER,u.BOLD,0,344.)
  u.txt(stall.item,x+26.,y+152.,21,u.GOLD,u.BOLD)
  u.txt(("G" if e.market_level==0 else str(e.market_level)+"F")+"   /   "+str(101+e.market_level*100+open_shop)+"     ·     商场纪念卡",x+26.,y+196.,18,u.ICE,u.REG)
  u.txt("已盖章" if e.souvenirs.has(stamp_key(open_shop)) else "E   盖章并收入纪念册",x+26.,y+267.,19,u.PAPER,u.BOLD)

func product(p:Vector3,yaw:float,idx:int,number:int,front:bool):
 var angle=yaw+.072*sin(number*4.39)
 var f=Basis(Vector3.UP,angle)
 var fabric=["844431","2d4443","cc9e6f","2a2830","715d45"][number%5]
 var ivory="ecdabe"
 if computers or idx==3:
  if computers and not front and number%2==0:
   box(p+Vector3.UP*.159,Vector3(.331,.312,.168),BLACK,PANEL,angle)
   for i in 3:box(p+f*Vector3(.0,.074+i*.038,.087),Vector3(.272-i*.056,.016,.006),["42add6","bf965c","e3e0d7"][i],METAL,angle,.172)
   return
  var center=p+Vector3.UP*.126
  box(center,Vector3(.331,.223,.158),CHARCOAL,FABRIC,angle)
  box(center+Vector3.UP*.104,Vector3(.343,.043,.166),SILVER if number%2 else BLACK,METAL,angle)
  box(center+f*Vector3(.118,.0,.063),Vector3(.076,.197,.123),fabric,FABRIC,angle)
  post(center+f*Vector3(.116,.144,.0),.041,.039,SILVER,METAL)
  for j in 3:
   var r=[.176,.145,.11][j]
   part(1,center+f*Vector3(-.026,.0,.111+j*.038),Vector3(r,.061,r),f*Basis(Vector3.RIGHT,PI*.5),[SILVER,BLACK,"13293c"][j],METAL,.0)
 elif idx==0:
  box(p+Vector3.UP*.136,Vector3(.318,.262,.146),fabric,FABRIC,angle)
  box(p+f*Vector3(.0,.191,.074),Vector3(.306,.117,.034),fabric,FABRIC,angle)
  box(p+f*Vector3(.0,.139,.102),Vector3(.067,.046,.014),BRASS,METAL,angle)
  var last=p+f*Vector3(.111,.243,.0)
  for j in range(1,9):
   var at=p+f*Vector3(.111*cos(j*PI/8.),.243+.134*sin(j*PI/8.),.0)
   rod(last,at,.011,BRASS if number%2 else fabric,WOOD)
   last=at
 elif idx==6:
  for j in 5:
   var h=.249+.108*absf(sin(j*1.352+number))
   var spine=p+f*Vector3((j-2)*.071,.0,.0)
   box(spine+Vector3.UP*h*.5,Vector3(.068,h,.206),[ivory,fabric,"375063","ba7f3e"][posmod(j+number,4)],PANEL,angle)
   for y0 in [.061,h-.046]:box(spine+f*Vector3(.0,y0,.105),Vector3(.058,.016,.011),BRASS,METAL,angle)
 elif idx==2:
  part(2,p+Vector3.UP*.171,Vector3(.291,.319,.291),Basis.IDENTITY,ivory if number%2 else fabric,MARBLE,.0)
  post(p+Vector3.UP*.328,.078,.138,ivory,MARBLE)
  post(p+Vector3.UP*.403,.094,.027,BRASS,METAL)
  post(p+Vector3.UP*.036,.103,.071,fabric,MARBLE)
 elif idx==7:
  box(p+Vector3.UP*.187,Vector3(.267,.374,.208),fabric,WOOD,angle)
  for j in 2:
   var r=.202-.097*j
   var q=p+f*Vector3(.0,.122+.165*j,.114)
   part(1,q,Vector3(r,.038,r),f*Basis(Vector3.RIGHT,PI*.5),BLACK,METAL,.0)
   part(1,q+f.z*.024,Vector3(.42*r,.032,.42*r),f*Basis(Vector3.RIGHT,PI*.5),BRASS,METAL,.0)
 else:
  var r=.106 if idx==5 else .079
  var h=.184+number%3*.043
  post(p+Vector3.UP*h*.5,r,h,fabric,METAL)
  post(p+Vector3.UP*(h+.028),r if idx==5 else .047,.056,BRASS,METAL)
  post(p+Vector3.UP*h*.46,r+.002,h*.492,ivory,PANEL)
  if idx!=5:post(p+Vector3.UP*(h+.086),.051,.072,BLACK,METAL)
  if front:text3("茶" if idx==5 else "N ° "+str(number+1),p+f*Vector3(.0,h*.46,r+.006),.047,CHARCOAL,angle,.118)

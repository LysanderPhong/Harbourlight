extends "res://scripts/stationkit.gd"
# All new structures have their own instance buffers. The T1 lightmap still
# uses the original indices, including hidden backing plates.
const BLUE="0d3260"
const SUN="ffd54e"
const INOX="9aaab1"
const MILK="e5e5dc"
var hall
var kind=""
var origin=Vector3.ZERO
func install(t,area:String):
 begin_annex(t,area)
 build()
 finish_interior()
 t.g.cam.far=3430.

func begin_annex(t,area:String):
 hall=t
 annex=true
 kind=area
 t.add_child(self)
 begin_interior(t.e)
 var y=hall.h
 origin=Vector3(0,y,hall.MID)
 if hall.polished:
  polished=true
  polished_storeys=[y]
  reflected=hall.reflected
  set_process(false)
 deck(y,Vector4(7.45,6.3,11.,.72),"d0dbee")

# Return work in the same order whether the traveller skips or watches.
# Hold helpers for the lifetime of the callables that reference them.
var builder
func sections():
 var plan=[]
 match kind:
  "aisles","T2":
   var two=kind=="T2"
   plan.append(island_shell.bind(two))
   for i in range(0,72 if two else 88,11):plan.append(gallery_roof.bind(two,i,11))
   if not two:plan.append(aisle_art)
   for i in (8 if two else 5):
    if two:plan.append(counter.bind(-359.,(i-3.5)*16.,"PQRSTUVW"[i],true))
    else:plan.append(counter.bind(73.,56.+16.*i,"GHJKL"[i],false))
   if two:
    plan.append_array([departures_two,arrivals_two,arrival_deck,arrival_immigration,entrances_two,entrance_side.bind(-1.),entrance_side.bind(1.),forecourt,amenities_two,dining_side.bind(-1.),dining_side.bind(1.),transfer_signs])
    builder=preload("res://scripts/hkia_t1/t2_concourse.gd").new()
    plan.append_array(builder.sections(self))
   else:plan.append(aisle_wayfinding)
  "mid":
   plan.append(mid_shell)
   for k in range(0,30,5):plan.append(mid_gates.bind(k))
   plan.append(mid_shops)
  "west":
   builder=preload("res://scripts/hkia_t1/piers.gd").new()
   plan.append_array([builder.throat.bind(self),builder.arm.bind(self,-1.),builder.arm.bind(self,1.)])
  _:plan.append(small_hall)
 return plan

func build():
 for section in sections():section.call()

func small_hall():
 var y=hall.h
 match kind:
  "sat":preload("res://scripts/hkia_t1/t2_satellite.gd").new().build(self)
  "east":
   enclosure(131,171,-405,-21,9.2,1)
   for k in 12:gate(k+1,151.+(-12. if k<6 else 12.),-55.-(k if k<6 else 11-k)*61.,PI*.5 if k<6 else -PI*.5)
   way(pt(150.,4.33,-21.),.0,"↑   1 – 9     •     10 – 12   ↗","East Hall    /    Gates")
   way(pt(146.7,4.73,-5.3),-PI*.5,"←   1 – 12     ↑   23 – 36","East Hall      •      Central Concourse")
   way(pt(150.,4.32,-25.),PI,"↑   23 – 36     •     40 – 71","Main Concourse     /     APM")
   for side in [-1.,1.]:
    for j in 4:
     var run=-91.-j*77.
     var xx=151.+side*2.44
     box(pt(xx,.018,run),Vector3(2.01,.033,52.),"434c53",METAL)
     for d in [-1.,1.]:
      block(pt(xx+d*.967,.48,run),Vector3(.092,.948,52.),"7f9fa9",GLASS)
      box(pt(xx+d*.967,.988,run),Vector3(.119,.083,52.),BLACK,FABRIC)
      strip(pt(xx+d*.967,.113,run),Vector3(.111,.029,52.),WARM,1.05)
     for end in [-25.89,25.89]:box(pt(xx,.04,run+end),Vector3(1.83,.014,.165),SUN,METAL)
  "bus":
   enclosure(211,351,-542,-510,8.,0)
   for j in range(15):
    if j==7:continue
    var x=218.+9.*j
    seats(pt(x,.0,-514.),6,PI,"365563")
    hull(pt(x,.47,-514.),Vector3(3.72,.94,.88))
    if j%2==0:plant(pt(x+2.68,.0,-514.),1.56)
    for side in [-1.,1.]:
     var pl=pt(x+side*2.21,0.,-530.)
     for zz in [-2.,.0,2.]:
      post(pl+Vector3(0,.457,zz),.039,.914,INOX)
      post(pl+Vector3(0,.042,zz),.163,.064,INOX)
     box(pl+Vector3.UP*.81,Vector3(.026,.091,4.),BLUE,FABRIC)
     hull(pl+Vector3.UP*.46,Vector3(.092,.92,4.))
    if j%3==1:person("lei",pt(x+1.24,0.,-533.),PI)
   for i in 15:gate(511+i,218.+9.*i,-536.,.0,false)
   lift(281.,-513.,"L6    東大堂","East Hall    •    Departures")
   bus_yard()
   way(pt(281.,4.2,-523.),.0,"禁區旅客專車     511 – 525","Boarding by bus")
  "links":
   welcome_desk()
   var pier=preload("res://scripts/hkia_t1/piers.gd").new()
   var x=hall.sky_x(294.)
   var bounds=[[154.,187.621,181.,-21.,"23"],[142.2,154.,149.,21.,"24"],[513.239,590.,575.,-21.,"35"],[545.173,590.,575.,21.,"36"]]
   for row in bounds:
    var dir=signf(row[3])
    for limits in [[row[0],row[2]-1.67],[row[2]+1.67,row[1]]]:
     glass(pt((limits[0]+limits[1])*.5,0,row[3]),limits[1]-limits[0],8.32,.0)
    pier.mouth(self,pt(row[2],0,row[3]),Vector3.BACK*dir,row[4],8.32)
   satellite_ramp(x)
   # Three common-use doors feed the nine counters in the satellite.
   for i in 3:
    var xx=x+14.*(i-1)
    var lo=x-22. if i==0 else xx-7.
    var hi=x+22. if i==2 else xx+7.
    for limits in [[lo,xx-1.67],[xx+1.67,hi]]:
     glass(Vector3((limits[0]+limits[1])*.5,y,378.),limits[1]-limits[0],6.58,.0)
    var id=str(13+3*i)
    pier.mouth(self,Vector3(xx,y,378.),Vector3.BACK,id,6.58)
    panel(Vector3(xx,y+4.14,377.81),3.62,id+" – "+str(int(id)+2),"Boarding gates",PI,SUN,.91,BLUE)
   lift(150.,-5.7,"L1   旅客捷運系統","APM    /    40 – 80    201 – 230")
   lift(628.,-6.,"L1   旅客捷運系統","APM    /    201 – 230")
   lift(167.,5.2,"L4    511 – 525","Boarding by bus")
   way(pt(38.,3.63,-14.),0.,"二號客運大樓     T2","Inter-terminal connection")
   way(pt(45.,4.,43.),PI,"↑    G   H   J   K   L","Check-in    /    旅客登記")
   way(pt(96.2,5.82,.0),-PI*.5,"捷運   ↑   40 – 80    201 – 230","APM    /    East Hall")
   way(pt(165.,4.44,.0),PI*.5,"↑    捷運    APM    /    1 – 12","East Hall     /     Sky Bridge")
   for i in 9:gate(13+i,121.65+i*4.14,335.4,PI,false)
   for entry in [[23,159.,-12.],[24,143.,10.],[35,565.,-12.],[36,578.,12.]]:
    gate(entry[0],entry[1],entry[2],0. if entry[2]<0 else PI,false)
   for i in 4:way(pt(236.+98.*i,4.8,.0),-PI*.5,"西大堂    ↑    40 – 80","West Hall     /    APM")

func island_shell(two):
 if two:enclosure(-417,-277,-72,72,14.2,0)
 else:enclosure(32,124,48,128,15.15,2)

func aisle_art():
 preload("res://scripts/hkia_t1/t2_concourse.gd").new().constellation(self,false)

func aisle_wayfinding():
 way(pt(39.,4.4,69.),PI,"G  H  J  K  L     旅客登記","Check-in     •     Terminal 1")
 way(pt(100.,4.4,60.),0.,"A – F     ↓    離港檢查","Departures    /    Security")

func mid_shell():
 enclosure(1724,1776,-357,357,11.,0)
 lift(1750.,-6.,"L1   旅客捷運系統","APM    /    T1")

func mid_gates(first):
 for k in range(first,first+5):
  var sign0=-1. if k<15 else 1.
  var z=-329.+(k if k<15 else 29-k)*47.
  gate(201+k,1750.+sign0*17.,z,-sign0*PI*.5)

func mid_shops():
 for j in [-1.,1.]:
  for k in 7:
   var z=j*(23.5+k*47.)
   for edge in [-1.,1.]:
    var spot=pt(1750.+edge*11.,.0,z)
    plant(spot,2.23)
    plant(spot+Vector3(1.22*edge,0,1.),1.16)
    if edge<0.:
     block(spot+Vector3(0,.58,3.4),Vector3(.74,1.16,2.91),INOX,METAL)
     box(spot+Vector3(0,1.19,3.4),Vector3(.79,.084,2.99),"bd9368",WOOD)
     for n in 4:strip(spot+Vector3(.381,.95,2.38+n*.67),Vector3(.012,.047,.109),JADE,1.6)
  for k in 4:shop(pt(1758.,0.,j*(36.+k*82.)),-PI*.5,k)
  way(pt(1750.,5.,j*22.),PI if j>0. else .0,"登機閘口   201 – 230","T1 Midfield Concourse")

func departures_two():
 for line in hall.BAG_Z:
  var bag=pt(-386.,0.,line)
  equipment("bag",bag,-PI*.5)
  hull(bag+Vector3.UP*.56,Vector3(2.88,1.12,1.76))
 for bank_z in [-24.,-8.,8.,24.]:
  bag_canopy(bank_z)
 for sign0 in [-1.,1.]:
  for j in 2:
   var q=pt(-398.,.0,sign0*(25.+j*26.))
   plant(q,2.12)
   plant(q+Vector3(0,0,1.96),1.52)
 # Absorb the former airfield proxy behind an exterior arrivals kerb.
 box(pt(-452.5,-.487,0.),Vector3(71.,.843,288.),"6e7376",PANEL)
 box(pt(-241.5,-.487,-36.),Vector3(71.,.843,216.),"6e7376",PANEL)
 for side0 in [-1.,1.]:box(pt(-347.,-.487,108.*side0),Vector3(140.,.843,72.),"6e7376",PANEL)

func entrances_two():
 for i in 4:
  var x=-424.-i*3.85
  for j in range(-10,11):box(pt(x,-.052,j*8.),Vector3(.138,.021,4.8),"efe8dc",PANEL)

func entrance_side(side):
 for j in range(2,7):
  var z=side*12.*j
  post(pt(-421.,4.,z),.184,8.,MILK,PANEL)
  rod(pt(-421.,3.53,z),pt(-426.,7.97,z),.153,MILK)
  box(pt(-423.,8.,z),Vector3(12.22,.318,12.),MILK,PANEL)
  strip(pt(-427.,7.82,z),Vector3(.203,.064,11.92),"fff6dc",1.92)
 var bus=preload("res://scripts/hkia_t1/shuttle.gd").new()
 add_child(bus)
 bus.curb_service="T1    /    T2"
 bus.position=pt(-429.6,.06,side*16.)
 bus.rotation.y=side*PI*.5
 bus.setup(hall.e)
 bus.name="TerminalLink"+str(int(side))

func amenities_two():
 for line in hall.SECURITY_Z:
  var base=pt(-318.,0.,line)
  equipment("security",base,-PI*.5)
  hull(base+Vector3(.0,.673,1.28),Vector3(7.84,1.346,1.194))
  hull(base+Vector3(-.23,1.119,-1.227),Vector3(1.15,2.238,1.142))

func dining_side(side):
 for i in 5:
  seats(pt(-401.,0.,side*(14.+i*12.)),7,-PI*.5,"507f84")
  plant(pt(-401.,0.,side*(19.+i*12.)),2.1)
 way(pt(-320.,4.18,side*6.),-PI*.5,"離港    ↑    保安檢查","Security    /   Immigration")
 for i in 4:arcade(side*(18.+12.*i),i,side)
 # Landside food court, outside the X-ray queue and the check-in islands.
 for j in 3:
  var z=side*(32.+12.*j)
  diner(z,j)
 var middle=side*42.5
 block(pt(-318.,2.21,middle),Vector3(.173,4.42,59.),"96b5bf",GLASS)
 for n in 20:
  box(pt(-318.,2.22,side*(13.1+n*3.08)),Vector3(.252,4.44,.091),INOX,METAL)
 for hh in [.22,1.26,4.4]:box(pt(-318.,hh,middle),Vector3(.253,.129,59.),BLUE,METAL)
 way(pt(-331.,4.1,side*24.),-PI*.5,"美食廣場     •     離港檢查","Food Court      /      Departures")
 var f=pt(-396.,3.22,side*10.)
 block(f,Vector3(.32,4.22,9.95),BLACK,METAL)
 for j in [-4.5,4.5]:post(f+Vector3(0,-2.,j),.117,2.44,INOX)
 if hall.boards:hall.boards.place(f-Vector3.RIGHT*.18,-PI*.5,9.81,4.11)

func transfer_signs():
 way(pt(-391.,5.28,0.),PI*.5,"一號客運大樓    機場快綫","Terminal 1      Airport Express")
 lift(-291.,-6.,"L1    旅客捷運系統","APM   /   305 – 352   •   T1")

func pt(x,y,z):return origin+Vector3(x,y,z)
func way(at,yaw,title,sub):
 var b0=Basis(Vector3.UP,yaw)
 box(at,Vector3(7.27,1.32,.17),BLUE,PANEL,yaw,.32)
 strip(at+b0*Vector3(0,.637,.094),Vector3(7.27,.035,.023),SUN,1.04,yaw)
 text3(title,at+b0*Vector3(0,.187,.101),.378,SUN,yaw,6.88)
 text3(sub,at+b0*Vector3(0,-.306,.101),.254,WHITE,yaw,6.86)
 if kind=="T2" and at.y>origin.y+4.4:
  var back=PI+yaw
  strip(at-b0.z*.094+Vector3.UP*.637,Vector3(7.27,.035,.023),SUN,1.04,back)
  text3("二號客運大樓    T2",at-b0.z*.101+Vector3.UP*.187,.378,SUN,back,6.88)
  text3("Departures      /      P – W",at-b0.z*.101-Vector3.UP*.306,.263,WHITE,back,6.86).shaded=false
 for s in [-2.92,2.92]:
  var stem=at+b0*Vector3(s,.66,0)
  var limit=stem.y+5.1
  if kind=="sat" or (kind=="T2" and stem.z-origin.z>80.):
   limit=origin.y+preload("res://scripts/hkia_t1/t2_envelope.gd").anchor(stem.x,stem.z-origin.z)
  elif kind=="T2" or (at.x>=32. and at.x<124.):limit=origin.y+ceiling(stem.z-origin.z,kind=="T2")
  elif kind=="mid":limit=origin.y+11.8
  elif kind=="east":limit=origin.y+10.2
  elif kind=="west":limit=origin.y+11.45
  elif kind=="bus":limit=origin.y+8.42
  elif kind=="links":limit=origin.y+(12.8 if at.x>590. else 10.74)
  if at.y<origin.y:limit=origin.y-1.4
  rod(stem,Vector3(stem.x,limit,stem.z),.03,INOX)

func lift(x:float,z:float,title:String,sub:String):
 var at=pt(x,0,z)
 var front=-1. if kind=="bus" else 1.
 var yaw=PI if front<0 else .0
 block(at+Vector3.UP*1.94,Vector3(5.24,3.88,2.31),MILK,PANEL)
 box(at+Vector3(0,1.32,1.185*front),Vector3(2.96,2.64,.16),BLACK,METAL)
 for s in [-1.,1.]:
  box(at+Vector3(.682*s,1.277,1.274*front),Vector3(1.347,2.554,.12),INOX,METAL)
  strip(at+Vector3(1.446*s,1.304,1.273*front),Vector3(.043,2.608,.024),JADE,1.04)
 box(at+Vector3(1.815,1.12,1.19*front),Vector3(.198,.641,.091),BLACK,METAL)
 text3("↑" if front<0 else "↓",at+Vector3(1.815,1.18,1.251*front),.15,JADE,yaw)
 way(at+Vector3(0,3.367,1.29*front),yaw,title,sub)
 strip(at+Vector3(0,2.684,1.351*front),Vector3(3.,.049,.314),"fbf2d8",1.65)

func enclosure(x0:float,x1:float,z0:float,z1:float,roof_y:float,gap:int):
 var w=x1-x0
 var length=z1-z0
 var x=(x1+x0)*.5
 var z=(z1+z0)*.5
 if kind=="T2":
  for span in [[x0,-410.,z0,z1],[-406.,x1,z0,z1],[-410.,-406.,z0,-21.],[-410.,-406.,-5.,z1]]:
   floorplate(span[0],span[1],origin.z+span[2],origin.z+span[3],origin.y,"a4a9a8",false)
 else:floorplate(x0,x1,z0+origin.z,z1+origin.z,origin.y,"a4a9a8")
 var n=ceili(w/12.)
 var m=ceili(length/12.)
 var a=w/n
 var c=length/m
 # Concourse shells are raised to the departures deck. Give them a continuous
 # ground storey and kerb so their glass does not appear suspended above the
 # apron when viewed from remote stands or the coach ramp.
 if kind in ["aisles","east","mid","bus"]:
  var base0=-14.262
  var top0=origin.y-.16
  box(Vector3(x,(base0+top0)*.5,origin.z+z),Vector3(w,top0-base0,length),"aeb0a7",PANEL)
  box(Vector3(x,base0+.38,origin.z+z),Vector3(w+.16,.76,length+.16),"7e8b8e",PANEL)
  box(Vector3(x,top0-.22,origin.z+z),Vector3(w+.22,.44,length+.22),"7e8b8e",PANEL)
  for side in [-1.,1.]:
   var edge=pt(x+side*(w*.5+.04),-4.06,z)
   box(edge,Vector3(.06,6.4,length*.72),"527486",GLASS)
   for j in 7:
    var off=(j-3.)*length*.095
    box(edge+Vector3(0.,0.,off),Vector3(.12,7.,.27),MILK,PANEL)
 for i in (0 if kind in ["aisles","T2"] else n):
  var px=x0+(i+.5)*a
  for j in 8:
   var k=(j-3.5)/4.
   var q=pt(px+a*k*.5,roof_y+1.29*(1.-k*k),z)
   part(0,q,Vector3(a/8.+.074,.141,length),Basis(Vector3.BACK,-atan(5.16*k/a)),MILK if j not in [3,4] else "cce0e6",PANEL,.21 if j in [3,4] else .0)
  for s in [-1.,1.]:
   box(pt(px+s*a*.47,roof_y-.27,z),Vector3(.246,.54,length),INOX,METAL)
   strip(pt(px+s*a*.455,roof_y-.548,z),Vector3(.109,.037,length-.122),"fff7e7",2.11)
  for j in range(m+1):
   var p0=pt(px,roof_y-.7,z0+c*j)
   box(p0,Vector3(a,.261,.197),MILK,METAL)
   for s in [-1.,1.]:rod(p0,p0+Vector3(a*.42*s,.77,0.),.046,INOX)
   if i%2==0 and j%2==1:
    lamp(p0-Vector3.UP*1.16,"f0f8ff",3.75,18.)
   if i%3==0 and j%3==1 and kind!="aisles" and kind!="bus":
    var pole=p0+Vector3(-a*.5,0,0)
    if kind=="T2" or absf(pole.x-1750.)<6. or absf(pole.x-151.)<6.:continue
    post(pole-Vector3.UP*(roof_y-.7)*.5,.337,roof_y-.7,MILK)
    for sign0 in [-1.,1.]:rod(pole-Vector3.UP*2.93,pole+Vector3(3.8*sign0,0,0),.13,MILK)
 for s in [-1.,1.]:
  if not (gap==2 and s<0.):
   if gap==1 and s>0.:
    # Main hall curtain wall already borders both sides of this junction.
    box(pt(146.7,8.79,z1),Vector3(14.6,.821,.21),MILK,PANEL)
   elif kind=="T2" and s>0.:glass(pt(-366.5,0.,72.),101.,roof_y,.0)
   elif kind=="bus" and s<0.:bus_frontage()
   else:glass(pt(x,0,z+length*s*.5),w,roof_y,.0)
  if kind in ["mid","east"]:
   preload("res://scripts/hkia_t1/piers.gd").new().along(self,x+w*s*.5,z0,z1,roof_y,s)
  elif kind=="T2" and s<0.:
   for sign0 in [-1.,1.]:
    glass(pt(x0,0.,sign0*38.),68.,roof_y,PI*.5)
    block(pt(x0,1.75,sign0*3.93),Vector3(.56,3.5,.34),INOX,METAL)
   box(pt(x0,roof_y*.5+1.75,0.),Vector3(.14,roof_y-3.5,8.),"87acba",GLASS)
   way(pt(x0-.28,4.18,0.),-PI*.5,"二號客運大樓    離港","Terminal 2    Departures")
   way(pt(x0+.28,4.18,0.),PI*.5,"交通接駁    乘車處","Transport   /   Pick-up")
  elif gap==3 and s<0.:
   for sign0 in [-1.,1.]:glass(pt(x0,0,z+sign0*18.),28.,roof_y,PI*.5)
  elif kind!="aisles" or s>0.:glass(pt(x+w*s*.5,0,z),length,roof_y,PI*.5)
 for side in [-1.,1.]:
  if kind in ["mid","east"]:
   box(pt(x+4.5*side,.01,z),Vector3(.087,.014,length),"48545d",PANEL)
  elif kind=="west":box(pt(x,.01,z+4.5*side),Vector3(w,.015,.09),INOX,METAL)

func glass(p0:Vector3,width:float,hh:float,angle:float):
 var axes=Basis(Vector3.UP,angle)
 hull(p0+Vector3.UP*4.,Vector3(width,8.,.2),angle)
 box(p0+Vector3.UP*hh*.5,Vector3(width,hh,.038),"a2c8d8",GLASS,angle)
 for y in [.4,1.14,4.3,7.25,hh-.2]:box(p0+Vector3.UP*y,Vector3(width,.113,.208),INOX,METAL,angle)
 var n=ceili(width/3.2)
 for j in n+1:
  var at=p0+axes.x*(width*(float(j)/n-.5))
  box(at+Vector3.UP*hh*.5,Vector3(.14,hh,.164),BLUE,METAL,angle)
  if j%4==0:
   rod(at+Vector3.UP*1.23,at+axes.x*2.94+Vector3.UP*7.24,.047,INOX)

# --- Check-in island joinery ------------------------------------------------
# G-L (T1) and P-W (T2) are built as real furniture rather than one slab with
# thin boxes pasted on its face: shadow-gap kick, brushed plinth, individual
# two-tone desks with stepped chamfers and airline-coloured logo bands,
# overhanging stainless tops, belt/scale consoles between desks with exposed
# rollers and sneeze-glass screens, gantried roster displays, on-counter kit,
# service-side drawers and cabinet doors, and a coloured canopy fascia.
# The visible front is 2.79 m from the row centre; the collision blocks below
# follow that envelope, so a passenger walking in is stopped at the desk face.
func counter(x:float,z:float,row:String,two:bool):
 var title=hall.row_brands(row)
 var col=hall.row_color(row)
 var at=pt(x,0.,z)
 var n=11 if two else 10
 var pitch=31./n
 var dw=1.58 if two else 1.80
 var bw=pitch-dw-.17
 # Recessed dark kick under a brushed plinth with a bright nosing. The plinth
 # block is the continuous collision wall at the visible 5.54 m depth.
 box(at+Vector3.UP*.065,Vector3(30.9,.13,5.28),"141c21",METAL)
 block(at+Vector3.UP*.28,Vector3(31.6,.28,5.54),"8e989b",METAL)
 box(at+Vector3.UP*.405,Vector3(31.66,.034,5.56),"cdd3d2",METAL)
 # Existing canopy, now with a recessed centre coffer, an airline-coloured
 # fascia and a gold pin-line, plus one linear downlight above every desk.
 box(at+Vector3.UP*2.93,Vector3(32.,.227,5.51),MILK,PANEL)
 box(at+Vector3.UP*2.798,Vector3(31.3,.036,.74),"adb5b5",METAL)
 for s in [-1.,1.]:
  box(at+Vector3(0,2.70,2.795*s),Vector3(31.9,.22,.075),col,PANEL)
  strip(at+Vector3(0,2.555,2.795*s),Vector3(31.9,.036,.06),SUN,.92)
  for j in n:
   strip(at+Vector3((j-.5*(n-1))*pitch,2.794,1.74*s),Vector3(.86,.022,.15),"f1f8ff",1.72)
 # End piers, row boards and canopy edge lighting.
 for s in [-1.,1.]:
  var pole=at+Vector3(17.17*s,0,0)
  var rot=PI*.5*s
  if two:
   t2_marker(pole,s,row,title)
  else:
   block(pole+Vector3.UP*2.94,Vector3(1.75,5.88,2.93),BLUE,PANEL)
   text3(row,pole+Vector3(.91*s,4.52,0),2.17,WHITE,rot,2.59)
   hall.island_logo(row,pole+Vector3(.91*s,2.32,0),rot,2.68)
   strip(pole+Vector3(.91*s,3.29,0),Vector3(.067,.095,2.91),SUN,1.2)
  strip(at+Vector3(0,2.85,2.79*s),Vector3(31.95,.092,.087),WHITE,2.41)
 # Central service spine between the two rows of agents, with cabinet faces
 # and a brushed cap instead of the old open cavity behind the desks.
 box(at+Vector3(0,.94,0),Vector3(30.9,.80,1.84),"485358",METAL)
 box(at+Vector3(0,1.338,0),Vector3(31.0,.046,1.98),"e6e3d7",PANEL)
 box(at+Vector3(0,1.31,0),Vector3(31.02,.028,2.0),"b5bcbb",METAL)
 for s in [-1.,1.]:
  for j in n:counter_desk(at,s,j,n,pitch,dw,col,row)
  for j in n-1:counter_belt(at,s,j,n,pitch,dw,bw,col)
  for side in [-1.,1.]:counter_end(at,s,side,col)
  # Queue lanes: chrome stanchions on weighted bases with retractable belts.
  for j in 13:
   var rope=at+Vector3(-15.+j*2.5,0,5.11*s)
   post(rope+Vector3.UP*.467,.046,.934,INOX)
   post(rope+Vector3.UP*.035,.137,.07,"5e696d",METAL)
   if j%4!=0:box(rope+Vector3(-1.25,.865,.0),Vector3(2.5,.068,.028),col,FABRIC)
 # Self-service kiosks at the west end (unchanged).
 for i in 4:
  var k=at+Vector3(-23.,0.,(i-1.5)*1.872)
  block(k+Vector3.UP*.494,Vector3(.697,.988,.661),MILK,PANEL)
  box(k+Vector3.UP*1.29,Vector3(.32,.622,.699),BLACK,METAL)
  strip(k+Vector3(-.164,1.293,0),Vector3(.018,.54,.625),"4585ad",.751)
  text3(row,k+Vector3(-.184,1.275,0.),.169,WHITE,-PI*.5)

func counter_desk(at:Vector3,s:float,j:int,n:int,pitch:float,dw:float,col,row:String):
 var q=at+Vector3((j-.5*(n-1))*pitch,0.,s*2.55)
 var yaw=PI if s<0. else .0
 # Individual desk body, set back on the plinth so the thick top overhangs it.
 block(q+Vector3(0,.73,-s*.12),Vector3(dw,.66,.52),"dcd8cc",PANEL)
 box(q+Vector3(0,.985,-s*.12),Vector3(dw+.03,.055,.525),"e9e6db",PANEL)
 # Brushed corner trims, inox bumper at the plinth ledge and coloured band.
 for sd in [-1.,1.]:box(q+Vector3(sd*(dw*.5-.028),.765,s*.135),Vector3(.06,.60,.05),INOX,METAL)
 box(q+Vector3(0,.445,s*.115),Vector3(dw+.008,.055,.05),"b6bdbc",METAL)
 box(q+Vector3(0,.66,s*.14),Vector3(dw-.14,.41,.05),col,PANEL)
 box(q+Vector3(0,.888,s*.135),Vector3(dw-.14,.02,.045),"e7c97f",METAL)
 # Under-top shadow reveal, thick overhanging top, step chamfer and bullnose.
 box(q+Vector3(0,1.045,-s*.10),Vector3(dw-.02,.045,.50),"4e595e",METAL)
 box(q+Vector3(0,1.10,-s*.06),Vector3(dw+.20,.075,.60),INOX,MARBLE)
 box(q+Vector3(0,1.147,-s*.08),Vector3(dw+.14,.024,.54),"dbdeda",PANEL)
 box(q+Vector3(0,1.105,s*.23),Vector3(dw+.21,.03,.03),"f1efe8",PANEL)
 box(q+Vector3(0,1.071,s*.175),Vector3(dw+.18,.028,.02),col,PANEL)
 strip(q+Vector3(0,1.033,s*.195),Vector3(dw-.18,.02,.018),"d7ebfb",1.08)
 # Counter-top kit: card reader with status LED, receipt printer and paper,
 # and two bag-tag stacks.
 box(q+Vector3(-.66,1.195,s*.17),Vector3(.18,.07,.14),"263036",METAL)
 box(q+Vector3(-.66,1.255,s*.20),Vector3(.15,.08,.07),"1a2227",METAL)
 strip(q+Vector3(-.66,1.27,s*.228),Vector3(.09,.014,.012),"8ce9ad",.62)
 box(q+Vector3(.60,1.228,s*.09),Vector3(.32,.135,.27),"2a3237",METAL)
 box(q+Vector3(.60,1.302,s*.10),Vector3(.23,.016,.19),"f6f2e6",PANEL)
 box(q+Vector3(.60,1.275,s*.205),Vector3(.19,.11,.012),"f8f4e8",PANEL)
 box(q+Vector3(.04,1.18,s*.13),Vector3(.24,.036,.15),"f1ede0",PANEL)
 box(q+Vector3(.04,1.202,s*.13),Vector3(.236,.01,.146),col,PANEL)
 box(q+Vector3(.28,1.174,s*.08),Vector3(.16,.026,.11),"eae5d7",PANEL)
 box(q+Vector3(.28,1.19,s*.08),Vector3(.156,.008,.106),col,PANEL)
 # Agent side: pull-out keyboard tray, agent monitor on a riser, and the
 # service cabinet with two drawers and a cupboard door on the desk back.
 box(q+Vector3(0,1.03,-s*.44),Vector3(dw-.22,.04,.32),"3c454a",METAL)
 box(q+Vector3(-.02,1.062,-s*.42),Vector3(.46,.026,.16),"20282d",METAL)
 for sd in [-1,1]:box(q+Vector3(-.02,1.077,-s*(.42+.028*sd)),Vector3(.40,.01,.028),"7d878c",METAL)
 box(q+Vector3(0,1.226,-s*.44),Vector3(.09,.364,.09),INOX,METAL)
 box(q+Vector3(0,1.56,-s*.44),Vector3(.66,.42,.055),"1b2328",METAL)
 strip(q+Vector3(0,1.565,-s*.472),Vector3(.56,.32,.016),"6f9db4",.64)
 for k in 2:
  box(q+Vector3(-.24,.61+.24*k,-s*.392),Vector3(.82,.20,.035),"cbc7ba",PANEL)
  box(q+Vector3(-.24,.635+.24*k,-s*.42),Vector3(.34,.03,.035),INOX,METAL)
 box(q+Vector3(.44,.64,-s*.392),Vector3(.34,.66,.03),"d1cdc0",PANEL)
 box(q+Vector3(.59,.68,-s*.42),Vector3(.028,.20,.035),INOX,METAL)
 # Agent-side cupboard door on the spine (behind the agent's work position).
 box(q+Vector3(0,.95,-s*1.613),Vector3(.94,.60,.03),"d3cfc3",PANEL)
 box(q+Vector3(.34,1.0,-s*1.59),Vector3(.035,.19,.035),INOX,METAL)
 # Roster display: unchanged geometry/roster art, now with a back shell, mount
 # boss, two drop rods and a sun-visor so it reads as a hung panel.
 var monitor=q+Vector3(0,2.19,-.156*s)
 box(monitor,Vector3(2.54,.96,.141),BLACK,METAL)
 box(monitor+Vector3(0,0,.074*s),Vector3(2.45,.875,.022),BLUE,PANEL,yaw,.25)
 box(monitor+Vector3(0,.03,-.092*s),Vector3(2.34,.80,.075),"222b30",METAL)
 box(monitor+Vector3(0,0,-.17*s),Vector3(.24,.30,.17),"2b3439",METAL)
 for sd in [-1.,1.]:rod(q+Vector3(sd*.92,2.69,-.156*s),q+Vector3(sd*.92,2.82,-.156*s),.022,INOX)
 box(monitor+Vector3(0,.50,0.),Vector3(2.60,.045,.185),"1a2227",METAL)
 hall.desk_type(row,j+n if s>0 else j,monitor+Vector3(0,0,.095*s),yaw,q+Vector3(0,.66,s*.168))

func counter_belt(at:Vector3,s:float,j:int,n:int,pitch:float,dw:float,bw:float,col):
 var bx=at.x+(j+1.-n*.5)*pitch
 var qz=at.z+s*2.55
 # Belt console (solid, collision matches the visible front), apron, bumper.
 block(Vector3(bx,.54,qz-s*.13),Vector3(bw,.68,.72),"bbb8ad",PANEL)
 box(Vector3(bx,.47,qz+s*.20),Vector3(bw-.10,.44,.035),"d6d2c6",PANEL)
 box(Vector3(bx,.245,qz+s*.20),Vector3(bw-.02,.05,.045),"b6bdbc",METAL)
 box(Vector3(bx,.70,qz+s*.215),Vector3(bw-.13,.035,.022),col,PANEL)
 # Rubber belt, stainless scale tray with lip, guide rails and roller ends.
 box(Vector3(bx,.915,qz-s*.09),Vector3(bw-.20,.035,.56),"262d31",FABRIC)
 box(Vector3(bx,.947,qz+s*.05),Vector3(bw-.28,.026,.34),"d3d6d3",MARBLE)
 box(Vector3(bx,.965,qz+s*.215),Vector3(bw-.24,.032,.04),"e7e9e5",METAL)
 for sd in [-1.,1.]:box(Vector3(bx+sd*(bw*.5-.05),.952,qz-s*.12),Vector3(.066,.075,.58),"b9c0c0",METAL)
 box(Vector3(bx,.953,qz+s*.215),Vector3(bw,.055,.04),"d2d6d5",METAL)
 for k in 2:box(Vector3(bx,.856-.032*k,qz+s*(.14+.028*k)),Vector3(bw-.24,.04,.04),"9fa8a9",METAL)
 strip(Vector3(bx,.878,qz+s*.20),Vector3(bw-.28,.019,.016),"d4e9f8",.95)
 # Sneeze-glass screen on two inox posts between adjacent desks.
 box(Vector3(bx,1.63,qz-s*.10),Vector3(.024,.86,.52),"a6c8d6",GLASS)
 box(Vector3(bx,2.075,qz-s*.10),Vector3(.05,.036,.56),INOX,METAL)
 box(Vector3(bx,1.197,qz-s*.10),Vector3(.058,.05,.54),INOX,METAL)
 for pz in [qz+s*.16,qz-s*.36]:post(Vector3(bx,1.50,pz),.026,1.04,INOX)

func counter_end(at:Vector3,s:float,side:float,col):
 var ex=at.x+side*15.32
 var ez=at.z+s*2.55
 block(Vector3(ex,.74,ez-s*.10),Vector3(.80,.64,.58),"dcd8cc",PANEL)
 box(Vector3(ex,1.10,ez-s*.06),Vector3(.86,.075,.60),INOX,MARBLE)
 box(Vector3(ex,1.147,ez-s*.08),Vector3(.80,.024,.54),"dbdeda",PANEL)
 box(Vector3(ex,.66,ez+s*.15),Vector3(.72,.41,.05),col,PANEL)
 box(Vector3(ex,.445,ez+s*.115),Vector3(.81,.055,.05),"b6bdbc",METAL)
 box(Vector3(ex,.888,ez+s*.15),Vector3(.72,.02,.045),"e7c97f",METAL)
 box(Vector3(ex,1.18,ez+s*.12),Vector3(.28,.05,.16),"f1ede0",PANEL)
 box(Vector3(ex,1.21,ez+s*.12),Vector3(.274,.012,.154),col,PANEL)

func gate(id:int,x:float,z:float,yaw:float,full=true):
 var at=pt(x,0,z)
 var ax=Basis(Vector3.UP,yaw)
 var code=str(id)
 hall.gate_at[code]=Vector2(x,z)
 preload("res://scripts/hkia_t1/gate_furniture.gd").counter(self,code,at,yaw,full)
 if not full:return
 var accent="15635f" if id<=12 else "9b6633" if id<=21 else "364979" if id<=40 else "346177" if id<=80 else "67495a"
 var board=at+Vector3.UP*3.213
 for s in [-1.,1.]:
  for row in 3:
   var chairs=at+ax*Vector3(9.*s,0,1.62+row*1.711)
   seats(chairs,7,yaw,accent if row!=1 else "6b8089",false)
   if row==2 and id%5==1 and s<0.:person(["lei","wan","ho"][id%3],chairs,yaw,true)
   if row==0:hull(chairs+Vector3.UP*.42,Vector3(4.45,.84,.719),yaw)
 lamp(board+ax.z*2.4+Vector3.UP*1.21,"fff2d2",2.4,11.)

func shop(at:Vector3,yaw:float,index0:int):
 var ax=Basis(Vector3.UP,yaw)
 block(at+Vector3.UP*1.84,Vector3(7.47,3.68,3.65),"534235",WOOD,yaw)
 box(at+ax*Vector3(0,3.32,1.836),Vector3(7.4,1.014,.084),BLACK,PANEL,yaw)
 text3(["PACIFIC COFFEE","BEAUTY & YOU","RELAY","DUTY ZERO"][index0],at+ax*Vector3(0,3.323,1.91),.462,SUN,yaw,6.92)
 for i in 4:
  var pos=at+ax*Vector3(0,.472+.59*i,2.)
  box(pos,Vector3(7.26,.082,.63),MILK,PANEL,yaw)
  strip(pos+ax*Vector3(0,.072,.314),Vector3(7.03,.029,.028),"ffdc95",1.81,yaw)
  for j in 20:
   var item=pos+ax*Vector3(.344*(j-9.5),.236,.11)
   box(item,Vector3(.182,.34,.167),["965a30","d5aa67","eee2d4","754d42"][(j/3+i)%4],PANEL,yaw)

func equipment(type0:String,at:Vector3,turn:float):
 if DisplayServer.get_name()=="headless":return
 var machine=preload("res://scripts/t2_equipment.gd").new()
 add_child(machine)
 machine.position=at
 machine.rotation.y=turn
 machine.build(type0)

# The T1 primary grid is 36 m. The soffit heights and T2 curvature are
# visual fits to public photographs, not measured survey levels.
func ceiling(z:float,two:bool)->float:
 if two:
  var v=fposmod(z,36.)/36.
  return 14.2+5.85*pow(sin(v*PI),2)
 var u=(fposmod(z+18.,36.)-18.)/18.
 return 15.15+5.35*(1.-u*u)

func gallery_roof(two:bool,first:int,span_count:int):
 var x0=-417. if two else 32.
 var x1=-277. if two else 124.
 var z0=-72. if two else -48.
 var z1=72. if two else 128.
 var width=x1-x0
 var mid=(x1+x0)*.5
 var base=14.2 if two else 15.15
 var nz=roundi((z1-z0)/2.)
 var nx=16 if two else 12
 var step=width/nx
 for i in range(first,mini(nz,first+span_count)):
  var z=z0+2.*i
  var a=ceiling(z,two)
  var c=ceiling(z+2.,two)
  var span=Vector2(2.,c-a).length()
  var axis=Basis(Vector3.RIGHT,-atan2(c-a,2.))
  var panel0=pt(mid,(a+c)*.5,z+1.)
  var peak=fposmod(z+1.+(0. if two else 18.),36.)
  var light=absf(peak-18.)<2.
  var face="e7ebe9" if two else "eee9df"
  part(0,panel0,Vector3(width,.118,span+.015),axis,"c9e3f5" if light else face,PANEL,1.07 if light else (.157 if two else .091))
  if two:
   # Parallel baffle fins below the luminous acoustic skin.
   for j in 6:
    var dz=(float(j)+.5)/6.-.5
    var q=panel0+axis*Vector3(0.,-.141,dz*span)
    part(0,q,Vector3(width,.176,.051),axis,"dce2e4",METAL,.17 if light else .05)
   if int(z)%36==0:
    box(pt(mid,a-.294,z),Vector3(width,.297,.57),"44505b",METAL)
    for j in nx:
     var xx=x0+step*(j+.5)
     strip(pt(xx,a-.463,z),Vector3(.634,.053,.23),"fffbec",3.41)
  else:
   var ridge=pt(mid,a-.093,z)
   box(ridge,Vector3(width,.117,.104),"9aa7aa",METAL)
   if int(z+18.)%36==0:
    box(pt(mid,a-.27,z),Vector3(width,.408,.47),MILK,PANEL)
    strip(pt(mid,a-.48,z),Vector3(width,.032,.069),"fff3d7",1.18)
  for j in nx:
   var px=x0+step*j
   if two and not light and j%2==1:continue
   if light:
    part(0,panel0+Vector3(px-mid,-.307 if two else -.17,0),Vector3(.146,.32,span+.019),axis,MILK,METAL,.12)
    for side in [-1.,1.]:
     var sign0=1. if c>a else -1.
     rod(pt(px+step*.5,minf(a,c)-.91,z+1.-sign0),pt(px+step*(.5+.5*side),maxf(a,c)-.123,z+1.+sign0),.078,MILK)
    if c>a:
     box(pt(px+step*.5,a-.917,z),Vector3(step,.186,.17),MILK,METAL)
     strip(pt(px+step*.5,a-1.012,z),Vector3(step-.22,.041,.08),"fff8de",2.5)
   elif not two:
    var high=(i+j)%2==1
    var side=1. if high else -1.
    var x=px+(.0 if high else step)
    for k in 2:
     var left=x+side*step*.5*k
     var right=left+side*step*.5
     var up=a-.141
     var down=c-.141
     beam(pt(left,up,z),pt(right,down,z+2.),.078,.089,"acb5b5",METAL)
     beam(pt(left,down,z+2.),pt(right,up,z),.074,.089,"a7b3b5",METAL)
   if (i%4==1 and j%2==0):
    var lamp0=pt(px+step*.5,(a+c)*.5-.38,z+1.)
    box(lamp0,Vector3(.55,.19,.39),"778592",METAL)
    strip(lamp0-Vector3.UP*.107,Vector3(.386,.039,.283),"fff9e6",3.2)
  for x in [x0,x1]:
   var hh=(a+c)*.5-base
   if hh>.01:
    box(pt(x,base+hh*.5,z+1.),Vector3(.092,hh+.36,2.01),"b8d6e5",GLASS,0.)
    post(pt(x,base+(a-base)*.5,z),.072,maxf(.15,a-base),INOX)
   part(0,pt(x,(a+c)*.5-.17,z+1.),Vector3(.324,.63,span+.05),axis,MILK,PANEL,.0)
 if first+span_count<nz:return
 for s in [-1.,1.]:
  var edge=z0 if s<0. else z1
  var closure=ceiling(edge,two)-base
  if closure>.01:box(pt(mid,base+closure*.5,edge),Vector3(width,closure,.091),"bbd1dc",GLASS)
 if two:
  for z in [-54.,-18.,18.,54.]:
   for x in [-411.,-358.,-286.]:
    var trunk=pt(x,0.,z)
    var fork=trunk+Vector3.UP*6.15
    post(trunk+Vector3.UP*3.08,.476,6.16,MILK,PANEL)
    post(trunk+Vector3.UP*.429,.508,.851,INOX,METAL)
    if x!= -358.:hull(trunk+Vector3.UP*2.,Vector3(.92,4.,.92))
    for sign0 in [-1.,1.]:
     var branch=pt(x,ceiling(z+sign0*8.,true)-.14,z+sign0*8.)
     rod(fork-Vector3.UP*.4,branch,.316,MILK)
     rod(fork+Vector3(0,3.48,sign0*3.04),pt(x,ceiling(z+sign0*3.,true)-.14,z+sign0*3.),.222,MILK)
     rod(fork+Vector3(0,3.29,sign0*2.86),fork+Vector3(0,3.29,0),.167,MILK)
    lamp(pt(x,10.32,z),"ebf5ff",2.34,15.44)
 else:
  for z in [-18.,18.,54.,90.,126.]:
   for x in [43.,79.,115.]:
    var trunk=pt(x,0,z)
    post(trunk+Vector3.UP*7.12,.624,14.24,MILK,PANEL)
    post(trunk+Vector3.UP*.25,.659,.5,INOX,METAL)
    for yy in [12.65,13.51,14.17]:post(trunk+Vector3.UP*yy,.683,.103,INOX,METAL)
    if x!=79.:hull(trunk+Vector3.UP*2.,Vector3(1.22,4.,1.22))
    for sign0 in [-1.,1.]:
     rod(trunk+Vector3.UP*13.85,pt(x+4.15*sign0,14.96,z),.161,MILK)
    lamp(pt(x,11.4,z+1.5),"fff8eb",1.9,16.)

func t2_marker(pole:Vector3,side:float,row:String,title:String):
 block(pole+Vector3.UP*1.519,Vector3(1.717,3.038,2.94),"d6d8d6",PANEL)
 var face=side*PI*.5
 var panel0=pole+Vector3.UP*6.07
 box(panel0,Vector3(.255,5.26,1.682),BLUE,METAL)
 var mobile=row in ["R","S","T","U"]
 for sign0 in [-1.,1.]:
  var display=panel0+Vector3(sign0*.14,0,0)
  var heading=sign0*PI*.5
  box(display,Vector3(.033,5.12,1.566),"123787",PANEL,0.,.72)
  box(display+Vector3(.02*sign0,-1.76,0),Vector3(.027,1.61,1.57),"081a42",PANEL,0.,.41)
  text3(row,display+Vector3(.042*sign0,-1.774,0),1.279,WHITE,heading,1.34)
  var caption="手機託運" if mobile else "自助登機"
  for j in 4:text3(caption[j],display+Vector3(.037*sign0,2.086-.564*j,0),.446,WHITE,heading,1.22)
  text3("Bag Drop" if mobile else "Self Check-in",display+Vector3(.037*sign0,-.41,0),.188,WHITE,heading,1.43).shaded=false
  rod(panel0+Vector3(0,2.61,.529*sign0),Vector3(pole.x,origin.y+ceiling(pole.z-origin.z+.529*sign0,true),pole.z+.529*sign0),.033,INOX)
 hall.island_logo(row,pole+Vector3(.89*side,2.34,0),face,2.68)

func bag_canopy(z:float):
 var top=pt(-386.,3.02,z)
 box(top,Vector3(3.12,.284,5.991),"c8ced3",PANEL)
 for side in [-1.,1.]:
  post(top+Vector3(1.27,-1.53,side*2.87),.086,3.01,MILK,METAL)
  strip(top+Vector3(-.151,-.152,side*1.33),Vector3(.086,.031,2.53),"e3f5ff",2.3)
 var panel0=top+Vector3(-1.56,.496,.0)
 box(panel0,Vector3(.18,1.203,5.99),"dde2e1",PANEL)
 box(panel0-Vector3.RIGHT*.108,Vector3(.051,1.113,5.896),"4a93d0",PANEL,0.,.79)
 for s in [-1.,1.]:
  strip(panel0+Vector3(-.142,.512*s,0),Vector3(.018,.032,5.849),"98f3ff",1.1)
 text3("自助行李託運",panel0+Vector3(-.151,.202,0),.345,WHITE,-PI*.5,5.46)
 text3("Self Bag Drop",panel0+Vector3(-.151,-.218,0),.248,WHITE,-PI*.5,5.46).shaded=false
 var rear=pt(-384.47,.0,z)
 box(rear+Vector3.UP*.624,Vector3(.072,1.248,5.981),"6495ac",GLASS)
 box(rear+Vector3.UP*1.263,Vector3(.112,.06,5.986),INOX,METAL)
 box(rear+Vector3.UP*.115,Vector3(.164,.23,5.98),INOX,METAL)
 hull(rear+Vector3.UP*.633,Vector3(.167,1.266,5.98))


func arcade(z,i,side):
 var tone=["634536","b39375","ad2b24","19343d"][i]
 var title=["PACIFIC COFFEE","BEAUTY & YOU","RELAY","DUTY ZERO"][i]
 var face=-PI*.5
 block(pt(-290.,2.13,z),Vector3(.2,4.26,11.88),tone,WOOD)
 box(pt(-295.,4.27,z),Vector3(10.,.166,11.96),"ddd7c8",PANEL)
 block(pt(-295.,2.12,z+side*5.92),Vector3(10.,4.24,.129),tone,WOOD)
 box(pt(-300.,3.64,z),Vector3(.32,1.215,11.91),tone,PANEL)
 text3(title,pt(-300.19,3.64,z),.54,WHITE,face,9.24).shaded=false
 strip(pt(-300.166,3.06,z),Vector3(.16,.056,11.92),WARM,1.473)
 for sign0 in [-1.,1.]:
  block(pt(-300.,1.53,z+sign0*5.53),Vector3(.45,3.06,.564),tone,WOOD)
  strip(pt(-300.24,1.55,z+sign0*5.32),Vector3(.046,2.98,.062),WARM,1.61)
  for k in 3:strip(pt(-295.,4.136,z+sign0*(.821+1.5*k)),Vector3(9.33,.042,.088),WARM,1.59)
 for j in 3:
  var bay=z+(j-1)*3.63
  var showcase=pt(-299.96,0,z+(j-1)*4.26)
  if j!=1:
   box(showcase+Vector3.UP*.51,Vector3(.83,1.02,1.56),tone,WOOD)
   hull(showcase+Vector3.UP*.51,Vector3(.83,1.02,1.56))
   box(showcase+Vector3.UP*1.06,Vector3(.87,.08,1.62),MILK,MARBLE)
   for k in 5:
    var obj=showcase+Vector3(0,1.1,(k-2)*.27)
    var height=.21+.047*(k%3)
    post(obj+Vector3.UP*height*.5,.091,height,["803d26","e9beb9","385a83","885429"][i],PANEL)
    post(obj+Vector3.UP*(height+.046),.055,.092,"c6a05d",METAL)
    box(obj+Vector3(-.091,height*.5,0),Vector3(.016,.081,.113),MILK,PANEL)
   strip(showcase+Vector3(-.439,1.01,0),Vector3(.024,.041,1.57),WARM,1.5)
  block(pt(-290.53,1.38,bay),Vector3(.742,2.76,3.49),BLACK,PANEL)
  var ranges=[["ESPRESSO","TEA","BAKERY"],["SKINCARE","FRAGRANCE","MAKEUP"],["TRAVEL","BOOKS","MAGAZINES"],["SINGLE MALT","COGNAC","WINE"]]
  text3(ranges[i][j],pt(-290.941,2.48,bay),.238,WHITE,face,3.12).shaded=false
  for k in 4:
   var y=.32+k*.494
   box(pt(-291.1,y,bay),Vector3(.57,.054,3.47),"d9c9ab",MARBLE)
   strip(pt(-291.39,y-.025,bay),Vector3(.034,.023,3.42),WARM,1.4)
   for n in 10:
    var pos=pt(-291.19,y+.205,bay+.315*(n-4.5))
    var shade=["7c3325","789b90","c89355","efe8d2","353645","d5abad"][(i+n/3+j+k)%6]
    if i==3:
     post(pos,.097,.342,shade,GLASS)
     post(pos+Vector3.UP*.186,.044,.096,"bb9664",METAL)
    else:box(pos,Vector3(.17,.346,.257),shade,PANEL)
    box(pos-Vector3.RIGHT*.102,Vector3(.026,.083,.15),MILK,PANEL)
 for sign0 in [-1.,1.]:
  var island=pt(-295.8,0,z+sign0*3.19)
  block(island+Vector3.UP*.456,Vector3(3.21,.912,1.23),tone,WOOD)
  box(island+Vector3.UP*.943,Vector3(3.34,.077,1.31),MILK,MARBLE)
  strip(island+Vector3.UP*.883,Vector3(3.25,.033,1.255),WARM,1.66)
  for j in 7:
   var pos=island+Vector3((j-3)*.406,1.122,0.)
   box(pos,Vector3(.234,.28,.26),["824633","e6c8a4","634c45","689189"][(j+i)%4],PANEL)
   box(pos+Vector3.UP*.169,Vector3(.149,.056,.175),INOX,METAL)
 lamp(pt(-295.,3.65,z),WARM,3.2,6.6)
 person(["lei","ho","chi","wan"][i],pt(-293.3,0,z+3.),face)

func diner(z,i):
 var style=["7d3223","1c6256","ab693e"][i]
 var face=-PI*.5
 block(pt(-319.25,1.69,z),Vector3(.62,3.38,11.91),style,WOOD)
 box(pt(-321.,3.67,z),Vector3(4.54,.486,11.91),style,PANEL)
 text3(["港式茶餐廳    Hong Kong Café","粥麵家    Noodles","烘焙坊    Bakery"][i],pt(-323.3,3.67,z),.34,WHITE,face,10.).shaded=false
 strip(pt(-323.,3.386,z),Vector3(.128,.052,11.76),WARM,1.71)
 block(pt(-322.4,.519,z),Vector3(1.23,1.038,10.25),style,WOOD)
 box(pt(-322.4,1.069,z),Vector3(1.356,.092,10.38),MILK,MARBLE)
 for j in 3:
  var zz=z+(j-1)*3.29
  panel(pt(-319.71,2.42,zz),3.14,[["菠蘿油","凍奶茶","叉燒飯"],["雲吞麵","魚片粥","牛腩麵"],["蛋撻","雞尾包","咖啡"]][i][j],"$ "+str([32,26,68][j]+i*3),face,SUN,1.05,BLUE)
  post(pt(-322.56,1.254,zz),.117,.262,MILK,PANEL)
  for side in [-1.,1.]:
   var shade=pt(-322.66,2.87,zz+side*1.04)
   post(shade+Vector3.UP*.32,.019,.65,BLACK)
   post(shade,.19,.214,"ba8350",METAL)
   post(shade-Vector3.UP*.117,.146,.038,"ffde97",PANEL)
  var showcase=pt(-322.58,1.11,zz+.24)
  box(showcase+Vector3.UP*.325,Vector3(.78,.044,1.95),INOX,METAL)
  box(showcase+Vector3.UP*.649,Vector3(.8,.044,1.98),INOX,METAL)
  box(showcase+Vector3(-.386,.327,0),Vector3(.018,.65,1.95),"aed3de",GLASS)
  for k in 2:
   for n in 4:
    var plate=showcase+Vector3(0,.045+k*.325,(n-1.5)*.45)
    post(plate,.179,.032,MILK,PANEL)
    post(plate+Vector3.UP*.062,.137,.098,["d69438","e4ded2","b67332"][i],PANEL)
    post(plate+Vector3.UP*.118,.107,.021,["ffcc5b","936036","f2bd49"][i],PANEL)
   box(showcase+Vector3(-.402,.293+k*.324,0),Vector3(.025,.049,1.94),style,PANEL)
  var table=pt(-329.,0,zz)
  post(table+Vector3.UP*.819,.18,.034,MILK,PANEL)
  post(table+Vector3(.28,.92,.21),.083,.23,"eee7ce",PANEL)
  post(table+Vector3(.28,1.038,.21),.077,.014,"683e24",PANEL)
  post(table+Vector3.UP*.373,.098,.746,INOX)
  post(table+Vector3.UP*.76,.668,.072,"cdab85",WOOD)
  hull(table+Vector3.UP*.4,Vector3(1.2,.8,1.2))
  for side in [-1.,1.]:
   block(table+Vector3(side*.942,.237,0),Vector3(.477,.474,.491),style,WOOD)
   box(table+Vector3(side*1.166,.684,0),Vector3(.067,.405,.491),style,WOOD)
 person(["ho","chi","wan"][i],pt(-321.1,0,z),face)
 lamp(pt(-322.,3.16,z),WARM,2.54,6.3)


# Playable preview of the future T2 arrivals flow. All coordinates are
# relative to the departures deck. The live departure route remains via T1.
func arrivals_two():
 var d=hall.LOWER
 if polished:polished_storeys.append(origin.y+d)
 hall.level_connection(-408.,-21.,"抵港大堂",self)
 lift(-408.,14.,"抵港大堂   ↓","Arrivals    /    L5")
 for s in [-1.,1.]:
  block(pt(-422.,.51,s*70.),Vector3(10.,1.02,.32),MILK,PANEL)
  for j in 17:
   var z=s*(2.+4.*j)
   post(pt(-425.6,.5,z),.119,1.,INOX)
   strip(pt(-425.6,.83,z),Vector3(.19,.084,.19),SUN)
  for j in 6:
   var z=s*(6.+11.*j)
   box(pt(-425.96,-.047,z),Vector3(.21,.03,11.),SUN,PANEL)
   box(pt(-422.,7.99,z),Vector3(9.9,.24,11.01),MILK,PANEL)
   strip(pt(-420.,7.85,z),Vector3(.14,.055,10.44),WHITE)
  for j in 3:
   var z=s*(16.+25.*j)
   block(pt(-424.1,.96,z),Vector3(.18,1.92,.19),INOX,METAL)
   panel(pt(-424.1,2.36,z),2.03,"巴士  "+str(j+1),"Bus stop",PI*.5,SUN,.91,BLUE)
   seats(pt(-419.,.0,z),4,-PI*.5,"406576")
   plant(pt(-419.,0.,z-s*2.26),1.48)
 for s in [-1.,1.]:
  block(pt(-426.27,.351,s*36.3),Vector3(.23,.82,67.4),"8fa1a8",GLASS)
  for hh in [.09,.86]:box(pt(-426.27,hh,s*36.3),Vector3(.264,.065,67.4),INOX,METAL)

func arrival_deck():
 var d=hall.LOWER
 floorplate(-417.,-277.,origin.z-31.,origin.z+31.,origin.y+d,"b3b8b8")
 for s in [-1.,1.]:
  block(pt(-347.,d+2.91,31.*s),Vector3(140.,5.91,.25),"b9c7cc",PANEL)
  block(pt(-347.+70.*s,d+2.91,0.),Vector3(.25,5.91,62.),MILK,PANEL)
  for j in 20:
   var x=-413.5+j*7.
   var z=30.8*s
   box(pt(x,d+2.42,z),Vector3(6.89,3.81,.19),"677e89",METAL)
   strip(pt(x,d+4.41,z),Vector3(6.9,.084,.27),WHITE,1.5)
   if j%3==0:preload("res://scripts/campaigns.gd").panel(self,pt(x,d+2.33,z-.112*s),PI if s>0 else .0,5.94,2.68,[0,7,8,9,26,27,34][j/3])
 for j in 20:
  var x=-413.5+j*7.
  for i in 8:
   var z=-27.125+i*7.75
   if j==1 and i in [2,3,4]:continue
   box(pt(x,d+5.45,z),Vector3(6.958,.196,7.707),"e5e1d8",PANEL)
   for k in [-1.,1.]:strip(pt(x+1.98*k,d+5.33,z),Vector3(.152,.047,7.47),"fff6e6",2.12)
   if j%3==0 and i%3==1:lamp(pt(x,d+4.83,z),"fff3df",3.65,14.)
  for side in [-1.,1.]:
   if j%3!=0:continue
   var z=side*24.
   post(pt(x,d+2.7,z),.44,5.4,MILK,PANEL)
   post(pt(x,d+.42,z),.467,.84,INOX)
   post(pt(x,d+5.1,z),.76,.49,INOX)
   plant(pt(x+1.33,d,z),1.64)
 for x in [-405.,-391.,-375.,-359.,-342.,-326.,-309.,-292.]:
  lamp(pt(x,d+4.78,.0),"fff9ed",4.5,13.)

func arrival_immigration():
 var d=hall.LOWER
 var saved=origin
 origin.y+=d
 lift(-408.,14.,"離港大堂   ↑","Departures")
 lift(-284.,-6.,"旅客捷運系統","APM   /   Transfer")
 way(pt(-289.,3.64,0.),PI*.5,"抵港    入境檢查    ↑","Arrivals     /     Immigration")
 for i in range(-5,6):
  var z=i*3.4+1.7
  block(pt(-309.,.54,z),Vector3(3.57,1.08,.83),MILK,PANEL)
  box(pt(-309.,1.13,z),Vector3(3.68,.13,.97),INOX,METAL)
  block(pt(-309.,1.66,z),Vector3(1.63,1.,.09),"84b3bd",GLASS)
  strip(pt(-307.17,.83,z),Vector3(.041,.132,.75),JADE)
  panel(pt(-308.91,2.91,z),1.38,"%02d"%(i+6),"Visitor",PI*.5,JADE,.75,BLUE)
  if i%2==0:person("lei",pt(-310.9,.0,z),PI*.5)
 for x in [-309.,-373.]:
  for s in [-1.,1.]:
   var edge=20. if x>-350. else 8.
   block(pt(x,2.51,s*(31.+edge)*.5),Vector3(.32,5.02,31.-edge),"a4bcc8",GLASS)
   for h0 in [.25,1.12,4.61]:box(pt(x,h0,s*(31.+edge)*.5),Vector3(.37,.11,31.-edge),INOX,METAL)
 way(pt(-316.,3.83,0.),PI*.5,"行李認領    01 – 04","Baggage Reclaim")
 for i in 4:
  var z=[-18.,-8.,8.,18.][i]
  var x=-342.
  block(pt(x,.36,z),Vector3(17.344,.72,3.04),INOX,METAL)
  box(pt(x,.84,z),Vector3(17.36,.25,.79),MILK,METAL)
  for s in [-1.,1.]:
   var end=pt(x+s*8.672,.36,z)
   post(end,1.52,.72,INOX)
   hull(end,Vector3(2.36,.72,2.26))
   post(end+Vector3.UP*.389,1.47,.081,BLACK)
   for j in 46:
    box(pt(x+(j-22.5)*.377,.75,z+s*.966),Vector3(.357,.079,1.056),"303b40",FABRIC)
   strip(pt(x,.115,z+s*1.526),Vector3(17.35,.05,.024),SUN,1.35)
   panel(pt(x,2.54,z+s*.148),5.12,"0"+str(i+1)+"    行李認領","Baggage Reclaim    /    T2",0. if s>0 else PI,SUN,1.2,BLUE)
   post(pt(x+s*2.14,1.56,z),.055,1.72,INOX)
   for n in 3:
    var p0=pt(x+(-6.+5.*n)+s,.0,z+s*3.17)
    if n!=1:person("wan" if n==0 else "lei",p0,PI if s>0 else .0)
 for s in [-1.,1.]:
  var z=s*4.
  var col="a32e36" if s>0. else "007058"
  panel(pt(-373.,3.37,z),7.97,"紅通道" if s>0 else "綠通道","Goods to declare" if s>0 else "Nothing to declare",PI*.5,WHITE,1.55,col)
  for k in [-1.,1.]:
   block(pt(-373.,.55,z+3.38*k),Vector3(4.7,1.1,1.09),MILK,PANEL)
   block(pt(-373.,1.91,z+3.57*k),Vector3(.41,3.82,.37),col,PANEL)
  for j in 5:box(pt(-369.+j*.82,.013,z),Vector3(.57,.02,3.79),col,PANEL)
  for j in 3:
   seats(pt(-393.-j*3.4,0.,s*17.),10,PI*.5,"386573")
  plant(pt(-391.,0.,s*11.8),1.86)
  panel(pt(-389.,3.32,s*9.),5.96,"接機大堂    T2","Meeting Point",PI*.5,SUN,1.19,BLUE)
  for j in 3:person("wan" if j%2 else "lei",pt(-389.6,0.,s*(8.+j*1.33)),PI*.5)
 way(pt(-386.,3.57,0.),PI*.5,"機場快綫   •   一號客運大樓","Airport Express   /   Terminal 1")
 way(pt(-404.,3.55,0.),PI*.5,"離港大堂    ↑    升降機  →","Departures   /   Lifts")
 origin=saved

 # T2 taxi and rail information between the two meeting areas.
 for side in [-1.,1.]:
  var z=side*8.4
  block(pt(-400.,d+.54,z),Vector3(1.22,1.08,4.81),"916445",WOOD)
  box(pt(-400.,d+1.12,z),Vector3(1.36,.087,4.92),MILK,MARBLE)
  strip(pt(-399.38,d+.17,z),Vector3(.038,.062,4.77),"ffdb9c",1.4)
  panel(pt(-399.35,d+.68,z),4.38,"旅客服務" if side<0 else "酒店接駁","Information" if side<0 else "Hotel shuttle",PI*.5,WHITE,.76,BLUE)
  person("lei",pt(-401.14,d,z),PI*.5)
  for k in [-1.,1.]:
   box(pt(-399.94,d+1.44,z+k*1.37),Vector3(.09,.419,.692),BLACK,PANEL)
   post(pt(-399.94,d+1.21,z+k*1.37),.045,.224,INOX)
  plant(pt(-400.,d,z+2.99*side),1.32)
  for j in 10:
   box(pt(-416.73,d+2.67,side*(4.+j*1.1)),Vector3(.13,5.32,.92),"936c50",WOOD)
  preload("res://scripts/campaigns.gd").panel(self,pt(-416.62,d+2.68,side*8.7),PI*.5,8.1,3.59,7 if side>0 else 9)
 panel(pt(-416.67,d+2.61,0.),6.87,"歡迎來到香港","Welcome to Hong Kong",PI*.5,SUN,2.18,BLUE)

func welcome_desk():
 # The original arrivals deck has a baked atlas. Put the desk and its
 # attendants in the annex so the original UV stream is left intact.
 var c=pt(86.24,hall.LOWER,21.6)
 block(c+Vector3.UP*.516,Vector3(1.18,1.032,5.62),"916744",WOOD)
 box(c+Vector3.UP*1.08,Vector3(1.27,.084,5.81),"ece4d5",MARBLE)
 box(c+Vector3(.61,.606,0),Vector3(.052,.741,5.57),BLUE,PANEL)
 strip(c+Vector3(.648,.199,0),Vector3(.046,.048,5.64),"ffde98",1.33)
 text3("旅客服務    Information",c+Vector3(.652,.61,0),.331,WHITE,PI*.5,4.99)
 for s in [-1.,1.]:
  person("lei" if s<0 else "wan",c+Vector3(-1.17,0.,1.47*s),PI*.5)
  var lcd=c+Vector3(-.18,1.432,1.45*s)
  post(lcd-Vector3.UP*.197,.047,.19,INOX)
  box(lcd,Vector3(.077,.396,.652),BLACK,METAL)
  strip(lcd+Vector3(.044,-.139,.269),Vector3(.012,.013,.012),JADE)
  plant(c+Vector3(.06,.0,3.38*s),1.5)
  var wall=c+Vector3(-1.845,2.211,s*10.2)
  box(wall,Vector3(.217,3.91,9.81),INOX,METAL)
  preload("res://scripts/campaigns.gd").panel(self,wall+Vector3.RIGHT*.118,PI*.5,9.5,3.68,7 if s>0 else 26)
  person("wan" if s<0 else "ho",c+Vector3(1.71,.0,s*1.52),-PI*.5)
 lamp(c+Vector3(2.11,4.21,0),"fff0dc",3.2,9.)

func forecourt():
 # The opposite frontage is a view of T1 across the transport interchange.
 # Keep its pedestrian axis clear all the way to the crossing.
 for i in range(22):
  box(pt(-426.6-1.56*i,-.022,0.),Vector3(.8,.026,4.68),WHITE,PANEL)
 for s in [-1.,1.]:
  for j in 12:
   var z=s*(5.+j*8.)
   box(pt(-469.,6.,z),Vector3(14.,12.,8.),"344d5b",PANEL)
   box(pt(-461.8,5.,z),Vector3(.18,9.92,7.9),"70a4b4",GLASS)
   for y in [1.,3.8,7.6,10.]:
    box(pt(-461.63,y,z),Vector3(.15,.12,8.),INOX,METAL)
   post(pt(-461.4,5.,z),.19,10.,MILK)
   box(pt(-462.,10.4,z),Vector3(11.,.46,8.),MILK,PANEL)
   strip(pt(-457.,10.13,z),Vector3(.19,.083,7.94),"ffeac1",1.6)
   block(pt(-442.,.23,z),Vector3(3.25,.59,7.9),"a9b3b0",PANEL)
   plant(pt(-442.,.53,z),2.8+float(j%3)*.63)
   if j%2==1:
    post(pt(-444.,4.,z),.13,8.,INOX)
    strip(pt(-444.,8.,z),Vector3(3.12,.146,.41),WHITE,1.7)
  for j in 6:
   var at=pt(-428.-j*5.9,5.18,s*3.46)
   post(at-Vector3.UP*2.6,.145,5.2,INOX)
   box(at-Vector3(0,0,s*1.7),Vector3(5.93,.19,3.72),MILK,PANEL)
   strip(at-Vector3.UP*.12,Vector3(5.8,.04,.13),WHITE,1.41)
  box(pt(-451.,4.,s*100.),Vector3(70.,9.,18.),"667c83",PANEL)
  for j in 9:plant(pt(-420.-7.*j,0.,s*89.),4.6)
 panel(pt(-428.,4.31,.0),7.1,"↑   一號客運大樓    /    機坪","T1    /    511 – 525",PI*.5,SUN,1.35,BLUE)
 panel(pt(-460.9,5.,0.),10.,"一號客運大樓","Terminal 1",PI*.5,SUN,1.84,BLUE)

func bus_frontage():
 var lo=211.
 for i in 5:
  var cx=227.+27.*i
  glass(pt((lo+cx-1.85)*.5,0,-542.),cx-1.85-lo,8.,.0)
  lo=cx+1.85
  var at=pt(cx,0,-542.)
  box(at+Vector3.UP*5.46,Vector3(3.71,5.1,.1),"9cc5d5",GLASS)
  # Open doors feed protected kerbside lanes.
  hull(at+Vector3(0,.76,-5.18),Vector3(3.8,1.52,.09))
  for side in [-1.,1.]:
   var foot=at+Vector3(side*1.76,.56,-2.58)
   block(foot,Vector3(.107,1.12,5.2),"90b5c4",GLASS)
   box(foot+Vector3.UP*.56,Vector3(.126,.098,5.2),SUN,METAL)
   post(at+Vector3(side*1.78,1.46,0.),.089,2.92,INOX)
  panel(at+Vector3(0,3.45,.2),4.76,str(511+i*3)+" – "+str(513+i*3),"Shuttle    /    "+str(i+1),.0,SUN,1.04,BLUE)
 glass(pt((lo+351.)*.5,0,-542.),351.-lo,8.,.0)
 way(pt(281.,4.18,-525.),PI,"↑    升降機    L6   東大堂","Return to Terminal 1")
 for x0 in [234.,327.]:
  way(pt(x0,4.16,-526.),PI,"東大堂    "+("→" if x0>281. else "←"),"East Hall    /    Lift   L6")

func bus_yard():
 # L4 service deck. Dock heights are relative to the hall, not terrain.
 # The bus apron overhangs the waiting hall on all four sides.
 var floor_y=-14.262
 var deck_y=origin.y-1.09
 box(Vector3(281.,(floor_y+deck_y)*.5,origin.z-533.),Vector3(215.86,deck_y-floor_y,111.86),"8b9093",PANEL)
 for j in 14:
  var edge=pt(389.,-4.56,-585.+8.*j)
  box(edge,Vector3(.13,6.12,7.69),"586771",METAL)
  box(edge+Vector3(0,0,3.88),Vector3(.36,7.55,.42),"b4b9b6",PANEL)
  for k in 5:box(edge+Vector3(.091,-1.2+k*.64,0.),Vector3(.084,.123,7.58),"748087",METAL)
 box(pt(281.,-.64,-533.),Vector3(216.,.92,112.),"696f75",PANEL)
 box(pt(281.,-.11,-544.6),Vector3(154.,.21,5.2),"bdc2bd",PANEL)
 for z in [-548.,-562.,-580.]:
  box(pt(281.,-.16,z),Vector3(210.,.024,.135),SUN,PANEL)
 for i in 34:
  box(pt(182.+6.*i,-.16,-571.),Vector3(3.4,.022,.152),MILK,PANEL)
 for sign0 in [-1.,1.]:
  for p0 in [[281.,-478.,216.,.4],[281.,-588.,216.,.4],[281.+107.*sign0,-533.,.4,110.]]:
   if sign0<0 and p0[0]==281.:continue
   if p0[0]>380.:continue
   box(pt(p0[0],.32,p0[1]),Vector3(p0[2],1.,p0[3]),"c6ccce",PANEL)
  for j in 11:
   box(pt(281.+89.*sign0,-.16,-583.+j*10.),Vector3(.14,.021,4.7),MILK,PANEL)
  for j in 4:
   var service=b.instance(["gse_tractor","gse_carriage","gse_highlift","gse_bus"][j],self,pt(281.+80.*sign0,-.17,-540.+j*12.),.0,Vector3.ONE,2)
   service.visible=true
 for i in 5:
  var cx=227.+27.*i
  box(pt(cx,4.21,-546.2),Vector3(23.,.22,8.4),MILK,METAL)
  for side in [-1.,1.]:
   post(pt(cx+side*9.6,2.,-547.),.14,4.3,INOX)
   strip(pt(cx+side*6.,4.06,-546.),Vector3(6.5,.068,.145),WARM,2.)
   box(pt(cx+side*10.,-.16,-554.),Vector3(.132,.02,12.),MILK,PANEL)
   for k in 6:
    box(pt(cx+side*(2.2+k*1.38),-.012,-547.18),Vector3(1.37,.227,.136),BLACK if k%2==0 else SUN,PANEL)
  panel(pt(cx,3.56,-547.15),6.51,"旅客專車    "+str(i+1),"Apron shuttle",.0,SUN,.95,BLUE)
  for k in 8:box(pt(cx,-.16,-548.55-k*.49),Vector3(2.5,.023,.221),MILK,PANEL)
 for i in 6:
  var cx=213.+27.*i
  box(pt(cx,-.159,-492.),Vector3(19.,.028,.21),MILK,PANEL)
  box(pt(cx-9.5,-.159,-486.),Vector3(.2,.028,12.),MILK,PANEL)
  b.instance("gse_bus" if i%3!=1 else "gse_highlift",self,pt(cx,-.18,-487.),PI*.5,Vector3.ONE,2)
  for n in 4:
   var zz=-493.7-n*1.36
   box(pt(cx,-.16,zz),Vector3(3.4,.024,.53),MILK,PANEL)
  panel(pt(cx,1.7,-493.),3.51,"停車區    "+str(i+1),"Coach parking",PI,SUN,.94,BLUE)
  post(pt(cx,.67,-493.),.067,1.66,INOX)
 for x0 in [193.,245.,317.,369.]:
  for z0 in [-583.,-484.]:
   post(pt(x0,6.,z0),.127,12.4,INOX)
   box(pt(x0,12.16,z0),Vector3(3.52,.24,.76),INOX,METAL)
   strip(pt(x0,12.,z0),Vector3(3.41,.094,.61),WARM,2.)

func satellite_ramp(cx):
 # The service spine faces the adjacent building. Keep the apron side clear.
 var wall=Vector3(cx+21.54,hall.h,357.)
 box(wall+Vector3.UP*3.27,Vector3(.23,6.54,41.9),"30434b",PANEL)
 for j in 85:
  box(wall+Vector3(-.21,3.21,(j-42)*.49),Vector3(.16,6.42,.187),"af8459",WOOD)
 for side in [-1.,1.]:
  var at=wall+Vector3(-.46,2.91,side*11.97)
  box(at,Vector3(.21,4.19,9.92),BLACK,PANEL)
  if hall.boards:hall.boards.place(at-Vector3.RIGHT*.126,-PI*.5,9.81,4.11)
  strip(at+Vector3(-.14,2.31,0),Vector3(.16,.076,10.),WARM,1.62)
 panel(wall+Vector3(-.51,3.17,0),10.9,"衛星客運廊    13 – 21","T1 Satellite Concourse",-PI*.5,SUN,1.9,BLUE)
 panel(wall+Vector3(-.51,1.66,0),10.9,"←  天際走廊          登機閘口  →","Sky Bridge                       Gates",-PI*.5,MILK,1.01,BLUE)
 for side in [-1.,1.]:
  var x0=cx+side*9.
  way(pt(x0,4.21,321.),PI,"天際走廊    ↑    東大堂","Sky Bridge    /    T1")
  var bay=cx+side*65.
  for dx in [-32.,32.]:
   box(pt(bay+dx,-8.471,360.),Vector3(.176,.022,92.),"ead9a4",PANEL)
  for j in 14:
   box(pt(bay,-8.469,316.+j*6.),Vector3(.174,.021,3.55),SUN,PANEL)
  for j in 3:
   b.instance("gse_carriage",self,pt(cx+side*39.,-8.55,324.+4.9*j),0.,Vector3.ONE,2)
  for z0 in [300.,373.]:
   post(pt(cx+side*31.,-1.19,z0),.157,14.8,INOX)
   box(pt(cx+side*31.,6.22,z0),Vector3(3.93,.33,.81),INOX,METAL)
   strip(pt(cx+side*31.,6.04,z0),Vector3(3.68,.042,.58),MILK,1.8)

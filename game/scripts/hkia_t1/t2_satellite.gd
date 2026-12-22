extends RefCounted

# H-shaped satellite. Both scenes use the same desk, pier and roof stations.
const HUB=2800.
const WINGS=[2550.,3050.]
const LEVEL=8.58
const INK="153d4a"
const GOLD="ffc769"
const PEARL="eee9dd"
const TIMBER="a26d43"

static func has_gate(n):return n>=305 and n<=352
static func side(n):return -1. if (n-305)%24<12 else 1.
static func wing(x):return WINGS[0] if x<HUB else WINGS[1]
static func cx(n):return WINGS[0] if n<329 else WINGS[1]
static func bay(n):
 var i=(n-305)%12
 return float(i-6 if i<6 else i-5)*52.

static func fit(a,q,h,mid):
 var x=wing(a.x)
 if absf(a.y)<11.7 and absf(q.z-mid)<11.7:
  return q.clamp(Vector3(2531.25,h+.17,mid-11.7),Vector3(3068.75,h+7.9,mid+11.7))
 if absf(a.x-x)>18.75:
  return Vector3(q.x,clampf(q.y,h+.17,h+7.9),clampf(q.z,mid-11.7,mid+11.7))
 return q.clamp(Vector3(x-18.75,h+.17,mid-337.7),Vector3(x+18.75,h+8.9,mid+337.7))

static func flows(journeys):
 journeys.append(["pierLink",false,[[2552.,1.6],[3048.,1.6],[3048.,3.6],[2552.,3.6]],63,[[6,6]]])
 for x in WINGS:
  for i in 12:
   var z=bay(i+305)
   journeys.append(["pierSat",false,[[x-2.,z-26.],[x-2.,z+26.],[x+2.,z+26.],[x+2.,z-26.]],10,[[4,4]]])
   for s in [-1.,1.]:
    journeys.append(["pierDesk",false,[[x+s*4.,z-1.8],[x+s*8.,z-1.8],[x+s*8.,z-.7],[x+s*4.,z-.7]],4,[[5,5]]])

func roof(w,x,y,out):
 # Twin skylights over the lounges, a timber spine and splayed supports.
 for i in 16:
  var u=(i-7.5)*2.375
  var slope=-8.*u/361.
  var peak=14.-4.*u*u/361.
  var centre=Vector3(x+u,y+peak,0. if out else w.origin.z)
  var ax=Basis(Vector3.BACK,atan(slope))
  var span=2.375*sqrt(1.+slope*slope)+.045
  var sky=i in [4,5,10,11]
  w.part(0,centre,Vector3(span,.33,677.),ax,"679ba9" if sky else PEARL,w.METAL if out else w.GLASS if sky else w.PANEL,.0)
  for s in [-1.,1.]:
   w.box(centre+Vector3(0.,(9.94-peak)*.5,s*338.),Vector3(2.38,peak-9.82,.17),"6395a5",w.METAL if out else w.GLASS)
  for j in range(-25,26):
   var p=centre+Vector3(0,.226 if out else -.42,j*13.)
   w.part(0,p,Vector3(span,.18 if out else .54,.27),ax,"bccaca" if out else TIMBER,w.METAL if out else w.WOOD,.0)
  if not out and i in [2,6,9,13]:w.strip(centre-Vector3.UP*.77,Vector3(.121,.063,675.),"ffe6bf",1.75)
 for s in [-1.,1.]:
  for j in range(-12,13):
   if j==0:continue
   var foot=Vector3(x+17.9*s,y,j*26.+(0. if out else w.origin.z))
   if out:
    w.box(foot+Vector3(1.6*s,4.94,0.),Vector3(.47,10.21,.51),PEARL,w.METAL)
   else:
    var head=foot+Vector3.UP*6.1
    w.rod(foot,head,.23,INK)
    for k in [-1.,1.]:w.rod(head,head+Vector3(-3.4*s,4.97,k*4.),.147,TIMBER)
    w.post(foot+Vector3.UP*.43,.37,.86,"a48256")

func build(w):
 var piers=preload("res://scripts/hkia_t1/piers.gd").new()
 var o=w.origin
 w.floorplate(2569.,3031.,o.z-12.,o.z+12.,o.y,"c2c7be",false)
 w.lift(HUB,-6.,"L1   旅客捷運系統","APM   /   T2  •  T1")
 for s in [-1.,1.]:
  w.glass(w.pt(HUB,.0,12.*s),462.,8.4,.0)
  w.box(w.pt(HUB,8.63,6.*s),Vector3(462.,.53,12.),PEARL,w.PANEL)
  w.strip(w.pt(HUB,8.22,4.*s),Vector3(461.,.13,.33),"fff4db",1.88)
  w.box(w.pt(HUB,.011,4.*s),Vector3(462.,.018,.43),INK,w.PANEL)
  w.box(w.pt(HUB,.014,4.33*s),Vector3(462.,.018,.071),"b6884e",w.METAL)
  for j in range(-14,15):
   var p=w.pt(HUB+j*16.,.0,s*11.63)
   w.rod(p,p+Vector3.UP*8.42,.18,INK)
   w.rod(p+Vector3.UP*4.8,p+Vector3(0.,8.38,-4.*s),.197,TIMBER)
   if j%2==0:
    w.lamp(p+Vector3(0,6.7,-6.*s),"fff1cc",2.,15.)
    w.seats(p-Vector3.BACK*s*2.33,7,PI if s>0 else .0,"386671")
  for j in [15.,91.,167.,216.]:
   w.way(w.pt(HUB+s*j,4.45,.0),-s*PI*.5,"↑   "+("305 – 328" if s<0 else "329 – 352"),"T2    /    Satellite gates")
   w.way(w.pt(HUB+s*(j+.25),4.45,.0),s*PI*.5,"旅客捷運系統   ↑","APM    /    Terminal 1 & 2")
 # Window bays alternate planted seating and flight displays.
 for s in [-1.,1.]:
  for j in range(-13,14,2):
   var p=w.pt(HUB+j*16.,.0,s*9.24)
   w.block(p+Vector3.UP*.29,Vector3(6.22,.58,1.91),INK,w.PANEL)
   w.box(p+Vector3.UP*.61,Vector3(6.36,.095,2.06),TIMBER,w.WOOD)
   w.box(p+Vector3.UP*.67,Vector3(5.52,.074,1.12),"494537",w.PANEL)
   w.strip(p+Vector3(0.,.56,-s*.966),Vector3(6.05,.044,.037),"ffe5b1",1.4)
   for k in range(-2,3):w.plant(p+Vector3(k*1.05,.704,.0),2.74 if k==0 else 1.25,"524938")
   if j in [-11,-3,3,11]:
    var d=p+Vector3(0.,1.97,-s*2.02)
    w.block(d,Vector3(5.33,2.64,.32),INK,w.METAL)
    for dx in [-1.9,1.9]:w.post(d+Vector3(dx,-1.64,0.),.113,.66,w.INOX)
    if w.hall.boards:w.hall.boards.place(d-Vector3.BACK*.176*s,PI if s>0 else .0,5.12,2.48)
 for x in WINGS:
  w.floorplate(x-19.,x+19.,o.z-338.,o.z+338.,o.y,"b9bcb3",false)
  roof(w,x,o.y,false)
  for s in [-1.,1.]:
   w.glass(w.pt(x,.0,338.*s),38.,10.,.0)
   w.box(w.pt(x+3.3*s,.013,0.),Vector3(.31,.018,675.),INK,w.PANEL)
   w.box(w.pt(x+3.61*s,.013,0.),Vector3(.083,.019,675.),"b98f58",w.METAL)
   var edge=x+s*19.
   var inner=absf(edge-HUB)<250.
   var lo=-338.
   var base=(305 if x<HUB else 329)+(0 if s<0. else 12)
   for i in 12:
    var n=base+i
    var z=bay(n)
    var port=z+s*4.75
    if i==6 and inner:
     w.glass(w.pt(edge,.0,(lo-12.)*.5),-12.-lo,10.,PI*.5)
     w.box(w.pt(edge,9.24,.0),Vector3(.25,1.57,24.),INK,w.METAL)
     lo=12.
    w.glass(w.pt(edge,.0,(lo+port-1.65)*.5),port-1.65-lo,10.,PI*.5)
    piers.mouth(w,w.pt(edge,.0,port),Vector3.RIGHT*s,str(n),10.)
    lo=port+1.65
    w.gate(n,x+s*10.,z,-s*PI*.5,false)
    for dz in [-16.,16.]:
     for row in [-1.,1.]:
      w.seats(w.pt(x+s*10.,.0,z+dz+row*.86),7,.0 if row>0. else PI,"23605e" if x<HUB else "945531")
     w.lamp(w.pt(x+s*7.,6.8,z+dz),"fff2d6",2.33,14.)
    w.lamp(w.pt(x+s*7.,7.8,z),"fff2d6",2.1,16.)
   w.glass(w.pt(edge,.0,(lo+338.)*.5),338.-lo,10.,PI*.5)
   var n0=(305 if x<HUB else 329)+(6 if s>0 else 0)
   for j in [32.,84.,136.,188.,240.,292.]:
    for k in [-1.,1.]:
     var p=w.pt(x+k*13.5,.0,j*s)
     w.block(p+Vector3.UP*.317,Vector3(4.9,.634,1.39),INK,w.PANEL)
     w.box(p+Vector3.UP*.66,Vector3(5.,.088,1.5),TIMBER,w.WOOD)
     for dx in [-1.31,.0,1.31]:w.plant(p+Vector3(dx,.704,0.),2.17 if dx==.0 else 1.24,"555650")
   for j in [20.,101.,205.,284.]:
    w.way(w.pt(x,4.6,j*s),PI if s>0 else .0,"%d – %d    ↑    %d – %d"%[n0,n0+5,n0+12,n0+17],"T2    /    Boarding gates")
    w.way(w.pt(x,4.6,(j+.26)*s),.0 if s>0 else PI,"旅客捷運系統    ↑","APM    /    Connections")

func field_build(w):
 var rows={}
 for r in w.schedule:
  if has_gate(int(r[4])):rows[r[4]]=r
 w.lane(Vector3(2205.,0.,-500.),Vector3(3180.,0.,-500.))
 for x in WINGS:
  roof(w,x,LEVEL,true)
  var base=Vector3(x,0.,0.)
  w.box(base-Vector3.UP*.091,Vector3(335.,.26,832.),"828483",w.PANEL)
  w.box(base+Vector3.UP*4.25,Vector3(38.,8.5,676.),"67767c",w.PANEL)
  w.box(base+Vector3.UP*13.4,Vector3(38.4,10.,676.),"386272",w.METAL)
  w.field.equipment(w.field.apron_objects,Transform3D(Basis.IDENTITY,base),Vector3(38.,19.,676.))
  for s in [-1.,1.]:
   var road=x+104.*s
   w.lane(Vector3(road,.061,-500.),Vector3(road,.061,462.))
   w.box(Vector3(x+s*140.,.053,.0),Vector3(.185,.011,827.),GOLD,w.PANEL)
   var n=(305 if x<HUB else 329)+(0 if s<0 else 12)
   w.panel(Vector3(road,5.,-377.),9.,"T2   %d – %d"%[n,n+11],"Satellite    /    Stands",PI,GOLD,1.89,INK)
   for k in [-1.,1.]:w.post(Vector3(road+5.*k,2.55,-377.),.134,5.1,PEARL)
   for y in [2.5,7.9,8.8,11.1,15.8,18.1]:
    w.box(Vector3(x+19.24*s,y,.0),Vector3(.43,.18,676.),PEARL,w.METAL)
   for j in range(-84,85):
    w.box(Vector3(x+19.27*s,13.42,j*4.),Vector3(.21,9.93,.129),"a7c3c8",w.METAL)
   for j in 12:stand(w,rows[str(n+j)],n+j)
 w.box(Vector3(HUB,12.73,.0),Vector3(462.,8.92,24.),"477787",w.METAL)
 for y in [8.5,17.3]:w.box(Vector3(HUB,y,.0),Vector3(462.,.57,25.),PEARL,w.PANEL)
 for j in range(-14,15):
  for s in [-1.,1.]:
   var p=Vector3(HUB+j*16.,.0,s*12.)
   w.box(p+Vector3.UP*12.83,Vector3(.42,8.93,.58),PEARL,w.METAL)
   if j%2==0 and abs(j)!=4:
    w.post(p+Vector3.UP*4.19,.61,8.38,INK)
    w.field.equipment(w.field.apron_objects,Transform3D(Basis.IDENTITY,p),Vector3(1.3,8.42,1.3))
 for s in [-1.,1.]:
  w.panel(Vector3(HUB,12.8,s*12.55),36.,"二號客運大樓   •   T2","SATELLITE    /    305 – 352",.0 if s>0 else PI,GOLD,5.41,INK)

func stand(w,row,n):
 var s=side(n)
 var x=cx(n)
 var z=bay(n)
 var tf=Transform3D(Basis(Vector3.UP,s*PI*.5),Vector3(x+37.*s,LEVEL-14.262,z+s*4.75))
 var m=w.fleet.model_id(row)
 var jet=w.field.plane(w.fleet.KEYS[m],w.fleet.carrier(row))
 jet.transform=w.fleet.stand(tf,m)
 jet.name="T2_"+str(n)
 w.fleet.repaint(jet,row)
 w.fleet.sleeve(jet,tf,m)
 w.contact[str(n)]=jet
 var bridge=Vector3(x+28.*s,LEVEL,z+4.75*s)
 w.box(bridge+Vector3.UP*1.43,Vector3(18.,2.94,3.33),"426170",w.METAL)
 for y in [-.1,2.9]:w.box(bridge+Vector3.UP*y,Vector3(18.21,.28,3.57),PEARL,w.PANEL)
 var leg=Vector3(x+34.*s,0.,bridge.z)
 w.post(leg+Vector3.UP*4.18,.54,8.36,"6b7579")
 w.field.equipment(w.field.apron_objects,Transform3D(Basis.IDENTITY,leg),Vector3(1.16,8.37,1.16))
 w.field.equipment(w.field.apron_objects,jet.transform.translated_local(Vector3(0,1.53,21.)),Vector3(3.8,3.96,39.))
 w.panel(Vector3(x+19.92*s,13.7,z),6.,str(n),"T2   /   SAT",s*PI*.5,GOLD,3.56,INK)
 w.box(Vector3(x+86.*s,.055,z),Vector3(108.,.018,.19),GOLD,w.PANEL)
 for k in [-1.,1.]:w.box(Vector3(x+61.*s,.054,z+k*22.),Vector3(62.,.018,.18),"f1e7d9",w.PANEL)

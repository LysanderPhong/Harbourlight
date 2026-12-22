extends RefCounted

# Fictional completed pier. Local coords relative to T2 departures / MID.
const FLIGHTS={"UO 522":"301","UO 598":"302","UO 716":"303","UO 822":"304"}
const BAY=[115.,200.,285.,370.]
const INK="123948"
const GOLD="ffce71"
const TIMBER="ae7746"
const CENTER=-296.5

static func timetable():
 var rows=JSON.parse_string(FileAccess.get_file_as_string("res://world/hkg_departures.hkd"))
 for row in rows:
  if FLIGHTS.has(row[1]):row[4]=FLIGHTS[row[1]]
 # Redistribute narrowbody departures, leaving every existing gate served.
 var count={}
 for r in rows:count[r[4]]=count.get(r[4],0)+1
 var next=305
 for r in rows:
  if next>352:break
  if not r[1].left(2) in ["UO","HB","HX"] or r[1] in ["UO 616","HX 606"]:continue
  if int(r[4])<201 or int(r[4])>227 or count[r[4]]<=1:continue
  count[r[4]]-=1
  r[4]=str(next)
  next+=1
 return rows

func build(w):
 var piers=preload("res://scripts/hkia_t1/piers.gd").new()
 w.floorplate(-316.,-277.,w.origin.z+72.,w.origin.z+400.,w.origin.y,"b2b4ad",false)
 w.glass(w.pt(-316.,0.,236.),328.,10.4,PI*.5)
 w.glass(w.pt(CENTER,0.,400.),39.,10.4,0.)
 w.glass(w.pt(-304.,0.,72.),24.,10.4,.0)
 vault(w)
 threshold(w)
 constellation(w,true)
 # A flight information island marks the bend, clear of through traffic.
 var f=w.pt(-305.,2.55,83.)
 w.block(f,Vector3(.34,4.36,8.8),INK,w.METAL)
 for dz in [-4.,4.]:w.post(f+Vector3(0.,-2.36,dz),.14,.39,w.INOX)
 if w.hall.boards:w.hall.boards.place(f+Vector3.RIGHT*.187,PI*.5,8.62,4.1)

 for x in [-301.,-292.]:
  w.box(w.pt(x,.014,242.),Vector3(.32,.018,316.),INK,w.PANEL)
  w.box(w.pt(x+.25,.014,242.),Vector3(.062,.018,316.),"c49752",w.METAL)
 var lo=72.
 for i in 4:
  var z=BAY[i]
  var port=z+4.75
  w.gate(301+i,-286.,z,-PI*.5)
  w.glass(w.pt(-277.,0.,(lo+port-1.65)*.5),port-1.65-lo,10.4,PI*.5)
  piers.mouth(w,w.pt(-277.,0.,port),Vector3.RIGHT,str(301+i),10.4)
  lo=port+1.65
  lounge(w,i,z)
  apron_details(w,z)
 w.glass(w.pt(-277.,0.,(lo+400.)*.5),400.-lo,10.4,PI*.5)
 w.way(w.pt(-306.,4.8,1.),-PI*.5,"301 – 304  ↗    305 – 352  ↖","T2 Gates    /    Satellite via APM")
 w.way(w.pt(-284.,4.15,21.),PI,"登機閘    301 – 304    ↑","Gates     /    Terminal 2")
 w.way(w.pt(-284.,4.15,68.),PI,"客運廊   301 – 304   ↑","T2 Concourse")
 w.panel(w.pt(-284.,4.15,68.16),7.33,"↑   轉機     •     捷運","Transfers    /    Automated People Mover",.0,GOLD,1.36,INK)
 for i in 4:
  var z=BAY[i]-16.
  var sign0=w.pt(CENTER,4.4,z)
  w.panel(sign0,7.2,"←    "+str(301+i)+"     登機閘","Boarding      /      Gate "+str(301+i),PI,GOLD,1.34,INK)
  w.panel(sign0+Vector3.BACK*.21,7.2,"轉機    •    捷運    ↑","Transfers    /    APM",0.,GOLD,1.34,INK)
  for x in [-2.9,2.9]:w.rod(sign0+Vector3(x,.6,.1),w.pt(CENTER+x,14.,z+.1),.033,w.INOX)

# Suspended folded metal ribbons. Each rib hangs from the actual roof curve.
# T1 and T2 have distinct profiles, pitches and finishes.
func constellation(w,two):
 var count=28 if two else 23
 for i in count:
  var u=float(i)/(count-1)
  var x=(-376. if two else 54.)+u*(42. if two else 37.)
  var wave=TAU*u
  var breadth=2.3+1.83*pow(sin(wave+.38),2)
  for s in [-1.,1.]:
   var roll=.48*sin(wave*1.5)+s*(.28+.21*cos(wave*2.))
   var z=1.32*sin(wave)+s*(.24+.5*breadth*cos(roll))
   var y=(9.4 if two else 11.25)+1.73*sin(wave*1.5)+.5*breadth*s*sin(roll)
   var pos=w.pt(x,y,z)
   var ax=Basis(Vector3.RIGHT,-roll)
   var tone=("c59456" if two else "588d99") if i%4 else "e3c497"
   w.part(0,pos,Vector3(.84,.167,breadth),ax,tone,w.METAL,.22)
   w.part(0,pos+ax*Vector3(-.41,-.085,.0),Vector3(.044,.055,breadth),ax,"ffdda3",w.PANEL,2.35)
   var cable=pos+ax*Vector3(.0,.0,breadth*s*.33)
   w.rod(cable,Vector3(cable.x,w.origin.y+w.ceiling(cable.z-w.origin.z,two),cable.z),.012,w.INOX)
  if i%8==3:w.lamp(w.pt(x,7.25,.0),"ffebc8",1.45,9.)
 if two:
  w.way(w.pt(-332.,4.61,0.),-PI*.5,"離港   ↑    301 – 304","Departures    /    T2 Gates")
  for d in [-1.,1.]:
   w.box(w.pt(-355.,.013,d*2.56),Vector3(54.,.019,.18),INK,w.PANEL)
   w.box(w.pt(-355.,.013,d*2.73),Vector3(54.,.019,.061),"c89954",w.METAL)
   for k in 3:
    var row=w.pt(-399.,.0,d*(14.+k*12.))
    for n in [-2,0,2]:w.person(["yan","ho","lei"][k],row+Vector3(-2.,0.,.626*n),-PI*.5,true)

func apron_details(w,z):
 # Indoor airside datum is 8.58 m beneath the departure level.
 var ground=-14.262-w.origin.y
 w.box(w.pt(-296.5,ground*.5,z),Vector3(38.75,-ground-.16,84.99),"808987",w.PANEL)
 for dz in [-28.,28.]:
  w.box(w.pt(-230.,ground+.049,z+dz),Vector3(78.,.022,.21),"e4e1cf",w.PANEL)
  w.box(w.pt(-230.,ground+.049,z+dz-.34),Vector3(78.,.022,.23),"ab493b",w.PANEL)
 for dx in [-269.,-261.]:
  w.post(w.pt(dx,ground*.5,z+4.75),.31,-ground-.11,"72787c")
  w.post(w.pt(dx,ground+.45,z+4.75),.52,.9,"edb539")
 w.box(w.pt(-208.,ground+.052,z-.41),Vector3(84.,.018,.24),"efbb32",w.PANEL)
 for i in 4:w.box(w.pt(-247.+i*2.,ground+.052,z-.41),Vector3(.28,.018,3.4),"efbb32",w.PANEL)
 for side in [-1.,1.]:
  for k in 3:
   var at=w.pt(-235.+k*3.54,ground,z+side*22.)
   w.box(at+Vector3.UP*.52,Vector3(3.,.23,1.9),INK,w.METAL)
   w.box(at+Vector3.UP*1.42,Vector3(2.75,1.57,1.74),"bdc6c7",w.METAL)
   w.box(at+Vector3.UP*1.52,Vector3(2.78,.29,1.8),"3b6270",w.PANEL)
   if k<2:w.box(at+Vector3(1.76,.49,0.),Vector3(.6,.105,.124),w.INOX,w.METAL)
   for dx in [-1.,1.]:
    for dz in [-.81,.81]:
     w.part(1,at+Vector3(dx,.26,dz),Vector3(.53,.24,.53),Basis(Vector3.RIGHT,PI*.5),"262827",w.BASIC,.0)

# Woven soffit carried through the junction. It drops from the check-in
# roof to a narrow throat before following the sloping pier roof.
func threshold(w):
 for i in 14:
  var u=(i+.5)/14.
  var dx=lerpf(5.,19.5,u)
  var h=14.2-3.8*pow(dx/19.5,2)
  var crest=12.21+.53*sin(u*PI)
  w.box(w.pt(CENTER+dx,(h+14.31)*.5,72.),Vector3(1.04,14.51-h,.14),"96b8c7",w.GLASS)
  var prev=w.pt(-291.3+13.1*u,16.67,51.)
  for j in range(1,23):
   var v=j/22.
   var z=51.+v*43.
   var x=-291.3+13.1*u-(1.-u)*9.1*smoothstep(.49,1.,v)
   var at_main=lerpf(16.67,crest, smoothstep(.0,.41,v))
   var top=13.44-3.8*pow((x-CENTER)/19.5,2)
   var y=lerpf(at_main,top,smoothstep(.25,.74,v))-.86*pow(sin(v*PI),2)
   var at=w.pt(x,y,z)
   var tone="d8a467" if i%3 else "a06c3e"
   w.beam(prev,at,.225,.345,tone,w.WOOD)
   if i in [1,5,9,12]:w.beam(prev-Vector3.UP*.185,at-Vector3.UP*.185,.079,.031,"ffe7b8",w.PANEL,2.05)
   if j in [3,8,12,17,21]:
    var soffit=w.ceiling(z,true) if z<72. else top+.93
    w.rod(at,Vector3(at.x,w.origin.y+soffit,at.z),.017,w.INOX)
   prev=at
 for j in [57.,71.,87.]:w.lamp(w.pt(-285.,7.5,j),"ffedcf",1.88,12.)
 # Carry the carpet and its brass edge around the turn beneath the canopy.
 for s in [-1.,1.]:
  var prior=w.pt(-284.3+3.24*s,.01,20.)
  for j in range(1,27):
   var z=20.+j*2.43
   var next=w.pt(-284.3+3.24*s-(8. if s<0 else 4.7)*smoothstep(67.,94.,z),.01,z)
   w.beam(prior,next,.124,.015,"a08152",w.METAL)
   prior=next

func vault(w):
 # Shallow, faceted barrel vault with clerestory and glulam ribs.
 for i in 16:
  var dx=(i-7.5)*39./16.
  var slope=-7.6*dx/(19.5*19.5)
  var rise=14.2-3.8*pow(dx/19.5,2)
  var ax=Basis(Vector3.BACK,atan(slope))
  var span=39./16.*sqrt(1.+slope*slope)+.03
  var top=w.pt(CENTER+dx,rise,236.)
  w.part(0,top,Vector3(span,.18,328.),ax,"b7d9e3" if i in [7,8] else "ede7d8",w.GLASS if i in [7,8] else w.PANEL,.0)
  for end in [72.,400.]:
   w.box(w.pt(CENTER+dx,(10.33+rise)*.5,end),Vector3(2.44,rise-10.19,.119),"92b8cb",w.GLASS)
  for j in 33:
   var at=top+Vector3(0,-.33,(j-16)*10.23)
   w.part(0,at,Vector3(span,.57,.25),ax,TIMBER,w.WOOD,.0)
   w.part(0,at-Vector3.UP*.31,Vector3(span,.06,.28),ax,"795030",w.WOOD,.0)
  if i in [5,10,2,13]:w.strip(top-Vector3.UP*.69,Vector3(.12,.053,327.9),"ffe5af",1.82)
 for j in 16:
  var z=82.55+20.46*j
  for side in [-1.,1.]:
   var base=w.pt(CENTER+18.68*side,0,z)
   w.rod(base,base+Vector3.UP*6.3,.22,INK)
   for k in [-1.,1.]:w.rod(base+Vector3.UP*5.7,base+Vector3(-4.4*side,11.67,10.23*k),.139,TIMBER,w.WOOD)
  w.lamp(w.pt(CENTER,8.3,z),"fff5dd",2.5,16.)

func lounge(w,i,z):
 var at=w.pt(-313.,.0,z)
 w.shop(at,PI*.5,i)
 for side in [-1.,1.]:
  var grove=w.pt(-285.,.0,z+side*21.)
  w.block(grove+Vector3.UP*.32,Vector3(6.1,.64,2.34),"797568",w.MARBLE)
  w.box(grove+Vector3.UP*.67,Vector3(6.26,.1,2.49),TIMBER,w.WOOD)
  for n in 5:w.plant(grove+Vector3((n-2)*1.08,.72,.0),2.87 if n==2 else 1.41,"464c47")
  for row in 2:
   var seats=w.pt(-306.+row*1.1,0,z+side*12.)
   var yaw=PI*.5 if row else -PI*.5
   w.seats(seats,9,yaw,"276262" if row else "a4613b",true)
   for n in [-3,0,2]:
    w.person(["wan","lei","cho","ho"][posmod(n+row+i,4)],seats+Vector3.BACK*n*.694,yaw,true)
  for row in 3:
   if row==2 and (301+i)%5==1 and side<0.:continue
   var seat=w.pt(-287.62-row*1.711,0,z+side*9.)
   w.person(["yan","lin","chi"][row],seat+Vector3.BACK*(row-1)*1.252,-PI*.5,true)
   w.person(["ho","wan","lei"][row],seat-Vector3.BACK*side*1.878,-PI*.5,true)
 w.person("wai",w.pt(-284.79,0,z),-PI*.5)
 w.lamp(w.pt(-307.,5.2,z),"ffda91",2.1,9.)

static func flows(journeys):
 journeys.append(["pierSpine",false,[[-390.,-1.64],[-325.,-1.64],[-325.,1.64],[-390.,1.64]],17,[[6,6]]])
 for i in 4:
  var z=BAY[i]
  journeys.append(["pierLounge",false,[[-298.,z-25.],[-298.,z+24.],[-294.5,z+24.],[-294.5,z-25.]],11,[[5,5]]])
  journeys.append(["pierQueue",false,[[-293.5,z-2.15],[-287.5,z-2.15],[-287.5,z-.97],[-293.5,z-.97]],5,[[5,5]]])
 for side in [-1.,1.]:
  journeys.append(["pierScreen",false,[[-330.,side*10.77],[-310.,side*10.77],[-310.,side*6.47],[-330.,side*6.47]],9,[[4,4]]])
 journeys.append(["pierT2Walk",false,[[-286.,2.],[-286.,78.],[-298.,90.],[-295.,90.],[-283.,78.],[-283.,2.]],22,[[6,6]]])

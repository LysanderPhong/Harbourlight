extends RefCounted
const Envelope=preload("res://scripts/hkia_t1/t2_envelope.gd")

# The exterior T2 facade faces east. Rotate the entire indoor pier as one
# unit about the south end of the existing terminal, keeping the 85 m bays.
const Pier=preload("res://scripts/hkia_t1/t2_concourse.gd")
const WALL=-508.
const LEVEL=8.58
const NAVY="133a50"
const SAND="cda16b"
const SILVER="dce3e2"
const GOLD="ffc137"
const PAVING="898a84"
const RUN=-622.

static func bay_z(i):return -65.-Pier.BAY[i]
static func portal(i):
 return Transform3D(Basis(Vector3.UP,-PI*.5),Vector3(WALL-18.,LEVEL-14.262,bay_z(i)-4.75))

# Remove only the four old tower/utility footprints underneath the new
# building apron. Keep the original hall, tower on the east and perimeter.
static func clear_lots(arr):
 var pts=arr[Mesh.ARRAY_VERTEX]
 var indices=arr[Mesh.ARRAY_INDEX]
 var keep=PackedInt32Array()
 var inv=Basis(Vector3.UP,-2.80822572).inverse()
 for i in range(0,indices.size(),3):
  var p=inv*(pts[indices[i]]-Vector3(-24378.035,3.697,-2173.425))
  if p.x> -584. and p.x< -469. and p.z> -462. and p.z< -300.:continue
  keep.append(indices[i])
  keep.append(indices[i+1])
  keep.append(indices[i+2])
 arr[Mesh.ARRAY_INDEX]=keep

func barrier(w,p,size):
 w.field.equipment(w.field.apron_objects,Transform3D(Basis.IDENTITY,p),size)

func install(w):
 # North cross street and south service loop meet the existing T2 road.
 w.box(Vector3(-534.,-.106,-327.),Vector3(224.,.299,379.),PAVING,w.PANEL)
 for i in 14:
  w.box(Vector3(-637.+16.*i,.048,-325.),Vector3(.039,.005,372.),"55575a")
 for i in 23:
  w.box(Vector3(-533.,.048,-145.-16.*i),Vector3(220.,.005,.039),"55575a")
 for v in [[-356.,-411.,-356.,-489.],[-356.,-489.,-596.,-489.],[-596.,-489.,-596.,-158.],[-596.,-158.,-515.5,-158.]]:
  var a=Vector3(v[0],.066,v[1])
  var b=Vector3(v[2],.066,v[3])
  w.lane(a,b)
 # End the lane four metres short of the pier wall with a stop bar.
 w.box(Vector3(-512.6,.098,-158.),Vector3(.32,.012,7.86),"f9f6e7",w.PANEL)
 for x in [-596.,-356.]:
  w.panel(Vector3(x,4.89,-473.),8.8,"登機閘   301 – 304    "+("→" if x< -400. else "←"),"T2    /    Aircraft stands",0.,GOLD,1.48,NAVY)
  for side in [-1.,1.]:
   var foot=Vector3(x+side*5.4,0.,-473.)
   w.post(foot+Vector3.UP*2.46,.131,4.92,w.SILVER)
   w.box(foot+Vector3(-side*.61,4.85,0),Vector3(1.31,.19,.2),w.SILVER,w.METAL)
   barrier(w,foot,Vector3(.29,4.92,.29))
 shell(w)
 apron_lights(w)
 for i in 4:stand(w,i)
 for i in 39:
  w.box(Vector3(RUN,.055,-160.-8.*i),Vector3(.19,.012,7.97),GOLD,w.PANEL)
 for x in [-635.,-610.]:
  for i in 41:w.box(Vector3(x,.057,-160.-8.*i),Vector3(.158,.012,3.7),"eee8d4",w.PANEL)
 # Taxi pavement continues from the end of the apron to the surveyed grid.
 w.box(Vector3(-398.,-.069,-529.),Vector3(488.,.216,47.),"797c7c",w.PANEL)
 for j in 40:
  w.box(Vector3(-630.+12.*j,.05,-550.),Vector3(11.55,.016,.2),"e8e3d1",w.PANEL)

func apron_lights(w):
 for i in 3:
  var z=bay_z(i)-42.5
  var base=Vector3(-529.,0.,z)
  w.post(base+Vector3.UP*11.5,.209,23.,w.SILVER)
  w.post(base+Vector3.UP*.53,.7,1.06,GOLD)
  w.box(base+Vector3.UP*22.61,Vector3(.96,1.28,4.48),NAVY,w.METAL)
  for k in 5:
   var light=base+Vector3(-.56,22.63,(k-2)*.85)
   w.part(0,light,Vector3(.14,1.08,.69),Basis(Vector3.BACK,.43),"fff1c9",w.PANEL,1.47)
  barrier(w,base,Vector3(1.39,23.,1.39))
  for s in [-1.,1.]:
   var door=Vector3(WALL-.09,2.32,z+s*7.45)
   w.box(door,Vector3(.22,4.58,6.73),NAVY,w.PANEL)
   for j in 16:w.box(door+Vector3(-.164,(j-7.5)*.264,0),Vector3(.09,.23,6.37),"a9b3b6",w.METAL)
   w.box(door+Vector3(-1.24,2.53,0),Vector3(3.46,.176,7.4),SILVER,w.METAL)
   w.strip(door+Vector3(-1.76,2.416,0),Vector3(.191,.058,6.4),"fff3ce",1.26)
   for k in [-1.,1.]:
    var post=door+Vector3(-1.,-1.74,3.33*k)
    w.post(post,.15,1.16,GOLD)
    w.post(post+Vector3.UP*.24,.155,.245,NAVY)
  for j in 10:
   var at=Vector3(-520.-j*1.97,.065,z)
   w.box(at,Vector3(.23,.013,7.65),"eee8dc",w.PANEL,-.611)
 for j in 12:
  w.box(Vector3(-632.,.06,-149.-29.*j),Vector3(1.1,.034,.97),NAVY,w.PANEL)
  w.strip(Vector3(-632.,.14,-149.-29.*j),Vector3(.36,.18,.36),"58ade7",1.77)

func shell(w):
 var mid=Vector3(-488.5,0.,-301.)
 barrier(w,mid,Vector3(39.,18.98,328.))
 Envelope.new().skin(w,mid+Vector3.UP*LEVEL,Envelope.PIER,19.5,164.,85.)
 Envelope.new().skin(w,Vector3(-566.,0.,29.),Envelope.HALL,105.4,166.7,111.)
 Envelope.new().entrance(w)
 for side in [-1.,1.]:
  var yaw=side*PI*.5
  var p=mid+Vector3(side*20.7,14.1,0.)
  w.box(p,Vector3(.5,5.36,28.),NAVY,w.METAL)
  w.text3("香港國際機場    T2",p+Vector3(side*.28,.68,0.),2.34,"ffe6a6",yaw,25.52)
  w.text3("HONG KONG INTERNATIONAL AIRPORT",p+Vector3(side*.28,-1.27,0.),.82,"fff9ed",yaw,25.5)

func stand(w,i):
 var z=bay_z(i)
 var code=str(301+i)
 var row=w.schedule.filter(func(r):return r[4]==code)[0]
 var tf=portal(i)
 var model=w.fleet.model_id(row)
 var jet=w.field.plane(w.fleet.KEYS[model],w.fleet.carrier(row))
 jet.transform=w.fleet.stand(tf,model)
 jet.name="T2_"+code
 w.fleet.repaint(jet,row)
 w.fleet.sleeve(jet,tf,model)
 w.contact[code]=jet
 var bridge=Vector3(WALL-9.,LEVEL,z-4.75)
 w.box(bridge+Vector3.UP*1.39,Vector3(18.,2.93,3.28),"436070",w.METAL)
 for y in [-.11,2.86]:w.box(bridge+Vector3.UP*y,Vector3(18.26,.28,3.58),SILVER,w.PANEL)
 for side in [-1.,1.]:
  w.strip(bridge+Vector3(0.,.34,1.664*side),Vector3(18.,.13,.051),SAND,1.3)
  for k in 8:w.box(bridge+Vector3(-8.75+k*2.5,1.41,1.67*side),Vector3(.113,2.77,.12),SILVER,w.METAL)
 for x in [-512.,-524.]:
  var pos=Vector3(x,0.,z-4.75)
  w.post(pos+Vector3.UP*4.18,.43,8.36,"6b7276")
  w.post(pos+Vector3.UP*.65,.66,1.3,GOLD)
  barrier(w,pos,Vector3(1.28,8.37,1.28))
 w.panel(Vector3(WALL-1.32,13.8,z+2.),6.1,code,"T2    /    HK Express",-PI*.5,GOLD,3.55,NAVY)
 for s in [-1.,1.]:
  w.panel(bridge+Vector3(-2.4,1.38,1.83*s),4.11,code,"TERMINAL 2",0. if s>0. else PI,GOLD,2.16,NAVY)
 w.box(Vector3(-518.,.06,z+6.),Vector3(9.,.015,3.65),NAVY,w.PANEL)
 for j in 5:w.box(Vector3(-515.+j*1.48,.063,z+10.),Vector3(.37,.014,4.2),"e4e3d8",w.PANEL)
 w.box(Vector3(-578.,.058,z+.41),Vector3(88.,.013,.215),GOLD)
 for j in 4:w.box(Vector3(-538.-j*2.,.058,z+.41),Vector3(.242,.014,3.24),GOLD)
 for side in [-1.,1.]:
  for dz in [27.,27.39]:w.box(Vector3(-550.,.06,z+side*dz),Vector3(81.,.012,.206),"f4f4e7" if dz==27. else "c54633")
  var dx=4.85*side
  w.field.equipment(w.field.apron_objects,jet.transform.translated_local(Vector3(dx,.5,17.)),Vector3(2.8,3.,4.9))
  # Stand 301 borders the service road. Park the cart beyond its footway.
  var car=Vector3(-552.,.06,-148.5 if i==0 and side>0. else z+side*22.)
  var key="tractor" if side<0. else "carriage"
  w.field.bank.instance("gse_"+key,w.field,car,-PI*.5,Vector3.ONE,2)
  barrier(w,car,Vector3(3.52,1.71,1.91))
 w.field.equipment(w.field.apron_objects,jet.transform.translated_local(Vector3(0,1.53,21.)),Vector3(3.8,3.96,39.))

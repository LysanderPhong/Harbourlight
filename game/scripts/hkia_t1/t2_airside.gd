extends RefCounted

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
 for v in [[-356.,-411.,-356.,-489.],[-356.,-489.,-596.,-489.],[-596.,-489.,-596.,-158.],[-596.,-158.,-508.,-158.]]:
  var a=Vector3(v[0],.066,v[1])
  var b=Vector3(v[2],.066,v[3])
  w.lane(a,b)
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
 w.box(mid+Vector3.UP*4.22,Vector3(39.,8.45,328.),"717577",w.PANEL)
 w.box(mid+Vector3.UP*13.75,Vector3(38.65,10.7,327.91),"385964",w.METAL)
 for s in [-1.,1.]:
  var base=mid+Vector3(19.5*s,0.,0.)
  for j in 82:
   var p=base+Vector3(0,0,4.*j-162.)
   w.box(p+Vector3(0.,13.74,0.),Vector3(.14,10.27,3.92),"7396a2" if j%3 else "638591",w.GLASS)
   w.box(p+Vector3(.1*s,13.7,1.96),Vector3(.31,10.54,.135),SILVER,w.METAL)
   if j%4==0:
    w.box(p+Vector3(.29*s,4.12,0.),Vector3(.69,8.24,.74),SILVER,w.PANEL)
    for side in [-1.,1.]:w.beam(p+Vector3(.32*s,9.,0.),p+Vector3(.32*s,18.7,5.21*side),.182,.19,SILVER,w.METAL)
  for y in [8.3,10.3,13.,16.,18.9]:
   w.box(base+Vector3(.18*s,y,0.),Vector3(.46,.16,328.),NAVY,w.METAL)
  w.box(base+Vector3(.45*s,8.37,0.),Vector3(1.65,.54,328.),SILVER,w.METAL)
  w.strip(base+Vector3(.69*s,18.71,0.),Vector3(.08,.129,328.),"ffe2a9",1.9)
 for i in 16:
  var dx=(i-7.5)*39./16.
  var rise=LEVEL+14.2-3.8*pow(dx/19.5,2)
  var tilt=atan(-7.6*dx/(19.5*19.5))
  var top=mid+Vector3(dx,rise,0.)
  var ax=Basis(Vector3.BACK,tilt)
  w.part(0,top,Vector3(2.49/cos(tilt),.41,329.),ax,"568599" if i in [7,8] else "e1dfd7",w.METAL,.0)
  w.box(Vector3(top.x,8.36+(rise-8.36)*.5,-465.),Vector3(2.45,rise-8.36,.26),"386071",w.METAL)
  for j in 33:
   w.part(0,top+Vector3(0,.27,(j-16)*10.23),Vector3(2.48/cos(tilt),.228,.242),ax,SILVER,w.METAL,.0)
 for j in 2:
  w.box(mid+Vector3((2*j-1)*20.2,18.97,0.),Vector3(1.94,.39,329.),SILVER,w.METAL)
 # Curved entrance collar overlaps the existing hall at the south eave.
 for i in 13:
  var v=i/12.
  w.box(Vector3(-488.5,22.98+v*3.96,-158.+v*22.),Vector3(40.5+v*7.,.5,2.03),SILVER,w.METAL)
  for s in [-1.,1.]:
   var x=-488.5+s*(19.69+v*3.45)
   w.box(Vector3(x,20.88+v*2.,-158.+v*22.),Vector3(.57,4.21+v*4.,2.05),"628596",w.METAL)
 w.panel(Vector3(-488.5,14.25,-465.25),25.,"二號客運大樓    T2","HONG KONG    /    301 – 304",PI,GOLD,4.4,NAVY)
 for side in [-1.,1.]:
  var yaw=side*PI*.5
  w.panel(mid+Vector3(side*20.,14.4,0),26.,"香港國際機場     T2","HONG KONG INTERNATIONAL AIRPORT",yaw,GOLD,4.31,NAVY)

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
 w.panel(Vector3(WALL-.84,13.8,z+2.),6.1,code,"T2    /    HK Express",-PI*.5,GOLD,3.55,NAVY)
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
  var car=Vector3(-552.,.06,z+side*22.)
  var key="tractor" if side<0. else "carriage"
  w.field.bank.instance("gse_"+key,w.field,car,-PI*.5,Vector3.ONE,2)
  barrier(w,car,Vector3(3.52,1.71,1.91))
 w.field.equipment(w.field.apron_objects,jet.transform.translated_local(Vector3(0,1.53,21.)),Vector3(3.8,3.96,39.))

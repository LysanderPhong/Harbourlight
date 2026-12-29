extends RefCounted
# All positions are measured from the same MID datum as the terminal.
const SKY="94b7c7"
const MILK="e9e9e2"
const STEEL="647582"
const NAVY="112d52"
const SLOPE=.24
func branch_z(x):return 16.+maxf(0.,x-766.)*SLOPE
func fork(w):
 throat(w)
 for s in [-1.,1.]:arm(w,s)

func throat(w):
 var h=w.origin.y
 var mid=w.origin.z
 w.floorplate(754.,766.,mid-32.,mid+32.,h,"a6acad",false)
 w.box(w.pt(760.,10.42,0.),Vector3(12.,.21,64.),MILK,w.PANEL)
 w.way(w.pt(759.,4.5,0.),-PI*.5,"←  40 – 50       61 – 71  →","West Hall   /   Gates")

func arm(w,s):
 w.glass(w.pt(754.,0,s*18.),28.,10.4,PI*.5)
 w.glass(w.pt(760.,0,s*32.),12.,10.4,0.)
 var yaw=-atan(s*SLOPE)
 var ax=Basis(Vector3.UP,yaw)
 var start=w.pt(766.,0,s*16.)
 var length=488./cos(yaw)
 var width=32.*cos(yaw)
 var count=44
 # Overlap the throat slightly to seal the two skew mitres.
 for j in count:
  var centre=start+ax.x*(j+.5)*length/count
  var n=length/count
  w.box(centre-Vector3.UP*.216,Vector3(n+.009,.427,width+.012),"a6acad",w.FLOOR,yaw)
  for k in 8:
   var dx=(k-3.5)*width/8.
   var rise=2.42*(1.-pow(dx/(width*.5),2))
   var top=centre+ax.z*dx+Vector3.UP*(10.25+rise)
   var tilt=atan(2.*2.42*dx/pow(width*.5,2))
   w.part(0,top,Vector3(n+.015,.163,width/8./cos(tilt)+.051),ax*Basis(Vector3.RIGHT,tilt),"b9d4e0" if k in [3,4] else MILK,w.PANEL,.51 if k in [3,4] else .09)
   w.part(0,top+ax.x*(n*.5)-Vector3.UP*.17,Vector3(.189,.26,width/8./cos(tilt)+.072),ax*Basis(Vector3.RIGHT,tilt),STEEL,w.METAL,0.)
  w.strip(centre+Vector3.UP*12.14,Vector3(n-.18,.066,.17),"fff8e2",2.,yaw)
  var inner=centre-ax.z*s*width*.5
  w.glass(inner-ax.x*1.83 if j==0 else inner,n+3.68 if j==0 else n+.008,10.4,yaw)
  if j%4==2:
   w.lamp(centre+Vector3.UP*8.2,"fff2dd",2.64,16.)
   w.seats(centre-ax.z*s*12.,8,yaw if s>0 else yaw+PI,"4e787a")
 w.box(start-ax.x*1.5-Vector3.UP*.223,Vector3(5.,.426,width), "a6acad",w.FLOOR,yaw)
 w.box(start-ax.x*1.5+Vector3.UP*10.51,Vector3(5.,.19,width),MILK,w.PANEL,yaw)
 var edge=start+ax.z*s*width*.5
 var lo=0.
 for k in 11:
  if s<0 and k==1:continue
  var x=779.+44.*k
  var z=s*(branch_z(x)+6.)
  var id=40+k if s<0 else 61+k
  w.gate(id,x,z,yaw if s<0 else yaw+PI)
  var d=(w.pt(x,0,z)-edge).dot(ax.x)+4.65
  w.glass(edge+ax.x*((lo+d-1.65)*.5),d-1.65-lo,10.4,yaw)
  mouth(w,edge+ax.x*d,ax.z*s,str(id),10.4)
  lo=d+1.65
  if k%3==1:
   var sign0=w.pt(x,4.6,z-s*6.)
   w.way(sign0,yaw-PI*.5,"登機閘口   ↑","Gates   "+str(id)+" – "+str(50 if s<0 else 71))
   w.way(sign0+ax.x*.29,yaw+PI*.5,"↑   西大堂   •   捷運","West Hall    /    APM")
 w.glass(edge+ax.x*((lo+length)*.5),length-lo,10.4,yaw)
 w.glass(start+ax.x*length,width,10.4,yaw+PI*.5)
 w.box(start+ax.x*length+Vector3.UP*11.58,Vector3(.19,2.46,width),SKY,w.GLASS,yaw)
func along(w,x,z0,z1,height,side):
 var lo=z0
 var n=15 if w.kind=="mid" else 6
 for i in n:
  var z=(-329.+47.*i if n==15 else -360.+61.*i)+4.75
  var id=(201+i if side<0 else 230-i) if n==15 else (6-i if side<0 else 7+i)
  w.glass(w.pt(x,0.,(lo+z-1.65)*.5),z-1.65-lo,height,PI*.5)
  mouth(w,w.pt(x,0.,z),Vector3.RIGHT*side,str(id),height)
  lo=z+1.65
 w.glass(w.pt(x,0.,(lo+z1)*.5),z1-lo,height,PI*.5)
func mouth(w,at,axis,code,ht):
 var yaw=atan2(axis.x,axis.z)
 var side=Basis(Vector3.UP,yaw).x
 var length=18.
 var center=at+axis*length*.5
 w.hall.extra_ports[code]=Transform3D(Basis(Vector3.UP,yaw),at+axis*length)
 w.box(at+Vector3.UP*(ht+3.)*.5,Vector3(3.32,ht-3.,.08),SKY,w.GLASS,yaw)
 w.box(center-Vector3.UP*.088,Vector3(3.37,.175,length+.21),"364c60",w.FABRIC,yaw)
 w.box(center+Vector3.UP*2.89,Vector3(3.49,.245,length+.16),MILK,w.PANEL,yaw)
 w.strip(center+Vector3.UP*2.74,Vector3(.172,.052,length-.09),"fff9e5",2.34,yaw)
 for s in [-1.,1.]:
  var wall=center+side*1.62*s
  w.block(wall+Vector3.UP*1.41,Vector3(.087,2.87,length),SKY,w.GLASS,yaw)
  for y in [.23,1.05,2.59]:
   w.box(wall+Vector3.UP*y,Vector3(.157,.096,length),STEEL,w.METAL,yaw)
  for j in 7:
   w.box(at+side*1.62*s+axis*j*3.+Vector3.UP*1.39,Vector3(.14,2.8,.16),MILK,w.METAL,yaw)
 var end=at+axis*length
 var sign0=code+" – "+str(int(code)+2) if code in ["13","16","19"] else code
 w.panel(at+Vector3.UP*3.11-axis*.16,3.24,"登機   "+sign0,"Boarding",yaw+PI,"ffcd3a",.69,NAVY)

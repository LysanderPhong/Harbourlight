extends RefCounted
# A sector is one window bank plus the clockwise return at its corner.
# Lots assigned to one firm share an open frontage and cross-corner aisles.
# Bits follow (-x,-z), (+x,-z), (-x,+z), (+x,+z), as in the directory.
const LOTS=[[0,0,0,0],[0,0,2,2],[0,0,0,3],[0,1,1,3],[0,1,2,3]]
const CORES=[5,9,10,13,15]
const NAMES=["整层开放","双厅对开","主厅与独立套间","三户共享厅","四户独立"]
const UNITS=["創作部","編務組","研究組","項目組","品牌組","策劃組","資產組","工程部"]
const ENGLISH=["CREATIVE","EDITORIAL","RESEARCH","PROJECTS","BRANDING","PLANNING","ASSETS","ENGINEERING"]
const SHADES=["46605d","8c623f","364d64","755442"]
var layout:int
var owners:Array
var mask:int
var filled=0

static func kind(tag:int,storey:int)->int:
 return posmod(((tag>>4)^(tag>>12))+storey,LOTS.size())

func _init(tag:int,level:int):
 layout=kind(tag,level)
 owners=LOTS[layout]
 mask=CORES[layout]

func pier(i,j):
 return bool(mask & (1 << (int(i>0)+2*int(j>0))))

func linked(k:int):
 return owners[k]==owners[(k+1)%4]

func title(k:int,tenants:Array):
 return UNITS[tenants[k]] if owners[k]!=k else "接待處"

func attach(wing,k,tenants):
 var host_index=owners[k]
 wing.join_right=linked(k)
 wing.join_left=linked((k+3)%4)
 wing.open_face=wing.join_right or wing.join_left
 wing.satellite=host_index!=k
 wing.lease=host_index
 wing.unit=title(k,tenants)
 if wing.satellite:
  var brand=wing.TENANTS[tenants[host_index]]
  wing.company=wing.company.duplicate()
  wing.company[0]=brand[0]
  wing.company[1]=brand[1].get_slice("   /",0)+"   /   "+ENGLISH[wing.studio]
  wing.brand=brand[2]

# Open corners replace redundant lift cores, allowing a diagonal shortcut
# between the lift hall and the shared floor. All axes stay 4.50 m wide.
func lounge(r,i,j):
 var margin=2.25
 var width=r.core-margin
 var mid=margin+width*.5
 var pt=Vector3(i*mid,0,j*mid)
 var angle=PI*.5 if i>0. else -.5*PI
 var tf=Transform3D(Basis(Vector3.UP,angle),pt)
 var tone=r.gallery.tone
 var hue=SHADES[(layout+filled)%4]
 var h=r.clear
 var span=width-.18
 r.box(pt+Vector3.UP*.009,Vector3(span,.017,span),hue,r.FABRIC)
 var crown=pt+Vector3.UP*(h-.094)
 r.box(crown,Vector3(span,.133,span),tone[7],r.WOOD)
 for s in [-1.,1.]:
  r.strip(crown+Vector3(.0,-.071,s*(span*.5-.04)),Vector3(span,.019,.063),tone[5],1.62)
  r.strip(crown+Vector3(s*(span*.5-.04),-.071,.0),Vector3(.063,.019,span-.14),tone[5],1.62)
 if (filled+layout)%3==0:
  reading(r,tf,width,h,hue)
 elif (filled+layout)%3==1:
  exhibition(r,tf,width,h,hue)
 else:
  terrace(r,tf,width,h,hue)
 r.lamp(crown-Vector3.UP*.63,"ffe2be",1.48,minf(width+2.,6.4))
 filled+=1

func reading(r,tf,w,h,hue):
 var turn=tf.basis.get_euler().y
 var length=minf(4.55,w-.46)
 var at=tf*Vector3(.0,.0,-w*.5+.36)
 var shelf=Transform3D(tf.basis,at)
 var height=minf(2.26,h-.51)
 # Shallow double-faced library. Both sides of the bookcase are finished.
 r.block(at+Vector3.UP*height*.5,Vector3(length,height,.32),"543e31",r.WOOD,turn)
 for s in [-1.,1.]:
  var face=turn if s>0. else turn+PI
  for row in 5:
   var y=.195+row*.385
   r.box(shelf*Vector3(.0,y,s*.207),Vector3(length,.059,.191),"b77e4c",r.WOOD,turn)
   var count0=int(length/.102)
   for n in count0:
    var x=(n-count0*.5+.5)*.102
    if (n+3*row)%17 in [0,1,2,3]:continue
    var high=.194+.125*absf(sin(n*44.+row*3.1))
    r.box(shelf*Vector3(x,y+high*.5+.032,s*.222),Vector3(.084,high,.12),
     ["c9b389","d2c9b2","46635c","994e3a","345564","9c845c"][(n+row)%6],r.FABRIC,turn)
  r.strip(shelf*Vector3(0.,height-.052,s*.191),Vector3(length,.033,.026),"ffd399",1.97,turn)
  r.text3("資料室    /    READING ROOM",shelf*Vector3(.0,height-.176,s*.172),.113,r.PAPER,face,length-.09)
 if w>=4.17:
  r.salon(tf*Vector3(.0,.0,1.13),turn+PI,3,hue,"71462f","yan","news")
  r.table_low(tf*Vector3(.0,.0,.04),.86,"d2b594")
  r.plant(tf*Vector3(-1.654,.0,1.26),1.23,"997456")
 else:r.plant(tf*Vector3(.63,.0,.67),1.01,"997456")
 r.strip(tf*Vector3(.0,h-.207,-w*.5+.836),Vector3(length,.04,.122),"ffe7c3",2.1,turn)

func exhibition(r,tf,w,h,hue):
 var turn=tf.basis.get_euler().y
 var half=minf(w*.32,1.83)
 var top=tf.origin+Vector3.UP*.906
 # A scale model with amber-lit piers on a rounded display plinth.
 r.post(top-Vector3.UP*.464,half*.82,.884,"303b3a",r.WOOD)
 r.post(top-Vector3.UP*.258,half*.839,.035,"ffce87",r.METAL,1.29)
 r.post(top,half,.071,"e7d2a8",r.MARBLE)
 r.post(top+Vector3.UP*.045,half*.963,.023,hue,r.METAL)
 r.hull(top-Vector3.UP*.441,Vector3(1.54*half,.927,1.54*half))
 for n in 17:
  var x=(n-8)*half*.098
  var z=half*(-.08+.156*sin(n*.41))
  var high=half*(.098+.358*pow(absf(sin(n*1.328)),4.))
  r.box(tf*Vector3(x,.965+.5*high,z),Vector3(half*.076,high,half*.135),"f2e6d4",r.PANEL,turn)
  for k in range(1,int(high/.073)):
   r.box(tf*Vector3(x,.965+k*.073,z+half*.069),Vector3(half*.067,.019,.006),"875d3c",r.METAL,turn)
  var end=tf*Vector3(x,.978,z+half*.294)
  r.box(end,Vector3(half*.066,.034,half*.417),"ceba97",r.WOOD,turn)
  r.post(end+tf.basis.z*half*.21,.013,.057,"fff1c2",r.METAL,2.)
 var cap=half*.79
 for n in 23:
  var a=TAU*n/23.
  var p=top+Vector3(cap*sin(a),h-1.427,cap*cos(a))
  r.box(p,Vector3(cap*.279,.047,.069),r.BRASS,r.METAL,a)
  r.strip(p-Vector3.UP*.029,Vector3(cap*.276,.018,.048),"fff1c2",2.4,a)
  if n%6==0:r.rod(p,p+Vector3.UP*.38,.008,r.BLACK)
 if w>4.62:
  for s in [-1.,1.]:
   r.seats(tf*Vector3(s*(w*.5-.46),.0,.0),3,turn-s*PI*.5,hue,true)

func terrace(r,tf,w,h,hue):
 var turn=tf.basis.get_euler().y
 var n=clampi(int(w/.72),2,6)
 var span=n*.672
 for j in range(-n,n+1):
  var height=.118+.217*(.5+.5*cos(j*.75))
  r.box(tf*Vector3(.304*j,h-.16-.5*height,.0),Vector3(.098,height,span),"b88352",r.WOOD,turn)
 for s in [-1.,1.]:
  r.strip(tf*Vector3(s*.151,h-.518,.0),Vector3(.047,.023,span),"ffe9c7",2.,turn)
 if w>3.99:
  r.seats(tf*Vector3(.0,.0,-1.12),n,turn,hue,true)
  r.seats(tf*Vector3(.0,.0,1.12),n,turn+PI,"c38a56",true)
  r.table_low(tf.origin,.86,"dcbe95")
  for s in [-1.,1.]:
   r.plant(tf*Vector3(s*(w*.5-.59),.0,.0),1.54,"776b5b")
 else:r.plant(tf.origin,1.59,"776b5b")

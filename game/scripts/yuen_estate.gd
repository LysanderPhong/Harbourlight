extends RefCounted
# Ching Ling Court is fictional. Each tower follows the surveyed slope
# separately. The west door is on its own downhill landing.
const FIRST=920083801
const BLOCKS=[
 [-14826.,-16528.,7,7.1,5.82,"d9c8ae","397470"],
 [-14784.,-16528.,9,7.6,6.32,"e2d8c3","a6573f"],
 [-14798.,-16495.,8,7.4,6.54,"e9dbbf","476779"],
 [-14765.,-16495.,6,8.2,6.73,"dbc6b0","3b7264"]]
const FRAME="374c4e"
const IVORY="f1ead6"
const SAND="ac987b"
const STEEL="778889"
const GLASS="486876"
const GLOW="ffe0a0"
const LEAF="477642"
var city
var root
var batches=[[],[],[]]
var tf=Transform3D.IDENTITY

static func local_stop(p:Vector3)->bool:
 return absf(p.x+14829.)<61. and absf(p.z+16556.)<16.

static func stop_names(area:Node3D,p:Vector3,yaw:float):
 var park=p.z< -16556.
 var node=Transform3D(Basis(Vector3.UP,yaw),p)
 for side in [1.,-1.]:
  var board=Label3D.new()
  board.font=preload("res://ui/strong.otf")
  board.font_size=62
  board.pixel_size=(.177 if side>0. else .116)/62.
  board.text="青嶺公園\nChing Ling Park" if park else "青嶺苑\nChing Ling Court"
  board.layers=2
  board.outline_size=0
  board.double_sided=false
  board.visibility_range_end=114.
  board.visibility_range_end_margin=10.
  board.modulate=Color("fff5d8")
  board.transform=node*Transform3D(Basis(Vector3.UP,0. if side>0. else PI),Vector3(0.,2.49,1.071) if side>0. else Vector3(0.,2.39,-.781))
  area.add_child(board)

static func address(i:int):return "青嶺苑  "+"ABCD"[i]+" 座"
static func threshold(i:int):
 var a=BLOCKS[i]
 return Vector2(a[0]-a[3],a[1])
static func datum(d,i:int):
 var a=BLOCKS[i]
 var t=threshold(i)
 var floor0=d.street_y(t.x,t.y)+3.56
 for x in [a[0]-a[3],a[0]+a[3]]:
  for z in [a[1]-a[4],a[1]+a[4]]:
   floor0=maxf(floor0,d.ground(x,z)+1.02)
 return floor0
static func probe(e,p:Vector3)->bool:
 if p.x< -14841. or p.x> -14754. or p.z< -16540. or p.z> -16482.:return false
 for i in BLOCKS.size():
  var t=threshold(i)
  if p.x>t.x+.09 or p.x<t.x-2.91 or absf(p.z-t.y)>1.98:continue
  var a=BLOCKS[i]
  if absf(e.city.street_y(t.x,t.y)-p.y)>1.2:continue
  if e.estate_id!=FIRST+i:
   e.estate_id=FIRST+i
   e.estate_level=2
  var floor0=datum(e.city,i)
  e.estate_window=Vector3(a[0],floor0+(e.estate_level-2)*3.1,a[1]-a[4]-1.61)
  e.estate_yaw=PI
  e.door=[a[0],a[1],floor0+3.1*(a[2]-1),1,address(i),FIRST+i,[a[0]-a[3],a[1]-a[4],a[0]+a[3],a[1]-a[4],a[0]+a[3],a[1]+a[4],a[0]-a[3],a[1]+a[4]]]
  e.poi=-1
  e.show_door=address(i)+" · "+str(e.estate_level)+" 楼   F 选层"
  return true
 return false

static func select_floor(e)->bool:
 if e.current>=0 or e.g.cars.driving or not probe(e,e.g.player.position):return false
 e.estate_level+=1
 if e.estate_level>BLOCKS[e.estate_id-FIRST][2]:e.estate_level=2
 probe(e,e.g.player.position)
 e.g.sound.cue("click",-6.)
 e.g.notice(e.show_door,1.2)
 return true

func box(x,y,z,w,h,d,col,mode=0,group=1,seed0=.0):
 var pose=tf*Transform3D(Basis.IDENTITY.scaled(Vector3(w,h,d)),Vector3(x,y,z))
 batches[group].append([pose,Color(col).srgb_to_linear(),Color(mode,seed0,0.,1.)])

func bake():
 var bank=city.library
 if not bank.mats.has("estate"):
  bank.create("estate",preload("res://shaders/estate.gdshader"),{"night":bank.day_mix})
 var cube=BoxMesh.new()
 cube.size=Vector3.ONE
 cube.material=bank.mats.estate
 for i in batches.size():
  var rows=batches[i]
  if rows.is_empty():continue
  var m=MultiMesh.new()
  m.transform_format=MultiMesh.TRANSFORM_3D
  m.use_colors=true
  m.use_custom_data=true
  m.mesh=cube
  m.instance_count=rows.size()
  for k in rows.size():
   m.set_instance_transform(k,rows[k][0])
   m.set_instance_color(k,rows[k][1])
   m.set_instance_custom_data(k,rows[k][2])
  var node=MultiMeshInstance3D.new()
  node.layers=2
  node.multimesh=m
  node.visibility_range_end=[0.,725.,186.][i]
  node.visibility_range_end_margin=21.
  root.add_child(node)

func install(d,parent):
 city=d
 root=parent
 for i in BLOCKS.size():tower(i)
 bake()

func tower(i:int):
 var a=BLOCKS[i]
 var deck=datum(city,i)
 var floors=a[2]-1
 var h=3.1*floors
 var w=a[3]
 var l=a[4]
 var centre=Vector3(a[0],deck,a[1])
 var entry=threshold(i)
 var base=city.street_y(entry.x,entry.y)-deck
 tf=Transform3D(Basis.IDENTITY,centre)
 # Limestone base, corner bays, flat service roof and lift overrun.
 box(0.,-4.,0.,2.*w,7.95,2.*l,"a7957d",1,0)
 box(0.,h*.5,0.,w*2.,h,l*2.,a[5],0,0)
 box(0.,h+.07,0.,2.*w+.49,.21,2.*l+.47,IVORY,0,0)
 box(.38,h+1.22,l*.34,4.14,2.34,3.33,a[6],0,0)
 box(.38,h+2.46,l*.34,4.45,.18,3.66,IVORY)
 for s in [-1.,1.]:
  box(0.,h+.57,s*(l-.1),2.*w,.83,.164,IVORY)
  box(s*(w-.1),h+.57,0.,.164,.83,2.*l,IVORY)
  box(3.,h+.67,s*2.42,1.44,1.17,1.89,STEEL,5)
 for side in 4:
  var axis=Basis(Vector3.UP,side*PI*.5)
  var half=w if side%2==0 else l
  tf=Transform3D(axis,centre+axis.z*(l if side%2==0 else w))
  var accent=a[6]
  var porches=side%2==0 or (side==3 and i%2==0)
  box(0.,.041,.222,half*2.+.216,.34,.56,IVORY,0,0)
  for hand in [-1.,1.]:
   var x=hand*(half-.353)
   box(x,h*.5,.116,.52,h,.34,accent,0,0)
   box(hand*1.291,h*.5,.153,.204,h,.35,IVORY)
  box(.0,h*.5,.063,2.416,h,.148,accent,0,0)
  for k in floors:
   var y=3.1*k
   var rare=fposmod((i*73+k*37+side*23)*.1977,1.)
   box(0.,y+1.57,.171,1.616,1.74,.12,FRAME,2)
   box(0.,y+1.57,.249,1.48,1.578,.052,GLASS,3,1,rare)
   box(0.,y+.672,.294,1.86,.104,.457,IVORY)
   box(0.,y+2.648,.293,1.954,.155,.477,a[5])
   for hand in [-1.,1.]:
    var x=hand*(half+1.05)*.5
    var ww=half-2.358
    var balcony=porches and (hand<0. or i==2 or side==2 or (k+i)%3==0)
    var level=y+(1.46 if balcony else 1.62)
    var tall=2.52 if balcony else 1.925
    var col=fposmod(rare+hand*.277,1.)
    box(x,level,.062,ww+.169,tall+.169,.137,FRAME,2)
    box(x,level,.143,ww,tall,.07,GLASS,3,1,col)
    box(x,y+2.766,.256,ww+.33,.139,.716,a[5])
    if balcony:
     box(x,y+.075,.771,ww+.514,.216,1.61,IVORY,0,0)
     box(x,y+.458,1.49,ww+.313,.648,.138,accent)
     box(x,y+1.147,1.489,ww+.35,.071,.093,FRAME,2)
     for end in [-1.,1.]:
      box(x+end*(ww*.5+.119),y+.633,.799,.126,1.088,1.461,a[5])
     for j in 12:
      box(x+ww*(j/11.-.5),y+.937,1.488,.036,.381,.04,FRAME,2,2)
     if col>.41:
      box(x+.491,y+.861,1.245,1.191,.247,.292,"936749",1,2)
      for j in 4:box(x+.057+j*.293,y+1.021+sin(j)*.056,1.245,.277,.311,.28,LEAF,0,2)
    else:
     box(x,y+.57,.232,ww+.254,.112,.62,IVORY)
     if (k+i+side)%3!=0:
      box(x+hand*.79,y+.396,.504,.947,.611,.536,"d1d0b9",2)
      box(x+hand*.79,y+.396,.785,.739,.483,.043,STEEL,5,2)
  # Low side is entered directly from the footpath. The slope on the
  # opposite side is taken up by the stone return and ventilated bays.
  for j in [-2,-1,0,1,2]:
   if side==3 and abs(j)<2:continue
   var x=j*half*.37
   var q=tf*Vector3(x,0.,.1)
   var high=deck-city.ground(q.x,q.z)-.919
   if high>.414:
    box(x,-.39-high*.5,.061,half*.298,high,.103,FRAME,2)
    box(x,-.39-high*.5,.131,half*.298-.146,high-.155,.052,STEEL,5)
  if side==3:
   box(0.,base+1.54,.116,4.881,3.276,.241,FRAME,2)
   box(0.,base+2.964,1.246,5.341,.249,2.567,accent)
   box(0.,base+2.828,1.185,4.924,.028,1.944,GLOW,4)
   for s in [-1.,1.]:
    box(s*.624,base+1.335,.277,1.219,2.659,.111,GLASS,3,1,.647)
    box(s*.179,base+1.151,.379,.049,.749,.079,GLOW,2)
    box(s*1.847,base+1.357,.242,1.022,2.728,.18,a[5],1)
   box(1.78,base+1.64,.378,.551,.838,.096,FRAME,2)
   label(address(i),Vector3(0.,base+2.961,2.545),.172)
   label("ABCD"[i],Vector3(1.78,base+1.645,.436),.368)

func label(value:String,p:Vector3,height:float):
 var node=Label3D.new()
 node.font=load("res://ui/strong.otf")
 node.font_size=68
 node.pixel_size=height/68.
 node.text=value
 node.layers=2
 node.outline_size=0
 node.double_sided=false
 node.visibility_range_end=94.
 node.visibility_range_end_margin=8.
 node.modulate=Color("fff3c9")
 node.transform=tf*Transform3D(Basis.IDENTITY,p)
 root.add_child(node)

static func court(sc,area,sb):
 var park=preload("res://scripts/yuen_park.gd").new()
 area.add_child(park)
 park.name="ChingLingGardens"
 park.city=sc.city
 park.bank=sc.bank
 park.origin=park.BASE
 park.global_position=Vector3(park.BASE.x,0.,park.BASE.y)
 park.font=load("res://ui/strong.otf")
 park.body=StaticBody3D.new()
 park.body.collision_layer=1
 park.body.collision_mask=0
 park.add_child(park.body)
 for i in BLOCKS.size():
  var a=BLOCKS[i]
  var deck=datum(sc.city,i)
  var h=(a[2]-1)*3.1
  sc.add_box(sb,Vector3(a[0],deck+(h-8.)*.5,a[1]),Vector3(a[3]*2.,h+8.,a[4]*2.))
 park.lawn(48.,19.6,76.4,16.09)
 park.lawn(48.,40.8,83.,28.65)
 park.lawn(74.,69.45,57.,7.92)
 park.trail([Vector2(45.6,28),Vector2(53.7,28)],1.567,.041)
 park.trail([Vector2(78,16.5),Vector2(78,24),Vector2(82.4,29.1),Vector2(83,38)],2.03,.038)
 park.trail([Vector2(83,29.1),Vector2(88.,28.),Vector2(95.1,28.)],1.45,.041)
 park.trail([Vector2(83.,38.),Vector2(76.,46.),Vector2(77.,54.),Vector2(78.,61.),Vector2(81.4,61.)],1.51,.036)
 park.trail([Vector2(46.,58.),Vector2(55.,57.),Vector2(63.,51.),Vector2(76.,46.),Vector2(94.,47.),Vector2(107.,52.),Vector2(110.,60.),Vector2(113.6,61.)],1.379,.04)
 park.trail([Vector2(106.,38.),Vector2(106.,45.),Vector2(107.,52.)],1.27,.039)
 park.trail([Vector2(78.,61.),Vector2(83.,71.),Vector2(98.,73.),Vector2(107.,66.),Vector2(110.,60.)],1.19,.041)
 park.widening(Vector2(63.,51.),4.44)
 park.widening(Vector2(106.,49.),3.689)
 # The central opening crosses a significant slope. Each pier has
 # its own footing. The existing east-west public footpath stays open.
 park.place(Vector2(78.,22.3),PI)
 for x in [-3.68,-2.81,2.81,3.68]:
  park.footing(x,.0,3.946,.222,.787,"54463c")
  park.block(park.frame*Transform3D(Basis.IDENTITY,Vector3(x,1.373,0)),Vector3(.228,5.091,.799))
 for j in range(-10,11):
  park.box(j*.459,3.923,0,.179,.173,3.234,"9c714c",false,"coat")
 park.box(0.,3.73,0.,9.26,.203,2.613,"425651",false,"metal")
 park.box(.0,3.327,1.176,5.52,.784,.247,"214840")
 park.words(.0,3.422,1.314,"青   嶺   苑",.306)
 park.words(.0,3.119,1.314,"C H I N G   L I N G    C O U R T",.106)
 park.box(.0,2.919,1.164,5.52,.044,.251,"f7d6a1",false,"lit")
 for v in [Vector2(50.,30.62),Vector2(70.,19.85),Vector2(90.,30.23),Vector2(80.,45.),Vector2(109.,55.),Vector2(84.,73.)]:
  park.lantern(v)
 park.bench_at(Vector2(63.,48.2),.0)
 park.bench_at(Vector2(63.,54.),PI)
 park.bench_at(Vector2(98.,44.48),.38)
 park.bench_at(Vector2(105.,68.6),-2.07)
 park.chess(Vector2(105.52,47.46))
 var stems=[]
 var dice=RandomNumberGenerator.new()
 dice.seed=78929
 for i in 600:
  var x=dice.randf_range(48.9,123.)
  var z=dice.randf_range(20.,68.25)
  if z>=35. and z<41.8:continue
  var p=Vector2(x,z)
  var tree=i<170
  if park.at_path(p,1.34 if tree else .441):continue
  var clash=false
  for a in BLOCKS:
   if absf(x+park.BASE.x-a[0])<a[3]+(2.42 if tree else .867) and absf(z+park.BASE.y-a[1])<a[4]+(2.77 if tree else .66):clash=true
  if clash or (z<25.1 and absf(x-78.)<5.6):continue
  for other in stems:
   if Vector2(other.x,other.y).distance_to(p+park.BASE)<(4.22 if tree else 1.193):
    clash=true
    break
  if not clash:
   var size=dice.randf_range(.83,1.17)
   stems.append(Vector4(x+park.BASE.x,z+park.BASE.y,size,i%2 if tree else 2))
   if tree:park.block(Transform3D(Basis.IDENTITY,Vector3(x,park.elevation(p)+1.21,z)),Vector3(.385,2.64,.385)*size)
 park.plant(sc.city,park,stems)
 park.finish()

extends "res://scripts/hospitality.gd"
# Each linear flight has two real landings. Horizontal position determines
# stair height only on that flight, leaving other walkable decks independent.
const ENAMEL="173249"
const STEEL="667984"
const CEILING="e4e3db"
const SHELL="edece3"
const SILT="aaada8"
const LIGHT="e3f0ff"
const BLADE="c8cfd0"
const WARM="ffe5b4"
const STRIPE="e5ac61"
var flights=[]
var plates=[]
var running_stairs=[]
var board_mat
var notices=[]
var daybeam:DirectionalLight3D
var lift_now=0
var board_time=0.
var current_deck=0
var banners=[]
var legends=[]
var travellers=[]
var scenery_guard=[]
var checkout=[]
var active_place=""
var action_target=""
var near_stair=false
var step_width=1.96
var speed_belt=.0
var level_base=.0
var pickup=[]
var bags=[]
var timetable_shift=.0

func floorplate(x0:float,x1:float,z0:float,z1:float,y:float,tone=SILT,trim=true):
 if x1<=x0 or z1<=z0:return
 var point=Vector3((x1+x0)*.5,y,(z1+z0)*.5)
 var size=Vector3(x1-x0,.427,z1-z0)
 box(point-Vector3.UP*.216,size,tone,FLOOR)
 plates.append([Rect2(x0,z0,x1-x0,z1-z0),y])
 if trim:
  box(point-Vector3.UP*.687,Vector3(size.x,.515,size.z),SHELL,PANEL)
  for x in [x0+.582,x1-.582]:
   if x1-x0<1.326:continue
   box(Vector3(x,y+.001,point.z),Vector3(.041,.011,size.z),"656b68",METAL)

func flight(x:float,a:float,c:float,y0:float,y1:float,width:float,kind=0,signage=false):
 var mat="9b9e9c" if kind==0 else "647277"
 stairs(x,a,c,y0,y1,width,true,mat)
 var left=x-width*.5
 var right=x+width*.5
 var dir=signf(c-a)
 var e0=Vector3(x,y0,a)
 var e1=Vector3(x,y1,c)
 var axis=(e1-e0).normalized()
 var deck0=Vector3(x,y0,a-dir*.541)
 var deck1=Vector3(x,y1,c+dir*.541)
 flights.append([x,minf(a,c),maxf(a,c),y0,y1,a,c,width*.5,kind])
 beam(e0-Vector3.UP*.585,e1-Vector3.UP*.585,width,.743,CEILING,PANEL)
 if kind!=0:
  for side in [-1.,1.]:
   var sh=Vector3(side*(width*.5-.182),.022,.0)
   beam(e0+sh,e1+sh,.045,.068,STRIPE,METAL)
   var p=Vector3(side*(width*.5-.117),.0,.0)
   for z in [deck0,deck1]:
    var o=z+p
    box(o+Vector3.UP*.431,Vector3(.214,.861,1.112),BLADE,METAL)
    box(o+Vector3.UP*.918,Vector3(.164,.094,1.186),CHARCOAL,METAL)
    var valid=(z==deck0 and kind>0) or (z==deck1 and kind<0)
    var orient=PI if (z==deck0 and dir>0.) or (z==deck1 and dir<0.) else .0
    var at=o+Basis(Vector3.UP,orient)*Vector3(.0,.751,.572)
    strip(at,Vector3(.154,.163,.039),JADE if valid else "df474a",1.926)
    for j in 3:
     box(z+Vector3(.0,.015,.127*(j-1)),Vector3(width-.419,.024,.017),CHARCOAL,METAL)
  for z in [deck0,deck1]:
   box(z+Vector3.UP*.007,Vector3(width-.278,.019,1.049),STEEL,METAL)
 else:
  for z in [deck0,deck1]:inlay(x,z.y,z.z,width-.635,.477)
  var divs=2*floori(width/6.41)
  for j in range(1,divs+1):
   var off=Vector3((float(j)/(divs+1.)-.5)*width,.0,.0)
   rod(e0+off+Vector3.UP*.941,e1+off+Vector3.UP*.941,.036,STEEL)
   for k in 11:
    var s=e0.lerp(e1,k*.1)+off
    rod(s,s+Vector3.UP*.941,.021,STEEL)
   railing(e0+off,e1+off,.091)
 if signage:
  for s in [-1.,1.]:
   var at=Vector3(x+s*(width*.5-.061),y0+.371,a-dir*1.945)
   box(at,Vector3(.243,.724,.264),STEEL,METAL)
   strip(at+Vector3.UP*.364,Vector3(.241,.074,.266),JADE,1.467)
 return [left,right]

func stairwell(x:float,z0:float,z1:float,y0:float,y1:float,span:float,side=2.371):
 var half=span*.5
 var wo=side*.5
 flight(x,z0,z1,y0,y1,span,0)
 for s in [-1.,1.]:
  flight(x+s*(half+.19+wo),z0,z1,y0,y1,side,int(-s),true)
 return [x-half-.21-side,x+half+.21+side]

func ground_height(q:Vector3,_levels:Array):
 # Only actual geometry can support a landing. Check from the feet downward,
 # with a step allowance for the next tread, independent of jump apex.
 var support=-INF
 var ceiling=q.y+.205
 for f in flights:
  if absf(q.x-f[0])>f[7]+.041 or q.z<f[1]-.06 or q.z>f[2]+.06:continue
  var h=lerpf(f[3],f[4],clampf((q.z-f[5])/(f[6]-f[5]),.0,1.))
  if h<=ceiling:support=maxf(support,h)
 var pos=Vector2(q.x,q.z)
 for piece in plates:
  if piece[1]<=support or piece[1]>ceiling:continue
  if piece[0].grow(.054).has_point(pos):support=piece[1]
 return support

func along_flight(q:Vector3):
 for f in flights:
  if absf(q.x-f[0])>f[7]-.046 or q.z<f[1] or q.z>f[2]:continue
  var h=lerpf(f[3],f[4],(q.z-f[5])/(f[6]-f[5]))
  if absf(q.y-h)<.611:return f
 return []

func belt(dt:float):
 near_stair=false
 if not g.grounded or not g.panel.is_empty() or busy:return
 var p=local()
 var row=along_flight(p)
 if not row.is_empty():
  near_stair=true
  if row[8]!=0:
   var advance=signf(row[6]-row[5])*row[8]*dt*.539
   g.player.move_and_collide(Vector3(.0,.0,advance))
   var y1=e.ORIGIN.y+height_at(local())+.033
   if is_finite(y1) and absf(y1-g.player.position.y)<.151:g.player.position.y=y1

func guardline(z:float,y:float,x0:float,x1:float,openings:Array,metal=SILVER):
 openings.sort_custom(func(a,c):return a[0]<c[0])
 var start_x=x0
 var dim=Vector3(0.,y,z)
 for i in openings.size()+1:
  var end_x=x1 if i==openings.size() else minf(x1,openings[i][0])
  if end_x-start_x>.013:
   glass_edge(Vector3(start_x,y,z),Vector3(end_x,y,z),metal,true,true)
   box(Vector3((end_x+start_x)*.5,y-.559,z),Vector3(end_x-start_x,.897,.169),BLADE,METAL)
   strip(Vector3((end_x+start_x)*.5,y-.992,z),Vector3(end_x-start_x,.047,.212),WARM,2.039)
  if i<openings.size():start_x=maxf(start_x,openings[i][1])

func hanger(at:Vector3,width:float,height0:float,attach:float,zh:String,en:String,tone=AMBER,face=.0):
 var v=Basis(Vector3.UP,face)
 var wall="102c40"
 for s in [-1.,1.]:
  var a=at+v*Vector3(s*width*.389,height0*.514,.0)
  if attach>a.y:rod(a,Vector3(a.x,attach,a.z),width*.0046,STEEL)
 box(at,Vector3(width+.093,height0+.111,.287),BLADE,METAL,face)
 panel(at+v.z*.137,width,zh,en,face,tone,height0,wall)
 box(at-v.z*.136,Vector3(width,height0,.131),wall,BASIC,face)

func suitcase(at:Vector3,yaw=.0,type=0,handle=true):
 var c=["1b504a","9b6336","adb4b0","22445e","774143","171e25","784b38"][type%7]
 var axis=Basis(Vector3.UP,yaw)
 hull(at+Vector3.UP*.31,Vector3(.431,.64,.291),yaw)
 box(at+Vector3.UP*.376,Vector3(.424,.601,.261),c,METAL,yaw)
 for i in 7:
  box(at+axis*Vector3((i-3.)*.056,.376,.0),Vector3(.031,.557,.282),c,METAL,yaw)
 for s in [-1.,1.]:
  for a in [-1.,1.]:post(at+axis*Vector3(.147*s,.058,.086*a),.038,.108,BLACK)
  box(at+axis*Vector3(s*.171,.376,.0),Vector3(.029,.634,.28),CHARCOAL,METAL,yaw)
  if handle:post(at+axis*Vector3(.096*s,.826,-.083),.014,.348,SILVER)
 if handle:box(at+axis*Vector3(.0,1.006,-.081),Vector3(.239,.042,.049),CHARCOAL,METAL,yaw)

func timetable(p:Vector3,w:float,angle=.0,ceiling=0.,top=true):
 if not board_mat:
  board_mat=ShaderMaterial.new()
  board_mat.shader=preload("res://shaders/westboard.gdshader")
  board_mat.set_shader_parameter("hall",b.tex("concourse_r.png"))
  board_mat.set_shader_parameter("schedule",b.tex("wk_schedule.png"))
  board_mat.set_shader_parameter("now_minutes",float([870,1101,1134,1270][posmod(g.air.clock_id,4)]))
 var v=Basis(Vector3.UP,angle)
 var h=w*864./2048.
 box(p,Vector3(w+.207,h+.194,.396),BLACK,METAL,angle)
 var mesh=QuadMesh.new()
 mesh.size=Vector2(w,h)
 mesh.material=board_mat
 var display=MeshInstance3D.new()
 display.mesh=mesh
 display.rotation.y=angle
 display.position=p+v.z*.211
 add_child(display)
 if top:
  var cap=p+Vector3.UP*(h*.5+w*.074)
  panel(cap,w+.159,"列 車 資 訊      /      離 港","Train Information      •      Departures",angle,AMBER,w*.108,ENAMEL)
 for side in [-1.,1.]:
  var pos=p+v*Vector3(w*.436*side,.0,-.129)
  if ceiling>p.y:rod(pos,Vector3(pos.x,ceiling,pos.z),w*.009,STEEL)
  strip(p+v*Vector3(w*.502*side,.0,.192),Vector3(.047,h,.081),BLADE,1.276,angle)

func station_clock(dt):
 traffic(dt)
 belt(dt)
 board_time+=dt
 if board_mat:board_mat.set_shader_parameter("seconds",board_time)

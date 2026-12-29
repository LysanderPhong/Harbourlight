extends "res://scripts/hospitality.gd"
# The same address always reconstructs the same ground plan and tenants.
const STYLES=[
 ["f4edda","cfbea7","403c35","947149","2c5653","大理石中庭"],
 ["c8c6bd","a7aca8","242f38","709597","384e60","玻璃门厅"],
 ["e5d2b5","bfad8e","41342e","906449","7a3c35","木饰门厅"],
 ["e4e5dd","b4b7b0","273b36","668072","39514b","室内花园"],
 ["dcd4bf","b7b0a4","272b32","b7965c","393038","艺术中庭"],
 ["e8e5d7","9fa099","253538","986744","415e6f","商务大堂"]]
const OFFICES=["kingway","gazette","highmark"]
const CNAME=["建築設計","編輯部","研究部"]
const ENAME=["Design Studio","Editorial Office","Research"]
const LANDMARKS=[25589595,112685826,200238336,295407372,148554945]
var wide=7.5
var depth=8.
var high=5.52
var tower=0.
var area=0.
var style=0
var tag=-1
var floors=1
var floor_no=1
var tenant=0
var bank_z=.0
var count_lifts=1
var bank_width=3.56
var light_color="fff1d9"
var cream=""
var rock=""
var dark=""
var accent=""
var textile=""
var lobby_title=""
var lifts=[]
var cab=-1
var rise_sec=.0
var journey=.0
var direction=0
var opening=false
var travel_floor=0
var help_time=.0
var num_options=1
var options=[]
var sunlight:DirectionalLight3D
var lantern:Node3D
var lightbox
var logo=""
var plan_id=0
var approach_sec=.0
var upper=false
var gallery_y=.0
var desk_at=Vector3.ZERO
var layout=0
var desk_angle=.0
var riser=.0
var run_width=2.178
var step_side=1.
var top_z=.0
var bottom_z=.0
var side_wall=.0
var border=.0
var gates_z=.0
var canopy_y=.0
var wayfinding=[]
var clockfaces=[]
var rostrum=.0
var details

func dimensions(row:Array,building:Array,ground:float):
 tag=int(row[0])
 trace_layout=str(tag)
 tower=maxf(3.412,float(building[2])-ground)
 var long_axis=maxf(3.62,row[7])
 var short_axis=maxf(2.91,row[8])
 area=maxf(6.,row[9])
 var slender=clampf(long_axis/short_axis,1.,3.2)
 # Project the footprint onto the actual entrance axes. A narrow street
 # facade should lead into a deep lobby, even when the OSM way is reversed.
 var frontage=Vector2.ZERO
 if tag not in LANDMARKS and building.size()>6 and building[6].size()>=6 and building[6].size()%2==0:
  var outline=building[6]
  var pivot=Vector2(row[1],row[2])
  var last=Vector2(outline[-2],outline[-1])-pivot
  var area2=.0
  var bounds=Rect2(last.rotated(row[3]),Vector2.ZERO)
  for i in range(0,outline.size(),2):
   var corner=Vector2(outline[i],outline[i+1])-pivot
   area2+=last.cross(corner)
   bounds=bounds.expand(corner.rotated(row[3]))
   last=corner
  if absf(area2)>=12. and minf(bounds.size.x,bounds.size.y)>2.:
   frontage=bounds.size
   area=absf(area2)*.5
 var density=clampf((tower-8.)/158.,.0,1.)
 var factor=clampf(.678-.19*smoothstep(271.,4281.,area)+.142*density,.43,.838)
 var footprint=clampf(sqrt(area)*factor,7.62,39.4)
 var ratio=clampf(sqrt(slender)*.85,.778,1.53)
 if frontage!=Vector2.ZERO:ratio=clampf(pow(frontage.x/frontage.y,.74),.46,2.21)
 elif posmod(tag,3)!=0:ratio=1./ratio
 wide=clampf(.5*footprint*sqrt(ratio),4.17,23.45)
 depth=clampf(.5*footprint/sqrt(ratio)+1.42,5.83,22.37)
 if frontage!=Vector2.ZERO:
  # Leave room for shops and services, but give long commercial blocks
  # a real reception hall aligned with the long side of their footprint.
  if area>1200.:
   wide=maxf(wide,minf(frontage.x*.285,30.))
   depth=maxf(depth,minf(frontage.y*.302,29.))
  wide=minf(wide,maxf(4.17,frontage.x*.462))
  depth=minf(depth,maxf(5.83,frontage.y*.462))
 high=clampf(3.238+sqrt(area)*.066+tower*.016,3.134,15.38)
 high=minf(high,maxf(3.21,tower*.86))
 floors=clampi(floori((tower-high)/3.83)+1,1,105)
 if tag==25589595:floors=88
 if tag==148554945:floors=39
 style=posmod((tag>>4)*5+17*tag,6)
 if tag==25589595:style=1
 if tag==112685826:style=2
 if tag==200238336:style=4
 if tag==295407372:style=0
 if tag==148554945:style=3
 var tier=1+int(wide>=6.2)+int(wide>7.9 and tower>29.)+int(wide>10.8 and tower>44.)+int(wide>13.6 and tower>67.)+int(wide>16.6 and tower>146.)
 count_lifts=tier
 bank_z=-depth+3.09
 bank_width=3.42*count_lifts
 # Keep the bespoke double-height spaces and lightmapped landmarks.
 layout=0 if (high>7.642 and wide>10.432 and depth>12.571) or tag in LANDMARKS else posmod((tag>>7)^tag,4)
 return Vector3(wide*2.,high,depth*2.)

func build():
 var row=e.city.fronts[e.suites.tag]
 var building=e.building_data
 dimensions(row,building,g.city.ground(row[1],row[2]))
 tenant=maxi(0,OFFICES.find(e.suites.office_at()))
 var s=STYLES[style]
 cream=s[0]
 rock=s[1]
 dark=s[2]
 accent=s[3]
 textile=s[4]
 theme=accent
 lobby_title=e.suites.entry_name.get_slice(" · ",0)
 logo=lobby_title.replace("大堂","").left(26)
 light_color="e1f1ff" if style in [1,5] else ("e5f5de" if style==3 else "fff0d6")
 upper=high>7.642 and wide>10.432 and depth>12.571
 # Existing baked halls must preserve their exact primitive sequence.
 if tag not in LANDMARKS and not FileAccess.file_exists("res://world/illumination/"+trace_layout+".hkd"):
  details=preload("res://scripts/atrium_details.gd").new()
  details.configure(self)
  theme=accent
 floor_no=clampi(roundi(floors*(.48+.052*posmod(tag,8))),1,floors)
 num_options=mini(3,floors)
 for j in num_options:
  var i=posmod(tenant+j,3)
  var storey=1+posmod(floor_no-1+maxi(1,floori(floors*.311))*j,floors)
  if tag==25589595:storey=[56,28,77][j]
  if tag==148554945:storey=[26,12,36][j]
  options.append([i,storey])
 if floors<=3:
  for j in num_options:options[j][1]=j+1
  floor_no=options[0][1]
 detail="G    /    "+str(details.title if details else s[5])+"    ·    "+str(count_lifts)+" 部电梯"
 radius=116.
 deck(.0,Vector4(clampf(wide*.514,2.73,6.),5.62,minf(high,7.78),.967),light_color)
 surface.set_shader_parameter("hall",b.tex("stone_lobby_r.png" if style!=2 else "hotel_lobby_r.png"))
 plan_id=posmod(tag>>1,4)
 g.air.env.ambient_light_color=Color("d3e1eb" if style in [1,3,5] else "e9e1d9")
 g.air.env.ambient_light_energy=.315
 gallery_y=clampf(high*.473,4.051,5.678)
 if upper:
  cream=["cfccc7","c1d0d2","d8c6a8","deddd2","dcd4c6","cdc7b8"][style]
  rock=["a59982","929692","a58668","989c89","b0a998","969997"][style]
  if style==1:
   accent="987855"
   dark="1b292e"
 sunlight=daylight()
 polish(.0,details.gloss if details else (.333 if upper else .294))
 shell()
 facade()
 ceiling()
 elevator_lobby()
 fit_out()
 lighting()
 start=Vector3(.0,.05,depth-2.116)
 if e.lift_return>=0:
  cab=clampi(e.lift_return,0,lifts.size()-1)
  start=Vector3(lifts[cab].x,.049,bank_z+1.27)
  look=PI
  lifts[cab].amount=1.
  lifts[cab].delay=.0
  opening=true
  e.lift_return=-1
  shift(cab,1.)
 tilt=-.059

func shell():
 if details and not upper:
  details.shell(self)
  return
 var w=wide
 var d=depth
 var h=high
 box(Vector3(0.,-.156,0.),Vector3(2.*w+.314,.31,2.*d+.314),rock,FLOOR)
 var margin=clampf(w*.133,.48,1.422)
 for s in [-1.,1.]:
  block(Vector3(s*(w+.121),h*.5,.0),Vector3(.242,h+.112,d*2.),cream,MARBLE if style in [0,1,4] else PANEL)
  box(Vector3(s*(w-.07),.137,.0),Vector3(.157,.274,d*2.),dark,MARBLE)
  box(Vector3(s*(w-.083),.297,.0),Vector3(.166,.029,d*2.),BRASS,METAL)
  box(Vector3(s*(w-margin*.5),.006,.0),Vector3(margin,.016,2.*d),dark,MARBLE)
  box(Vector3(s*(w-margin-.061),.007,.0),Vector3(.042,.018,2.*d),BRASS,METAL)
  box(Vector3(.0,.004,s*(d-margin*.5)),Vector3(2.*(w-margin),.015,margin),dark,MARBLE)
  box(Vector3(.0,.006,s*(d-margin-.061)),Vector3(2.*(w-margin),.015,.034),BRASS,METAL)
  var bands=maxi(3,roundi(d*.747))
  for i in bands:
   var z=-d+2.*d*(i+.5)/bands
   var width=2.*d/bands
   var turn=PI*.5*s
   if style in [2,3,5]:
    box(Vector3(s*(w-.125),h*.538,z),Vector3(.092,h*.897,width-.053),accent if style!=3 else dark,WOOD)
    for a in 5:
     box(Vector3(s*(w-.192),h*.522,z+width*(float(a)-2.)*.195),Vector3(.087,h*.924,.074),cream if style==5 else accent,WOOD)
   else:
    box(Vector3(s*(w-.128),h*.538,z),Vector3(.061,h*.841,width-.091),rock if i%3!=0 else cream,MARBLE)
    box(Vector3(s*(w-.151),h*.535,z-width*.49),Vector3(.089,h*.826,.047),BRASS,METAL)
   strip(Vector3(s*(w-.217),h*.465,z+width*.474),Vector3(.054,h*.697,.045),light_color,1.75)
   if i%2==0 and style!=3:
    box(Vector3(s*(w-.254),1.991,z),Vector3(.167,.873,.235),dark,METAL)
    strip(Vector3(s*(w-.332),1.972,z),Vector3(.082,.663,.137),PAPER,2.29)
   if i%2==1 and style==3:
    for a in 88:
     var n=sin(i*17.41+a*5.341)
     var at=Vector3(s*(w-.215),.52+fmod(a*.319,h-.682),z+n*width*.452)
     part(2,at,Vector3(.361,.548,.63),Basis(Vector3.UP,n*.6),["27412e","405637","456f39","6a8141"][a%4],FABRIC,.13)
 block(Vector3(0.,h*.5,-d-.1),Vector3(2.*w,.0+h,.191),dark,MARBLE)
 hull(Vector3(0.,h*.5,d+.146),Vector3(w*2.,h,.31))
 # Custom inlaid fan / compass medallions on the taller floors.
 var r=clampf(w*.19,.63,2.284)
 if w>6.6 and style in [0,3,4]:
  post(Vector3(.0,.007,.0),r,.013,dark,MARBLE)
  post(Vector3(.0,.014,.0),r*.947,.009,BRASS)
  post(Vector3(.0,.019,.0),r*.903,.005,cream,MARBLE)
  for j in 18:
   var phi=j*TAU/18.
   box(Vector3(sin(phi)*r*.539,.024,cos(phi)*r*.539),Vector3(.041,.004,.68*r),accent,METAL,phi)
  post(Vector3(.0,.028,.0),.209*r,.009,dark,MARBLE)
 else:
  for s in [-1.,1.]:
   box(Vector3(s*1.41,.003,.0),Vector3(.071,.008,2.*(d-margin)),accent,METAL)
   box(Vector3(s*1.521,.003,.0),Vector3(.018,.009,2.*(d-margin)),dark,METAL)
 box(Vector3(.0,.021,d-.693),Vector3(minf(w*1.47,4.817),.035,1.318),dark,FABRIC)

func facade():
 var h=minf(high-.18,6.483)
 var w=minf(wide-.337,maxf(3.56,wide*.819))
 var z=depth
 for s in [-1.,1.]:
  box(Vector3(s*(wide+w)*.5,high*.5,z),Vector3(wide-w,high,.284),cream,MARBLE)
 if high>h:
  box(Vector3(.0,(high+h)*.5,z),Vector3(2.*w,high-h,.21),dark,PANEL)
  for i in range(-floori(w/.692),floori(w/.692)+1):
   box(Vector3(.692*i,(high+h)*.5,z-.169),Vector3(.09,high-h,.239),accent,METAL)
 var shell_mesh=QuadMesh.new()
 shell_mesh.size=Vector2(w*2.,h)
 shell_mesh.center_offset=Vector3(.0,h*.5,z)
 shell_mesh.flip_faces=true
 var mat=b.mats.citypane.duplicate()
 mat.set_shader_parameter("upper",Vector3(w,high,z))
 mat.set_shader_parameter("lower",Vector3(-w,.0,-depth))
 mat.set_shader_parameter("eye",Vector3(0.,1.6,.0))
 shell_mesh.material=mat
 var pane=MeshInstance3D.new()
 pane.mesh=shell_mesh
 pane.layers=2
 pane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(pane)
 e.threshold=preload("res://scripts/threshold.gd").new()
 e.room.add_child(e.threshold)
 e.threshold.build(e,1,mat,[h,1])
 e.g.air.threshold=e.threshold
 var grid=ceili(w/1.29)
 for j in range(-grid,grid+1):
  var x=w*j/grid
  box(Vector3(x,h*.5,z-.086),Vector3(.079,h,.172),dark,METAL)
  box(Vector3(x,h*.5,z-.187),Vector3(.043,h,.044),accent,METAL)
 for y in [.16,1.189,2.964,h-.041]:box(Vector3(.0,y,z-.093),Vector3(2.*w,.081,.176),dark,METAL)
 for s in [-1.,1.]:
  post(Vector3(s*.143,1.136,z-.263),.023,.794,BRASS)
 panel(Vector3(.0,2.748,z-.21),2.219,"出  口     ↓","Exit to street",PI,JADE,.543,dark)

func ceiling():
 var h=high
 var wd=wide
 var d=depth
 box(Vector3(.0,h+.133,.0),Vector3(2.*wd+.141,.28,2.*d+.182),cream,PANEL)
 if upper:
  if tag==25589595:ifc_canopy()
  elif tag==148554945 or style in [2,5]:linear_atrium()
  elif tag==295407372 or style==4:coffered_atrium()
  else:crown()
  return
 if details:
  details.ceiling(self)
  return
 if style in [1,3,5]:
  var count_x=clampi(roundi(wd*.68),3,12)
  var count_z=clampi(roundi(d*.68),4,13)
  var xsize=wd*2./count_x
  var zsize=d*2./count_z
  for i in count_x:
   for j in count_z:
    var centre=Vector3((i-count_x*.5+.5)*xsize,h-.064,(j-count_z*.5+.5)*zsize)
    box(centre,Vector3(xsize-.045,.115,zsize-.045),rock if style!=3 else accent,WOOD if style==3 else PANEL)
    if (i+j)%3==1 or style==1:
     strip(centre-Vector3.UP*.051,Vector3(xsize*.382,.032,zsize*.93),light_color,1.65)
    if style==3:
     for k in 6:
      box(centre+Vector3((k-2.5)*xsize/6.,-.091,.0),Vector3(.086,.186,zsize-.043),cream,WOOD)
   box(Vector3((i-count_x*.5+.5)*xsize,h-.172,.0),Vector3(.059,.093,d*2.),dark,METAL)
 else:
  for i in 3:
   var x=wd-(.458+.48*i)
   var z=d-(.517+.512*i)
   var y=h-.537+i*.177
   for s in [-1.,1.]:
    box(Vector3(s*x,y+.13,.0),Vector3(.54,.28,z*2.),accent if style==2 else cream,WOOD if style==2 else MARBLE)
    strip(Vector3(s*(x-.287),y+.083,.0),Vector3(.051,.089,z*2.),PAPER,2.37)
    box(Vector3(.0,y+.13,s*z),Vector3(x*2.,.28,.613),accent if style==2 else cream,WOOD if style==2 else MARBLE)
    strip(Vector3(.0,y+.081,s*(z-.305)),Vector3(x*2.,.082,.052),PAPER,2.192)
 var dx=clampf(wd/3.,1.73,4.81)
 var n=roundi((d-1.3)/2.931)
 for i in range(-n,n+1):
  for j in [-2,-1,1,2]:
   post(Vector3(j*dx,high-.23,i*2.852),.132,.112,dark)
   post(Vector3(j*dx,high-.296,i*2.852),.102,.038,light_color,BASIC,2.63)
 if high>4.419 and style==4:
  var lights_y=maxf(3.06,high*.691)
  var width=minf(wide*.282,2.437)
  for row in [-1,0,1]:
   var z=float(row)*minf(3.931,depth*.425)
   for ring in 2:
    var y=lights_y+.41*ring+.263*abs(row)
    var r=width*(.71+.281*ring)
    for i in range(42):
     var a=TAU*i/42.
     var c=TAU*(i+1)/42.
     var va=Vector3(r*cos(a),y,z+r*sin(a)*.672)
     var vc=Vector3(r*cos(c),y,z+r*sin(c)*.672)
     beam(va,vc,.103,.117,BRASS)
     beam(va-Vector3.UP*.081,vc-Vector3.UP*.081,.079,.06,WHITE,BASIC,2.368)
     if i%14==0:rod(va,Vector3(va.x,high,va.z),.009,SILVER)
   lamp(Vector3(0.,lights_y-.314,z),"fff1d5",1.321,5.822)
 elif high>4.419 and style in [0,2,4]:
  var num=28 if high<7. else 77
  var radius0=minf(wide*.239,2.936)
  var bottom=clampf(high*.537,3.231,6.81)
  for i in num:
   var u=float(i)/float(num)
   var angle=u*TAU*2.632
   var r=radius0*(.207+.773*sqrt(u))
   var p=Vector3(r*sin(angle),bottom+(high-bottom)*(.065+.516*u+.098*sin(angle)),r*cos(angle))
   rod(p,Vector3(p.x,high,p.z),.006,BRASS)
   post(p,.026,.344,accent)
   post(p-Vector3.UP*.331,.057,.361,PAPER,BASIC,1.782)
   post(p-Vector3.UP*.531,.058,.038,BRASS)
 elif high>5.3:
  for s in [-1.,1.]:
   for j in range(4):
    var breadth=minf(wide*.22,2.515)
    var x=s*breadth*(.7+j*.281)
    var z=minf(depth*.48,6.271)
    var y=high*(.78+.034*j)
    for end in [-z,z]:rod(Vector3(x,high,end),Vector3(x,y,end),.015,CHARCOAL)
    box(Vector3(x,y,.0),Vector3(.092,.143,z*2.),CHARCOAL,METAL)
    strip(Vector3(x,y-.083,.0),Vector3(.087,.031,z*2.),light_color,1.84)

func lift_panel(x:float,y:float,z:float):
 var m=ShaderMaterial.new()
 m.shader=preload("res://shaders/satin.gdshader")
 m.set_shader_parameter("grain",b.tex("finish.png"))
 m.set_shader_parameter("environment_map",surface.get_shader_parameter("hall"))
 m.set_shader_parameter("warm",.814 if style in [0,2,4] else .097)
 m.set_shader_parameter("hue",Color("c99f66" if style in [0,2,4] else "c4cbd0"))

 var door=Node3D.new()
 door.position=Vector3(x,y,z)
 add_child(door)
 for op in [[.0,.0,.0,.932,2.517,.084],[-.448,.0,.049,.022,2.512,.014],[.449,.0,.049,.016,2.513,.015],[.0,-1.21,.051,.889,.012,.009]]:
  var piece=MeshInstance3D.new()
  var mesh=BoxMesh.new()
  mesh.size=Vector3(op[3],op[4],op[5])
  mesh.material=m
  piece.mesh=mesh
  piece.layers=2
  piece.position=Vector3(op[0],op[1],op[2])
  door.add_child(piece)
 return door

func elevator_lobby():
 var z=bank_z
 var w=wide
 var h=high
 var span=bank_width*.5
 var cap=clampf(h*.811,2.96,4.633)
 var soffit=(cap+h)*.5
 for s in [-1.,1.]:
  var space=w-span
  block(Vector3(s*(w+span)*.5,h*.5,z-1.49),Vector3(space,h,3.),cream if style!=2 else accent,MARBLE if style!=2 else WOOD)
  if details and space>.78:
   details.lift_wing(self,s,span,space)
  elif space>.78:
   for j in 4:
    var dx=s*(span+space*(.14+j*.193))
    box(Vector3(dx,h*.5,z+.106),Vector3(.093,h,.23),accent,METAL)
   strip(Vector3(s*(span+.156),cap*.49,z+.223),Vector3(.042,cap*.901,.068),light_color,1.84)
 box(Vector3(.0,soffit,z-1.491),Vector3(bank_width,h-cap+.011,3.122),cream,MARBLE)
 box(Vector3(.0,cap,z+.123),Vector3(bank_width,.191,.371),dark,METAL)
 strip(Vector3(.0,cap-.098,z+.269),Vector3(bank_width-.1,.026,.072),PAPER,2.23)
 if high-cap>.434 and not upper:
  var ht=minf((h-cap)*.381,1.338)
  var y=cap+(h-cap)*.421
  if details:details.lift_header(self,y,ht)
  else:
   box(Vector3(.0,y,z+.115),Vector3(bank_width-.3,ht*1.719,.141),dark,WOOD if style==2 else METAL)
   text3(logo,Vector3(.0,y+ht*.091,z+.223),ht*.713,"ffe1a4" if style in [0,2,4] else WHITE,.0,bank_width-.512)
   text3("L  O  B  B  Y       /       L  I  F  T  S",Vector3(.0,y-ht*.457,z+.224),ht*.217,WHITE,.0,bank_width-.617)
 for j in count_lifts:
  var x=3.42*(j-(count_lifts-1.)*.5)
  var label=String.chr(65+j)
  for side in [-1.,1.]:
   block(Vector3(x+side*1.323,1.42,z-.151),Vector3(.779,2.84,.389),dark,WOOD if style==2 else MARBLE)
   box(Vector3(x+side*1.011,1.32,z+.054),Vector3(.166,2.64,.192),BRASS if style in [0,2,4] else SILVER,METAL)
   strip(Vector3(x+side*1.142,1.295,z+.048),Vector3(.026,2.571,.02),light_color,1.78)
   block(Vector3(x+side*1.384,1.463,z-1.693),Vector3(.144,2.927,2.76),accent if style!=1 else rock,WOOD if style in [0,2,4] else METAL)
   box(Vector3(x+side*1.271,1.04,z-1.632),Vector3(.062,.049,2.562),SILVER,METAL)
   strip(Vector3(x+side*1.276,2.638,z-1.617),Vector3(.044,.034,2.637),PAPER,2.161)
   box(Vector3(x+side*1.244,1.447,z-.699),Vector3(.066,.827,.381),dark,METAL)
   for k in 5:
    for v in 2:
     strip(Vector3(x+side*1.202,1.2+k*.136,z-.768+.14*v),Vector3(.021,.06,.06),JADE if k==1 and v==0 else PAPER,1.22)
  box(Vector3(x,(2.536+cap)*.5,z-.163),Vector3(3.42,cap-2.536,.461),dark,MARBLE)
  box(Vector3(x,2.55,z+.056),Vector3(2.151,.091,.185),SILVER,METAL)
  box(Vector3(x,2.765,z+.103),Vector3(.897,.267,.091),BLACK,METAL)
  for sgn in [-1.,1.]:
   var local_x=x+sgn*1.578
   box(Vector3(local_x,1.833,z+.067),Vector3(.024,2.688,.091),BRASS,METAL)
   box(Vector3(x+sgn*1.126,1.218,z+.136),Vector3(.054,2.432,.087),"9f997b",METAL)
   strip(Vector3(x+sgn*1.177,1.327,z+.123),Vector3(.017,2.611,.057),PAPER,1.397)
  box(Vector3(x,3.143,z+.13),Vector3(3.329,.045,.204),accent,METAL)
  if cap>3.33:
   box(Vector3(x,(3.192+cap)*.5,z+.159),Vector3(3.389,cap-3.192,.232),dark if style!=1 else "394748",WOOD if style in [2,3,5] else MARBLE)
   strip(Vector3(x,cap-.146,z+.271),Vector3(3.367,.038,.036),PAPER,1.776)
   if tag in [25589595,148554945]:
    var featured=options[j%options.size()]
    var business=int(featured[0])
    var cy=3.118+(cap-3.116)*.482
    var tone="edcf91"
    box(Vector3(x,cy,z+.298),Vector3(3.182,.971,.043),"142326",METAL)
    for edge in [-1.,1.]:
     strip(Vector3(x+1.512*edge,cy,z+.327),Vector3(.012,.801,.012),tone,1.634)
     box(Vector3(x+edge*.976,.013,z+1.476),Vector3(.034,.008,2.91),BRASS,METAL)
    text3(str(featured[1])+"F",Vector3(x-.946,cy,z+.333),.362,tone,.0,.756)
    strip(Vector3(x-.421,cy,z+.332),Vector3(.012,.571,.009),tone,1.322)
    text3(CNAME[business],Vector3(x+.501,cy+.113,z+.334),.217,WHITE,.0,1.659)
    text3(ENAME[business],Vector3(x+.501,cy-.171,z+.334),.128,"cadde5",.0,1.659,false)
   elif details and cap>3.48:details.lift_directory(self,j,x,cap)
   else:text3("↑    G – "+str(floors)+" F",Vector3(x,3.118+(cap-3.116)*.482,z+.301),.201,WHITE,.0,1.891)
  var screen=text3("G",Vector3(x,2.773,z+.166),.179,JADE,.0,.74)
  text3(label,Vector3(x-1.411,1.79,z+.076),.375,PAPER)
  box(Vector3(x+1.441,1.291,z+.089),Vector3(.184,.62,.044),SILVER,METAL)
  strip(Vector3(x+1.44,1.318,z+.127),Vector3(.096,.098,.021),JADE,1.511)
  box(Vector3(x,.009,z),Vector3(1.935,.018,.294),SILVER,METAL)
  box(Vector3(x,2.825,z-1.595),Vector3(2.849,.213,2.731),cream,METAL)
  strip(Vector3(x,2.707,z-1.59),Vector3(1.911,.056,2.041),light_color,1.72)
  box(Vector3(x,1.45,-depth+.066),Vector3(2.692,2.872,.128),rock,METAL)
  box(Vector3(x,1.56,-depth+.165),Vector3(2.359,1.918,.113),dark,WOOD)
  text3(logo,Vector3(x,1.843,-depth+.239),.189,PAPER,.0,2.052)
  text3("G    /    LOBBY",Vector3(x,1.374,-depth+.241),.178,AMBER)
  var a=lift_panel(x-.474,1.271,z-.114)
  var b0=lift_panel(x+.474,1.271,z-.114)
  var stop=StaticBody3D.new()
  stop.collision_layer=1
  stop.collision_mask=0
  add_child(stop)
  g.scenery.add_box(stop,Vector3(x,1.273,z-.11),Vector3(1.899,2.542,.118))
  lamp(Vector3(x,2.994,z+.984),"fff0d4",1.182,3.943,false,.024)
  var inside=lamp(Vector3(x,2.493,z-1.686),light_color,.86,3.761)
  inside.visible=false
  lifts.append({"x":x,"a":a,"b":b0,"letter":label,"screen":screen,"stop":stop,"light":inside,"amount":.0,"delay":.0})



func sculpture(at:Vector3):
 post(at+Vector3.UP*.348,.64,.697,dark,MARBLE)
 hull(at+Vector3.UP*1.166,Vector3(1.33,2.31,1.33))
 post(at+Vector3.UP*.706,.543,.038,AMBER,BASIC,1.518)
 if details and not upper:
  details.sculpture(self,at)
  return
 for i in 39:
  var p=TAU*i/39.
  var t=p+TAU/39.
  var a=Vector3(.74*sin(p),1.116+1.36*(sin(p*2.)+1.)*.5,.771*cos(p))
  var q=Vector3(.74*sin(t),1.116+1.36*(sin(t*2.)+1.)*.5,.771*cos(t))
  beam(at+a,at+q,.161,.119,BRASS,METAL)
  rod(at+a*.671+Vector3.UP*.643,at+q*.671+Vector3.UP*.643,.041,SILVER,METAL)

func adapt():
 g.cam.far=radius
 g.air.env.ambient_light_color=Color("bbd3ef" if style in [1,3,5] else "c3d5e9")
 g.air.env.ambient_light_energy=.212 if g.air.clock_id<2 else .164
 g.air.env.glow_intensity=.423
 g.air.env.adjustment_saturation=.908 if style in [0,2] else .971
 g.air.env.adjustment_contrast=1.055
 var clock=g.air.clock_id
 var dir=Vector3(-.433,.278,1.) if clock!=1 else Vector3(.512,.187,1.)
 sunlight.rotation=Basis.looking_at(-dir.normalized(),Vector3.UP).get_euler()
 sunlight.light_energy=[3.272,3.361 if upper else 2.81,.727,.0][clock]*(1.-g.air.showers*.847)
 sunlight.light_color=Color(["fff0d7","ffce91","aed8ff","a5d1ff"][clock])
 sunlight.visible=clock!=3 and g.quality>0
 sunlight.light_volumetric_fog_energy=1.81
 mood([.817,.898 if upper else .844,.94,.926][clock],false,[.00347,.00432 if upper else .003314,.0021,.0][clock])

func lighting():
 adapt()
 var reach=clampf(wide*.787,5.871,13.73)
 var h=clampf(high*.85,2.661,5.511)
 var nx=clampi(ceili(wide/5.3),2,5)
 var nz=clampi(ceili(depth/5.426),2,5)
 for ix in nx:
  for iz in nz:
   var x=wide*((ix+.5)*2./nx-1.)
   var z=depth*((iz+.5)*2./nz-1.)
   lamp(Vector3(x,h,z),light_color,1.261 if h<3.6 else 1.403,maxf(reach*.823,6.731),ix==nx/2 and iz==nz/2)
 lamp(Vector3(.0,minf(high-.3,3.862),bank_z+1.962),PAPER,1.632,minf(12.,wide*.826+2.967),false,.14)
 lantern=lamp(Vector3(0.,minf(high-1.,4.51),depth-1.222),"d6eaff",1.35,clampf(depth*1.225,7.418,24.87),true,.163)
 if wide>7.:
  for side in [-1.,1.]:
   lamp(Vector3(side*(wide-1.37),2.84,1.431),"ffe1a7",1.425,7.144,false,.225)

func closest(p:Vector3):
 var best=999.
 var result=-1
 for i in lifts.size():
  var dist=absf(p.x-lifts[i].x)
  if dist<best:
   best=dist
   result=i
 return result

func moving_lift()->bool:return busy or direction!=0
func height_at(p:Vector3)->float:
 if not upper:return .0
 if absf(p.x-riser)<run_width*.5 and p.z>top_z-.031 and p.z<bottom_z+.012:
  return gallery_y*clampf((bottom_z-p.z)/(bottom_z-top_z),.0,1.)
 if p.y>gallery_y-1.142 and (absf(p.x)>=side_wall-.032 or p.z<=border+.036):return gallery_y
 return .0
func up()->bool:return upper and local().y>.974
func reach()->bool:return not up() and local().z<bank_z+3.48
func aboard()->bool:
 var p=local()
 return cab>=0 and p.z<bank_z-.477 and absf(p.x-lifts[cab].x)<1.226
func shift(j:int,u:float):
 var lift=lifts[j]
 var side=.474+.976*smoothstep(.031,.97,u)
 lift.a.position.x=lift.x-side
 lift.b.position.x=lift.x+side
 lift.light.visible=u>.16
 lift.stop.collision_layer=0 if u>.735 else 1

func summon(j:int):
 if j<0 or busy:return
 if cab==j and opening:return
 if cab>=0 and aboard():return
 cab=j
 opening=true
 lifts[j].delay=.34
 lifts[j].screen.text="↓"
 g.sound.cue("ticket",-5.)
 g.notice("已呼叫 "+lifts[j].letter+" 梯，门开后走进轿厢",2.216)

func label()->String:
 if busy:return ""
 if up():return "查看楼层指南"
 if aboard():return "选择楼层"
 if reach():
  if cab>=0 and opening and cab==closest(local()):return "进入 "+lifts[cab].letter+" 梯并选层"
  return "呼叫电梯"
 if local().z>depth-2.6 and absf(local().x)<2.37:return "回到街上"
 return "查看楼层指南"
func express_index()->int:
 if tag in [25589595,148554945] and cab>=0:return cab%options.size()
 return 0

func choose_floor():
 g.open_panel("lift")
 g.hud.choice=options[express_index()][1]-1

func hints()->String:
 if up():return "沿玻璃栏杆前往楼梯    ·    下楼乘电梯"
 if aboard():return "F  前往 "+str(options[express_index()][1])+" 楼    ·    Q  天台"
 if reach():return "开门后走进轿厢，按 E 选择楼层"
 return "去电梯厅按 F 叫梯    ·    Q  天台观景"
func action():
 if busy:return
 e.start_terrace()
func use():
 if busy:return
 if aboard():
  travel(express_index())
  return
 if up():
  g.open_panel("guide")
  return
 if not reach():
  g.notice("前往大堂内侧电梯厅，靠近轿门按 F")
  return
 var j=closest(local())
 if cab==j and opening:
  if lifts[j].amount<.8:
   g.notice("电梯正在开门",.763)
   return
  if absf(local().x-lifts[j].x)>.91:
   g.notice("请对准 "+lifts[j].letter+" 梯的门口")
   return
  approach_sec=.0
  direction=1
  return
 summon(j)
func interact():
 if busy:return
 if aboard():
  choose_floor()
 elif reach():
  use()
 elif local().z>depth-2.6 and absf(local().x)<2.37:e.leave()
 else:g.open_panel("guide")
func tenant_at(storey:int)->int:
 for express in options:
  if express[1]==storey:return express[0]
 return posmod(tag+storey+floori(storey/4.),3)

func travel(n:int):
 # F and the express buttons keep their old option indices.
 travel_to(options[n][1] if n>=0 and n<options.size() else floors+1)

func travel_to(storey:int):
 if not g.panel.is_empty():g.close_panel()
 if busy or not aboard() or storey<1 or storey>floors+1:return
 if storey==floors+1:
  action()
  return
 tenant=tenant_at(storey)
 floor_no=storey
 busy=true
 opening=false
 g.motion=Vector3.ZERO
 g.avatar.reset_stride()
 g.fall=.0
 g.grounded=true
 g.jump_buffer=.0
 g.clear_targets()
 g.sound.cue("door",-5.)
 journey=1.847+minf(1.746,floor_no*.052)
 rise_sec=.0
 travel_floor=0
func fit(p:Vector3):
 p.y=clampf(p.y,.29,high-.241)
 if cab>=0 and not up() and local().z<bank_z-.217:
  p.x=clampf(p.x,lifts[cab].x-1.112,lifts[cab].x+1.112)
  p.y=minf(p.y,2.461)
 return Vector3(clampf(p.x,.385-wide,wide-.385),p.y,clampf(p.z,.197-depth,depth-.286))

func tick(dt:float):
 total+=dt
 traffic(dt)
 for f in clockfaces:f.advance(g.air.clock_id,total)
 var p=local()
 lantern.light_energy=lerpf(lantern.light_energy,[1.35,1.22,.712,.573][g.air.clock_id],minf(1.,dt*4.))
 if busy:
  rise_sec+=dt
  travel_floor=roundi(floor_no*smoothstep(.643,journey-.227,rise_sec))
  detail=lifts[cab].letter+"   /   ↑   "+("G" if travel_floor==0 else str(travel_floor)+" F")+"    ·    "+CNAME[tenant]
  lifts[cab].screen.text="↑  "+str(travel_floor)
  if rise_sec>journey-.354:
   g.fade_length=.4
   g.fade=smoothstep(journey-.354,journey-.07,rise_sec)*.4
  if rise_sec>=journey:
   busy=false
   e.lift_number=cab
   e.upper_number=floor_no
   e.suites.lift(e,OFFICES[tenant])
   return
 elif cab>=0:
  if p.z>bank_z+4.111 or (p.z>bank_z+.62 and absf(p.x-lifts[cab].x)>2.223):
   opening=false
   direction=0
  if direction==1:
   approach_sec+=dt
   if approach_sec>3.351:
    direction=0
    g.motion=Vector3.ZERO
   elif aboard():
    direction=0
    g.motion=Vector3.ZERO
    choose_floor()
   else:
    var aim=Vector3(lifts[cab].x,.033,bank_z-1.423)-p
    g.player.move_and_collide(aim.slide(Vector3.UP).limit_length(dt*1.933))
    g.avatar.animate(dt,1.931,false,false,.0)
    g.yaw=lerp_angle(g.yaw,.0,dt*7.7)
    g.avatar.rotation.y=PI
 for j in lifts.size():
  var lift=lifts[j]
  var active=opening and j==cab
  if lift.delay>.0:
   lift.delay-=dt
   if lift.delay<=.0:
    lift.screen.text="G"
    g.sound.cue("chime",-4.)
   continue
  var u=move_toward(lift.amount,1. if active else .0,dt*1.537)
  if u!=lift.amount:
   lift.amount=u
   shift(j,u)

func fit_out():
 var side=-1. if plan_id in [1,3] or tag==25589595 else 1.
 var axis_begin=bank_z+1.92
 var interval=depth-axis_begin
 var mid_z=axis_begin+interval*.512
 var is_large=wide>8.98 and depth>8.09
 var w=clampf(wide*.463,2.362,6.41)
 var offset=clampf(wide*.427,w*.5+2.458,7.886)
 var wall_desk=wide<8.72 or depth<7.955
 desk_angle=-side*(PI*.5 if wall_desk else (.24 if upper else .451))
 desk_at=Vector3(side*(wide-1.977 if wall_desk else offset),.0,mid_z if wall_desk else axis_begin+interval*.637)
 gates_z=axis_begin+interval*(.281 if upper else .193)
 if upper:
  step_side=side
  build_gallery()
 if layout!=0:
  wings(side,mid_z)
  return
 if wall_desk:w=minf(w,depth*.491)
 if style in [4,5] and not wall_desk:concierge_round(desk_at,desk_angle,w)
 else:concierge(desk_at,desk_angle,w,wall_desk)
 if is_large:
  var pos=Vector3(-side*offset,.0,desk_at.z-.163)
  lounge(pos,side,upper)
  if upper or (wide>11.66 and depth>9.52):
   var n=7 if upper and wide>=15.1 else 5
   var pitch=1.641
   turnstile(Vector3(.0,.0,gates_z),n,pitch,dark,BRASS if style!=1 else SILVER)
   for sign0 in [-1.,1.]:
    var x=sign0*(n*pitch*.5+1.107)
    if upper:grove(Vector3(x,.0,gates_z),minf(4.35,gallery_y-.668),rock,1)
    else:plant(Vector3(x,.0,gates_z),1.45,rock)
    var p=Vector3(sign0*(n*pitch*.5+.461),.0,gates_z+1.23)
    directory(p,-sign0*.41)
   var lane=1.641
   var queue_from=bank_z+1.61
   var queue_to=desk_at.z+minf(3.941,(depth-desk_at.z)*.547)
   circulate("wing",[Vector3(-lane,.028,queue_to),Vector3(-lane,.028,queue_from),Vector3(lane,.028,queue_from),Vector3(lane,.028,queue_to)],.181,1.143,4)
   if upper:
    circulate("yat",[Vector3(lane*2.,.026,queue_to),Vector3(lane*2.,.026,queue_from),Vector3(-lane*2.,.026,queue_from),Vector3(-lane*2.,.026,queue_to)],.379,1.375,2)
    circulate("chi",[Vector3(.03,.028,queue_from),Vector3(.03,.028,queue_to+.794),Vector3(-lane,.028,queue_to+.794),Vector3(-lane,.028,queue_from)],.292,1.061,1)
  else:
   directory(Vector3(side*(wide-1.326),.0,gates_z),-side*.77)
  if not upper:
   var mag=minf(wide*.818,wide-2.094)
   var high0=minf(4.67,high-.642)
   for s in [-1.,1.]:
    grove(Vector3(s*mag,.0,depth-2.03),high0,rock,1 if style!=2 else 2)
    feature(Vector3(s*(wide-.463),.0,-depth*.212),-s*PI*.5,minf(depth*.59,6.66))
    if style in [1,4,5]:sculpture(Vector3(s*(wide-1.718),.0,bank_z+2.087))
    else:upright(Vector3(s*(wide-1.146),.0,bank_z+1.442),high,.832,rock)
  else:
   grove(Vector3(side*(offset-.481),.0,desk_at.z+4.354),minf(gallery_y-.557,5.87),rock,1,true)
   grove(Vector3(-side*(offset-1.514),.0,desk_at.z+4.741),minf(gallery_y-.643,5.),rock,0,true)
   tea_bar(Vector3(-side*(wide-1.769),.0,depth*.18),side*PI*.5)
   feature(Vector3(side*(wide-.563),.0,depth*.351),-side*PI*.5,7.34)
   sculpture(Vector3(-side*offset,.0,(gates_z+desk_at.z)*.423))
   visitor("wan",Vector3(side*(offset-1.36),.0,desk_at.z+1.739),PI-.04*side,"chat")
   visitor("cho",Vector3(-side*3.018,.0,desk_at.z+2.121),-side*1.329,"discuss",2)
   visitor("wai",Vector3(-side*4.265,.0,desk_at.z+2.519),side*1.608,"discuss",5)
 else:
  var x0=-side*(wide-.967)
  var seating=Vector3(x0,.0,mid_z-.644)
  salon(seating,side*PI*.5,2,textile,accent,"lin")
  plant(seating+Vector3(.0,.0,-1.565),.839,rock)
  lantern_post(seating+Vector3(.0,.0,1.172),.916)
  if wide>5.091:table_low(seating+Vector3(side*1.286,.0,.018),.777,cream)
  if wide>5.832 and depth>6.97:
   salon(seating+Vector3(side*2.13,.0,1.337),PI+.41*side,1,accent,dark)
  feature(Vector3(-side*(wide-.447),.0,mid_z-.337),side*PI*.5,minf(depth*.59,4.72))
  directory(Vector3(side*(wide-.821),.0,depth-1.063),-side*PI*.5)
  if wide>4.88:plant(Vector3(x0,.0,depth-.836),1.024,dark)

func concierge(p:Vector3,angle:float,w:float,wall_desk:bool):
 var v=Basis(Vector3.UP,angle)
 var back=-1.288 if wall_desk else -1.792
 var spacing=.0
 var frame=dark if style in [0,3,5] else accent
 var trim=SILVER if style in [1,3] else BRASS
 var stone0="e5e2d9" if style in [1,3,5] else "ecd9ba"
 var over=minf(high-.576,3.264 if not upper else 3.811)
 var span=w+.364
 block(p+v*Vector3(.0,over*.5,back),Vector3(span,over,.259),frame,WOOD if style in [0,2,3,5] else MARBLE,angle)
 for s in [-1.,1.]:
  for j in 5:
   var x=s*(w*.5-.3+.087*j)
   box(p+v*Vector3(x,over*.5,back+.163),Vector3(.044,over,.108),trim,METAL,angle)
  strip(p+v*Vector3(.0,over-.147+s*.067,back+.153),Vector3(span-.021,.037,.142),PAPER,2.189,angle)
 var brand=logo
 if tag==25589595:brand="Two  ifc"
 if tag==148554945:brand="One  ifc"
 var lift=over*.727
 box(p+v*Vector3(.0,lift-.077,back+.141),Vector3(span-.943,1.026,.052),dark,WOOD if style!=1 else MARBLE,angle)
 text3(brand,p+v*Vector3(.0,lift+.08,back+.199),.388 if tag!=25589595 else .528,PAPER,angle,span-1.191)
 text3("禮 賓 服 務     •     C O N C I E R G E",p+v*Vector3(.0,lift-.321,back+.199),.117,"f6d69e",angle,span-1.149)
 var stone_width=w*.795
 var under=Vector3(.0,.391,.0)
 block(p+v*under,Vector3(w,.753,.764),dark,METAL,angle)
 box(p+v*Vector3(.0,.789,.0),Vector3(w+.039,.079,.935),stone0,MARBLE,angle)
 var n=ceili(w/.103)
 for j in n:
  var x=(float(j)+.5)*w/n-w*.5
  box(p+v*Vector3(x,.446,.431),Vector3(w/n*.734,.604,.107),accent,WOOD if style!=4 else METAL,angle)
 strip(p+v*Vector3(.0,.122,.407),Vector3(w-.041,.046,.076),PAPER,1.966,angle)
 box(p+v*Vector3(-w*.078,.634,.561),Vector3(stone_width,.914,.247),stone0,MARBLE,angle)
 box(p+v*Vector3(-w*.078,1.121,.514),Vector3(stone_width+.095,.052,.407),stone0,MARBLE,angle)
 strip(p+v*Vector3(-w*.078,1.072,.693),Vector3(stone_width-.039,.033,.058),"ffdeb0",2.212,angle)
 for s in [-1.,1.]:
  box(p+v*Vector3(-w*.078+stone_width*.467*s,.62,.689),Vector3(.038,.821,.021),trim,METAL,angle)
 text3("接 待 處    /    RECEPTION",p+v*Vector3(-w*.078,.667,.698),.167,dark,angle,stone_width-.344)
 var who=-w*.162 if w>3.86 else .0
 monitor(p+v*Vector3(who+.251,.833,.038),angle+PI-.149)
 visitor("yan",p+v*Vector3(who,.0,back*.551),angle+.089,"host",3)
 magazines(p+v*Vector3(-w*.297,1.151,.596),angle+.193,2)
 cups(p+v*Vector3(w*.385,.838,.012),angle,true)
 if w>3.92:
  monitor(p+v*Vector3(w*.303,.833,.016),angle+PI+.213)
  visitor("ho",p+v*Vector3(w*.261,.0,back*.544),angle-.161,"discuss",2)
  visitor("ming",p+v*Vector3(w*.315,.0,1.151),angle+PI+.187,"discuss",1)
  strip(p+v*Vector3(-w*.373,1.236,.594),Vector3(.386,.176,.042),"202f34",.394,angle)
  text3("i    Information",p+v*Vector3(-w*.373,1.241,.619),.053,PAPER,angle,.357)
 for s in [-1.,1.]:
  var dist=w*.5+(.697 if not wall_desk else .427)
  plant(p+v*Vector3(s*dist,.0,-.062),1.156 if not wall_desk else .694,rock)
 var hood_y=minf(over+.167,high-.331)
 box(p+v*Vector3(.0,hood_y,back*.37),Vector3(span+.284,.206,absf(back)+1.828),frame,WOOD,angle)
 for j in 3:
  strip(p+v*Vector3(.0,hood_y-.113,.892-.174*j),Vector3(span+.097,.025,.031),PAPER,1.965,angle)
  post(p+v*Vector3((j-1)*w*.286,hood_y-.11,-.428),.092,.041,PAPER,BASIC,2.384)
 lamp(p+v*Vector3(.0,hood_y-.352,.316),"fff1d8",2.819,5.579,true,.047)
 for sg in [-1.,1.]:
  lamp(p+v*Vector3(w*.271*sg,2.441,.399),"ffe8c5",.87,2.719,false,.036)
 if style in [0,2] and w>3.97:
  var p0=Vector3(signf(p.x)*(wide-.452),.0,bank_z+2.661)
  timezones(p0,-signf(p.x)*PI*.5,4.22)

func directory(p:Vector3,yaw:float):
 var axis=Basis(Vector3.UP,yaw)
 block(p+Vector3.UP*.063,Vector3(1.007,.124,.411),dark,METAL,yaw)
 box(p+Vector3.UP*1.034,Vector3(.919,2.011,.132),accent,METAL,yaw)
 box(p+axis*Vector3(.0,1.133,.071),Vector3(.884,1.791,.023),"122329",BASIC,yaw,.393)
 strip(p+axis*Vector3(.0,1.69,.094),Vector3(.696,.018,.011),BRASS,1.112,yaw)
 text3("樓 層 指 南",p+axis*Vector3(.0,1.886,.094),.103,WHITE,yaw,.724)
 text3("D I R E C T O R Y",p+axis*Vector3(.0,1.782,.094),.068,SILVER,yaw,.735)
 for i in options.size():
  var opt=options[i]
  var y=1.552-i*.296
  text3(str(opt[1])+"F   "+CNAME[opt[0]],p+axis*Vector3(.0,y,.094),.097,WHITE,yaw,.719)
  text3(ENAME[opt[0]],p+axis*Vector3(.0,y-.111,.095),.061,SILVER,yaw,.718)
  box(p+axis*Vector3(.0,y-.203,.094),Vector3(.715,.009,.002),accent,METAL,yaw)
 text3("G   大堂    Lobby",p+axis*Vector3(.0,.514,.094),.096,AMBER,yaw,.744)
 text3("↑   升降機    Lifts",p+axis*Vector3(.0,.364,.094),.08,JADE,yaw,.731)

func lounge(at:Vector3,side:float,large:bool):
 var base=Vector3(at.x,.021,at.z)
 var w=4.953 if large else 4.187
 box(base,Vector3(w,.027,4.567),"737472" if style==1 else "9a856e",FABRIC)
 for j in [-1.,1.]:
  for i in 2:
   box(base+Vector3(.0,.015,j*(2.193-.052*i)),Vector3(w-.192,.008,.019),cream,FABRIC)
   box(base+Vector3(j*(w*.5-.093-.051*i),.015,.0),Vector3(.021,.008,4.39),cream,FABRIC)
 var deep=1.568 if large else 1.322
 var tone="986947" if style==1 else ("b38756" if style==3 else "b7a487")
 salon(at+Vector3(.0,.035,-1.391),.0,large as int+2,textile,accent,"lin","article")
 salon(at+Vector3(side*.828,.035,1.214),PI+side*.417,1,tone,textile)
 salon(at+Vector3(-side*1.602,.035,.517),side*1.521,1,tone,textile,"chi","rest")
 if large:salon(at+Vector3(side*1.815,.035,-.345),-side*1.458,1,textile,accent)
 table_low(at+Vector3(.0,.035,-.011),1.19,cream)
 lantern_post(at+Vector3(-side*(deep+.064),.0,-1.503))
 plant(at+Vector3(-side*(deep+.751),.0,1.784),1.21,dark)
 if large:
  var side2=at+Vector3(-side*5.14,.0,1.885)
  salon(side2+Vector3(.0,.0,-1.241),.0,2,textile,accent)
  salon(side2+Vector3(.0,.0,1.169),PI,2,tone,accent,"yan","news")
  table_low(side2,.951,cream)
  lantern_post(side2+Vector3(-side*1.337,.0,-1.273))
 lamp(at+Vector3(.0,3.54,-.232),"ffdeb2",1.716,6.221,true,.063)

func feature(at:Vector3,face:float,width:float):
 var v=Basis(Vector3.UP,face)
 var h=clampf(width*.412,1.124,minf(2.84,high-2.081))
 var p=at+Vector3.UP*(1.278+h*.5)
 box(p,Vector3(width,h,.141),dark,WOOD,face)
 box(p+v.z*.074,Vector3(width-.059,h-.061,.022),BRASS,METAL,face)
 box(p+v.z*.102,Vector3(width-.111,h-.108,.041),"23383e",PANEL,face)
 var n=clampi(roundi(width*14.),26,86)
 for i in n:
  var u=(i+.5)/n
  var x=(u-.5)*(width-.143)
  var t=clampf(.087+pow(sin(PI*u),2.)*.439+sin(31.5*u)*.112+sin(13.68*u)*.124,.046,.758)
  if absf(u-.364)<.04:t=.712-absf(.366-u)*1.998
  var tone=["816646","ab8153","e3c78f","e5d4b8","c5a16c"][posmod(i*5+floori(8.*sin(i*.71)),5)]
  box(p+v*Vector3(x,-h*.343+h*t*.47,.123),Vector3((width-.155)/n*.813,h*t,.076),tone,METAL,face,.199)
  box(p+v*Vector3(x,-h*.343-h*t*.067,.124),Vector3((width-.155)/n*.643,h*t*.093,.041),tone,METAL,face)
 for s in [-1.,1.]:strip(p+v*Vector3(.0,s*h*.49,.213),Vector3(width,.033,.254),PAPER,2.104,face)
 lamp(p+v*Vector3(.0,h*.312,.947),"ffe6bb",.897,4.54,false,.04)

func tea_bar(at:Vector3,yaw:float):
 var v=Basis(Vector3.UP,yaw)
 var w=6.693
 var p=at+v.z*.952
 block(p+Vector3.UP*.497,Vector3(w,.994,.838),dark,WOOD,yaw)
 for i in 62:
  box(p+v*Vector3((i-30.5)*.105,.501,.461),Vector3(.064,.843,.119),accent,WOOD,yaw)
 box(p+Vector3.UP*1.044,Vector3(w+.108,.143,1.012),cream,MARBLE,yaw)
 strip(p+v*Vector3(.0,.912,.516),Vector3(w-.183,.053,.048),PAPER,2.392,yaw)
 var rear=at-v.z*1.115
 box(rear+Vector3.UP*1.81,Vector3(w,3.629,.291),dark,WOOD,yaw)
 text3("H A R B O U R   /   K O F F I E",rear+v*Vector3(.0,3.091,.167),.239,PAPER,yaw,w-.46)
 for t in [-1.,1.]:
  for j in 3:
   var q=rear+v*Vector3(t*2.005,1.011+.589*j,.34)
   box(q,Vector3(2.137,.063,.462),accent,WOOD,yaw)
   strip(q+v*Vector3(.0,-.033,.204),Vector3(2.096,.025,.041),PAPER,2.123,yaw)
   for i in 8:
    var c=q+v*Vector3((i-3.5)*.234,.035,.118)
    post(c+Vector3.UP*.131,.084,.267,["d1bd96","71574a","f0e2c7","425455"][(i+j)%4],BASIC)
    post(c+Vector3.UP*.271,.085,.022,BRASS)
 for k in 3:
  var lamp_at=p+v*Vector3((k-1)*1.803,2.517,.116)
  rod(lamp_at,lamp_at+Vector3.UP*(gallery_y-2.549),.012,CHARCOAL)
  post(lamp_at,.173,.216,accent)
  post(lamp_at-Vector3.UP*.132,.146,.046,PAPER,BASIC,2.389)
 for k in 13:cups(p+v*Vector3(k*.213-2.675,1.123,.136),yaw,true)
 monitor(p+v*Vector3(2.72,1.124,.131),yaw+PI)
 box(p+v*Vector3(1.05,1.336,-.041),Vector3(1.054,.42,.561),SILVER,METAL,yaw)
 visitor("ho",at+v*Vector3(1.738,.0,-.117),yaw,"host",2)
 visitor("wan",p+v*Vector3(1.874,.0,.968),yaw+PI,"chat",0)
 lamp(p+v*Vector3(.0,2.931,-.814),PAPER,2.612,5.863,true,.067)

func ifc_canopy():
 # Recessed ribbon skylight. Two tapered banks of suspended fins leave a
 # clear view of the lettering on the mezzanine from the street doors.
 var h=high
 var half=wide*.425
 var end=depth*.718
 box(Vector3(0,h-.13,0),Vector3(wide*2.,.238,depth*2.),"293638",METAL)
 box(Vector3(0,h-.26,0),Vector3(half*2.,.032,end*2.),"c6e0eb",BASIC,.992)
 for j in range(-7,8):
  var z=end*j/7.
  box(Vector3(.0,h-.382,z),Vector3(half*2.,.218,.085),"687675",METAL)
  if j%2==0:strip(Vector3(.0,h-.494,z),Vector3(half*2.,.012,.03),"dce9e9",1.62)
 for j in range(-4,5):
  box(Vector3(j*half*.2,h-.327,0.),Vector3(.036,.083,end*2.),"66747a",METAL)
 for side in [-1.,1.]:
  var margin=wide-half
  for i in 32:
   var q=(i+.5)/32.
   var x=side*(half+q*margin)
   var y=h-.56-.81*q*q
   box(Vector3(x,y,0.),Vector3(margin*.022,.343,depth*2.),"8a9795" if i%4 else "a9aeab",METAL)
   if i%8==0:strip(Vector3(x,y-.18,0.),Vector3(.082,.025,depth*1.998),"ffebce",2.097)
  for i in 18:
   var z=side*(end+(depth-end)*(i+.5)/18.)
   box(Vector3(0.,h-.56,z),Vector3(half*2.,.343,(depth-end)*.041),"7c8986",METAL)
  for j in 128:
   var u=(j+.5)/128.
   var edge=sin(PI*u)
   var phase=TAU*u+side*.517
   var z=lerpf(-end*.832,end*.844,u)
   var x=side*(4.15-1.456*sin(phase-.7))
   var base=h-1.232-edge*(3.927+1.044*cos(phase+side*.85))
   var span=.57+edge*(1.31+.621*sin(phase+1.72))
   var slant=.285*side*cos(phase*.915)
   var from=Vector3(x,base,z)
   var to=from+Vector3(slant,span,0.)
   var frame=Basis(Vector3.FORWARD,atan2(slant,span))*Basis(Vector3.UP,side*(.282+.34*sin(phase)))
   var finish=["cc9a53","e7c594","b58a5c","bac7c4","d5b482"][j%5]
   rod(to,Vector3(to.x,h-.367,z),.006,"63716c")
   part(0,(from+to)*.5,Vector3(.424,span,.048),frame,finish,METAL,.135)
   part(0,from,Vector3(.438,.071,.072),frame,"ffe3ac",BASIC,1.96)
   if j%3==1:
    part(0,to,Vector3(.414,.096,.062),frame,"e2f1f6",BASIC,1.25)
    post(from-Vector3.UP*.142,.027,.221,"ffe1a4",BASIC,1.86)

func crown():
 # Recessed oval lantern with concentric acoustic baffles and suspended
 # bronze blades. Phase and radius differ across every building.
 var h=high
 var rx=wide*.481
 var rz=depth*.577
 var trim=BRASS if style in [0,1,4] else accent
 box(Vector3(.0,h-.189,.0),Vector3(wide*2.,.349,depth*2.),"51433a" if style!=1 else "596260",WOOD if style!=1 else PANEL)
 for j in range(-floori(wide/.322),floori(wide/.322)+1):
  var x=.322*j
  box(Vector3(x,h-.412,.0),Vector3(.121,.21,depth*2.-.071),accent if style!=1 else "b9bfbc",WOOD if style!=1 else METAL)
  if j%6==1:strip(Vector3(x,h-.524,.0),Vector3(.046,.023,depth*1.959),light_color,2.133)
 for ring_id in 4:
  var width=rx*(1.-ring_id*.087)
  var length0=rz*(1.-ring_id*.086)
  var y=h-.586-ring_id*.173
  var steps=72
  for i in steps:
   var phi=TAU*i/steps
   var theta=TAU*(i+1.)/steps
   var a=Vector3(width*cos(phi),y,length0*sin(phi))
   var c=Vector3(width*cos(theta),y,length0*sin(theta))
   beam(a,c,.471,.194,cream,MARBLE)
   beam(a-Vector3.UP*.092,c-Vector3.UP*.092,.126,.069,trim,METAL)
   beam(a*.989+Vector3.UP*(y*.011-.113),c*.989+Vector3.UP*(y*.011-.113),.14,.063,PAPER,BASIC,2.074)
 part(1,Vector3(.0,h-.944,.0),Vector3(rx*1.469,.126,rz*1.472),Basis.IDENTITY,"b9d9e4" if style==1 else "ffefcf",BASIC,1.612)
 for j in range(-7,8):
  var x=rx*j*.088
  var span=rz*1.411*sqrt(1.-pow(j*.124,2.))
  box(Vector3(x,h-1.048,.0),Vector3(.043,.085,span),dark,METAL)
 var size_y=clampf((high-gallery_y)*.421,1.455,3.744)
 var n=208 if style!=3 else 131
 for i in n:
  var u=TAU*i/n
  var tide=.5+.5*sin(3.*u+.41)
  var r=(.517+.119*sin(2.*u+.37)+.084*cos(4.*u+.551))
  var x=rx*r*cos(u)
  var z=rz*(r+.067)*sin(u)+depth*.037
  var base_y=gallery_y+minf(.73,(high-gallery_y)*.126)-.399+size_y*(.135+.38*tide+.136*cos(u))
  var length0=size_y*(.116+.229*(.5+.5*sin(u*4.26))+.096*sin(i*3.268))
  var p=Vector3(x,base_y,z)
  rod(p+Vector3.UP*length0,Vector3(x,h-.978,z),.006,trim)
  var color0=["c3a975","bb8b52","ecd089","ead6aa","f7dfa2"][i%5]
  part(0,p+Vector3.UP*(length0*.5),Vector3(.057,length0,.324),Basis(Vector3.UP,-u+.7)*Basis(Vector3.FORWARD,sin(u)*.218),color0,METAL,.343)
  post(p-Vector3.UP*.094,.037,.231,"ffe7bd",BASIC,2.327)
  if i%7==2:part(2,p-Vector3.UP*.241,Vector3.ONE*.133,Basis.IDENTITY,"fff0c8",BASIC,2.664)
 if style==3:
  for t in [-1.,1.]:
   grove(Vector3(t*(rx+.181),.0,depth*.032),high*.744,dark,2,true)

func build_gallery():
 var level=gallery_y
 var w=wide
 var d=depth
 side_wall=minf(w-4.687,clampf(w*.652,7.442,11.278))
 var span=w-side_wall
 border=bank_z+2.633
 for s in [-1.,1.]:
  var x=s*(w+side_wall)*.5
  var z0=depth-.243
  var z1=border
  var side=s*side_wall
  if s==step_side:
   riser=step_side*(wide-2.208)
   top_z=border+1.826
   bottom_z=top_z+gallery_y*1.981
   var gap0=1.239
   run_width=gap0*2.
   var inner=absf(riser)-gap0-side_wall
   var outer=wide-absf(riser)-gap0
   box(Vector3(x,level-.314,(top_z-d)*.5),Vector3(span,.629,d+top_z),cream,MARBLE)
   box(Vector3(x,level-.314,(bottom_z+d)*.5),Vector3(span,.629,d-bottom_z),cream,MARBLE)
   if inner>0.:box(Vector3(side+s*.5*inner,level-.314,(top_z+bottom_z)*.5),Vector3(inner,.629,bottom_z-top_z),cream,MARBLE)
   box(Vector3(s*(wide-outer*.5),level-.314,(top_z+bottom_z)*.5),Vector3(outer,.629,bottom_z-top_z),cream,MARBLE)
   stairs(riser,bottom_z,top_z,.0,level,run_width,true,"aba69a")
   var a=Vector3(riser,level,top_z)
   var q=Vector3(riser,.0,bottom_z)
   beam(a-Vector3.UP*.653,q-Vector3.UP*.653,run_width,1.073,dark,METAL)
   for sg in [-1.,1.]:
    var aa=a+Vector3(sg*gap0,.0,.0)
    var bb=Vector3(aa.x,level,bottom_z)
    glass_edge(aa,bb,accent,true,true)
   glass_edge(Vector3(riser-gap0,level,bottom_z),Vector3(riser+gap0,level,bottom_z),accent,true,true)
   hull(a-Vector3.UP*(level*.5),Vector3(run_width,level-.06,.094))
   var post0=Vector3(riser,level-.943,bottom_z+.201)
   panel(post0,run_width+.034,"↑   1  樓     觀 景 廊","Gallery      /      1F",.0,accent,.62,dark)
   for sg in [-1.,1.]:
    rod(post0+Vector3(sg*.812,.0,.0),post0+Vector3(sg*.812,.761,.0),.017,SILVER)
   lamp(Vector3(riser,level+.739,(top_z+bottom_z)*.5),PAPER,3.277,9.141,true,.048)
  else:
   box(Vector3(x,level-.314,.0),Vector3(span,.629,2.*d),cream,MARBLE)
  box(Vector3(side,level-.325,.0),Vector3(.229,.573,2.*d),accent,METAL)
  strip(Vector3(side,level-.526,.0),Vector3(.265,.057,2.*d),PAPER,2.671)
  glass_edge(Vector3(side,level,z1),Vector3(side,level,z0),SILVER,true,true)
  var steps=maxi(3,roundi((z0-z1)/5.793))
  var delta=(z0-z1)/steps
  for i in steps+1:
   var z=z1+i*delta
   var root=Vector3(side,.0,z)
   post(root+Vector3.UP*(level*.45),.428,level*.908,cream,MARBLE)
   hull(root+Vector3.UP*level*.47,Vector3(.857,level*.94,.856))
   for y in [.316,level-.787]:
    post(root+Vector3.UP*y,.45,.132,accent)
    post(root+Vector3.UP*(y+.072),.457,.039,PAPER,BASIC,1.747)
   post(root+Vector3.UP*.143,.473,.287,dark,MARBLE)
   if i==steps:break
   var mid=z+.5*delta
   var crosses=s==step_side and z<bottom_z+.71 and z+delta>top_z-1.436
   var edge_x=s*(w-.164 if crosses else w-1.25)
   var wall=Vector3(edge_x,(high+level)*.5,mid)
   var v=Vector3(0.,level,mid)
   var h=minf(high-level-.446,3.331)
   box(Vector3(edge_x,level+h*.5,mid),Vector3(.151,h,delta-.117),dark if i%2 else accent,WOOD if i%2 else METAL)
   for j in 5:
    var u=mid+(j-2.)*delta*.183
    box(Vector3(edge_x-s*.181,level+.58,u),Vector3(.231,1.162,delta*.178),cream,MARBLE)
    box(Vector3(edge_x-s*.146,level+h*.532,u),Vector3(.124,h*.653,delta*.161),["b1cacd","e9d7ad","789296"][(i+j)%3],PANEL,.0,.419)
   strip(Vector3(edge_x-s*.327,level+h-.13,mid),Vector3(.618,.116,delta-.041),PAPER,1.889)
   var a=Vector3(side+s*.388,level,z)
   var q=Vector3(side+s*.388,level+h,z+delta*.478)
   rod(a,q,.131,cream,MARBLE)
   rod(q,a+Vector3.BACK*delta,.132,cream,MARBLE)
   if i%2==0 and not crosses:plant(Vector3(side+s*.751,level,mid-.427),.961,dark)
   if i%2:
    lamp(Vector3(x,level+h*.729,mid),PAPER,2.793,6.193,false,.041)
   if i%2==0:
    lamp(Vector3(x,level-.921,mid),PAPER,2.156,6.371,false,.041)
   for j in 9:
    if crosses and absf(side+s*span*(j+.55)/9.-riser)<1.368:continue
    box(Vector3(side+s*span*(j+.55)/9.,level-.676,mid),Vector3(.094,.159,delta-.034),accent,WOOD)
    if j%4==1:strip(Vector3(side+s*span*(j+.55)/9.,level-.773,mid),Vector3(.066,.053,delta-.124),PAPER,2.613)
 box(Vector3(.0,level-.314,(border-d)*.5),Vector3(side_wall*2.+.13,.639,d+border),cream,MARBLE)
 box(Vector3(.0,level-.316,border),Vector3(side_wall*2.+.24,.543,.188),accent,METAL)
 strip(Vector3(.0,level-.513,border+.093),Vector3(side_wall*2.,.047,.092),PAPER,2.019)
 glass_edge(Vector3(-side_wall,level,border),Vector3(side_wall,level,border),SILVER,true,true)
 # A bookmatched lift wall with inset lettering, no oversized advertising panel.
 var height=high-level-.376
 var brand=logo
 if tag==25589595:brand="Two   ifc"
 if tag==148554945:brand="One   ifc"
 box(Vector3(.0,level+height*.5,bank_z+.311),Vector3(side_wall*2.,height,.351),dark,MARBLE)
 for j in range(-floori(side_wall/.231),floori(side_wall/.231)+1):
  var a=sin(j*1.531)+cos(j*2.17)
  var rise=height*(.826+.062*a)
  var x=.231*j
  box(Vector3(x,high-rise*.5-.399,bank_z+.582),Vector3(.142,rise,.157+.083*a),accent if style!=1 else "687c76",METAL)
 var cy=level+height*.467
 box(Vector3(.0,cy,bank_z+.711),Vector3(side_wall*.983,height*.562,.193),dark,MARBLE)
 text3(brand,Vector3(.0,cy+.165,bank_z+.862),minf(height*.268,1.328),WHITE,.0,side_wall*.877)
 if height>4.11:text3(logo if tag in [25589595,148554945] else "O F F I C E S",Vector3(.0,cy-height*.148,bank_z+.863),.244,"f6dfae",.0,side_wall*.851)
 for s in [-1.,1.]:
  strip(Vector3(s*(side_wall*.538),cy,bank_z+.903),Vector3(.093,height*.577,.139),PAPER,2.329)
  lamp(Vector3(s*side_wall*.491,cy+.961,bank_z+1.983),"ffdea4",1.838,7.624,false,.036)
  for i in 2:plant(Vector3(s*(side_wall*.627+i*1.426),level,border-1.541),1.336,dark)
  for j in range(0,4):
   var p=Vector3(s*(.88+j*2.283),level-.759,bank_z+1.219)
   post(p,.117,.218,dark)
   post(p-Vector3.UP*.116,.099,.031,light_color,BASIC,2.796)
 hull(Vector3(.0,level+1.49,bank_z+.983),Vector3(2.*side_wall,2.968,.124))
 for s in [-1.,1.]:
  var gap=side_wall+s*.07
  hull(Vector3(s*(wide-.212),level+1.49,.0),Vector3(.38,2.976,depth*2.))
  if step_side!=s:hull(Vector3(s*(wide-1.193),level+1.49,.0),Vector3(.774,2.976,depth*2.))
  else:
   hull(Vector3(s*(wide-1.178),level+1.49,(bottom_z+depth+1.433)*.5),Vector3(.799,2.976,depth-bottom_z-1.433))
  var zz=bank_z+1.738
  glass_edge(Vector3(s*side_wall,level,zz-.539),Vector3(s*(wide-.281),level,zz-.539),accent)
  lamp(Vector3(s*side_wall*.382,level-.98,border-.567),light_color,1.899,6.11,false,.045)
 if tag==25589595:upper_reception(level,side_wall,span)
 var x=side_wall+span*.482
 var low=bank_z+1.428
 var up=d-1.492
 x*=-step_side
 circulate("ming",[Vector3(x,level+.024,low),Vector3(x,level+.024,up),Vector3(x+.512*step_side,level+.024,up),Vector3(x+.512*step_side,level+.024,low)],.24,1.067,0)
 circulate("lei",[Vector3(-side_wall+.811,level+.024,low),Vector3(side_wall-.811,level+.024,low),Vector3(side_wall-.811,level+.024,low-.374),Vector3(-side_wall+.811,level+.024,low-.374)],.671,1.261,1)

func timezones(p:Vector3,yaw:float,w:float):
 var a=Basis(Vector3.UP,yaw)
 var h=minf(high-.61,2.992)
 var cy=minf(h-.502,2.231)
 box(p+Vector3.UP*cy,Vector3(w,1.071,.184),dark,WOOD,yaw)
 for j in 3:
  var where=p+a*Vector3((j-1)*w*.301,cy+.094,.12)
  var axis=a*Basis(Vector3.RIGHT,PI*.5)
  part(1,where,Vector3(.651,.079,.651),axis,BRASS,METAL,.0)
  part(1,where+a.z*.04,Vector3(.59,.033,.59),axis,"1c272d",BASIC,.381)
  for k in 12:
   var phi=k*PI/6.
   part(0,where+a*Vector3(.264*sin(phi),.264*cos(phi),.061),Vector3(.011,.039,.007),a*Basis(Vector3.FORWARD,phi),PAPER,BASIC,.773)
  var dial=preload("res://scripts/faceclock.gd").new()
  add_child(dial)
  dial.setup(where+a.z*.067,{"angle":yaw,"zone":[-7,0,1][j]})
  dial.advance(g.air.clock_id,total)
  clockfaces.append(dial)
  text3(["LONDON","HONG KONG","TOKYO"][j],where+a*Vector3(.0,-.456,.014),.088,PAPER,yaw,w*.258)
 strip(p+a*Vector3(.0,cy+.531,.077),Vector3(w,.037,.113),PAPER,1.91,yaw)

func concierge_round(p:Vector3,yaw:float,w:float):
 var a=Basis(Vector3.UP,yaw)
 var r=w*.626
 var centre=p+a*Vector3(.0,.0,-r+.761)
 var finish0="58524c" if style==4 else "284343"
 var h=minf(4.112,high-.442)
 var rear=p-a.z*1.789
 var q=rear+Vector3.UP*1.61
 block(q,Vector3(w*.829,3.23,.316),dark,MARBLE,yaw)
 for i in range(35):
  var pos=rear+a*Vector3((i-17.)*w*.023,1.61,.196)
  box(pos,Vector3(w*.014,3.198,.169),BRASS if i%4 else accent,METAL,yaw)
 box(rear+a*Vector3(.0,2.225,.284),Vector3(w*.726,.994,.157),finish0,MARBLE,yaw)
 text3(logo,rear+a*Vector3(.0,2.396,.387),.32,PAPER,yaw,w*.603)
 text3("C O N C I E R G E",rear+a*Vector3(.0,2.072,.387),.121,PAPER,yaw,w*.619)
 for j in 32:
  var phi=(j-15.5)*1.643/32.
  var sc=yaw+phi
  var b0=Basis(Vector3.UP,sc)
  var pos=centre+Vector3.UP*.0+b0.z*r
  var length0=r*.052
  box(pos+Vector3.UP*.539,Vector3(length0,1.067,.442),finish0,MARBLE,sc)
  box(pos+Vector3.UP*1.089,Vector3(length0*1.103,.094,.581),cream,MARBLE,sc)
  strip(pos+b0*Vector3(.0,.222,.222),Vector3(length0*1.128,.038,.055),WARM_IFC,2.123,sc)
  strip(pos+b0*Vector3(.0,.956,.221),Vector3(length0*1.147,.019,.049),WARM_IFC,1.836,sc)
  box(pos+b0*Vector3(.0,.603,.227),Vector3(.031,.676,.044),BRASS,METAL,sc)
  if j%4==1:hull(pos+Vector3.UP*.522,Vector3(length0*4.23,1.054,.482),sc)
  var pendant=centre+b0.z*(r+.126)+Vector3.UP*(h-.237+.219*sin(phi*6.13))
  post(pendant,.046,.317,PAPER,BASIC,1.778)
  rod(pendant+Vector3.UP*(.14 if details else .172),Vector3(pendant.x,high-.013,pendant.z),.009,BRASS)
 var signpost=p+a*Vector3(.0,.633,1.054)
 box(signpost,Vector3(1.416,.386,.097),dark,METAL,yaw)
 text3("接 待 處   /   Reception",signpost+a.z*.069,.105,PAPER,yaw,1.307)
 visitor("lei",p+a*Vector3(.49,.0,-.442),yaw,"host",1)
 visitor("wai",p+a*Vector3(.728,.0,1.637),yaw+PI+.36,"discuss",4)
 for sg in [-1.,1.]:
  plant(p+a*Vector3((w*.5+.324)*sg,.0,-1.388),1.478,finish0)
  var pos=p+a*Vector3(sg*.738,1.143,.681)
  if sg<.0:monitor(pos,yaw+PI)
  else:magazines(pos,yaw)
 lamp(p+a*Vector3(.0,h-.686,.422),PAPER,2.701,w,true,.044)
const WARM_IFC="ffe2ac"

func upper_reception(level:float,edge:float,span:float):
 # The second counter faces the gallery. Keep the continuous route around
 # the balustrade clear, with the counter against the outer wall.
 var base=Vector3(edge+span-1.814,level,depth*.341)
 var angle=-PI*.5
 var v=Basis(Vector3.UP,angle)
 var width=5.32
 var back=base-v.z*1.273
 block(base+Vector3.UP*.477,Vector3(width,.949,.862),"c1b49b",MARBLE,angle)
 box(base+Vector3.UP*.991,Vector3(width+.124,.094,.976),"eeeae2",MARBLE,angle)
 box(base+v.z*.427+Vector3.UP*.493,Vector3(width-.178,.783,.059),"2e373e",METAL,angle)
 for j in range(43):
  box(base+v*Vector3((j-21.)*.118,.473,.47),Vector3(.049,.749,.063),"a27f53",METAL,angle)
 strip(base+v*Vector3(0.,.92,.51),Vector3(5.312,.031,.051),"ffdb99",2.59,angle)
 box(back+Vector3.UP*1.604,Vector3(width+.819,3.235,.191),"343f41",MARBLE,angle)
 strip(back+v*Vector3(0.,3.108,.221),Vector3(width+.37,.067,.262),"ffdfb3",3.016,angle)
 text3("Two   ifc",back+v*Vector3(.0,2.463,.106),.643,WHITE,angle,3.62)
 text3("禮賓部     CONCIERGE",back+v*Vector3(.0,1.958,.106),.194,PAPER,angle,3.116)
 for s in [-1.,1.]:
  var pc=base+v.x*1.36*s
  box(pc+Vector3.UP*1.243,Vector3(.62,.38,.058),BLACK,METAL,angle)
  post(pc+Vector3.UP*1.115,.041,.184,SILVER)
  lamp(pc+Vector3.UP*2.754,"ffe8bf",1.174,5.327,false,.126)
  plant(base+v.x*3.313*s,.996,dark)
 person("yan",base-v.z*.887,angle)
 for k in [-1.,1.]:
  box(base+v*Vector3(k*2.774,1.207,-1.032),Vector3(.046,2.443,.447),accent,METAL,angle)

func linear_atrium():
 var h=high
 var outer=wide*.638
 var pale="c4cbc9" if style==3 else "e0d7ca"
 var darker="353c40"
 var crown_tone="a28662" if style==2 else "909f9e"
 box(Vector3(0.,h-.168,0.),Vector3(wide*2.,.31,depth*2.),darker,METAL)
 for s in [-1.,1.]:
  var delta=wide-outer
  for i in range(20):
   var k=(float(i)+.5)/20.
   var y=h-.53-1.02*k*k
   var x=s*(outer+delta*k)
   box(Vector3(x,y,.0),Vector3(delta/20.*.66,.243,depth*2.-.06),pale,PANEL)
   if i%5==0:strip(Vector3(x,y-.13,.0),Vector3(.073,.029,depth*1.977),WHITE,1.786)
  for j in range(-6,7):
   var z=j*depth/6.63
   beam(Vector3(outer*s,h-.712,z),Vector3(wide*s,h-1.689,z),.259,.161,crown_tone,METAL)
 var dx=outer/5.
 var dz=depth/9.
 for i in range(-5,5):
  var x=(i+.5)*dx
  for j in range(-9,9):
   var z=dz*(j+.5)
   var shade=["dae1de","e1e1dc","dce2df"][posmod(i*13+j*5,3)]
   box(Vector3(x,h-.407,z),Vector3(dx-.118,.099,dz-.169),shade,PANEL,.0,.164 if (i+j)%2==0 else .094)
   if i in [-5,-2,1,4]:
    strip(Vector3(x,h-.489,z),Vector3(dx*.813,.061,dz-.392),"fff8eb",1.152)
  box(Vector3(i*dx,h-.612,.0),Vector3(.133,.42,depth*2.),crown_tone,METAL)
  if i in [-3,0,3]:strip(Vector3(i*dx,h-.843,.0),Vector3(.081,.051,depth*1.976),"fff0da",2.943)
 for k in range(-9,10):box(Vector3(.0,h-.488,k*dz),Vector3(outer*2.,.27,.117),darker,METAL)
 # Five linked lengths of brushed and edge-lit metal at different heights.
 for i in range(-2,3):
  var spread=wide*.169*i
  for j in range(54):
   var u=2.*j/54.-1.
   var z=u*depth*.668
   var amp=minf((h-gallery_y)*.277,2.451)
   var wave=sin(u*4.218+i*.61)
   var y=h-1.79-amp*(1.-u*u)*(.632+.367*wave)
   var x=spread+.624*wave
   var a=Vector3(x,y,z)
   var tilt=Basis(Vector3.UP,.61+sin(u*3.+i*.47)*.538)
   var drop=.409+.422*(1.-u*u)+.271*wave
   rod(a,Vector3(x,h-.456,z),.009,SILVER)
   part(0,a-Vector3.UP*drop*.5,Vector3(.127,drop,.528),tilt,crown_tone,METAL,.0)
   part(0,a-Vector3.UP*(drop+.034),Vector3(.117,.069,.518),tilt,"ffe2ab",BASIC,2.433)
   if j%9==0:part(0,a-Vector3.UP*drop*.5,Vector3(.137,drop*.864,.068),tilt,"ffefd0",BASIC,2.264)

func coffered_atrium():
 var h=high
 var dx=wide*.4
 var dz=depth/3.
 box(Vector3(.0,h-.106,.0),Vector3(2.*wide,.198,2.*depth),dark,WOOD)
 for i in range(-2,3):
  for j in range(-3,3):
   var p=Vector3(i*dx,h-.262,(j+.5)*dz)
   box(p,Vector3(dx-.163,.121,dz-.163),cream,MARBLE)
   for s in [-1.,1.]:
    var span=p+Vector3(s*(dx*.5-.377),-.216,.0)
    box(span,Vector3(.44,.499,dz-.127),"776046",WOOD)
    strip(span+Vector3(-s*.221,.103,.0),Vector3(.086,.099,dz-.692),PAPER,2.764)
    box(p+Vector3(.0,-.216,s*(dz*.5-.367)),Vector3(dx-.776,.499,.447),"876641",WOOD)
    strip(p+Vector3(.0,-.116,s*(dz*.5-.159)),Vector3(dx-.533,.139,.092),"ffdda1",2.491)
   for k in range(-3,4):
    box(p+Vector3(k*dx*.092,-.104,.0),Vector3(.117,.118,dz-1.511),accent,METAL)
   if abs(i)==2:continue
   if details and p.z<=bank_z+2.94:continue
   var d=minf(3.741,(h-gallery_y)*.61)
   if details and i==0:d=minf(d,(h-gallery_y)*.291)
   var c=p-Vector3.UP*d
   var wt=1.32 if i==0 else .921
   for s in [-1.,1.]:
    rod(c+Vector3(s*.76,.0,.0),p+Vector3(s*.76,.0,.0),.011,BRASS)
   box(c,Vector3(wt*2.409,.077,.079),BRASS,METAL)
   for k in range(-7,8):
    var z=.416+.391*(1.-absf(k/7.))+.093*cos(k*3.5)
    var b0=c+Vector3(k*.164*wt,-.498*z,.0)
    post(b0,.049,z,"ffe5b2",BASIC,1.946)
    post(b0-Vector3.UP*z*.485,.056,.139,BRASS,METAL)
    post(b0+Vector3.UP*z*.472,.056,.124,BRASS,METAL)

# These plans always leave a clear path from the entrance to every cab.
# Work in two bays beyond the central circulation aisle.
func wings(side:float,mid:float):
 var span=clampf((depth-bank_z-4.67)*.81,3.22,8.62)
 var z=(bank_z+depth)*.5+.47
 var offset=clampf(wide*.59,3.04,wide-1.065)
 var finish=minf(4.66,high-.59)
 var eye=Vector3(side*offset,.0,z)
 var reverse=Vector3(-side*offset,.0,z)
 if layout==1:
  # Walnut reading room. Individual book spines and brass-edged shelves.
  var x=side*(wide-.61)
  block(Vector3(x,1.36,z),Vector3(.432,2.72,span),"433027",WOOD)
  var count=clampi(floori(span*1.17),3,10)
  var pitch=span/count
  for i in count+1:
   box(Vector3(x-side*.244,1.35,z-span*.5+i*pitch),Vector3(.375,2.71,.042),"916649",WOOD)
  for j in 6:
   var y=.501+.402*j
   box(Vector3(x-side*.207,y,z),Vector3(.453,.052,span),"976d4f",WOOD)
   strip(Vector3(x-side*.411,y-.035,z),Vector3(.014,.024,span),"ffca82",2.43)
   if j==5:continue
   for i in count:
    for k in 9:
     var seed0=posmod((i+1)*61+j*29+k*43+tag,137)
     var h=.158+seed0*.00118
     var at=Vector3(x-side*.314,y+.026+h*.5,z-span*.5+(i+.108+.081*k)*pitch)
     box(at,Vector3(.166,h,.073*pitch),["b2b1a1","4d423a","683825","878879","d4bf97","3d4f53"][seed0%6],FABRIC)
     box(at+Vector3(-side*.084,h*.21,0),Vector3(.005,.012,.061*pitch),BRASS,METAL)
  var a=reverse
  var n=clampi(roundi(span*.68),2,6)
  var length=n*.79+.24
  block(a+Vector3.UP*.394,Vector3(.84,.77,length),"49312b",WOOD)
  box(a+Vector3.UP*.811,Vector3(1.06,.082,length+.11),"e4c89c",WOOD)
  for j in n:
   var q=a+Vector3(.0,.0,(j-(n-1)*.5)*.79)
   var stool=q+Vector3(side*.762,.0,.0)
   if offset>3.32:
    post(stool+Vector3.UP*.255,.049,.48,BRASS)
    post(stool+Vector3.UP*.51,.233,.074,"8e5f3e",FABRIC)
    hull(stool+Vector3.UP*.26,Vector3(.435,.52,.435))
   post(q+Vector3.UP*1.03,.018,.36,BRASS)
   post(q+Vector3.UP*1.21,.139,.137,"285752",METAL)
   post(q+Vector3.UP*1.136,.123,.019,"ffcf8d",BASIC,2.72)
   box(q+Vector3(side*.218,.88,.091),Vector3(.24,.035,.3),PAPER,PANEL,.13)
  if details:details.study_light(self,a,finish-.12,length)
  else:strip(a+Vector3.UP*(finish-.12),Vector3(.173,.065,length),PAPER,2.8)
  if wide>6.:salon(eye,-side*PI*.5,2,textile,dark,"lin")
  lamp(a+Vector3.UP*1.86,"ffd798",1.33,3.95,false)
 elif layout==2:
  # Winter garden: low enclosed planter, radial bench and suspended halo.
  var r=minf(1.48,minf(offset-1.91,wide-offset-.28))
  var h=minf(finish-(.779 if details else .49),4.91)
  grove(eye,h,rock,2,wide>4.78)
  for i in 36:
   var phi=TAU*i/36.
   var q=eye+Vector3(sin(phi)*r,finish,cos(phi)*r)
   box(q,Vector3(r*.179,.138,.09),BRASS,METAL,phi)
   strip(q-Vector3.UP*.068,Vector3(r*.175,.027,.077),"ffedae",2.74,phi)
   if i%9==0:beam(q,q+Vector3.UP*(high-finish),.018,.018,BRASS)
  var a=reverse+Vector3(.0,.0,-maxf(1.425,span*.31))
  var b=reverse+Vector3(.0,.0,maxf(1.425,span*.31))
  salon(reverse,side*PI*.5,2,"517262","735939","wan")
  for q in [a,b]:
   plant(q,1.245,"e1d8bc")
  if wide>5.7:table_low(reverse+Vector3(side*1.073,.0,.0),.62,cream)
  lamp(eye+Vector3.UP*(finish-.18),"fff2c8",1.387,5.51,false)
 else:
  # Exhibition foyer. Faceted bronze sail, cantilevered fins and a
  # changing city skyline in relief, offset from the lift queue.
  sculpture(eye+Vector3(.0,.0,.35))
  var h=minf(finish,3.9)
  var x=-side*(wide-.594)
  var centre=Vector3(x,h*.5,z)
  block(centre,Vector3(.386,h,span),"193440",METAL)
  var count=roundi(span*9.)
  for i in count:
   var t=(i+.5)/count
   var y=h*(.23+.182*sin(PI*t)+.26*absf(sin(i*354.13+tag)))
   var c=Vector3(x+side*.267,.24+y*.5,z+span*(t-.5))
   box(c,Vector3(.139,y,.704*span/count),BRASS if i%5==0 else "8b9c9e",METAL)
   strip(c+Vector3(side*.079,.0,.0),Vector3(.014,y*.87,.009),"ffdba3",1.45)
  text3("H A R B O U R    /    "+str(1+posmod(tag,19)).pad_zeros(2),centre+Vector3(side*.24,h*.345,.0),.17,PAPER,side*PI*.5,span*.87)
  for j in 11:
   var a=Vector3(side*(wide-.62),h*.5,z+span*(j/10.-.5))
   box(a,Vector3(.48,h,.056),"a97b45",METAL,side*.391)
  if wide>5.65:salon(reverse,side*PI*.5,3,textile,accent,"cho")
  lamp(eye+Vector3.UP*(finish-.11),"ffd9ab",1.723,4.46,true)
 if wide>7.5:
  var dx=side*(wide-1.638)
  var back=Vector3(-dx,.0,bank_z+2.34)
  if back.z<z-span*.5-1.14:grove(back,minf(high-.87,3.88),dark,1)
  if depth-z>span*.5+2.08:
   directory(Vector3(dx,.0,depth-1.22),-side*1.24)
   plant(Vector3(-dx,.0,depth-1.22),1.41,dark)
 if details and wide>=13.8 and depth>=7.8:
  details.office_islands(self,side,z)
 if wide>8. and span>=5.77:
  circulate("wing",[Vector3(.91,.028,z+1.63),Vector3(.91,.028,bank_z+1.82),Vector3(-.91,.028,bank_z+1.82),Vector3(-.91,.028,z+1.63)],.181,1.14,4)

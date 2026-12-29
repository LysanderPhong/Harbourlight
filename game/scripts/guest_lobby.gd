extends "res://scripts/hospitality.gd"
# The hotel address, not the guest's current reservation, determines the foyer.
const PALETTES=[
 ["f3e6cf","614333","3d7061","bd8c5c","茶座大堂"],
 ["e2dacf","283345","456381","c79565","迎宾中庭"],
 ["dddece","284641","9b603d","96b698","花园前厅"],
 ["e4c99b","4a2b26","78312c","a67d5b","阅览廊"]]
var variant=0
var wide=6.
var deep=7.
var high=4.
var stone=""
var timber=""
var velvet=""
var trim=""
var sun
var pane
var concierge=Vector3.ZERO
var lift_x=.0
var route=[]
var facing=1.

func build():
 var id=e.hotel.building_id
 var key=id^(id>>8)^(id>>13)
 facing=-1. if (key&8)==0 else 1.
 variant=posmod(key,4)
 if e.city.fronts.has(id):
  var f=e.city.fronts[id]
  var v=Vector2(sin(f[3]),cos(f[3]))
  var origin=Vector2(f[1],f[2])
  var depth=.0
  var side=.0
  var outline=e.building_data[6] if e.building_data.size()>6 else []
  for j in range(0,outline.size()-1,2):
   var delta=origin-Vector2(outline[j],outline[j+1])
   depth=maxf(depth,delta.dot(v))
   side=maxf(side,absf(delta.cross(v)))
  wide=clampf(side*.654,5.13,11.28)
  deep=clampf(depth*.357,6.14,12.67)
  high=clampf(3.52+e.hotel.tower_height*.028,3.79,6.93)
 var row=PALETTES[variant]
 stone=row[0]
 timber=row[1]
 velvet=row[2]
 trim=row[3]
 detail="G    /    "+row[4]
 start=Vector3(.0,.053,deep-1.82)
 tilt=-.073
 bevel_panels=true
 deck(.0,Vector4(3.62,4.06,high,.584),"ffebc6")
 polish(.0,.163)
 envelope()
 var side=facing
 var z=deep*.16
 var cloud=Vector3.ZERO
 match variant:
  0:
   # A side-facing host desk opens onto a tea salon behind a timber screen.
   desk(Vector3(side*(wide-1.91),.0,z),-side*PI*.5,4.91)
   lounge(-side,z-.76)
   separator(-side,z-2.811)
   lounge(-side,-deep+2.36)
   cloud=Vector3(.0,.0,z)
  1:
   # A freestanding check-in island lets guests pass either end.
   desk(Vector3(.0,.0,-.12),.0,4.07)
   for d in [-1.,1.]:
    lounge(d,deep*.472)
    plant(Vector3(d*(wide-1.06),.0,-deep+1.16),1.53,timber)
   var gap=side*3.115
   route=[Vector3(gap,.0,2.14),Vector3(gap,.0,-deep+1.89)]
   cloud=Vector3(.0,.0,.224)
  2:
   # Two garden islands form a dogleg to the lift and a recessed reception.
   desk(Vector3(side*(wide-2.51),.0,-deep+2.285),.0,3.86)
   grove(Vector3(-side*1.99,.0,.259),minf(5.,high-.736),timber,2,true)
   grove(Vector3(side*(wide-1.18),.0,deep*.547),high*.605,timber,1)
   lounge(side,.0)
   lift_x=-side*2.323
   cloud=Vector3(.0,.0,deep*.54)
  3:
   desk(Vector3(-side*(wide-1.936),.0,-deep*.294),side*PI*.5,3.58)
   for d in [-1.,1.]:
    library_bay(d,deep*.53)
   lounge(side,-deep*.26)
   separator(side,.623)
   cloud=Vector3(.0,.0,-.761)
 if route.is_empty():route=[Vector3(.0,.0,1.2),Vector3(.0,.0,-deep+1.92)]
 route.append(Vector3(lift_x,.0,-deep+1.92))
 if wide>8.31 and deep>9.17:
  # A long frontage accommodates a second arrival lounge, clear of the
  # registration queue, and divides the vista with a planted colonnade.
  var near_z=deep-3.285
  var d=-side if variant==2 else side
  if variant!=3:
   var seat=Vector3(d*4.039,.0,near_z)
   salon(seat,PI,3,velvet,timber,"cho","chat")
   table_low(seat-Vector3.BACK*1.42,1.09,stone)
   salon(seat-Vector3.BACK*2.716,.0,2,trim,timber)
  for sign0 in [-1.,1.]:
   var x=sign0*4.17
   var z0=near_z if sign0!=d and variant!=3 else -deep+3.76
   if variant==2 and sign0==side:continue
   if variant==3 and sign0==-side:continue
   var p=Vector3(x,.0,z0)
   grove(p,minf(4.28,high-.717),timber,2,true)
   lamp(p+Vector3.UP*(high-.67),"ffe6c4",1.18,4.56)
 elevator()
 fixture(cloud)
 sun=daylight()
 adapt()

func envelope():
 block(Vector3(.0,-.127,.0),Vector3(wide*2.,.254,deep*2.),stone,WOOD if variant==3 else MARBLE)
 block(Vector3(.0,high+.08,.0),Vector3(wide*2.,.16,deep*2.),stone,PANEL)
 block(Vector3(.0,high*.5,-deep-.087),Vector3(wide*2.,high,.174),timber,WOOD)
 hull(Vector3(.0,high*.5,deep+.083),Vector3(wide*2.,high,.166))
 var n=ceili(2.*deep/2.431)
 for d in [-1.,1.]:
  block(Vector3(d*(wide+.093),high*.5,.0),Vector3(.186,high,deep*2.),stone,PANEL)
  box(Vector3(d*(wide-.046),.212,.0),Vector3(.092,.424,deep*2.),timber,WOOD)
  box(Vector3(d*(wide-.046),.439,.0),Vector3(.096,.032,deep*2.),BRASS,METAL)
  for i in n:
   var at=Vector3(d*(wide-.085),.0,-deep+(i+.5)*deep*2./n)
   box(at+Vector3.UP*high*.5,Vector3(.18,high,.354),timber,WOOD)
   box(at+Vector3.UP*high*.5,Vector3(.193,high,.103),BRASS,METAL)
   box(at+Vector3.UP*2.241,Vector3(.235,.934,.227),trim,METAL)
   strip(at+Vector3(-d*.118,2.241,.0),Vector3(.117,.691,.143),"ffdb91",2.51)
   var under=Vector3(d*wide*.586,high-.09,at.z)
   box(under,Vector3(.139,.18,.139),timber,METAL)
   strip(under-Vector3.UP*.096,Vector3(.119,.017,.119),"ffe7c4",3.18)
  for x in [1.38,1.445]:
   box(Vector3(x*d,.002,.0),Vector3(.025,.004,deep*2.),trim,METAL)
  for j in 7:
   var x=(wide-1.539-j*.141)*d
   box(Vector3(x,high-.164,.0),Vector3(.074,.286+.131*cos(j*.75),deep*2.),timber,WOOD)
  strip(Vector3((wide-2.651)*d,high-.025,.0),Vector3(.097,.043,deep*2.),"ffdfaf",1.993)
  for i in 3:
   lamp(Vector3(wide*.415*d,3.123,(i-1)*deep*.671),"ffebcd",2.11,wide*.56+5.36)
 if DisplayServer.get_name()=="headless" or not b.mats.has("citypane"):return
 var obj=MeshInstance3D.new()
 obj.layers=2
 obj.mesh=QuadMesh.new()
 obj.mesh.size=Vector2(2.*wide,high)
 obj.mesh.center_offset=Vector3(.0,high*.5,deep)
 obj.mesh.flip_faces=true
 pane=b.mats.citypane.duplicate()
 pane.set_shader_parameter("upper",Vector3(wide,high,deep))
 pane.set_shader_parameter("lower",Vector3(-wide,.0,-deep))
 pane.set_shader_parameter("eye",Vector3(.0,1.62,.0))
 obj.mesh.material=pane
 obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(obj)
 e.threshold=preload("res://scripts/threshold.gd").new()
 e.room.add_child(e.threshold)
 e.threshold.build(e,2,pane,[high,1])
 g.air.threshold=e.threshold
 var grid=ceili(wide/1.289)
 for i in range(-grid,grid+1):
  box(Vector3(i*wide/grid,high*.5,deep-.095),Vector3(.084,high,.19),timber,METAL)
 for y in [.13,2.845,high-.042]:
  box(Vector3(.0,y,deep-.105),Vector3(2.*wide,.076,.22),timber,METAL)
 for d in [-1.,1.]:post(Vector3(.156*d,1.13,deep-.297),.017,.74,BRASS)

func desk(p,angle,length):
 var axis=Basis(Vector3.UP,angle)
 concierge=p+axis.z*1.34
 block(p+Vector3.UP*.519,Vector3(length,1.028,.887),timber,WOOD,angle)
 box(p+Vector3.UP*1.079,Vector3(length+.053,.108,.977),stone,MARBLE,angle)
 var n=ceili(length/.115)
 for j in n:
  box(p+axis*Vector3(((j+.5)/n-.5)*length,.53,.46),Vector3(.064,.801,.058),trim,WOOD,angle)
 strip(p+axis*Vector3(.0,.98,.473),Vector3(length,.034,.038),"ffdaa3",1.908,angle)
 box(p+axis*Vector3(.0,.558,.497),Vector3(2.351,.456,.044),timber,WOOD,angle)
 text3("禮 賓    /    RECEPTION",p+axis*Vector3(.0,.563,.522),.142,PAPER,angle,2.12,true,MTR_SUNG_BASE)
 for d in [-1.,1.]:
  var q=p+axis*Vector3(d*length*.299,1.141,.129)
  monitor(q,angle+PI)
  magazines(q+axis*Vector3(-d*.604,.0,.0),angle,2)
  visitor("yan" if d<0 else "wai",q-Vector3.UP*1.141-axis.z*1.052-axis.x*d*.411,angle,"host",2+variant)
 var top=p+Vector3.UP*1.138
 post(top+Vector3.UP*.133,.11,.266,velvet,MARBLE)
 for k in 11:
  var stem=top+Vector3(.214*cos(k*2.4),.498+.155*sin(k*1.2),.23*sin(k*2.4))
  rod(top+Vector3.UP*.22,stem,.006,"305140")
  part(2,stem,Vector3(.114,.11,.139),Basis.IDENTITY,PAPER if k%3 else "d38f6f",FABRIC,.0)

func lounge(d,z):
 var p=Vector3(d*(wide-.903),.0,z)
 salon(p,-d*PI*.5,3,velvet,timber,"lin" if d<0 else "chi")
 table_low(p-Vector3.RIGHT*d*1.253,.92,stone)
 lantern_post(p+Vector3.BACK*1.573)
 plant(p-Vector3.BACK*1.538,1.28,timber)
func separator(d,z):
 var n=ceili((wide-1.986)/.173)
 for i in n:
  var x=(wide-.163*i-.184)*d
  box(Vector3(x,high*.5,z),Vector3(.071,high,.153),timber,WOOD)
  box(Vector3(x,2.141,z),Vector3(.076,.11,.157),BRASS,METAL)
 hull(Vector3(d*(wide-.086*n),high*.5,z),Vector3(n*.168,high,.151))
func library_bay(d,z):
 var at=Vector3(d*(wide-.58),.0,z)
 var a=-d*PI*.5
 var axis=Basis(Vector3.UP,a)
 block(at+Vector3.UP*1.627,Vector3(3.541,3.254,.382),timber,WOOD,a)
 for j in 6:
  var shelf=at+axis*Vector3(.0,.543+j*.436,.216)
  box(shelf,Vector3(3.503,.056,.375),trim,WOOD,a)
  strip(shelf+axis*Vector3(.0,.389,.108),Vector3(3.319,.025,.024),"ffe6aa",1.836,a)
  for k in 39:
   var h=.269+.052*sin(k*1.77+j)
   var v=shelf+axis*Vector3((k-19)*.086,h*.5+.031,.082)
   box(v,Vector3(.082,h,.178),[trim,velvet,BRASS,"8d6647","384155"][posmod(k*7+j,5)],PANEL,a)
   box(v+axis.z*.092,Vector3(.075,.012,.007),PAPER,PANEL,a)
 gallery_table(d,z)
func gallery_table(d,z):
 var p=Vector3((wide-2.11)*d,.0,z)
 block(p+Vector3.UP*.391,Vector3(.781,.779,2.581),timber,WOOD)
 box(p+Vector3.UP*.794,Vector3(.823,.066,2.649),stone,MARBLE)
 for i in 4:magazines(p+Vector3(.0,.83,(i-1.5)*.512),.138*i,2+i)

func elevator():
 var p=Vector3(lift_x,.0,-deep+.096)
 box(p+Vector3.UP*1.51,Vector3(2.873,3.01,.217),trim,METAL)
 for d in [-1.,1.]:
  box(p+Vector3(d*.562,1.312,.121),Vector3(1.117,2.624,.127),"857667",METAL)
  strip(p+Vector3(d*1.282,1.507,.119),Vector3(.023,2.94,.022),"fff0cc",2.505)
 text3("↑   客 房   /   ROOMS",p+Vector3(0.,2.829,.114),.142,WHITE,.0,2.23,true,MTR_SUNG_BASE)
 for d in [-1.,1.]:
  var x=lift_x+d*1.822
  if absf(x)>wide-.3:continue
  box(Vector3(x,1.223,-deep+.051),Vector3(.152,.384,.1),trim,METAL)
  strip(Vector3(x,1.214,-deep+.104),Vector3(.057,.057,.021),"ffe5b6",2.15)
func fixture(p):
 var r=minf(1.571,wide*.161)
 var base=high-.831
 for i in 42:
  var phi=TAU*i/42.
  var y=base+.32*cos(phi*2.)
  var at=p+Vector3(r*sin(phi),y,r*cos(phi))
  rod(at,at+Vector3.UP*(high-y),.004,BRASS)
  post(at,.041,.45,BRASS)
  post(at-Vector3.UP*.124,.047,.293,"ffe2a4",FABRIC,1.771)
 lamp(p+Vector3.UP*base,"ffdeac",1.73,6.383)
func adapt():
 super.adapt()
 mood(.761)
 if not sun:return
 sun.rotation=Basis.looking_at(Vector3(.423,-.311,-1.).normalized(),Vector3.UP).get_euler()
 sun.light_color=Color("ffd6a1")
 sun.light_energy=[2.39,2.71,.591,.0][g.air.clock_id]
 if pane:pane.set_shader_parameter("night",g.air.night)
func tick(dt:float):
 total+=dt
 traffic(dt)
func fit(p:Vector3):
 return Vector3(clampf(p.x,.28-wide,wide-.28),clampf(p.y,.249,high-.262),clampf(p.z,.356-deep,deep-.289))
func action():
 g.change_time(posmod(g.air.clock_id+1,4),false,true)
 g.notice("在酒店休息到  "+g.air.LABELS[g.air.clock_id])
 g.sound.cue("chime")
 g.fade_in(.59)
func hints()->String:
 return "F 入住与退房    ·    Q 休息    ·    E 出门"

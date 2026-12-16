extends "res://scripts/hospitality.gd"

const END_A=12.117
const END_B=-31.118
const JOINT=-9.5
const WIDTH=1.713
const DOOR_Z=[10.328,-12.343]
const PITCH=1.047
const INK="1a2732"
const SAND="e8e0ca"
const CREAM="ebe7d9"
const NAVY="1f3751"
const RUBY="804249"
const SKY="d5e4ff"
const ALLOY="a5abab"
const OAK="a8754f"
const GREEN="2a585e"
const GREY="70828b"
const COACH_NAMES=["一等座","二等座"]
const ROUTE=preload("res://scripts/express_view.gd")
var journey
var first_class=false
var stock_type=0
var units=preload("res://scripts/carriage_finish.gd").new()
var edge=.0
var heading=.0
var route=[]
var seats0=[]
var occupied=[]
var seat=-1
var gaze=.0
var dwell=7.5
var run_time=.0
var travel=.0
var speed=.0
var length0=30.
var destination=""
var arrival=false
var outbound=true
var last_event=-1
var heading_text=[]
var progress=[]
var moving_door=[]
var door_coverage=1.
var parked=true
var record_open=false
var crew=0
var choice_cache=-1
var idle=.0
var day_level=1.
var glints=[]
var name_board=[]
var motion_origin=.0
var direction=1.
var leads=[]
var local_clock=0
var floor_mat
var gate_gap=0.
var parked_return=false
var day_key=-1
var glare_mat
var is_spacious=true
var marquee_tick=-1
var last_report=""
var seat_rows=[]
var led_left=[]
var track_alarm=false
var glass_factor=.0
var stop_display=-1

func build():
 radius=325.
 trace_layout="xrl"
 theme=NAVY
 deck(.0,Vector4(2.1,1.12,2.4,.457),SAND)
 route=e.wek_board
 stock_type=route[6] if route.size()>6 else 0
 units.init(b)
 first_class=e.wek_coach==8
 outbound=not e.wek_way_back
 destination=route[1] if outbound else "香港西九龙"
 length0=float(route[5])
 detail=route[0]+"   ·   往 "+destination
 start=Vector3(.0 if first_class else -.137,.033,DOOR_Z[int(first_class)])
 look=0.
 tilt=-.031
 for body_id in 2:
  var front=END_A if body_id==0 else JOINT-1.054
  var last=JOINT+1.054 if body_id==0 else END_B
  structure(body_id,front,last)
  seating(body_id,front,last)
  vestibule(body_id,front,last)
 gangway()
 units.finish(self)
 shell_finish()
 for x in [-1.,1.]:
  for departure_z in DOOR_Z:
   var at=Vector3(x*WIDTH,1.066,departure_z)
   hull(at,Vector3(.177,2.243,1.538))
   fit_door(at,x)
 journey=ROUTE.new()
 add_child(journey)
 journey.build(self)
 g.sound.cue("ticket",-3.)
 adapt()

func adapt():
 g.cam.far=radius
 if not journey:return
 var clk=g.air.clock_id
 g.air.env.ambient_light_color=Color(["deeaff","f7dfcd","d3ddf1","b4c5da"][clk])
 day_level=[.317,.276,.225,.189][clk]
 g.air.env.ambient_light_energy=day_level
 g.air.env.fog_enabled=false
 mood([.842,.918,.976,1.028][clk],false,.0)
 day_key=clk
 journey.time_of_day(clk)
func fit(q:Vector3):
 var width=.704 if absf(q.z-JOINT)<1.317 else WIDTH-.171
 return Vector3(clampf(q.x,-width,width),clampf(q.y,.28,2.157),clampf(q.z,END_B+.264,END_A-.256))
func structure(body_id:int,near_z:float,far_z:float):
 var middle=(near_z+far_z)*.5
 var len_z=near_z-far_z
 var diff=Vector3(.0,.0,middle)
 var rich=body_id==1
 var accent=RUBY if rich else NAVY
 box(diff-Vector3.UP*.135,Vector3(3.583,.254,len_z),GREY,FABRIC)
 box(diff+Vector3.UP*2.516,Vector3(3.523,.231,len_z),CREAM,PANEL)
 box(diff+Vector3.UP*2.37,Vector3(1.076,.126,len_z),"ebebe7",PANEL)
 for s in [-1.,1.]:
  var x=s*WIDTH
  var p=Vector3(x,.0,middle)
  var trim="bd9363" if rich else "738897"
  box(Vector3(-.221+s*.333 if not rich else s*.411,.0,middle),Vector3(.024,.011,len_z),trim,METAL)
  box(Vector3(.473*s,2.319,middle),Vector3(.094,.082,len_z),ALLOY,METAL)
  strip(Vector3(.542*s,2.345,middle),Vector3(.071,.041,len_z),PAPER,1.421)
  box(Vector3(.672*s,2.371,middle),Vector3(.059,.034,len_z),INK,METAL)
  box(Vector3(.86*s,2.332,middle),Vector3(.239,.061,len_z),SAND,PANEL)
  strip(Vector3(.889*s,2.292,middle),Vector3(.151,.031,len_z),PAPER,2.554)
  part(0,Vector3(1.367*s,2.225,middle),Vector3(.829,.185,len_z),Basis(Vector3.FORWARD,-s*.296),SAND,PANEL,.0)
  var n=11 if rich else 14
  var pitch0=1.258 if rich else 1.038
  var za=near_z-4.879-.312+pitch0*.5
  var zb=za-n*pitch0
  var length=za-zb
  var ctr=(za+zb)*.5
  var center=Vector3(x,.0,ctr)
  block(center+Vector3.UP*.357,Vector3(.17,.719,length),CREAM,PANEL)
  box(center+Vector3.UP*1.912,Vector3(.162,.763,length),CREAM,PANEL)
  box(center+Vector3(-s*.076,.729,.0),Vector3(.223,.082,length),SAND,MARBLE)
  box(center+Vector3(-s*.147,.659,.0),Vector3(.147,.054,length),trim,METAL)
  box(center+Vector3(-s*.328,1.82,.0),Vector3(.634,.073,length),ALLOY,METAL)
  box(center+Vector3(-s*.326,1.866,.0),Vector3(.613,.028,length),GREY,FABRIC)
  box(center+Vector3(-s*.646,1.831,.0),Vector3(.113,.146,length),CREAM,PANEL)
  strip(center+Vector3(-s*.637,1.757,.0),Vector3(.04,.037,length),"ffe1b4",1.719)
  box(center+Vector3(-s*.703,1.877,.0),Vector3(.02,.057,length),trim,METAL)
  var w=length/n
  for j in n:
   var z=za-w*(j+.5)
   var v=Vector3(x,1.139,z)
   box(v+Vector3(.0,.0,w*.5),Vector3(.187,.917,.211),SAND,PANEL)
   var offset=-s*.024
   for sign0 in [-1.,1.]:
    box(v+Vector3(offset,.426*sign0,.0),Vector3(.109,.039,w-.127),BLACK,METAL)
    box(v+Vector3(offset,.0,(w*.5-.094)*sign0),Vector3(.119,.888,.024),INK,METAL)

   glazing_stops.append(Transform3D(Basis(Vector3.UP,-s*PI*.5).scaled_local(Vector3(w+.007,.883,1.)),v-Vector3(s*.089,.0,.0)))
   var k=Vector3(x-s*.13,1.628,z)
   var shade=.066+.107*(.5+.5*sin(j*7.9743+s*1.132))
   box(k-Vector3.UP*shade*.5,Vector3(.049,shade,w-.157),CREAM,FABRIC)
   box(k-Vector3.UP*shade,Vector3(.058,.032,w-.163),ALLOY,METAL)
   var rack=k+Vector3(-s*.438,.413,.0)
   box(rack,Vector3(.033,.393,.048),ALLOY,METAL)
   if (j+body_id+int(s))%3==0:
    var loc=Vector3(x-s*.332,1.993,z-.052)
    valise(loc,s,j+body_id+2)
   if j%2==0:
    var lamp0=lamp(Vector3(s*.787,2.134,z),PAPER,.789,3.718,j==6 and s<.0,.051)
    lamp0.omni_attenuation=.931
    glints.append(lamp0)
  for run in [[za,near_z],[far_z,zb]]:
   var len_side=run[1]-run[0]
   if run[0]==za:
    var door_z=DOOR_Z[body_id]
    for q in [[za,door_z-.734],[door_z+.734,near_z]]:
     block(Vector3(x,1.17,(q[0]+q[1])*.5),Vector3(.211,2.432,q[1]-q[0]),CREAM,PANEL)
   else:
    block(Vector3(x,1.179,(run[0]+run[1])*.5),Vector3(.216,2.454,len_side),CREAM,PANEL)
 for j in 13:
  var zz=near_z-(j+.5)*len_z/13.
  box(Vector3(.0,2.302,zz),Vector3(.912,.029,.032),ALLOY,METAL)
  for s in [-1.,1.]:
   for k in 3:
    box(Vector3(s*(.651+.034*k),2.294,zz),Vector3(.019,.023,1.041),INK,METAL)
  if j%3==0:
   post(Vector3(.0,2.288,zz),.088,.038,ALLOY,METAL)
   post(Vector3(.0,2.264,zz),.055,.044,"ffedd9",BASIC,1.396)
func valise(p:Vector3,s:float,num:int):
 var code=["33585b","865555","6e8065","535773","2c3942","ba7b4e","d9d5cb"][posmod(num,7)]
 box(p,Vector3(.44,.223,.674),code,FABRIC)
 for n in [-1.,1.]:
  box(p+Vector3(.0,.0,n*.282),Vector3(.451,.227,.026),CHARCOAL,METAL)
 box(p+Vector3(-s*.217,.067,.0),Vector3(.033,.058,.24),BLACK,METAL)
 for j in range(-4,5):
  box(p+Vector3(-s*.226,-.027,j*.052),Vector3(.023,.113,.017),code,PANEL)

func seating(body_id:int,front:float,last:float):
 var rich=body_id==1
 var rows=11 if rich else 14
 var space=1.258 if rich else 1.038
 var xs=[-1.228,-.664,.664,1.228] if rich else [-1.319,-.837,.362,.844,1.326]
 var people=["cho","chi","wan","lei","wing","wai","yan","yat","kwan","ming","lin","ho"]
 var letters="ACDF" if rich else "FDCBA"
 for j in rows:
  var z=front-4.879-j*space
  var y=.0
  var i=0
  for s in [-1.,1.]:
   var count=2 if s<0. or rich else 3
   var spacing=.564 if rich else .482
   var span=spacing*count
   var x0=s*(.946 if rich else (1.078 if s<0. else .844))
   var center=Vector3(x0,.0,z)
   hull(center+Vector3(.0,.562,.092),Vector3(span,1.14,.627))
   box(center+Vector3.UP*.276,Vector3(span-.127,.113,.381),INK,METAL)
   for side in [-1.,1.]:
    box(center+Vector3(side*(span*.38),.173,.122),Vector3(.094,.377,.331),ALLOY,METAL)
    box(center+Vector3(side*(span*.38),.053,.081),Vector3(.147,.084,.55),INK,METAL)
   for k in count+1:
    var at=center+Vector3((k-count*.5)*spacing,.0,.0)
    invisible_proxy=true
    box(at+Vector3(.0,.553,.037),Vector3(.057,.284,.256),GREY,METAL)
    box(at+Vector3(.0,.697,.056),Vector3(.069,.079,.493),OAK if rich else INK,WOOD if rich else PANEL)
    box(at+Vector3(.0,.623,-.14),Vector3(.063,.044,.061),BRASS,METAL)
    invisible_proxy=false
    units.place("arm1" if rich else "arm2",at,"ffffff")
   var sign0=Vector3(s*1.003,1.811,z)
   var angle=-s*PI*.5
   var codes=("%02d"%int(j+1))+("  A   C" if rich else "  D   F") if s<0. else ("%02d"%int(j+1))+("  D   F" if rich else "  A   B   C")
   var t=text3(codes,sign0,.067,INK,angle,.523)
   t.visibility_range_end=9.
   for k in count:
    var p=Vector3(xs[i],.0,z)
    invisible_proxy=true
    seat_unit(p,spacing,rich)
    invisible_proxy=false
    var tone=["c65f2c","636769","a6312a","868581","da652b"][posmod(j*3+i+roundi(sin(i*14.19+j*13.74)),5)]
    if rich:tone="803043"
    if stock_type>0:tone="24476a" if not rich else "913c3c"
    units.place(("fx" if stock_type==1 else "vx")+("1" if rich else "2"),p,tone)
    var num="%02d"%int(j+1)+letters[i]
    var taken=(posmod(i*37+j*11+7*body_id,13) in [2,5,9] or (j==3 and k==0)) and j!=0
    if k==0 and j in [1,4]:taken=false
    if (i==0 or i==count+1 or i==xs.size()-1) and j==2:taken=false
    if taken:
     var id=posmod(j*19+i*7+body_id*4,12)
     var person0=e.add_passenger(people[id],p+Vector3(.0,.484,.035),PI,true,false,self)
     e.occupants.append(person0)
     person0.journey_read(b,["chat","article","book","news"][id%4],.0,person0.phase_offset)
     person0.set_deck(.0,.468)
     person0.animate(.04,.0,false,false,.0)
    seats0.append([p,num,taken,body_id,i==0 or i==xs.size()-1])
    i+=1

func seat_unit(p:Vector3,w:float,rich:bool):
 var fabric=RUBY if rich else NAVY
 var sheet="bb9b70" if rich else "476084"
 var pol="272a2c" if rich else "91a0a7"
 var sw=w-.031
 var lean=Basis(Vector3.RIGHT,.123)
 box(p+Vector3(.0,.426,.0),Vector3(sw,.142,.511),fabric,FABRIC)
 box(p+Vector3(.0,.401,-.229),Vector3(sw,.128,.112),fabric,FABRIC)
 part(0,p+Vector3(.0,.881,.242),Vector3(sw,.932,.147),lean,pol,PANEL,.0)
 part(0,p+Vector3(.0,.889,.168),Vector3(sw-.053,.879,.119),lean,fabric,FABRIC,.0)
 for s in [-1.,1.]:
  part(0,p+Vector3(s*(sw*.5-.043),.961,.129),Vector3(.087,.706,.166),lean,fabric,FABRIC,.0)
  part(0,p+Vector3(s*(sw*.5-.081),1.198,.117),Vector3(.111,.286,.196),lean,fabric,FABRIC,.0)
 part(0,p+Vector3(.0,1.244,.241),Vector3(sw-.019,.269,.221),lean,fabric,FABRIC,.0)
 part(0,p+Vector3(.0,1.281,.252),Vector3(sw-.087,.196,.247),lean,SAND,FABRIC,.0)
 part(0,p+Vector3(.0,1.219,.13),Vector3(sw-.084,.203,.068),lean,SAND,FABRIC,.0)
 part(0,p+Vector3(.0,1.293,.379),Vector3(.089,.022,.014),lean,sheet,FABRIC,.0)
 part(0,p+Vector3(.0,.923,.343),Vector3(sw-.079,.367,.056),lean,"a7afaf",PANEL,.0)
 part(0,p+Vector3(.0,.941,.372),Vector3(sw-.104,.297,.027),lean,"ced0cb",PANEL,.0)
 part(0,p+Vector3(.0,1.077,.409),Vector3(.118,.031,.033),lean,CHARCOAL,METAL,.0)
 part(0,p+Vector3(.0,.593,.342),Vector3(sw-.098,.222,.057),lean,INK,FABRIC,.0)
 part(0,p+Vector3(-.027,.691,.349),Vector3(sw-.232,.108,.021),lean,SAND,PANEL,.0)
 box(p+Vector3(.0,.697,.369),Vector3(sw-.128,.022,.043),pol,METAL)
 for sign0 in [-1.,1.]:
  box(p+Vector3(sign0*.097,.233,.373),Vector3(.056,.047,.127),GREY,METAL)

func vestibule(id:int,start_z:float,end_z:float):
 var col=OAK if id==1 else SAND
 for z in [start_z-3.722,end_z+1.445]:
  var side=1. if z>start_z-4. else -1.
  var center=.0 if id==1 else -.22
  for s in [-1.,1.]:
   var width0=1.671-.572-center*s
   var p=Vector3(center+s*(.572+width0*.5),1.17,z)
   block(p,Vector3(width0,2.382,.11),col,WOOD if id==1 else PANEL)
   box(p+Vector3(.0,.04,-side*.064),Vector3(width0-.141,2.024,.092),CREAM,PANEL)
   box(p+Vector3(.0,.067,-side*.118),Vector3(width0-.216,.984,.021),GREY,GLASS)
   box(p+Vector3(-s*width0*.5,.0,.0),Vector3(.067,2.374,.167),ALLOY,METAL)
   rod(p+Vector3(-s*width0*.311,-.573,-side*.169),p+Vector3(-s*width0*.311,.611,-side*.169),.0164,SILVER)
  box(Vector3(center,2.228,z),Vector3(1.18,.288,.184),SAND,PANEL)
  for d in [-1.,1.]:
   var pos=Vector3(center,2.203,z+.123*d)
   box(pos,Vector3(1.131,.211,.067),INK,PANEL)
   var code=text3(destination,pos+Vector3(.0,.0,d*.039),.117,AMBER,PI if d<0. else .0,1.047)
   heading_text.append(code)
   strip(pos+Vector3(.0,-.119,.0),Vector3(1.128,.02,.12),PAPER,1.474)
  var angle=PI if side>0. else .0
  var sign0=Vector3(1.103,1.741,z-side*.124)
  var plate=text3("1     一 等 座" if id==1 else "2     二 等 座",sign0,.106,NAVY,angle,.794)
  plate.shaded=true
 for lim in [start_z,end_z]:
  var head=1 if lim==start_z else -1
  if absf(lim-JOINT)<1.5:continue
  block(Vector3(.0,1.218,lim),Vector3(3.521,2.512,.194),CREAM,PANEL)
  box(Vector3(.0,1.041,lim-head*.106),Vector3(1.176,2.102,.183),ALLOY,METAL)
  box(Vector3(.0,1.124,lim-head*.204),Vector3(.96,1.997,.081),GREY,METAL)
  box(Vector3(.0,1.343,lim-head*.249),Vector3(.706,.974,.026),"30404b",PANEL)
  var f=PI if head>0 else .0
  panel(Vector3(.0,2.229,lim-head*.193),1.871,"旅客列車    /    "+route[0],"HIGH SPEED RAIL",f,AMBER,.338,INK)
  for k in [-1.,1.]:
   var nose=Vector3(k*1.126,1.379,lim-head*.143)
   box(nose,Vector3(.74,1.203,.094),GREY,METAL)
   box(nose-Vector3.BACK*head*.074,Vector3(.69,1.153,.066),NAVY,PANEL)
   text3("香港西九龍",nose+Vector3(.0,.247,-head*.119),.092,PAPER,f,.631)
   text3("HONG KONG",nose+Vector3(.0,.131,-head*.119),.041,SKY,f,.641)
   text3("↕",nose+Vector3(.0,-.033,-head*.119),.127,AMBER,f,.619)
   text3(route[1],nose+Vector3(.0,-.224,-head*.119),.093,PAPER,f,.622)
   text3(route[2],nose+Vector3(.0,-.352,-head*.119),.058,SKY,f,.628)
 for u in [start_z-1.866,end_z+.939]:
  var beam0=lamp(Vector3(-.132,2.174,u),PAPER,2.428,4.927,id==0,.029)
  beam0.omni_attenuation=.971
 var p=Vector3(1.074,.0,start_z-3.067)
 block(p+Vector3.UP*.133,Vector3(1.084,.24,.751),ALLOY,METAL)
 for z in [-.371,.371]:
  box(p+Vector3(.0,.838,z),Vector3(1.073,1.584,.081),CREAM,PANEL)
 for k in 3:
  var y=.296+k*.542
  box(p+Vector3(.0,y,.0),Vector3(1.087,.042,.73),ALLOY,METAL)
  valise(p+Vector3(.0,y+.147,.0),1.,k+1+id)
  rod(p+Vector3(-.516,y+.063,.314),p+Vector3(-.516,y+.063,-.314),.024,"728189")

func gangway():
 var z=JOINT
 box(Vector3(.0,-.117,z),Vector3(1.421,.232,2.164),INK,FABRIC)
 for s in [-1.,1.]:
  block(Vector3(.793*s,1.18,z),Vector3(.211,2.361,2.438),INK,PANEL)
  for t in [-1.,1.]:
   block(Vector3(1.231*s,1.183,z+1.137*t),Vector3(1.146,2.393,.176),CREAM,PANEL)
  rod(Vector3(s*.622,.893,z-.968),Vector3(s*.622,.893,z+.968),.026,ALLOY)
  strip(Vector3(s*.623,2.046,z),Vector3(.068,.034,2.041),PAPER,1.327)
 for j in 18:
  var pos=z-1.021+j*.12
  box(Vector3(.0,.008,pos),Vector3(1.442,.022,.041),"60676b",METAL)
  for s in [-1.,1.]:
   box(Vector3(s*.681,1.201,pos),Vector3(.091,2.431,.058),GREY,FABRIC)
 box(Vector3(.0,2.274,z),Vector3(1.39,.349,2.202),INK,PANEL)
 lamp(Vector3(.0,1.883,z),SKY,1.643,3.183,false,.03)

func fit_door(at:Vector3,x:float):
 var angle=PI*-.5*x
 var el=Node3D.new()
 add_child(el)
 el.position=at
 el.rotation.y=angle
 var base=at-Vector3.UP*1.051
 for s in [-1.,1.]:
  box(at+Vector3(-.041*x,.0,.736*s),Vector3(.288,2.144,.129),INK,PANEL)
  rod(base+Vector3(-.252*x,.713,.784*s),base+Vector3(-.252*x,1.737,.784*s),.023,ALLOY)
 box(at+Vector3(.0,1.172,.0),Vector3(.267,.367,1.552),ALLOY,METAL)
 strip(at+Vector3(-.11*x,1.021,.0),Vector3(.147,.061,1.345),JADE,1.943)
 strip(base+Vector3(-.15*x,.0,.0),Vector3(.164,.024,1.428),AMBER,.747)
 var item=load("res://scripts/interior.gd").new()
 item.e=e
 item.g=g
 item.finishes(b)
 el.add_child(item)
 for pair in [[.0,-.649,1.402,.829],[.0,.866,1.402,.38],[.51,.218,.392,.895],[-.51,.218,.392,.895]]:
  item.box(Vector3(pair[0],pair[1],.0),Vector3(pair[2],pair[3],.151),SAND,PANEL)
 for s in [-1.,1.]:
  item.box(Vector3(s*.358,.229,.0),Vector3(.068,.953,.166),INK,METAL)
  item.box(Vector3(.0,.229+.461*s,.0),Vector3(.732,.063,.159),INK,METAL)
 item.box(Vector3(.0,.24,.0),Vector3(.661,.888,.027),"99b8be",GLASS)
 item.box(Vector3(.0,-.876,.086),Vector3(1.315,.317,.063),ALLOY,METAL)
 item.bake()
 moving_door.append([el,at,x])
 var cap=Vector3(1.479*x,2.146,at.z)
 var label0=text3("車門   /   DOOR",cap,.096,INK,angle,1.216)
 label0.shaded=true
func locate():
 var p=local()
 var best=1.e6
 var idx=-1
 for i in seats0.size():
  var pos=seats0[i]
  if pos[2] or not pos[4]:continue
  var d=absf(p.z-pos[0].z)+.16*absf(p.x-pos[0].x)
  if d<best:
   best=d
   idx=i
 return idx
func focus_camera():
 if seat<0:return false
 var p=seats0[seat][0]
 var push=.0019*speed
 var eye=p+Vector3(sin(total*17.)*push-signf(p.x)*.131,1.178+sin(total*8.639)*push,-.112)
 g.avatar.visible=false
 g.shadow.visible=false
 g.cam.position=e.ORIGIN+eye
 g.cam.rotation=Vector3(g.pitch,g.yaw,.00124*speed*sin(total*5.13))
 g.cam.fov=67.
 if g.camera_reset:g.cam.reset_physics_interpolation()
 g.camera_reset=false
 return true
func chair():
 if seat>=0:
  seat=-1
  g.yaw=gaze
  g.pitch=-.076
  g.camera_reset=true
  g.motion=Vector3.ZERO
  return
 var idx=locate()
 if idx<0:return
 gaze=g.yaw
 seat=idx
 var chosen=seats0[idx]
 var p=chosen[0]
 g.yaw=-signf(p.x)*1.194
 g.pitch=-.044
 g.motion=Vector3.ZERO
 g.camera_reset=true
 g.notice(COACH_NAMES[1-chosen[3]]+"    /    "+chosen[1]+"   ·   鼠标环顾    E  起身")
 g.sound.cue("click",-5.)
func door_side():
 return e.wek_side if (outbound!=arrival) else -e.wek_side
func doorway(z:float,w:float):
 for value in DOOR_Z:
  if absf(z-value)<w:return true
 return false
func label()->String:
 if seat>=0:return "起身"
 if arrival:return "抵达 "+destination+"   /   下车"
 if parked and doorway(local().z,1.766):return "开始行程"
 var n=locate()
 if n>=0:return "靠窗坐下   "+seats0[n][1]
 return "观看窗外"
func hints()->String:
 if arrival:return "车门已开    ·    Q  下车"
 if parked:return "F  靠窗坐下    ·    Q  返回站台"
 return "F  起身或坐下   ·   Q  快进到站"
func interact():
 if seat>=0:chair()
 elif arrival:disembark()
 elif parked and doorway(local().z,1.766):depart()
 else:chair()
func use():
 if arrival and seat<0:disembark()
 else:
  if parked:depart()
  chair()
func action():
 if parked and not arrival:
  if seat>=0:chair()
  e.move_west("hall" if outbound else "terminal")
 elif arrival:disembark()
 else:
  run_time=length0
  finish_run()
func disembark():
 if seat>=0:chair()
 if outbound:
  e.wek_visits[route[1]]=true
  e.move_west("terminal")
 else:
  e.wek_route=-1
  e.wek_way_back=false
  e.move_west("hall")
func depart():
 if not parked or arrival:return
 parked=false
 run_time=.0
 g.sound.cue("screenclose")
 g.notice(route[0]+"   /   前往 "+destination+"    ·    F  靠窗坐下",2.151)
func finish_run():
 if arrival:return
 arrival=true
 e.wek_speed=.0
 speed=.0
 detail="已抵达    /    "+destination
 g.notice(detail+"   ·   Q  下车",3.616)
 g.sound.cue("screenopen")
func tick(dt:float):
 total+=dt
 e.wektime+=dt
 if parked:
  dwell-=dt
  if dwell<=.0:depart()
 elif not arrival:
  run_time+=dt
  if run_time>=length0:finish_run()
  elif run_time>.981 and last_event<1:
   g.sound.cue("takeoff",-4.6,.93)
   last_event=1
  elif run_time>length0-3.81 and last_event<2:
   last_event=2
   g.sound.cue("rollin",-5.,.946)
  elif run_time>length0*.423 and last_event==1 and length0>21. and not track_alarm:
   g.sound.cue("rail",-8.1,1.041)
   track_alarm=true
 var v=clampf((run_time-1.05)/maxf(4.,length0-1.05),.0,1.)
 speed=smoothstep(.0,.224,v)*(1.-smoothstep(.737,1.,v)) if not arrival else .0
 e.wek_speed=speed
 var leg=smoothstep(.0,1.,v)
 var mix_gate=1. if parked or arrival else .0
 door_coverage=move_toward(door_coverage,mix_gate,dt*1.413)
 for row in moving_door:
  var open=row[2]*door_side()>0.
  row[0].position=row[1]+Vector3(.164*row[2],.0,1.456)*smoothstep(.0,1.,door_coverage if open else .0)
 screens()
 journey.motion(v,speed,leg)
 window_skin.set_shader_parameter("motion",journey.cycle)
 window_skin.set_shader_parameter("rain",g.air.showers)
 window_skin.set_shader_parameter("dim",minf(1.,journey.train_speed+g.air.night*.663))
 var sec=maxi(0,ceili(length0-run_time))
 if not arrival:detail=route[0]+"   /   "+destination+"    ·    "+("一等座" if local().z<JOINT else "二等座")+"    "+str(sec)+" 秒"
 if sec!=marquee_tick:
  marquee_tick=sec
  for sign0 in heading_text:sign0.text=("抵達   " if arrival else "終點   ")+destination if sec%9<5 else route[0]+"   /   "+str(sec)+"s"
 if arrival and seat<0 and door_coverage>.811 and doorway(local().z,.677):
  var s=door_side()
  if local().x*s>1.232 and g.motion.x*s>.491:disembark()

var window_skin
var glazing_stops=[]
var monitors=[]
var shades=[]
var head_signs=[]
var departure_clock=0
func shell_finish():
 var clothing=["vxreflection.png","fxreflection.png"]
 window_skin=ShaderMaterial.new()
 window_skin.shader=preload("res://shaders/carwindow.gdshader")
 window_skin.set_shader_parameter("reflection",b.tex(clothing[stock_type]))
 window_skin.set_shader_parameter("smudge",b.tex("flow.png"))
 var sheet=QuadMesh.new()
 sheet.material=window_skin
 var mm=MultiMesh.new()
 mm.transform_format=MultiMesh.TRANSFORM_3D
 mm.mesh=sheet
 mm.instance_count=glazing_stops.size()
 for i in glazing_stops.size():mm.set_instance_transform(i,glazing_stops[i])
 var panel0=MultiMeshInstance3D.new()
 panel0.multimesh=mm
 panel0.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 panel0.layers=2
 add_child(panel0)
 for id in 2:
  var start0=END_A if id==0 else JOINT-1.054
  var end0=JOINT+1.054 if id==0 else END_B
  var mt=ShaderMaterial.new()
  mt.shader=preload("res://shaders/trainrug.gdshader")
  mt.set_shader_parameter("weave",b.tex("flow.png"))
  mt.set_shader_parameter("rich",id==1)
  mt.set_shader_parameter("mtr",stock_type==0)
  var m=PlaneMesh.new()
  m.material=mt
  m.size=Vector2(3.399,start0-end0)
  var mat0=MeshInstance3D.new()
  mat0.position=Vector3(.0,-.0013,(start0+end0)*.5)
  mat0.mesh=m
  mat0.layers=2
  add_child(mat0)
  var x=-.218 if id==0 else .0
  for dz in [6.611,14.613]:
   var pos=Vector3(x,2.118,start0-dz)
   bevel_panels=true
   box(pos,Vector3(.771,.44,.087),ALLOY,METAL)
   bevel_panels=false
   box(pos+Vector3.UP*.249,Vector3(.38,.189,.044),GREY,METAL)
   for sign1 in [-1.,1.]:
    var f=PI if sign1<0. else .0
    var off=pos+Vector3(.0,.0,.052*sign1)
    box(off,Vector3(.726,.407,.056),INK,BASIC)
    var q=QuadMesh.new()
    q.size=Vector2(.678,.359)
    var screen0=StandardMaterial3D.new()
    screen0.albedo_texture=b.tex("travel"+str(posmod(int(dz)+id+int(sign1),4))+".png")
    preload("res://scripts/display_finish.gd").printed(screen0,screen0.albedo_texture,.43)
    screen0.albedo_color=Color(.777,.777,.777)
    q.material=screen0
    var obj=MeshInstance3D.new()
    obj.mesh=q
    obj.position=off+Vector3(.0,.0,.031*sign1)
    obj.rotation.y=f
    obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(obj)
    var key=off+Vector3(.0,-.109,.037*sign1)
    box(key,Vector3(.675,.126,.009),"11293f",BASIC,.0,.517)
    var status=text3("前往   "+destination,key+Vector3(.0,.023,.007*sign1),.041,PAPER,f,.626)
    text3("HIGH SPEED RAIL     /     "+route[0],key+Vector3(.0,-.028,.008*sign1),.021,SKY,f,.641)
    monitors.append([screen0,status])
  for side in [-1.,1.]:
   var face=-side*PI*.5
   var x0=WIDTH*side
   for j in 7:
    var depth=start0-4.781-2.032*j
    var pos=Vector3(x0-side*.152,1.474,depth)
    if j%2==1:
     box(pos,Vector3(.048,.127,.176),ALLOY,METAL)
     box(pos+Vector3(-side*.022,.0,.0),Vector3(.038,.089,.131),CREAM,PANEL)
     var pin=pos+Vector3(-side*.059,.0,.0)
     for n in [-1.,1.]:
      var drill=pin+Vector3(.0,-.019,.028*n)
      box(drill,Vector3(.021,.024,.014),INK,PANEL)
     box(pin+Vector3.UP*.022,Vector3(.019,.018,.013),INK,PANEL)
    var shade0=Vector3(x0-side*.181,1.547,depth+.776)
    rod(shade0,shade0+Vector3(.0,.138,.0),.01,ALLOY)
    rod(shade0+Vector3(-.058*side,.0,.0),shade0,.009,ALLOY)
   for k in 16:
    var z=start0-4.511-.867*k
    var u=Vector3(side*.81,2.29,z)
    for s in 3:
     var dx=.034*side*(s-1)
     box(u+Vector3(dx,-.09,.0),Vector3(.013,.014,.294),"34454e",METAL)
func screens():
 var tick0=int(total/5.681)
 if tick0==departure_clock:return
 departure_clock=tick0
 for j in monitors.size():
  var row=monitors[j]
  row[0].albedo_texture=b.tex("travel"+str(posmod(j+tick0+1,4))+".png")
  row[1].text="前往   "+destination if tick0%3 else ("動感號" if stock_type==0 else "复兴号")

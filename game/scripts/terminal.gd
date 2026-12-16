extends "res://scripts/metro_hall.gd"
# One continuous walk from the Airport Express ticket hall to the departure pier.
const MID=36.15
const NAVY="102d58"
const CYAN="007369"
const GOLD="ffcd39"
const IVORY="e6e6dd"
const STEELBLUE="8196a9"
const TIMETABLE=[
 ["18:45","CX 520","東京","Tokyo Narita","25","Cathay Pacific","A350-900"],
 ["19:00","JL 026","東京","Tokyo Haneda","27","Japan Airlines","787-9"],
 ["19:20","CX 251","倫敦","London Heathrow","26","Cathay Pacific","777-300ER"],
 ["19:40","CX 450","台北","Taipei","28","Cathay Pacific","A330-300"],
 ["18:40","CX 901","馬尼拉","Manila","29","Cathay Pacific","777-300ER"],
 ["18:50","JX 236","台北","Taipei","30","STARLUX","A350-900"],
 ["19:15","CI 920","台北","Taipei","31","China Airlines","A350-900"],
 ["19:25","BA 032","倫敦","London Heathrow","32","British Airways","787-9"],
 ["19:10","MU 724","上海","Shanghai Pudong","33","China Eastern","A330-300"],
 ["18:55","SQ 895","新加坡","Singapore","34","Singapore Airlines","A350-900"],
 ["19:50","CA 118","北京","Beijing","41","Air China","777-300ER"],
 ["18:52","CA 102","北京","Beijing","60","Air China","A350-900"]]
var apron
var landside=-1
var reclaim
var sunbeam
var ticket=-1
var flight_pick=0
var screened=false
var passed=false
var souvenirs=0
var zone_name=""
var display_page=-1
var info_brush=[]
var counter_z=[-40.,-24.,-8.,8.,24.,40.]
var spot=[Vector2(175.48,-13.),Vector2(249.169,-13.),Vector2(259.62,13.),Vector2(332.2,13.),Vector2(345.,-13.),Vector2(414.,13.),Vector2(417.,-13.),Vector2(484.,13.),Vector2(490.,-13.),Vector2(557.,13.),Vector2(650.,-34.),Vector2(706.,34.)]
func p(x,y,z):
 return Vector3(x,h+y,MID+z)
func build():
 super.build()
 radius=3430.
 polished_storeys=[h+LOWER,h,top,.0,SKY_LEVEL]
 deck(h,Vector4(8.11,5.817,11.39,.738),"ebf4fd")
 corridor_to_terminal()
 roof(32.,124.,48.,6,11.6,3.27)
 roof(124.,154.,21.,3,8.32,2.37)
 roof(154.,590.,21.,3,8.32,2.37)
 sky_gallery()
 surround()
 for j in counter_z.size():island_row(j,counter_z[j])
 info_desk()
 passport()
 arrivals()
 finish_arrivals()
 piazza()
 terminal_dressing()
 gate_seats()
 airfield()
 for i in 8:
  var y=1. if i%2==0 else -1.
  var x=168.+floorf(i/2.)*119.
  var display=p(x,5.651,y*5.313)
  box(display,Vector3(.181,2.013,6.21),NAVY,METAL)
  for z in [-2.377,2.377]:rod(display+Vector3(.0,.96,z),display+Vector3(.0,4.967,z),.037,SILVER)
  for f in [-1.,1.]:
   preload("res://scripts/campaigns.gd").panel(self,display+Vector3.RIGHT*f*.119,PI*.5*f,6.104,1.902,[0,7,8,9,26,27,34,35][i])
 detail="机场站    /    一号客运大楼"
 adapt()
func adapt():
 super.adapt()
 if not apron:return
 g.cam.far=3430.
 var air=g.air
 var clock=air.clock_id
 var rain=air.showers
 var env=air.env
 var local_sun=[Vector3(-.42,.73,-.53),Vector3(.829,.236,-.548),Vector3(.892,.145,-.514),Vector3(.23,.48,-.46)][clock].normalized()
 env.ambient_light_color=Color(["d1e4ef","abc4dd","a8c9e9","a6bfe8"][clock])
 env.ambient_light_energy=[.304,.221,.197,.153][clock]
 env.background_energy_multiplier=[1.47,.79,.692,.294][clock]*(1.-.244*rain)
 if clock==1:
  air.sky_mat.set_shader_parameter("solar",local_sun)
  for matkey in b.RAMP:
   if b.mats.has(matkey):b.mats[matkey].set_shader_parameter("solar",local_sun)
 sunbeam.rotation=Basis.looking_at(-local_sun,Vector3.UP).get_euler()
 sunbeam.light_color=Color(["fff2db","ffce8c","ffc599","96b8e2"][clock])
 sunbeam.light_energy=[2.44,3.739,1.113,.264][clock]*(1.-.797*rain)
 sunbeam.light_angular_distance=.76
 sunbeam.light_volumetric_fog_energy=1.791
 sunbeam.light_specular=.719
 sunbeam.directional_shadow_split_1=.076
 sunbeam.directional_shadow_split_2=.213
 sunbeam.directional_shadow_split_3=.524
 sunbeam.directional_shadow_max_distance=202.
 sunbeam.shadow_normal_bias=.681
 sunbeam.shadow_bias=.018
 sunbeam.shadow_blur=1.18
 sunbeam.visible=g.quality>0
 env.fog_enabled=true
 env.fog_light_color=Color(["bfced8","d9c5ab","829ac1","58678a"][clock])
 env.fog_light_energy=.64
 env.fog_density=.000226+rain*.000412
 env.fog_aerial_perspective=.114
 env.fog_sky_affect=.047
 env.fog_sun_scatter=.016
 env.adjustment_contrast=1.083
 env.adjustment_saturation=1.014
 mood([.862,.899,.969,1.012][clock],true,[.00112,.002032,.0012,.00058][clock])
 env.glow_hdr_threshold=.974
 env.glow_intensity=.371
 if observer:
  observer.environment.background_energy_multiplier=env.background_energy_multiplier
  observer.environment.sky=env.sky
  observer.environment.sky_rotation=env.sky_rotation

func corridor_to_terminal():
 floorplate(half,32.,MID-2.59,MID+2.59,h,"959da1")
 for side in [-1.,1.]:
  block(p(26.212,2.061,side*2.663),Vector3(11.625,4.178,.184),IVORY,PANEL)
  strip(p(26.222,3.82,side*2.24),Vector3(11.524,.073,.124),WHITE,2.53)
  box(p(26.221,.261,side*2.534),Vector3(11.513,.48,.083),SILVER,METAL)
 box(p(26.219,4.128,0),Vector3(11.661,.224,5.25),IVORY,PANEL)
 panel(p(20.25,3.21,0.),4.816,"↑   一號客運大樓    離港","Terminal 1   •   Departures",-PI*.5,GOLD,.903,NAVY)
 text3("一號客運大樓   ↑   離港",p(32.301,3.285,.0),.289,"ffd367",-PI*.5,5.06)
 text3("Terminal 1    •    Departures",p(32.301,2.944,.0),.181,"eaf3ff",-PI*.5,5.18)
 panel(p(32.37,3.127,0.),5.883,"↑   機場快綫    市區","Airport Express   •   Trains to city",PI*.5,JADE,1.014,NAVY)
 panel(p(4.47,3.179,-3.253),4.716,"一號客運大樓   →","Terminal 1    Departures",.0,GOLD,.834,NAVY)
 panel(p(4.47,3.179,-3.388),4.716,"←   一號客運大樓","Terminal 1    Departures",PI,GOLD,.834,NAVY)
func arc(z:float,w:float,rise:float):
 return rise*(1.-pow(z/(.5*w),2.))
func roof(x0:float,x1:float,half_w:float,n:int,base:float,rise:float):
 if x0==32. or x0==154.:
  var x=94. if x0==32. else 156.
  var z=22. if x0==32. else 3.2
  floorplate(x0,x-2.,MID-half_w,MID+half_w,h,"a3a7a7",false)
  floorplate(x+2.,x1,MID-half_w,MID+half_w,h,"a3a7a7",false)
  floorplate(x-2.,x+2.,MID-half_w,MID+z,h,"a3a7a7",false)
  floorplate(x-2.,x+2.,MID+z+16.,MID+half_w,h,"a3a7a7",false)
 else:floorplate(x0,x1,MID-half_w,MID+half_w,h,"a3a7a7")
 var w=2.*half_w/n
 var length=x1-x0
 var center=(x0+x1)*.5
 var divisions=roundi(length/8.65)
 var pitch=length/divisions
 for k in n:
  var cz=(k+.5)*w-half_w
  for j in 16:
   var z0=(j-8.)*w/16.
   var z1=(j-7.)*w/16.
   var y0=arc(z0,w,rise)+base
   var y1=arc(z1,w,rise)+base
   var tilt0=-atan2(y1-y0,z1-z0)
   var depth=Vector2(z1-z0,y1-y0).length()
   var lit=j in [7,8]
   var cross=p(center,(y0+y1)*.5,cz+.5*(z0+z1))
   if lit:
    part(0,cross,Vector3(length,.029,depth+.011),Basis(Vector3.RIGHT,tilt0),"a9ccdd",GLASS,.0)
    for i in divisions*3:
     var rail=Vector3(x0+(i+.5)*pitch/3.,cross.y,cross.z)
     part(0,rail,Vector3(.053,.113,depth+.016),Basis(Vector3.RIGHT,tilt0),STEELBLUE,METAL,.0)
   else:
    part(0,cross,Vector3(length,.087,depth+.014),Basis(Vector3.RIGHT,tilt0),"dddfdc" if j%2 else "e6e7e3",PANEL,.014)
   box(p(center,y0-.085,cz+z0),Vector3(length,.084,.055),"a3b1b9",METAL)
   for a in divisions:
    var x=x0+(a+.5)*pitch
    if j%2==0:
     var step=w/8.
     var y2=arc(z0+step,w,rise)+base
     beam(p(x,y0-.123,cz+z0),p(x,y2-.123,cz+z0+step),.149,.163,WHITE,PANEL)
    if lit:
     var s=-1 if j==7 else 1
     var v=cz
     var top0=base+rise
     var l=p(x-pitch*.5,top0-.883,v)
     var r=p(x+pitch*.5,top0-.883,v)
     var apex=p(x,top0-.146,v+s*w/16.)
     beam(l,apex,.153,.156,WHITE)
     beam(r,apex,.153,.156,WHITE)
     if j==7:
      beam(l,r,.188,.247,IVORY)
      strip(p(x,top0-1.012,v),Vector3(pitch-.327,.061,.118),"fff4dd",3.53)
      rod(p(x,top0-.846,v),apex,.055,SILVER)
      rod(p(x,top0-.846,v),p(x,top0-.146,v-s*w/16.),.055,SILVER)
    if j in [0,4,10,14] and x0<154.:
     var end0=z0+w/8.
     var direction0=1. if (a+j/2)%2==1 else -1.
     beam(p(x-pitch*.488*direction0,y0-.102,cz+z0),p(x+pitch*.488*direction0,arc(end0,w,rise)+base-.102,cz+end0),.048,.047,"97a1a6",METAL)
    if j in [4,11]:
     box(p(x,y0-.156,cz+z0),Vector3(.601,.145,.561),"9ba7ab",METAL)
     strip(p(x,y0-.249,cz+z0),Vector3(.515,.048,.479),"fffcea",2.927)
  if k>0:
   var z=k*w-half_w
   for j in range(1,divisions,3 if half_w>25. else 4):
    var x=x0+j*pitch
    if absf(z)<1.:continue
    if x>148. and x<157.:continue
    var pillar=p(x,0,z)
    post(pillar+Vector3.UP*(base-.785)*.5,.429,base-.785,"e8e9e4",PANEL)
    post(pillar+Vector3.UP*.276,.449,.524,"89969d",METAL)
    for t in range(16):
     var phi=TAU*t/16.
     var radial=Vector3(sin(phi),.0,cos(phi))
     box(pillar+radial*.424+Vector3.UP*(base-1.572),Vector3(.081,.607,.014),"273440",METAL,phi)
    for y in [base-1.914,base-1.225]:post(pillar+Vector3.UP*y,.453,.061,SILVER,METAL)
    hull(pillar+Vector3.UP*1.9,Vector3(.791,3.8,.791))
    for ht in [.14,.37,base-2.23,base-1.972]:
     post(pillar+Vector3.UP*ht,.455,.078,SILVER,METAL)
    for s in [-1.,1.]:
     rod(p(x,base-2.23,z),p(x+2.78*s,base-.731,z),.109,WHITE)
 for s in [-1.,1.]:
  var z=s*half_w
  if x0==124. and s>.0:
   for area in [Vector2(124.,131.8),Vector2(142.2,154.)]:
    var cx=(area.x+area.y)*.5
    var segment_w=area.y-area.x
    hull(p(cx,4.,z),Vector3(segment_w,9.,.275))
    box(p(cx,base*.5,z),Vector3(segment_w,base,.039),"a3c7d7",GLASS)
    for ht in [.22,1.1,3.837,6.52]:box(p(cx,ht,z),Vector3(segment_w,.117,.18),STEELBLUE,METAL)
    for i in 4:box(p(area.x+segment_w*i/3.,base*.5,z),Vector3(.136,base,.245),SILVER,METAL)
   box(p(137.,6.83,z),Vector3(10.42,3.451,.254),IVORY,PANEL)
   continue
  if x0==154. or x0==590.:
   pier_facade(s,z,x0,x1,base,pitch,divisions)
   continue
  hull(p(center,4.,z),Vector3(length,9.,.291))
  for level in [.2,1.1,3.857,6.52,base-.45]:
   box(p(center,level,z),Vector3(length,.127,.178),STEELBLUE,METAL)
  for j in range(0,divisions*3+1):
   var x=x0+j*pitch/3.
   box(p(x,base*.5,z),Vector3(.122,base,.243),"56717b",METAL)
   if j%3==0:
    post(p(x,base*.5,z-s*.52),.212,base,IVORY)
    for v in [2.716,5.081,7.447]:
     rod(p(x,v,z-s*.52),p(x,v+.309,z),.047,CHARCOAL)
  # A clear curtain wall admits low sunlight across the check-in floor.
  for j in divisions:
   var xx=x0+(j+.5)*pitch
   box(p(xx,base*.5,z+s*.071),Vector3(pitch-.013,base,.033),"abcada",GLASS)
   if x0==32.:
    for k in [0.,1.,2.]:
     box(p(xx,.308+k*.098,z-s*.129),Vector3(pitch-.037,.041,.073),CHARCOAL,METAL)
    for level in [1.132,3.878,6.541,base-.48]:
     box(p(xx,level,z-s*.106),Vector3(pitch-.023,.042,.131),"cddadf",METAL)
    for k in [-1.,1.]:
     rod(p(xx+k*pitch*.5,.212,z-s*.512),p(xx,base-.525,z-s*.52),.031,"a7b9c4")
    box(p(xx,.154,z),Vector3(pitch,.299,.473),SILVER,METAL)
    box(p(xx,base+.187,z+s*.473),Vector3(pitch,.18,2.81),WHITE,PANEL)
    if j%2==0:
     lamp(p(xx,7.618,z-s*6.),"ebf2ff",1.625,12.4)

const SOUTH_PORTS=[[189.481, "25A"], [196.481, "25B"], [263.169, "27A"], [270.169, "27B"], [358.754, "29A"], [365.754, "29B"], [430.865, "31A"], [437.865, "31B"], [504.379, "33A"], [511.379, "33B"]]
const NORTH_PORTS=[[238.584, "26B"], [245.584, "26A"], [311.261, "28B"], [318.261, "28A"], [392.739, "30B"], [399.738, "30A"], [463.361, "32B"], [470.361, "32A"], [536.313, "34B"], [543.313, "34A"]]
const RUNS={"25A": 30.708, "25B": 30.708, "27A": 29.118, "27B": 29.118, "29A": 31.146, "29B": 31.186, "33A": 33.827, "33B": 33.821, "26A": 22.779, "26B": 22.779, "28A": 22.997, "28B": 22.997, "32A": 22.044, "32B": 22.058, "41A": 90.394, "41B": 95.453, "31A": 31.58, "31B": 31.63, "30A": 23.91, "30B": 23.845, "34A": 18.742, "34B": 18.787, "60A": 103.856, "60B": 98.967}
var gangways=[]

func pier_facade(s,z,x0,x1,base,pitch,count):
 var doors=NORTH_PORTS if s>0. else SOUTH_PORTS
 if x0==590.:doors=[[701.586, "60B"], [706.596, "60A"]] if s>.0 else [[691.684, "41A"], [696.522, "41B"]]
 var lo=x0
 for j in doors.size()+1:
  var hi=x1 if j==doors.size() else doors[j][0]-1.86
  var cx=(lo+hi)*.5
  hull(p(cx,3.99,z),Vector3(hi-lo,8.08,.245))
  box(p(cx,base*.5,z+s*.071),Vector3(hi-lo,base,.033),"abcada",GLASS)
  for level in [.2,1.1]:
   box(p(cx,level,z),Vector3(hi-lo,.127,.178),STEELBLUE,METAL)
  if j==doors.size():break
  var xx=doors[j][0]
  box(p(xx,(base+3.65)*.5,z+s*.071),Vector3(3.72,base-3.65,.033),"abcada",GLASS)
  jet_door(xx,s,z,doors[j][1])
  lo=xx+1.86
 for level in [3.857,6.52,base-.45]:
  box(p((x0+x1)*.5,level,z),Vector3(x1-x0,.127,.178),STEELBLUE,METAL)
 for j in range(count*3+1):
  var x=x0+j*pitch/3.
  var cut=false
  for d in doors:
   if absf(x-d[0])<2.118:cut=true
  var sill=3.65 if cut else .0
  box(p(x,(base+sill)*.5,z),Vector3(.122,base-sill,.243),STEELBLUE,METAL)
  if j%3==0 and not cut:
   post(p(x,base*.5,z-s*.52),.212,base,IVORY)
   for v in [2.716,5.081,7.447]:
    rod(p(x,v,z-s*.52),p(x,v+.309,z),.047,CHARCOAL)

func jet_door(x,s,z,code):
 var face=PI if s>0. else .0
 var axis=Basis(Vector3.UP,face)
 var root=p(x,0,z)
 var length=RUNS[code]-2.413
 gangways.append([x,s,MID+z,length,code])
 var end=root+Vector3(0.,-.632*length/RUNS[code],s*length)
 # The same endpoints drive the collision, carpet, rails and camera limits.
 beam(root+Vector3.UP*.157,end+Vector3.UP*.157,3.118,.043,"435868",FABRIC)
 hull(end+Vector3.UP*1.25,Vector3(3.49,3.61,.12))
 box(end+Vector3.UP*1.48,Vector3(3.251,2.83,.18),STEELBLUE,METAL)
 panel(end+Vector3(0,1.868,-s*.127),2.5,"機艙入口","Aircraft   /   "+code,face,GOLD,.681,NAVY)
 for side0 in [-1.,1.]:
  var hand=Vector3(1.412*side0,1.13,0.)
  hull((root+end)*.5+Vector3(1.561*side0,1.26,0),Vector3(.143,3.862,length+.021))
  rod(root+hand,end+hand,.043,SILVER)
  var offset0=Vector3(1.223*side0,.186,0.)
  beam(root+offset0,end+offset0,.042,.011,GOLD)
  var light0=Vector3(.862*side0,2.451,0.)
  beam(root+light0,end+light0,.077,.062,WARM,BASIC,2.538)
 # Recessed double doors, glazed vision panels and an exterior weather seal.
 block(root+Vector3.UP*3.165,Vector3(3.92,.985,.866),NAVY,PANEL)
 box(root+axis*Vector3(-1.383,3.164,.449),Vector3(1.087,.92,.042),GOLD,PANEL)
 text3(code,root+axis*Vector3(-1.383,3.172,.483),.54,NAVY,face,1.02)
 text3("登機閘口",root+axis*Vector3(.41,3.345,.455),.296,WHITE,face,2.12)
 text3("Boarding Gate",root+axis*Vector3(.41,3.014,.455),.219,WHITE,face,2.12)
 for side in [-1.,1.]:
  var j=root+axis*Vector3(1.561*side,1.344,-.013)
  block(j,Vector3(.644,2.688,.767),"bfcad0",METAL)
  box(j+axis*Vector3(-.275*side,.0,.416),Vector3(.079,2.68,.061),"46535b",METAL)
  strip(j+axis*Vector3(.0,.511,.401),Vector3(.037,1.153,.026),"fff2d9",2.6)
  if side>0.:
   box(j+axis*Vector3(.0,-.191,.468),Vector3(.216,.326,.118),CHARCOAL,PANEL)
   strip(j+axis*Vector3(.0,-.159,.533),Vector3(.167,.064,.014),"85edd4",1.28)
  var door=root+axis*Vector3(1.664*side,.0,-.129)
  hull(door+Vector3.UP*1.33,Vector3(1.228,2.66,.112))
  for dx in [-.553,.553]:
   box(door+Vector3(dx,1.34,0),Vector3(.119,2.68,.129),"586670",METAL)
  for sill in [[.411,.822],[2.451,.46]]:
   box(door+Vector3.UP*sill[0],Vector3(1.016,sill[1],.112),"81939e",METAL)
  box(door+Vector3.UP*1.523,Vector3(.995,1.405,.04),"91b8c0",GLASS)
  for level in [.124,1.016,1.351,1.427]:
   box(door+axis*Vector3(0,level,.079),Vector3(1.189,.061 if level>1.2 else .109,.042),GOLD if level>1.2 else SILVER,METAL)
  rod(door+axis*Vector3(-.39*side,.775,.183),door+axis*Vector3(-.39*side,1.468,.183),.036,SILVER)
  for level in [.841,1.415]:
   rod(door+axis*Vector3(-.39*side,level,.061),door+axis*Vector3(-.39*side,level,.185),.03,SILVER)
  box(root+axis*Vector3(1.658*side,1.398,-1.085),Vector3(.272,2.797,1.721),IVORY,PANEL)
  strip(root+axis*Vector3(1.217*side,2.527,-1.112),Vector3(.072,.06,1.71),"fff4de",2.7)
 box(root+axis*Vector3(0,2.713,-1.143),Vector3(3.391,.302,1.887),WHITE,PANEL)
 box(root+axis*Vector3(0,.033,-.909),Vector3(3.36,.122,2.033),STEELBLUE,METAL)
 box(root+axis*Vector3(0,.026,1.56),Vector3(2.619,.028,2.801),"273445",FABRIC)
 for j in [-1.,1.]:
  box(root+axis*Vector3(1.285*j,.047,1.555),Vector3(.041,.009,2.77),GOLD,METAL)
 strip(root+axis*Vector3(0,2.671,.223),Vector3(2.41,.052,.069),"ffe6c9",2.984)
 lamp(root+axis*Vector3(0,2.441,.883),"ffefd6",1.4,4.42)

func surround():
 for side in [-1.,1.]:
  block(p(32.,2.092,side*25.296),Vector3(.25,4.184,45.414),"98aeb9",METAL)
  box(p(32.,8.786,side*25.296),Vector3(.045,9.17,45.414),"c2dcea",GLASS)
  box(p(32.,14.18,side*25.296),Vector3(.232,1.55,45.414),"d5e1e7",PANEL)
  for y in [4.193,6.425,8.669,10.901,13.133]:
   box(p(32.242,y,side*25.296),Vector3(.188,.097,45.413),STEELBLUE,METAL)
  block(p(124.,7.5,side*34.5),Vector3(.22,15.01,27.),IVORY,PANEL)
  for j in 14:
   var z=side*(4.208+j*3.216)
   box(p(32.227,6.79,z),Vector3(.179,13.56,.178),"546976",METAL)
   strip(p(32.25,3.718,z),Vector3(.076,.081,3.196),"ffe6c6",2.611)
   if j%3==0:rod(p(32.344,4.186,z),p(32.346,12.98,z+side*3.182),.047,SILVER)
 box(p(32,9.51,.0),Vector3(.276,10.84,5.202),IVORY,PANEL)
 box(p(124,12.6,0.),Vector3(.345,4.8,42.),IVORY,PANEL)
 roof(590.,754.,42.,6,11.6,3.27)
 for side in [-1.,1.]:
  block(p(590.,6.56,side*31.5),Vector3(.24,13.13,21.),"c8d1cc",PANEL)
  for x in [604.,629.,682.,731.]:
   plant(p(x,.0,side*12.3),2.48)
   lamp(p(x,4.4,side*14.),"ffdfa9",4.56,13.)
  for i in 5:
   var x=615.+i*26.
   for s in [-1.,1.]:seats(p(x,.0,side*17.+s*.58),8,PI if s<.0 else .0,"445463")
   case_at(p(x+3.74,.0,side*17.),i%4)
  for i in 3:
   var x=621.+i*41.
   var face=PI*.5
   var sign0=p(x,5.14,side*5.2)
   panel(sign0,7.21,"西大堂    60    →" if side>0. else "←    41    西大堂","West Hall    /    Gates", -face,GOLD,1.476,NAVY)
   for z0 in [-2.41,2.41]:rod(sign0+Vector3(0,.651,z0),sign0+Vector3(0,7.14,z0),.043,SILVER)
  var desk=p(606.,.0,side*23.)
  block(desk+Vector3.UP*.56,Vector3(4.56,1.12,1.35),"e1d4c2",MARBLE)
  strip(desk+Vector3.UP*1.15,Vector3(4.61,.074,1.42),"fcd696",1.25)
  person("lei",desk+Vector3(0,0,1.6),PI)
  board_at(p(597.,3.57,side*12.62),597.,side)
 hull(p(754.,6.11,.0),Vector3(.26,14.61,84.))
 box(p(754.,6.67,.0),Vector3(.11,13.34,84.),"aac5cd",GLASS)
 for j in range(-14,15):box(p(753.88,6.69,3.*j),Vector3(.23,13.38,.134),STEELBLUE,METAL)
 for y0 in [.21,1.07,4.17,8.36,11.1,13.04]:box(p(753.89,y0,0.),Vector3(.21,.127,84.),SILVER,METAL)
 for j in range(166,579,32):
  for side in [-1.,1.]:
   strip(p(j,.008,side*3.39),Vector3(31.992,.006,.054),"e5d5bc",.5)
   box(p(j,.002,side*3.56),Vector3(31.992,.006,.058),"535b62",METAL)
 for j in [42.,96.,143.,191.,278.,343.]:
  var x=j
  var title0="離港   ↑    Departures" if j<120 else "登機閘口   ↑    Gates   25 – 34"
  for z in [-3.62,3.62]:rod(p(x,4.686,z),p(x,11.9 if x<120 else 8.77,z),.038,SILVER)
  box(p(x,4.197,.0),Vector3(.194,1.246,8.98),NAVY,PANEL,.0,.493)
  text3(title0,p(x-.106,4.23,.0),.612,"ffe271",-PI*.5,8.566)
  text3("↑    抵港   Arrivals      機場快綫",p(x+.106,4.203,0.),.491,WHITE,PI*.5,8.46)
var marks={}
func corporate(at:Vector3,yaw:float,length:float):
 if publish_surfaces:return
 for part0 in 2:
  if not marks.has(part0):
   var mat=ShaderMaterial.new()
   mat.shader=preload("res://shaders/checkin.gdshader")
   mat.set_shader_parameter("insignia",b.tex("air_titles.png"))
   mat.set_shader_parameter("crop",Vector4(6.,6.,241.,287.) if part0==0 else Vector4(319.,136.,1724.,161.))
   marks[part0]=mat
  var plane=QuadMesh.new()
  plane.size=length*(Vector2(.131,.156) if part0==0 else Vector2(.788,.07359))
  plane.material=marks[part0]
  var mark=MeshInstance3D.new()
  mark.mesh=plane
  mark.position=at+Basis(Vector3.UP,yaw)*Vector3(length*(-.415 if part0==0 else .092),0.,0.)
  mark.rotation.y=yaw
  mark.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  mark.visibility_range_end=74.
  add_child(mark)

func carrier_mark(code,at:Vector3,yaw:float,span:float):
 if publish_surfaces:return
 var row=["JX","CI","SQ","CA","BA","JL","CX","NH"].find(code)
 if row<0:
  text3(code,at,.171,PAPER,yaw,span)
  return
 if not marks.has(10+row):
  var faceplate=StandardMaterial3D.new()
  faceplate.albedo_texture=preload("res://art/carrier054.png")
  faceplate.uv1_scale=Vector3(1.,.125,1.)
  faceplate.uv1_offset=Vector3(.0,row*.125,.0)
  faceplate.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
  faceplate.alpha_scissor_threshold=.39
  faceplate.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
  preload("res://scripts/display_finish.gd").printed(faceplate,faceplate.albedo_texture,.295)
  marks[10+row]=faceplate
 var plane=QuadMesh.new()
 plane.size=Vector2(span,span*.125)
 plane.material=marks[10+row]
 var mark=MeshInstance3D.new()
 mark.mesh=plane
 mark.position=at
 mark.rotation.y=yaw
 mark.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 mark.visibility_range_end=84.
 add_child(mark)
func ticket_line(index:int,side:float):
 if index==0:return ["經濟客艙","Economy"]
 if index==1:return ["頭等客艙","First"] if side<0 else ["商務客艙","Business"]
 if index==2:return ["特選經濟客艙","Premium Economy"] if side<0 else ["經濟客艙","Economy"]
 return ["行李託運","Bag drop"]

func belt_line(x0:float,z0:float,n:int,step:float,axis:Vector3,color0):
 for j in n:
  var v=p(x0,0.,z0)+axis*j*step
  post(v+Vector3.UP*.487,.027,.974,SILVER)
  post(v+Vector3.UP*.039,.174,.069,"384149")
  post(v+Vector3.UP*.929,.047,.1,CHARCOAL)
  if j+1<n:beam(v+Vector3.UP*.911,v+Vector3.UP*.911+axis*step,.014,.063,color0,FABRIC)

func island_row(index:int,z:float):
 var row=["A","B","C","D","E","F"][index]
 var cathay=index<3
 var col="00665e" if cathay else ["253868","86243a","253868","932235","1f3968","a61224"][index]
 var line=["CATHAY PACIFIC","CATHAY PACIFIC","CATHAY PACIFIC","JAPAN AIRLINES","BRITISH AIRWAYS","AIR CHINA"][index]
 var length=31.18
 var x=73.
 block(p(x,.405,z),Vector3(length,.81,4.302),"909798",METAL)
 box(p(x,2.792,z),Vector3(length,.38,4.317),"d7d8d2",PANEL)
 box(p(x,3.01,z),Vector3(length+.361,.123,4.992),"ebebe8",PANEL)
 box(p(x,.989,z),Vector3(length-.082,.484,1.032),CHARCOAL,METAL)
 for v in [-1.,1.]:
  var face=.0 if v>0 else PI
  var type0=ticket_line(index,v)
  var hue="947955" if index==1 else "84989e" if index==2 and v<0 else col
  strip(p(x,2.926,z+v*2.514),Vector3(length+.184,.061,.064),"f1fbff",2.143)
  box(p(x,2.731,z+v*2.48),Vector3(length,.29,.074),"5d686b",METAL)
  for j in 10:
   var px=x+(j-4.5)*3.102
   var desk_id=j+1 if v<0 else 20-j
   post(p(px-1.406,1.592,z+v*.914),.081,2.48,IVORY)
   box(p(px,.565,z+v*2.205),Vector3(1.69,.982,.944),"cdc9bc",PANEL)
   box(p(px,.176,z+v*2.374),Vector3(1.736,.213,.717),CHARCOAL,METAL)
   box(p(px,1.085,z+v*2.18),Vector3(1.812,.084,1.202),"787e7e",MARBLE)
   box(p(px,.779,z+v*2.69),Vector3(1.574,.434,.044),hue,PANEL)
   strip(p(px,.219,z+v*2.741),Vector3(1.692,.024,.042),"cfebef",.82)
   preload("res://scripts/display_finish.gd").monitor(self,p(px+.123,1.322,z+v*1.877),face+PI,.538,.294)
   box(p(px+.123,1.322,z+v*1.912),Vector3(.558,.321,.061),"242d33",METAL)
   box(p(px+.123,1.138,z+v*1.912),Vector3(.063,.166,.058),SILVER,METAL)
   box(p(px-.481,1.177,z+v*2.483),Vector3(.32,.116,.381),BLACK,METAL)
   strip(p(px-.481,1.221,z+v*2.658),Vector3(.276,.057,.053),"8ce9ad",.538)
   for side in [-1.,1.]:box(p(px+1.503+.544*side,.367,z+v*2.663),Vector3(.124,.73,2.38),SILVER,METAL)
   box(p(px+1.503,.367,z+v*2.661),Vector3(1.111,.558,2.382),BLACK,METAL)
   box(p(px+1.503,.633,z+v*2.63),Vector3(.991,.051,2.302),"303535",FABRIC)
   for part0 in 5:box(p(px+1.503,.669,z+v*(3.164+part0*.142)),Vector3(.979,.046,.094),"889596",METAL)
   if j%4==2:box(p(px+1.503,.864,z+v*2.971),Vector3(.52,.394,.742),"797679" if j==2 else "7f4645",FABRIC)
   box(p(px,2.18,z+v*2.214),Vector3(2.384,.873,.133),BLACK,METAL)
   box(p(px,2.178,z+v*2.29),Vector3(2.305,.794,.034),"090e12",METAL)
   box(p(px+v*.992,2.176,z+v*2.316),Vector3(.274,.791,.022),"101620",METAL)
   box(p(px-v*.154,2.059,z+v*2.313),Vector3(1.952,.012,.021),"0d141b",METAL)
   var slot=1 if j%3==1 else 2 if index==1 else 0
   preload("res://scripts/display_finish.gd").lcd(self,p(px,2.18,z+v*2.331),face,2.337,.841,2,index*3+slot,desk_id)
   if j%5==1:
    strip(p(px,2.578,z+v*1.711),Vector3(2.33,.037,.211),"ffe3b1",2.631)
   if j%4==1:
    person(["chi","lei","ho","wan","cho"][posmod(j+index,5)],p(px,.0,z+v*3.43),PI if v>0 else .0)
    case_at(p(px+.411,.0,z+v*3.553),index+j)
  belt_line(56.18,z+v*4.67,11,2.539,Vector3.RIGHT,hue)
  belt_line(53.69,z+v*5.72,5,2.459,Vector3.RIGHT,hue)
  for xx in [56.97,68.27,82.13]:
   var chip=p(xx,0.,z+v*4.109)
   post(chip+Vector3.UP*.841,.061,1.681,SILVER)
   box(chip+Vector3.UP*1.766,Vector3(.11,.852,.673),hue,PANEL)
   text3(type0[1]+"\n"+type0[0],chip+Vector3(-.063,1.78,.0),.105,WHITE,-PI*.5,.602)
 for j in [55.656,89.761]:
  var side=-1 if j<70 else 1
  var yaw=PI*.5*side
  post(p(j,4.27,z),.306,8.54,WHITE)
  box(p(j,5.171,z),Vector3(1.948,3.164,2.975),NAVY,PANEL,.0,.25)
  text3(row,p(j+1.005*side,5.188,z),2.346,WHITE,yaw,2.77)
  for v in [-1.,1.]:text3(row,p(j,5.181,z+v*1.505),1.442,WHITE,.0 if v>0 else PI,1.731)
  strip(p(j,3.581,z),Vector3(2.047,.112,3.06),GOLD,.99)
  block(p(j,1.75,z),Vector3(1.893,3.507,2.896),col,PANEL)
  if cathay:corporate(p(j+side*.972,2.916,z),yaw,2.544)
  else:text3(line,p(j+side*.986,2.931,z),.186,WHITE,yaw,2.719)
  for v in [-1.,1.]:
   var title=ticket_line(index,v)
   var center=p(j+side*.973,2.28 if v<0. else 1.517,z)
   strip(center+Vector3(0.,.349,0.),Vector3(.029,.014,2.684),"bdd0d1",.81)
   text3(("←   " if v*side>0 else "")+title[1]+("    →" if v*side<0 else ""),center+Vector3(.018*side,.063,0.),.231,PAPER,yaw,2.717)
   text3(title[0],center+Vector3(.018*side,-.176,.0),.169,WHITE,yaw,2.51)
  strip(p(j+side*.976,.878,z),Vector3(.043,.379,2.88),"e8e6dd",.87)
  text3("HONG KONG     香港國際機場",p(j+side*1.013,.88,z),.121,NAVY,yaw,2.533,false)
 for j in 5:
  var kz=z+(j-2.)*1.645
  var base=p(50.,0.,kz)
  block(base+Vector3(.056,.46,0.),Vector3(.548,.892,.542),"9faeaf",METAL)
  box(base+Vector3(-.181,.52,0.),Vector3(.143,.822,.562),IVORY,PANEL)
  box(base+Vector3(.0,.088,.0),Vector3(.731,.141,.66),"556364",METAL)
  box(base+Vector3(-.061,.989,.0),Vector3(.819,.129,.729),"ebeeeb",PANEL)
  var tilt0=Basis(Vector3.FORWARD,.263)
  part(0,base+Vector3(.067,1.33,0.),Vector3(.158,.651,.788),tilt0,BLACK,METAL,.0)
  part(0,base+Vector3(-.021,1.36,.0),Vector3(.023,.563,.704),tilt0,col,BASIC,.559)
  preload("res://scripts/display_finish.gd").lcd(self,base+Vector3(.067,1.33,.0)+tilt0*Vector3(-.111,.0,.0),-PI*.5,.729,.587,5,0,0,.263)
  box(base+Vector3(-.273,.813,.0),Vector3(.046,.147,.397),BLACK)
  strip(base+Vector3(-.308,.813,.0),Vector3(.02,.017,.322),JADE,1.442)
  box(base+Vector3(-.217,1.061,-.147),Vector3(.286,.048,.181),BLACK)
  strip(base+Vector3(-.24,1.094,-.147),Vector3(.195,.013,.142),"85cce1",.693)
 lamp(p(66.,5.382,z),WHITE,2.1,12.)
 lamp(p(85.,5.382,z),"ffe6c2",1.35,10.)

func case_at(at:Vector3,j:int):
 box(at+Vector3.UP*.353,Vector3(.36,.581,.25),["3a4552","a4947e","7c3643","54909c"][j%4],FABRIC)
 for d in [-.088,.088]:
  post(at+Vector3(d,.794,-.081),.014,.375,SILVER)
  post(at+Vector3(d,.04,.0),.037,.08,CHARCOAL)
 box(at+Vector3(.0,.997,-.081),Vector3(.217,.035,.046),BLACK)
 box(at+Vector3(.0,.351,.0),Vector3(.374,.575,.031),"232a33",METAL)
 for dx in range(-2,3):
  box(at+Vector3(dx*.051,.362,.124),Vector3(.019,.427,.019),["475769","bbaa8f","984952","5d98a9"][j%4])
 box(at+Vector3(.11,.701,-.08),Vector3(.072,.155,.019),WHITE,PANEL)
const CONNECTIONS=[
 ["19:30","QF 128","悉尼","Sydney","1","Qantas","A330"],
 ["19:35","CX 751","曼谷","Bangkok","23","Cathay Pacific","A350"]]

var flight_screen
func board_at(v:Vector3,x:float,side:float):
 var yaw=-PI*.5
 var frames0=TIMETABLE+CONNECTIONS
 frames0.sort_custom(func(a0,b0):return a0[0]<b0[0])
 for d in [-4.61,4.61]:
  post(v+Vector3(.0,-.669,d),.094,5.819,SILVER)
  post(v+Vector3(.0,-3.262,d),.308,.117,CHARCOAL)
 block(v,Vector3(.371,4.159,9.867),"131d26",METAL)
 # Keep the surveyed backing surfaces so lightmap chart indices remain stable.
 invisible_proxy=true
 box(v+Vector3(-.202,1.691,0.),Vector3(.048,.587,9.742),"033376",PANEL)
 for j in frames0.size():
  var pos=v+Vector3(-.214,.902-.209*j,.0)
  box(pos,Vector3(.034,.204,9.736),"0b3567",PANEL)
  box(pos+Vector3(-.034,.0,-3.432),Vector3(.024,.156,.237),CYAN,PANEL)
 for z in [-3.22,-.02,3.231]:box(v+Vector3(-.241,-.46,z),Vector3(.009,2.921,.013),"060e17")
 invisible_proxy=false
 flight_screen=preload("res://scripts/display_finish.gd").lcd(self,v+Vector3(-.193,.0,.0),yaw,9.811,4.106,1,0)
 panel(v+Vector3(.26,.0,.0),8.974,"↑   機場快綫    巴士    的士","Airport Express     Bus     Taxi",PI*.5,GOLD,1.916,NAVY)
 plant(p(x,.0,side*14.316),1.48)
func info_desk():
 for x in [39.,100.62]:
  for s in [-1.,1.]:
   board_at(p(x,3.397,s*8.499),x,s)

 for s in [-1.,1.]:
  for i in 4:
   var at=p(44.,.0,s*(17.413+i*7.71))
   seats(at,7,-PI*.5,"456377")
   case_at(at+Vector3(-.489,.0,2.422),i)
   if i%2:person("chi",at,-PI*.5,true)


func control_desk(base:Vector3,dir:float,span:float):
 var face=dir*PI*.5
 for s in [-1.,1.]:
  var mid=base+Vector3(.0,.0,span*s)
  block(mid+Vector3.UP*.527,Vector3(2.231,1.054,.316),"c8cecd",METAL)
  box(mid+Vector3.UP*1.072,Vector3(2.319,.092,.342),"202f38",METAL)
  box(mid+Vector3(dir*.64,1.348,.0),Vector3(.181,.621,.251),"314453",PANEL)
  box(mid+Vector3(dir*.742,1.416,.0),Vector3(.041,.31,.217),BLACK,METAL)
  preload("res://scripts/display_finish.gd").lcd(self,mid+Vector3(dir*.768,1.416,.0),face,.208,.303,8,0)
  strip(mid+Vector3(dir*1.118,.625,.0),Vector3(.046,.583,.068),"2ef29f",1.518)
  strip(mid+Vector3(dir*.934,1.137,.0),Vector3(.176,.02,.168),"95cedb",.931)
  box(mid+Vector3(0.,1.52,.0),Vector3(.891,.811,.044),"a3d4dd",GLASS)
  box(mid+Vector3(-.398,1.469,.0),Vector3(.077,.763,.053),SILVER,METAL)
  if s*dir>0.:
   post(mid+Vector3(-dir*.813,1.472,0.),.087,.833,"737e83")
   box(mid+Vector3(-dir*.823,1.769,.0),Vector3(.156,.396,.353),BLACK,PANEL)
   preload("res://scripts/display_finish.gd").lcd(self,mid+Vector3(-dir*.739,1.769,.0),face,.314,.376,8,0)
func passport():
 for side in [-1.,1.]:
  block(p(106.,3.647,side*28.6),Vector3(.56,7.318,38.82),IVORY,PANEL)
  for j in 12:
   box(p(105.614,3.682,side*(10.29+j*3.186)),Vector3(.141,7.282,.071),SILVER,METAL)
  seats(p(102.872,0.,side*23.),13,-PI*.5,"385a65")
  panel(p(105.611,3.021,side*18.2),7.473,"離港    自助保安閘口","Departures    E-Security Gates",-PI*.5,GOLD,1.62,NAVY)
  block(p(114.76,2.67,side*10.859),Vector3(17.004,5.341,.176),IVORY,PANEL)
  for j in 7:
   var x=107.31+j*2.46
   box(p(x,2.752,side*10.676),Vector3(2.288,3.539,.097),"6d92ae",GLASS)
   box(p(x,.897,side*10.586),Vector3(2.464,.083,.116),SILVER,METAL)
  belt_line(99.68,side*2.891,3,2.47,Vector3.RIGHT,NAVY)
  belt_line(102.06,side*5.344,2,2.47,Vector3.RIGHT,NAVY)
  for z in [3.671,8.041]:
   rod(p(105.277,3.9,z*side),p(105.277,11.971,z*side),.042,SILVER)
  for x in [107.,110.,113.,116.,119.,122.]:
   box(p(x,5.575,side*5.473),Vector3(2.987,.203,10.973),IVORY,PANEL)
   strip(p(x,5.424,side*5.473),Vector3(.387,.056,10.421),WHITE,2.43)
   strip(p(x+1.441,5.452,side*5.473),Vector3(.014,.059,10.911),"81888b",.11)
  lamp(p(110.,4.744,side*3.972),WHITE,1.713,7.8)
  lamp(p(119.,4.744,side*3.972),WHITE,1.557,7.32)
 for j in range(-4,5):
  var z=j*2.04
  control_desk(p(106.,.0,z),-1.,.823)
  if j%2==0:
   for s in [-1.,1.]:
    block(p(112.8,1.226,z+.812*s),Vector3(1.191,2.451,.291),"f0f4f4",PANEL)
    box(p(112.76,1.207,z+.647*s),Vector3(.983,2.245,.041),"66919a",PANEL)
    strip(p(112.196,1.294,z+.819*s),Vector3(.061,2.148,.053),"72efd3",1.087)
   box(p(112.77,2.47,z),Vector3(1.231,.23,1.934),IVORY)
   strip(p(112.141,2.447,z),Vector3(.031,.076,.491),JADE,1.265)
   control_desk(p(120.618,.0,z),-1.,.842)
   var n=str(5+j)
   box(p(120.6,2.32,z),Vector3(.239,.443,1.821),NAVY,PANEL)
   text3("↑   "+n+"    e-Channel",p(120.457,2.325,z),.165,JADE,-PI*.5,1.622)
  else:
   block(p(112.118,.54,z),Vector3(6.843,1.063,1.404),"b7c4c8",METAL)
   box(p(112.412,1.421,z),Vector3(3.083,1.216,1.592),"ebefed",PANEL)
   box(p(112.422,1.578,z),Vector3(2.294,1.151,1.574),"f2f6f3",PANEL)
   for s in [-1.,1.]:
    box(p(112.448,1.36,z+.812*s),Vector3(2.301,.821,.043),"e3eeed",PANEL)
    strip(p(112.47,1.652,z+.842*s),Vector3(1.975,.059,.033),"1bafac",1.111)
    box(p(112.412+1.567*s,1.348,z),Vector3(.113,.819,1.221),BLACK,FABRIC)
    for t in range(9):box(p(112.412+1.641*s,1.321,z+(t-4)*.129),Vector3(.028,.684,.017),"444c53",FABRIC)
    for t in range(9):box(p(112.412+s*(1.68+t*.158),1.095,z),Vector3(.113,.113,1.309),"637274",METAL)
   for t in [108.982,109.817,114.831]:
    box(p(t,1.207,z),Vector3(.763,.166,.986),"a6bebf",PANEL)
    box(p(t,1.289,z),Vector3(.667,.034,.853),"728a8d",PANEL)
   block(p(120.33,.623,z),Vector3(2.348,1.237,1.526),"a7b1b4",METAL)
   box(p(120.33,1.839,z),Vector3(.133,1.394,1.526),"9bb7c1",GLASS)
   preload("res://scripts/display_finish.gd").monitor(self,p(120.17,1.37,z),-PI*.5,.709,.365)
   box(p(120.241,1.37,z),Vector3(.13,.391,.744),BLACK)
   for side in [-1.,1.]:post(p(120.33,1.896,z+side*.711),.048,1.366,SILVER)
 for x in [105.46,109.3,118.547]:
  var content0=["離港    Departures","自助保安閘口    E-Security Gates"] if x<106. else ["保安檢查    Security Check","所有旅客    All Passengers"] if x<115. else ["出境檢查    Immigration","e-道    e-Channel      ↑     訪港旅客    Visitors"]
  box(p(x,3.677,.0),Vector3(.246,1.46,19.246),NAVY,PANEL,0.,.41)
  text3(content0[0],p(x-.148,3.946,0.),.535,GOLD,-PI*.5,18.)
  text3(content0[1],p(x-.148,3.324,0.),.359,WHITE,-PI*.5,18.)
  for side in [-1.,1.]:
   text3("↑",p(x-.148,3.691,side*8.519),.81,GOLD,-PI*.5,.915)
   rod(p(x,4.416,side*7.351),p(x,5.521,side*7.351),.027,SILVER)
 panel(p(123.,3.93,0.),18.89,"抵港     行李認領    →","Arrivals     Baggage Reclaim    L5",PI*.5,GOLD,1.716,NAVY)
 for position0 in [p(107.,.0,-5.36),p(116.314,.0,3.168),p(103.318,.0,6.611),p(117.528,.0,-4.92)]:person("ho",position0,-PI*.5)

const LOWER=-7.04
var claimed=false
var customs=""
func arr(x,y,z):
 return p(x,LOWER+y,z)
func level_connection(x:float,z:float,line:String):
 stairs(x,MID+z,MID+z+16.,h,h+LOWER,3.93,true,"7e878a")
 for side in [-1.,1.]:
  var a=p(x+side*2.024,.0,z)
  var q=arr(x+side*2.024,.0,z+16.)
  hull(a+Vector3(0.,-3.29,8.),Vector3(.094,9.283,16.))
  beam(a-Vector3.UP*.384,q-Vector3.UP*.384,.261,.45,"617482")
  for j in 9:
   var pt=p(x+side*2.007,.0,z+j*2.)
   post(pt+Vector3.UP*.541,.043,1.095,SILVER)
   if j<8:box(pt+Vector3(.0,.513,1.),Vector3(.064,.981,1.972),"97b0bc",GLASS)
  rod(a+Vector3.UP*1.091,a+Vector3(.0,1.091,16.),.057,SILVER)
  rod(a+Vector3.UP*3.517,a+Vector3.UP*6.64,.051,SILVER)
 railing(p(x-2.,0.,z+16.),p(x+2.,0.,z+16.),.135)
 hull(p(x,.556,z+16.044),Vector3(4.,1.117,.092))
 panel(p(x,3.171,z-.16),4.31,"↓  "+line,"Arrivals    L5",PI,GOLD,1.024,NAVY)
 panel(arr(x,3.04,z+16.567),4.172,"↑    離港大堂","Departures    L7",0.,GOLD,.86,NAVY)
 lamp(arr(x,4.372,z+14.),WHITE,2.4,8.)
func arrivals():
 level_connection(94.,22.,"接機大堂")
 level_connection(156.,3.2,"抵港    行李認領")
 floorplate(84.,166.,MID+.4,MID+44.,h+LOWER,"acb1b0")
 for k in [84.,166.]:
  block(arr(k,3.,22.2),Vector3(.347,6.17,43.59),IVORY,PANEL)
 for z in [.4,44.]:
  block(arr(125.,3.,z),Vector3(82.,6.17,.312),"b5c0c5",METAL)
  for i in 16:
   var x=86.58+i*5.13
   box(arr(x,2.706,z+(.202 if z<1. else -.202)),Vector3(4.998,3.25,.113),"7196ac",GLASS)
   strip(arr(x,4.61,z+(.272 if z<1. else -.272)),Vector3(5.024,.176,.138),WHITE,.967)
 for i in 16:
  var x=86.5+i*5.082
  for j in 8:
   var z=3.041+j*5.449
   if absf(x-94.)<4.82 and z>19. and z<40.78:continue
   if absf(x-156.)<4.582 and z<21.966:continue
   box(arr(x,5.326,z),Vector3(5.024,.152,5.42),"dce0df",PANEL)
   for s in [-1.,1.]:
    strip(arr(x+s*1.79,5.221,z),Vector3(.181,.076,4.617),"f4fafb",2.441)
   if (i+j)%3==0:lamp(arr(x,4.64,z),"e7eeff",2.17,9.01)
 for x in [89.,101.,113.,136.,154.,162.]:
  for z in [7.,(13. if x==113. else 20.),36.]:
   if x==154.:continue
   post(arr(x,2.67,z),.399,5.34,SILVER)
   post(arr(x,.424,z),.425,.838,"6d7983")
   hull(arr(x,1.,z),Vector3(.72,2.,.72))
 for x in [105.,144.]:
  for z in [7.,36.19]:
   block(arr(x,2.644,z),Vector3(.51,5.29,13.52),IVORY,PANEL)
   for j in range(-4,5):
    box(arr(x+.283,2.691,z+j*1.453),Vector3(.073,5.114,.032),SILVER)
 for j in range(-3,4):
  control_desk(arr(144.,.0,21.6+j*2.168),1.,.896)
 panel(arr(145.33,3.363,21.624),15.44,"入境檢查    所有旅客","Immigration    All Passengers",PI*.5,GOLD,1.568,NAVY)
 panel(arr(151.2,3.531,21.64),8.68,"↑  抵港    行李認領","Arrivals   •   Baggage Reclaim",PI*.5,GOLD,1.194,NAVY)
 for sign0 in [-1.,1.]:
  var z=21.6+sign0*3.89
  var is_red=sign0>0
  var c0="bc2334" if is_red else "067147"
  box(arr(105.,3.619,z),Vector3(.62,2.041,7.753),c0,PANEL,.0,.581)
  text3("紅通道" if is_red else "綠通道",arr(105.338,4.024,z),.551,WHITE,PI*.5,6.39)
  text3("有物品申報" if is_red else "無物品申報",arr(105.338,3.47,z),.371,WHITE,PI*.5,6.2)
  text3("Goods to declare" if is_red else "Nothing to declare",arr(105.338,3.025,z),.297,WHITE,PI*.5,6.2)
  for side in [-1.,1.]:
   var w=z+3.617*side
   block(arr(105.,1.37,w),Vector3(.766,2.746,.412),c0,PANEL)
   block(arr(105.,.513,w-side*.748),Vector3(4.092,1.017,1.316),IVORY,PANEL)
   box(arr(105.,1.08,w-side*.748),Vector3(4.18,.123,1.428),SILVER,METAL)
   preload("res://scripts/display_finish.gd").monitor(self,arr(105.818,1.331,w-side*.748),PI*.5,.711,.395)
   box(arr(105.76,1.331,w-side*.748),Vector3(.102,.418,.732),BLACK)
   plant(arr(102.42,.0,w-side*.824),1.223)
  for v in range(5):
   box(arr(108.177+v*.861,.012,z),Vector3(.57,.018,3.108),c0,PANEL)
  person("lei" if is_red else "wan",arr(106.,0.,z+1.426),PI*.5)
 panel(arr(113.7,3.827,21.6),12.06,"海關    ↑    抵港大堂","Customs     •     Arrivals Hall",PI*.5,GOLD,1.49,NAVY)
 for i in 4:
  var z=[5.93,14.193,29.31,37.66][i]
  var cx=125.
  block(arr(cx,.361,z),Vector3(17.432,.734,3.076),SILVER,METAL)
  for side in [-1.,1.]:
   post(arr(cx+side*8.672,.372,z),1.534,.722,SILVER)
   post(arr(cx+side*8.672,.749,z),1.469,.089,BLACK)
   post(arr(cx+side*8.672,.864,z),.511,.274,"98a6a8")
   for r in range(45):
    box(arr(cx+(r-22.)*.379,.735,z+side*.972),Vector3(.362,.092,1.041),"293238" if (r%7) else "555a60",FABRIC)
  box(arr(cx,.862,z),Vector3(17.361,.269,.878),"bfc5c4",METAL)
  for side in [-1.,1.]:
   var rim=z+1.525*side
   box(arr(cx,.302,rim),Vector3(17.332,.424,.069),"737b7d",METAL)
   box(arr(cx,.633,rim),Vector3(17.384,.043,.095),"2c3639",METAL)
   strip(arr(cx,.11,rim),Vector3(17.307,.029,.082),"ffd48b",1.664)
   for j in range(-7,8):
    box(arr(cx+j*1.134,.391,rim+side*.042),Vector3(.021,.493,.023),"393e43",METAL)
   for k in 32:
    var ang=k*TAU/32.
    var az=Basis(Vector3.UP,ang)
    var p0=arr(cx+8.672*side,.797,z)
    box(p0+az.z*1.024,Vector3(.021,.011,.91),"171d21",METAL,ang)
   for j in range(-22,23):
    box(arr(cx+float(j)*.379,.783,z+side*.944),Vector3(.014,.014,1.072),"161b20",METAL)
   post(arr(cx+8.672*side,.103,z),1.519,.201,"242c31")
   box(arr(cx,.023,rim+side*.722),Vector3(16.337,.012,.046),"ebc676",PANEL)
  for side in [-1.,1.]:
   var x=cx+side*3.886
   for s in [-1.,1.]:
    post(arr(x+.814*s,1.396,z),.055,1.067,SILVER)
   box(arr(x,1.646,z),Vector3(2.079,.92,.186),NAVY,PANEL)
   for s in [-1.,1.]:
    text3("香港國際機場",arr(x,1.787,z+s*.102),.18,WHITE,.0 if s>0 else PI,1.88)
    text3("HONG KONG",arr(x,1.504,z+s*.102),.179,GOLD,.0 if s>0 else PI,1.81)

  post(arr(cx,2.159,z),.066,2.66,SILVER)
  for side in [-1.,1.]:
   var rz=.0 if side>0 else PI
   var screen0=arr(cx,2.758,z+side*.093)
   box(screen0,Vector3(4.163,1.366,.141),NAVY,PANEL)
   preload("res://scripts/display_finish.gd").lcd(self,screen0+Vector3(.0,.0,side*.079),rz,4.092,1.318,6,i)

 for z in [12.,16.,26.,31.]:
  seats(arr(88.,.0,z),5,PI*.5,"44657a")
  case_at(arr(89.,0.,z+.47),int(z))
  plant(arr(87.,0.,z+1.798),1.43)
 panel(arr(92.05,3.517,13.781),6.736,"接機大堂  A    ↑    機場快綫","Arrivals Hall A    Airport Express",PI*.5,JADE,1.284,NAVY)
 panel(arr(86.15,3.388,21.761),7.26,"歡迎來到香港","Welcome to Hong Kong",PI*.5,GOLD,1.624,NAVY)


func below():
 return local().y<h-3.54
func arrival_zone():
 var v=local()
 if v.x>142.:return "immigration"
 if v.x>112.:return "claim"
 if v.x>102.:return "customs"
 return "welcome"

func boutiques():
 for i in 2:
  var zero=i==0
  var x=132.899+i*11.982
  var col="251f1d" if zero else "eee9df"
  var label0="DUTY ZERO" if zero else "BEAUTY & YOU"
  var metal="ba9562" if zero else "b48675"
  block(p(x,2.389,-19.31),Vector3(11.963,4.778,.237),col,PANEL)
  box(p(x,4.823,-14.255),Vector3(11.982,.303,10.31),col,PANEL)
  box(p(x,4.087,-9.113),Vector3(11.962,1.323,.351),"121316" if zero else "e4ded9",PANEL)
  strip(p(x,3.432,-9.079),Vector3(11.964,.047,.386),"ffdfac",1.648)
  text3(label0,p(x-.493 if zero else x,4.107,-8.904),.722,WHITE if zero else "272327",.0,9.553,zero)
  if zero:text3("by cdf",p(x+2.217,3.962,-8.881),.297,GOLD,.0,1.798)
  for end in [-1.,1.]:
   var px=x+end*5.837
   block(p(px,1.802,-9.351),Vector3(.249,3.616,.636),metal,METAL)
   strip(p(px,1.88,-9.001),Vector3(.067,3.011,.027),PAPER,1.1)
  for j in 3:
   var xx=x+(j-1)*3.793
   var brand=["GLENFIDDICH","THE MACALLAN","HENNESSY","DIOR","CHANEL","LANCÔME"][i*3+j]
   var back="171715" if zero else "242025"
   box(p(xx,2.082,-18.773),Vector3(3.719,4.15,.41),back,PANEL)
   text3(brand,p(xx,3.401,-18.537),.304,WHITE,.0,3.275)
   for k in 5:
    var y=.312+.558*k
    box(p(xx,y,-18.324),Vector3(3.64,.068,.67),metal,METAL)
    strip(p(xx,y+.49,-18.043),Vector3(3.555,.035,.047),PAPER if zero else WHITE,1.553)
    for item in range(11):
     var a=p(xx+(item-5)*.297,y+.224,-18.219)
     var color0=["b16036","bf8451","81523e","6c3523","8c6343","a7bdbb"][posmod(item/4+j+k,6)] if zero else ["d1adb7","dbc294","d5d0c1","ebdbdd","e0d8be","dac5bb"][posmod(item/4+j+k,6)]
     box(a,Vector3(.209,.372,.239),color0,PANEL)
     box(a+Vector3(.0,.049,.129),Vector3(.142,.086,.017),IVORY,PANEL)
   var pos0=p(xx,.0,-11.43 if j!=1 else -14.23)
   block(pos0+Vector3.UP*.457,Vector3(2.381,.898,1.229),col,WOOD)
   box(pos0+Vector3.UP*.913,Vector3(2.536,.093,1.302),IVORY,MARBLE)
   strip(pos0+Vector3.UP*.852,Vector3(2.427,.039,1.254),PAPER,1.802)
   box(pos0+Vector3.UP*.079,Vector3(2.431,.137,1.264),metal,METAL)
   text3(brand,pos0+Vector3(.0,.466,.636),.173,PAPER if zero else BLACK,.0,2.218,zero)
   var h0=.278 if zero else .203
   for k in 8:
    for r in 2:
     var item=pos0+Vector3((k-3.5)*.273,.974,-.354+r*.504)
     post(item+Vector3.UP*h0*.51,.086,h0,"92562b" if zero else ["c99192","c7bdb7","dfcbb0"][j],METAL)
     post(item+Vector3.UP*(h0+.059),.041 if zero else .069,.116,BRASS if k%3 else BLACK)
     box(item+Vector3(.0,h0*.51,.082),Vector3(.116,.076,.021),PAPER)
   if zero:
    for off in [-.55,.55]:strip(p(xx+off,4.573,-14.),Vector3(.093,.048,8.909),"ffdcab",2.23)
   else:
    for z in [-12.182,-16.265]:
     for k in 24:
      var u=TAU*k/24.
      var v=TAU*(k+1)/24.
      var pos1=p(xx,4.347,z)
      beam(pos1+Vector3(cos(u),.0,sin(u))*1.47,pos1+Vector3(cos(v),.0,sin(v))*1.47,.123,.137,WHITE,BASIC,2.587)
   lamp(p(xx,3.476,-13.97),"ffe0bc" if zero else "fff8f4",3.862,7.)
  person("lei" if zero else "wan",p(x+.38,.0,-15.34),.0)
 plant(p(151.879,.0,-9.329),1.59)

func piazza():
 boutiques()
 coffee_shop(1.)
 for s in [-1.,1.]:
  var face=PI if s>0. else .0
  # Restrooms with a baffled doorway, vanity and private stalls.
  block(p(208.,2.084,16.36*s),Vector3(15.,4.176,.217),IVORY,TILE)
  block(p(214.481,2.08,11.26*s),Vector3(12.132,4.156,.212),"8198a7",TILE)
  block(p(202.71,2.08,11.26*s),Vector3(4.43,4.156,.212),"8198a7",TILE)
  for end in [200.56,215.47]:
   block(p(end,2.08,13.876*s),Vector3(.213,4.151,5.238),IVORY,TILE)
  box(p(208.,4.136,s*13.89),Vector3(15.3,.151,5.367),IVORY,PANEL)
  panel(p(206.794,3.26,s*11.08),5.62,"洗手間    "+("女" if s>0 else "男"),"Toilets     WC",face,GOLD,.994,NAVY)
  strip(p(207.41,3.987,s*13.65),Vector3(13.06,.056,.34),"f1ffff",2.57)
  block(p(203.,.438,s*15.81),Vector3(4.68,.875,.881),IVORY,MARBLE)
  box(p(203.,1.726,s*16.117),Vector3(4.61,1.477,.111),"8bb0bc",METAL)
  for i in 3:
   post(p(201.436+1.496*i,.889,s*15.79),.273,.113,WHITE,MARBLE)
   post(p(201.436+1.496*i,1.059,s*16.071),.031,.306,SILVER)
  for i in 5:
   block(p(206.15+1.931*i,1.119,s*14.963),Vector3(1.862,2.08,.143),"becacb",PANEL)
   box(p(205.511+1.931*i,1.131,s*14.86),Vector3(.083,.091,.113),BLACK)
  lamp(p(206.,3.154,s*13.587),WHITE,2.213,6.72)
func pier_gate(i:int):
 var x=spot[i].x
 var s=signf(spot[i].y)
 var face=PI if s>0. else .0
 var r=TIMETABLE[i]
 var col=[CYAN,"af2342",CYAN,CYAN,CYAN,"594a3f","293d81","1f4295","b5264e","0d2352","aa1b2d","aa1b2d"][i]
 var at=p(x,.0,spot[i].y)
 var plane=Basis(Vector3.UP,face)
 var arr0=at+plane*Vector3(-.487,3.128,.383)
 box(arr0,Vector3(7.682,1.844,.239),BLACK,METAL,face)
 box(arr0+plane*Vector3(-2.879,.0,.137),Vector3(1.825,1.724,.053),NAVY,PANEL,face,.439)
 text3("離港",arr0+plane*Vector3(-2.881,.189,.193),.341,GOLD,face,1.721)
 text3("Departures",arr0+plane*Vector3(-2.881,-.207,.193),.227,WHITE,face,1.721)
 for j in 2:
  var flight=arr0+plane*Vector3(-.481+j*2.862,.0,.126)
  box(flight,Vector3(2.836,1.743,.06),"0c1116",METAL,face)
  box(flight+plane*Vector3(.0,.597,.038),Vector3(2.804,.466,.021),"101318",METAL,face)
  box(flight+plane*Vector3(.0,-.628,.048),Vector3(2.738,.323,.029),"101318",METAL,face)
  preload("res://scripts/display_finish.gd").lcd(self,flight+plane*Vector3(.0,.0,.067),face,2.833,1.738,0,2*i+j)
 for d in [-3.121,2.197]:
  rod(arr0+plane*Vector3(d,.904,.0),arr0+plane*Vector3(d,5.452,.0),.053,SILVER)
 var q=at+plane*Vector3(-5.371,0.,1.111)
 block(q+Vector3.UP*2.012,Vector3(1.851,4.024,1.221),NAVY,PANEL,face)
 for yaw in [face,face+PI*.5,face-PI*.5]:
  var dist0=.636 if yaw==face else .946
  var az=Basis(Vector3.UP,yaw)
  text3(r[4] if yaw==face else "→" if yaw>face else "←",q+az*Vector3(.0,3.217,dist0),1.024,GOLD,yaw,1.671 if yaw==face else 1.17)
  text3("登機閘口   Gate",q+az*Vector3(.0,2.446,dist0),.172,PAPER,yaw,1.137)
 var kiosk=q+plane*Vector3(.0,1.46,.668)
 box(kiosk,Vector3(1.504,1.223,.04),BLACK,METAL,face)
 invisible_proxy=true
 for l in 3:
  var line=kiosk+plane*Vector3(.0,.162-.254*l,.035)
  box(line,Vector3(1.426,.219,.027),BLACK,METAL,face)
 invisible_proxy=false
 preload("res://scripts/display_finish.gd").lcd(self,kiosk+plane*Vector3(.0,.0,.029),face,1.471,1.184,7,0)

 block(at+plane*Vector3(-1.981,.524,.0),Vector3(3.849,1.048,1.184),"bbbdba",METAL,face)
 box(at+plane*Vector3(-1.983,1.09,.0),Vector3(4.072,.129,1.22),WHITE,MARBLE,face)
 box(at+plane*Vector3(-1.981,.638,.607),Vector3(3.768,.678,.032),col,PANEL,face)
 if r[1].begins_with("CX"):corporate(at+plane*Vector3(-1.98,.621,.643),face,2.682)
 else:carrier_mark(r[1].left(2),at+plane*Vector3(-1.98,.621,.63),face,2.98)
 for j in [-2.978,-.94]:
  preload("res://scripts/display_finish.gd").monitor(self,at+plane*Vector3(j,1.384,-.048),face+PI,.605,.366)
  box(at+plane*Vector3(j,1.384,.0),Vector3(.622,.389,.087),BLACK,METAL,face)
  person("yan" if j> -1. else "ho",at+plane*Vector3(j,.0,-1.211),face)
 for j in range(4):
  var post0=at+plane*Vector3(.373+j*1.358,.0,.0)
  block(post0+Vector3.UP*.536,Vector3(.319,1.072,1.783),SILVER,METAL)
  box(post0+Vector3.UP*1.08,Vector3(.371,.134,1.816),BLACK,PANEL)
  strip(post0+plane*Vector3(.0,.616,.901),Vector3(.041,.804,.041),JADE,1.221)
  post(post0+Vector3.UP*1.407,.037,.639,CHARCOAL)
  box(post0+Vector3.UP*1.694,Vector3(.273,.421,.113),BLACK,PANEL)
  box(post0+plane*Vector3(.0,1.688,.067),Vector3(.233,.331,.022),BLACK,METAL)
  preload("res://scripts/display_finish.gd").lcd(self,post0+plane*Vector3(.0,1.688,.083),face,.231,.327,8,0)
  strip(post0+plane*Vector3(.0,1.16,.533),Vector3(.239,.031,.31),"83d0bc",.803)
 for j in range(3):
  # Leave a clear central approach for the traveller and the follow camera.
  var sign0=at+plane*Vector3([-1.264,2.389,4.436][j],.0,4.971)
  hull(sign0+Vector3.UP*1.067,Vector3(.873,2.134,.148),face)
  hull(sign0+plane*Vector3(.0,.491,-1.733),Vector3(.143,.982,3.433),face)
  belt_line(sign0.x,sign0.z-MID,3,1.738,plane*Vector3.FORWARD,col)
  var plaque=sign0+Vector3.UP*1.688
  post(sign0+Vector3.UP*.861,.036,1.722,SILVER)
  box(plaque,Vector3(.872,.89,.113),col,PANEL,face)
  var content0=["頭等  /  商務\nFirst  Business","特選經濟\nPremium\nEconomy","經濟客艙\nEconomy"][j]
  text3(content0,plaque+plane*Vector3(.0,.0,.074),.121,WHITE,face,.799)
  strip(plaque+plane*Vector3(.0,-.349,.074),Vector3(.802,.027,.018),GOLD,1.,face)
 for c in [-1.,1.]:
  for n0 in range(2):
   var px=x+(10.64+n0*6.381)*c
   if px>152. and px<161. and s>0.:continue
   box(p(px,.008,(10.491+absf(spot[i].y)-13.)*s),Vector3(6.379,.016,12.223),"536070",FABRIC)
   for row in 3:
    var seat=p(px,.0,(6.+row*2.612+absf(spot[i].y)-13.)*s)
    var cloth="9b3041" if posmod(row+n0+i+int(c),3)==1 else ("62666d" if row==1 else "384652")
    seats(seat,8,face+PI,cloth)
    var support=Basis(Vector3.UP,face+PI)
    for leg in [-1.,1.]:
     var v0=seat+support*Vector3(leg*1.878,.273,-.067)
     for fwd in [-1.,1.]:
      beam(v0,v0+support*Vector3(.0,-.224,.243*fwd),.043,.078,"7d8284",METAL)
    if row==1:
     person("ho" if c>0 else "lei",seat+Vector3(.322,.0,.0),face+PI,true)
     case_at(seat+Vector3(-2.139,.0,.413*s),n0)
    if row!=1 and posmod(n0*3+i+row+int(c),3)!=0:
     var which=posmod(n0*3+i+row+int(c)*3,7)
     person(["lin","wai","yat","wan","chi","yan","cho"][which],seat+Vector3((float(which)-3.5)*.626,.0,.0),face+PI,true,["chat","article","","news","","chat",""][which])
    if row==0 and n0==0:case_at(seat+Vector3(.94,.0,s*.521),i+1)
    var hub=seat+Vector3(2.718,.0,0.)
    box(hub+Vector3.UP*.478,Vector3(.234,.951,.352),CHARCOAL,METAL)
    strip(hub+Vector3.UP*.963,Vector3(.242,.033,.362),"50cceb",1.045)
    box(hub+Vector3(.0,.798,-.183*s),Vector3(.165,.087,.032),SILVER,METAL)
 lamp(at+Vector3(0.,4.847,-3.722*s),"f6f2e1",2.29,11.)
func gate_seats():
 for i in spot.size():pier_gate(i)
 # The two suspended blades separate the gate directions at eye height.
 for x0 in [149.36,205.4,289.11,372.5,451.,527.]:
  for s0 in [-1.,1.]:
   var at0=p(x0,5.811,3.453*s0)
   box(at0,Vector3(.149,4.316,1.15),"0b2450",PANEL,.0,.212)
   for dx in [-.384,.384]:rod(at0+Vector3(.0,2.12,dx),at0+Vector3(.0,4.526,dx),.024,SILVER)
   for side in [-1.,1.]:
    var face=PI*.5*side
    var plate=at0+Vector3.RIGHT*.088*side
    var dest0=("25" if s0<.0 else "26") if x0<200. else ("27" if s0<.0 else "28")
    if x0>520.:dest0="34" if s0>.0 else "33"
    elif x0>450.:dest0="32" if s0>.0 else "33"
    elif x0>365.:dest0="30" if s0>.0 else "31"
    elif x0>275.:dest0="28" if s0>.0 else "29"
    text3("閘口",plate+Vector3.UP*1.111,.241,PAPER,face,.77)
    text3("Gates",plate+Vector3.UP*.781,.222,PAPER,face,.97)
    text3(dest0,plate-Vector3.UP*.022,.669,GOLD,face,.995)
    var sideways=x0>275. and s0<.0
    text3(("←" if side<.0 else "→") if sideways else ("↑" if side<.0 else "↓"),plate-Vector3.UP*1.063,.654,GOLD,face,.831)
 for x in [161.,194.,223.,275.,295.,319.,351.,379.,448.,475.,528.,572.]:
  for s in [-1.,1.]:plant(p(x,.0,17.228*s),1.542)
 if not publish_surfaces:
  populate_terminal()

# Baked on the level collision surfaces with Godot's Recast generator.
# Each loop is a complete accessible circuit on one side of the checkpoint.
var flight_crowd=false
var spacing_frame=.0
var rollers=0
var hold_error=.0
func populate_terminal():
 var journeys=JSON.parse_string(FileAccess.get_file_as_string("res://world/t1flows.hkd"))
 var seq=0
 for plan0 in journeys:
  var lower=plan0[1]
  var sequence=[]
  for a in plan0[2]:sequence.append(p(a[0],(LOWER if lower else .0)+.018,a[1]))
  var size0=int(plan0[3])
  for j in size0:
   var k=seq*31+j*47+11
   var skin=["wai","yan","lei","lin","wan","chi","wing","ho","yat","cho"][posmod(seq*3+j*4,10)]
   var slot=fposmod((j+.271+.13*sin(float(k)))/size0+.0357*(seq-j),1.)
   var pace=1.12+fposmod(.061*(seq-j),.228)+.059*sin(k)
   circulate(skin,sequence,slot,pace,1+posmod(k,7))
   var a=attendants.back()
   a.index=seq
   a.label=plan0[0]
   a.preferred=pace
   a.idle=.0
   a.needs=1.
   a.offset=Vector3.ZERO
   a.drift=Vector3.ZERO
   a.room=plan0[4]
   a.line=a.loop/float(size0)
   a.flow=1.
   a.yield_side=.0
   a.actor_id=attendants.size()-1-j+(j+1)%size0
   a.bag=null
   if (plan0[0]=="central" or plan0[0].begins_with("pier")) and j%3!=2:
    a.bag=b.instance("carryon"+str(posmod(k+j,4)),self,Vector3.ZERO,.0,Vector3.ONE,2)
    a.bag_side=-1. if k%2==0 else 1.
    a.actor.work("aboard",-1,slot)
    a.actor.task=""
    rollers+=1
    roll_case(a)
   seq+=1
 flight_crowd=true

func roll_case(a):
 var actor=a.actor
 var side=a.bag_side
 var dir=actor.basis.orthonormalized()
 var bag=a.bag
 bag.transform=Transform3D(dir,actor.position+dir*Vector3(.376*side,-.013,-.167))
 var grasp=bag.to_global(Vector3(.0,.932,.073))
 var pose=actor.rig
 var d0=actor.workplace[1 if side>0. else 0]
 d0.pole=Vector3(d0.sign*.324,-.163,-.954)
 var wrist=Quaternion(Vector3.BACK,side*.082)*Quaternion(Vector3.RIGHT,-.421)
 var to_grip=Vector3(.0,-.063,.009)
 var aim=pose.to_local(grasp)-wrist*to_grip
 actor.reach(d0,pose.get_bone_global_pose(actor.bones.Chest),aim,.13,.086,wrist)
 var gap=pose.to_global(pose.get_bone_global_pose(d0.k)*to_grip)-grasp
 if actor.finger_control:actor.suit.set_blend_shape_value(1 if side>0. else 2,.809)
 hold_error=maxf(hold_error,gap.length())

func footfall(dt:float):
 # A short forward scan apportions yielding between merging queues. Never
 # change a customer's level or push through the obstacles at the edge.
 spacing_frame-=dt
 var here=local()
 if spacing_frame>.0:return
 spacing_frame=.086
 var nearby=[]
 for a in attendants:
  if not a.has("label"):continue
  a.needs=1.
  a.drift=Vector3.ZERO
  var gap=here-a.actor.position
  var ahead=fposmod(attendants[a.actor_id].way-a.way,a.loop)
  a.flow=clampf(1.+.024*(ahead-a.line),.68,1.141)
  if absf(gap.y)>3.45 or gap.length_squared()>17940.:
   a.idle=.0
   continue
  nearby.append(a)
 for i in nearby.size():
  var a=nearby[i]
  var forward=a.actor.basis.z.normalized()
  var left=a.actor.basis.x.normalized()
  var separation=here-a.actor.position
  var side=left.dot(separation)
  var space=a.room[int(a.room.size()*a.way/a.loop)%a.room.size()]
  var low=.10*float(space[0])
  var high=.10*float(space[1])
  var current=left.dot(a.offset)
  var target=.0
  if absf(separation.y)<1.34 and separation.dot(forward)>-.823 and separation.length_squared()<9. and absf(side+current)<1.122:
   if a.yield_side==.0:
    a.yield_side=-1. if (side+current>.0 and low+side+current>.788) or high-side-current<.788 else 1.
   target=a.yield_side*(.998 if a.bag else .831)+side+current
   target*=1.-smoothstep(1.11,3.,separation.length())
   if absf(side)<.747 and separation.dot(forward)>.0:
    a.needs=minf(a.needs,lerpf(smoothstep(.712,1.638,separation.length()),1.,smoothstep(.45,.737,absf(side))))
  else:a.yield_side=.0
  for j in nearby.size():
   if i==j:continue
   var other=nearby[j]
   var rel=other.actor.position-a.actor.position
   var dist=rel.length_squared()
   if dist>6.713 or absf(rel.y)>.82:continue
   var ahead=rel.dot(forward)
   if ahead<-.11:continue
   var offset=rel.dot(left)
   var gap=.788 if a.bag or other.bag else .636
   if absf(offset)>gap+.329:continue
   var same=forward.dot(other.actor.basis.z.normalized())
   if same<-.49:
    var sign0=1. if absf(offset)<.053 or offset<.0 else -1.
    var amount=.87 if a.bag or other.bag else .684
    var more=clampf((amount-absf(offset))*.63,.0,.493)
    if more>.0:
     var evade=(current+sign0*more)*(1.-smoothstep(1.17,2.59,sqrt(dist)))
     if absf(evade)>absf(target):target=evade
     a.needs=minf(a.needs,.773)
   elif same>.53 or i>j:
    var yield0=smoothstep(gap,gap+.76,ahead)
    a.needs=minf(a.needs,lerpf(yield0,1.,smoothstep(gap-.167,gap+.259,absf(offset))))
  a.drift=left*clampf(target,-low,high)
  if a.idle>2.51 and separation.length_squared()>1.44:a.needs=maxf(a.needs,.48)
  if a.needs<.122:a.idle+=.086
  else:a.idle=.0

func traffic(dt:float):
 if not flight_crowd:
  super.traffic(dt)
  return
 footfall(dt)
 var here=local()
 for a in attendants:
  if not a.has("label"):
   move_guest(a,dt)
   continue
  var actor=a.actor
  var delta0=actor.position-here
  var gap=delta0.length_squared()
  var seen=absf(delta0.y)<5.64 and gap<17830.
  if seen!=actor.visible:
   actor.visible=seen
   if a.bag:a.bag.visible=seen
  a.stopped+=dt
  var interval=.293 if not seen else .085 if gap>2916. else .037 if gap>686. else .0
  if a.stopped<interval:continue
  var step0=a.stopped
  a.stopped=.0
  var speed=move_toward(a.pace,a.preferred*a.needs*a.flow,step0*(4.936 if a.needs<.75 else 1.407))
  a.pace=speed
  a.way=fposmod(a.way+step0*speed,a.loop)
  a.offset=a.offset.lerp(a.drift,1.-exp(-6.811*step0))
  var next=interpolate_guest(a,a.way)
  var facing=interpolate_guest(a,a.way+.49)-interpolate_guest(a,a.way-.123)
  actor.rotation.y=rotate_toward(actor.rotation.y,atan2(facing.x,facing.z),3.761*step0)
  next+=a.offset
  if seen:
   actor.move_torso(actor.basis.inverse()*(next-actor.position),step0,.0)
  position_guest(a,next)
  if not seen:continue
  actor.set_deck(next.y,.0)
  actor.animate(step0,speed,false,false,.0)
  if a.bag:roll_case(a)
 handle_gates(here,dt)

func outlook():
 for s in [-1.,1.]:
  var pos0=Vector3(13.551*s,3.284,.0)
  box(pos0,Vector3(.313,8.053,54.),"526977",METAL)
  for j in range(-10,11):
   strip(pos0+Vector3(-s*.281,1.147,j*2.591),Vector3(.179,3.491,2.447),"90b5cb",.79)
  for j in range(-3,4):
   panel(pos0+Vector3(-s*.461,-.713,j*7.811),6.561,"香港國際機場","Hong Kong International Airport",-s*PI*.5,GOLD,.917,NAVY)
func airfield():
 sunbeam=daylight(true)
 if publish_surfaces:return
 reclaim=preload("res://scripts/baggage.gd").new()
 add_child(reclaim)
 reclaim.build(self)
 apron=preload("res://scripts/flights.gd").new()
 add_child(apron)
 apron.assemble(b,true)
 var background=Node3D.new()
 apron.add_child(background)
 background.transform=Transform3D(Basis(Vector3.UP,apron.ROT),apron.WORLD).affine_inverse()
 var region=g.city.region
 for j in range(23,31):
  for i in range(8,15):
   var key=j*63+i
   if not region.index.has(key):continue
   for kind in ["d","r","b"]:
    if kind=="d" and (j<24 or j>26 or i<9 or i>11):continue
    if not region.index[key].has(kind):continue
    g.city.static_mesh(region.PATH+kind+str(key)+".hkm",background,2,false)
 var sea=PlaneMesh.new()
 sea.size=Vector2(14000,14000)
 var mat=StandardMaterial3D.new()
 mat.albedo_color=Color("426676")
 sea.material=mat
 var mi=MeshInstance3D.new()
 mi.mesh=sea
 mi.position.y=-3.677
 apron.add_child(mi)
 apron.update(e.ORIGIN+p(176.,1.7,-19.),g.time,true)
func apron_view():
 if apron:
  # No sightline from the enclosed station into the airfield.
  var a=local()
  apron.visible=a.x>18.8 or a.z>62. or a.z<B
  if apron.visible:apron.update(g.cam.position,g.time)
func port_at(q:Vector3):
 if q.x<182. or absf(q.z-MID)<20.79:return []
 for lane in gangways:
  if absf(q.x-lane[0])>1.814:continue
  var run=lane[1]*(q.z-lane[2])
  if run>=-.2 and run<=lane[3]+.361:return lane
 return []
func height_at(q:Vector3)->float:
 var lane=port_at(q)
 if not lane.is_empty():return h+.177-.632*maxf(.0,lane[1]*(q.z-lane[2]))/RUNS[lane[4]]
 if on_sky(q):return sky_y(q.z)
 if q.x>=20.28:
  var z=q.z-MID
  for slot in [Vector2(94.,22.),Vector2(156.,3.2)]:
   if absf(q.x-slot.x)<2.02 and z>=slot.y and z<=slot.y+16.:
    var level=h+LOWER*(z-slot.y)/16.
    if q.y>level-.204:return level
  return h+LOWER if q.y<h-3.86 else h
 return super.height_at(q)
func fit(q:Vector3):
 var lane=port_at(local())
 if not lane.is_empty() and lane[1]*(q.z-lane[2])>-.1:
  var run=clampf(lane[1]*(q.z-lane[2]),-.08,lane[3]-.226)
  var floor0=h+.177-.632*run/RUNS[lane[4]]
  return Vector3(clampf(q.x,lane[0]-1.278,lane[0]+1.278),clampf(q.y,floor0+.16,floor0+2.13),lane[2]+lane[1]*run)
 if on_sky(local()) or on_sky(q) and local().y>h-.521:
  var center=sky_x(q.z)
  var span=21. if q.z>336. else 4.78 if q.z<98. or q.z>294. else 9.06
  if q.z<57.16:return Vector3(q.x,clampf(q.y,h+.17,h+6.8),q.z)
  # The camera climbs with the player, not with the far end of its boom.
  return Vector3(clampf(q.x,center-span,center+span),clampf(q.y,sky_y(q.z)+.163,sky_y(q.z)+4.96),minf(q.z,377.62))
 if q.x>19.72 and (absf(q.z-MID)<3. or local().x>20.37):
  if below():
   return Vector3(clampf(q.x,84.4,165.6),clampf(q.y,h+LOWER+.148,h-.89),clampf(q.z,MID+.66,MID+43.8))
  var bound=2.34 if q.x<32. else 47.73 if q.x<124. else 20.735
  if q.x>590.:bound=41.81
  return Vector3(minf(q.x,753.67),clampf(q.y,minf(h,local().y)+.147,h+(3.767 if q.x<32. else 7.971)),clampf(q.z,MID-bound,MID+bound))
 return super.fit(q)
func at_platform():
 return local().x<19.71 and super.at_platform()
func at_surface():
 return local().x<19.71 and super.at_surface()
func terminal_zone():
 var a=local()
 var z=a.z-MID
 if on_sky(a):return "sky"
 if not port_at(a).is_empty():return "gate"
 if a.x<20.32:return "station"
 if below():return arrival_zone()
 if a.x<32.:return "bridge"
 if a.x<96.:return "check"
 if a.x<121.:return "control"
 if a.x<155.:return "sky_entry" if z>4. and absf(a.x-137.)<5.82 else "coffee" if z>4. else "store" if z< -4. else "retail"
 if a.x>200.28 and a.x<215.71 and absf(z)>10.76:return "wc"
 for i in spot.size():
  if Vector2(a.x,z).distance_to(spot[i])<6.8:return str(i)
 return "gate"
func label()->String:
 var k=terminal_zone()
 match k:
  "station":return super.label()
  "immigration":return "查看抵港指引"
  "claim":return "领取行李"
  "customs":return "前往红通道" if local().z-MID>21.6 else "前往绿通道"
  "welcome":return "查看接机大厅指引"
  "sky","sky_entry":return "查看天际走廊指引"
  "bridge":return "查看客运大楼指引"
  "check":return ("重新值机    " if ticket>=0 else "办理登机    ")+TIMETABLE[flight_pick][1]+"   "+TIMETABLE[flight_pick][3]
  "control":return "核验登机牌"
  "store":return "选购免税礼物"
  "coffee":return "点一杯拿铁"
  "wc":return "使用洗手间"
  "retail","gate":return "查看登机牌与航班"
 return "登机口 "+TIMETABLE[int(k)][4]+"    扫描登机牌"
func travel_guide():
 if on_sky(local()):return ["天际走廊    Sky Bridge","前往卫星客运廊  13 – 21" if local().z<336. else "返回 24 号口",Vector2(sky_x(local().z)-local().x,347.-local().z if local().z<336. else 55.-local().z)]
 if ticket<0 or below():return []
 var a=local()
 var here=Vector2(a.x,a.z-MID)
 var r=TIMETABLE[ticket]
 var stage="登机口  "+r[4] if screened else "离港检查"
 var target=spot[ticket] if screened else Vector2(113.,.0)
 if passed:stage="已验票   /   "+r[6]
 return [r[1]+"    "+r[2]+"    "+r[0],stage,target-here]

func hints()->String:
 var k=terminal_zone()
 if k=="station":
  if local().z>31. and local().z<42.:return "大堂东侧通道 → 一号客运大楼    ·    M  线路"
  return super.hints()
 if k in ["sky","sky_entry"]:return "沿楼梯往上到 L9 观景走廊    ·    原路返回 24 号口" if local().z<98. else "L9 天际走廊    ·    13 – 21 卫星客运廊    /    24 一号客运大楼"
 if below():return "L5    入境检查  →  行李认领  →  海关  →  接机大厅 A    ·    Q  回街上"
 if k=="check":return ("前往离港检查    ·    F  切换航班" if ticket>=0 else "F  切换航班    ·    E  值机    ·    Q  回街上")
 if ticket>=0:return "地面体验完成    ·    Q  离开" if passed else "前往登机口    ·    Q  离开" if screened else "前往离港检查    ·    Q  离开"
 return "未值机    前往 A–F 岛    ·    Q  回街上"
func interact():
 var k=terminal_zone()
 if k=="station":
  super.interact()
  return
 match k:
  "immigration":g.notice("抵港    通过入境大堂后前往 5–8 号行李带")
  "claim":
   claimed=true
   g.sound.cue("ticket")
   g.notice("已领取行李    前方为海关红绿通道")
  "customs":
   customs="红" if local().z-MID>21.6 else "绿"
   g.notice("已选择"+customs+"通道    前往接机大堂 A")
  "welcome":g.notice("欢迎来到香港    接机区北侧楼梯返回离港层及机场快线")
  "sky","sky_entry":g.notice("24 号口旁上楼    ·    沿天际走廊到另一端下楼，前往卫星客运廊")
  "bridge":g.notice("直行办理登机    ·    穿过离港检查后前往登机口")
  "check":
   ticket=flight_pick
   screened=false
   passed=false
   g.sound.cue("ticket")
   var r=TIMETABLE[ticket]
   g.notice("已值机    "+r[1]+"   "+r[3]+"    "+r[0]+"    "+r[4]+" 号登机口",4.)
  "control":
   if ticket>=0:
    screened=true
    g.sound.cue("ticket")
    g.notice("核验通过    前往 "+TIMETABLE[ticket][4]+" 号登机口")
   else:g.notice("请先在值机大厅办理登机")
  "store","coffee":
   souvenirs|=1 if k=="store" else 2
   g.sound.cue("ticket")
   g.notice("已取货    旅行礼盒" if k=="store" else "已取餐    热拿铁")
  "wc":g.notice("已洗手")
  "retail","gate":
   if ticket<0:g.notice("办理登机请前往值机大厅 A–F 岛")
   else:
    var r=TIMETABLE[ticket]
    g.notice(r[1]+"   "+r[3]+"   "+r[0]+"   "+r[4]+" 号口   "+r[6])
  _:
   if ticket<0:g.notice("请先办理登机")
   elif not screened:g.notice("先前往离港检查通道")
   elif ticket!=int(k):g.notice("请前往 "+TIMETABLE[ticket][4]+" 号口")
   else:
    passed=true
    g.sound.cue("ticket")
    g.notice("验票完成    "+TIMETABLE[ticket][5]+"    "+TIMETABLE[ticket][6]+"    地面体验已完成",4.)
func action():
 if landside>=0 and terminal_zone()!="station" and not net.waiting:
  net.clear_path()
  e.leave()
  g.city.update_area(g.player.position,true)
  g.scenery.spread(g.player.position,true)
  g.atlas.set_point(Vector2(g.player.position.x,g.player.position.z),g.point_way,true)
  g.notice("一号客运大楼  ·  "+"ABC"[landside]+" 门  /  机场快线")
 else:super.action()
func use():
 if terminal_zone()=="station":
  super.use()
  return
 if terminal_zone()=="check":
  flight_pick=(flight_pick+1)%TIMETABLE.size()
  var r=TIMETABLE[flight_pick]
  g.notice(r[1]+"    "+r[3]+"    "+r[5]+"    E  办理登机")
 else:interact()
func tick(dt:float):
 var k=terminal_zone()
 if k=="station":
  super.tick(dt)
  if e.current!=7:return
  if local().x>=14.6 and local().z>33.5:detail="一号客运大楼   →   Departures"
 else:
  total+=dt
  belt(dt)
  traffic(dt)
  var x=local().x
  detail="一号客运大楼    /    "+("离港大堂" if x<96. else "离港检查" if x<121. else "购物及餐饮" if x<155. else "登机口   25 – 34" if x<590. else "西大堂    41  /  60")
  if below():
   detail="一号客运大楼    /    L5    "+("入境大堂" if x>142. else "行李认领" if x>112. else "海关" if x>102. else "接机大堂 A")
  if k=="sky":detail="天际走廊   /   "+("L9    Sky Bridge" if local().z>=98. else "24     ↑    L9")
  if k=="sky" and local().z>294.:detail="L5    卫星客运廊    /    13 – 21" if local().z>335. else "↓    卫星客运廊    /    Satellite Concourse"
  if k=="control" and x>=112.2 and x<116.49 and ticket>=0 and not screened:
   screened=true
   g.sound.cue("ticket")
   g.notice("核验通过    前往 "+TIMETABLE[ticket][4]+" 号登机口")
  if zone_name!=k:
   if k=="check":e.last_visited[str(772085062)]=true
   if k=="claim":g.notice("行李带 5–8    E  领取行李")
   if k=="welcome":g.notice("欢迎来到香港    走上楼梯返回离港层")
   if k=="check":g.notice("离港大堂    F  切换航班    E  办理登机")
   if k=="control" and ticket<0:g.notice("未值机，可自由参观。领取登机牌请返回值机区")
 var flip_page=int(g.time/5.)%2
 if display_page!=flip_page:
  display_page=flip_page
  if flight_screen:flight_screen.set_shader_parameter("lang",float(display_page))
 zone_name=k
 if reclaim:reclaim.tick(dt,local())
 apron_view()

func coffee_shop(s:float):
 var at=p(148.21,0.,16.55)
 block(at+Vector3.UP*2.33,Vector3(9.31,4.682,3.663),"59392c",WOOD)
 panel(at+Vector3(0,3.891,-1.967),9.269,"咖啡   &   烘焙","PACIFIC COFFEE",PI,GOLD,1.12,"432e29")
 for i in 3:
  var pos=at+Vector3((i-1)*2.976,2.48,-1.941)
  box(pos,Vector3(2.81,1.639,.113),BLACK,PANEL)
  text3(["ESPRESSO    38","LATTE    42","TEA    32"][i],pos+Vector3(0,0,-.071),.226,PAPER,PI,2.715)
  strip(pos+Vector3(.0,.742,-.083),Vector3(2.622,.06,.06),"ffda85",2.34)
  lamp(pos+Vector3(0,.6,-1.53),"ffdfac",1.6,4.71)
 block(at+Vector3(.0,.588,-4.411),Vector3(8.21,1.176,1.14),"78482f",WOOD)
 box(at+Vector3(.0,1.214,-4.411),Vector3(8.309,.066,1.232),IVORY,MARBLE)
 for i in 7:post(at+Vector3(-3.146+i*.183,1.372,-4.464),.068,.247,WHITE)
 person("wan",at+Vector3(0.,.0,-2.747),PI)

func baggage_cart(at:Vector3,yaw:float):
 var t=Basis(Vector3.UP,yaw)
 for sign0 in [-1.,1.]:
  var pos=at+t*Vector3(sign0*.246,.0,.0)
  rod(pos+t*Vector3(.0,.178,-.237),pos+t*Vector3(.0,1.003,-.463),.024,SILVER)
  rod(pos+t*Vector3(.0,.168,-.394),pos+t*Vector3(.0,.168,.511),.028,SILVER)
  for d in [-.35,.412]:
   var foot=pos+t*Vector3(.0,.079,d)
   rod(foot-.026*t.x,foot+.026*t.x,.075,"272c31",BASIC)
   rod(foot-.032*t.x,foot+.032*t.x,.036,SILVER)
  box(pos+t*Vector3(.0,.758,-.195),Vector3(.037,.267,.417),"6e8496",METAL,yaw)
 for j in range(-3,4):
  box(at+t*Vector3(.066*j,.198,.006),Vector3(.034,.026,1.044),SILVER,METAL,yaw)
 var tray=at+t*Vector3(.0,.635,-.208)
 box(tray,Vector3(.515,.048,.419),SILVER,METAL,yaw)
 box(tray+t*Vector3(.0,.115,.212),Vector3(.537,.247,.024),"172e5d",PANEL,yaw)
 for j in range(8):
  box(tray+t*Vector3(.0,.029*j,-.209),Vector3(.506,.009,.014),SILVER,METAL,yaw)
 rod(at+t*Vector3(-.317,1.012,-.471),at+t*Vector3(.317,1.012,-.471),.036,"283642")
func finish_arrivals():
 for z in [1.51,41.984]:
  for x in [111.,139.]:
   for k in range(5):baggage_cart(arr(x+.649*k,.0,z),.0 if z<2. else PI)
   lamp(arr(x+1.34,3.93,z),"ffddbe",2.144,6.441)
 for i in 4:
  var z=[5.93,14.193,29.31,37.66][i]
  for side in [-1.,1.]:
   var x=125.+side*6.9
   strip(arr(x,5.197,z),Vector3(4.351,.082,.267),"fff4df",3.772)
   lamp(arr(x,4.478,z),"fff2d7",2.133,6.41,false,.181)
   var pz=z+side*2.714
   if i!=1 and pz<40.:
    person(["lei","lin","chi","wan"][i],arr(x,.0,pz),PI if side>0 else .0)
    baggage_cart(arr(x+.914,.0,pz),-side*.343)
 for z in [7.,13.,30.,36.]:
  for x in [100.4,147.2]:
   strip(arr(x,4.904,z),Vector3(.213,.143,5.975),"ffd5a4",2.716)
   plant(arr(x,.0,z),1.331)
func terminal_dressing():
 for s in [-1.,1.]:
  for k in [0,1,2,3,4]:
   baggage_cart(p(35.+.473*k,.0,s*18.5),-PI*.5)
  for z in [7.97,24.,40.]:
   var v=z*s
   plant(p(48.14,.0,v+3.337*s),1.431)
   for j in range(3):
    baggage_cart(p(94.65+.751*j,.0,v-s*1.822),-.571*s)
   lamp(p(49.,6.5,v),"ffead1",2.484,9.992,false,.223)
  for x in [200.39,215.63]:
   for j in range(16):
    box(p(x,2.118,(11.773+j*.263)*s),Vector3(.112,4.013,.171),"7e5c43",WOOD)
   strip(p(x,3.98,s*13.79),Vector3(.161,.077,4.441),"ffe1b7",2.543)
  # Back of each service core carries an illuminated wayfinding strip.
  for j in range(56):
   box(p(200.875+j*.257,2.102,16.54*s),Vector3(.093,4.084,.108),"927558",WOOD)
  strip(p(208.,3.955,16.604*s),Vector3(14.72,.052,.092),"ffd39f",2.54)
  for x in [192.,227.4,278.8,296.,315.]:
   if s<.0 and x==192.:continue
   if s>.0 and x==315.:continue
   for c in [-1.,1.]:
    var p0=p(x+c*.81,.0,18.37*s)
    post(p0+Vector3.UP*.503,.082,.997,"394146")
    post(p0+Vector3.UP*.05,.373,.099,SILVER)
    post(p0+Vector3.UP*1.022,.621,.102,"927456",WOOD)
    post(p0+Vector3.UP*1.084,.612,.037,"ccae79",WOOD)
    for sign0 in [-1.,1.]:
     var stool=p0+Vector3(.573*sign0,.0,-s*.579)
     post(stool+Vector3.UP*.354,.044,.707,SILVER)
     post(stool+Vector3.UP*.039,.226,.073,BLACK)
     post(stool+Vector3.UP*.711,.223,.121,"364a52",FABRIC)
    if c<.0:
     post(p0+Vector3.UP*1.196,.053,.189,"dbc7ab",PANEL)
     post(p0+Vector3.UP*1.294,.061,.021,WHITE)
   hull(p(x,.516,18.07*s),Vector3(3.,1.014,1.674))
  for j in range(5):
   var x=185.+j*35.453
   if j==2 or j==4:continue
   var c=1. if j%2==0 else -1.
   var pos=p(x,.0,19.368*s)
   person(["lei","lin","chi","wan"][j],pos,-s*.364 if s>0. else PI-.173,false,"chat" if j%2 else "")
   case_at(pos+Vector3(.48*c,.0,.0),j)
 for x in [173.,230.,267.,310.,352.]:
  for s in [-1.,1.]:
   if s<0. and x==173.:continue
   lamp(p(x,5.341,4.361*s),"ffdfba",2.425,9.373,false,.147)
# The north satellite bridge shares the apron model's survey axis. Elevations
# are room-local, aligned to the exterior model's 28 m gallery deck.
const SKY_LEVEL=13.738
func on_sky(q:Vector3)->bool:
 return q.z>=57.14 and q.z<=378.5 and absf(q.x-sky_x(q.z))<(22. if q.z>336. else 10.38) and q.y>h-1.2
func sky_x(z:float)->float:
 return 137.+clampf(z-98.,.0,196.)*.00674
func sky_y(z:float)->float:
 return lerpf(h,SKY_LEVEL,clampf(minf((z-59.)/39.,(336.-z)/42.),0.,1.))
func sky_gallery():
 # Gate 24 and twin flights. A straight line from the retail spine
 # stays clear of counters, seats, signs and the stair partitions.
 var q=p(137.,0.,20.67)
 box(q+Vector3.UP*4.991,Vector3(10.3,1.434,.587),NAVY,PANEL)
 text3("天際走廊   ↑    Sky Bridge",q+Vector3(0,5.245,-.311),.446,GOLD,PI,8.472)
 text3("L9     觀景廊     Observation Deck",q+Vector3(0,4.75,-.311),.286,PAPER,PI,7.637)
 for i in [-1.,1.]:
  var at=q+Vector3(4.952*i,2.263,.0)
  block(at,Vector3(.574,4.61,.772),SILVER,METAL)
  strip(at+Vector3(0,.0,-.419),Vector3(.089,4.424,.044),"ffdfb8",2.719)
  var center=137.+i*2.299
  stairs(center,59.,98.,h,SKY_LEVEL,4.579,true,"707578")
  for dx in [-1.,1.]:
   var x0=center+dx*2.126
   beam(Vector3(x0,h+.097,59.),Vector3(x0,SKY_LEVEL+.097,98.),.044,.029,"efc35e",METAL)
  beam(Vector3(center,h-.381,59.),Vector3(center,SKY_LEVEL-.381,98.),4.684,.537,STEELBLUE,METAL)
  var xwall=137.+5.013*i
  for k in 12:
   var z0=57.15+k*3.418
   var z1=z0+3.418
   var a=Vector3(xwall,sky_y(z0),z0)
   var b0=Vector3(xwall,sky_y(z1),z1)
   var dy=b0.y-a.y
   var mid=(a+b0)*.5
   hull(mid+Vector3.UP*2.448,Vector3(.322,6.429+dy,3.437))
   box(a+Vector3.UP*2.51,Vector3(.255,5.749,.155),SILVER,METAL)
   part(0,mid+Vector3.UP*2.511,Vector3(.119,5.263+dy,3.424),Basis.IDENTITY,"93bac6",GLASS,.0)
   beam(a+Vector3.UP*1.25,b0+Vector3.UP*1.25,.149,.117,STEELBLUE,METAL)
   beam(a+Vector3.UP*5.28,b0+Vector3.UP*5.28,.586,.394,IVORY,PANEL)
   if i<0:
    beam(a+Vector3(5.013,5.516,0),b0+Vector3(5.013,5.516,0),10.725,.274,IVORY,PANEL)
    box(a+Vector3(5.013,5.188,.0),Vector3(10.27,.265,.181),STEELBLUE,METAL)
    strip(a+Vector3(5.013,5.022,.0),Vector3(8.114,.064,.151),"fff0d5",2.61)
    if k%3==0:lamp(a+Vector3(5.013,4.718,0.),"fff0da",2.2,9.88)
 floorplate(132.,142.,57.01,59.07,h,"bbc3c5",false)
 panel(p(137.,4.418,5.284),9.52,"24    ↑    天際走廊","Sky Bridge   /   Observation Deck",PI,GOLD,1.552,NAVY)
 for xx in [132.687,141.313]:
  for z in [5.,10.,15.]:strip(p(xx,.019,z),Vector3(.078,.015,4.92),"ffcf74",1.04)
 # Thin raised edge plinths and upholstered window seats leave the exterior
 # glass unobstructed across the suspended span.
 for k in 28:
  var z=98.+7.*k
  var x=sky_x(z+3.5)
  var high=6.49+3.726*exp(-pow((z-177.)/36.31,2.))+.000126*(z-178.)*(z-178.)
  var at=Vector3(x,SKY_LEVEL,z+3.5)
  floorplate(x-10.19,x+10.19,z,z+7.,SKY_LEVEL,"d1d0c9" if k%2==0 else "c5c8c7",false)
  box(at+Vector3.UP*high,Vector3(21.775,.426,7.049),IVORY,PANEL)
  box(at+Vector3(0,high-.422,-3.459),Vector3(21.111,.583,.344),SILVER,METAL)
  for side in [-1.,1.]:
   var edge=at+Vector3(9.922*side,.0,0)
   block(edge+Vector3.UP*.32,Vector3(.544,.641,7.03),"ced3d4",PANEL)
   hull(edge+Vector3.UP*(high*.5),Vector3(.129,high+1.,7.166))
   box(edge+Vector3.UP*(high*.5),Vector3(.052,high,7.),"b9d2e3",GLASS)
   for dx in [-3.448,.0]:
    box(edge+Vector3(0.,high*.5,dx),Vector3(.241,high,.122),STEELBLUE,METAL)
   for ht in [1.115,3.677,5.612]:box(edge+Vector3(0.,ht,0.),Vector3(.179,.098,7.032),SILVER,METAL)
   rod(edge+Vector3(-side*.42,1.18,-3.51),edge+Vector3(-side*.42,1.18,3.51),.057,STEEL)
   if k%2==0:
    beam(edge+Vector3(-side*.188,.44,-3.45),edge+Vector3(-side*.188,high-.312,3.45),.267,.255,IVORY,PANEL)
   strip(at+Vector3(side*4.171,high-.275,.0),Vector3(.114,.058,6.778),"ffe7c0",2.37)
   box(at+Vector3(side*3.345,.014,0.),Vector3(.122,.014,6.993),STEELBLUE,METAL)
   if k%4==2 or k>24:
    var bench=at+Vector3(5.69*side,.0,.0)
    seats(bench,6,-PI*.5*side,"465761")
    hull(bench+Vector3.UP*.471,Vector3(.908,.94,3.778))
    plant(bench+Vector3(0.,0.,2.614),1.24)
   if k%4==1:
    lamp(at+Vector3(side*5.837,high-1.27,.0),"f8eacf",2.777,12.8)
  if k in [0,6,13,20,25]:
   var mark=at+Vector3.UP*4.323
   for dx in [-2.62,2.62]:rod(mark+Vector3(dx,.0,.0),at+Vector3(dx,high,0),.041,SILVER)
   panel(mark,6.61,"觀景廊   ↑","Observation Deck",PI,GOLD,1.157,NAVY)
   panel(mark+Vector3(.0,.0,.247),6.61,"↑   24    一號客運大樓","Terminal 1   /   Gates 25 – 34",.0,GOLD,1.157,NAVY)
 for s in [-1.,1.]:
  block(Vector3(137.+s*7.51,SKY_LEVEL+3.15,98.091),Vector3(5.,7.36,.283),IVORY,PANEL)
 satellite()

 for sign0 in [-1.,1.]:
  plant(Vector3(137.+6.61*sign0,SKY_LEVEL,100.394),1.369)

func satellite():
 var x=sky_x(294.)
 for side in [-1.,1.]:
  block(Vector3(x+7.53*side,SKY_LEVEL+3.67,294.),Vector3(5.47,8.29,.34),IVORY,PANEL)
  var cx=x+side*2.3
  stairs(cx,294.,336.,SKY_LEVEL,h,4.595,true,"747b7d")
  beam(Vector3(cx,SKY_LEVEL-.39,294.),Vector3(cx,h-.39,336.),4.73,.626,STEELBLUE)
  for k in 12:
   var z=294.+k*3.5
   var a=Vector3(x+side*4.96,sky_y(z),z)
   var end=Vector3(a.x,sky_y(z+3.5),z+3.5)
   beam(a+Vector3.UP*2.65,end+Vector3.UP*2.65,.071,5.68,"b7d8e3",GLASS)
   beam(a+Vector3.UP*.22,end+Vector3.UP*.22,.51,.68,IVORY)
   box(a+Vector3.UP*2.66,Vector3(.27,6.19,.18),STEELBLUE,METAL)
   if side<0.:
    beam(a+Vector3(4.96,5.46,0),end+Vector3(4.96,5.46,0),10.57,.33,IVORY,PANEL)
    strip(a+Vector3(4.96,4.996,0),Vector3(7.48,.056,.197),WARM,2.41)
   hull((a+end)*.5+Vector3.UP*1.98,Vector3(.25,7.8,3.539))
   if k%3==1:lamp(a+Vector3(-side*2.56,3.,0.),"f5eddb",1.63,8.)
 box(Vector3(x,SKY_LEVEL+6.69,294.),Vector3(10.1,2.976,.341),IVORY,PANEL)
 panel(Vector3(x,SKY_LEVEL+3.68,293.74),8.921,"↓   13 – 21    一號客運大樓衛星客運廊","T1 Satellite Concourse   /   L5",PI,GOLD,1.196,NAVY)
 floorplate(x-22.,x+22.,336.,378.,h,"b9bab7")
 box(Vector3(x,h+6.73,357.),Vector3(45.2,.37,43.2),IVORY,PANEL)
 for i in 12:
  var z=336.+i*3.5
  box(Vector3(x,h+6.41,z),Vector3(44.,.321,.242),SILVER,METAL)
  strip(Vector3(x,h+6.24,z),Vector3(43.77,.044,.14),WARM,2.4)
  for side in [-1.,1.]:
   var edge=Vector3(x+22.*side,h,z)
   box(edge+Vector3(0,3.28,1.75),Vector3(.061,6.561,3.52),"aed2da",GLASS)
   box(edge+Vector3.UP*3.28,Vector3(.194,6.6,.139),STEELBLUE,METAL)
   if i%3==1:
    lamp(edge+Vector3(-side*13.,4.66,0),"ffe6c2",3.38,14.65)
    post(edge+Vector3(-side*4.68,3.29,0),.37,6.58,IVORY)
    seats(edge+Vector3(-side*9.4,0.,-.56),8,PI,"33546f")
    seats(edge+Vector3(-side*9.4,0.,.56),8,.0,"33546f")
    plant(edge+Vector3(-side*5.31,.0,1.53),1.427)
 for side in [-1.,1.]:
  block(Vector3(x+21.9*side,h+.334,357.),Vector3(.436,.664,42.119),IVORY,PANEL)
  hull(Vector3(x+22.*side,h+3.,357.),Vector3(.282,6.4,42.))
  block(Vector3(x+13.455*side,h+3.38,336.),Vector3(17.16,6.83,.38),IVORY,PANEL)
  panel(Vector3(x+side*8.8,h+3.27,341.),6.22,"13 – 16   ←" if side>0. else "→   17 – 21","登機閘口    Gates",PI,GOLD,1.14,NAVY)
 panel(Vector3(x,h+3.56,337.1),8.861,"↑    天際走廊   /   24 – 80","Sky Bridge    •    Terminal 1",0.,GOLD,1.253,NAVY)
 block(Vector3(x,h+.389,378.),Vector3(44.,.781,.492),IVORY,PANEL)
 hull(Vector3(x,h+3.,378.),Vector3(44.,6.,.26))
 for j in 12:
  var at=Vector3(x-22.+j*44./12.,h+3.29,378.)
  box(at,Vector3(.167,6.59,.198),STEELBLUE,METAL)
  box(at+Vector3.RIGHT*1.833,Vector3(3.67,6.58,.051),"afd5de",GLASS)
  if j%3==1:plant(at+Vector3(0.,-3.28,-1.28),1.394)

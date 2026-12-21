extends "res://scripts/island.gd"
# Station volumes share train door spacing with the simulated platform.
# Doors at the surface, concourse and rail are traversed in real metres.
const PLATFORM=6.528
const A=8.291
const B=19.733
const T=30.151
const C=42.287
const D=53.19
const END=60.561
const PATH_HALF=2.237
const PUBLIC="03233b"
const FARE="698994"
const CREAM="ddded4"
const WOOL="373d47"
const RIVER="48858f"
const SAFETY="ebbf3e"
const BOARD="183655"
var plan
var route
var net
var style
var stop
var members
var enclosed=true
var elevated=false
var half=11.94
var h=5.688
var top=10.785
var deck_ht=4.462
var street_ht=3.732
var terminal_light="e4f1ff"
var tiles
var highlight
var accent
var central=false
var model=0
var passage=-1
var connected=false
var gate_count=7

var guide
var running_signs=[]
var platform_text=[]
var model_cab
var route_arrow
var gate_state=-1
var tick_ready=.0
var ready_exit=false
var ambience=[]
var view_maps=[]
var exit_signs=[]
var exit_badges=[]
const EXIT_SCALE=1.823
var fixed_hall=false
var transfer_dim=28.52
var rich_window=false
var west=false
var forecast=[]
var check_east=false
var station_art

# setup() verifies and loads the original HGI2 charts before bake(). Keep
# architectural trim in the same batches but out of the static light atlas.
func bake():
 if station_art and not publish_surfaces:station_art.install(self)
 super.bake()

func build():
 rail_lettering=true
 net=e.metro
 stop=e.stop
 plan=net.stops[stop]
 members=plan.lines
 style=plan.type
 elevated=style in ["elevated","airport"]
 enclosed=style not in ["open","elevated","resort","airport"]
 central=style in ["atrium","express","airport"]
 h=-5.682 if elevated else 5.688
 if style in ["open","resort"]:h=5.221
 top=h+(5.638 if enclosed else 1.498 if elevated else -4.995)
 if plan.code=="KWT":top=h
 half=15.884 if central else 13.431 if style=="hub" else 10.841
 if style=="airport":half=20.47
 deck_ht=8.419 if central else 5.838 if style=="hub" else 4.497
 # The lowest face of the elevated track bed sits at -1.6245 m.
 if elevated:deck_ht=3.975
 model=int(plan.id)%5
 tiles=PIER.get(plan.code,plan.tile)
 accent=plan.stripe
 theme=accent
 if style!="airport" and plan.code!="AIR":
  station_art=preload("res://scripts/station_interiors.gd").new()
  station_art.select_scheme(self)
 highlight="192c3d" if Color(tiles).get_luminance()>.627 else "f6f4ec"
 passage=net.walks.get(stop,-1)
 west=plan.code in ["AUS","KOW"]
 gate_count=13 if central else 9 if style=="hub" else 7
 radius=141. if enclosed or style=="airport" else 2830.
 polished_storeys=[h,top,.0]
 trace_layout="metro_"+plan.code.to_lower()
 deck(h,Vector4(5.21,3.17,deck_ht,.784),"dce9f1")
 polish(h,.183 if enclosed else .217)
 floorplate(-half,half,B,C,h,"929790" if not central else "959899")
 floorplate(-3.767,3.767,D,END,top,"909189")
 if is_equal_approx(h,top):floorplate(-3.767,3.767,C,D,top,"898c8b")
 box(Vector3(.0,3.697,7.419),Vector3(4.519,.367,1.829),"4b5153",PANEL)
 corridor(A,B,.0,h,PATH_HALF,3.342)
 corridor(C,D,h,top,3.767,3.713)
 corridor(D,END,top,top,3.767,3.727)
 flight(.0,B,A,h,.0,4.259,0)
 if not is_equal_approx(h,top):
  flight(.0,D,C,top,h,3.186,0)
  for sign0 in [-1.,1.]:
   flight(sign0*2.641,D,C,top,h,1.964,int(-sign0))
 terminate_street()
 boundary()
 ceiling()
 ticketing()
 guides()
 wayfinding()
 shops()
 people()
 if passage>=0:gallery(1.,false)
 if west:gallery(-1.,true)
 island_core(stop)
 lift_bank()
 if levels_available()>1 and net.arrival and net.arriving_line>=0:
  deck_index=net.deck_at(stop,net.arriving_line,net.arriving_term,true)
  platform_fixed=true
 route_mark()
 adapt()
 start=Vector3(.0,top+.033,END-2.291)
 tilt=-.173 if top>h else .037
 if net.arrival:
  start=Vector3(-2.506,.033,-.326)
  look=PI
  tilt=-.026
 elif net.via_walk:
  start=Vector3(half+transfer_dim-2.97,h+.033,36.15)
  look=PI*.5
  tilt=-.061
 elif net.west_link:
  start=Vector3(-half-transfer_dim+2.97,h+.033,36.15)
  look=-PI*.5
  tilt=-.061
 detail="车站入口    /    "+plan.en
 gate_state=1 if net.arrival else 0
 rail_lettering=false
var platform_sun
func adapt():
 g.cam.far=radius
 if style=="airport":
  mood(1.011,true,.000063)
  return
 var a=g.air
 var clock=a.clock_id
 var above=not enclosed
 var casting=above and g.quality>0
 var light_line=Vector3(.904,.232,-.446).normalized()
 if above and DisplayServer.get_name()!="headless":
  a.vapour.connect_sky(b.mats.platformsky,b,light_line,clock==1)
  b.mats.platformsky.set_shader_parameter("showers",a.showers)
  a.sky_mat.set_shader_parameter("solar",light_line)
  a.env.background_energy_multiplier=.68 if clock==1 else .341
  if observer and observer.environment:observer.environment.background_energy_multiplier=a.env.background_energy_multiplier
 if casting and not platform_sun:
  platform_sun=daylight(true)
  platform_sun.directional_shadow_max_distance=83.
  platform_sun.light_cull_mask=2|16|(1<<18)
  platform_sun.light_volumetric_fog_energy=1.716
 if platform_sun:
  platform_sun.visible=casting and clock!=3
  platform_sun.light_energy=[1.883,2.86,.733,.0][clock]*(1.-.724*a.showers)
  platform_sun.light_color=Color(["fff4de","ffc886","f2c5a2","8798bd"][clock])
  platform_sun.rotation=Basis.looking_at(-light_line,Vector3.UP).get_euler()
 a.env.ambient_light_color=Color("b9d3e9" if above else "c4d5e4")
 a.env.ambient_light_energy=.187 if above else .221 if central else .214
 a.env.adjustment_saturation=.952
 a.env.adjustment_contrast=1.072
 mood(.953 if not central else .89,central,.00156 if casting else .00031 if central else .0)
 a.env.glow_hdr_threshold=1.235
 a.env.glow_intensity=.256
 for mat in [surface,reflected]:
  if mat:mat.set_shader_parameter("station_side",Vector4(half,e.ORIGIN.y+h,B,C) if above else Vector4.ZERO)
 for pane in view_maps+luminous:
  pane.set_shader_parameter("evening",g.air.night)
  if DisplayServer.get_name()!="headless":a.vapour.connect_sky(pane,b,light_line,clock==1)

func height_at(q:Vector3)->float:
 var z=q.z
 if absf(q.x)>PATH_HALF and z<26.744 and (z<B or absf(q.y)<absf(q.y-h)):return .0
 if z<A:return .0
 if z<B:return h*clampf((z-A)/(B-A),.0,1.)
 if z<C:return h
 if z<D:return lerpf(h,top,(z-C)/(D-C))
 return top
func fit(q:Vector3):
 var x=EDGE-.19
 var floor_y=height_at(q)
 var cap=3.302
 if q.z>A-.092 and (absf(q.x)<PATH_HALF or q.z>=B-.09 and absf(q.y-h)<=absf(q.y)):
  x=PATH_HALF-.217
  if q.z>B+.094 and q.z<C-.091:
   x=half-.159
   cap=deck_ht
   if absf(q.z-36.15)<2.337:
    if q.x>.0 and passage>=0 or q.x<.0 and west:
     x+=transfer_dim
     if absf(q.x)>half:cap=4.146
  elif q.z>C-.091:
   x=3.522
   cap=3.666
 return Vector3(clampf(q.x,-x,x),clampf(q.y,floor_y+.146,floor_y+cap-.194),clampf(q.z,-26.128,26.279 if is_zero_approx(floor_y) else END-.235))
func local_at(x:float,y:float,z:float):
 return Vector3(x,height_at(Vector3(x,.0,z))+y,z)
func corridor(a:float,c:float,low:float,high:float,width:float,ce:float):
 var p=Vector3(.0,low,a)
 var q=Vector3(.0,high,c)
 var slope=absf(high-low)>.46
 var horizontal=width<2.5
 var use_tiles=style in ["hub","mosaic","open"]
 var panel_code=tiles if use_tiles else "c3c9c4"
 var head=Vector3.UP*(ce+.107)
 var depth=ce+.368
 beam(p+head,q+head,width*2.+.138,.22,"55595c",METAL)
 var count=ceili((c-a)/.426)
 for k in count:
  var at=p.lerp(q,(k+.5)/count)
  box(at+Vector3.UP*(ce-.031),Vector3(width*2.-.12,.109,(c-a)/count-.027),"dadbd6" if central else "aab0af",PANEL)
 for s in [-1.,1.]:
  var y=ce*.5
  var off=Vector3(s*(width+.081),y,.0)
  beam(p+off,q+off,.183 if horizontal else .247,depth+.426,panel_code,TILE if use_tiles else PANEL)
  var avg=(p+q)*.5
  hull(avg+off,Vector3(.188,depth+absf(high-low)+.37,c-a+.082))
  for j in [0,1,2,3]:
   var trim=Vector3(s*(width-.07),[.211,1.164,2.223,ce-.187][j],.0)
   beam(p+trim,q+trim,.117,[.448,.087,.234,.288][j],["5c6261",SILVER,accent,SILVER][j],METAL if j!=2 else PANEL)
  if slope:
   var pt=Vector3(s*(width-.243),.986,.0)
   rod(p+pt,q+pt,.043,SILVER)
  var shift=Vector3(s*(width*.64),ce-.107,.0)
  for k in maxi(1,floori((c-a)/1.662)):
   var m=maxi(1,floori((c-a)/1.662))
   var u=p.lerp(q,(k+.045)/m)+shift
   var v=p.lerp(q,(k+.955)/m)+shift
   beam(u,v,.256,.06,"58646c",METAL)
   beam(u-Vector3.UP*.041,v-Vector3.UP*.041,.173,.033,WHITE,BASIC,2.669)
  for i in ceili((c-a)/2.379):
   var mark=p.lerp(q,(i+.5)/ceili((c-a)/2.379))
   if not use_tiles:
    box(mark+Vector3(s*(width-.056),1.635,.0),Vector3(.057,2.883,.048),STEEL,METAL)
 if slope and c-a>6.:
  for i in 3:
   var at=p.lerp(q,(i+.5)/3.)+Vector3.UP*(ce-.398)
   var l=lamp(at,"f0f6ff",2.306,7.246,i==1,.053)
   l.omni_attenuation=.912
 elif c-a>4.:lamp((p+q)*.5+Vector3.UP*2.917,"e1eaff",2.346,7.87)
func terminate_street():
 var p=Vector3(.0,top,END)
 hull(p+Vector3.UP*1.583,Vector3(7.823,3.917,.126))
 box(p+Vector3.UP*1.533,Vector3(7.551,3.671,.218),tiles,TILE)
 for j in [-1,0,1]:
  var pt=p+Vector3(j*2.334,1.379,-.142)
  box(pt,Vector3(2.327,2.739,.114),SILVER,METAL)
  strip(pt-Vector3.BACK*.086,Vector3(2.221,2.576,.031),"cbd9dc" if j else "a9cbdc",1.377)
  box(pt-Vector3.BACK*.131,Vector3(2.232,2.559,.036),"84a5b6",GLASS)
  box(pt-Vector3.BACK*.183,Vector3(2.252,.096,.077),SILVER,METAL)
  box(pt+Vector3(.0,-1.212,-.145),Vector3(2.251,.31,.106),STEEL,METAL)
 var sign0=panel_text(Vector3(.0,top+2.991,END-.334),6.852,"出口　 ↑    Way out",PI,"eecc7c")
 exit_signs.append(sign0)
 lamp(p+Vector3(.0,2.841,-.591),"dce7fa",1.856,6.188,false)
 inlay(.0,top,D+.483,6.473,.428,SAFETY)
 inlay(.0,top,END-2.93,.313,4.85,SAFETY)

func panel_text(p:Vector3,width:float,label0:String,face=.0,code=PAPER):
 box(p,Vector3(width,.656,.132),PUBLIC,BASIC,face,.657)
 return text3(label0,p+Basis(Vector3.UP,face).z*.079,.265,code,face,width-.206)
func wall_on_side(s:float,z0:float,z1:float):
 var z=(z0+z1)*.5
 var r=z1-z0
 var pos=Vector3(s*(half+.083),h,z)
 var face=-s*PI*.5
 block(pos+Vector3.UP*(deck_ht*.5),Vector3(.22,deck_ht+.34,r),tiles,TILE)
 box(pos+Vector3(-s*.135,.147,.0),Vector3(.134,.32,r),STEEL,METAL)
 box(pos+Vector3(-s*.181,2.271,.0),Vector3(.152,.093,r),SILVER,METAL)
 if central:
  box(pos+Vector3(-s*.165,5.786,.0),Vector3(.212,4.343,r),SHELL,MARBLE)
  strip(pos+Vector3(-s*.269,3.616,.0),Vector3(.071,.119,r),WARM,1.626)
  var n=maxi(1,roundi(r/1.832))
  for j in n:
   var p=pos+Vector3(-s*.313,5.89,r*((j+.5)/n-.5))
   box(p,Vector3(.172,4.669,.051),BLADE,METAL)
   if j%3==1:
    var offset=Vector3(-s*.141,.0,.0)
    beam(p+offset+Vector3(.0,-1.757,-1.003),p+offset+Vector3(.0,1.832,1.187),.162,.182,SILVER)
 elif not enclosed:
  high_window(Vector3(half*s,h+2.908,z),face,r-.391,2.087)
 else:
  var p=Vector3(s*(half-.112),h+3.321,z)
  var heading=text3("  ".join(plan.zh.split("")),p,.874,highlight,face,r-.433,false)
  text3(plan.en.to_upper(),p-Vector3.UP*.688,.253,highlight,face,r-.451)
func high_window(at:Vector3,yaw:float,width:float,depth:float):
 var v=Basis(Vector3.UP,yaw)
 var node=MeshInstance3D.new()
 var mesh=QuadMesh.new()
 mesh.size=Vector2(width,depth)
 node.mesh=mesh
 node.visible=enclosed or style=="airport"
 var mat=ShaderMaterial.new()
 mat.shader=preload("res://shaders/clerestory.gdshader")
 mat.set_shader_parameter("width",width)
 mat.set_shader_parameter("seed0",float(stop))
 mat.set_shader_parameter("height0",depth)
 mat.set_shader_parameter("sunset",b.tex("evening.jpg"))
 view_maps.append(mat)
 node.material_override=mat
 node.position=at+v.z*.21
 node.rotation.y=yaw
 node.cast_shadow=0
 add_child(node)
 var n=maxi(2,roundi(width/1.271))
 for j in n+1:
  var p=at+v*Vector3((float(j)/n-.5)*width,.0,.327)
  box(p,Vector3(.083,depth,.204),SILVER,METAL,yaw)
 for d in [-1.,1.]:
  box(at+v*Vector3(.0,d*depth*.5,.312),Vector3(width,.223,.27),BLADE,METAL,yaw)
func boundary():
 for s in [-1.,1.]:
  if (s>0 and (passage>=0 or plan.code=="AIR")) or (s<0 and west):
   wall_on_side(s,B,33.561)
   wall_on_side(s,38.739,C)
   box(Vector3(half*s,h+(deck_ht+3.716)*.5,36.15),Vector3(.282,deck_ht-3.681,5.189),SILVER,METAL)
  else:wall_on_side(s,B,C)
  for end in [0,1]:
   var z=B if end==0 else C
   var v=1. if end==0 else -1.
   var w=PATH_HALF if end==0 else 3.767
   var p=Vector3(.5*(half+w)*s,h,z-v*.057)
   var face=.0 if end==0 else PI
   var length=half-w
   block(p+Vector3.UP*deck_ht*.5,Vector3(length+.056,deck_ht+.135,.243),SHELL if central else tiles,PANEL if central else TILE)
   box(p+Vector3(.0,.146,v*.138),Vector3(length,.321,.174),STEEL,METAL)
   for j in range(1,ceili(length/2.116)):
    box(Vector3((w+j*2.116)*s,h+deck_ht*.5,z+v*.128),Vector3(.042,deck_ht,.096),BLADE,METAL)
   strip(p+Vector3(.0,2.449,v*.166),Vector3(length,.09,.057),accent,.992)
   if end==0:
    strip(p+Vector3(.0,1.471,.193),Vector3(5.381,1.523,.091),PUBLIC,.61,face)
    roundel(p+Vector3(-1.791,1.468,.317),.874)
    text3(plan.zh+"站",p+Vector3(.451,1.688,.254),.526,WHITE,.0,3.414)
    text3(plan.en+" Station",p+Vector3(.451,1.153,.261),.218,"c9dee8",.0,3.447)
   elif station_art:
    var plaque=p+Vector3(-s*length*.286,.0,-.307)
    text3(plan.zh+"站",plaque+Vector3.UP*1.66,.526,WHITE,face,length*.315,false)
    text3(plan.en,plaque+Vector3.UP*1.123,.226,station_art.paper,face,length*.315)
   else:
    text3(plan.zh+"站",p+Vector3(.0,1.54,-.184),.568,highlight if not central else ENAMEL,face,length-1.,false)
    text3(plan.en,p+Vector3(.0,1.014,-.197),.221,highlight if not central else ENAMEL,face,length-1.,false)
   if deck_ht>6.:high_window(p+Vector3(.0,5.67,v*.034),face,length-.329,3.874)
 for j in [0,1]:
  var threshold=B if j==0 else C
  var size=3.243 if j==0 else 3.602
  var dif=deck_ht-size
  var width=2.311 if j==0 else 3.878
  box(Vector3(.0,h+size+dif*.5,threshold),Vector3(width*2.,dif+.084,.339),SHELL if central else tiles,PANEL if central else TILE)
  for s in [-1.,1.]:
   box(Vector3(width*s,h+1.672,threshold),Vector3(.21,3.441,.651),SILVER,METAL)

func ceiling():
 var surface_y=h+deck_ht
 var center=(C+B)*.5
 var length=C-B
 var open=style=="atrium" or style=="express" or not enclosed
 var plane=Vector3(0.,surface_y,center)
 box(plane+Vector3.UP*.092,Vector3(half*2.+.236,.126,length+.621),"39424d",PANEL)
 var step=.631 if central else .391
 var bars=ceili(length/step)
 for j in bars:
  var p=Vector3(.0,surface_y,B+(j+.5)*length/bars)
  if central:
   for s in [-1.,1.]:
    var a=p+Vector3(0.,-.08,.0)
    var c=p+Vector3(half*.617*s,-.141 if elevated else -.619,.0)
    var v=p+Vector3(half*s,-.232 if elevated else -.986,.0)
    var tone=station_art.soffit if station_art else "ae947a" if style=="airport" else "c0c1bd"
    beam(a,c,length/bars-.057,.124,tone,PANEL)
    beam(c,v,length/bars-.057,.124,tone,PANEL)
    if j%6==1:
     beam(c-Vector3.UP*.13,a-Vector3.UP*.13,.241,.129,WHITE,BASIC,2.216)
     beam(v-Vector3.UP*.13,c-Vector3.UP*.13,.241,.129,WHITE,BASIC,2.216)
  else:
   var skin=station_art.soffit if station_art else ["cbcecb","d6d0c6","ced8dc","d4d0c0","a5b7be"][model]
   box(p,Vector3(half*2.,.116,length/bars-.034),skin,PANEL)
 var m=6 if central else 4
 for i in range(-m,m+1):
  var x=half*(i/(m+.41))
  var y=surface_y-.159-(absf(x)/half*(.21 if elevated else 1.056) if central else .0)
  var steel=station_art.frame if station_art else "717f89" if central else "67747d"
  box(Vector3(x,y,center),Vector3(.336,.218,length),steel,METAL)
  for j in 8:
   var at=Vector3(x,y-.131,B+((j+.5)/8.)*length)
   strip(at,Vector3(.179,.066,length/8.-.218),WARM if i%2==0 else WHITE,1.856)
   for s in [-1.,1.]:
    box(at+Vector3(s*.117,.033,.0),Vector3(.026,.114,length/8.-.126),"596165",METAL)
  if i%2==0:
   for j in 3:
    var at=Vector3(x,y-.434,B+length*(j+.5)/3.)
    var fill=lamp(at,"fff7ed" if not central else "f8f5ed",1.565 if elevated else 2.552 if not central else 3.962,9.51 if not central else 14.521,i==0 and j in [0,2],.088)
    fill.omni_attenuation=.971
 for s in [-1.,1.]:
  var x=(half*.611 if central else (half-.981 if style=="resort" else half*.647))*s
  for z in [24.098,37.733]:
   var pl=Vector3(x,h,z)
   if central:
    post(pl+Vector3.UP*2.851,.446,5.701,SILVER,METAL)
    hull(pl+Vector3.UP*2.851,Vector3(.938,5.7,.938))
    post(pl+Vector3.UP*.301,.484,.596,STEEL,METAL)
    post(pl+Vector3.UP*3.04,.469,.191,accent,BASIC,.374)
    for dx in [-1.,1.]:
     for dz in [-1.,1.]:
      var crown0=pl+Vector3(dx*1.356,deck_ht-(.692 if elevated else .762+absf(x/half)),1.833*dz)
      rod(pl+Vector3.UP*(3.781 if elevated else 4.311),crown0,.145,CEILING,METAL)
   else:
    upright(pl,deck_ht,1.028,tiles,TILE)
    for k in [-1.,1.]:
     var y0=pl+Vector3(.0,1.808,k*.537)
     var theta=PI if k<.0 else .0
     text3(plan.zh,y0,.238,highlight,theta,.86)
     text3(plan.en,y0-Vector3.UP*.184,.095,highlight,theta,.947)
     strip(y0+Vector3(.0,.544,.0),Vector3(1.044,.084,.059),accent,.878)
func ticketing():
 var pitch0=1.398
 var w=gate_count*.5*pitch0
 turnstile(Vector3(.0,h,T),gate_count,pitch0,"788794","ccd4d3",false)
 inlay(.0,h,32.713,w*2.+.904,.411,SAFETY)
 inlay(.0,h,39.151,10.731,.364,SAFETY)
 inlay(-3.46,h,35.935,.361,6.48,SAFETY)
 inlay(.0,h,24.648,.382,7.827,SAFETY)
 inlay(.0,h,21.012,4.29,.472,SAFETY)
 inlay(.0,h,40.496,.389,2.37,SAFETY)
 for s in [-1.,1.]:
  var x=w*s
  var x0=x+s*.311
  var v=Vector3(x0,h,T)
  var width=3.252
  var j=1. if s<.0 else -1.
  var yaw=.0
  var end=Vector3(half*s,h,T)
  var size=half-w-.31
  if s<.0:
   glass_edge(v,end,SILVER)
   if west:
    ticket_bank(Vector3(-half+.551,h,40.529),2,PI*.5)
    inlay(-half+2.43,h,36.791,5.57,.319,SAFETY)
    panel(Vector3(-half+.3,h+3.238,36.147),4.84,"香港西九龍站   ↑","High Speed Rail",PI*.5,WHITE,.928,"174d7b")
   else:ticket_bank(Vector3(-half+.551,h,35.721),4,PI*.5)
   ticket_bank(Vector3(-half+.551,h,24.432),3,PI*.5)
   panel(Vector3(x*.876,h+2.623,T+.062),3.236,"入閘  ↑","Enter",.0,JADE,.583)
   panel(Vector3(-x*.876,h+2.623,T-.062),3.236,"出口  ↑","Way out",PI,AMBER,.583)
   continue
  var p=Vector3(w+.184+width*.5,h,T)
  var frame="466471"
  glass_edge(p+Vector3(width*.5,.0,.0),end,SILVER)
  block(p+Vector3.UP*.581,Vector3(width,1.142,2.227),frame,METAL)
  for k in [-1.,1.]:
   box(p+Vector3(.0,1.735,1.008*k),Vector3(width,1.168,.062),"6a8892",GLASS)
   box(p+Vector3(.0,1.096,1.177*k),Vector3(width+.021,.081,.411),SILVER,METAL)
   var angle=PI if k<0 else .0
   panel(p+Vector3(.0,2.411,k*1.048),width+.08,"客務中心","Customer Service",angle,JADE,.609)
   for sign0 in [-1.,1.]:
    box(p+Vector3(sign0*width*.497,1.71,.914*k),Vector3(.087,1.266,.092),BLADE,METAL)
    box(p+Vector3(.916*sign0,.747,k*1.141),Vector3(.763,.576,.062),CHARCOAL,PANEL)
  box(p+Vector3.UP*2.677,Vector3(width+.133,.17,2.292),frame,METAL)
  var desk=Vector3(p.x,h+.008,p.z)
  person("yan",desk,-.362)
  box(p+Vector3(-.487,1.366,.733),Vector3(.713,.389,.048),BLACK,PANEL)
  box(p+Vector3(-.487,1.223,.687),Vector3(.112,.272,.094),BLADE,METAL)
  strip(p+Vector3(.0,2.56,.0),Vector3(width-.259,.061,1.524),WHITE,1.8)
  lamp(p+Vector3(.0,2.351,.0),WARM,1.341,3.866)
func guides():
 for s in [-1.,1.]:
  for m in [0,1]:
   var z=T if m==0 else B+.271
   var x=s*(2.131 if m==0 else 1.871)
   var pos=Vector3(x,h+3.071,z)
   rod(pos,Vector3(x,h+deck_ht-.24,z),.024,SILVER)
 var title0="  ·  ".join(line_titles())
 var point=Vector3(.0,h+3.09,T)
 box(point,Vector3(5.923,.894,.115),PUBLIC,BASIC,.0,.57)
 var faces=[.0,PI]
 guide=text3("↑   "+title0,point+Vector3(.0,.162,.068),.279,PAPER,.0,5.613)
 route_arrow=text3("月台     Platforms",point+Vector3(.0,-.162,.068),.166,"c3d9ea",.0,5.111)
 exit_signs.append(text3("↑   出口   /   Way out",point+Vector3(.0,.12,-.068),.284,AMBER,PI,5.619))
 text3(plan.zh+"站   /   "+plan.en,point+Vector3(.0,-.177,-.068),.146,WHITE,PI,5.133)
 var q=Vector3(.0,h+2.97,B+.321)
 box(q,Vector3(4.571,.697,.123),PUBLIC,BASIC,.0,.68)
 var cap=text3("↑   月台  1  及  2",q+Vector3(.0,.107,.071),.246,PAPER,.0,4.392)
 var en=text3("Platforms   1  &  2",q+Vector3(.0,-.139,.071),.134,"d0dde1",.0,4.399)
 running_signs.append([cap,en])
 var p=Vector3(.0,h+2.979,C-.316)
 box(p,Vector3(7.283,.769,.124),PUBLIC,BASIC,.0,.641)
 exit_signs.append(text3("↑   出口   /   Way out",p+Vector3(.0,.067,-.083),.316,AMBER,PI,6.986))
 if station_art:
  text3("↑   售票及入閘   /   Tickets & Gates",p+Vector3(.0,.0,.082),.286,PAPER,.0,6.932)
 var step="↑   前往大堂"
 panel(Vector3(.0,top+2.759,D+.147),4.214,step,"Concourse  •  Tickets",.0,accent,.81)
 for s in [-1.,1.]:
  var d=Vector3(3.412*s,top+1.686,D+2.183)
  exit_badges.append(exit_tile(d,str(net.doors[net.exit_number].ref),PI*-.5*s,EXIT_SCALE,plan.en+" Station"))
func line_titles():
 var result=PackedStringArray()
 for i in members:result.append(net.lines[i].zh)
 return result
func wayfinding():
 # Rolling line identifiers are independent of the station tile colour.
 for i in members.size():
  var id=int(members[i])
  var card=net.lines[id]
  var x=5.84*(float(i)/maxf(1.,members.size())-.5+.5/members.size())
  var p=Vector3(x,h+2.695,T+.078)
  strip(p,Vector3(5.841/members.size()-.038,.061,.028),card.color,.969)
 refresh_gates()

func refresh_gates():
 var index=net.exit_number
 var gate=net.doors[index]
 for el in exit_signs:el.text="↑   出口   "+gate.ref+"     Way out"
 for badge in exit_badges:
  badge.text=gate.ref
  var span=badge.font.get_string_size(badge.text,HORIZONTAL_ALIGNMENT_LEFT,-1,badge.font_size).x
  badge.pixel_size=EXIT_SCALE*minf(.344/float(badge.font_size),.397/maxf(1.,span))
func gallery(side:float,is_west:bool):
 var x=half*side
 var angle=-side*PI*.5
 var middle=x+side*transfer_dim*.5
 var z=36.15
 var span=2.588
 var tag="香港西九龍站" if is_west else net.stops[passage].zh+"站"
 var en_name="High Speed Rail" if is_west else net.stops[passage].en
 var tint0="174d7b" if is_west else net.stops[passage].stripe
 floorplate(middle-transfer_dim*.5,middle+transfer_dim*.5,z-span,z+span,h,"a2a8aa",false)
 box(Vector3(middle,h+4.161,z),Vector3(transfer_dim,.31,span*2.),"b3b7b3",PANEL)
 for d in [-1.,1.]:
  var q=Vector3(middle,h+1.981,z+d*span)
  block(q,Vector3(transfer_dim,4.311,.147),SILVER if is_west else tiles,PANEL if is_west else TILE)
  box(q+Vector3(.0,-1.863,-.127*d),Vector3(transfer_dim,.297,.138),STEEL,METAL)
  strip(q+Vector3(.0,.316,-.104*d),Vector3(transfer_dim,.247,.078),tint0,.873)
  strip(q+Vector3(.0,1.969,-1.584*d),Vector3(transfer_dim,.077,.141),WHITE,2.)
  for j in 17:
   var p=Vector3(x+side*(j+.5)*transfer_dim/17.,h,z+2.424*d)
   box(p+Vector3.UP*1.998,Vector3(.068,4.061,.177),SILVER,METAL)
   if j%5==2:
    var line0=p+Vector3(.0,1.682,-d*.28)
    var face=PI if d>0 else .0
    panel(line0,4.136,("←  " if d*side>0 else "")+tag+("  →" if d*side<0 else ""),en_name,face,tint0,.711)
 for i in 6:
  var p=Vector3(x+side*(i+.5)*transfer_dim/6.,h,z)
  lamp(p+Vector3.UP*3.767,"f5f5ff",2.24,7.928,false,.042)
  box(p+Vector3.UP*3.851,Vector3(.317,.192,4.98),SILVER,METAL)
  if i%2==1:panel(p+Vector3.UP*3.079,4.291,"↑   "+tag,en_name,angle,tint0,.747)
 var end=Vector3(x+side*transfer_dim,h,z)
 block(end+Vector3.UP*1.96,Vector3(.151,4.331,5.186),PUBLIC,PANEL)
 strip(end+Vector3(-side*.141,1.857,.0),Vector3(.041,3.667,4.683),"c4d7dd",1.571)
 strip(end+Vector3(-side*.297,2.961,.0),Vector3(.084,.677,4.76),PUBLIC,.469)
 text3(tag+"   ↑",end+Vector3(-side*.363,2.961,.0),.267,WHITE,angle,4.44)
 var p=Vector3(x-side*.207,h+2.946,z)
 panel(p,4.985,"↑   "+tag,en_name,angle,tint0,.899)
 text3("轉乘   /   Interchange",p+Vector3(-side*.044,.697,.0),.294,ink_color(),angle,4.484)
 inlay(middle,h,z-.671*side,transfer_dim-.071,.356,SAFETY)
func ink_color():return ENAMEL if central else highlight

func shops():
 var face=-PI*.5
 var x=half-.179
 var right=Vector3(x,h,23.67)
 var wall=Vector3(x,h,39.729)
 for i in 2:
  var p=right if i==0 else wall
  var w=5.811 if i==0 else 2.578
  var theme0="246250" if i==0 else "853d28"
  block(p+Vector3(-.352,1.24,.0),Vector3(.715,2.493,w),theme0,PANEL)
  var placard="旅途便利店" if i==0 else "咖啡"
  var below="Travel Essentials" if i==0 else "COFFEE"
  panel(p+Vector3(-.741,2.698,.0),w+.017,placard,below,face,WARM,.704,theme0)
  for n in 2:
   var dz=(.5-n)*w*.496
   var at=p+Vector3(-.706,.047,dz)
   box(at+Vector3.UP*1.06,Vector3(.106,2.09,w*.5-.17),BLACK,BASIC)
   for band in 4:
    var y=.232+band*.455
    box(at+Vector3(-.137,y,.0),Vector3(.221,.054,w*.5-.128),SILVER,METAL)
    strip(at+Vector3(-.131,y+.378,.0),Vector3(.031,.029,w*.5-.158),WARM,1.56)
    for j in 7:
     var label0=at+Vector3(-.142,y+.193,(j-3.)*w*.059)
     var paint=["bf9465","e4deb9","8c4e37","489383","944347","dfd7b2"][posmod(j*3+band+n,6)]
     if i==0:
      box(label0,Vector3(.117,.289,w*.053),paint,PANEL,.0,.316)
      box(label0-Vector3.RIGHT*.064,Vector3(.026,.065,w*.046),PAPER,PANEL,.0,.161)
     else:
      post(label0,.048,.282,paint,METAL,.154)
   box(at+Vector3(-.273,1.114,.0),Vector3(.049,2.183,w*.5-.123),"8bb2b9",GLASS)
   box(at+Vector3(-.31,1.112,.0),Vector3(.086,2.217,.048),STEEL,METAL)
  lamp(p+Vector3(-1.17,2.24,.0),WARM,1.476,4.479,false)
 if central:
  for x0 in [-1.,1.]:
   seats(Vector3(x0*(half*.39),h,23.481),4,PI,"647c81",false)
   seats(Vector3(x0*(half*.39),h,38.293),3,.0,"4f636b",false)
func people():
 var group_start=attendants.size()
 for s in [-1.,1.]:
  var t=Vector3(s*1.409,h+.018,T)
  var lane=s*1.397
  var path=[Vector3(lane,top+.018,57.58),Vector3(lane,top+.018,D),Vector3(lane,h+.018,C),Vector3(lane,h+.018,35.84),t,Vector3(lane,h+.018,26.42),Vector3(s*.89,h+.018,B),Vector3(s*.89,.018,A),Vector3(s*.891,.018,4.083)]
  for i in range(path.size()-1,-1,-1):
   var p=path[i]
   p.x*=-1.
   path.append(p)
  if s<0:path.reverse()
  for i in 5:
   circulate(["ho","lin","chi","yan","lei","ming","wan","yat","wai","cho"][i+(0 if s<.0 else 5)],path,fposmod((i+.413+.272*s)*.2,1.),1.341+(i%3)*.052,1+(i%3))
   # Both directional streams make up one closed ten-person circuit.
   attendants.back().lead=group_start+(i+1)%5 if s>.0 else group_start+5+i
 person("lei",Vector3(-half+1.412,h+.014,40.91 if west else 34.817),-PI*.48)
 person("wai",Vector3(-half+1.36,h+.016,39.98 if west else 36.551),-PI*.49)
 person("ho",Vector3(half-1.704,h+.014,25.342),PI*.46,false,"chat")
func at_platform():
 var p=local()
 return p.z<A-.007 or (absf(p.x)>PATH_HALF and is_zero_approx(height_at(p)))
func chosen_rail():
 return e.rail.partner if selected_edge==1 and is_instance_valid(e.rail.partner) else e.rail

func at_surface():return local().z>END-1.926
func in_gallery():
 var p=local()
 if absf(p.z-36.15)<2.582:
  if passage>=0 and p.x>half+.216:return 1
  if west and p.x< -half-.216:return -1
 return 0
func route_mark():
 route=net.service
 set_direction(route,net.toward())
 change_label()
 var line=net.lines[route]
 var next=net.destination()
 var take=next>=0 and next!=stop
 var final_id=net.toward()
 var terminal=net.stops[final_id] if final_id>=0 else {}
 var number=net.platform_no(stop,route,final_id)
 var leader=number+"    " if number!="" else ""
 var title=leader+line.zh+("    往 "+terminal.zh if final_id>=0 else "   月台")
 var english=line.en+("   to   "+terminal.en if final_id>=0 else "   •   Platforms")
 guide.text="↑   "+title
 route_arrow.text=english
 if take and net.walk_next():
  guide.text="轉乘  "+net.stops[next].zh+"    →"
  route_arrow.text="Walk to "+net.stops[next].en+" Station"
 for pair in platform_text:
  pair[0].text=leader+line.zh+"   月台"
  pair[1].text=line.en+"   Platform"
 for label_pair in running_signs:
  label_pair[0].text=title
  label_pair[1].text=english

func label()->String:
 if at_change():return "乘升降机换乘"
 if different_island():return "前往升降机    "+lift_title(lift_target())
 if at_surface():return "经 "+net.doors[net.exit_number].ref+" 出口离站"
 var link=in_gallery()
 if link<0:return "前往香港西九龙站"
 if link>0:return "步行换乘 "+net.stops[passage].cn+"站"
 if net.waiting:return "等候列车进站"
 if at_platform() and net.destination()>=0 and not net.walk_next():return "乘车往 "+net.stops[net.destination()].cn
 return "查路线及选择目的地"
func hints()->String:
 if at_change():return "E  乘升降机    ·    M  选择路线"
 if different_island():return "沿月台走至中间升降机    ·    M  路线"
 if net.waiting:return "开门后自动乘车    ·    Q  取消"
 if at_surface():return "F  换出口    ·    Q  出站"
 if in_gallery()!=0:return "沿通道向前    ·    M  线路"
 if net.walk_next():return "大堂右侧通道换乘 "+net.stops[net.destination()].cn+"    ·    M  路线"
 if net.destination()>=0:
  if at_platform():return "M  改路线    ·    Q  出站"
  return "前往月台    ·    M  改路线    ·    Q  出站"
 if local().z>34.:
  if west:return "左侧通往高铁站    ·    M  线路    ·    Q  出站"
  if passage>=0:return "右侧步行换乘    ·    M  线路    ·    Q  出站"
 return "M  线路    ·    F  换出口    ·    Q  出站"
func interact():
 if at_change() or different_island():
  take_lift()
  return
 if at_surface():
  net.surface(e)
  return
 var d=in_gallery()
 if d!=0:
  finish_walk(d)
  return
 if at_platform():net.action(e)
 else:net.show(e)
func action():
 if net.waiting:
  net.waiting=false
  g.notice("已取消候车")
 else:net.surface(e)
func use():
 if at_change():
  take_lift()
  return
 var a=plan.gates
 if a.size()>1:
  net.exit_number=int(a[posmod(a.find(net.exit_number)+1,a.size())])
  refresh_gates()
 var info=net.doors[net.exit_number]
 g.notice(plan.cn+"站    /    "+info.ref+" 出口   "+str(info.label),2.891)
func finish_walk(d:int):
 if d>0:net.reach(e,passage,true)
 else:net.to_west(e)
func tick(dt:float):
 change_tick(dt)
 if busy:return
 total+=dt
 belt(dt)
 traffic(dt)
 var p=local()
 var q=in_gallery()
 var stage=1 if p.z<T else 0
 if gate_state!=stage:
  gate_state=stage
  g.sound.cue("ticket",-6.66)
  if gate_state==1 and net.target<0:g.notice("通过闸机    ·    按 M 选择线路",2.226)
 if at_platform():detail="月台    /    "+net.lines[net.service].cn
 elif p.z<B:detail="月台通道    /    Platforms"
 elif p.z<C:detail="车站大堂    /    Concourse"
 elif p.z<D:detail="进站通道    /    Entrance"
 else:detail=net.doors[net.exit_number].ref+" 出口    /    Way out"
 if net.target>=0:detail+="    ·    往 "+net.stops[net.target].cn
 if q!=0:
  detail="换乘通道    /    "+("High Speed Rail" if q<0 else net.stops[passage].en)
  if absf(p.x)>half+transfer_dim-.943 and signf(p.x)*g.motion.x>.38:
   finish_walk(q)
   return
 if p.z>END-1.16 and g.motion.z>.377:
  net.surface(e)
  return
 if net.target>=0 and not net.walk_next() and at_platform() and absf(p.x)>EDGE-.861 and absf(wrapf(p.z,-2.4,2.4))<.796 and g.motion.x*signf(p.x)>.312:
  if selected_edge==1 and p.x<.0 or selected_edge==0 and p.x>.0:
   if g.msg_time<.3:g.notice("请到对面月台，往 "+net.stops[net.toward()].cn,2.19)
   return

  net.board(e)
# Multilevel interchanges retain their arrival island until passengers
# walk to the lift or return to the concourse and follow a new direction.
const LIFT_Z=-8.176
var change_cars=[]
var call_sign
var change_display
var travel_time=-1.
var destination_deck=-1
var platform_fixed=false
func levels_available():
 return net.decks[plan.code].size()
func lift_title(k):
 var d=net.decks[plan.code][k]
 var index0=["L2","L3","L5","L6"][k] if plan.code=="ADM" else ""
 return index0+"    "+str(int(d[0][2]))+"  /  "+str(int(d[1][2]))+"   月台"
func lift_target():
 if net.toward()<0 or net.walk_next():return -1
 return net.deck_at(stop,net.service,net.toward())
func different_island():
 return levels_available()>1 and deck_index>=0 and lift_target()>=0 and lift_target()!=deck_index
func at_change():
 var p0=local()
 return levels_available()>1 and absf(p0.x)<1.735 and absf(p0.y)<1.421 and p0.z>LIFT_Z-1.29 and p0.z<LIFT_Z+2.81
func lift_bank():
 if levels_available()<2:return
 var center=Vector3(0.,.0,LIFT_Z)
 for s in [-1.,1.]:
  block(center+Vector3(1.268*s,1.49,0.),Vector3(.174,2.98,2.643),"849299",METAL)
  box(center+Vector3(1.162*s,1.016,0.),Vector3(.043,.104,2.429),BRASS,METAL)
  block(center+Vector3(1.042*s,1.48,1.307),Vector3(.506,2.959,.216),"829094",METAL)
  box(center+Vector3(.969*s,1.25,1.432),Vector3(.184,.518,.073),BLACK)
  strip(center+Vector3(.97*s,1.239,1.477),Vector3(.118,.113,.029),JADE,1.86)
  var leaf=MeshInstance3D.new()
  var mesh=BoxMesh.new()
  mesh.size=Vector3(.834,2.336,.079)
  var mat=StandardMaterial3D.new()
  mat.albedo_color=Color("859398")
  mat.metallic=.56
  mat.roughness=.273
  mesh.material=mat
  leaf.mesh=mesh
  add_child(leaf)
  leaf.position=center+Vector3(s*1.232,1.171,1.206)
  change_cars.append(leaf)
 block(center+Vector3(.0,1.49,-1.247),Vector3(2.443,2.98,.145),"788994",METAL)
 box(center+Vector3(.0,1.591,-1.153),Vector3(2.167,1.099,.038),CHARCOAL)
 strip(center+Vector3(.0,2.573,.0),Vector3(2.396,.092,2.484),WHITE,2.373)
 box(center+Vector3(.0,2.641,1.281),Vector3(2.724,.613,.321),PUBLIC,PANEL,.0,.421)
 call_sign=text3("轉乘    升降機   Lift",center+Vector3(.0,2.65,1.454),.214,WHITE,.0,2.639)
 change_display=text3("",center+Vector3(.0,1.612,-1.12),.217,"ffe097",.0,2.06)
 panel(center+Vector3(.0,1.941,-1.376),2.614,"轉乘升降機   →","Interchange   •   Lift",PI,AMBER,.697)
func change_label():
 if not change_display:return
 var idx=deck_index if deck_index>=0 else net.deck_at(stop,net.service,net.toward())
 change_display.text=lift_title(idx)
 call_sign.text="轉乘   ↑   "+lift_title(lift_target()) if different_island() else "轉乘    升降機    Lift"
func take_lift():
 if travel_time>=0.:return
 if not at_change():
  if lift_target()<0:return
  var d=LIFT_Z-local().z
  var dir=Vector3(-local().x,.0,d).dot(-g.cam.global_basis.z)
  var hint="向前" if dir>=.0 else "转身"
  g.notice("换乘 "+lift_title(lift_target())+"    "+hint+"至月台中央升降机  ·  "+str(ceili(Vector2(local().x,d).length()))+" m  ·  按 E",4.7)
  return
 var target=lift_target()
 destination_deck=target if different_island() else posmod(deck_index+1,levels_available())
 net.waiting=false
 busy=true
 travel_time=.0
 g.motion=Vector3.ZERO
 g.fall=0.
 g.yaw=0.
 g.pitch=-.037
 g.camera_reset=true
 g.player.position=e.ORIGIN+Vector3(.0,.033,LIFT_Z+.36)
 g.player.reset_physics_interpolation()
 g.notice("转乘升降机    →    "+lift_title(destination_deck),2.32)
 g.sound.cue("door")
func change_tick(dt):
 if levels_available()<2:return
 if travel_time>=0.:
  var was=travel_time
  travel_time+=dt
  var closed=smoothstep(.0,.571,travel_time)*(1.-smoothstep(1.87,2.46,travel_time))
  for j in 2:change_cars[j].position.x=(-1. if j==0 else 1.)*lerpf(1.232,.418,closed)
  if was<1.33 and travel_time>=1.33:
   deck_index=destination_deck
   var deck0=net.decks[plan.code][deck_index]
   var goal=lift_target()
   if goal!=deck_index and goal>=0:net.clear_path()
   if goal!=deck_index:net.service=int(deck0[0][0])
   route_mark()
   e.rail.assign_line(e,net.service)
   g.sound.cue("ticket")
   g.fade_in(.204)
  if travel_time>=2.49:
   travel_time=-1.
   g.yaw=PI
   g.avatar.rotation.y=.0
   g.camera_reset=true
   busy=false
   g.notice("抵达 "+lift_title(deck_index)+"    走出升降机前往月台",3.283)
  return
 if at_platform() and not platform_fixed:
  platform_fixed=true
  deck_index=net.deck_at(stop,net.service,net.toward())
  route_mark()
 elif platform_fixed and local().z>B+.117 and absf(local().y-h)<.37:
  platform_fixed=false
  deck_index=-1
  route_mark()

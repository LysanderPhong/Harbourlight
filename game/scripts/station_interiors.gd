extends RefCounted
# One built-in surface batch for new architectural fittings and one painted
# mesh for the four wall reliefs. All measurements outside the reliefs are m.
enum {HARBOUR,INTERCHANGE,RIDGE,MARKET,RIVER}
const PALETTES=[
 # soffit, ironwork, enamel, bright metal, paper, sky, distant, water
 ["dfd7c4","5b5448","10354a","d8a459","ffe9bd","d88257","925c55","226573"],
 ["c1ced0","425968","0a355b","9fc7ca","d5f4eb","57adc5","317896","1c506d"],
 ["d0d6d2","49515f","2a3251","ada8cb","fce8c5","ce8a83","646489","476d82"],
 ["e3ceae","655247","392e31","ca864c","ffebbb","e6ab65","b7684e","687c6b"],
 ["c8dbd5","36565a","16444c","8bbfb4","f4e8c8","e1b0aa","6d878b","36818b"]]
var scheme=0
var soffit
var frame
var ink
var brass
var paper
var sky
var far_hills
var sea
var code=""
var seed_id=0
var colours=[]
var featured=false
var vertices=PackedVector3Array()
var normals=PackedVector3Array()
var paints=PackedColorArray()
var tangents=PackedFloat32Array()
var glaze_uv=PackedVector2Array()
var swatches={}
var base:Vector3
var face:float
var width:float
var height:float
var depth:float
var aspect:float

func select_scheme(hall):
 code=hall.plan.code
 seed_id=absi(code.hash())
 featured=code in ["TST","ADM","TUC","YUL","SHT"]
 match code:
  "TST","ETS","WAC","KET","SHW","HOK","NOP","KOW","WHA","TSY","CHW":scheme=HARBOUR
  "ADM","CEN","HOM","LAK","YAT","TIK","KWT","MOK","PRE":scheme=INTERCHANGE
  "TUC","SUN","DIS","DIH","WTS","TWO","LHP","POA","TKO":scheme=RIDGE
  "YUL","SSP","YMT","JOR","TUM","FAN","TAP","SHS","CSW","LCK":scheme=MARKET
  "SHT","TAW","FOT","MOS","TIS","WKS","SHM","STW":scheme=RIVER
  _:
   if hall.central or hall.members.size()>1:scheme=INTERCHANGE
   elif hall.elevated:scheme=MARKET
   elif not hall.enclosed:scheme=RIVER
   else:scheme=seed_id%PALETTES.size()
 var p=PALETTES[scheme]
 soffit=p[0]
 frame=p[1]
 ink=p[2]
 brass=p[3]
 paper=p[4]
 sky=p[5]
 far_hills=p[6]
 sea=p[7]
 for route in hall.members:colours.append(hall.net.lines[route].color)
 if not featured:
  # Keep the network tile colour readable, but tint the metalwork and
  # background differently at each station even within a single style.
  var tile=Color(hall.tiles)
  soffit=Color(soffit).lerp(tile,.082).to_html(false)
  brass=Color(brass).lerp(tile,.39).to_html(false)
  ink=Color(ink).lerp(tile,.182).to_html(false)
  sky=Color(sky).lerp(tile,.37).to_html(false)
  far_hills=Color(far_hills).lerp(tile,.31).to_html(false)

func install(hall):
 var first={}
 for bucket in hall.groups:first[bucket]=hall.groups[bucket].size()
 for side in [-1.,1.]:
  wall(hall,side,false)
  wall(hall,side,true)
 overhead(hall)
 capitals(hall)
 # HGI2 charts are one-based. Slot 0 has no footprint, so the material
 # falls back to the room lights for new surfaces only.
 for bucket in hall.groups:
  var batch=hall.groups[bucket]
  for i in range(first.get(bucket,0),batch.size()):
   batch[i][2].b=.0
 var arrays=[]
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=vertices
 arrays[Mesh.ARRAY_NORMAL]=normals
 arrays[Mesh.ARRAY_COLOR]=paints
 arrays[Mesh.ARRAY_TANGENT]=tangents
 arrays[Mesh.ARRAY_TEX_UV]=glaze_uv
 var enamel=StandardMaterial3D.new()
 enamel.vertex_color_use_as_albedo=true
 enamel.metallic=.096
 enamel.roughness=.347
 enamel.normal_enabled=true
 enamel.normal_scale=.286
 enamel.normal_texture=hall.surface.get_shader_parameter("grain_n")
 enamel.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
 var mosaic=ArrayMesh.new()
 mosaic.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 mosaic.surface_set_material(0,enamel)
 var panel=MeshInstance3D.new()
 panel.name="ConcourseArt_"+code
 panel.mesh=mosaic
 panel.layers=2
 panel.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 hall.add_child(panel)
 vertices.clear()
 normals.clear()
 paints.clear()
 tangents.clear()
 glaze_uv.clear()

func wall(hall,s:float,street:bool):
 var sign_z=-1. if street else 1.
 var z=hall.C if street else hall.B
 var aisle=3.767 if street else hall.PATH_HALF
 var span=hall.half-aisle
 var plinth=.438 if street else 2.588
 var head=3.516 if hall.central else hall.deck_ht-.461
 var mid_y=hall.h+(head+plinth)*.5
 if street:
  # Keep a separate dark tile field behind the original bilingual names.
  var sign0=Vector3(s*(aisle+span*.214),mid_y,z-.197)
  var w=span*.348
  var dy=head-plinth
  hall.box(sign0,Vector3(w,dy,.044),ink,hall.TILE,.0,.145)
  for dir in [-1.,1.]:
   hall.box(sign0+Vector3(dir*w*.5,.0,-.021),Vector3(.027,dy,.043),brass,hall.METAL)
  var stripe=w*.79/colours.size()
  for j in colours.size():
   hall.strip(sign0+Vector3(w*.395-(j+.5)*stripe,dy*.5-.228,-.036),Vector3(stripe-.014,.079,.026),colours[j],.66)
  hall.box(sign0+Vector3(.0,-dy*.5+.12,-.034),Vector3(w*.79,.022,.022),brass,hall.METAL)
 width=span*(.512 if street else .869)
 height=head-plinth
 face=sign_z
 aspect=width/height
 var x=s*(aisle+span*(.683 if street else .5))
 base=Vector3(x-width*.5*face,hall.h+plinth,z+face*.221)
 var centre=Vector3(x,mid_y,z+face*.199)
 hall.box(centre,Vector3(width+.086,height+.086,.042),frame,hall.METAL)
 for dir in [-1.,1.]:
  hall.box(centre+Vector3((width*.5+.012)*dir,.0,face*.045),Vector3(.031,height+.046,.091),brass,hall.METAL)
  hall.box(centre+Vector3(.0,(height*.5+.015)*dir,face*.045),Vector3(width+.052,.034,.091),brass,hall.METAL)
 hall.strip(centre+Vector3(.0,height*.5-.011,face*.074),Vector3(width-.03,.02,.026),paper,1.37)
 depth=.0
 scene(s,street)

func overhead(hall):
 # The fixture grid and hanging signs keep their original clearance.
 # Folded fins occupy only the spaces between neighbouring light tracks.
 var end=hall.C-.42
 var start=hall.B+.42
 var m=6 if hall.central else 4
 var pitch=hall.half/(m+.41)
 var roof=hall.h+hall.deck_ht
 for i in range(-m,m):
  var centre=(i+.5)*pitch
  var ceiling=roof-(absf(centre)/hall.half*1.056+.15 if hall.central else .062)
  if scheme==INTERCHANGE:
   var n=5 if hall.central else 4
   var delta=(end-start)/n
   for j in n:
    var slope=pitch*.414*(1. if (i+j)%2==0 else -1.)
    var a=Vector3(centre-slope,ceiling-.133,start+delta*j)
    var b=Vector3(centre+slope,ceiling-.133,start+delta*(j+1))
    hall.beam(a,b,.175,.133,frame,hall.METAL)
    hall.beam(a-Vector3.UP*.078,b-Vector3.UP*.078,.047,.025,colours[posmod(i+j,colours.size())],hall.BASIC,.68)
  elif scheme==MARKET:
   # Paired timber soffits with a dark reveal, echoing the shop eaves.
   for j in 6:
    var xx=centre+pitch*.129*(j-2.5)
    var drop=.201-absf(j-2.5)*.041
    hall.box(Vector3(xx,ceiling-drop*.5,(start+end)*.5),Vector3(.146,drop,end-start),"b47c53" if j%2==0 else "875a40",hall.WOOD)
  elif scheme==RIDGE:
   for j in 3:
    var at=Vector3(centre+(j-1)*pitch*.245,ceiling,(start+end)*.5)
    var drop=.098+.051*(1.+cos(i*1.41+j*.41))
    hall.box(at-Vector3.UP*drop*.5,Vector3(.138,drop,end-start),frame if j==1 else brass,hall.METAL)
    if j==1:hall.strip(at-Vector3.UP*drop,Vector3(.047,.018,end-start),paper,.94)
  else:
   var bays=15 if scheme==RIVER else 8
   var step=(end-start)/bays
   for j in bays:
    var z=start+step*(j+.5)
    var dip=.084+.123*(.5+.5*sin(i*.84+j*.69)) if scheme==RIVER else .115
    var point=Vector3(centre,ceiling-dip*.5,z)
    hall.box(point,Vector3(pitch-.353,dip,.123 if scheme==RIVER else .278),brass if scheme==HARBOUR else "85a8a0",hall.METAL)
    if scheme==HARBOUR:
     hall.box(point-Vector3.UP*dip*.5,Vector3(pitch-.399,.032,.179),ink,hall.PANEL)
     hall.strip(point-Vector3.UP*(dip*.5+.017),Vector3(pitch-.511,.018,.038),paper,1.28)

func capitals(hall):
 for s in [-1.,1.]:
  var x=hall.half*.611 if hall.central else hall.half-.981 if hall.style=="resort" else hall.half*.647
  for z in [24.098,37.733]:
   var p=Vector3(s*x,hall.h,z)
   if hall.central:
    for y in [.64,2.94,3.17,4.106]:
     hall.post(p+Vector3.UP*y,.462,.048,brass,hall.METAL)
    continue
   # Side inlays leave the station lettering on both broad faces intact.
   var upper=hall.deck_ht-.231
   for d in [-1.,1.]:
    var c=p+Vector3(d*.521,(upper+.286)*.5,.0)
    hall.box(c,Vector3(.014,upper-.286,.252),ink,hall.TILE)
    for k in [-1.,1.]:
     hall.box(c+Vector3(d*.006,.0,.137*k),Vector3(.022,upper-.286,.022),brass,hall.METAL)
   for y in [.43,2.62,upper-.136]:
    hall.box(p+Vector3.UP*y,Vector3(1.065,.046,1.065),brass,hall.METAL)

# Coordinates of the enamel designs are local to each frame. A tiny
# offset separates successive cutouts without extra material passes.
func cut(shape,tone):
 if not swatches.has(tone):swatches[tone]=Color(tone).srgb_to_linear()
 var dye=swatches[tone]
 var normal=Vector3(0.,0.,face)
 var fans=PackedInt32Array([0,1,2,0,2,3]) if shape.size()==4 else Geometry2D.triangulate_polygon(PackedVector2Array(shape))
 depth+=.000089
 for j in range(0,fans.size(),3):
  var a=shape[fans[j]]
  var b=shape[fans[j+1]]
  var c=shape[fans[j+2]]
  # The local axes already flip for the opposite end of the hall.
  if (b-a).cross(c-a)>.0:
   var swap=b
   b=c
   c=swap
  for pos in [a,b,c]:
   vertices.append(base+Vector3(width*face*pos.x,height*pos.y,face*depth))
   normals.append(normal)
   paints.append(dye)
   tangents.append(face)
   tangents.append(.0)
   tangents.append(.0)
   tangents.append(-1.)
   glaze_uv.append(Vector2(width*pos.x,-height*pos.y)*.712)

func square(x,y,w,h,tone):
 cut([Vector2(x,y),Vector2(x+w,y),Vector2(x+w,y+h),Vector2(x,y+h)],tone)

func stroke(a:Vector2,b:Vector2,size,tone):
 var v=Vector2((b.x-a.x)*aspect,b.y-a.y).normalized().orthogonal()*size*.5
 v.x/=aspect
 cut([a-v,b-v,b+v,a+v],tone)

func disc(x,y,r,tone):
 var pts=PackedVector2Array()
 for i in 28:
  var ang=TAU*i/28.
  pts.append(Vector2(x+cos(ang)*r/aspect,y+sin(ang)*r))
 cut(pts,tone)

func ridge(profile:Array,bottom:float,tone):
 var count=profile.size()-1
 for i in count:
  var x=float(i)/count
  var x1=float(i+1)/count
  cut([Vector2(x,bottom),Vector2(x,profile[i]),Vector2(x1,profile[i+1]),Vector2(x1,bottom)],tone)

func scene(side:float,portrait:bool):
 var phase=seed_id%43+int(side)*4
 square(.0,.0,1.,1.,sky)
 square(.0,.0,1.,.59,Color(sky).lerp(Color(paper),.19).to_html(false))
 var lx=.763 if side<0 else .246
 disc(lx,.721,.163 if portrait else .21,paper)
 for i in 5:
  var cx=.09+.19*i
  square(cx-.046,.891-.061*posmod(phase+i,4),.071+.003*i,.009,paper)
 var hills=[]
 var n=11 if portrait else 24
 for i in n+1:
  hills.append(.498+.145*sin(.72*i+phase)+.068*sin(1.71*i-phase))
 ridge(hills,.0,far_hills)
 match scheme:
  HARBOUR:
   city(phase,portrait)
   if code=="TST" and not portrait:waterfront(side)
   water(phase)
   if portrait and side<0 and code=="TST":clock_tower()
   else:ferry(.56 if side>0 else .306,.174,.46 if portrait else .417)
  INTERCHANGE:
   city(phase,portrait)
   crossings(side,portrait)
  RIDGE:
   var near=[]
   for i in n+1:near.append(.361+.163*sin(.444*i-phase)+.035*sin(1.73*i))
   ridge(near,.0,ink)
   if code in ["TUC","SUN"]:cable(side,portrait)
   else:
    water(phase)
    birds(.29,.722)
  MARKET:
   shopfronts(phase,portrait)
   if code=="YUL" and side>0:light_rail(portrait)
  RIVER:
   ridge([.38,.412,.343,.453,.379,.419,.32,.357],.0,ink)
   water(phase)
   river_bridge(portrait)
   birds(.62,.814)

func city(phase:int,portrait:bool):
 var n=11 if portrait else 30
 var slot=1./n
 for i in n:
  var high=.374+.218*absf(sin(phase*.79+i*2.63))
  if i%7==3:high+=.181
  var x=i*slot
  var tint=ink if i%3 else sea
  square(x,.0,slot*.973,high,tint)
  if i%4==2:square(x+slot*.28,high,slot*.44,.043,tint)
  for k in 3:
   if (i+k+phase)%4==0:continue
   square(x+slot*.166,high-.054-k*.053,slot*(.62 if k%2 else .36),.012,brass if k==1 else paper)

func waterfront(side:float):
 # A stepped crown and a triangulated glass tower break up the skyline.
 var x=.348 if side<.0 else .695
 var w=.243/aspect
 for i in 3:
  var span=w*(1.-i*.22)
  square(x-span*.5,.241,span,.553+i*.047,ink)
 for i in 4:square(x+w*(i-1.5)*.197,.29,.016*w,.449,brass)
 var u=x+.139
 var v=u+w*.944
 cut([Vector2(u,.251),Vector2(u,.684),Vector2(v,.832),Vector2(v,.251)],sea)
 for j in 3:
  var y=.278+j*.136
  stroke(Vector2(u,y),Vector2(v,y+.138),.014,paper)
  stroke(Vector2(v,y),Vector2(u,y+.138),.014,paper)
 stroke(Vector2(u,.684),Vector2(v,.832),.012,paper)
 square(v-.001,.256,.002,.698,paper)

func water(phase:int):
 square(.0,.0,1.,.254,sea)
 square(.0,.248,1.,.008,brass)
 for j in 19:
  var x=.048+.857*fposmod(j*.671+.012*phase,1.)
  var y=.034+.166*fposmod(j*.392,1.)
  square(x,y,.031+.018*(j%4),.006 if aspect<2. else .013,paper if j%3==0 else ink)

func ferry(x:float,y:float,size:float):
 var w=size/aspect
 var left=x-w*.5
 var right=x+w*.5
 cut([Vector2(left,y),Vector2(left+w*.108,y-.116*size),Vector2(right-w*.108,y-.116*size),Vector2(right,y)],ink)
 square(left+w*.05,y,w*.9,size*.247,paper)
 for row in 2:
  for j in 9:
   square(left+w*(.073+j*.096),y+size*(.036+.114*row),w*.076,.075*size,ink)
 square(left,y+.123*size,w,.02*size,"26624d")
 square(left,y+.247*size,w,.026*size,"26624d")
 square(x-w*.114,y+.271*size,.228*w,.073*size,paper)
 square(x-w*.021,y+.344*size,.042*w,.12*size,ink)
 square(x,y+.399*size,.115*w,.061*size,"d44634")
 square(x-w*.362,y-.153*size,.724*w,.014*size,paper)

func clock_tower():
 var x=.357
 var w=.221/aspect
 square(.039,.047,.752,.125,ink)
 square(x-w*.5,.114,w,.603,"a64637")
 for i in 21:
  var y=.138+.026*i
  square(x-w*.388,y,w*.776,.0027,"76382f")
  square(x+w*(-.22 if i%2 else .17),y,.002,.026,"773e31")
 for i in [-1.,1.]:
  square(x+i*w*.427-.013,.126,.024,.57,paper)
 for y in [.154,.305,.544,.713]:square(x-w*.594,y,w*1.188,.022,paper)
 for i in 3:square(x-w*.232+.18*w*i,.355,w*.102,.143,ink)
 disc(x,.63,.071,ink)
 disc(x,.63,.061,paper)
 for j in 12:
  var angle=j*TAU/12.
  disc(x+cos(angle)*.052/aspect,.63+sin(angle)*.052,.0038,ink)
 stroke(Vector2(x,.63),Vector2(x+.024,.653),.009,ink)
 stroke(Vector2(x,.63),Vector2(x-.028,.655),.008,ink)
 square(x-w*.382,.73,w*.764,.069,ink)
 for i in 4:square(x-w*.36+w*.21*i,.73,w*.094,.069,paper)
 cut([Vector2(x-w*.51,.798),Vector2(x,.904),Vector2(x+w*.51,.798)],"345752")
 square(x-.003,.898,.006,.061,paper)

func crossings(side:float,portrait:bool):
 # Crossing diagonal braces and four separate ribbons at Admiralty.
 var count=4 if portrait else 11
 var span=.94/count
 for i in count:
  var x=.03+i*span
  var y=.56+.237*absf(sin(i*1.7+side))
  square(x,.216,span*.903,y-.216,sea)
  var a=Vector2(x,.221)
  var b=Vector2(x+span*.903,y)
  stroke(a,b,.013,brass)
  stroke(Vector2(b.x,a.y),Vector2(a.x,b.y),.013,brass)
  square(x,.215,span*.039,y-.215,paper)
 for j in colours.size():
  var v=.046*j
  var a=Vector2(.008,.061+v)
  var b=Vector2(.325,.061+v)
  var c=Vector2(.677,.274+v)
  var d=Vector2(.992,.274+v)
  if side>0:
   a.y+=.213
   b.y+=.213
   c.y-=.213
   d.y-=.213
  for t in [Vector2(.039,0),Vector2(.026,1)]:
   var tone=ink if t.y==.0 else colours[j]
   stroke(a,b,t.x,tone)
   stroke(b,c,t.x,tone)
   stroke(c,d,t.x,tone)

func cable(side:float,portrait:bool):
 var n=3 if portrait else 6
 var start=.832 if side<.0 else .56
 var end=.56 if side<.0 else .832
 var last=Vector2(.0,start)
 for i in range(1,17):
  var u=float(i)/16.
  var pos=Vector2(u,lerpf(start,end,u)-.093*sin(PI*u))
  stroke(last,pos,.011,ink)
  last=pos
 for i in n:
  var u=(i+.5)/n
  var y=lerpf(start,end,u)-.093*sin(PI*u)
  var size=.109 if portrait else .168
  var w=size/aspect
  square(u-.029*w,y-size*.84,.058*w,size*.84,ink)
  var top=y-size*.738
  square(u-w*.5,top-size*.912,w,size*.912,paper)
  square(u-w*.571,top,w*1.142,size*.123,ink)
  for dx in [-.434,.033]:square(u+w*dx,top-size*.589,w*.4,size*.495,ink)
  square(u-w*.49,top-size*.867,w*.98,size*.165,"ae513c" if i%2==0 else sea)
 birds(.45,.838)

func birds(x:float,y:float):
 for j in 3:
  var a=Vector2(x+j*.112/aspect,y-.053*(j%2))
  stroke(a,a+Vector2(-.039/aspect,.022),.009,paper)
  stroke(a,a+Vector2(.033/aspect,.032),.009,paper)

func shopfronts(phase:int,portrait:bool):
 var n=4 if portrait else 12
 var w=.97/n
 square(.0,.0,1.,.163,ink)
 for j in n:
  var x=.015+j*w
  var y=.53+.127*sin(j*1.79+phase)
  var wall=[paper,sea,brass,"ad4937"][posmod(j+phase,4)]
  square(x,.147,w*.987,y-.147,wall)
  square(x,.115,w*.86,.146,ink)
  square(x,.252,w,.04,brass)
  for k in 3:
   var left=x+w*(.093+.294*k)
   square(left,y-.086,w*.22,.064,ink)
   if portrait:
    square(left+w*.096,y-.086,w*.013,.064,brass)
    square(left-w*.012,y-.092,w*.246,.008,paper)
  if portrait:
   square(x+w*.076,.136,w*.693,.041,brass)
   for k in 7:disc(x+w*(.13+.099*k),.194-.008*(k%2),.012,"ef9344" if j%2 else "839765")
   for k in 5:square(x+w*.089,.078+k*.01,w*.682,.003,sea)
  for k in 6:square(x+w*k/6.,.244,w/6.,.074,"bc372e" if k%2 else paper)
  square(x-.004,y,w+.008,.024,ink)
  if j%2:
   cut([Vector2(x,y+.02),Vector2(x+w*.5,y+.129),Vector2(x+w,y+.02)],ink)
   square(x+w*.058,y+.027,w*.884,.011,brass)
  else:square(x+w*.149,y+.024,w*.702,.042,paper)
  if j%3==1:
   square(x+w*.074,y-.238,w*.198,.228,"ba3724")
   for k in 3:square(x+w*.107,y-.197+.056*k,w*.122,.035,paper)

func light_rail(portrait:bool):
 var w=.786 if portrait else .39
 var x=.5-w*.5
 square(x,.069,w,.217,paper)
 square(x,.073,w,.054,"ebac39")
 square(x,.121,w,.031,"b1464c")
 for j in 8:square(x+w*(.028+j*.121),.169,w*.094,.091,ink)
 for i in [1,6]:square(x+w*(.022+i*.121),.071,w*.109,.197,sea)
 for i in [1,2,5,6]:disc(x+w*(.071+i*.12),.072,.034,ink)
 stroke(Vector2(.48,.283),Vector2(.424,.345),.011,ink)
 stroke(Vector2(.424,.345),Vector2(.504,.391),.011,ink)
 square(.0,.389,1.,.01,ink)

func river_bridge(portrait:bool):
 var n=4 if portrait else 9
 for j in n:
  var x=(j+.5)/n
  square(x-.013,.161,.026,.197,paper)
  square(x-.021,.136,.042,.027,brass)
  stroke(Vector2(x,.237),Vector2(x+.055,.356),.023,paper)
  stroke(Vector2(x,.237),Vector2(x-.055,.356),.023,paper)
 square(.0,.351,1.,.034,paper)
 square(.0,.386,1.,.063,sea)
 square(.0,.445,1.,.018,"ce543f")
 for i in n*4:square((i+.5)/float(n*4),.383,.008,.069,paper)
 if code=="SHT":
  var x=.51 if portrait else .338
  var w=(.447 if portrait else .987)/aspect
  cut([Vector2(x-w*.5,.146),Vector2(x-w*.35,.074),Vector2(x+w*.35,.074),Vector2(x+w*.5,.146)],"b13126")
  for j in 5:
   var u=x+w*(j-2)*.127
   disc(u,.182,.016,ink)
   stroke(Vector2(u,.169),Vector2(u+.013/aspect,.141),.019,ink)
   stroke(Vector2(u-.015/aspect,.153),Vector2(u+.065/aspect,.043),.009,paper)

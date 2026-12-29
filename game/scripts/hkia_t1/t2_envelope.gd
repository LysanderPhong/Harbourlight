extends RefCounted

# Each section is built from the same functions on the apron and inside.
# u spans a cross-section, t runs along the spine. All dimensions in metres.
const PIER=0
const LINK=1
const PORCH=2
const HALL=3
const METAL=0
const OAK=1
const GLAZE=2
const DARK=3
const BRASS=4
const LAMP=5
const SKY=6
const DAY=7
const WHITE=8
var verts=PackedVector3Array()
var norms=PackedVector3Array()
var uv=PackedVector2Array()
var codes=PackedVector2Array()
var ix=PackedInt32Array()
var site:Transform3D
var half:float
var length0:float
var style:int
var pitch:float
var indoor:bool
var base:float
var depth:float

func ribbon(a,b,c,d,kind,u,v,u1,v1):
 var n=(b-a).cross(d-a).normalized()
 var i=verts.size()
 verts.append(a)
 verts.append(b)
 verts.append(c)
 verts.append(d)
 for j in 4:
  norms.append(n)
  codes.append(Vector2(kind,0.))
 uv.append(Vector2(u,v))
 uv.append(Vector2(u1,v))
 uv.append(Vector2(u1,v1))
 uv.append(Vector2(u,v1))
 ix.append_array(PackedInt32Array([i,i+1,i+2,i,i+2,i+3]))

# Segment vertices are local to the roof. Reuse them for the paired piers,
# including fresh visits, without ever sharing a live node or a transform.
static var templates={}

func arrays_for_roof():
 var arrays=[]
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=verts
 arrays[Mesh.ARRAY_NORMAL]=norms
 arrays[Mesh.ARRAY_TEX_UV]=uv
 arrays[Mesh.ARRAY_TEX_UV2]=codes
 arrays[Mesh.ARRAY_INDEX]=ix
 return arrays

func publish(w,label,arrays):
 var mesh=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 var material=ShaderMaterial.new()
 material.shader=preload("res://shaders/t2_envelope.gdshader")
 mesh.surface_set_material(0,material)
 var inst=MeshInstance3D.new()
 inst.name=label
 inst.layers=2
 inst.mesh=mesh
 inst.transform=site
 w.add_child(inst)

func crest(t):
 var c=.5+.5*cos(TAU*t/pitch)
 if style==LINK:return exp(-pow(t/50.,2.))+.095*c
 if style==PORCH:return .78*exp(-pow(t/24.,2.))+.25*c
 if style==HALL:return .48*c+.52*cos(t*.009)
 return .66*c+.41*exp(-pow(t/46.,2.))

func width(t):
 var r=crest(t)
 var reach=[6.8,3.5,.45,6.][style]+[7.6,19.,.48,9.][style]*r
 return half+reach

func height(u,t):
 var r=crest(t)
 var f=absf(u)/half
 var edge=maxf(.0,(absf(u)-half)/(width(t)-half))
 var shell=pow(maxf(.0,cos(minf(f,1.)*PI*.5)),1.68)
 var lip=edge*edge*(1.8+2.7*r)
 if style==PORCH:return 6.69+.29*r-.44*shell+.08*cos(t*PI/4.)
 if style==HALL:return 30.7+5.8*r+7.8*shell+lip
 if style==LINK:return 9.15+7.1*r+(2.5+4.7*r)*shell+lip*.63
 return 10.65+5.8*r+(3.85+3.72*r)*shell+lip

func point(u,t,below=.0):
 return Vector3(u,height(u,t)-below,t)

func extent(t):
 var q=crest(t)
 if style==PORCH:return 0.
 if style==HALL:return 9.+24.*q
 if style==LINK:return 1.37+5.6*q
 return 1.31+5.96*q

func stations(t):
 var clear=extent(t)
 var span=width(t)
 var result=[]
 for sign0 in [-1.,1.]:
  var a=[]
  if clear>.0:a=[clear*.5,clear,clear+.32]
  var start=clear+.32 if clear>.0 else .0
  for i in range(1,10):a.append(lerpf(start,half,i/9.))
  for i in range(1,5):a.append(lerpf(half,span,i/4.))
  if sign0<0.:
   a.reverse()
   for u in a:result.append(-u)
   result.append(.0)
  else:result.append_array(a)
 return result

func eave(a,b,s):
 var p=point(width(a)*s,a)
 var q=point(width(b)*s,b)
 var prior=.0
 for band in [[WHITE,depth*.59],[DARK,depth*.73],[LAMP,depth*.81],[BRASS,depth]]:
  var next=band[1]
  ribbon(p-Vector3.UP*prior,p-Vector3.UP*next,q-Vector3.UP*next,q-Vector3.UP*prior,band[0],prior,a,next,b)
  prior=next

func segment(a,b):
 var front=stations(a)
 var rear=stations(b)
 for i in front.size()-1:
  var u=front[i]
  var v=front[i+1]
  var p=point(u,a)
  var q=point(v,a)
  var r=point(rear[i+1],b)
  var k=point(rear[i],b)
  var mid=absf(u+v)*.5
  var clear=extent(a)
  var glazing=mid<clear
  var frame=mid>clear and mid<clear+.32 and clear>.0
  var underside=DAY if glazing else BRASS if frame else OAK
  if style==PORCH and mid<5.:underside=WHITE
  if indoor and not glazing and not frame and mid<half*.79:underside=WHITE
  var drop=Vector3.UP*depth
  if not indoor:
   ribbon(p,q,r,k,SKY if glazing else BRASS if frame else METAL,u,a,v,b)
  if indoor or style==PORCH or mid>=half-.1 or absf(a)>length0-11.:
   ribbon(p-drop,q-drop,r-drop,k-drop,underside,u,a,v,b)
  if not indoor:
   for s in [-1.,1.]:
    if (s<0. and a> -length0+.01) or (s>0. and b<length0-.01):continue
    var pt=p if s<0 else k
    var end=q if s<0 else r
    ribbon(pt,end,end-drop,pt-drop,WHITE,u,.0,v,depth)
 for s in [-1.,1.]:
  eave(a,b,s)
  if style==PORCH:continue
  var v=half*s
  var p=point(v,a,depth)
  var q=point(v,b,depth)
  # Inside glazing already covers the lower portion, down to departures.
  var low=base if indoor else 27.3 if style==HALL else -.04
  ribbon(Vector3(v,low,a),Vector3(v,low,b),q,p,GLAZE,a,low,b,q.y)
  if not indoor:
   var inner=Vector3(s*.46,-.13,0.)
   ribbon(p,p+inner,q+inner,q,BRASS,a,.0,b,1.)
   ribbon(p+inner,p+inner-Vector3.UP*.14,q+inner-Vector3.UP*.14,q+inner,LAMP,a,.0,b,1.)

func cap(t):
 var u0=-half
 for j in range(1,25):
  var u1=lerpf(-half,half,j/24.)
  var hi=point(u1,t,depth)
  var to=point(u0,t,depth)
  var low=base if indoor else 27.3 if style==HALL else -.02
  ribbon(Vector3(u0,low,t),Vector3(u1,low,t),hi,to,GLAZE,u0,low,u1,hi.y)
  u0=u1

func dimensions(kind,span,run,repeat0,inside):
 half=span
 length0=run
 style=kind
 pitch=repeat0
 indoor=inside
 base=8.38 if style==LINK else 9.98 if half<19.3 else 10.38
 depth=[.91,.68,.24,1.14][kind]

func surface_packet():
 var kind=style
 var run=length0
 var count=ceili(run*2./(2.6 if kind==PORCH else 3.25))
 var prev=-run
 for i in range(1,count+1):
  var next=lerpf(-run,run,float(i)/count)
  segment(prev,next)
  prev=next
 if style!=PORCH and style!=LINK:
  cap(run)
  cap(-run)
 return arrays_for_roof()

func skin(w,at,kind,span,run,repeat0,inside=false,yaw=.0):
 site=Transform3D(Basis(Vector3.UP,yaw),at)
 dimensions(kind,span,run,repeat0,inside)
 var key=[kind,span,run,repeat0,inside]
 if not templates.has(key):templates[key]=surface_packet()
 if style==PIER or style==LINK:
  if indoor:soffit(w)
  else:facade(w)
 publish(w,["Pier","Galleria","Canopy","HeadHouse"][kind]+"Shell",templates[key])

func facade(w):
 var pier=style==PIER
 var n=roundi(length0*2./13.)
 var step=length0*2./n
 for s in [-1.,1.]:
  var v=s*half
  for y in [1.15,5.52,7.38]:
   var p=site*Vector3(v+s*.16,y,0.)
   w.box(p,Vector3(.46,.14,length0*2.),"b7cfd0",w.METAL,site.basis.get_euler().y)
  var sill=site*Vector3(v+.47*s,.05,0.)
  w.box(sill,Vector3(1.12,.49,length0*2.),"eff0e6",w.PANEL,site.basis.get_euler().y)
  if not pier and s>0.:
   w.box(site*Vector3(0.,-.36,.0),Vector3(2.*half+.6,.69,length0*2.),"45616b",w.METAL,PI*.5)
  for j in n:
   var a=-length0+step*(j+.5)
   var post0=site*Vector3(v+s*.27,.15,a)
   var junction=post0+Vector3.UP*3.3
   var exterior=2.68+crest(a)*1.11
   for k in [-1.,1.]:
    var line=point(v+s*exterior,a+k*step*.456,depth-.06)
    w.beam(junction,site*line,.47,.49,"fff1d8",w.PANEL)
    var bar=point(v+s*.17,a+k*step*.25,depth)
    w.beam(site*Vector3(v+s*.17,.02,bar.z),site*bar,.139,.107,"c2d2d1",w.METAL)
   w.post(post0+Vector3.UP*1.68,.272,3.36,"c5c8c2")
   w.post(junction,.32,.35,"b68041")
   if not pier:continue
   # Service level lies behind the edge beam. Recessed, louvred loading bays.
   var bay=Vector3(v-s*.55,-4.31,a)
   w.box(site*bay,Vector3(1.05,8.43,step-.08),"344959",w.METAL)
   for h in [-7.45,-6.94,-6.43,-5.92,-5.41,-4.9,-4.39,-3.88,-3.37]:
    w.box(site*Vector3(v+.03*s,h,a),Vector3(.17,.218,step-1.14),"607479",w.METAL)
   w.strip(site*Vector3(v+.16*s,-2.97,a),Vector3(.15,.087,step-2.),"ffcf85",1.55)
   if absf(a)>12.:
    var foot=site*Vector3(v+.52*s,-8.58,a)
    w.post(foot+Vector3.UP*4.36,.45,8.72,"b3bdbc")
    w.post(foot+Vector3.UP*.78,.56,1.56,"e6a942")
    for y in [.33,.98]:w.post(foot+Vector3.UP*y,.576,.25,"33414a")
 if pier:
  for s in [-1.,1.]:
   var end=s*length0
   var n0=site*Vector3(.0,-4.36,end-s*.24)
   w.box(n0,Vector3(2.*half,8.65,.42),"3b5159",w.METAL)
   for j in range(-5,6):
    var x=j*3.58
    var k=site*Vector3(x,-8.58,end+s*.18)
    w.beam(k,site*point(x,end+s*.18,depth),.22,.21,"e5e4d8",w.METAL)
   var yaw=.0 if s>.0 else PI
   var p=site*Vector3(.0,4.,end+s*.45)
   w.text3("T2",p,5.27,"ffedbc",yaw,13.)
   w.text3("H O N G   K O N G",p-Vector3.UP*2.84,.71,"e6f1ee",yaw,14.)

func soffit(w):
 var n=roundi(length0*2./13.)
 var step=length0*2./n
 for j in n:
  var t=-length0+step*(j+.5)
  for s in [-1.,1.]:
   var head=Vector3((half-1.05)*s,5.7,t)
   var foot=Vector3(head.x,0.,t)
   var link=style==LINK
   if not link or absf(t)>4.:
    w.rod(site*foot,site*head,.183,"405969")
    w.post(site*foot+Vector3.UP*.51,.32,1.02,"bb854d")
    for sign0 in [-1.,1.]:
     var to=point((half-3.21)*s,t+sign0*step*.35,depth)
     w.rod(site*head,site*to,.144,"be844f",w.WOOD)
   var prior=point(.0,t,depth+.123)
   for m in range(1,13):
    var now=point(s*m*half/12.,t,depth+.123)
    w.beam(site*prior,site*now,.347,.39,"a46836",w.WOOD)
    if m>=3:w.beam(site*(prior-Vector3.UP*.21),site*(now-Vector3.UP*.21),.089,.048,"ffdd9d",w.PANEL,1.51)
    prior=now
 for s in [-1.,1.]:
  var prior=point(s*extent(-length0),-length0,depth+.376)
  for j in range(1,n*5+1):
   var t=-length0+j*step*.2
   var now=point(s*extent(t),t,depth+.376)
   w.beam(site*prior,site*now,.18,.251,"aa7a41",w.METAL)
   w.beam(site*(prior-Vector3.UP*.136),site*(now-Vector3.UP*.136),.11,.044,"ffecbd",w.PANEL,2.18)
   prior=now

func entrance(w):
 # The public forecourt is below an operating transfer deck at +7.11 m.
 # Stay below its underside and preserve both vehicle and pedestrian clearances.
 var z=25.93
 skin(w,Vector3(-352.9,.0,z),PORCH,14.74,107.,68.)
 var pale="f0e4cd"
 var bronze="965e35"
 var dark="123441"
 for j in range(-6,7):
  var t=j*16.
  var p=Vector3(-365.99,0.,z+t)
  if abs(j)>1:
   w.post(p+Vector3.UP*1.91,.21,3.82,pale)
   w.post(p+Vector3.UP*.49,.29,.98,bronze)
   for k in [-1.,1.]:
    var end=Vector3(-362.4,6.32,p.z+k*4.82)
    w.beam(p+Vector3.UP*3.17,end,.262,.31,pale,w.PANEL)
   w.field.equipment(w.field.apron_objects,Transform3D(Basis.IDENTITY,p),Vector3(.52,3.7,.52))
  for j0 in range(-2,3):
   var a=t+j0*3.2
   var prior=site*point(-14.74,a,depth+.122)
   for i in range(1,11):
    var x=lerpf(-14.74,14.74,i*.1)
    var next=site*point(x,a,depth+.122)
    if absf(x)>4.5 or x< -2.6:w.beam(prior,next,.112,.247,bronze,w.WOOD)
    if j0==0:w.beam(prior-Vector3.UP*.14,next-Vector3.UP*.14,.129,.042,"ffe5ad",w.PANEL,2.21)
    prior=next
 for s in [-1.,1.]:
  for x in [-363.7,-360.6,-348.1,-342.2]:
   w.strip(Vector3(x,5.77,z+s*53.4),Vector3(.129,.062,106.7),"ffeecc",1.73)
  var foot=Vector3(-364.86,.0,z+10.78*s)
  var fork=foot+Vector3.UP*2.58
  w.post(foot+Vector3.UP*1.34,.34,2.68,pale)
  w.post(foot+Vector3.UP*.33,.434,.66,bronze)
  w.field.equipment(w.field.apron_objects,Transform3D(Basis.IDENTITY,foot),Vector3(.88,2.76,.88))
  for k in [-1.,1.]:
   var q=Vector3(-361.68,6.51,foot.z+k*4.52)
   w.beam(fork,q,.49,.486,pale,w.PANEL)
   w.beam(fork+Vector3.RIGHT*.235,q+Vector3.RIGHT*.235,.094,.074,"ffde96",w.PANEL,1.16)
  for i in range(1,7):
   var p=Vector3(-367.05,3.07,z+s*(8.04+i*.516))
   w.box(p,Vector3(1.39,6.14,.21),"b47b44",w.WOOD,PI*.11*s)
  for i in range(3):
   var p=Vector3(-365.6,.0,z+s*(5.47+1.26*i))
   w.post(p+Vector3.UP*.51,.116,1.02,"849a9e")
   w.post(p+Vector3.UP*.88,.12,.117,"ffe3a1",w.PANEL,1.46)
  for k in range(1,6):
   var p=Vector3(-366.49,.0,z+s*(6.3+16.*k))
   w.box(p+Vector3.UP*.245,Vector3(1.74,.49,7.4),"766456",w.PANEL)
   w.box(p+Vector3.UP*.51,Vector3(1.81,.093,7.46),"b78150",w.WOOD)
   w.strip(p+Vector3(.907,.476,.0),Vector3(.045,.051,7.44),"ffc887",1.18)
   w.field.equipment(w.field.apron_objects,Transform3D(Basis.IDENTITY,p),Vector3(1.68,.55,7.4))
   for n in [-2,-1,0,1,2]:
    var base0=p+Vector3(0.,.55,n*1.35)
    for m in 9:
     var b=Basis(Vector3.UP,m*2.4+n)
     w.beam(base0,base0+b*Vector3(.44,.94-.063*m,.16),.166,.084,"56805a" if m%3 else "93a657",w.PANEL)
 var wall=Vector3(-366.86,4.5,z)
 w.box(wall,Vector3(1.34,3.01,16.04),dark,w.METAL)
 w.text3("T2",wall+Vector3(.695,-.02,5.31),2.552,"ffd486",PI*.5,4.81)
 w.text3("二 號 客 運 大 樓",wall+Vector3(.703,.484,-2.66),1.09,"fffae8",PI*.5,8.94)
 w.text3("T E R M I N A L    2",wall+Vector3(.707,-.662,-2.65),.545,"f7cc89",PI*.5,8.81)
 w.strip(wall+Vector3(.692,.0,2.49),Vector3(.054,2.13,.034),"f1b360",1.42)
 w.box(wall+Vector3(1.43,-1.51,.0),Vector3(3.48,.158,16.9),bronze,w.WOOD)
 w.strip(wall+Vector3(3.192,-1.54,.0),Vector3(.067,.118,16.92),"ffdea0",1.52)
 for j in range(-5,6):
  if abs(j)<2:continue
  var p=Vector3(-366.82,1.47,z+1.46*j)
  w.box(p,Vector3(.85,2.94,1.448),"43687a",w.METAL)
  w.box(p+Vector3(.467,.0,.683),Vector3(.139,2.94,.069),"bcb6a2",w.METAL)
  w.strip(p+Vector3(.44,-.41,.0),Vector3(.048,.096,1.436),"afdddd",.68)
 for s in [-1.,1.]:
  w.strip(Vector3(-366.27,1.5,z+s*2.174),Vector3(.079,3.,.121),"f7d38d",1.74)
  for t in [-78.,-46.,-16.,.0,16.,46.,78.]:
   var lamp=w.lamp(Vector3(-361.2+4.35*s,4.46,z+t),"ffe8c9",2.68,12.4)
   lamp.distance_fade_enabled=true
   lamp.distance_fade_begin=64.
   lamp.distance_fade_length=39.
 # Concentric, suspended luminous rings mark the crossing and entrance.
 for x in [-359.,-348.]:
  for r in [2.96,3.4,3.94]:
   var a=Vector3(x+r,5.39,z)
   for j in range(1,49):
    var b=Vector3(x+r*cos(TAU*j/48.),5.39,z+r*1.28*sin(TAU*j/48.))
    w.beam(a,b,.149,.204,bronze,w.METAL)
    w.beam(a-Vector3.UP*.119,b-Vector3.UP*.119,.102,.05,"ffedbf",w.PANEL,2.18)
    if j%12==0:w.post(b+Vector3.UP*.55,.027,1.1,"6c5c4d")
    a=b

# Match the actual soffit above signs and suspended gate lights.
static func anchor(x,z):
 var roof=load("res://scripts/hkia_t1/t2_envelope.gd").new()
 roof.style=PIER
 roof.half=19.
 roof.pitch=104.
 var u=x-(2550. if x<2800. else 3050.)
 var t=z
 var dz=.91
 if x<0.:
  roof.half=19.5
  roof.pitch=85.
  u=x+296.5
  t=z-236.
 elif absf(x-2800.)<231.:
  roof.style=LINK
  roof.half=12.
  roof.pitch=86.
  u=-z
  t=x-2800.
  dz=.68
 return roof.height(u,t)-dz+.054

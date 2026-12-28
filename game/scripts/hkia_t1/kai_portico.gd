extends RefCounted
# Passenger elevation. All vertices use runway-local metres.
const IVORY=0
const ALLOY=1
const LINING=2
const LIGHT=3
const SHADE=4
const COPPER=5
const GLAZING=6
var pieces=[]
var k

func build(site):
 k=site
 for i in 7:
  var surface=SurfaceTool.new()
  surface.begin(Mesh.PRIMITIVE_TRIANGLES)
  pieces.append(surface)
 front()
 walk()
 sculpture()
 for i in pieces.size():
  var mesh=pieces[i]
  mesh.generate_normals()
  mesh.index()
  var node=MeshInstance3D.new()
  node.mesh=mesh.commit()
  node.name="KaiFront"+str(i)
  node.transform=Transform3D(k.AXES,k.THR)
  node.layers=2
  var paint=StandardMaterial3D.new()
  paint.cull_mode=BaseMaterial3D.CULL_DISABLED
  paint.albedo_color=Color(["e0e3df","93a4ae","b78254","fff0c6","1f3947","c99454","47869c"][i])
  paint.roughness=[.37,.32,.53,.6,.36,.23,.14][i]
  paint.metallic=[.19,.7,.09,.0,.38,.77,.12][i]
  if i==LIGHT:
   paint.emission_enabled=true
   paint.emission=Color("ffe6ac")
   paint.emission_energy_multiplier=1.63
   node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  elif i==GLAZING:
   paint.albedo_color.a=.28
   paint.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
   node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  elif i in [IVORY,COPPER,ALLOY]:
   paint.clearcoat_enabled=true
   paint.clearcoat=.42
   paint.clearcoat_roughness=.28
  node.material_override=paint
  k.add_child(node)

func quad(id,a,b,c,d):
 var st=pieces[id]
 for p in [a,b,c,a,c,d]:st.add_vertex(p)

func beam(id,a,b,wa,wb=-1.,depth=.0):
 var axis=(b-a).normalized()
 var right=axis.cross(Vector3.BACK)
 if right.length_squared()<.01:right=axis.cross(Vector3.RIGHT)
 right=right.normalized()
 var up=axis.cross(right).normalized()
 if wb<.0:wb=wa
 var u=right*wa*.5
 var v=right*wb*.5
 var h=up*(depth if depth>.0 else wa)*.5
 quad(id,a-u+h,b-v+h,b+v+h,a+u+h)
 quad(id,a+u-h,b+v-h,b-v-h,a-u-h)
 quad(id,a+u+h,b+v+h,b+v-h,a+u-h)
 quad(id,a-u-h,b-v-h,b-v+h,a-u+h)
 quad(id,b-v+h,b-v-h,b+v-h,b+v+h)
 quad(id,a-u-h,a-u+h,a+u+h,a+u-h)

func front():
 # Replace the opaque street wall with a double-height glazed lobby.
 # Mullions stop at the two 26 m clear openings.
 for j in 100:
  var x=100.+j*2.
  var open=absf(x+1.-180.)<=13. or absf(x+1.-220.)<=13.
  var low=7.4 if open else .0
  var end0=25.-.047*pow(fposmod(x,20.)-10.,2)
  var end1=25.-.047*pow(fposmod(x+2.,20.)-10.,2)
  quad(GLAZING,Vector3(x,low,-496.),Vector3(x,end0,-496.),Vector3(x+2.,end1,-496.),Vector3(x+2.,low,-496.))
  var a=Vector3(x,low,-496.09)
  beam(ALLOY,a,Vector3(x,end0,-496.09),.105,.105,.24)
  if not open and j%2==0:
   beam(SHADE,a,Vector3(x,10.,-496.09),.145,.145,.48)
  for level in [2.82,5.24,7.48,10.3,13.1,16.,18.85]:
   if level>=low:beam(ALLOY,Vector3(x,level,-496.12),Vector3(x+2.,level,-496.12),.083,.083,.156)
 # The wings have a deep sun screen with a varying pitch. It returns over
 # the existing service wall, leaving its northern glazing and gates intact.
 for side in [-1.,1.]:
  var root_x=100. if side<0. else 300.
  var span=382 if side<0. else 91
  var prior=Vector3.ZERO
  for i in range(span+1):
   var x=root_x+side*i
   var edge=18.6+2.6*sin(i*.046+.5)+.95*cos(i*.11)
   var lip=Vector3(x,edge,-500.7-2.5*cos(i*.049))
   if i>0:
    quad(IVORY,prior,lip,Vector3(x,17.53,-484.),Vector3(x-side,17.53,-484.))
    beam(IVORY,prior,lip,.47,.47,.85)
    beam(LIGHT,prior+Vector3.DOWN*.28,lip+Vector3.DOWN*.28,.083,.083,.32)
   prior=lip
   if i%2==0:
    var foot=Vector3(x,.05,-496.64)
    var top=Vector3(x+.55*sin(i*.08),edge-.21,-498.23)
    beam(ALLOY if i%8 else LINING,foot,top,.24,.44,1.32)
   if i%22==0:
    beam(SHADE,Vector3(x,1.28,-497.),Vector3(x+side*minf(21.94,span-i+.01),1.28,-497.),2.54,2.54,.33)
 for x in [180.,220.]:
  for side in [-1.,1.]:
   var p=Vector3(x+side*12.96,0.,-497.)
   beam(LINING,p,p+Vector3.UP*7.46,.71,.71,2.3)
   beam(LIGHT,p+Vector3.FORWARD*1.18,p+Vector3(0.,7.31,-1.18),.068)
  k.signs.pendant(k,x,5.16,-502.6,"check",10.8,"exit",13.3)

# A lifted central eave with two low points over the support lines. The
# same spline drives fascia, timber battens, lighting and branching piers.
func point(x,t):
 var a=(x-200.)/122.
 var rise=exp(-a*a*7.9)
 var reach=18.+16.*rise+6.*a*a
 var z=-492.-t*reach
 var y=14.96+3.7*a*a+3.*rise+(.9+5.5*rise+2.8*a*a)*t*t-2.18*sin(PI*t)
 return Vector3(x,y,z)

func walk():
 var down=Vector3.DOWN
 for i in 122:
  var x=78.+i*2.
  var s=point(x,1.)
  var e=point(x+2.,1.)
  quad(IVORY,s,e,e+down*.83,s+down*.83)
  quad(ALLOY,s+down*.83,e+down*.83,e+down*1.12,s+down*1.12)
  quad(LIGHT,s+down*.88+Vector3.FORWARD*.025,e+down*.88+Vector3.FORWARD*.025,e+down*.98+Vector3.FORWARD*.025,s+down*.98+Vector3.FORWARD*.025)
  for j in 16:
   var t=j/16.
   var a=point(x,t)
   var b=point(x+2.,t)
   var c=point(x+2.,t+.0625)
   var d=point(x,t+.0625)
   quad(IVORY,a,b,c,d)
   quad(LINING,d+down*1.08,c+down*1.08,b+down*1.08,a+down*1.08)
   if i in [0,121]:
    var p=a if i==0 else b
    var q=d if i==0 else c
    quad(IVORY,p,q,q+down*1.08,p+down*1.08)
   if i%5==0:
    beam(IVORY,a+down*1.21,d+down*1.21,.185,.185,.48)
   if j in [3,9,14]:
    beam(LIGHT,a+down*1.12,b+down*1.12,.088,.088,.151)
   else:
    beam(SHADE,a+down*1.09,b+down*1.09,.082,.082,.06)
 for x in [98.,128.,158.,200.,242.,272.,302.]:
  var stem=Vector3(x,5.6,-507.3)
  k.solid_bar(x,1.18,-507.3,1.05,2.42,1.05,"54646d")
  beam(IVORY,Vector3(x,1.21,-507.3),stem,1.03,1.31,1.14)
  for side in [-1.,1.]:
   for t in [.34,.86]:
    beam(IVORY,stem,point(x+side*10.,t)+down*.89,.82,.37,.56)
   beam(ALLOY,stem,point(x+side*3.,.66)+down*.91,.36,.25,.31)
func feather(t,lane,side):
 var r=1.17+.97*lane+3.72*sin(PI*t*.76)
 var angle=t*2.8+.74+TAU*lane/3.
 var wing=.15+(1.35+.17*lane)*sin(PI*t)
 var offset=Vector3(cos(angle),.0,sin(angle))*r
 var width=Vector3(-sin(angle),.41+.51*t,cos(angle))
 return offset+width*wing*side+Vector3.UP*(.22+(8.4+1.74*lane)*t+.84*sin(PI*t*1.4))

func sculpture():
 var level=k.floor_at(Vector2(200.,-599.))-k.THR.y
 var origin=Vector3(200.,level,-599.)
 var collision=CollisionShape3D.new()
 var cylinder=CylinderShape3D.new()
 cylinder.radius=3.96
 cylinder.height=1.24
 collision.shape=cylinder
 collision.position=k.at(200.,level+.52,-599.)
 k.scene_body.add_child(collision)
 for j in 80:
  var a=TAU*j/80.
  var b=TAU*(j+1)/80.
  var da=Vector3(cos(a),0.,sin(a))
  var db=Vector3(cos(b),0.,sin(b))
  for band in [[-.17,.25,3.98,SHADE],[.25,.32,3.96,LIGHT],[.32,.52,4.04,ALLOY]]:
   var pa=origin+da*band[2]
   var pb=origin+db*band[2]
   quad(band[3],pa+Vector3.UP*band[0],pb+Vector3.UP*band[0],pb+Vector3.UP*band[1],pa+Vector3.UP*band[1])
  var top=origin+Vector3.UP*.52
  quad(SHADE,top,top+da*4.04,top+db*4.04,top+db*.03)
  for n in 3:
   var p=origin+feather(j/80.,n,-1.)
   var q=origin+feather(j/80.,n,1.)
   var r=origin+feather((j+1)/80.,n,1.)
   var s=origin+feather((j+1)/80.,n,-1.)
   var ridge=Vector3(.0,.42*sin(PI*j/80.),.0)
   var m=(p+q)*.5+ridge
   var v=(r+s)*.5+Vector3(.0,.42*sin(PI*(j+1)/80.),.0)
   quad(COPPER,p,m,v,s)
   quad(IVORY,m,q,r,v)
   beam(COPPER,q,r,.077)
   beam(LIGHT,p,s,.046)

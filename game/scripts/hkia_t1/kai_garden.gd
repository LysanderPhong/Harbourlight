extends RefCounted

# All positions are measured in the same ramp frame as Kai.floor_at().
# The two 12 m through corridors and their kerb crossings remain continuous.
const ART=Vector2(200.,-599.)
const LAWN=0
const STONE=1
const PETAL=2
var k
var r=RandomNumberGenerator.new()
var grade
var groups={}
var st=[]
var canopy=[]

func build(site):
 k=site
 r.seed=376451
 grade=k.AXES*Basis(Vector3.RIGHT,-atan2(k.THR.y-.14,124.))
 for i in 3:
  var b=SurfaceTool.new()
  b.begin(Mesh.PRIMITIVE_TRIANGLES)
  st.append(b)
 # Winding garden walks form in the negative space between the lawns.
 for side in [-1.,1.]:
  var phase=1.4 if side>0. else .0
  for edge in [0,1]:
   var cuts=[-684.,-648.,-607.,-565.] if edge==0 else [-684.,-637.,-590.,-565.]
   if side>0.:cuts=[-684.,-656.,-614.,-565.] if edge==0 else [-684.,-634.,-595.,-565.]
   for j in 3:
    var z0=cuts[j]+(1.9 if j>0 else .1)
    var z1=cuts[j+1]-(1.9 if j<2 else .0)
    meadow(side,edge,z0,z1,phase)
 for row in [[-683.,-651.],[-647.,-610.],[-588.,-566.]]:
  meadow(0.,2,row[0],row[1],3.5)
 plaza()
 terraces()
 for s in [180.,220.]:
  for side in [-1.,1.]:
   var x=s+side*6.2
   along(x,-624.,.016,.34,.026,123.9,"a49b86")
   along(x-side*.27,-624.,.02,.074,.02,123.9,"54646d")
   for i in 6:
    var z=-677.+i*20.8+(7.6 if side>0. else .0)
    lantern(x+side*.52,z)
    if i<5:seat(x+side*.43,z+3.6,side)
  # Keep a tactile route to each zebra crossing, with warning pavers at the kerb.
  for d in [-.109,.0,.109]:along(s-2.33+d,-624.3,.018,.062,.018,121.85,"bb9e62")
  for end in [-684.9,-563.1]:
   for n in 3:along(s,end+n*.132,.023,5.72,.023,.073,"bb9e62")
 # Low flower islands along the bus refuge, kept clear of all stands.
 for s in [96.,111.,126.,141.,156.,201.,246.,261.,276.,291.,306.]:
  for a in range(-4,5):
   scatter("shrub",Vector2(s+a*1.09,-559.+r.randf_range(-.54,.54)),.59,r.randf_range(.53,.8))
 finish()
 k.set_meta("garden_trees",canopy.size())

func pos(q,h):
 return k.at(q.x,k.floor_at(q)-k.THR.y+h,q.y)

func along(x,z,h,w,t,l,ink):
 k.box(pos(Vector2(x,z),h),Vector3(w,t,l),ink,grade)

func hit(p,b,size):
 var c=CollisionShape3D.new()
 c.shape=BoxShape3D.new()
 c.shape.size=size
 c.transform=Transform3D(b,p)
 k.scene_body.add_child(c)

func seat(x,z,side):
 # A shadow gap separates the cantilevered teak slats and granite legs.
 for dz in [-.92,.92]:
  along(x,z+dz,.194,.54,.39,.25,"858685")
  along(x,z+dz,.38,.69,.064,.15,"284050")
  along(x+.307*side,z+dz,.605,.065,.71,.072,"284050")
 for i in 6:
  along(x+(i-2.5)*.111,z,.444,.098,.072,2.76,"aa7047" if i%2 else "be8958")
 for i in 3:
  along(x+.25*side,z,.635+i*.132,.084,.113,2.75,"aa7047" if i==0 else "be8958")
 hit(pos(Vector2(x,z),.292),grade,Vector3(.65,.585,2.73))

func lantern(x,z):
 var q=Vector2(x,z)
 k.bar(x,k.floor_at(q)-k.THR.y+1.87,z,.096,3.8,.096,"284050")
 k.bar(x,k.floor_at(q)-k.THR.y+.21,z,.195,.43,.195,"54646d")
 along(x,z,3.82,.42,.092,.76,"284050")
 along(x,z,3.752,.36,.045,.705,"fff2c2")
 hit(pos(q,1.7),k.AXES,Vector3(.143,3.45,.143))

func scatter(name,q,h,scale):
 if not groups.has(name):groups[name]=[]
 var basis=Basis(Vector3.UP,r.randf_range(-PI,PI)).scaled(Vector3(scale,scale*r.randf_range(.88,1.09),scale))
 groups[name].append(Transform3D(basis,pos(q,h)))

func tree(q):
 for old in canopy:
  if q.distance_squared_to(old)<29.:return
 canopy.append(q)
 var key="plane1" if r.randf()>.58 else "plane0"
 var size=r.randf_range(.74,1.25)
 scatter(key,q,.023,size)
 hit(pos(q,1.44),k.AXES,Vector3(.33*size,2.96,.33*size))

func section(side,edge,z0,z1,phase,v):
 var z=lerpf(z0,z1,v)
 var path=54.+4.78*sin(z*.119+phase)+2.13*sin(z*.235-phase)
 var left=29.1 if edge==0 else path+2.27
 var right=path-2.27 if edge==0 else 78.83
 var center=200.+side*(left+right)*.5
 if edge==2:
  center=200.+.46*sin(z*.223)
  left=-10.78
  right=10.78
 var tip=clampf(minf(v,1.-v)*5.3,.0,1.)
 var taper=sqrt(maxf(.0,1.-pow(1.-tip,2.)))
 var width=(right-left)*.5*taper*(.955+.043*sin(phase+v*6.3+edge*2.))
 return Vector3(center,z,width)

func point(c,t):
 return Vector2(c.x+c.z*t,c.y)

func meadow(side,edge,z0,z1,phase):
 var steps=ceili((z1-z0)*1.52)
 var pale=Color("cabfa9")
 var outline=Color("857960")
 for j in steps:
  var a=section(side,edge,z0,z1,phase,float(j)/steps)
  var b=section(side,edge,z0,z1,phase,float(j+1)/steps)
  # The lawn rises only slightly from its flush outer stone edging.
  slab(LAWN,pos(point(a,-1.),.054),pos(point(a,1.),.054),pos(point(b,1.),.054),pos(point(b,-1.),.054),Color.WHITE)
  for s in [-1.,1.]:
   var outside=point(a,s)
   var next=point(b,s)
   var t=point(a,s*.975)
   var u=point(b,s*.975)
   slab(STONE,pos(outside,.09),pos(t,.09),pos(u,.09),pos(next,.09),pale)
   slab(STONE,pos(outside,-.025),pos(outside,.09),pos(next,.09),pos(next,-.025),outline)
 var inner=-1. if (edge==1 and side>0.) or (edge==0 and side<0.) else 1.
 # Flower drifts are concentrated at turns and taper out into open grass.
 for i in 3:
  var center=r.randf_range(.18,.82)
  var hue=[Color("e28c70"),Color("ecd388"),Color("dfb9d2"),Color("ebe5ce")][r.randi_range(0,3)]
  var toward=inner if i<2 else -inner
  for n in 9:
   var v=clampf(center+.028*(n-4),.07,.93)
   var c=section(side,edge,z0,z1,phase,v)
   var root=point(c,toward*r.randf_range(.65,.86))
   scatter("shrub",root,.033,r.randf_range(.31,.89))
   if n%2==0:flowers(point(c,toward*.915),hue)
 var n=ceili((z1-z0)/6.9)
 for i in n:
  var v=clampf((i+r.randf_range(.29,.83))/n,.12,.88)
  var c=section(side,edge,z0,z1,phase,v)
  var offset=r.randf_range(-.59,.59)
  if edge==2 and c.y> -626.:offset=(-.69 if i%2 else .69)
  var root=point(c,offset)
  if root.distance_to(ART)>13.5:tree(root)
  if i%2==1 and edge!=2:
   var other=point(c,-.655 if offset>=.0 else .655)
   tree(other)
   for j in 4:scatter("shrub",other+Vector2.from_angle(1.57*j)*1.2,.038,r.randf_range(.51,.8))

func flowers(q,hue):
 for j in 7:
  var off=Vector2(r.randf_range(-.23,.23),r.randf_range(-.52,.52))
  var root=pos(q+off,.058)
  var tip=root+Vector3(r.randf_range(-.065,.065),r.randf_range(.23,.56),r.randf_range(-.063,.063))
  var v=Vector3(.061,.0,.0).rotated(Vector3.UP,r.randf()*TAU)
  var w=v.rotated(Vector3.UP,PI*.5)
  tri(PETAL,root-v*.35,root+v*.35,tip,Color("688041"))
  var high=tip+Vector3.UP*.053
  for d in [v,w,-v,-w]:
   tri(PETAL,tip,high+d,high+d.rotated(Vector3.UP,PI*.5),hue)

func terraces():
 # Anchor the sloping promenades on both sides, returning to pavement
 # height at the MTR end. Seat walls and hedges follow the grade.
 for side in [-1.,1.]:
  var x=200.+side*79.68
  for j in 31:
   var z=-684.+j*4.
   var q=Vector2(x,z)
   var base=k.floor_at(q)
   k.bar(x,(base-1.)*.5-k.THR.y,z,.54,base+1.08,4.03,"858685")
   along(x,z,.31,.58,.63,4.01,"b8b8aa")
   along(x,z,.645,.64,.091,4.01,"d7d6cd")
   hit(pos(q,.31),grade,Vector3(.57,.65,4.))
   for n in 4:
    scatter("shrub",q+Vector2(-.1*side,n-1.5),.58,.81)
    var ground=Vector2(x+side*1.12,n-1.5+z)
    var stem=k.game.city.ground(pos(ground,0.).x,pos(ground,0.).z)
    scatter("shrub",ground,stem-base,1.22)
   if j%2==1:
    var verge=Vector2(x+side*(3.+1.7*sin(j)),z)
    var world=pos(verge,0.)
    var soil=k.game.city.ground(world.x,world.z)
    scatter("plane1",verge,soil-k.floor_at(verge)-.05,.84+.12*cos(j))
    hit(Vector3(world.x,soil+1.52,world.z),k.AXES,Vector3(.31,3.05,.31))
  for n in 9:
   var x0=x+side*(2.5+n*5.)
   var q=Vector2(x0,-561.73)
   k.solid_bar(x0,.26,q.y,5.,.61,.54,"b8b8aa")
   for j in 5:scatter("shrub",q+Vector2(-2.+j,.0),.61,.78)

func plaza():
 # The central artwork is placed by the terminal. Its apron follows the
 # ramp plane so there is no artificial step between it and the two walks.
 for j in 96:
  var a=Vector2.from_angle(TAU*j/96.)
  var b=Vector2.from_angle(TAU*(j+1)/96.)
  var tone=Color("d3cbb5") if (j/4)%2 else Color("d8d0bb")
  tri(STONE,pos(ART,.028),pos(ART+a*10.12,.028),pos(ART+b*10.12,.028),tone)
  for ring in [[8.34,8.43,"b19159"],[8.43,9.13,"365358"],[9.13,9.22,"b19159"],[9.92,10.14,"827e70"]]:
   slab(STONE,pos(ART+a*ring[0],.045),pos(ART+b*ring[0],.045),pos(ART+b*ring[1],.045),pos(ART+a*ring[1],.045),Color(ring[2]))
  if j%3==0:
   var q=ART+a*8.77
   along(q.x,q.y,.061,.158,.032,.158,"858685")
   along(q.x,q.y,.083,.086,.02,.086,"fff2c2")

func tri(id,a,b,c,color):
 var mesh=st[id]
 mesh.set_normal(Vector3.UP)
 mesh.set_color(color)
 mesh.add_vertex(a)
 if (b-a).cross(c-a).y>.0:
  mesh.add_vertex(c)
  mesh.add_vertex(b)
 else:
  mesh.add_vertex(b)
  mesh.add_vertex(c)

func slab(id,a,b,c,d,color):
 tri(id,a,b,c,color)
 tri(id,a,c,d,color)

func finish():
 for id in 3:
  var node=MeshInstance3D.new()
  node.layers=2
  node.mesh=st[id].commit()
  if id==LAWN:
   var turf=ShaderMaterial.new()
   turf.shader=preload("res://shaders/kai_grass.gdshader")
   turf.set_shader_parameter("field",k.bank.tex("aerial_grass_rock_diff.jpg"))
   turf.set_shader_parameter("weather",k.bank.tex("flow.png"))
   node.material_override=turf
  else:
   var mat=StandardMaterial3D.new()
   mat.vertex_color_use_as_albedo=true
   mat.cull_mode=BaseMaterial3D.CULL_DISABLED
   mat.roughness=.84
   node.material_override=mat
   node.visibility_range_end=99. if id==PETAL else 530.
   node.visibility_range_end_margin=17.
  node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  k.add_child(node)
 for key in groups:
  var list=groups[key]
  var m=MultiMesh.new()
  m.transform_format=MultiMesh.TRANSFORM_3D
  m.mesh=k.bank.model(key)
  m.instance_count=list.size()
  for j in list.size():m.set_instance_transform(j,list[j])
  var inst=MultiMeshInstance3D.new()
  inst.layers=2
  inst.multimesh=m
  inst.visibility_range_end=280. if key=="shrub" else 1250.
  inst.visibility_range_end_margin=35.
  k.add_child(inst)
  if key=="shrub":continue
  # Near trees use the high detail branches. Swap the entire copse as
  # one group, including its shadow, so the terminal stays cheap from air.
  var bounds=m.get_aabb().grow(.1)
  m.custom_aabb=bounds
  inst.visibility_range_end=195.
  inst.visibility_range_end_margin=0.
  var lod=MultiMesh.new()
  lod.transform_format=MultiMesh.TRANSFORM_3D
  lod.mesh=k.bank.model(key+"d")
  lod.instance_count=list.size()
  lod.custom_aabb=bounds
  for j in list.size():lod.set_instance_transform(j,list[j])
  var distant=MultiMeshInstance3D.new()
  distant.layers=2
  distant.multimesh=lod
  distant.visibility_range_begin=195.
  distant.visibility_range_end=1850.
  distant.visibility_range_end_margin=65.
  k.add_child(distant)

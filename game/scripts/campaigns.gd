extends RefCounted
const CBD=[0,1,2,4,7,11,12,20,22,23,25,28,29,36,37,38]
const SHOPS=[2,3,4,5,6,9,13,14,18,19,20,23,24,32,36,37,38]
const AIR=[7,8,9,21,26,27,34,35,39,0,1,3]
const LOCAL=[3,5,6,9,10,11,12,13,14,15,16,17,18,19,21,22,24,25,28,29,30,31,33,36,38]
static var cache={}
static func choose(p,extra=0):
 var id=hash(Vector3i(roundi(p.x),extra,roundi(p.z)))&0x7FFFFFFF
 var group=AIR if p.x< -21000. else SHOPS if p.x>530. and p.x<2912. and p.z>544. or p.z< -721. and p.z> -2460. and absf(p.x)<1290. else CBD if p.z>471. and p.z<1700. and absf(p.x+689.)<1457. else LOCAL
 return group[id%group.size()] if id%8!=1 else (id>>5)%40
static func panel(parent,at,yaw,w,h,idx,wrap=false):
 var mid=idx+(40 if wrap else 80 if parent.has_method("terminal_zone") else 120 if w<4.1 else 0)
 if not cache.has(mid):
  var quad=QuadMesh.new()
  quad.size=Vector2.ONE
  var mat=ShaderMaterial.new()
  mat.shader=preload("res://shaders/printed054.gdshader")
  var cols=2 if wrap else 4
  var rows=20 if wrap else 10
  var district=parent is Node3D and parent.has_method("terminal_zone")
  mat.set_shader_parameter("artwork",preload("res://art/hkwrap.png") if wrap else preload("res://art/hkpromos.png"))
  mat.set_shader_parameter("sky",preload("res://art/concourse_r.png") if district else preload("res://art/evening.jpg"))
  mat.set_shader_parameter("region",Vector4((idx%cols+.006)/cols,(floori(float(idx)/cols)+.016)/rows,.988/cols,.968/rows))
  mat.set_shader_parameter("vinyl",wrap)
  mat.set_shader_parameter("electronic",not wrap and (district or w>=4.1 or idx%4==1))
  mat.set_shader_parameter("indoor",district)
  mat.set_shader_parameter("sheltered",w<4.1)

  quad.material=mat
  cache[mid]=quad
 var screen=MeshInstance3D.new()
 screen.name="Campaign"+str(idx)
 screen.mesh=cache[mid]
 screen.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 screen.layers=2
 screen.visibility_range_end=97. if wrap else 194.
 parent.add_child(screen)
 screen.transform=Transform3D(Basis(Vector3.UP,yaw).scaled_local(Vector3(w,h,1.)),at)
 return screen
static func shelter(parent,p,yaw,n):
 panel(parent,p-n*.501+Vector3.UP*1.531,yaw,3.898,1.287,choose(p))
 var case0=MeshInstance3D.new()
 if not cache.has(-2):
  var box=BoxMesh.new()
  box.size=Vector3(3.981,1.385,.268)
  var rim=StandardMaterial3D.new()
  rim.albedo_color=Color("283038")
  rim.metallic=.48
  box.material=rim
  cache[-2]=box
 case0.mesh=cache[-2]
 parent.add_child(case0)
 case0.transform=Transform3D(Basis(Vector3.UP,yaw),p-n*.644+Vector3.UP*1.531)
 case0.layers=2
 case0.visibility_range_end=194.
 panel(parent,p-n*.789+Vector3.UP*1.531,yaw+PI,3.898,1.287,choose(p,8))
static func facade(parent,p,yaw,n,w,y):
 var t=panel(parent,p+n*.553+Vector3.UP*y,yaw,w,w*.3125,choose(p,23))
 var case0=MeshInstance3D.new()
 if not cache.has(-1):
  var box=BoxMesh.new()
  box.size=Vector3(1.011,1.036,.536)
  var housing=StandardMaterial3D.new()
  housing.albedo_color=Color("1a212c")
  housing.metallic=.44
  box.material=housing
  cache[-1]=box
 case0.mesh=cache[-1]
 case0.position=Vector3(.0,.0,-.287)
 case0.visibility_range_end=194.
 case0.layers=2
 t.add_child(case0)
static func wrap(parent,t,code):
 for side in [-1.,1.]:
  var x=1.098 if t==8 else 1.278
  panel(parent,Vector3(x*side,2.442 if t==8 else 2.365,.0),side*PI*.5,5.41 if t==8 else 6.14,.625 if t==8 else .683,posmod(absi(code)*13+(9 if side>0. else 5),40),true)

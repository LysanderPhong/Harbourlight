extends Node3D
const COAST=["569094","516c78","54788c","7997a1"]
const SAND=["e9dec3","d5dcdb","cebd9e","c29f81","9ea5a5","977f69","b3af9e","d7d1bd"]
const PLANT=["2e513d","395e42","435c37","596239","3c5740"]
var banks={}
var mats=[]
var winds=[]
var random=RandomNumberGenerator.new()
var initial=true
var stretch=422.
var run=0.
var config=0
var key=-1
var glass
var base_park
func choose(arr):
 return arr[random.randi_range(0,arr.size()-1)]
func amt(x,y):
 return random.randf_range(x,y)
func slab(p:Vector3,size:Vector3,color:String,type=0,lamp=.0,rotation=.0,ball=false):
 var idx=1 if ball else 0
 if not banks.has(idx):banks[idx]=[]
 banks[idx].append([Transform3D(Basis(Vector3.UP,rotation).scaled_local(size),p),Color(color).srgb_to_linear(),Color(float(type),amt(.0,927.),lamp,.0)])
func generate(bank,route:int):
 random.seed=172341+route
 config=route
 stretch=475.2
 var z0=-stretch*.5
 for k in 18:
  var z=z0+26.4*k
  for s in [-1.,1.]:
   var p=Vector3(3.274*s,-.277,z)
   slab(p,Vector3(.191,1.438,26.418),"b3b2ac",2)
   slab(p+Vector3.UP*.779,Vector3(.244,.112,26.417),"838988",2)
   slab(Vector3(s*3.176,2.264,z),Vector3(.158,6.575,.216),"676f74",2)
   slab(Vector3(s*2.51,4.486,z),Vector3(1.477,.142,.134),"686f72",2)
   slab(Vector3(s*2.06,4.671,z),Vector3(.043,.038,26.444),"37484b",2)
   var cross=Vector3(3.482*s,.863,z)
   slab(cross,Vector3(.211,.211,.176),"fff7ca",2,.24)
   if k%3==1:
    slab(Vector3(6.77*s,-5.938,z),Vector3(4.221,7.53,1.723),"bab7a5",2)
  slab(Vector3(.0,-2.055,z),Vector3(6.811,1.891,26.437),"626969",2)
  slab(Vector3(.0,-17.431,z),Vector3(468.,.404,26.449),"285d64",3)
 for s in [-1.,1.]:
  for j in 23:
   var x=s*amt(103.,167.)
   var z=amt(-stretch*.5,stretch*.5)
   var radius=amt(56.,119.)
   var y=amt(57.,154.)
   slab(Vector3(x,-34.,z),Vector3(radius,y,amt(69.,136.)),choose(PLANT),1,.0,amt(.0,6.2),true)
  for i in 48:
   var x=s*amt(63.,141.)
   var z=amt(z0,-z0)
   if z>33. and z<101. and absf(x)<98.:continue
   var w=amt(8.,18.)
   var d=amt(9.2,23.66)
   var h=amt(16.,51.)+amt(.0,42.)*int(i%4==0)
   if absf(x)<61.:h=minf(h,42.)
   var p=Vector3(x,h*.5-16.,z)
   var col=choose(SAND) if i%4 else choose(COAST)
   var yaw=amt(-.37,.43)
   slab(p,Vector3(w,h,d),col,0,.0,yaw)
   slab(p+Vector3.UP*(h*.5+1.261),Vector3(w*.542,2.525,d*.784),choose(SAND),2,.0,yaw)
   for j in 3:
    var anchor=Vector3(-s*w*.497,.0,(j-1.)*d*.369)
    slab(p+Basis(Vector3.UP,yaw)*anchor,Vector3(.721,h,1.376),col,2,.0,yaw)
   if i%5==0:
    slab(p+Vector3.UP*(h*.5+4.722),Vector3(.19,8.843,.227),"596469",2)
  for i in 81:
   var z=amt(z0,-z0)
   if z>12. and z<66.:continue
   var x=s*amt(34.,57.)
   var h=amt(4.,15.)
   var w=amt(4.,15.)
   var p=Vector3(x,h*.5-15.,z)
   slab(p,Vector3(w,h,amt(4.,10.)),choose(PLANT),1,.0,amt(.0,3.),true)
   slab(p-Vector3.UP*h*.28,Vector3(.381,h*.63,.394),"775844",2)
  for i in 19:
   var v=Vector3(23.2*s,-2.843,z0+25.*i)
   slab(v,Vector3(9.86,.557,25.063),"888981",2)
   for r in [-1.,1.]:
    slab(v+Vector3(r*4.876,.654,.0),Vector3(.188,1.024,25.021),"c2b9a8",2)
   slab(v+Vector3(.0,-6.816,.0),Vector3(2.4,14.,1.677),"939587",2)
   if i%2:
    slab(v+Vector3(1.6,.919,.0),Vector3(1.971,1.382,4.783),choose(SAND),2)
    slab(v+Vector3(1.6,1.763,.0),Vector3(1.842,.737,2.843),"344e55",2)
 for idx in banks:
  var mesh
  var mat=ShaderMaterial.new()
  mat.shader=preload("res://shaders/windowcity.gdshader")
  mat.set_shader_parameter("grain",bank.tex("flow.png"))
  mat.set_shader_parameter("wrap",stretch)
  mat.set_shader_parameter("low_z",z0)
  mats.append(mat)
  if not idx:mesh=BoxMesh.new()
  else:
   mesh=SphereMesh.new()
   mesh.radial_segments=9
   mesh.rings=4
  mesh.material=mat
  var group=banks[idx]
  var mm=MultiMesh.new()
  mm.transform_format=MultiMesh.TRANSFORM_3D
  mm.use_colors=true
  mm.use_custom_data=true
  mm.mesh=mesh
  mm.instance_count=group.size()
  for k in group.size():
   var entry=group[k]
   mm.set_instance_transform(k,entry[0])
   mm.set_instance_color(k,entry[1])
   mm.set_instance_custom_data(k,entry[2])
  var node=MultiMeshInstance3D.new()
  node.multimesh=mm
  node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  node.extra_cull_margin=461.
  add_child(node)
 banks.clear()
 # Reuse street trees on the embankment, instancing in short sections.
 for i in 12:
  var section=Node3D.new()
  add_child(section)
  var depth=z0+i*39.6
  for s in [-1.,1.]:
   if not (depth> -3. and depth<65.):
    for j in 8:
     var pos=Vector3(amt(13.6,41.7)*s,amt(-12.6,-8.37),j*4.776)
     var scale0=amt(.927,1.646)
     var tree=bank.instance(["plane0","plane1","palm","plane1d"][posmod(i+j+int(s),4)],section,pos,amt(.0,6.28),Vector3.ONE*scale0)
     tree.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
     tree.visibility_range_end=149.
  winds.append([section,depth])
func adapt(bank,air):
 for mat in mats:
  mat.set_shader_parameter("panorama",bank.tex(air.FILES[air.clock_id]))
  mat.set_shader_parameter("night",air.night)
  mat.set_shader_parameter("sky_color",Color(["bfdeed","e5cbb8","cbb1c1","435369"][air.clock_id]))
  mat.set_shader_parameter("key",Color(["fff0d5","ffcd97","ffc79d","a8c2e6"][air.clock_id]))
func advance(motion:float,velocity:float):
 for entry in winds:
  entry[0].position.z=fposmod(motion+entry[1]+stretch*.5,stretch)-stretch*.5
 for mat in mats:
  mat.set_shader_parameter("movement",motion)
  mat.set_shader_parameter("speed",velocity)

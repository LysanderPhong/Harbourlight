extends RefCounted

# Shared indexed surfaces in metres. Fold placement uses arc distance from
# the mattress edge, so the hanging fabric stays clear of the bed frame.
static var cache={}
const SHADER=preload("res://shaders/linen.gdshader")
static func surface_grid(cols:int,rows:int,points:PackedVector3Array):
 var normals=PackedVector3Array()
 var uv=PackedVector2Array()
 var indices=PackedInt32Array()
 for j in rows+1:
  for i in cols+1:
   var k=j*(cols+1)+i
   var a=points[k+int(i<cols)]-points[k-int(i>0)]
   var c=points[k+(cols+1)*int(j<rows)]-points[k-(cols+1)*int(j>0)]
   var n=c.cross(a).normalized()
   if rows==32 and (j<2 or j>30):n=Vector3.DOWN if j<2 else Vector3.UP
   normals.append(n if n.length_squared()>.01 else Vector3.UP)
   uv.append(Vector2(float(i)/cols,float(j)/rows))
   if i<cols and j<rows:indices.append_array(PackedInt32Array([k,k+1,k+cols+1,k+1,k+cols+2,k+cols+1]))
 var data=[]
 data.resize(Mesh.ARRAY_MAX)
 data[Mesh.ARRAY_VERTEX]=points
 data[Mesh.ARRAY_NORMAL]=normals
 data[Mesh.ARRAY_TEX_UV]=uv
 data[Mesh.ARRAY_INDEX]=indices
 var mesh=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
 return mesh

static func cloth(w:float):
 if cache.has(w):return cache[w]
 var pts=PackedVector3Array()
 for j in 97:
  var z=(float(j)/96.-.5)*(w+.715)
  for i in 89:
   var u=float(i)/88.
   var x=-.766+u*2.302
   var sx=maxf(.0,x-1.066)
   var sz=maxf(.0,absf(z)-w*.5+.046)
   var along=sin(20.*x+5.*z)+.46*sin(39.*x-7.*z+.42*cos(20.*z))
   var across=sin(22.*z+2.7*x)+.34*cos(56.*z+sin(x*8.))
   var drop=sqrt(sx*sx+sz*sz)
   var px=x-sx+.193*tanh(sx*9.)+.019*smoothstep(.0,.21,sx)*across
   var pz=z-signf(z)*(sz-.122*tanh(sz*11.)-.017*smoothstep(.0,.19,sz)*along)
   var fold=.048*exp(-pow(absf(u-.116)*30.,2.))+.061*(1.-smoothstep(.11,.147,u))
   var y=.784+fold-.404*drop*drop/(.164+drop)*2.55
   y+=.006*along+.007*across+.011*sin(9.*x-7.*z)+.012*cos(3.*z+sin(9.*x))
   y+=.014*smoothstep(.01,.16,drop)*along+.014*smoothstep(.61,.617,u)*(1.-smoothstep(.813,.824,u))
   pts.append(Vector3(px,y,pz))
 cache[w]=surface_grid(88,96,pts)
 return cache[w]

static func curve(t:float,f:float):
 return signf(t)*pow(absf(t),f)
static func cushion():
 if cache.has("soft"):return cache.soft
 var pts=PackedVector3Array()
 for j in 33:
  var v=(float(j)/32.-.5)*PI
  for i in 65:
   var u=TAU*i/64.
   var s=pow(maxf(0.,cos(v)),.48)
   var x=s*curve(cos(u),.395)
   var z=s*curve(sin(u),.395)
   var y=curve(sin(v),.69)
   var seam=exp(-absf(v)*17.)
   var pinch=.068*(1.+cos(u*17.+v*3.))*exp(-absf(v)*2.45)
   y*=1.-pinch-.07*exp(-8.*(x*x+z*z))
   pts.append(Vector3(x*(1.+.04*seam),y,z*(1.+.04*seam))*.5)
 cache.soft=surface_grid(64,32,pts)
 return cache.soft

static func drape():
 if cache.has("curtain"):return cache.curtain
 var p=PackedVector3Array()
 for j in 26:
  var v=j/25.
  for i in 81:
   var u=i/80.
   var wave=TAU*(u*6.+.041*sin(v*5.1+u*11.))
   p.append(Vector3((u-.5)*(1.22-.243*v),3.49*v+.04+.013*sin(wave),.084*cos(wave)+.019*cos(wave*2.)+.026*sin(v*4.+u*7.)))
 cache.curtain=surface_grid(80,25,p)
 return cache.curtain

static func add(host,mesh,p:Vector3,basis:Basis,colour:String,trim:String,mode:int):
 var node=MeshInstance3D.new()
 var mat=ShaderMaterial.new()
 mat.shader=SHADER
 mat.set_shader_parameter("cotton",Color(colour))
 mat.set_shader_parameter("border",Color(trim))
 mat.set_shader_parameter("style",mode)
 node.mesh=mesh
 node.material_override=mat
 node.layers=2
 node.transform=Transform3D(basis,p)
 host.add_child(node)
 return node
static func pillow(host,p:Vector3,sz:Vector3,angle:Basis,c:String,t:String):
 return add(host,cushion(),p,angle.scaled_local(sz),c,t,2)

static func dress(host,at:Vector3,w:float,tone:String):
 add(host,cloth(w),at,Basis.IDENTITY,"f1e9da",tone,1)
 for side in [-1.,1.]:
  var z=side*w*.237
  var rotation=Basis(Vector3.UP,side*.047)
  pillow(host,at+Vector3(-.94,.91,z),Vector3(.59,.304,w*.46),rotation*Basis(Vector3.BACK,-.952),"eee6d4","cec2af")
  pillow(host,at+Vector3(-.675,.941,z),Vector3(.517,.286,w*.433),rotation*Basis(Vector3.BACK,-.529),"fff6e7","dbcdba")
  pillow(host,at+Vector3(-.401,.975,z*.94),Vector3(.383,.219,minf(w*.329,.403)),rotation*Basis(Vector3.BACK,-1.068),tone,"b99865")

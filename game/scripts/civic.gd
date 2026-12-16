extends RefCounted
static func flags(parent,at,yaw):
 var stand=Node3D.new()
 stand.name="FlagCourt"
 parent.add_child(stand)
 stand.position=at
 stand.rotation.y=yaw
 var metal=StandardMaterial3D.new()
 metal.albedo_color=Color("c4c8cc")
 metal.metallic=.69
 metal.roughness=.244
 for i in 2:
  var high=9.6 if i==0 else 8.7
  var length=2.88 if i==0 else 2.4
  var x=1.13 if i==0 else -2.57
  for data in [[.074,high,high*.5],[.165,.72,.36],[.226,.108,.052],[.093,.138,high],[.108,.061,.755]]:
   var rod=MeshInstance3D.new()
   rod.mesh=CylinderMesh.new()
   rod.mesh.top_radius=data[0]*.84
   rod.mesh.bottom_radius=data[0]
   rod.mesh.height=data[1]
   rod.mesh.radial_segments=12
   rod.material_override=metal
   stand.add_child(rod)
   rod.position=Vector3(x,data[2],.0)
   rod.layers=2
  var footing=StaticBody3D.new()
  var collision=CollisionShape3D.new()
  collision.shape=CylinderShape3D.new()
  collision.shape.radius=.15
  collision.shape.height=high
  stand.add_child(footing)
  footing.add_child(collision)
  footing.position=Vector3(x,high*.5,.0)
  var flag=MeshInstance3D.new()
  var quad=PlaneMesh.new()
  quad.orientation=PlaneMesh.FACE_Z
  quad.size=Vector2(length,length*2./3.)
  quad.subdivide_width=68
  quad.subdivide_depth=30
  flag.mesh=quad
  var fabric=ShaderMaterial.new()
  fabric.shader=preload("res://shaders/breeze.gdshader")
  fabric.set_shader_parameter("span",length)
  fabric.set_shader_parameter("offset",i*1.34)
  fabric.set_shader_parameter("cloth",preload("res://art/national.png") if i==0 else preload("res://art/bauhinia.png"))
  flag.material_override=fabric
  flag.layers=2
  flag.position=Vector3(x+.05+length*.5,high-.115-length/3.,.0)
  flag.extra_cull_margin=.92
  stand.add_child(flag)
  for hook_y in [high-.156,high-.07-length*2./3.]:
   var ring=MeshInstance3D.new()
   ring.mesh=TorusMesh.new()
   ring.mesh.inner_radius=.069
   ring.mesh.outer_radius=.094
   ring.mesh.rings=16
   ring.mesh.ring_segments=8
   ring.material_override=metal
   ring.position=Vector3(x,hook_y,.0)
   ring.layers=2
   stand.add_child(ring)
 return stand

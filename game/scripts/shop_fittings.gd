extends RefCounted
# Shallow hardware attached to the solid end of a shopfront.
var meshes=[]
var material=StandardMaterial3D.new()
func _init():
 material.vertex_color_use_as_albedo=true
 material.roughness=.41
 material.metallic=.37
 for i in 2:
  var tool=SurfaceTool.new()
  tool.begin(Mesh.PRIMITIVE_TRIANGLES)
  var cube=BoxMesh.new().get_mesh_arrays()
  var steel=Color("adb2ac")
  var shade=Color("273536")
  var red=Color("ac2a23")
  var brass=Color("ce9b59")
  block(tool,cube,Vector3(0,1.45,.0),Vector3(.105,2.86,.09),shade)
  block(tool,cube,Vector3(0,1.45,.061),Vector3(.076,2.86,.071),steel)
  for y in [.24,1.39,2.66]:
   block(tool,cube,Vector3(0,y,.057),Vector3(.169,.036,.125),shade)
   block(tool,cube,Vector3(0,y,.12),Vector3(.109,.026,.014),steel)
  if i==0:
   block(tool,cube,Vector3(.18,1.14,.081),Vector3(.49,.61,.17),shade)
   block(tool,cube,Vector3(.18,1.14,.171),Vector3(.46,.585,.045),red)
   block(tool,cube,Vector3(.18,1.31,.196),Vector3(.29,.056,.009),Color("eee9da"))
   for dx in [.065,.296]:
    block(tool,cube,Vector3(dx,1.081,.226),Vector3(.147,.148,.079),brass)
    block(tool,cube,Vector3(dx,1.081,.272),Vector3(.115,.112,.028),shade)
    block(tool,cube,Vector3(dx,1.081,.292),Vector3(.083,.082,.021),red)
  else:
   block(tool,cube,Vector3(.158,1.66,.052),Vector3(.229,.342,.133),shade)
   block(tool,cube,Vector3(.158,1.66,.124),Vector3(.211,.326,.029),steel)
   for j in 6:block(tool,cube,Vector3(.158,1.56+j*.022,.14),Vector3(.139,.01,.014),shade)
   block(tool,cube,Vector3(.159,1.76,.143),Vector3(.142,.05,.013),brass)
  var mesh=tool.commit()
  mesh.surface_set_material(0,material)
  meshes.append(mesh)
func block(tool,cube,pt:Vector3,size:Vector3,color:Color):
 for idx in cube[Mesh.ARRAY_INDEX]:
  tool.set_normal(cube[Mesh.ARRAY_NORMAL][idx])
  tool.set_color(color)
  tool.add_vertex(pt+cube[Mesh.ARRAY_VERTEX][idx]*size)

func publish(area,groups:Array):
 for i in groups.size():
  var list=groups[i]
  if list.is_empty():continue
  var batch=MultiMesh.new()
  batch.transform_format=MultiMesh.TRANSFORM_3D
  batch.mesh=meshes[i]
  batch.instance_count=list.size()
  for j in list.size():batch.set_instance_transform(j,list[j])
  var node=MultiMeshInstance3D.new()
  node.name="ShopHardware"+str(i)
  node.multimesh=batch
  node.visibility_range_end=43.
  node.visibility_range_end_margin=4.
  node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  area.add_child(node)

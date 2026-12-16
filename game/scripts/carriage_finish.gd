extends RefCounted
const TILE=preload("res://shaders/coachtrim.gdshader")
var material
var places={}
var kits={}
var count=0
var tones=[]
func init(b):
 material=ShaderMaterial.new()
 material.shader=TILE
 material.set_shader_parameter("noise_sheet",b.tex("flow.png"))
 material.set_shader_parameter("rib_sheet",b.tex("granite_tile_03_nor_gl.jpg"))
 material.set_shader_parameter("ticket_print",b.tex("servicecard.png"))
func load_frame(key:String):
 if kits.has(key):return kits[key]
 var file=FileAccess.get_file_as_bytes("res://world/joinery/"+key+".hkd")
 if file.size()<16:return null
 var d=file.slice(12).decompress(file.decode_u32(0),FileAccess.COMPRESSION_DEFLATE)
 var n=file.decode_u32(4)
 var arr=[]
 arr.resize(Mesh.ARRAY_MAX)
 arr[Mesh.ARRAY_VERTEX]=d.slice(0,n*12).to_vector3_array()
 arr[Mesh.ARRAY_NORMAL]=d.slice(n*12,n*24).to_vector3_array()
 arr[Mesh.ARRAY_TEX_UV]=d.slice(n*24,n*32).to_vector2_array()
 arr[Mesh.ARRAY_TEX_UV2]=d.slice(n*32,n*40).to_vector2_array()
 arr[Mesh.ARRAY_COLOR]=d.slice(n*40,n*56).to_color_array()
 arr[Mesh.ARRAY_INDEX]=d.slice(n*56).to_int32_array()
 var mesh=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
 mesh.surface_set_material(0,material)
 kits[key]=mesh
 return mesh
func place(key:String,p:Vector3,col:String,turn=.0):
 if not places.has(key):places[key]=[]
 var c=Color(col).srgb_to_linear()
 c.a=fposmod((count+.115)*.733554,1.)
 places[key].append([Transform3D(Basis(Vector3.UP,turn),p),c])
 count+=1
func finish(parent):
 for key in places:
  var form=load_frame(key)
  if form==null:continue
  var rows=places[key]
  var batch=MultiMesh.new()
  batch.transform_format=MultiMesh.TRANSFORM_3D
  batch.use_custom_data=true
  batch.mesh=form
  batch.instance_count=rows.size()
  for i in rows.size():
   batch.set_instance_transform(i,rows[i][0])
   batch.set_instance_custom_data(i,rows[i][1])
  var item=MultiMeshInstance3D.new()
  item.multimesh=batch
  item.layers=2
  parent.add_child(item)

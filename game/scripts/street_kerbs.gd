extends RefCounted
# Each 180 m street cell has an independently compressed kerb ribbon.
# Only read and inflate the cells the scenery streamer has actually requested.
var file:FileAccess
var cells={}
var cache={}
var order=[]
var uv=PackedVector2Array()
var indices=PackedInt32Array()

func load_index():
 file=FileAccess.open("res://scripts/street_kerbs.hkd",FileAccess.READ)
 var n=file.get_32()
 var table=file.get_buffer(n*16)
 var maximum=0
 for i in range(0,table.size(),16):
  var cell=Vector2i(table.decode_s16(i),table.decode_s16(i+2))
  var count=table.decode_u32(i+12)
  cells[cell]=Vector3i(4+table.size()+table.decode_u32(i+4),table.decode_u32(i+8),count)
  maximum=maxi(maximum,count)
 for i in maximum:
  for j in 2:
   uv.append(Vector2(4.,0.))
   uv.append(Vector2(4.,1.))
   uv.append(Vector2(4.,1.))
   uv.append(Vector2(4.,0.))
  for j in [0,1,5,0,5,4,1,2,6,1,6,5,2,3,7,2,7,6]:
   indices.append(i*8+j)

func piece(key:Vector2i,holder:Node,material:Material):
 if not cells.has(key):return
 if not cache.has(key):
  var record:Vector3i=cells[key]
  file.seek(record.x)
  var bytes=file.get_buffer(record.y).decompress(record.z*96,FileAccess.COMPRESSION_DEFLATE)
  if bytes.size()!=record.z*96:
   push_error("Invalid kerb data "+str(key))
   return
  var arr=[]
  arr.resize(Mesh.ARRAY_MAX)
  arr[Mesh.ARRAY_VERTEX]=bytes.to_vector3_array()
  arr[Mesh.ARRAY_TEX_UV]=uv.slice(0,record.z*8)
  arr[Mesh.ARRAY_INDEX]=indices.slice(0,record.z*18)
  var mesh=ArrayMesh.new()
  mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
  mesh.surface_set_material(0,material)
  cache[key]=mesh
  order.append(key)
  if order.size()>52:cache.erase(order.pop_front())
 var mi=MeshInstance3D.new()
 mi.name="SuburbanKerb"
 mi.mesh=cache[key]
 mi.layers=1
 mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 holder.add_child(mi)

# Alpha encodes paint coverage. Green tags only surveyed road triangles,
# so legacy vertex colours, bridges and the inner-city atlas still work.
static var junctions={}
static var junction_data=PackedByteArray()

static func road_colors(path:String,count:int,colors:PackedByteArray)->PackedByteArray:
 if junction_data.is_empty():
  junction_data=FileAccess.get_file_as_bytes("res://scripts/junction_mask.hkd")
  var header=4+junction_data.decode_u32(0)
  for i in range(4,header,16):
   junctions[junction_data.decode_u32(i)]=Vector3i(junction_data.decode_u32(i+4),header+junction_data.decode_u32(i+8),junction_data.decode_u32(i+12))
 var k=path.get_file().get_basename().substr(1).to_int()
 var rec:Vector3i=junctions.get(k,Vector3i.ZERO)
 if count!=rec.x or count==0:return colors
 return junction_data.slice(rec.y,rec.y+rec.z).decompress(count*4,FileAccess.COMPRESSION_DEFLATE)

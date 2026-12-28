extends RefCounted
# The offline street survey stores only split ranges and lining faces for a
# tile. No road triangulation or polygon booleans run while walking.
var plan:Dictionary
var finish:ShaderMaterial

func _init():
 var data=FileAccess.get_file_as_bytes("res://scripts/street_passages.hkd")
 plan=JSON.parse_string(data.slice(4).decompress(data.decode_u32(0),FileAccess.COMPRESSION_DEFLATE).get_string_from_utf8())
 finish=ShaderMaterial.new()
 finish.shader=preload("res://shaders/street_passage.gdshader")

# The upper Lok Fu annex (184284415) was extruded over a bend in four
# lanes. The lower retail building 158466417 has its own entrance and roof.
const ANNEX=184284415
static func annex(p:Vector3)->bool:
 return p.x>1750.3 and p.x<1845.7 and p.z> -4748.5 and p.z< -4663.2 and absf(p.y-35.14)<.005

static func remove_annex(arr:Array):
 var verts=arr[Mesh.ARRAY_VERTEX]
 var ids=arr[Mesh.ARRAY_INDEX]
 var keep=PackedInt32Array()
 for i in range(0,ids.size(),3):
  var p=verts[ids[i]]
  if annex(p) or annex(verts[ids[i+1]]) or annex(verts[ids[i+2]]):continue
  # Mechanical enclosure lid is above the original roof.
  if absf(p.y-37.884266)<.003 and p.x>1789.4 and p.x<1808.6 and p.z> -4714.6 and p.z< -4692.:continue
  for j in 3:keep.append(ids[i+j])
 arr[Mesh.ARRAY_INDEX]=keep

static func remove_annex_collider(tris:PackedVector3Array)->PackedVector3Array:
 var keep=PackedVector3Array()
 for i in range(0,tris.size(),3):
  if annex(tris[i]) or annex(tris[i+1]) or annex(tris[i+2]):continue
  for j in 3:keep.append(tris[i+j])
 return keep

func occluders(verts:PackedVector3Array):
 for item in plan.occlusion:
  for j in 4:
   var i=int(item[0])*4+j
   verts[i].y=maxf(verts[i].y,item[1])

# Split just the indexed vertical quads. Interpolate both UV sets in the
# original frame so higher floors retain the same windows and night rooms.
func split(path:String,arr:Array)->bool:
 if not plan.mesh.has(path):return false
 var verts=arr[Mesh.ARRAY_VERTEX]
 var ids=arr[Mesh.ARRAY_INDEX]
 var uv=arr[Mesh.ARRAY_TEX_UV]
 var uv2=arr[Mesh.ARRAY_TEX_UV2]
 var colors=arr[Mesh.ARRAY_COLOR]
 var normals=arr[Mesh.ARRAY_NORMAL]
 for line in plan.mesh[path].facade:
  var start=int(line[0])*4
  var offset=int(line[0])*6
  var left=Vector3(line[1],line[2],line[3])
  var right=Vector3(line[4],line[5],line[6])
  if start+3>=verts.size() or offset+5>=ids.size() or not verts[start].is_equal_approx(left) or not verts[start+1].is_equal_approx(right):
   push_error("Street facade geometry changed in "+path)
   continue
  var rise=verts[start+3].y-left.y
  var v=(line[7]-left.y)/rise
  var slices=[]
  var edge=.0
  for cut in line[8]:
   if cut[0]>edge+.0001:slices.append([edge,cut[0],.0])
   slices.append([cut[0],cut[1],v])
   edge=cut[1]
  if edge<.9999:slices.append([edge,1.,.0])
  var pattern=ids.slice(offset,offset+6)
  for k in slices.size():
   var s=slices[k]
   var base=verts.size()
   for corner in [Vector2(s[0],s[2]),Vector2(s[1],s[2]),Vector2(s[1],1.),Vector2(s[0],1.)]:
    verts.append(left.lerp(right,corner.x)+Vector3.UP*rise*corner.y)
    normals.append(normals[start])
    colors.append(colors[start])
    for channel in [uv,uv2]:
     channel.append(channel[start].lerp(channel[start+1],corner.x).lerp(channel[start+3].lerp(channel[start+2],corner.x),corner.y))
   for n in 6:
    var index=base+pattern[n]-start
    if k==0:ids[offset+n]=index
    else:ids.append(index)
 arr[Mesh.ARRAY_VERTEX]=verts
 arr[Mesh.ARRAY_INDEX]=ids
 arr[Mesh.ARRAY_TEX_UV]=uv
 arr[Mesh.ARRAY_TEX_UV2]=uv2
 arr[Mesh.ARRAY_NORMAL]=normals
 arr[Mesh.ARRAY_COLOR]=colors
 return true

func line_tunnel(path:String,mesh:ArrayMesh):
 if not plan.mesh.has(path):return
 var buf=Marshalls.base64_to_raw(plan.mesh[path].lining).to_float32_array()
 var xyz=PackedVector3Array()
 var uv=PackedVector2Array()
 var normals=PackedVector3Array()
 for i in range(0,buf.size(),4):
  xyz.append(Vector3(buf[i],buf[i+1],buf[i+2]))
  uv.append(Vector2(buf[i+3],0.))
 for i in range(0,xyz.size(),3):
  var norm=(xyz[i+2]-xyz[i]).cross(xyz[i+1]-xyz[i]).normalized()
  for n in 3:normals.append(norm)
 var arrays=[]
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_INDEX]=PackedInt32Array(range(xyz.size()))
 arrays[Mesh.ARRAY_VERTEX]=xyz
 arrays[Mesh.ARRAY_NORMAL]=normals
 arrays[Mesh.ARRAY_TEX_UV]=uv
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 var idx=mesh.get_surface_count()-1
 mesh.surface_set_name(idx,"street_lining")
 mesh.surface_set_material(idx,finish)

func walls(pack:String,cell:Vector2i,tris:PackedVector3Array)->PackedVector3Array:
 if not plan.has(pack):return tris
 var cut=plan[pack].get("%d,%d"%[cell.x,cell.y])
 if cut==null:return tris
 if tris.size()!=int(cut.size)*3:
  push_error("Street collider geometry changed in "+str(cell))
  return tris
 var result=PackedVector3Array()
 var first=0
 for i in cut.omit:
  result.append_array(tris.slice(first,int(i)*3))
  first=int(i)*3+3
 result.append_array(tris.slice(first))
 result.append_array(Marshalls.base64_to_raw(cut.add).to_vector3_array())
 return result

func shell(index:int,bounds:Rect2,vertices:PackedVector2Array):
 var key=str(index)
 var low=plan.under.get(key,-INF)
 var cut=plan.solids.get(key)
 var top=-INF
 var openings=[]
 if cut!=null:
  top=cut[0]
  for points in cut[1]:
   openings.append(PackedFloat32Array(points).to_byte_array().to_vector2_array())
 return [bounds.grow(.003),vertices,low,top,openings]

static func blocks(row:Array,pt:Vector2,head:float)->bool:
 if head<row[2] or not row[0].has_point(pt) or not Geometry2D.is_point_in_polygon(pt,row[1]):return false
 if head<row[3]:
  for path in row[4]:
   if Geometry2D.is_point_in_polygon(pt,path):return false
 return true

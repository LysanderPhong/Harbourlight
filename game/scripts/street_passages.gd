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
const SHA_TIN_PODIUM=227755035

static func removed(id:int)->bool:
 return id==ANNEX or id==SHA_TIN_PODIUM

# Entry address and sign share the same transform. Keep the shop number
# while moving the old shopfront to the rear wall of the widened pavement.
const RECESSED={
 312192719:Vector4(-4190.06,1258.78,.74465,8.47),
 312192901:Vector4(-4182.04,1251.34,.74465,7.68),
 312192866:Vector4(-4173.0148,1238.1725,2.258883,6.28),
 183005388:Vector4(3648.3149,-3437.8101,.109426,5.72),
 184761789:Vector4(405.37,1262.655,1.699465,8.46)
}

static func align_entry(row:Array,addresses:Dictionary):
 var tag=int(row[0])
 if not RECESSED.has(tag):return
 var p:Vector4=RECESSED[tag]
 row[1]=p.x
 row[2]=p.y
 row[3]=p.z
 row[4]=p.w
 if addresses.has(str(tag)):addresses[str(tag)]=[p.x,p.y]

# Only the secondary decorative frontage inside an actual street is removed.
const CROSSED={
 312192719:[Vector2(-4197.53,1265.72)],
 155738167:[Vector2(-4280.29,1671.22)],
 25608721:[Vector2(-941.765,-1102.425)],
 200726114:[Vector2(-922.21,-1149.51)],
 221072462:[Vector2(1704.955,-4601.87),Vector2(1712.47,-4600.145),Vector2(1707.54,-4607.155)],
 1415166820:[Vector2(-958.21,-1124.575),Vector2(-949.385,-1147.005)],
 183005390:[Vector2(3623.35,-3452.895)]
}

static func shop_removed(row:Array)->bool:
 if row.size()<6:return false
 var tag=int(row[5])
 if removed(tag):return true
 if row.size()<11 or int(row[7])==0:return false
 if CROSSED.has(tag):
  for point in CROSSED[tag]:
   if Vector2(row[0],row[1]).distance_squared_to(point)<.001:return true
 if RECESSED.has(tag):
  var p:Vector4=RECESSED[tag]
  var at=Vector2(row[0],row[1])
  var old=Vector2(p.x,p.y)
  if tag==312192719:old=Vector2(-4188.785,1263.7)
  if tag==312192901:old=Vector2(-4178.555,1255.225)
  if old.distance_squared_to(at)<.001:
   row[0]=p.x
   row[1]=p.y
   row[2]=p.z
   row[8]=p.w
   if tag in [312192719,312192901]:row[9]=minf(row[9],4.1)
 return false

static func trim_foyer(entries:Array,arr:Array)->bool:
 var src:PackedInt32Array=arr[Mesh.ARRAY_INDEX]
 var v:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
 var keep=PackedInt32Array()
 var start=0
 for e in entries:
  var i=int(e[0])*3
  if i<start or i+30>src.size() or v[src[i]].distance_to(Vector3(e[1],e[2],e[3]))>.005:
   push_error("Street foyer geometry changed")
   return false
  keep.append_array(src.slice(start,i))
  start=i+30
 keep.append_array(src.slice(start))
 arr[Mesh.ARRAY_INDEX]=keep
 return true

# The Sha Tin podium and the tower above the MTR station are independent.
# Only the lower extrusion spans the five lanes and both tunnel mouths.
# Run after split() so the original facade indices remain valid there.
static func clear_podium(path:String,key:String,arr:Array)->bool:
 if path=="territory/u1231.hkm" and key=="solid":
  # Each of the five batches in the detail mesh contains one side of all
  # parapets, roof machinery and PV panels. Keep the station's own canopy.
  var src:PackedInt32Array=arr[Mesh.ARRAY_INDEX]
  if src.size()!=30580*3:
   push_error("Sha Tin rooftop detail indices changed")
   return false
  var retained=PackedInt32Array()
  var previous=0
  for side in 5:
   var offset=(3038+side*6116)*3
   for i in range(offset,offset+52*3):
    var p=arr[Mesh.ARRAY_VERTEX][src[i]]
    if p.x<1761.68 or p.x>1859.44 or p.z< -9741.28 or p.z> -9649.62 or p.y<25.19 or p.y>30.82:
     push_error("Sha Tin rooftop detail footprint changed")
     return false
   retained.append_array(src.slice(previous,offset))
   previous=offset+52*3
  retained.append_array(src.slice(previous))
  arr[Mesh.ARRAY_INDEX]=retained
  return true
 if path!="territory/b1231.hkm" or key not in ["facade","roof"]:return false
 var ids:PackedInt32Array=arr[Mesh.ARRAY_INDEX]
 var verts:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
 var start=1599*6 if key=="facade" else 1371*3
 var end=1611*6 if key=="facade" else 1381*3
 if ids.size()<end:
  push_error("Sha Tin podium index range changed")
  return false
 for i in range(start,end,3):
  var peak=-INF
  for j in 3:
   var point=verts[ids[i+j]]
   if point.x<1761.84 or point.x>1859.29 or point.z< -9741.12 or point.z> -9649.78:return false
   peak=maxf(peak,point.y)
  if absf(peak-25.36249)>.001:
   push_error("Sha Tin podium geometry changed")
   return false
 var keep=ids.slice(0,start)
 keep.append_array(ids.slice(end))
 arr[Mesh.ARRAY_INDEX]=keep
 return true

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
func split(path:String,arr:Array,key:String="facade")->bool:
 if not plan.mesh.has(path):return false
 if key=="foyer":return plan.mesh[path].has(key) and trim_foyer(plan.mesh[path][key],arr)
 var verts=arr[Mesh.ARRAY_VERTEX]
 var ids=arr[Mesh.ARRAY_INDEX]
 var uv=arr[Mesh.ARRAY_TEX_UV]
 var uv2=arr[Mesh.ARRAY_TEX_UV2]
 var colors=arr[Mesh.ARRAY_COLOR]
 var normals=arr[Mesh.ARRAY_NORMAL]
 var discard=[]
 for line in plan.mesh[path].facade:
  var start=int(line[0][0]) if line[0] is Array else int(line[0])*4
  var offset=int(line[0][1]) if line[0] is Array else int(line[0])*6
  var corners=[start,start+1,start+2,start+3]
  if line[0] is Array and line[0].size()==3:
   corners=line[0][2].map(func(id):return int(id))
  var left=Vector3(line[1],line[2],line[3])
  var right=Vector3(line[4],line[5],line[6])
  if start+3>=verts.size() or offset+5>=ids.size() or not verts[start].is_equal_approx(left) or not verts[corners[1]].is_equal_approx(right):
   push_error("Street facade geometry changed in "+path)
   continue
  var rise=verts[corners[3]].y-left.y
  var v=(line[7]-left.y)/rise
  var slices=[]
  var edge=.0
  for cut in line[8]:
   if cut[0]>edge+.0001:slices.append([edge,cut[0],.0])
   slices.append([cut[0],cut[1],v])
   edge=cut[1]
  if edge<.9999:slices.append([edge,1.,.0])
  # Single-storey infill below the opening can be completely removed.
  # Compact indices once, after every tile-relative reference has been read.
  if v>=.999999:
   slices=slices.filter(func(s):return s[2]<.999999)
   if slices.is_empty():
    discard.append(offset)
    continue
  var pattern=ids.slice(offset,offset+6)
  for k in slices.size():
   var s=slices[k]
   var base=verts.size()
   for corner in [Vector2(s[0],s[2]),Vector2(s[1],s[2]),Vector2(s[1],1.),Vector2(s[0],1.)]:
    verts.append(left.lerp(right,corner.x)+Vector3.UP*rise*corner.y)
    normals.append(normals[start])
    colors.append(colors[start])
    for channel in [uv,uv2]:
     channel.append(channel[start].lerp(channel[corners[1]],corner.x).lerp(channel[corners[3]].lerp(channel[corners[2]],corner.x),corner.y))
   for n in 6:
    var index=base+corners.find(pattern[n])
    if k==0:ids[offset+n]=index
    else:ids.append(index)
 if not discard.is_empty():
  discard.sort()
  var keep=PackedInt32Array()
  var first=0
  for offset in discard:
   keep.append_array(ids.slice(first,offset))
   first=offset+6
  keep.append_array(ids.slice(first))
  ids=keep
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
 const Yul=preload("res://scripts/yul_clearance.gd")
 if pack=="ranges_walls" and (cell==Yul.NORTH or cell==Yul.SOUTH):
  tris=Yul.clear_walls(cell,tris)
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

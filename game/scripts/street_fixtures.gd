extends RefCounted
# Sparse, survey-derived updates to the existing world. Keep the same
# positions for the renderer, passenger seats, Jolt, and near/far batches.
var unadorned={}
var changes={}
var shells={}
var visuals={}
var beds={}
var hardscape={}

# Sparse dry-land mask compiled against the detailed coast, roads and
# ground-level track strips. Water, beaches and parkland stay unchanged.
func dry_ground(path:String,colors:PackedByteArray)->PackedByteArray:
 for id in hardscape.get(path.get_file().get_basename(),[]):
  var i=int(id)*4
  if colors[i+2]==127 and colors[i+1]==0 and colors[i]<111:colors[i+2]=0
 return colors

func _init():
 var mask=FileAccess.get_file_as_bytes("res://scripts/street_ground.hkd")
 if mask.size()>4:hardscape=JSON.parse_string(mask.slice(4).decompress(mask.decode_u32(0),FileAccess.COMPRESSION_DEFLATE).get_string_from_utf8())
 var stream=FileAccess.get_file_as_bytes("res://scripts/street_fixtures.hkd")
 if stream.size()<4:return
 var doc=JSON.parse_string(stream.slice(4).decompress(stream.decode_u32(0),FileAccess.COMPRESSION_DEFLATE).get_string_from_utf8())
 changes=doc.patches
 shells=doc.shell
 visuals=doc.render
 for key in doc.specs:
  var p=doc.specs[key]
  if p.is_empty():
   beds[key]=[]
   continue
  var basis=Basis(Vector3.UP,p[5]).scaled_local(Vector3(p[6],1.,p[7]))*Basis(Vector3.UP,-p[2])
  beds[key]=[Vector3(p[0],0.,p[1]),Vector3(p[3],p[8],p[4]),basis,basis.inverse().transposed()]

func apply_zones(zones):
 for cell in changes:
  var zone=zones.get(cell,{})
  for kind in changes[cell]:
   var entries=zone.get(kind,[])
   for q in changes[cell][kind]:
    for j in entries.size():
     var r=entries[j]
     if absf(r[0]-q[0])>.0001 or absf(r[1]-q[1])>.0001:continue
     if q.size()==2:
      entries.remove_at(j)
     else:
      r[0]=q[2]
      r[1]=q[3]
      if q.size()>5 and q[5]=="flag":
       entries.remove_at(j)
       if not zone.has("stop_flag"):zone.stop_flag=[]
       zone.stop_flag.append(r)
      if q[4]:unadorned[Vector2(q[2],q[3])]=true
     break

func align_shell(cells):
 for cell in shells:
  var xy=cell.split(",")
  var k=Vector2i(int(xy[0]),int(xy[1]))
  if not cells.has(k):continue
  var vertices:PackedVector3Array=cells[k]
  var remove=[]
  for row in shells[cell]:
   var bed=beds[row[0]]
   for tri in row[1]:
    var i=int(tri)*3
    if i+2>=vertices.size():continue
    if bed.is_empty():
     remove.append(i)
     continue
    for n in range(i,i+3):
     vertices[n]=bed[1]+bed[2]*(vertices[n]-bed[0])
  remove.sort()
  remove.reverse()
  for i in remove:
   for j in 3:vertices.remove_at(i)
  cells[k]=vertices

func align_visual(path:String,material:String,arr:Array):
 var parts=visuals.get(path.get_file().get_basename(),{}).get(material,[])
 if parts.is_empty():return false
 var vertices:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
 var normals:PackedVector3Array=arr[Mesh.ARRAY_NORMAL]
 var remove={}
 for row in parts:
  var bed=beds[row[0]]
  for span in row[1]:
   var stop=int(span[0]+span[1])
   if stop>vertices.size():continue
   for i in range(int(span[0]),stop):
    if bed.is_empty():
     remove[i]=true
     continue
    vertices[i]=bed[1]+bed[2]*(vertices[i]-bed[0])
    normals[i]=(bed[3]*normals[i]).normalized()
 arr[Mesh.ARRAY_VERTEX]=vertices
 arr[Mesh.ARRAY_NORMAL]=normals
 if not remove.is_empty():
  # The generator checks that these triangles have no shared vertices
  # with any other object in the tile.
  var filtered=PackedInt32Array()
  for id in arr[Mesh.ARRAY_INDEX]:
   if not remove.has(id):filtered.append(id)
  arr[Mesh.ARRAY_INDEX]=filtered
 return true

# Keep the production bus-stop pole, timetable, glass and face layers even
# where a complete canopy would clip the street. Extract it once per library.
func prepare_flag(bank):
 if bank.models.has("stop_flag"):return
 var source=bank.model("hkshelter")
 var flag=ArrayMesh.new()
 for surface in source.get_surface_count():
  var arr=source.surface_get_arrays(surface)
  var vertices=arr[Mesh.ARRAY_VERTEX]
  var ids=arr[Mesh.ARRAY_INDEX]
  var keep=PackedInt32Array()
  var old=[]
  var reverse={}
  for i in range(0,ids.size(),3):
   if vertices[ids[i]].x<2.31 or vertices[ids[i+1]].x<2.31 or vertices[ids[i+2]].x<2.31:continue
   for k in range(i,i+3):
    var v=ids[k]
    if not reverse.has(v):
     reverse[v]=old.size()
     old.append(v)
    keep.append(reverse[v])
  if keep.is_empty():continue
  for channel in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_COLOR,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TEX_UV2]:
   var stream=arr[channel]
   if stream==null:continue
   var part=stream.slice(0,old.size())
   for k in old.size():
    part[k]=stream[old[k]]
    if channel==Mesh.ARRAY_VERTEX:part[k]-=Vector3(2.66,0.,.61)
   arr[channel]=part
  arr[Mesh.ARRAY_INDEX]=keep
  arr[Mesh.ARRAY_TANGENT]=null
  flag.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
  flag.surface_set_material(flag.get_surface_count()-1,source.surface_get_material(surface))
 bank.models["stop_flag"]=flag

extends SceneTree
const Fixtures=preload("res://scripts/street_fixtures.gd")
const W="res://world/"
var f=Fixtures.new()
var failures=0

func inflate(pack):
 var file=FileAccess.get_file_as_bytes(W+pack+".hkd")
 return file.slice(4).decompress(file.decode_u32(0),FileAccess.COMPRESSION_DEFLATE)
func check(on:bool,label):
 if not on:
  failures+=1
  if failures<20:print("Failed ",label)

func _initialize():
 var zone={}
 for pack in ["street","range_street","district_props","garden_props","parks_props","terraces"]:
  var parts=JSON.parse_string(inflate(pack).get_string_from_utf8())
  for k in parts:
   if not f.changes.has(k):continue
   if not zone.has(k):zone[k]={}
   for kind in parts[k]:
    if not zone[k].has(kind):zone[k][kind]=[]
    zone[k][kind].append_array(parts[k][kind])
 var n=0
 var moving=0
 var removed=0
 var no_well=0
 for k in f.changes:
  for kind in f.changes[k]:
   for q in f.changes[k][kind]:
    var found=0
    for row in zone[k][kind]:
     if absf(row[0]-q[0])<.0001 and absf(row[1]-q[1])<.0001:found+=1
    check(found==1,[k,kind,q,found])
    n+=1
 f.apply_zones(zone)
 for k in f.changes:
  for kind in f.changes[k]:
   for q in f.changes[k][kind]:
    var removed_here=q.size()==2
    var x=q[0] if removed_here else q[2]
    var z=q[1] if removed_here else q[3]
    var found=0
    for row in zone[k]["stop_flag" if q.size()>5 else kind]:
     if absf(row[0]-x)<.0001 and absf(row[1]-z)<.0001:found+=1
    check(found==(0 if removed_here else 1),[k,kind,q,found])
    if removed_here:removed+=1
    elif q[4]:
     no_well+=1
     check(f.unadorned.has(Vector2(x,z)),[k,kind,q])
    if not removed_here and (q[0]!=x or q[1]!=z):moving+=1
 print("ZONE records=",n," relocated=",moving," removed=",removed," suppressed=",no_well," failures=",failures)
 var cells={}
 var buf=inflate("district_shell")
 var cursor=0
 while cursor<buf.size():
  var k=Vector2i(buf.decode_s16(cursor),buf.decode_s16(cursor+2))
  var size=buf.decode_u32(cursor+4)
  cursor+=8
  cells[k]=buf.slice(cursor,cursor+size).to_vector3_array()
  cursor+=size
 var old=cells.duplicate(true)
 f.align_shell(cells)
 var moved=0
 var culled=0
 for key in cells:
  var a=cells[key]
  var b=old[key]
  if b.size()!=a.size():culled+=b.size()-a.size()
  else:
   for i in a.size():
    if a[i]!=b[i]:moved+=1
 print("SHELL moved=",moved," culled=",culled," failures=",failures)
 for k in f.visuals:
  var raw=FileAccess.get_file_as_bytes(W+"territory/"+k+".hkm")
  buf=raw.slice(8).decompress(raw.decode_u32(4),FileAccess.COMPRESSION_DEFLATE)
  var p=4
  for j in buf.decode_u32(0):
   var nlen=buf.decode_u32(p)
   p+=4
   var mat=buf.slice(p,p+nlen).get_string_from_utf8()
   p+=nlen
   var nv=buf.decode_u32(p)
   var ni=buf.decode_u32(p+4)
   p+=8
   var arr=[]
   arr.resize(Mesh.ARRAY_MAX)
   arr[Mesh.ARRAY_VERTEX]=buf.slice(p,p+12*nv).to_vector3_array()
   arr[Mesh.ARRAY_NORMAL]=buf.slice(p+12*nv,p+24*nv).to_vector3_array()
   p+=44*nv
   arr[Mesh.ARRAY_INDEX]=buf.slice(p,p+ni*4).to_int32_array()
   p+=ni*4
   if not f.align_visual(k,mat,arr):continue
   var ids=arr[Mesh.ARRAY_INDEX]
   check(ids.size()>0 and ids.size()%3==0,[k,mat])
   var m=ArrayMesh.new()
   m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
   check(m.get_surface_count()==1,[k,mat,"surface count"])
 print("MESH tiles=",f.visuals.size()," failures=",failures)
 var bank=preload("res://scripts/library.gd").new()
 var dry=0
 for tile in bank.fixtures.hardscape:
  var mesh=bank.mesh_from("res://world/territory/"+tile+".hkm")
  var surface=mesh.surface_get_arrays(0)
  for ix in bank.fixtures.hardscape[tile]:
   check(surface[Mesh.ARRAY_COLOR][int(ix)].b==0.,[tile,ix])
   dry+=1
 check(dry>0 and n>0 and moved>0 and not f.visuals.is_empty(),"missing patches")
 print("DRY ",dry," failures=",failures)
 quit(1 if failures else 0)

extends SceneTree
# Godot --headless --path game --script /absolute/path/to/tools/test_pavement_grade.gd
const Grade=preload("res://scripts/pavement_grade.gd")
const Region=preload("res://scripts/territory.gd")
const Streams=preload("res://scripts/meshbank.gd")
var region=Region.new()
var failures=0
var before=0
var after=0
var edges=0
var shared={}
const AREAS={
 "LOF":Vector2(1770,-4734),"SHT":Vector2(1816,-9728),"YUL":Vector2(-13935,-16685),
 "TUC":Vector2(-23557,637),"LCK":Vector2(-2224,-4695),"FAN":Vector2(-3227,-21827),
 "DIH":Vector2(3257,-4984),"TKO":Vector2(9270,-1371),"WKS":Vector2(7611,-14855)}
var surveys={}
var surfaces_checked=0
var vertices_checked=0

func _initialize():
 region.setup()
 var tiles={1289:true,710:true}
 for code in AREAS:
  surveys[code]={"road":{},"walk":{}}
  for dx in [-200.,0.,200.]:
   for dz in [-200.,0.,200.]:
    var point=AREAS[code]+Vector2(dx,dz)
    var k=floori((point.x-Region.ORIGIN_X)/Region.PITCH)+Region.NX*floori((point.y-Region.ORIGIN_Z)/Region.PITCH)
    tiles[k]=true
 for k in tiles:
  check_tile(k)
 for code in surveys:
  var was=0
  var now=0
  for edges_by_position in surveys[code].values():
   for pair in edges_by_position.values():
    if pair.size()!=2:continue
    var delta=(pair[0]-pair[1]).abs()
    if maxf(delta.x,delta.y)>.004:was+=1
    if maxf(delta.z,delta.w)>.004:now+=1
  print(code," equal XZ edges >4 mm ",was," -> ",now)
  if not was or now:failures+=1
 # Use exact XZ coordinates shared by independently indexed strips.
 for row in shared.values():
  if row[1]-row[0]>.004:
   before+=1
   if row[3]-row[2]>.004:after+=1
 # Keep this sample separate from the deliberate overpass check below.
 if before!=71079 or after!=0 or edges==0:failures+=1
 print("Shared seam vertices >4 mm ",before," -> ",after,"  returns ",edges)
 shared.clear()
 check_tile(1276)
 var stack=shared.get(Vector3(-18472.412109375,0.,-7793.76171875),Vector4.ZERO)
 if stack.y-stack.x<8.57 or stack.x!=stack.z or stack.y!=stack.w:failures+=1
 print("d1276 vertical separation ",stack.y-stack.x," -> ",stack.w-stack.z,"  failures ",failures)
 if OS.get_cmdline_user_args().has("--all-pavement"):
  # Check runtime decoding, topology, LODs and ArrayMesh creation for every
  # surface. audit_pavement_points.py also compares copies across tile IDs.
  var visited=tiles.size()+1
  for file in DirAccess.get_files_at(Region.PATH):
   if not file.begins_with("d") or not file.ends_with(".hkm"):continue
   var k=file.get_basename().substr(1).to_int()
   if k==1276 or tiles.has(k):continue
   shared.clear()
   check_tile(k)
   visited+=1
  if visited!=1102 or vertices_checked!=12087240:failures+=1
  print("All pavement tiles ",visited," surfaces ",surfaces_checked," vertices ",vertices_checked," failures ",failures)
 quit(0 if failures==0 else 1)

func check_tile(k):
 var path="res://world/territory/d%d.hkm"%k
 var bytes=FileAccess.get_file_as_bytes(path)
 if bytes.is_empty():return
 var buf=bytes.slice(8).decompress(bytes.decode_u32(4),FileAccess.COMPRESSION_DEFLATE)
 var offset=4
 for surface in buf.decode_u32(0):
  var size=buf.decode_u32(offset)
  offset+=4
  var name=buf.slice(offset,offset+size).get_string_from_utf8()
  offset+=size
  var nv=buf.decode_u32(offset)
  var ni=buf.decode_u32(offset+4)
  offset+=8
  var arr=[]
  arr.resize(Mesh.ARRAY_MAX)
  arr[Mesh.ARRAY_VERTEX]=buf.slice(offset,offset+nv*12).to_vector3_array()
  offset+=nv*12
  arr[Mesh.ARRAY_NORMAL]=buf.slice(offset,offset+nv*12).to_vector3_array()
  offset+=nv*12
  arr[Mesh.ARRAY_TEX_UV]=buf.slice(offset,offset+nv*8).to_vector2_array()
  offset+=nv*8
  arr[Mesh.ARRAY_TEX_UV2]=buf.slice(offset,offset+nv*8).to_vector2_array()
  offset+=nv*8
  arr[Mesh.ARRAY_COLOR]=Streams.normalized_colors(buf.slice(offset,offset+nv*4),nv)
  offset+=nv*4
  arr[Mesh.ARRAY_INDEX]=buf.slice(offset,offset+ni*4).to_int32_array()
  offset+=ni*4
  if name not in ["road","walk"]:continue
  surfaces_checked+=1
  vertices_checked+=nv
  var old=arr[Mesh.ARRAY_VERTEX].duplicate()
  var original=arr[Mesh.ARRAY_INDEX].duplicate()
  var levels={}
  var began=Time.get_ticks_usec()
  Grade.conform(path,name,arr,region,levels)
  var elapsed=Time.get_ticks_usec()-began
  var verts=arr[Mesh.ARRAY_VERTEX]
  var ids=arr[Mesh.ARRAY_INDEX]
  var ground=levels.get(.094,ids)
  var returns=(ids.size()-ground.size())/6
  edges+=returns
  if k==839 and name=="road":check_rail_crossing(arr,ground)
  print("d",k,".",name,"  ",nv," -> ",verts.size(),"  sides ",returns,"  usec ",elapsed)
  if levels.has(.094) and (ids.size()<=ground.size() or ids.slice(0,ground.size())!=ground):failures+=1
  if ground.size()<ni or (ids.size()-ground.size())%6:failures+=1
  for code in AREAS:
   var mid=Vector2(Region.ORIGIN_X,Region.ORIGIN_Z)+Vector2(k%Region.NX+.5,k/Region.NX+.5)*Region.PITCH
   if mid.distance_to(AREAS[code])>1100.:continue
   collect(code,name,old,verts,original)
   if code=="LCK" and k==1479:check_grade(name,verts,original,ground)
  for i in nv:
   var v=verts[i]
   if v.x!=old[i].x or v.z!=old[i].z or absf(v.y-old[i].y)>.061:failures+=1
   var key=Vector3(v.x,float(name=="walk"),v.z)
   var row=shared.get(key,Vector4(INF,-INF,INF,-INF))
   shared[key]=Vector4(minf(row.x,old[i].y),maxf(row.y,old[i].y),minf(row.z,v.y),maxf(row.w,v.y))
  for i in range(ground.size(),ids.size(),6):
   for j in [[0,5],[1,2]]:
    var d=verts[ids[i+j[0]]]-verts[ids[i+j[1]]]
    if absf(d.y-.48)>.0001 or d.x!=0. or d.z!=0.:failures+=1
  var mesh=ArrayMesh.new()
  mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr,[],levels)
  if mesh.get_surface_count()!=1:failures+=1

func check_rail_crossing(arr,ground):
 var samples=[Vector2(-14149.873,-16624.48),Vector2(-14142.19,-16618.078),Vector2(-14133.932,-16611.196),
              Vector2(-14143.727,-16631.855),Vector2(-14136.045,-16625.453),Vector2(-14127.786,-16618.571),
              Vector2(-14137.517,-16639.307),Vector2(-14129.835,-16632.905),Vector2(-14134.458,-16614.355)]
 var uv2=arr[Mesh.ARRAY_TEX_UV2]
 var xyz=arr[Mesh.ARRAY_VERTEX]
 var added=0
 var low=INF
 var high=-INF
 for i in range(0,ground.size(),3):
  if uv2[ground[i]]!=Vector2(44.,1.5):continue
  added+=1
  var a=xyz[ground[i]]
  var b=xyz[ground[i+1]]
  var c=xyz[ground[i+2]]
  var p=(a+b+c)/3.
  var dy=p.y-region.raw(p.x,p.z)
  low=minf(low,dy)
  high=maxf(high,dy)
  for j in range(samples.size()-1,-1,-1):
   if Geometry2D.point_is_inside_triangle(samples[j],Vector2(a.x,a.z),Vector2(b.x,b.z),Vector2(c.x,c.z)):samples.remove_at(j)
 print("YUL infill ",added," faces, uncovered probes ",samples.size()," terrain clearance ",low,"..",high)
 if not samples.is_empty() or low<=0. or high>.08:failures+=1

func collect(code,name,old,verts,ids):
 var section=surveys[code][name]
 var center=AREAS[code]
 for j in range(0,ids.size(),3):
  var p=(old[ids[j]]+old[ids[j+1]]+old[ids[j+2]])/3.
  if absf(p.x-center.x)>=200. or absf(p.z-center.y)>=200.:continue
  for i in 3:
   var a=ids[j+i]
   var b=ids[j+(i+1)%3]
   if old[a].x>old[b].x or (old[a].x==old[b].x and old[a].z>old[b].z):
    var temp=a
    a=b
    b=temp
   var key=Vector4(old[a].x,old[a].z,old[b].x,old[b].z)
   if not section.has(key):section[key]=[]
   section[key].append(Vector4(old[a].y,old[b].y,verts[a].y,verts[b].y))

func check_grade(name,verts,original,ground):
 var center=AREAS.LCK
 var buried=[]
 for ids in [original,ground]:
  var count=0
  for j in range(0,ids.size(),3):
   var p=(verts[ids[j]]+verts[ids[j+1]]+verts[ids[j+2]])/3.
   if absf(p.x-center.x)>=200. or absf(p.z-center.y)>=200.:continue
   var raw=region.raw(p.x,p.z)
   if p.y<raw:
    count+=1
    if not region.land_at(p.x,p.z) or region.upper(p.x,p.z)>-4000. or absf(region.local_walk(p.x,p.z,raw,raw)-raw)>.001:failures+=1
  buried.append(count)
 print("LCK ",name," buried surface centres ",buried[0]," -> ",buried[1])
 if buried[0]!=(15 if name=="road" else 13) or buried[1]:failures+=1

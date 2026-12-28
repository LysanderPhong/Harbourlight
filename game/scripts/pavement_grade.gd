extends RefCounted
# Surveyed pavement only, within 14 m of buried triangle centres. Entries are
# source face count followed by inclusive ranges in the HK02 surface. Leave
# bridge decks, coast modifications and unrelated roads alone.
const PATCHES={
 "d533.walk":[27686,2766,2773,2789,2799,2918,2921,2927,2927,4692,4703,4706,4707,5136,5143,5145,5147,7090,7090,7098,7121,7134,7137,7756,7771,7779,7793,7938,7947,8102,8105,8124,8133,12380,12383,12403,12407,13958,13959,13982,13993,14000,14001,14771,14771,15020,15027,15734,15755,18370,18377,18424,18429,18434,18435,25436,25447,25457,25459],
 "d534.walk":[15260,7969,7975,14464,14473,14477,14489],
 "d776.walk":[7364,703,711,6964,6973],
 "d851.walk":[15688,3735,3739,3916,3917,4088,4091,4096,4103,4116,4131,4208,4223,4229,4231,4468,4487,5234,5249,7676,7701,7737,7739],
 "d1085.walk":[23548,1742,1750,21541,21547],
 "d1148.walk":[18264,5312,5334,5402,5411],
 "d1149.walk":[15934,3932,3952,3970,3971,13812,13815],
 "d1167.walk":[10170,4454,4459,4692,4699,4720,4725,4729,4739,5232,5235,5924,5929],
 "d1230.road":[40340,100,112,156,157,160,183,16224,16235,17692,17692,18332,18364,18404,18405,18408,18410,18412,18431,27196,27211,27580,27583,27586,27586,32457,32457,32459,32471,34896,34896,34900,34900,34904,34904],
 "d1230.walk":[23438,690,693,718,725,876,885,10676,10693,10856,10861,11000,11001,11006,11007,16290,16305,16388,16393,16410,16419,17788,17799,17832,17841,17848,17849,17852,17853],
 "d1231.walk":[24048,8366,8366,8416,8429,8432,8437,10142,10157],
 "d1468.road":[3476,598,599,601,611,996,1003,1100,1107,1264,1287,1880,1891,1893,1895,1898,1899,2220,2251,3244,3312,3314,3315],
 # Lai Chi Kok: 28 land-level triangle centres below the raw terrain.
 # Include both sides of each edge that requires a terrain cut.
 "d1479.road":[24784,1046,1047,7624,7625,8139,8139,8142,8143,8146,8147,8150,8151,8154,8154,8161,8161,8164,8165,8168,8169,8172,8172,9090,9091,9094,9095,9098,9098,9101,9101,9104,9105,9108,9116,21276,21279,21288,21291],
 "d1479.walk":[10354,572,573,2930,2931,4894,4895,4904,4905,5156,5157,5166,5167,5840,5841,7916,7917],
 "d1531.walk":[2820,2086,2095,2760,2769],
 "d1532.walk":[7956,2684,2693],
 "d1776.walk":[9826,8214,8223],
}

# Split in barycentric space so both sides of every seam keep the same UVs.
# Each 12 m terrain cell has a diagonal from (12,0) to (0,12).
static func split(polys:Array,axis:Vector3):
 var first=minf(axis.x,minf(axis.y,axis.z))
 var last=maxf(axis.x,maxf(axis.y,axis.z))
 for i:int in range(floori(first/12.)+1,ceili(last/12.)):
  var line:Vector3=axis-Vector3.ONE*(12.*i)
  for j:int in polys.size():
   var poly:Array=polys[j]
   var low=[]
   var high=[]
   var a:Vector3=poly.back()
   var da:float=line.dot(a)
   for b:Vector3 in poly:
    var db:float=line.dot(b)
    if absf(db)<.00001:db=0.
    if da*db<0.:
     var cut:Vector3=a.lerp(b,da/(da-db))
     low.append(cut)
     high.append(cut)
    if db<=0.:low.append(b)
    if db>=0.:high.append(b)
    a=b
    da=db
   if low.size()>=3 and high.size()>=3:
    polys[j]=low
    polys.append(high)

const SURVEY="res://scripts/pavement_grade.hkd"
static var header:PackedByteArray
static var lookup={}
static var survey_file:FileAccess

# Read just the selected tile, not the entire road graph at startup.
# The offline survey matches exact opposite XZ edges across tile boundaries.
# A version or topology mismatch must never reindex a different surface.
static func join_strips(path:String,key:String,arr:Array)->PackedInt32Array:
 var none=PackedInt32Array()
 if header.is_empty():
  var source=FileAccess.open(SURVEY,FileAccess.READ)
  survey_file=source
  if not source or source.get_buffer(4).get_string_from_ascii()!="PG01":
   header=PackedByteArray([0])
   push_error("Missing pavement survey")
   return none
  var count=source.get_32()
  header=source.get_buffer(count*24)
  for offset in range(0,header.size(),24):lookup[header.decode_u32(offset)]=offset
 var id=path.get_file().get_basename().trim_prefix("d").to_int()*2+int(key=="walk")
 var offset:int=lookup.get(id,-1)
 if offset<0:return none
 var p:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
 if p.size()!=header.decode_u32(offset+4) or arr[Mesh.ARRAY_INDEX].size()!=header.decode_u32(offset+8):
  push_warning("Pavement topology changed: "+path+" "+key)
  return none
 var file:FileAccess=survey_file
 file.seek(header.decode_u32(offset+16))
 var size:int=header.decode_u32(offset+12)
 var buf:PackedByteArray=file.get_buffer(header.decode_u32(offset+20)).decompress(size,FileAccess.COMPRESSION_DEFLATE)
 if buf.size()!=size or size<8:return none
 var weld:int=buf.decode_u32(0)
 var bottom:int=buf.decode_u32(4)
 var start:int=8+weld*2
 for i:int in weld:
  var ix:int=buf.decode_u16(8+i*2)
  p[ix].y=buf.decode_float(start+i*4)
 # Keep original slots and all UV seams. At exposed outside edges only,
 # close the 12–42 cm daylight gap with a downward return below the terrain.
 start+=weld*4
 if bottom:
  var n:PackedVector3Array=arr[Mesh.ARRAY_NORMAL]
  var uv:PackedVector2Array=arr[Mesh.ARRAY_TEX_UV]
  var uv2:PackedVector2Array=arr[Mesh.ARRAY_TEX_UV2]
  var colors:PackedColorArray=arr[Mesh.ARRAY_COLOR]
  var base:int=p.size()
  var length:int=base+bottom
  p.resize(length)
  n.resize(length)
  uv.resize(length)
  uv2.resize(length)
  colors.resize(length)
  for i:int in bottom:
   var ix:int=buf.decode_u16(start+i*2)
   var dst:int=base+i
   p[dst]=p[ix]+Vector3.DOWN*.48
   n[dst]=n[ix]
   uv[dst]=uv[ix]
   uv2[dst]=uv2[ix]
   colors[dst]=colors[ix]
  arr[Mesh.ARRAY_NORMAL]=n
  arr[Mesh.ARRAY_TEX_UV]=uv
  arr[Mesh.ARRAY_TEX_UV2]=uv2
  arr[Mesh.ARRAY_COLOR]=colors
 arr[Mesh.ARRAY_VERTEX]=p
 return buf.slice(start+bottom*2).to_int32_array()

static func conform(path:String,key:String,arr:Array,region,levels:Dictionary={})->bool:
 var sides=join_strips(path,key,arr)
 var cut=correct_grade(path,key,arr,region)
 if cut:levels.clear()
 if sides.is_empty():return cut
 var ground:PackedInt32Array=arr[Mesh.ARRAY_INDEX]
 # Only the side faces retire with distance, never the road surface.
 if not OS.get_cmdline_user_args().has("--full-geometry"):levels[.094]=ground.duplicate()
 ground.append_array(sides)
 arr[Mesh.ARRAY_INDEX]=ground
 return true

static func correct_grade(path:String,key:String,arr:Array,region)->bool:
 var patches:Array=PATCHES.get(path.get_file().get_basename()+"."+key,[])
 if patches.is_empty():return false
 var indices:PackedInt32Array=arr[Mesh.ARRAY_INDEX]
 if indices.size()!=patches[0]*3:return false
 var pos:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
 var additions=PackedInt32Array()
 var normals:PackedVector3Array=arr[Mesh.ARRAY_NORMAL]
 var mapping:PackedVector2Array=arr[Mesh.ARRAY_TEX_UV]
 var atlas:PackedVector2Array=arr[Mesh.ARRAY_TEX_UV2]
 var tint:PackedColorArray=arr[Mesh.ARRAY_COLOR]
 var sum={}
 var touched={}
 # Preserve the average road camber across the new cuts. Using individual
 # split faces for wet reflections makes a visible fan of bright triangles.
 for pair:int in range(1,patches.size(),2):
  for face:int in range(patches[pair],patches[pair+1]+1):
   var a:int=indices[face*3]
   var b:int=indices[face*3+1]
   var c:int=indices[face*3+2]
   var n:Vector3=(pos[b]-pos[a]).cross(pos[c]-pos[a])
   if n.y<0.:n=-n
   if n.y<=.0001:continue
   for index in [a,b,c]:
    touched[index]=true
    sum[pos[index]]=sum.get(pos[index],Vector3.ZERO)+n
 for index in touched:normals[index]=sum[pos[index]].normalized()
 arr[Mesh.ARRAY_NORMAL]=normals
 for pair:int in range(1,patches.size(),2):
  for face:int in range(patches[pair],patches[pair+1]+1):
   var offset:int=face*3
   var a:int=indices[offset]
   var b:int=indices[offset+1]
   var c:int=indices[offset+2]
   var base:Vector3=pos[a]
   var ab:Vector3=pos[b]-base
   var ac:Vector3=pos[c]-base
   if maxf(ab.length(),ac.length())>24.:continue
   var x:Vector3=Vector3(base.x,pos[b].x,pos[c].x)
   var z:Vector3=Vector3(base.z,pos[b].z,pos[c].z)
   var polys=[[Vector3.RIGHT,Vector3.UP,Vector3.BACK]]
   split(polys,x)
   split(polys,z)
   split(polys,x+z)
   if polys.size()==1:continue
   var corrected={}
   var lift=false
   for poly:Array in polys:
    for w:Vector3 in poly:
     if corrected.has(w):continue
     var p:Vector3=base+ab*w.y+ac*w.z
     var floor_y:float=region.raw(p.x,p.z)+.024
     if floor_y>p.y:
      p.y=floor_y
      lift=true
     corrected[w]=p
   if not lift:continue
   var first=true
   for poly:Array in polys:
    var start:int=pos.size()
    for w:Vector3 in poly:
     pos.append(corrected[w])
     normals.append((normals[a]*w.x+normals[b]*w.y+normals[c]*w.z).normalized())
     mapping.append(mapping[a]*w.x+mapping[b]*w.y+mapping[c]*w.z)
     atlas.append(atlas[a]*w.x+atlas[b]*w.y+atlas[c]*w.z)
     tint.append(tint[a]*w.x+tint[b]*w.y+tint[c]*w.z)
    for i:int in range(1,poly.size()-1):
     if first:
      indices[offset]=start
      indices[offset+1]=start+i
      indices[offset+2]=start+i+1
      first=false
     else:
      additions.append(start)
      additions.append(start+i)
      additions.append(start+i+1)
 if additions.is_empty():return false
 indices.append_array(additions)
 arr[Mesh.ARRAY_NORMAL]=normals
 arr[Mesh.ARRAY_TEX_UV]=mapping
 arr[Mesh.ARRAY_TEX_UV2]=atlas
 arr[Mesh.ARRAY_COLOR]=tint
 arr[Mesh.ARRAY_VERTEX]=pos
 arr[Mesh.ARRAY_INDEX]=indices
 return true

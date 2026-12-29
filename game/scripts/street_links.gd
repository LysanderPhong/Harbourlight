extends RefCounted
# Measured spans join the original end rows. Heights, rail clearances and UVs
# are baked once. The street streamer only expands the requested surface.
static var spans={}

static func read_index():
 var raw=FileAccess.get_file_as_bytes("res://scripts/street_links.hkd")
 if raw.size()<4:
  push_error("Missing street link survey")
  return
 var data=raw.slice(4).decompress(raw.decode_u32(0),FileAccess.COMPRESSION_DEFLATE)
 var at=0
 while at<data.size():
  var path="res://world/territory/d%d.hkm"%data.decode_u32(at)
  var rail=data.decode_u32(at+4)==1
  var nv=data.decode_u32(at+8)
  var ni=data.decode_u32(at+12)
  var extra=data.decode_u32(at+16)
  var faces=data.decode_u32(at+20)
  at+=24
  var stop=at+(nv*4 if rail else 0)+extra*28+faces*4
  if stop>data.size():
   push_error("Truncated street links")
   return
  spans[path]=[rail,nv,ni,extra,data.slice(at,stop)]
  at=stop

static func connect_ends(path:String,key:String,arr:Array,nv:int,ni:int,levels:Dictionary):
 if spans.is_empty():read_index()
 if not spans.has(path):return
 var rec:Array=spans[path]
 var rail=key=="track"
 if rail!=rec[0]:return
 if nv!=rec[1] or ni!=rec[2]:
  push_error("Street survey no longer matches "+path)
  return
 var count:int=rec[3]
 var data:PackedByteArray=rec[4]
 var at=0
 var p:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
 var base=p.size()
 if rail:
  var y=data.slice(0,nv*4).to_float32_array()
  for i:int in nv:p[i].y=y[i]
  at=nv*4
 p.append_array(data.slice(at,at+count*12).to_vector3_array())
 arr[Mesh.ARRAY_VERTEX]=p
 at+=count*12
 for channel in [Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TEX_UV2]:
  var uv:PackedVector2Array=arr[channel]
  uv.append_array(data.slice(at,at+count*8).to_vector2_array())
  arr[channel]=uv
  at+=count*8
 var n:PackedVector3Array=arr[Mesh.ARRAY_NORMAL]
 var color:PackedColorArray=arr[Mesh.ARRAY_COLOR]
 n.resize(base+count)
 color.resize(base+count)
 for i:int in range(base,base+count):
  n[i]=Vector3.UP
  color[i]=Color.WHITE
 arr[Mesh.ARRAY_NORMAL]=n
 arr[Mesh.ARRAY_COLOR]=color
 var extra=data.slice(at).to_int32_array()
 # Road returns or grade cuts can already have extended the vertex array.
 for i:int in extra.size():
  if extra[i]>=nv:extra[i]+=base-nv
 var idx:PackedInt32Array=arr[Mesh.ARRAY_INDEX]
 idx.append_array(extra)
 arr[Mesh.ARRAY_INDEX]=idx
 for lod in levels:
  var simplified:PackedInt32Array=levels[lod]
  simplified.append_array(extra)
  levels[lod]=simplified

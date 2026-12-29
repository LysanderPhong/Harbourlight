extends RefCounted

const SURVEY="res://scripts/pavement_grade.hkd"
static var header:PackedByteArray
static var lookup={}
static var survey_file:FileAccess

# Read just the selected tile, not the entire road graph at startup.
# The offline survey joins same-level XZ corners across strip and tile boundaries.
# A version or topology mismatch must never reindex a different surface.
static func join_strips(path:String,key:String,arr:Array,levels:Dictionary)->PackedInt32Array:
 var none=PackedInt32Array()
 if header.is_empty():
  var source=FileAccess.open(SURVEY,FileAccess.READ)
  survey_file=source
  if not source or source.get_buffer(4).get_string_from_ascii()!="PG02":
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
 if buf.size()!=size or size<20:return none
 var weld:int=buf.decode_u32(0)
 var bottom:int=buf.decode_u32(4)
 var replacements:int=buf.decode_u32(8)
 var extra:int=buf.decode_u32(12)
 var added:int=buf.decode_u32(16)
 var start:int=20+weld*2
 for i:int in weld:
  var ix:int=buf.decode_u16(20+i*2)
  p[ix].y=buf.decode_float(start+i*4)
 # Keep original slots and all UV seams. At exposed outside edges only,
 # close the 12–42 cm daylight gap with a downward return below the terrain.
 start+=weld*4
 if bottom or added:
  var n:PackedVector3Array=arr[Mesh.ARRAY_NORMAL]
  var uv:PackedVector2Array=arr[Mesh.ARRAY_TEX_UV]
  var uv2:PackedVector2Array=arr[Mesh.ARRAY_TEX_UV2]
  var colors:PackedColorArray=arr[Mesh.ARRAY_COLOR]
  var base:int=p.size()
  if added:
   levels.clear()
   var at:int=start+bottom*2
   var ids:PackedInt32Array=arr[Mesh.ARRAY_INDEX]
   var first:int=at+replacements*2
   # Preserve original control vertices, replacing only the selected faces.
   for i:int in replacements:
    var dst:int=buf.decode_u16(at+2*i)*3
    for j:int in 3:ids[dst+j]=buf.decode_u32(first+(i*3+j)*4)
   at=first+replacements*12
   ids.append_array(buf.slice(at,at+extra*12).to_int32_array())
   arr[Mesh.ARRAY_INDEX]=ids
   at+=extra*12
   p.append_array(buf.slice(at,at+added*12).to_vector3_array())
   at+=added*12
   # Barycentric weights preserve the active lane mask, UVs and normals
   # across a cut, including junction paint updated after the offline bake.
   var weights=buf.slice(at+added*6,at+added*14).to_vector2_array()
   for i:int in added:
    var a:int=buf.decode_u16(at+i*6)
    var b:int=buf.decode_u16(at+i*6+2)
    var c:int=buf.decode_u16(at+i*6+4)
    var v:float=weights[i].x
    var w:float=weights[i].y
    var u:float=1.-v-w
    n.append((n[a]*u+n[b]*v+n[c]*w).normalized())
    uv.append(uv[a]*u+uv[b]*v+uv[c]*w)
    uv2.append(uv2[a]*u+uv2[b]*v+uv2[c]*w)
    colors.append(colors[a]*u+colors[b]*v+colors[c]*w)
   base+=added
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
 return buf.slice(start+bottom*2+replacements*14+extra*12+added*26).to_int32_array()

# Yuen Long. The turn strips leave three enclosed brick gaps across the
# tram reservation. Finish each side up to the edge of the twin rail bed.
# Section coordinates are metres along / across the measured centreline.
# The two outer sections stop at the existing pedestrian route.
static func rail_crossing(arr:Array,region)->void:
 var xyz:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
 var n:PackedVector3Array=arr[Mesh.ARRAY_NORMAL]
 var uv:PackedVector2Array=arr[Mesh.ARRAY_TEX_UV]
 var uv2:PackedVector2Array=arr[Mesh.ARRAY_TEX_UV2]
 var colors:PackedColorArray=arr[Mesh.ARRAY_COLOR]
 var ids:PackedInt32Array=arr[Mesh.ARRAY_INDEX]
 var origin=Vector2(-14147.76,-16619.205)
 var along=Vector2(.640184,-.768221)
 var across=Vector2(-along.y,along.x)
 for spec in [Vector4(-.85,6.19,-7.04,-3.32),Vector4(-.97,6.4,3.3,8.28),
              Vector4(9.48,15.51,-7.16,-3.31),Vector4(9.57,15.34,3.31,8.27),
              Vector4(18.64,25.85,-7.19,-3.29),Vector4(18.48,25.48,3.29,8.15),
              Vector4(-1.22,6.49,14.45,17.14),Vector4(9.78,15.38,14.49,17.38),
              # Hairline wedges between the divergent side-road kerbs.
              Vector4(4.58,4.97,11.26,14.45),Vector4(7.93,9.57,6.92,7.2),
              Vector4(15.34,16.93,6.76,7.07),Vector4(-4.95,-1.3,22.41,23.03),
              Vector4(.18,1.72,21.21,23.01)]:
  var steps=ceili(spec.y-spec.x)
  var rows=ceili(spec.w-spec.z)
  var start=xyz.size()
  for j in range(rows+1):
   var t=lerpf(spec.z,spec.w,float(j)/rows)
   for i in range(steps+1):
    var s=lerpf(spec.x,spec.y,float(i)/steps)
    var v=origin+along*s+across*t
    # Recess the infill beneath the two surveyed roads and rail bed.
    xyz.append(Vector3(v.x,region.raw(v.x,v.y)+.038,v.y))
    n.append(Vector3.UP)
    colors.append(Color(0.,1.,0.,0.))
    uv.append(Vector2(t+22.,s))
    uv2.append(Vector2(44.,1.5))
    if j and i:
     var k=start+j*(steps+1)+i
     ids.append_array(PackedInt32Array([k-steps-2,k-steps-1,k,k-steps-2,k,k-1]))
 arr[Mesh.ARRAY_VERTEX]=xyz
 arr[Mesh.ARRAY_NORMAL]=n
 arr[Mesh.ARRAY_TEX_UV]=uv
 arr[Mesh.ARRAY_TEX_UV2]=uv2
 arr[Mesh.ARRAY_COLOR]=colors
 arr[Mesh.ARRAY_INDEX]=ids

static func conform(path:String,key:String,arr:Array,region,levels:Dictionary={})->bool:
 var count:int=arr[Mesh.ARRAY_INDEX].size()
 var yuen_long=path=="res://world/territory/d839.hkm" and key=="road" and count==121092 and arr[Mesh.ARRAY_VERTEX].size()==36558
 var sides=join_strips(path,key,arr,levels)
 if yuen_long:
  levels.clear()
  rail_crossing(arr,region)
 if sides.is_empty():return arr[Mesh.ARRAY_INDEX].size()!=count
 var ground:PackedInt32Array=arr[Mesh.ARRAY_INDEX]
 # Only the side faces retire with distance, never the road surface.
 if not OS.get_cmdline_user_args().has("--full-geometry"):levels[.094]=ground.duplicate()
 ground.append_array(sides)
 arr[Mesh.ARRAY_INDEX]=ground
 return true

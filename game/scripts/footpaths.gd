extends RefCounted
# Compact occupancy samples share their source outline with the pavement mesh.
# In particular, curbs stop at side streets. The feet ride a short ramp across the lip.
const N=540
const BYTES=N*N/8
var data=PackedByteArray()
var blocks={}
var meshes={}
var recent=[]
var suburban=preload("res://scripts/street_kerbs.gd").new()
func build():
 suburban.load_index()
 var src=FileAccess.get_file_as_bytes("res://world/curbstones.hkd")
 data=src.slice(4).decompress(src.decode_u32(0),FileAccess.COMPRESSION_DEFLATE)
 var ptr=0
 while ptr<data.size():
  var key=Vector2i(data.decode_s16(ptr),data.decode_s16(ptr+2))
  var nv=data.decode_u32(ptr+4)
  var ni=data.decode_u32(ptr+8)
  ptr+=12
  blocks[key]=ptr
  ptr+=BYTES+nv*20+ni*4
func piece(key:Vector2i,holder:Node,material:Material):
 suburban.piece(key,holder,material)
 if not blocks.has(key):return
 if not meshes.has(key):
  var start=blocks[key]
  var v=data.decode_u32(start-8)
  var ni=data.decode_u32(start-4)
  var arr=[]
  arr.resize(Mesh.ARRAY_MAX)
  var ptr=start+BYTES
  arr[Mesh.ARRAY_VERTEX]=data.slice(ptr,ptr+v*12).to_vector3_array()
  ptr+=v*12
  arr[Mesh.ARRAY_TEX_UV]=data.slice(ptr,ptr+v*8).to_vector2_array()
  ptr+=v*8
  arr[Mesh.ARRAY_INDEX]=data.slice(ptr,ptr+ni*4).to_int32_array()
  var m=ArrayMesh.new()
  m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
  m.surface_set_material(0,material)
  meshes[key]=m
  recent.append(key)
  if recent.size()>83:meshes.erase(recent.pop_front())
 var mi=MeshInstance3D.new()
 mi.mesh=meshes[key]
 mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 mi.layers=1
 holder.add_child(mi)
func at(i:int,j:int)->float:
 var tx=floori(float(i)/float(N))
 var tz=floori(float(j)/float(N))
 var offset=blocks.get(Vector2i(tx,tz),-1)
 if offset<0:return .0
 var cell=(j-tz*N)*N+(i-tx*N)
 return float((data[offset+(cell>>3)]>>(cell&7))&1)
func rise(x:float,z:float)->float:
 var u=x*3.-.5
 var v=z*3.-.5
 var i=floori(u)
 var j=floori(v)
 var tx=floori(float(i)/float(N))
 var tz=floori(float(j)/float(N))
 var col=i-tx*N
 var row=j-tz*N
 if col==N-1 or row==N-1:
  var a=lerpf(at(i,j),at(i+1,j),u-i)
  var b=lerpf(at(i,j+1),at(i+1,j+1),u-i)
  return smoothstep(.082,.821,lerpf(a,b,v-j))*.096
 # All four corners share one cell directory lookup except at tile seams.
 var offset:int=blocks.get(Vector2i(tx,tz),-1)
 if offset<0:return .0
 var lo=row*N+col
 var hi=lo+N
 var tl=(data[offset+(lo>>3)]>>(lo&7))&1
 var tr=(data[offset+((lo+1)>>3)]>>((lo+1)&7))&1
 var bl=(data[offset+(hi>>3)]>>(hi&7))&1
 var br=(data[offset+((hi+1)>>3)]>>((hi+1)&7))&1
 if tl==tr and tl==bl and tl==br:return float(tl)*.096
 var top=lerpf(tl,tr,u-i)
 var bottom=lerpf(bl,br,u-i)
 return smoothstep(.082,.821,lerpf(top,bottom,v-j))*.096

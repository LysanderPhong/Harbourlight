extends RefCounted
# Read-only district inserts. Each street cell is independently compressed.
# Every transform is already in GPU order (three rows of four floats).
var directory={}
var catalog=[]
var stream=PackedByteArray()
var populated=0
var batches=0
var maximum_us=0

func build(library):
 var path="res://world/joinery.hkd"
 if not FileAccess.file_exists(path) or OS.get_cmdline_user_args().has("--no-joinery"):return
 stream=FileAccess.get_file_as_bytes(path)
 var header=stream.decode_u32(0)
 var data=JSON.parse_string(stream.slice(4,4+header).get_string_from_utf8())
 for row in data:
  catalog.append([library.model(row[0]),library.model(row[1]),float(row[2]),float(row[3]),bool(row[4])])
 var i=4+header
 while i<stream.size():
  var key=Vector2i(stream.decode_s16(i),stream.decode_s16(i+2))
  var raw=stream.decode_u32(i+4)
  var packed=stream.decode_u32(i+8)
  directory[key]=Vector3i(i+12,packed,raw)
  i+=12+packed

func fill(parent:Node3D,key:Vector2i,quality:int,city):
 if not directory.has(key):return
 var mark=Time.get_ticks_usec()
 var entry:Vector3i=directory[key]
 var data=stream.slice(entry.x,entry.x+entry.y).decompress(entry.z,FileAccess.COMPRESSION_DEFLATE)
 var i=0
 while i<data.size():
  var kind=int(data.decode_u32(i))
  var size=int(data.decode_u32(i+4))
  var asset=catalog[kind]
  i+=8
  if quality==0 and asset[2]<140.:
   i+=size
   continue
  var count=size/48
  var array=city.trim_detail(data.slice(i,i+size).to_float32_array(),12,key)
  count=array.size()/12
  i+=size
  if count==0:continue
  var ratio=[.417,.768,1.242][quality]
  if quality==2 and kind in [0,1,6,7,8]:ratio=1.43
  for level in (1 if quality==0 else 2):
   var mm=MultiMesh.new()
   mm.transform_format=MultiMesh.TRANSFORM_3D
   mm.mesh=asset[level]
   mm.instance_count=count
   mm.buffer=array
   var mi=MultiMeshInstance3D.new()
   mi.multimesh=mm
   mi.layers=10 if level==0 else 2
   mi.visibility_range_end=asset[2+level]*ratio
   mi.visibility_range_end_margin=4. if level==0 else 2.12
   if level>0 or quality==0 or not asset[4]:mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   parent.add_child(mi)
   batches+=1
  populated+=count
 maximum_us=maxi(maximum_us,Time.get_ticks_usec()-mark)

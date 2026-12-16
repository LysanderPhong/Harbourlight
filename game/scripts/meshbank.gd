extends RefCounted
# Precomputed edge-error streams are optional. The first level of every surface
# remains in its original file and is always used near the camera.
var offsets={}
var data=PackedByteArray()
var active=0
var count=0
func _init():
 if OS.get_cmdline_user_args().has("--full-geometry"):return
 var path="res://world/reduction.hkd"
 if not FileAccess.file_exists(path):return
 var source=FileAccess.get_file_as_bytes(path)
 data=source.slice(4).decompress(source.decode_u32(0),FileAccess.COMPRESSION_DEFLATE)
 var p=0
 while p<data.size():
  var length=data.decode_u32(p)
  var levels=data.decode_u32(p+4)
  p+=8
  var key=data.slice(p,p+length).get_string_from_ascii()
  var table={}
  p+=length
  for i in levels:
   var surface=data.decode_u32(p)
   var start_count=data.decode_u32(p+16)
   if not table.has(surface):table[surface]=[]
   table[surface].append(p)
   p+=24+start_count*4
  offsets[key]=table

func lookup(key:String,surface:int,v:int,ni:int)->Dictionary:
 var answer={}
 if not offsets.has(key):return answer
 for p in offsets[key].get(surface,[]):
  if v!=data.decode_u32(p+8) or ni!=data.decode_u32(p+12):return {}
  var edge=data.decode_float(p+4)
  var size=data.decode_u32(p+16)
  if size>=ni or size==0:continue
  answer[edge]=data.slice(p+24,p+24+size*4).to_int32_array()
  count+=1
 if not answer.is_empty():active+=1
 return answer

static func normalized_colors(raw:PackedByteArray,v:int)->PackedColorArray:
 # Image.convert performs the same normalized unsigned-byte-to-float expansion
 # as Color8. A small amount of row padding avoids a loop over millions of vertices.
 if v<1:return PackedColorArray()
 var w=512 if v>8192 else v
 var h=(v+w-1)/w
 if w*h!=v:raw.resize(w*h*4)
 var img=Image.create_from_data(w,h,false,Image.FORMAT_RGBA8,raw)
 img.convert(Image.FORMAT_RGBAF)
 var a=img.get_data().to_color_array()
 if w*h!=v:a.resize(v)
 return a


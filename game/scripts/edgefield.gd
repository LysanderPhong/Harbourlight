extends RefCounted
# A moving 3x3 cache. Each 180 metre tile contains signed measurements to
# the physical edge of the walkway. A one-texel halo gives neighbouring
# blocks exactly the same interpolant even when the driver changes streets.
const GRID=512
const M=GRID+2
const SIZE=M*M
var source:PackedByteArray
var index={}
var held:Array[Image]=[]
var slots={}
var empty:Image
var tex:Texture2DArray
var input:ShaderMaterial
var center=Vector2i(888,888)
var pending=[]
var updates=0
var active=false
func read(key:Vector2i)->Image:
 if not index.has(key):return empty
 var span:Vector2i=index[key]
 var buf=source.slice(span.x,span.y).decompress(SIZE,FileAccess.COMPRESSION_DEFLATE)
 if buf.size()!=SIZE:
  push_error("Kerb tile is incomplete %s"%str(key))
  return empty
 return Image.create_from_data(M,M,false,Image.FORMAT_R8,buf)
func load_field(mat):
 input=mat
 source=FileAccess.get_file_as_bytes("res://world/edges.hkd")
 if source.size()<8 or source.decode_u32(4)!=GRID:return
 var cursor=8
 while cursor<source.size():
  var key=Vector2i(source.decode_s16(cursor),source.decode_s16(cursor+2))
  var end=cursor+8+source.decode_u32(cursor+4)
  index[key]=Vector2i(cursor+8,end)
  cursor=end
 if cursor!=source.size() or index.is_empty():return
 empty=Image.create_empty(M,M,false,Image.FORMAT_R8)
 empty.fill(Color.WHITE)
 for i in 9:held.append(empty)
 active=true
func coordinate(cell:Vector2i)->int:
 return posmod(cell.x,3)+posmod(cell.y,3)*3
func upload(cell:Vector2i):
 var id=coordinate(cell)
 var field=read(cell)
 slots[id]=cell
 if held[id]!=field:
  held[id]=field
  if tex!=null:tex.update_layer(field,id)
  updates+=1
func follow(pos:Vector3,force:bool=false):
 if not active:return
 var c=Vector2i(floori(pos.x/180.),floori(pos.z/180.))
 if c!=center:
  center=c
  pending.clear()
  for y in range(c.y-1,c.y+2):
   for x in range(c.x-1,c.x+2):
    var cell=Vector2i(x,y)
    if slots.get(coordinate(cell))!=cell:pending.append(cell)
  # Each stale layer is at least 180 m away in a normal driving step.
  # The outer fade ends before 148 m. A warp invalidates every slice.
  if pending.size()>5 or held.size()!=slots.size():force=true
  input.set_shader_parameter("road_center",Vector2(c))
 if pending.is_empty():return
 if force:
  for key in pending:upload(key)
  pending.clear()
  if tex==null and DisplayServer.get_name()!="headless":
   tex=Texture2DArray.new()
   if tex.create_from_images(held)!=OK:
    tex=null
    active=false
    return
   input.set_shader_parameter("distances",tex)
   input.set_shader_parameter("edges_ready",true)
 else:upload(pending.pop_back())

extends RefCounted
# 128 square samples of the existing 12 m height field. Keep both bytes
# so a large regional altitude does not quantize the street-level reveal.
const SIZE=128
var last=Vector2i(99999,99999)
var terrain:ImageTexture

func follow(city,cell:Vector2i):
 if cell==last or DisplayServer.get_name()=="headless":return
 var region=city.region
 if not region.enabled or region.levels.is_empty():return
 var centre=Vector2(cell)*256.+Vector2.ONE*128.
 var zero=Vector2(region.ORIGIN_X,region.ORIGIN_Z)
 var top_left=Vector2i(((centre-zero)/12.).floor())-Vector2i.ONE*(SIZE/2)
 top_left=top_left.clamp(Vector2i.ZERO,Vector2i(region.X_COUNT,region.Z_COUNT)-Vector2i.ONE*SIZE)
 var base=zero+Vector2(top_left)*12.
 var mat=city.library.mats.facade
 if not terrain or mat.get_shader_parameter("grade_origin")!=base:
  var values=PackedByteArray()
  for row in SIZE:
   var offset=2*(top_left.x+(top_left.y+row)*region.X_COUNT)
   values.append_array(region.levels.slice(offset,offset+SIZE*2))
  var img=Image.create_from_data(SIZE,SIZE,false,Image.FORMAT_RG8,values)
  if not terrain:
   terrain=ImageTexture.create_from_image(img)
   mat.set_shader_parameter("grade_map",terrain)
  else:terrain.update(img)
  mat.set_shader_parameter("grade_origin",base)
 last=cell

extends RefCounted
# Anchor the evergreen belt to the same surveyed metres as playable terrain.
# One instanced draw per 512 m cell. Short-distance planting is separate.
static func populate(root:Node3D,bank,woods=null):
 var raw=FileAccess.get_file_as_bytes("res://world/forest.hkd")
 if raw.size()<5:return
 var data=raw.slice(4).decompress(raw.decode_u32(0),FileAccess.COMPRESSION_DEFLATE)
 var tile_pack=FileAccess.get_file_as_bytes("res://world/thicket.hkd")
 if tile_pack.size()<5:return
 var field=tile_pack.slice(4).decompress(tile_pack.decode_u32(0),FileAccess.COMPRESSION_DEFLATE)
 var cover=Image.create_from_data(512,512,false,Image.FORMAT_RGBA8,field)
 cover.generate_mipmaps()
 bank.mats.crown.set_shader_parameter("broadleaf",ImageTexture.create_from_image(cover))
 var trunk=bank.model("treetop")
 var offset=0
 while offset+8<=data.size():
  var x=data.decode_s16(offset)
  var z=data.decode_s16(offset+2)
  var size=data.decode_u32(offset+4)
  offset+=8
  if size>8192 or size<1 or offset+64*size>data.size():break
  var set_of_trees=MultiMesh.new()
  set_of_trees.transform_format=MultiMesh.TRANSFORM_3D
  set_of_trees.use_custom_data=true
  set_of_trees.mesh=trunk
  set_of_trees.instance_count=size
  var transforms=data.slice(offset,offset+64*size).to_float32_array()
  set_of_trees.buffer=transforms
  if woods:woods.remember(Vector2i(x,z),Vector2(x,z)*512.,512.,transforms)
  offset+=64*size
  var grove=MultiMeshInstance3D.new()
  grove.name="Evergreen_%s_%s"%[x,z]
  grove.multimesh=set_of_trees
  grove.layers=2
  grove.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  grove.visibility_range_end=8200.
  grove.visibility_range_end_margin=180.
  root.add_child(grove)
  grove.set_instance_shader_parameter("closed_canopy",1.)

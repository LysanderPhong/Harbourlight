extends RefCounted
# The same projection is visible both on foot and from a seat.
var material:ShaderMaterial
var clock=.0
var scene=-1
var backdrop:ShaderMaterial
var spill=[]
func read_field(filename):
 var bytes=FileAccess.get_file_as_bytes("res://world/"+filename+".hkd")
 var w=bytes.decode_u32(0)
 var h=bytes.decode_u32(4)
 var channels=bytes.decode_u32(8)
 var im=Image.create_from_data(w,h,false,Image.FORMAT_R8 if channels==1 else Image.FORMAT_RG8,bytes.slice(12).decompress(w*h*channels,FileAccess.COMPRESSION_DEFLATE))
 im.generate_mipmaps()
 return ImageTexture.create_from_image(im)
func load_show(e,b,slug:String):
 if slug=="planetarium":
  if not b.mats.has("dome"):
   b.create("dome",preload("res://shaders/dome.gdshader"),{"stars":read_field("cluster"),"galaxy":read_field("coldgas"),"grain":b.tex("flow.png")})
  material=b.mats.dome
  e.g.air.env.ambient_light_color=Color("9ab7e6")
  e.g.air.env.ambient_light_energy=.473
  backdrop=b.mats[slug]
  for z in [-4.2,2.1,6.18]:
   var glow=OmniLight3D.new()
   glow.position=Vector3(.0,5.163,z)
   glow.omni_range=10.983
   glow.omni_attenuation=1.4
   glow.light_energy=.937
   glow.light_specular=.64
   glow.light_size=1.41
   e.room.add_child(glow)
   spill.append(glow)
  e.g.air.env.glow_intensity=.628
 if material:advance(.0,0)
func advance(dt:float,index:int):
 if not material:return
 if index!=scene:
  scene=index
  clock=.0
  material.set_shader_parameter("show",scene)
  if backdrop:
   var rgb=[Vector3(.376,.447,.682),Vector3(.243,.341,.563),Vector3(.624,.341,.265),Vector3(.331,.491,.654)][scene]
   backdrop.set_shader_parameter("screenwash",rgb)
   for lamp in spill:
    lamp.light_color=Color(rgb.x,rgb.y,rgb.z).linear_to_srgb()
 clock=fmod(clock+dt,2700.)
 material.set_shader_parameter("seconds",clock)


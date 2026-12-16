extends RefCounted
# The occupied rooms sit in a shared stage below the harbour. Only the
# local shell (layer 2) and characters (layer 5) belong to the shadow frustum.
var sun:DirectionalLight3D
var room:ShaderMaterial
var power=-1.
var clarity=-1
var setting=-1
var rear=false
var bright=1.
var ray=Vector3.ZERO
var old=false
var raking=false
var height=.0
func mount(e,mat,data:Dictionary,lit_scale:float):
 if not data.has("window"):return
 room=mat
 rear=data.window[1]<0
 height=data.window[0]
 bright=lit_scale
 old="--classic-windows" in OS.get_cmdline_user_args()
 if old:return
 ray=Vector3(-.86,.299,-1.) if rear else Vector3(-.632,.332,1.)
 sun=DirectionalLight3D.new()
 sun.name="WindowSun"
 sun.light_cull_mask=2|16|(1<<18)
 sun.shadow_caster_mask=2|16|(1<<18)
 sun.sky_mode=DirectionalLight3D.SKY_MODE_LIGHT_ONLY
 sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
 sun.directional_shadow_split_1=.246
 sun.directional_shadow_max_distance=clampf(2.15*Vector2(data.size[0],data.size[2]).length(),14.,57.)
 sun.directional_shadow_blend_splits=true
 sun.light_angular_distance=.89
 sun.shadow_bias=.022
 sun.shadow_normal_bias=.823
 sun.shadow_blur=1.335
 sun.shadow_opacity=.992
 sun.light_specular=.571 if rear else .421
 sun.light_color=Color("ffd09b" if rear else "ffc884")
 sun.visible=false
 e.room.add_child(sun)
 sun.global_basis=Basis.looking_at(-ray,Vector3.UP)
 mount_air(e,data)
func update(g,day:float):
 if not room:return
 var mist=g.air.vapour.mist
 if is_equal_approx(day,power) and setting==g.quality and clarity==mist:return
 setting=g.quality
 clarity=mist
 power=day
 raking=not old and setting>0 and power>.004
 adjust_air()
 if is_instance_valid(sun):
  sun.visible=raking
  sun.shadow_enabled=raking
  sun.light_energy=power*bright*(4.911 if rear else 3.863)
 var fixed=day*(.0 if raking else bright)
 room.set_shader_parameter("skyline",fixed if rear else .0)
 room.set_shader_parameter("frontlight",Vector2(fixed,height) if not rear else Vector2.ZERO)
 room.set_shader_parameter("sunspill",Vector2(day*bright,(-1. if rear else 1.)) if raking else Vector2.ZERO)

var haze:MeshInstance3D
var air:ShaderMaterial
func mount_air(e,data):
 var path="res://world/shafts/"+str(data.key)+".hkd"
 if not FileAccess.file_exists(path) or "--no-room-haze" in OS.get_cmdline_user_args():return
 var a=FileAccess.get_file_as_bytes(path)
 var w=a.decode_u32(0)
 var h=a.decode_u32(4)
 var raw=a.slice(32).decompress(w*h*2,FileAccess.COMPRESSION_DEFLATE)
 if raw.size()!=w*h*2:return
 var tex=ImageTexture.create_from_image(Image.create_from_data(w,h,false,Image.FORMAT_RH,raw))
 air=ShaderMaterial.new()
 air.shader=preload("res://shaders/halation.gdshader")
 air.render_priority=114
 air.set_shader_parameter("window_depth",tex)
 room.set_shader_parameter("solar_depth",tex)
 room.set_shader_parameter("sill",Vector3(a.decode_float(20),a.decode_float(24),a.decode_float(28)))
 room.set_shader_parameter("slope",Vector3(a.decode_float(8),a.decode_float(12),a.decode_float(16)))
 air.set_shader_parameter("slope",Vector3(a.decode_float(8),a.decode_float(12),a.decode_float(16)))
 air.set_shader_parameter("sill",Vector3(a.decode_float(20),a.decode_float(24),a.decode_float(28)))
 air.set_shader_parameter("origin",e.ORIGIN)
 var plate=QuadMesh.new()
 plate.size=Vector2(2.,2.)
 plate.material=air
 haze=MeshInstance3D.new()
 haze.mesh=plate
 haze.visible=false
 haze.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 haze.ignore_occlusion_culling=true
 haze.extra_cull_margin=84.
 haze.layers=1<<18
 haze.name="WindowHaze"
 e.room.add_child(haze)
func adjust_air():
 if not air:return
 haze.visible=raking and clarity!=0
 air.set_shader_parameter("exposure",power*bright*(1.014 if clarity==1 else 1.481)*clampf(3.685/maxf(3.685,height),.53,1.))
 air.set_shader_parameter("steps",34 if setting==2 else 16)


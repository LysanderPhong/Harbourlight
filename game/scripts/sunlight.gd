extends RefCounted
# Spectral response of the western sun. Preserve the other times of day.
const ATMOSPHERE=["通透","微雾","云隙光"]
var mist:int=1
const DIR=Vector3(-13.17,-75.2,.0)
var sheet:MeshInstance3D
var shafts:ShaderMaterial
var sunline:Texture2D
var bank_light:Texture2D
var linked=false
func cloud():
 if bank_light:return
 var block=FileAccess.get_file_as_bytes("res://world/billow.hkd")
 var w=block.decode_u32(0)
 var h=block.decode_u32(4)
 var bins=block.slice(8).decompress(w*h*4,FileAccess.COMPRESSION_DEFLATE)
 bank_light=ImageTexture.create_from_image(Image.create_from_data(w,h,false,Image.FORMAT_RGBA8,bins))

func cache():
 if sunline:return
 var raw=FileAccess.get_file_as_bytes("res://world/sunline.hkd")
 var buffer=raw.slice(4).decompress(raw.decode_u32(0),FileAccess.COMPRESSION_DEFLATE)
 var im=Image.create_from_data(4096,2304,false,Image.FORMAT_RG8,buffer)
 sunline=ImageTexture.create_from_image(im)

func setup(a):
 cache()
 if not sheet:
  sheet=MeshInstance3D.new()
  sheet.name="HarbourMist"
  sheet.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  sheet.ignore_occlusion_culling=true
  sheet.layers=1<<18
  sheet.extra_cull_margin=2800.
  var rect=QuadMesh.new()
  rect.size=Vector2(2.,2.)
  sheet.mesh=rect
  sheet.position.z=-1.111
  a.camera.add_child(sheet)
  shafts=ShaderMaterial.new()
  shafts.shader=preload("res://shaders/crepuscular.gdshader")
  shafts.set_shader_parameter("occlusion",sunline)
  shafts.set_shader_parameter("patch",a.bank.tex("flow.png"))
  shafts.render_priority=119
  rect.material=shafts
 linked=true

func connect_sky(m,b,dir:Vector3,active:bool):
 cloud()
 m.set_shader_parameter("bank_light",bank_light)
 m.set_shader_parameter("amber",1. if active else .0)
 m.set_shader_parameter("solar",dir)
 m.set_shader_parameter("mountain_sky",b.tex("estuary.hdr"))
 m.set_shader_parameter("marine_sky",b.tex("alize.hdr"))
 m.set_shader_parameter("occlusion",sunline)

var haze_scale=1.
var beam_scale=1.
func calibrate(a):
 if a.indoors or a.clock_id!=1 or not shafts:return
 # Rain contributes its own optical depth even at the minimum mist level.
 a.env.fog_density=[.000072,.000126,.000164][mist]*haze_scale+.000581*a.showers
 shafts.set_shader_parameter("power",[.235,.422,.481][mist]*beam_scale*(1.-a.showers*.737))

func switch(a):
 var on=a.clock_id==1
 var shower=a.showers
 if on and not linked:setup(a)
 if sheet:sheet.visible=on and not a.indoors and a.quality>=1
 if on:
  var env=a.env
  env.sky_rotation=Vector3.ZERO
  env.background_energy_multiplier=0.50
  env.tonemap_white=5.87
  env.ambient_light_color=Color("a7bfd1")
  env.ambient_light_energy=.406
  env.ambient_light_energy*=1.-.087*shower
  env.fog_light_color=Color("c1bcb7").lerp(Color("838d95"),shower)
  env.fog_light_energy=.386
  calibrate(a)
  env.fog_aerial_perspective=.098
  env.fog_sky_affect=.042+shower*.22
  env.fog_sun_scatter=.021
  env.glow_intensity=.332
  env.adjustment_contrast=1.078-.022*shower
  env.adjustment_saturation=1.065-.035*shower
  a.sun.light_specular=.548
  a.sun.light_energy=2.157*(1.-.741*shower)
  a.sun.light_color=Color("ffdcac")
  a.sun.light_angular_distance=.884
  a.sun.rotation_degrees=DIR
  shafts.set_shader_parameter("source",a.sun.global_basis.z.normalized())
  shafts.set_shader_parameter("count",48 if a.quality==2 else 24)
  shafts.set_shader_parameter("density",[.49,.83,.776][mist])
  shafts.set_shader_parameter("feature",[.51,.74,1.][mist])
  shafts.set_shader_parameter("silver",[.41,.82,1.346][mist])
  shafts.set_shader_parameter("scattering",[.393,.872,1.574][mist])
 else:
  a.sun.light_specular=.81
  a.env.tonemap_white=6.
  a.env.fog_aerial_perspective=.27
  a.env.fog_sun_scatter=.035
  a.sun.light_angular_distance=.59
 var dir=a.sun.global_basis.z.normalized()
 a.bank.mats.sea.set_shader_parameter("sun_dir",dir)
 if not linked:return
 for m in [a.sky_mat,a.bank.mats.sea,a.bank.mats.facade,a.bank.mats.city_detail,a.bank.mats.casting,a.bank.mats.return_wall,a.bank.mats.streetglass,a.bank.mats.hill,a.bank.mats.crown,a.bank.mats.ground,a.bank.mats.terrain,a.bank.mats.road,a.bank.mats.walk,a.bank.mats.track,a.bank.mats.runway]:
  connect_sky(m,a.bank,dir,on)
 if a.bank.mats.has("ramp"):
  for key in a.bank.RAMP:connect_sky(a.bank.mats[key],a.bank,dir,on)
 if a.glazing:a.glazing.refresh_environment()

func indoor(enabled:bool,a):
 if sheet:sheet.visible=not enabled and a.clock_id==1 and a.quality>0

# Independent high and low winds. The cloud bank moves in angular units
# measured at the observer, the sea-level aerosol field in world metres.
# One shared GPU value keeps the water, curtain walls and sky aligned.
var drift_clock=.0
var advection=Vector4.ZERO
static func current(t:float)->Vector4:
 var q=TAU*t/372.
 var sky=.0247*sin(2.*q)+.0031*sin(5.*q)
 var vertical=.00121*sin(3.*q)+.00038*sin(8.*q)
 var x=29.7*sin(3.*q)+7.61*sin(5.*q)
 var z=11.28*sin(4.*q)-4.31*sin(2.*q)
 return Vector4(sky,vertical,x,z)
func wind(dt:float):
 drift_clock=fposmod(drift_clock+dt,372.)
 advection=current(drift_clock)
 RenderingServer.global_shader_parameter_set("marine_drift",advection)

extends Node3D
# Lighting states use photographed skies with a shared reflection environment.
const LABELS=["晴日  14:30","落日  18:21","蓝调  18:54","夜色  21:10"]
const FILES=["day.jpg","amber.jpg","evening.jpg","night.jpg"]
var bank
var camera:Camera3D
var env:Environment
var sun:DirectionalLight3D
var sky_mat:ShaderMaterial
var mirror:SubViewport
var reflected:Camera3D
var water:MeshInstance3D
var quality=2
var clock_id=-1
var indoors=false
var indoor_id=-1
var night:float=0.
var frame=0
var motion=Vector3.ZERO
var old_position=Vector3(99999,0,0)
var old_forward=Vector3.ZERO
var water_visible=true
var detailed_water=false
const WEATHER_LABELS=["雨后","小雨","大雨"]
var weather=0
var showers=0.
var shader_rain:ShaderMaterial
var rain:MultiMeshInstance3D
var rain_time=.0
var threshold
var old_wind=Vector3.INF
var water_heading=Vector3.ZERO
var hidden_sea=false
var check_in=0.
var water_quality=0
var rayglass
var road_view
var glazing
var vapour=preload("res://scripts/sunlight.gd").new()

func build_glazing(city):
 glazing=preload("res://scripts/glazing.gd").new()
 add_child(glazing)
 glazing.build(self,city)
 road_view=preload("res://scripts/wetroad.gd").new()
 add_child(road_view)
 road_view.build(self,city)
 rayglass=preload("res://scripts/rayglass.gd").new()
 add_child(rayglass)
 rayglass.build(self)
 if OS.get_cmdline_user_args().has("--rt"):rayglass.request(true,false)

func build(b, cam:Camera3D, q:int=2, t:int=1):
 bank=b
 camera=cam
 env=Environment.new()
 env.background_mode=Environment.BG_SKY
 env.sky=Sky.new()
 sky_mat=ShaderMaterial.new()
 sky_mat.shader=preload("res://shaders/sky.gdshader")
 env.sky.sky_material=sky_mat
 env.sky.radiance_size=Sky.RADIANCE_SIZE_512
 env.sky.process_mode=Sky.PROCESS_MODE_QUALITY
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
 env.ambient_light_sky_contribution=.65
 env.tonemap_mode=Environment.TONE_MAPPER_ACES
 env.tonemap_white=6.0
 env.glow_enabled=true
 env.glow_intensity=.39
 env.glow_strength=.939
 env.glow_bloom=.02
 env.glow_hdr_threshold=1.08
 env.glow_hdr_scale=.86
 env.glow_hdr_luminance_cap=4.5
 env.glow_blend_mode=Environment.GLOW_BLEND_MODE_SCREEN
 env.fog_enabled=true
 env.fog_mode=Environment.FOG_MODE_EXPONENTIAL
 env.fog_depth_begin=54.
 env.fog_depth_end=6600.
 env.fog_aerial_perspective=.39
 env.fog_sky_affect=.032
 env.fog_sun_scatter=.035
 env.adjustment_enabled=true
 env.adjustment_contrast=1.12
 env.adjustment_saturation=1.135
 env.adjustment_brightness=1.01
 env.ssao_radius=1.23
 env.ssao_intensity=2.07
 env.ssao_power=1.76
 env.ssao_light_affect=.59
 env.ssao_detail=1.0
 env.ssr_max_steps=78
 env.ssr_depth_tolerance=.221
 var w=WorldEnvironment.new()
 w.environment=env
 add_child(w)
 sun=DirectionalLight3D.new()
 sun.light_angular_distance=.59
 sun.light_specular=.81
 sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
 sun.directional_shadow_blend_splits=true
 sun.shadow_bias=.018
 sun.shadow_normal_bias=.62
 sun.shadow_blur=1.12
 sun.shadow_opacity=.96
 sun.sky_mode=DirectionalLight3D.SKY_MODE_LIGHT_ONLY
 add_child(sun)
 water=MeshInstance3D.new()
 water.mesh=preload("res://scripts/tide.gd").surface(bank.mats.sea)
 if not OS.get_cmdline_user_args().has("--simple-sea"):
  detailed_water=preload("res://scripts/tide.gd").spectrum(bank.mats.sea)
 water.custom_aabb=AABB(Vector3(-57900.,-2.,-57900.),Vector3(115800.,4.,115800.))
 water.position.y=-1.92
 water.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 water.layers=1
 add_child(water)
 mirror=SubViewport.new()
 mirror.own_world_3d=false
 mirror.render_target_update_mode=SubViewport.UPDATE_DISABLED
 mirror.disable_3d=false
 mirror.canvas_cull_mask=0
 mirror.positional_shadow_atlas_size=0
 mirror.mesh_lod_threshold=1.913
 add_child(mirror)
 reflected=Camera3D.new()
 reflected.cull_mask=2
 reflected.near=.35
 reflected.far=6400.
 mirror.add_child(reflected)
 # All reflected views now read the *same* interpolated primary transform.
 # Applying physics interpolation again to a reflection would delay it a tick.
 reflected.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
 reflected.current=true
 bank.mats.sea.set_shader_parameter("planar",mirror.get_texture())
 make_weather()
 set_quality(q)
 set_time(t)

func make_weather():
 var stream=RandomNumberGenerator.new()
 stream.seed=30085
 var drop=QuadMesh.new()
 drop.size=Vector2.ONE
 shader_rain=ShaderMaterial.new()
 shader_rain.shader=preload("res://shaders/rain.gdshader")
 drop.material=shader_rain
 var mm=MultiMesh.new()
 mm.transform_format=MultiMesh.TRANSFORM_3D
 mm.use_custom_data=true
 mm.mesh=drop
 mm.instance_count=12800
 for i in mm.instance_count:
  mm.set_instance_transform(i,Transform3D.IDENTITY)
  mm.set_instance_custom_data(i,Color(stream.randf(),stream.randf(),stream.randf(),stream.randf()))
 rain=MultiMeshInstance3D.new()
 rain.multimesh=mm
 rain.visible=false
 rain.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 rain.custom_aabb=AABB(Vector3(-21,-14,-21),Vector3(42,28,42))
 add_child(rain)

func set_weather(id:int):
 weather=posmod(id,3)
 showers=[0.,.49,1.][weather]
 set_time(clock_id)
 if indoors:mode_inside(true)

func apply_weather():
 bank.rainfall=showers
 rain.visible=weather!=0 and not indoors
 rain.multimesh.visible_instance_count=roundi([5000,8550,12800][quality]*(.31 if weather==1 else 1.))
 shader_rain.set_shader_parameter("downpour",showers)
 shader_rain.set_shader_parameter("darkness",night)
 bank.mats.sea.set_shader_parameter("showers",showers)
 if bank.mats.has("ramp"):
  for key in bank.RAMP:bank.mats[key].set_shader_parameter("showers",showers)
 for key in ["road","walk","ground","track","terrain","runway","frond","broadleaf","bark","palmwood","leaf","kerb","quay","tst"]:
  bank.mats[key].set_shader_parameter("showers",showers)

func conditions(dt:float,city,open_sea:bool):
 if indoors:return
 var at=camera.global_position
 if showers>.001:
  rain_time+=dt
  rain.position=at
  shader_rain.set_shader_parameter("clock",rain_time)
  shader_rain.set_shader_parameter("floor_y",city.ground(at.x,at.z)+.065 if city.is_land(at.x,at.z) else -1.8)
 if quality==0:return
 if open_sea:
  water_visible=true
  check_in=-1.
  return
 check_in-=dt
 var now=-camera.global_basis.z
 if check_in>0. and old_wind.distance_squared_to(at)<49. and water_heading.dot(now)>.967:return
 water_heading=now
 check_in=.163
 old_wind=at
 water_visible=at.y>31. or not city.is_land(at.x,at.z)
 if not water_visible:
  var facing=Vector2(-camera.global_basis.z.x,-camera.global_basis.z.z).normalized()
  for j in range(-3,4):
   var v=facing.rotated(.329*j)
   for reach in [8.,21.,45.,94.,167.,284.,478.]:
    if not city.is_land(at.x+v.x*reach,at.z+v.y*reach):
     water_visible=true
     break
   if water_visible:break

# Exposure compensation is in stops before the ACES roll-off. It never
# accumulates between time-of-day, location or weather changes.
var local_exposure=.0
var compensation=.0
func expose():
 var base=[.835,.845,.905,1.02][clock_id]
 if indoors:base=.918 if indoor_id in [7,8] else .945
 if indoors and local_exposure>.0:base=local_exposure
 env.tonemap_exposure=base*pow(2.,compensation)

func set_time(_t:int=1):
 clock_id=clampi(_t,0,3)
 var t=clock_id
 var image=bank.tex(FILES[t])
 sky_mat.set_shader_parameter("panorama",image)
 sky_mat.set_shader_parameter("cloud_field",bank.tex("day.jpg"))
 bank.mats.sea.set_shader_parameter("sky_yaw",[.24,.26,.38,.58][t])
 sky_mat.set_shader_parameter("twilight",1. if t==2 else 0.)
 sky_mat.set_shader_parameter("midnight",1. if t==3 else 0.)
 sky_mat.set_shader_parameter("storm",showers)
 var warm=[.08,1.,.215,.04][t]
 var gain=[.892,.83,.522,.213][t]
 night=[.013,.22,.761,1.][t]
 # Rotate the panoramic sky toward the western end of the harbour.
 env.sky_rotation.y=[.24,.26,.38,.58][t]
 env.background_energy_multiplier=gain*(1.-.38*showers)
 expose()
 env.ambient_light_color=[Color("deeeff"),Color("bdd5ed"),Color("c1d6e7"),Color("8caad5")][t]
 env.ambient_light_energy=[.523,.566,.525,.359][t]
 env.fog_light_color=[Color("b9cede"),Color("d5b7ac"),Color("93adbf"),Color("335875")][t]
 env.fog_light_energy=[.79,.71,.472,.417][t]
 env.fog_density=[.000203,.000264,.000175,.000223][t]+.000645*showers
 env.fog_light_color=env.fog_light_color.lerp(Color("8c9bab") if t<3 else Color("506680"),showers*.78)
 env.fog_sky_affect=.032+showers*.31
 env.fog_aerial_perspective=.39
 env.fog_sun_scatter=.035
 env.ambient_light_energy*=1.-.127*showers
 env.glow_intensity=[.365,.47,.394,.379][t]+.127*showers
 env.adjustment_contrast=[1.102,1.066,1.066,1.064][t]-.02*showers
 env.adjustment_saturation=(.983 if t==2 else 1.023)-.052*showers
 sun.light_energy=[2.388,2.05,.527,.657][t]*(1.-(.73 if t!=3 else .48)*showers)
 sun.light_color=[Color("ffeed3"),Color("ffc28a"),Color("fff0d9"),Color("a2c9ff")][t]
 sun.rotation_degrees=Vector3([-34.,-21.,-14.,-29.][t],[-62.,-78.,-73.,-104.][t],0.)
 var ld=sun.global_transform.basis.z.normalized()
 bank.mats.sea.set_shader_parameter("sun_dir",ld)
 bank.mats.sea.set_shader_parameter("sky_tex",image)
 bank.mats.sea.set_shader_parameter("gain",gain)
 for key in ["facade","streetglass","coach","windscreen","quaypost","terrace_metal","west_airframe"]:
  if bank.mats.has(key):
   var glass=bank.mats[key]
   glass.set_shader_parameter("gain",gain)
   glass.set_shader_parameter("sky_tex",image)
   glass.set_shader_parameter("sky_yaw",env.sky_rotation.y)
   glass.set_shader_parameter("showers",showers)
 vapour.switch(self)
 # Sunset replaces both the sun transform and the normal panorama.
 var paint=bank.mats.west_airframe
 paint.set_shader_parameter("solar",sun.global_basis.z.normalized())
 paint.set_shader_parameter("amber",1. if t==1 else .0)
 if t==1:paint.set_shader_parameter("mountain_sky",sky_mat.get_shader_parameter("mountain_sky"))
 for edge in ["marine_alloy","marine_chrome"]:
  bank.mats[edge].set_shader_parameter("solar",sun.global_basis.z.normalized())
 if glazing and not vapour.linked:glazing.refresh_environment()
 bank.lighting(night,warm,lerpf([.293,.538,.158,.633][t],.913,showers))
 apply_weather()
 old_forward=Vector3.ZERO

const SCALERS=["随画质","超采样 125%","FSR 2   80%","FSR 2   67%"]
var scaler=0
func scaled_label():
 if scaler==0:return SCALERS[0]+"   "+str([77,94,100][quality])+"%"
 return SCALERS[scaler]

func scaling(method:int):
 scaler=posmod(method,SCALERS.size())
 var vp=get_viewport()
 var temporal=scaler>=2
 if rayglass:rayglass.discard_idle()
 var use_aa=not temporal and (quality==2 or scaler==1)
 var aa=Viewport.SCREEN_SPACE_AA_FXAA if scaler==0 and quality<=1 else Viewport.SCREEN_SPACE_AA_DISABLED
 var mode=Viewport.SCALING_3D_MODE_FSR2 if temporal else Viewport.SCALING_3D_MODE_BILINEAR
 var target=[.77,.94,1.][quality] if scaler==0 else [1.,1.25,.8,.66667][scaler]
 # Set only changed viewport properties. Going between native high and
 # supersampling must not destroy and recreate a motion-vector pipeline.
 if vp.use_taa and not use_aa:vp.use_taa=false
 if vp.screen_space_aa!=aa:vp.screen_space_aa=aa
 if not temporal and vp.scaling_3d_mode!=mode:vp.scaling_3d_mode=mode
 if not is_equal_approx(vp.scaling_3d_scale,target):vp.scaling_3d_scale=target
 if temporal:
  if vp.scaling_3d_mode!=mode:vp.scaling_3d_mode=mode
  if not is_equal_approx(vp.fsr_sharpness,.38):vp.fsr_sharpness=.38
 if use_aa and not vp.use_taa:vp.use_taa=true
 if vp.use_debanding!=(quality>=1):vp.use_debanding=quality>=1
 old_forward=Vector3.ZERO

func set_quality(q:int):
 quality=clampi(q,0,2)
 q=quality
 if q==0 and rayglass and rayglass.enabled:rayglass.request(false,false)
 apply_weather()
 for key in ["windscreen","coach"]:bank.mats[key].set_shader_parameter("level",q)
 sun.shadow_enabled=true
 sun.directional_shadow_max_distance=[115.,205.,315.][q]
 bank.sunlight_range=sun.directional_shadow_max_distance
 sun.directional_shadow_split_1=.045
 sun.directional_shadow_split_2=.16
 sun.directional_shadow_split_3=.44
 sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if q==0 else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
 env.ssao_enabled=q>=1
 env.ssr_enabled=q==2
 env.glow_enabled=true
 mirror.size=[Vector2i(384,216),Vector2i(800,450),Vector2i(1280,720)][q]
 var vp=get_viewport()
 vp.msaa_3d=Viewport.MSAA_DISABLED
 vp.mesh_lod_threshold=[2.037,1.32,.794][q]
 scaling(scaler)
 bank.mats.sea.set_shader_parameter("reflect_scene",1. if q>=1 else .0)
 bank.mats.sea.set_shader_parameter("use_spectrum",detailed_water and q>=1)
 old_forward=Vector3.ZERO
 if clock_id==1:vapour.switch(self)

func release_window_mirror():
 if reflected.projection!=Camera3D.PROJECTION_FRUSTUM:return
 reflected.keep_aspect=Camera3D.KEEP_HEIGHT
 reflected.set_perspective(camera.fov,.35,6400.)
 old_position=Vector3(0.,-9999.,0.)
 old_forward=Vector3.ZERO
 check_in=-1.

func window_mirror(orient:Basis,eye:Vector3,pane_height:float,shift:Vector2,clip:float,frame_px:Vector2i):
 # The sea shader inverts viewport y. An off-axis frustum also needs the
 # vertical displacement of the virtual eye mirrored across the waterline.
 var p=eye
 p.y=-3.84-eye.y
 var flip=Basis(orient.x.bounce(Vector3.UP),-orient.y.bounce(Vector3.UP),orient.z.bounce(Vector3.UP))
 reflected.global_transform=Transform3D(flip,p)
 reflected.keep_aspect=Camera3D.KEEP_HEIGHT
 reflected.set_frustum(pane_height,Vector2(shift.x,-shift.y),clip,6861.)
 var scale=.718 if quality==2 else .535
 var target=Vector2i(roundi(frame_px.x*scale),maxi(90,roundi(frame_px.y*scale)))
 if mirror.size!=target:mirror.size=target
 mirror.render_target_update_mode=SubViewport.UPDATE_ONCE

func mode_inside(yes:bool):
 local_exposure=.0
 release_window_mirror()
 env.ssao_radius=1.23
 env.ssao_intensity=2.07
 env.ssao_power=1.76
 env.ssao_light_affect=.59
 env.ssao_detail=1.0
 env.ssil_enabled=false
 env.ssr_enabled=quality==2
 env.glow_hdr_threshold=1.08
 env.volumetric_fog_enabled=false
 env.fog_aerial_perspective=.39
 env.fog_sun_scatter=.035
 indoors=yes
 # Interiors were clipped at 72 m, which made the far half of T1's long
 # concourse and satellite piers vanish into near-distance darkness. Keep a
 # compact near plane but let long indoor halls draw their full depth.
 camera.far=900. if yes else 8920.
 rain.visible=not yes and showers>.01
 water.visible=!yes
 env.fog_enabled=!yes
 sun.visible=!yes
 vapour.indoor(yes,self)
 vapor_sky_grad(not yes)
 if yes:
  if rayglass:rayglass.bind(false)
  if road_view:road_view.suspend()
  if glazing:glazing.suspend()
  var metro=indoor_id in [7,8]
  env.ambient_light_color=Color("d5e6ea") if metro else Color("fee6d1")
  env.ambient_light_energy=.39 if metro else .51
  expose()
  env.adjustment_saturation=1.025 if metro else 1.015
  env.adjustment_contrast=1.078
  env.background_energy_multiplier=.3
  env.glow_intensity=.371
  mirror.render_target_update_mode=SubViewport.UPDATE_DISABLED
 else:
  set_time(clock_id)

func vapor_sky_grad(outdoor:bool):
 var host=get_parent()
 if host and "vignette" in host and host.vignette and host.vignette.material:
  host.vignette.material.set_shader_parameter("sky_grad",1. if outdoor else .0)

func update_mirror(force=false):
 if indoors:
  if is_instance_valid(threshold):threshold.update(force)
  return
 if glazing:glazing.update(force)
 var g=camera.global_transform if force or !camera.is_physics_interpolated_and_enabled() else camera.get_global_transform_interpolated()
 if rain.visible:rain.position=g.origin
 if road_view:road_view.update(g,force)
 if rayglass:rayglass.update(g)
 if quality==0 or not water.visible or (!water_visible and not force):return
 var p=g.origin
 var dir=-g.basis.z
 var s=get_viewport().get_visible_rect().size
 var aspect=s.x/maxf(1.,s.y)
 var lower_limit=dir.y-tan(deg_to_rad(camera.fov)*.5)*(absf(g.basis.y.y)+aspect*absf(g.basis.x.y))
 # No ocean pixel can enter the view from above the horizon.
 if p.y>0. and lower_limit>.002 and not force:return
 if not force and p.distance_squared_to(old_position)<.000023 and dir.distance_squared_to(old_forward)<.00000021 and abs(camera.fov-reflected.fov)<.01 and frame%6!=0:
  frame+=1
  return
 # Reuse at most one frame of the rippled sea for subpixel motion.
 # Compare to the last actual capture, never to a skipped camera.
 if not force and frame%2==1 and absf(camera.fov-reflected.fov)<.01 and p.y>-.9:
  var error_px=(p.distance_to(old_position)/(p.y+1.92)+dir.distance_to(old_forward))*mirror.size.y/(2.*tan(deg_to_rad(camera.fov)*.5))
  if error_px<1.:
   frame+=1
   return
 frame+=1
 old_position=p
 old_forward=dir
 p.y=-3.84-p.y
 reflected.fov=camera.fov
 var flip=Basis(g.basis.x.bounce(Vector3.UP),-g.basis.y.bounce(Vector3.UP),g.basis.z.bounce(Vector3.UP))
 reflected.global_transform=Transform3D(flip,p)
 # The image starts on the sea, not at the virtual eye below it.
 # Cull only objects closer than the nearest possible surface intersection.
 var reach=-flip.z.y+tan(deg_to_rad(camera.fov)*.5)*(absf(flip.y.y)+aspect*absf(flip.x.y))
 reflected.near=clampf((-1.92-p.y)/maxf(.01,reach)-.65,.35,256.)
 # Match the backing surface to physical pixels. Keep reflection detail
 # on a large display and avoid a supersampled pass in a small window.
 var screen=get_window().size
 var h=clampi(roundi(screen.y*(.756 if quality==2 else .541)),408 if quality==2 else 278,982 if quality==2 else 540)
 h=mini(h,roundi((2056. if quality==2 else 1280.)/maxf(.6,aspect)))
 var target=Vector2i(maxi(1,roundi(h*aspect)),maxi(1,h))
 if mirror.size!=target:mirror.size=target
 mirror.render_target_update_mode=SubViewport.UPDATE_ONCE

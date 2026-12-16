extends Node3D
# Local tangent plane for road water. Only the road-free 8|16 pass is visible to
# the mirrored lens, so neither the sea nor the wet material can sample itself.
const KEYS=["road","ground","walk","track","terrain","runway","markings","kerb","quay","tst"]
var world
var sun
var b
var lens:Camera3D
var port:SubViewport
var camera:Camera3D
var enabled=false
var prev=Transform3D(Basis.IDENTITY,Vector3.INF)
var last_fov=-1.
var ticks=0
var updates=0
var last_paint=-100
var last_plane=Vector4(.0,1.,.0,-999.)
func build(atmosphere,district):
 sun=atmosphere
 world=district
 b=atmosphere.bank
 lens=atmosphere.camera
 port=SubViewport.new()
 port.name="RainMirror"
 port.own_world_3d=false
 port.canvas_cull_mask=0
 port.positional_shadow_atlas_size=0
 port.mesh_lod_threshold=2.26
 port.use_taa=false
 port.msaa_3d=Viewport.MSAA_DISABLED
 port.render_target_update_mode=SubViewport.UPDATE_DISABLED
 port.size=Vector2i(354,199)
 add_child(port)
 camera=Camera3D.new()
 port.add_child(camera)
 camera.name="ReflectedRoadView"
 camera.cull_mask=8|16
 camera.current=true
 camera.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
 camera.far=1198.
 camera.near=.248
 for k in KEYS:
  b.mats[k].set_shader_parameter("image_road",port.get_texture())
 suspend()

func suspend():
 port.render_target_update_mode=SubViewport.UPDATE_DISABLED
 if not enabled:return
 for k in KEYS:b.mats[k].set_shader_parameter("has_road",false)
 enabled=false

func update(tf:Transform3D,force=false):
 var q=sun.quality
 var pos=tf.origin
 var f=-tf.basis.z
 if q<1 or b.wet<.123 or sun.indoors or f.y>.842:
  suspend()
  return
 var g=world.ground(pos.x,pos.z)
 var h=pos.y-g
 if h>29. or h<.27 or (h>6. and not world.is_land(pos.x,pos.z)):
  suspend()
  return
 var sz=sun.glazing.last_size
 var aspect=float(sz.x)/maxf(1.,sz.y)
 # runoff() ignores every surface above the eye. Once the lowest
 # sightline is above horizontal this pass cannot contribute any pixels.
 var lower=f.y-tan(deg_to_rad(lens.fov)*.5)*(absf(tf.basis.y.y)+aspect*absf(tf.basis.x.y))
 if lower>.003:
  suspend()
  return
 var height=clampi(roundi(sz.y*(.569 if q==2 else .353)),200,713)
 var size=Vector2i(maxi(142,roundi(float(height)*aspect)),height)
 if port.size!=size:
  port.size=size
  force=true
 if camera.environment!=sun.glazing.environment:
  camera.environment=sun.glazing.environment
  force=true
 ticks+=1
 if !force and enabled and tf.is_equal_approx(prev) and absf(last_fov-lens.fov)<.009 and ticks%3!=0:return
 # Wet asphalt is filtered by the roughness map. For subpixel camera
 # changes reuse one capture, offset from the primary facade refresh.
 var tick=Engine.get_process_frames()
 if enabled and not force and tick-last_paint==1 and tick%2==0 and absf(last_fov-lens.fov)<.012:
  var error_px=(pos.distance_to(prev.origin)/maxf(.28,h)+tf.basis.z.distance_to(prev.basis.z))*height/(2.*tan(deg_to_rad(lens.fov)*.5))
  if error_px<2.18:return
 last_paint=tick
 # Ground is sampled on the same elevation mesh that supports physics and traffic.
 var dx=world.ground(pos.x-3.5,pos.z)-world.ground(pos.x+3.5,pos.z)
 var dz=world.ground(pos.x,pos.z-3.5)-world.ground(pos.x,pos.z+3.5)
 var normal=Vector3(dx,7.,dz).normalized()
 var d=Vector3(pos.x,g+.079,pos.z).dot(normal)
 var height_normal=normal.dot(pos)-d
 var plane=Vector4(normal.x,normal.y,normal.z,d)
 var basis=Basis(tf.basis.x.bounce(normal),-tf.basis.y.bounce(normal),tf.basis.z.bounce(normal))
 camera.global_transform=Transform3D(basis,pos-2.*height_normal*normal)
 camera.fov=lens.fov
 var aperture=tan(deg_to_rad(lens.fov)*.5)
 var max_dot=maxf(.61,-basis.z.dot(normal)+aperture*(absf(basis.x.dot(normal))*aspect+absf(basis.y.dot(normal))))
 camera.near=maxf(.12,minf(18.,height_normal/max_dot-.054))
 last_fov=lens.fov
 prev=tf
 port.render_target_update_mode=SubViewport.UPDATE_ONCE
 if plane!=last_plane or !enabled:
  for k in KEYS:
   b.mats[k].set_shader_parameter("slab",plane)
   if !enabled:b.mats[k].set_shader_parameter("has_road",true)
  last_plane=plane
 updates+=1
 enabled=true

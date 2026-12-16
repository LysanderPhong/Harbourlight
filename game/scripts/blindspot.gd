extends RefCounted
# Additional rearward cameras are physically offset beyond the front doors.
# Do not render on every tick, and skip the far lens while it is out of view.
var ports=[]
var eyes=[]
var last=[-1,-1]
var grade=-1
var lunar=INF
var rain=INF
var live=false
var budget=0
var updates=0
func create(host,i):
 var target=SubViewport.new()
 target.name="WingPort" if i==0 else "WingStarboard"
 target.own_world_3d=false
 target.canvas_cull_mask=0
 target.positional_shadow_atlas_size=0
 target.mesh_lod_threshold=2.382
 target.size=Vector2i(352,192) if grade==2 else Vector2i(192,105)
 target.render_target_update_mode=SubViewport.UPDATE_DISABLED
 host.add_child(target)
 var lens=Camera3D.new()
 # The forward windshield, mirrors, water feeds and dashboard are excluded.
 lens.cull_mask=1|8
 lens.fov=27.41
 lens.near=.106
 lens.far=338.
 lens.current=true
 lens.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
 target.add_child(lens)
 host.b.mats.rear.set_shader_parameter("left_field" if i==0 else "right_field",target.get_texture())
 ports.append(target)
 eyes.append(lens)
func lighting(host):
 var b=host.b
 if lunar==b.day_mix and rain==b.rainfall:return
 lunar=b.day_mix
 rain=b.rainfall
 var world=host.get_world_3d()
 if world and world.environment:
  var base=world.environment.duplicate()
  base.ssao_enabled=false
  base.ssr_enabled=false
  base.ssil_enabled=false
  base.glow_enabled=false
  base.volumetric_fog_enabled=false
  for l in eyes:l.environment=base
  host.mirror_cam.environment=base
func change(host):
 grade=host.config
 live=grade>0
 if live and ports.is_empty():
  for i in 2:create(host,i)
 for port in ports:
  port.render_target_update_mode=SubViewport.UPDATE_DISABLED
  if live:
   var size=Vector2i(352,192) if grade==2 else Vector2i(192,105)
   if port.size!=size:port.size=size
 last=[-1,-1]
 host.b.mats.rear.set_shader_parameter("separate",live)
 lunar=INF
 lighting(host)
func halt():
 for view in ports:view.render_target_update_mode=SubViewport.UPDATE_DISABLED
 last=[-1,-1]
func tick(host,once=false):
 if grade!=host.config:change(host)
 if not live:return
 var tick=host.mirror_tick
 lighting(host)
 var angle=.293 if host.type_id<=6 else .249
 var frame=host.actor.global_transform
 var width=host.specs[host.type_id][1]*.5+.104
 var camera=host.get_viewport().get_camera_3d()
 var refresh=4 if grade==2 else 7
 for i in 2:
  var s=-1. if i==0 else 1.
  var pt=frame*Vector3(width*s,host.front_anchor.y-.192,host.front_anchor.z-.639)
  var relevant=once or tick==0 or not camera or camera.is_position_in_frustum(pt)
  if not relevant:
   last[i]=-1
   continue
  if not once and last[i]>=0:
   # Share alternate frames with the centre mirror while looking straight.
   var slot=1 if i==1 else 3
   if (tick-slot)%refresh!=0 or tick-last[i]<2:continue
  var aim=frame.basis*Basis(Vector3.UP,PI+s*angle)*Basis(Vector3.RIGHT,-.111)
  eyes[i].global_transform=Transform3D(aim,pt)
  ports[i].render_target_update_mode=SubViewport.UPDATE_ONCE
  last[i]=tick
  updates+=1


extends Node3D
# A street-facing window uses an asymmetric viewing frustum. The same traffic and
# buildings are seen from the booth and the shop entrance as the camera moves.
var g
var explore
var port:SubViewport
var window:Camera3D
var front_axis=Basis()
var centre=Vector3.ZERO
var aspect=Vector2.ZERO
var half=Vector2.ZERO
var boundary=7.91
var room_bounds=AABB()
var last_axis=Vector3.INF
var finished=Vector3(128.,130.,131.)
var material
var frames=0
var last_update=-1
var running=false
var elevated=false
var lateral_scale=1.
var room_axis=Basis()
var waterside=false
func build(e,idx,mat,aperture=[]):
 g=e.g
 explore=e
 material=mat
 if not g.air.glazing or (e.building_data.size()<7 and idx!=12):return
 if not is_instance_valid(g.scenery.architecture):return
 var a=g.scenery.architecture
 var cell=a.grid(e.back_position.x,e.back_position.z)
 var tag=int(e.building_data[5]) if e.building_data.size()>5 else -1
 var best=[]
 var distance=1e8
 for i in range(-1,2):
  for j in range(-1,2):
   for line in a.rows.get(cell+Vector2i(i,j),[]):
    if int(line[5])!=tag:continue
    var k=Vector2(line[0],line[1]).distance_squared_to(Vector2(e.back_position.x,e.back_position.z))
    if k<distance:
     distance=k
     best=line
 if best.is_empty() and g.city.units.address.has(tag):
  var site=g.city.fronts[tag]
  best=[site[1],site[2],site[3]]
 if idx==12 and best.is_empty():best=[e.back_position.x,e.back_position.z,.0]
 if best.is_empty():return
 var upper=mat.get_shader_parameter("upper")
 var lower=mat.get_shader_parameter("lower")
 room_bounds=AABB(lower,upper-lower).grow(1.)
 front_axis=Basis(Vector3.UP,best[2])
 centre=g.city.grounded(best[0],best[1])
 if idx==5:centre.y=clampf(float(e.building_data[2])-3.63,centre.y+4.205,centre.y+32.)
 half=Vector2(upper.x,(2.896 if idx in [0,3,4,6] else 3.559)*.5)
 if not aperture.is_empty():
  half.y=float(aperture[0])*.5
  if aperture[1]<0:
   room_axis=Basis(Vector3.UP,PI)
   var top=float(e.building_data[2]) if idx!=12 else 56.
   var bay=e.suites.windows.get(str(tag),[])
   if not bay.is_empty():
    front_axis=Basis(Vector3.UP,bay[2])
    centre=g.city.grounded(bay[0],bay[1])
    lateral_scale=clampf((bay[3]-.24)/(half.x*2.),.62,1.)
   var clear=maxf(.0,top-centre.y-half.y*2.-.731)
   var height=.0
   if clear>=4.18:
    var floor0=6.64 if idx==1 else 4.14
    var step=3.832 if idx==1 else 3.277
    height=minf(clear,floor0+maxf(.0,minf(20.,floorf((clear-floor0)/step)))*step)
   if idx==1 and e.suites.upper_floor:height=clampf(5.94+maxf(0.,e.upper_number-1.)*3.83,.0,clear)
   elif idx==12:height=39.54
   elif e.suites.plan.has("sill_height"):height=clampf(e.suites.plan.sill_height,.0,clear)
   centre.y+=height
   elevated=height>3.
   centre+=front_axis.z*(1.248 if elevated else .053)
 # Do not cull the harbour in the virtual street view. Test once per
 # opening rather than tracing the shore on every indoor camera tick.
 var outward=Vector2(front_axis.z.x,front_axis.z.z)
 waterside=elevated or idx==5
 if not waterside:
  for j in range(-4,5):
   var direction=outward.rotated(j*.3348)
   for reach in [9.,23.,48.,85.,177.,269.,457.]:
    if not g.city.is_land(centre.x+direction.x*reach,centre.z+direction.y*reach):
     waterside=true
     break
   if waterside:break
 boundary=upper.z
 mat.set_shader_parameter("pane_extent",Vector3(half.x,half.y,room_axis.z.z))
 port=SubViewport.new()
 port.name="StreetAtDoor"
 port.render_target_update_mode=SubViewport.UPDATE_DISABLED
 port.own_world_3d=false
 port.canvas_cull_mask=0
 port.positional_shadow_atlas_size=0
 port.use_taa=false
 port.mesh_lod_threshold=1.257
 var px=[584,1192,1644][g.quality]
 port.size=Vector2i(px,roundi(half.y*px/half.x))
 add_child(port)
 window=Camera3D.new()
 window.keep_aspect=Camera3D.KEEP_HEIGHT
 window.current=true
 window.cull_mask=1|8
 window.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
 port.add_child(window)
 window.environment=g.air.glazing.environment
 mat.set_shader_parameter("beyond",port.get_texture())
 running=true
func close():
 if is_instance_valid(g) and g.air and g.air.indoors:
  g.air.water.visible=false
  g.air.release_window_mirror()
 if material:
  material.set_shader_parameter("live",false)
  material.set_shader_parameter("beyond",null)
 running=false
func engage(on:bool):
 g.air.water.visible=waterside and on
 if g.city.visible==on and g.cars.visible==on:return
 g.city.visible=on
 g.scenery.visible=on
 g.cars.visible=on
func update(force=false):
 if not running or not is_instance_valid(window) or not g.air.indoors:return
 frames+=1
 var eye=g.cam.get_global_transform_interpolated() if not force and g.cam.is_physics_interpolated_and_enabled() else g.cam.global_transform
 # The door can finish a tick before the camera moves from street to room.
 # Never project that distant world pose through a room-sized window.
 if not eye.is_finite() or not room_bounds.has_point(eye.origin-explore.ORIGIN):return
 var local=room_axis*(eye.origin-explore.ORIGIN)
 var from=maxf(.161,boundary-local.z)
 var aim=Vector3(-local.x,half.y-local.y,from)
 var view=room_axis*(-eye.basis.z)
 if view.dot(aim)+absf(view.x)*half.x+absf(view.y)*half.y<-.046:
  if g.city.visible:engage(false)
  return
 if not force and g.city.visible and frames-last_update<6 and local.distance_squared_to(finished)<.000001 and view.distance_squared_to(last_axis)<.000001:return
 last_axis=view
 engage(true)
 # Camera3D takes the vertical near-plane extent in frustum mode.
 var pane_height=2.*half.y*lateral_scale
 var loc=centre+front_axis*Vector3(local.x*lateral_scale,local.y*lateral_scale+half.y*(1.-lateral_scale),.361-from*lateral_scale)
 window.global_transform=Transform3D(front_axis*Basis(Vector3.UP,PI),loc)
 var lo=-half.x
 var hi=half.x
 var lens=g.cam
 var vs=lens.get_viewport().get_visible_rect().size
 var tangent=tan(deg_to_rad(lens.fov)*.5)
 var reach=tangent*vs.x/maxf(vs.y,1.)
 var horiz=room_axis*eye.basis.x
 var vert=room_axis*eye.basis.y
 var left=INF
 var right=-INF
 for dx in [-reach,reach]:
  for dy in [-tangent,tangent]:
   var ray=view+horiz*dx+vert*dy
   if ray.z<=.01:
    left=-INF
    right=INF
    break
   var hit=local.x+from*ray.x/ray.z
   left=minf(left,hit)
   right=maxf(right,hit)
 if right>left and is_finite(left) and is_finite(right):
  # Choose a stable section width. Panning only moves the window centre.
  var desired=maxf(2.*half.y,(right-left)*1.11)
  var span=minf(2.*half.x,ceilf(desired/(half.x*.5))*half.x*.5)
  var mid=clampf((left+right)*.5,-half.x+span*.5,half.x-span*.5)
  lo=mid-span*.5
  hi=mid+span*.5
 var aspect=(hi-lo)/(2.*half.y)
 var target=Vector2i([584,1192,1644][g.quality],0)
 if explore.suites.upper_floor:
  target.x=clampi(roundi(aspect*vs.y*.69),[620,1140,1560][g.quality],[1140,2416,3456][g.quality])
 target.y=roundi(target.x/aspect)
 if target!=port.size:port.size=target
 material.set_shader_parameter("pane_range",Vector2(lo,hi))
 var offset=Vector2(local.x-(hi+lo)*.5,half.y-local.y)*lateral_scale
 window.set_frustum(pane_height,offset,from*lateral_scale,6861. if elevated else 1668.)
 if waterside and g.quality>0:
  g.air.window_mirror(window.global_basis,loc,pane_height,offset,from*lateral_scale,port.size)
 window.environment=g.air.glazing.environment
 port.render_target_update_mode=SubViewport.UPDATE_ONCE
 material.set_shader_parameter("live",true)
 last_update=frames
 finished=local

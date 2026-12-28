extends Node3D
# Real planar captures for the two most visible street walls. The cheap skyline material
# in the reflected views never samples either mirror, preventing texture feedback.
const GRID=96.
const RADIUS=98.
const SAMPLE_X=13
const SAMPLE_Y=3
const RAYS=SAMPLE_X*SAMPLE_Y
const NONE=Plane(Vector3.UP,-3000.)
var world
var sun
var b
var lens:Camera3D
var tiles={}
var selected_faces=PackedVector3Array()
var span=Vector2i(21474,21474)
var prev_search=Vector3(0.,-11111.,.0)
var prev_basis=Basis()
var prev_fov=-1111.
var mirrors:Array=[]
var cameras:Array=[]
var planes=[NONE,NONE]
var age=0
var enabled=2
var debug_mirror=false
var environment:Environment
var last_size=Vector2i.ZERO
var scores=[]
var previous=Transform3D(Basis.IDENTITY,Vector3(0.,7777.,0.))
var last_view=Vector3.ZERO
var trim
var updates=0
var painted=[-100,-100]
var compensated=[false,false]

# A stationary eye turning at the same mirror plane samples the same
# rays in different pixels. Transform the current ray into the last
# captured frame instead of rendering both full shadow cascades twice.
func mirror_shift(i:int,rotation:Basis):
 var changed=not rotation.is_equal_approx(Basis.IDENTITY)
 if not changed and not compensated[i]:return
 compensated[i]=changed
 for key in ["facade","streetglass"]:
  if b.mats.has(key):b.mats[key].set_shader_parameter("shift"+str(i),rotation)

var last_query=.0
var metric=0
var debug_still=false
func build(atmosphere,district):
 sun=atmosphere
 world=district
 b=atmosphere.bank
 lens=atmosphere.camera
 lens.set_cull_mask_value(4,false)
 sun.reflected.cull_mask=8
 var file=FileAccess.get_file_as_bytes("res://world/planes.hkd")
 var blob=file.slice(4).decompress(file.decode_u32(0),FileAccess.COMPRESSION_DEFLATE)
 var offset=0
 while offset<blob.size():
  var cell=Vector2i(blob.decode_s16(offset),blob.decode_s16(offset+2))
  var n=blob.decode_u32(offset+4)
  offset+=8
  tiles[cell]=blob.slice(offset,offset+n).to_vector3_array()
  offset+=n
 for hill in world.ridges:hill.layers=10
 for tower in world.high_rises.values():
  var proxy=MeshInstance3D.new()
  proxy.mesh=tower.mesh
  proxy.layers=8
  proxy.visibility_range_end=4810.
  proxy.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  var idx=proxy.mesh.surface_find_by_name("facade")
  if idx>=0:proxy.set_surface_override_material(idx,b.mats.return_wall)
  tower.add_child(proxy)
 for j in 2:
  var port=SubViewport.new()
  port.name="StreetReflection"+str(j)
  port.canvas_cull_mask=0
  port.own_world_3d=false
  port.disable_3d=false
  port.render_target_update_mode=SubViewport.UPDATE_DISABLED
  port.positional_shadow_atlas_size=0
  port.use_taa=false
  port.msaa_3d=Viewport.MSAA_DISABLED
  port.mesh_lod_threshold=1.675 if j==0 else 2.16
  port.size=Vector2i(360,204)
  add_child(port)
  var camera=Camera3D.new()
  port.add_child(camera)
  camera.cull_mask=1|8|(32<<j)
  camera.near=.198
  camera.far=1583.
  camera.current=true
  camera.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
  cameras.append(camera)
  mirrors.append(port)
  for k in ["facade","streetglass"]:
   if b.mats.has(k):
    b.mats[k].set_shader_parameter("street"+str(j),port.get_texture())
    b.mats[k].set_shader_parameter("side"+str(j),Vector4(.0,1.,.0,-3000.))
 debug_mirror=OS.get_cmdline_user_args().has("--glass")
 enabled=sun.quality
 refresh_environment()
 resize()

func refresh_environment():
 if not sun:return
 # The sea samples the sky and harbour through a tone-mapped mirror. Its
 # wave filter supplies its own blur. Avoid computing another SSR/SSAO and
 # bloom chain on this underwater view, but keep the original colour response.
 var water_env:Environment=sun.env.duplicate()
 water_env.ssr_enabled=false
 water_env.ssao_enabled=false
 water_env.ssil_enabled=false
 water_env.glow_enabled=false
 sun.reflected.environment=water_env
 environment=sun.env.duplicate()
 environment.ssr_enabled=false
 environment.ssao_enabled=false
 environment.ssil_enabled=false
 environment.glow_enabled=false
 environment.tonemap_mode=Environment.TONE_MAPPER_ACES
 environment.tonemap_white=sun.env.tonemap_white
 environment.adjustment_enabled=false
 environment.tonemap_exposure=sun.env.tonemap_exposure
 # The actual view camera performs the output transform after reflection.
 for c in cameras:c.environment=environment
 prev_fov=-777.

func resize():
 if mirrors.is_empty():return
 # Window's texture getters include a second canvas scale when the HUD uses an
 # expanded 1920x1080 design viewport. Allocate from physical render size.
 var sz=get_window().size
 if sz.x<1 or sz.y<1:return
 if last_size==sz and enabled==sun.quality:return
 last_size=sz
 enabled=sun.quality
 var ratio=float(sz.x)/maxf(1.,float(sz.y))
 for i in 2:
  var h=clampi(roundi(sz.y*([.0,.562,.928][enabled] if i==0 else (.463 if enabled==1 else .71))),214,1080 if i==0 else 842)
  h=min(h,roundi(1920./maxf(.6,ratio)))
  var w=maxi(120,roundi(float(h)*ratio))
  mirrors[i].size=Vector2i(w,h)
  if enabled==0:reset_one(i)
 prev_fov=-777.
 for k in ["facade","streetglass"]:
  if b.mats.has(k):b.mats[k].set_shader_parameter("level",enabled)

var presented=[Vector4.INF,Vector4.INF]
func reset_one(i:int):
 mirror_shift(i,Basis.IDENTITY)
 presented[i]=Vector4.INF
 grace[i]=.0
 held[i]=false
 mirrors[i].render_target_update_mode=SubViewport.UPDATE_DISABLED
 planes[i]=NONE
 targets[i]=NONE
 phase[i]=.0
 for k in ["facade","return_wall","streetglass","foyer"]:
  if b.mats.has(k):b.mats[k].set_shader_parameter("side"+str(i),Vector4(.0,1.,.0,-3000.))

func suspend():
 prev_fov=-777.
 for i in mirrors.size():reset_one(i)
 if b:send_levels()

func neighborhood(p:Vector3):
 var key=Vector2i(floori(p.x/GRID),floori(p.z/GRID))
 if key==span:return
 span=key
 selected_faces=PackedVector3Array()
 for x in range(-2,3):
  for z in range(-2,3):
   var k=key+Vector2i(x,z)
   if not tiles.has(k):continue
   var fc:PackedVector3Array=tiles[k]
   selected_faces.append_array(fc)

# A plane can fall below the sampling threshold at the edge of the frame
# but still occupy several hundred pixels of the image. Keep both surfaces
# alive during the hand-off. Smooth the weight, never the reflected camera:
# a person running past a window must not leave a delayed double behind.
var targets=[NONE,NONE]
var phase=Vector2.ZERO
var weights=Vector2.ZERO
var uploaded=Vector2(-1.,-1.)
var last_draw=-1
const IN_TIME=.324
const OUT_TIME=.244
# A missed ray column is not a camera cut. Hold a lost plane briefly
# without delaying a newly visible wall that can use the same slot.
var grace=Vector2.ZERO
var held=[false,false]

func same_surface(a:Plane,c:Plane)->bool:
 return a.normal.dot(c.normal)>.9999 and absf(a.d-c.d)<.14

# At a three-way corner, a third face may appear while a transition is
# already in progress. Select the assignment with the shortest visible
# interruption. A nearly retired wall must not delay a large incoming one.
func cost(i:int,wall:Plane)->float:
 if wall==NONE:return .0
 if same_surface(planes[i],wall):return -IN_TIME*phase[i]
 var remaining=phase[i]*OUT_TIME
 return remaining-(.025 if same_surface(targets[i],wall) else .0)

func agree(chosen,instant:bool):
 var next=[NONE,NONE]
 for i in chosen.size():
  scores.append(chosen[i][0])
  next[i]=chosen[i][1]
 if not instant:
  var priority=.0
  if chosen.size()>1:priority=clampf(scores[1]/maxf(.001,scores[0]),.218,1.)
  var normal=cost(0,next[0])+cost(1,next[1])*priority
  var swapped=cost(1,next[0])+cost(0,next[1])*priority
  if swapped<normal:next.reverse()
 for i in 2:
  if instant or next[i]!=NONE:
   held[i]=false
   grace[i]=.0 if next[i]==NONE else .094
  elif planes[i]!=NONE and grace[i]>.0:
   var plane=planes[i]
   var d=plane.distance_to(lens.global_position)
   if d>.32 and d<RADIUS+3. and not same_surface(plane,next[1-i]):
    next[i]=plane
    held[i]=true
 targets=next
 if instant:
  for i in 2:
   if targets[i]==NONE:
    if planes[i]!=NONE:reset_one(i)
    phase[i]=.0
   else:
    planes[i]=targets[i]
    phase[i]=1.
  send_levels()

func send_levels():
 weights=Vector2(smoothstep(.0,1.,phase.x),smoothstep(.0,1.,phase.y))
 if weights.is_equal_approx(uploaded):return
 uploaded=weights
 for k in ["facade","streetglass"]:
  if b.mats.has(k):b.mats[k].set_shader_parameter("live_weight",weights)

func step_mix(dt:float)->bool:
 var changed=false
 var step=clampf(dt,.0,.05)
 for i in 2:
  if held[i] and grace[i]>.0:
   grace[i]=maxf(.0,grace[i]-step)
   if grace[i]==.0 and targets[i]!=NONE:
    # Expire only a surface that temporarily lost all sample rays.
    if held[i]:targets[i]=NONE
    held[i]=false
  var goal:Plane=targets[i]
  if not same_surface(planes[i],goal):
   phase[i]=maxf(phase[i]-step/OUT_TIME,.0)
   if phase[i]>.0001:continue
   if goal==NONE:reset_one(i)
   else:planes[i]=goal
   changed=true
  if goal!=NONE:
   planes[i]=goal
   phase[i]=minf(phase[i]+step/IN_TIME,1.)
  else:phase[i]=.0
 # Once the first surface is behind the camera, give the remaining wall
 # the full-resolution target. The blend weight belongs to the wall.
 if planes[0]==NONE and targets[0]==NONE and planes[1]!=NONE and planes[1]==targets[1]:
  planes[0]=planes[1]
  targets[0]=targets[1]
  phase.x=phase.y
  grace.x=grace.y
  held[0]=held[1]
  reset_one(1)
  changed=true
 send_levels()
 return changed


func choose(g:Transform3D,instant=true):
 var p=g.origin
 neighborhood(p)
 var tm=Time.get_ticks_usec()
 var vv=tan(deg_to_rad(lens.fov)*.5)
 var vh=vv*float(last_size.x)/maxf(1.,last_size.y)
 # Project the span of each vertical wall onto the 13 column centres.
 # Each of the three rays in a column has a different pitch. Expanding the
 # interval over all three slopes is conservative even at very oblique angles.
 var upright=absf(g.basis.x.y)<.00001 and absf(g.basis.z.y)<.86
 var flat=Vector3(-g.basis.z.x,.0,-g.basis.z.z).normalized()
 var straight=-g.basis.z.dot(flat)
 var offset_up=g.basis.y.dot(flat)*vv
 var low=straight+minf(-.117*offset_up,.756*offset_up)
 var high=straight+maxf(-.117*offset_up,.756*offset_up)
 var right=g.basis.x
 var projected=.5*SAMPLE_X/maxf(vh,.01)
 const CENTRE=.5*(SAMPLE_X-1.)
 if low<.04:upright=false
 var rays=PackedVector3Array()
 for i in SAMPLE_X:
  var step_x=vh*(2.*(i+.5)/SAMPLE_X-1.)
  for j in SAMPLE_Y:
   rays.append(-g.basis.z+g.basis.x*step_x+g.basis.y*([-.117,.227,.756][j]*vv))
 var dots=PackedFloat32Array()
 dots.resize(RAYS)
 dots.fill(RADIUS*1.14)
 var ids=PackedInt32Array()
 ids.resize(RAYS)
 ids.fill(-1)
 var query={}
 var facing=-g.basis.z
 var rays_x=g.basis.x*vh
 var rays_y=g.basis.y*vv
 var count=0
 var pflat=Vector2(p.x,p.z)
 var faces_line=Vector2(facing.x,facing.z)
 for i in range(0,selected_faces.size(),3):
  var a=selected_faces[i]
  var d=selected_faces[i+1]
  var offs=Vector2((d.x+a.x)*.5,(d.z+a.z)*.5)-pflat
  var distance_squared=offs.length_squared()
  if distance_squared>20164.:continue
  var u=Vector3(d.x-a.x,.0,d.z-a.z)
  var len2=u.length_squared()
  var lp=p-a
  var length=sqrt(len2)
  var limit=RADIUS+.5*length
  if distance_squared>limit*limit:continue
  u/=maxf(.001,length)
  var n=Vector3(-u.z,0.,u.x)
  var dist=lp.dot(n)
  if dist<.313 or dist>RADIUS:continue
  if n.dot(facing)-absf(n.dot(rays_x))-absf(n.dot(rays_y))>-.072:continue
  var u0=lp.dot(u)
  var fwd=offs.dot(faces_line)
  if fwd<-.644*length-1. and absf(facing.y)<.76:continue
  var first=0
  var after=RAYS
  if upright:
   var left_end=-lp-u*.023
   var right_end=d-p+u*.023
   var start_depth=flat.dot(left_end)
   var end_depth=flat.dot(right_end)
   if maxf(start_depth,end_depth)<-.003:continue
   if start_depth>.07 and end_depth>.07:
    var x0=right.dot(left_end)/start_depth
    var x1=right.dot(right_end)/end_depth
    var min_x=minf(x0,x1)
    var max_x=maxf(x0,x1)
    var lo=ceilf(CENTRE+minf(min_x*low,min_x*high)*projected-.02)
    var hi=floorf(CENTRE+maxf(max_x*low,max_x*high)*projected+.02)
    if lo>hi or hi<0. or lo>=SAMPLE_X:continue
    first=maxi(0,int(lo))*SAMPLE_Y
    after=mini(SAMPLE_X,1+int(hi))*SAMPLE_Y
  count+=1
  for r in range(first,after):
   var dir=rays[r]
   var slope=-dir.dot(n)
   if slope<=.012:continue
   var reach=dist/slope
   if reach>=dots[r]:continue
   var y=p.y+dir.y*reach
   if y>d.y or y<a.y:continue
   var t=u0+dir.dot(u)*reach
   if t<-.021 or t>length+.021:continue
   dots[r]=reach
   ids[r]=i
 for r in RAYS:
  var i=ids[r]
  if i<0:continue
  var band=[1.16,1.27,.798][r%SAMPLE_Y]
  var weight=band/(1.+dots[r]*.032)
  var type=floori(selected_faces[i+2].x)
  if type in [4,5,6,7] or type>=10:weight*=1.43
  query[i]=query.get(i,0.)+weight
 scores.clear()
 var ranked=[]
 for key in query:
  var a=selected_faces[key]
  var end=selected_faces[key+1]
  var n=Vector3(a.z-end.z,.0,end.x-a.x).normalized()
  var pl=Plane(n,n.dot(a))
  var w=query[key]
  for old in planes:
   if old.normal.dot(n)>.9997 and absf(old.d-pl.d)<.25:w*=1.19
  ranked.append([w,pl,key])
 ranked.sort_custom(func(u,v):return u[0]>v[0])
 var chosen=[]
 for row in ranked:
  var pl:Plane=row[1]
  if not chosen.is_empty() and absf(pl.distance_to(selected_faces[chosen[0][2]]))<.29 and pl.normal.dot(chosen[0][1].normal)>.999:continue
  if row[0]<=.267 or enabled==0:break
  # Balanced mode only pays for a second view at a corner with two
  # substantial glass walls. Keep small, distant walls on the skyline map.
  if enabled==1 and not chosen.is_empty() and row[0]<maxf(2.81,chosen[0][0]*.189):break
  chosen.append(row)
  if chosen.size()==2:break
 agree(chosen,instant)
 metric=Time.get_ticks_usec()-tm
 prev_search=p
 prev_fov=lens.fov
 prev_basis=g.basis
 if debug_mirror:print("PLATES ",p,"  ",planes," weights ",scores,"  ",count," candidates ",metric,"us")

func update(force=false):
 resize()
 if enabled<=0 or not visible or sun.indoors:return
 var tf=lens.global_transform
 if not force and lens.is_physics_interpolated_and_enabled():
  tf=lens.get_global_transform_interpolated()
 var pos=tf.origin
 var turn=tf.basis.z.distance_squared_to(prev_basis.z)
 age+=1
 var distance=pos.distance_squared_to(prev_search)
 var cut=distance>70. or turn>.571 or prev_fov<.0 or absf(lens.fov-prev_fov)>18.
 # Limit spatial error as well as using the periodic query. A low rendering
 # rate should not postpone a switch by several metres at a street corner.
 if force or cut or distance>1.23 or turn>.015 or absf(lens.fov-prev_fov)>3.21 or (age%7==0 and (turn>.0022 or distance>.44)):
  choose(tf,cut)
  force=true
 var tick=Engine.get_process_frames()
 if tick!=last_draw:
  last_draw=tick
  if step_mix(get_process_delta_time()):force=true
 if planes[0]==NONE and planes[1]==NONE:return
 var motion=tf.origin.distance_to(previous.origin)
 var turn_delta=previous.basis.transposed()*tf.basis
 var moving=not tf.is_equal_approx(previous)
 previous=tf
 if not force and not moving and age%3!=0:return
 for i in 2:
  var plane:Plane=planes[i]
  if plane==NONE:continue
  var n=plane.normal
  var d=plane.distance_to(pos)
  if d<.095 or d>RADIUS+25.:
   reset_one(i)
   continue
  var camera:Camera3D=cameras[i]
  var port:SubViewport=mirrors[i]
  # Stagger just one frame. Refresh both for a new plane, camera cuts,
  # zoom, significant parallax or more than 2 degrees of rotation.
  if moving and not force and tick-painted[i]==1 and (tick+i)%2==1 and absf(camera.fov-lens.fov)<.012:
   var slope=tan(deg_to_rad(lens.fov)*.5)
   var parallax=motion*port.size.y/(2.*slope*maxf(.28,d))
   if parallax<1.75 and turn_delta.get_rotation_quaternion().get_angle()<.035:
    var projection=Basis.from_scale(Vector3(slope*float(last_size.x)/maxf(1.,last_size.y),slope,1.))
    mirror_shift(i,projection.inverse()*turn_delta*projection)
    continue
  mirror_shift(i,Basis.IDENTITY)
  painted[i]=tick
  var normal=Vector4(n.x,n.y,n.z,plane.d)
  if presented[i]!=normal:
   presented[i]=normal
   for k in ["facade","return_wall","streetglass","foyer"]:
    if b.mats.has(k):b.mats[k].set_shader_parameter("side"+str(i),normal)
  var basis=Basis(-tf.basis.x.bounce(n),tf.basis.y.bounce(n),tf.basis.z.bounce(n))
  camera.global_transform=Transform3D(basis,pos-2.*d*n)
  var aperture=tan(deg_to_rad(lens.fov)*.5)
  var max_dot=maxf(.56,-basis.z.dot(n)+aperture*(absf(basis.x.dot(n))*float(last_size.x)/maxf(1.,last_size.y)+absf(basis.y.dot(n))))
  camera.near=maxf(.107,d/max_dot-.145)
  camera.fov=lens.fov
  port.render_target_update_mode=SubViewport.UPDATE_ONCE
  updates+=1


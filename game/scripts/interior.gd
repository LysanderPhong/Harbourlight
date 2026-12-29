extends Node3D
# Shared metric construction for the late-bound interiors. One instance stream
# per primitive, a separate glass pass and independent collision silhouettes.
const FONT=preload("res://ui/strong.otf")
const REGULAR=preload("res://ui/regular.otf")
const MTR_SUNG_BASE=preload("res://ui/mtr_sung.ttf")
const MTR_SANS_BASE=preload("res://ui/mtr_sans.ttf")
static var mtr_sung:FontVariation
static var mtr_sans:FontVariation
static var mtr_sung_med:FontVariation

static func _mtr_font(use_sung:bool,bold:bool=true)->Font:
 if mtr_sung==null:
  mtr_sung=FontVariation.new()
  mtr_sung.base_font=MTR_SUNG_BASE
  mtr_sung.variation_opentype={2003265652:700}
  mtr_sung_med=FontVariation.new()
  mtr_sung_med.base_font=MTR_SUNG_BASE
  mtr_sung_med.variation_opentype={2003265652:600}
  mtr_sans=FontVariation.new()
  mtr_sans.base_font=MTR_SANS_BASE
  mtr_sans.variation_opentype={2003265652:600}
 if use_sung:return mtr_sung if bold else mtr_sung_med
 return mtr_sans

static func _has_cjk(text:String)->bool:
 for i in text.length():
  var code=text.unicode_at(i)
  if code>=0x4E00 and code<=0x9FFF:return true
  if code>=0x3400 and code<=0x4DBF:return true
 return false
const FINISH=preload("res://shaders/interiors.gdshader")
const WHITE="f7f4e9"
const CHARCOAL="283338"
const BRASS="c3a06c"
const SILVER="bac4c4"
const BLACK="131c22"
const RAIL="092333"
const PAPER="fff5e6"
const AMBER="ffbf53"
const JADE="72f4bd"
const BASIC=0
const MARBLE=1
const FLOOR=2
const WOOD=3
const TILE=4
const METAL=5
const PANEL=6
const FABRIC=7
const WARNING=8
const BRICK=9
const GLASS=10
var e
var g
var b
var body:StaticBody3D
var surface:ShaderMaterial
var groups={}
var primitives=0
var scene_plan=PackedFloat32Array()
var annex=false
var trace_layout=""
var publish_surfaces=false
var invisible_proxy=false
var lights=[]
var total=0.
var start=Vector3.ZERO
var look=.0
var tilt=-.084
var detail=""
var theme="32827e"
var radius=112.
var lines=[]
var circuit=[]
var busy=false
var count=0
var palette={}
var far_view=false
var polished=false
var plane_y=.0
var polished_storeys=[]
var mirror_changed=1.e5
var reflected
var mirror_pass:SubViewport
var observer:Camera3D
var previous_size=Vector2i.ZERO

# The floor is isolated from the mirrored scene on its own render layer.
# Each view uses the physical camera rather than an environment billboard.
func polish(level=.0,amount=.28):
 if not g or g.quality<1 or DisplayServer.get_name()=="headless":return
 polished=true
 plane_y=level
 if polished_storeys.is_empty():polished_storeys=[level]
 mirror_pass=SubViewport.new()
 mirror_pass.name="StoneReflection"
 mirror_pass.own_world_3d=false
 mirror_pass.canvas_cull_mask=0
 mirror_pass.positional_shadow_atlas_size=0
 mirror_pass.render_target_update_mode=SubViewport.UPDATE_DISABLED
 mirror_pass.use_taa=false
 if trace_layout=="metro_air":mirror_pass.use_occlusion_culling=true
 mirror_pass.mesh_lod_threshold=2.16
 add_child(mirror_pass)
 observer=Camera3D.new()
 observer.cull_mask=1|2|4|8|16|131072
 observer.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
 mirror_pass.add_child(observer)
 observer.current=true
 var env=g.air.env.duplicate()
 env.ssao_enabled=false
 env.ssr_enabled=false
 env.ssil_enabled=false
 env.glow_enabled=false
 env.volumetric_fog_enabled=false
 env.tonemap_mode=Environment.TONE_MAPPER_LINEAR
 env.tonemap_exposure=1.
 env.adjustment_enabled=false
 observer.environment=env
 reflected=surface.duplicate()
 reflected.set_shader_parameter("reflection_buffer",mirror_pass.get_texture())
 reflected.set_shader_parameter("shine",amount)
 process_priority=23

func _process(_dt:float):
 if not polished or not is_instance_valid(g) or not g.air.indoors:return
 var c=g.cam
 var vp=c.get_viewport().get_visible_rect().size
 if vp.x<3.:return
 if Vector2i(vp)!=previous_size:
  var w=mini(roundi(vp.x),[552,768,1200][g.quality])
  mirror_pass.size=Vector2i(w,maxi(8,roundi(vp.y*w/vp.x)))
  previous_size=Vector2i(vp)
 var t=c.get_global_transform_interpolated() if c.is_physics_interpolated_and_enabled() else c.global_transform
 var o=t.origin
 if trace_layout=="metro_air":hall_passengers(o)
 if polished_storeys.size()>1:
  var altitude=local().y
  # A jump over a staircase must not select another storey's mirror.
  var best=-INF
  for y in polished_storeys:
   if y<altitude+.14 and y>best:best=y
  if is_finite(best) and (g.grounded or absf(altitude-plane_y)>2.55 or mirror_changed>1.e4):plane_y=best
 var plane=global_position.y+plane_y
 if absf(mirror_changed-plane)>.001:
  mirror_changed=plane
  surface.set_shader_parameter("reflect_y",plane)
  reflected.set_shader_parameter("reflect_y",plane)
 if o.y<plane+.021:return
 o.y=plane*2.-o.y
 var v=t.basis
 observer.keep_aspect=c.keep_aspect
 observer.fov=c.fov
 # Closest valid floor hit is a function of pitch and vertical aperture.
 # Retain the near edge while keeping the underside of the storey clipped.
 var depth=absf(v.z.y)+tan(deg_to_rad(c.fov)*.5)*(absf(v.y.y)+absf(v.x.y)*vp.x/vp.y)
 observer.near=maxf(c.near,(plane-o.y)*minf(.93,.946/maxf(depth,.1)))
 observer.far=minf(c.far,148.) if trace_layout=="metro_air" else maxf(c.far,radius)
 observer.global_transform=Transform3D(Basis(v.x.bounce(Vector3.UP),-v.y.bounce(Vector3.UP),v.z.bounce(Vector3.UP)),o)
 mirror_pass.render_target_update_mode=SubViewport.UPDATE_ONCE

func _exit_tree():
 if reflected:reflected.set_shader_parameter("reflection_buffer",null)


func setup(scene):
 begin_interior(scene)
 build()
 finish_interior()

func begin_interior(scene):
 e=scene
 g=e.g
 b=e.b
 name="Hall"
 publish_surfaces=Engine.has_meta("harbour_irradiance")
 body=StaticBody3D.new()
 body.collision_layer=1
 body.collision_mask=0
 add_child(body)
 finishes(b)
 deck(.0)

func finish_interior():
 if not trace_layout.is_empty() and not publish_surfaces:load_bounce()
 if trace_layout=="metro_air" or annex:
  preload("res://scripts/hkia_t1/hall_visibility.gd").build(self)
  preload("res://scripts/hkia_t1/hall_visibility.gd").signs(self)
  # Only solid groups are occluders. The reflective floor has its
  # own bucket, so it cannot obscure the reflected view from below.
  if mirror_pass:mirror_pass.use_occlusion_culling=true
 bake()
 g.cam.far=radius

func finishes(bank):
 b=bank
 surface=ShaderMaterial.new()
 surface.shader=FINISH
 for pair in [["satin","pierwear.png"],["grain_n","granite_tile_03_nor_gl.jpg"],["grain_a","granite_tile_03_arm.jpg"],["vein","granite_tile_diff.jpg"],["board","wood_floor_diff.jpg"],["stone","marble_01_diff.jpg"],["terrazzo","granite_tile_03_diff.jpg"],["oak","wood_table_diff.jpg"],["plaster","plaster_grey_04_diff.jpg"],["hall","concourse_r.png"]]:
  surface.set_shader_parameter(pair[0],b.tex(pair[1]))

func deck(h:float,repeat=Vector4(5.5,4.2,4.8,1.),light="b5cde0"):
 surface.set_shader_parameter("deck",e.ORIGIN.y+h)
 surface.set_shader_parameter("lights",repeat)
 var c=Color(light).srgb_to_linear()
 surface.set_shader_parameter("bounce",Vector3(c.r,c.g,c.b))

func tint(code):
 if not palette.has(code):
  var rgb=Color(code).srgb_to_linear()
  palette[code]=Color(rgb.r,rgb.g,rgb.b,1.)
 return palette[code]

func part(kind:int,p:Vector3,sz:Vector3,basis:Basis,code,finish:int,emission:float):
 var bucket=kind if finish!=GLASS else 3
 if polished and bucket<2 and sz.y<=.664 and absf(basis.y.y)>.99:
  for y in polished_storeys:
   if absf(p.y+sz.y*.5-y)<.065:
    bucket+=4
    break
 if bucket==0 and g and maxf(sz.x,sz.z)<1.986 and sz.y>.025 and minf(sz.x,sz.z)>.023 and (finish==FABRIC or (bevel_panels and finish!=GLASS)):
  bucket=8
 if not groups.has(bucket):groups[bucket]=[]
 var rough=[.564,.267,.311,.447,.293,.293,.681,.85,.52,.754,.2][finish]
 var c=tint(code)
 if not invisible_proxy:groups[bucket].append([Transform3D(basis.scaled_local(sz),p),c,Color(float(finish),-rough if kind==1 else rough,float(primitives+1),emission)])
 if publish_surfaces:
  scene_plan.append_array(PackedFloat32Array([float(primitives+1),kind,finish,emission,p.x,p.y,p.z,sz.x,sz.y,sz.z,basis.x.x,basis.x.y,basis.x.z,basis.y.x,basis.y.y,basis.y.z,basis.z.x,basis.z.y,basis.z.z,c.r,c.g,c.b]))
 primitives+=1

func box(p:Vector3,size:Vector3,code,finish=BASIC,yaw=.0,emission=.0):
 part(0,p,size,Basis(Vector3.UP,yaw),code,finish,emission)

func block(p:Vector3,size:Vector3,code,finish=BASIC,yaw=.0):
 box(p,size,code,finish,yaw)
 hull(p,size,yaw)

func strip(p:Vector3,size:Vector3,code=WHITE,strength=2.32,yaw=.0):
 box(p,size,code,BASIC,yaw,strength)

func hull(p:Vector3,sz:Vector3,yaw=.0):
 g.scenery.add_box(body,p,sz,yaw)

func post(p:Vector3,r:float,h:float,code,finish=METAL,emit=.0):
 part(1,p,Vector3(r*2.,h,r*2.),Basis.IDENTITY,code,finish,emit)

func beam(a:Vector3,z:Vector3,width:float,depth:float,code,finish=METAL,lumens=.0):
 var v=z-a
 if v.length_squared()<.00001:return
 var axis=Vector3.UP if absf(v.normalized().y)<.999 else Vector3.FORWARD
 var basis=Basis.looking_at(v.normalized(),axis)
 part(0,(a+z)*.5,Vector3(width,depth,v.length()),basis,code,finish,lumens)

func rod(a:Vector3,z:Vector3,r:float,code,finish=METAL):
 var v=z-a
 if v.length_squared()<.00001:return
 var axis=Vector3.UP if absf(v.normalized().y)<.999 else Vector3.FORWARD
 var basis=Basis.looking_at(v.normalized(),axis)*Basis(Vector3.RIGHT,PI*.5)
 part(1,(a+z)*.5,Vector3(r*2.,v.length(),r*2.),basis,code,finish,.0)

func load_bounce():
 if not g or DisplayServer.get_name()=="headless" or OS.get_cmdline_user_args().has("--no-gather"):return
 var path="res://world/illumination/"+trace_layout+".hkd"
 # The original 52,338-surface concourse has a different chart order.
 # Keep its asset intact for older layouts. Never attach it to new geometry.
 if trace_layout=="metro_air" and primitives==52644:
  path="res://world/illumination/metro_air_52644.hkd"
 if not FileAccess.file_exists(path):return
 var a=FileAccess.get_file_as_bytes(path)
 if a.size()<24 or a.slice(0,4).get_string_from_ascii()!="HGI2":return
 var n=a.decode_u32(4)
 if n!=primitives:
  print("Lightmap out of date ",trace_layout," ",n," / ",primitives)
  return
 var w=a.decode_u32(8)
 var h=a.decode_u32(12)
 var rows=a.decode_u32(16)
 var length=rows*512*16
 var texels=w*h*4
 var buf=a.slice(20).decompress(length+texels,FileAccess.COMPRESSION_DEFLATE)
 if buf.size()!=length+texels:return
 apply_bounce(w,h,rows,buf.slice(0,length),buf.slice(length))

func apply_bounce(w:int,h:int,rows:int,charts:PackedByteArray,pixels:PackedByteArray):
 var regions=ImageTexture.create_from_image(Image.create_from_data(512,rows,false,Image.FORMAT_RGBAF,charts))
 var img=Image.create_from_data(w,h,false,Image.FORMAT_RGBA8,pixels)
 var gather=ImageTexture.create_from_image(img)
 for mat in [surface,reflected]:
  if mat:
   mat.set_shader_parameter("rt_light",gather)
   mat.set_shader_parameter("texel_map",regions)
   mat.set_shader_parameter("use_gather",true)
 print("Baked interior ",trace_layout," ",w,"x",h)

# Split only the large halls. Batches retain source indices so baked
# per-face lighting remains identical across visibility changes.
var level_groups=[[],[],[]]
func bake():
 var sections={}
 for key in groups:
  # Split the concourse, terminal, piers and Sky Bridge into independently
  # culled batches. Custom data keeps the original baked face index.
  if (trace_layout=="metro_air" or annex) and not publish_surfaces:
   airport_bins(sections,key,0,groups[key].size())
   continue
  if trace_layout!="west" or publish_surfaces:
   sections[key]=groups[key]
   continue
  for op in groups[key]:
   var t:Transform3D=op[0]
   var h=.5*(absf(t.basis.x.y)+absf(t.basis.y.y)+absf(t.basis.z.y))
   var low=t.origin.y-h
   var high=t.origin.y+h
   var ceiling=int(high<5.48 and t.origin.z< -42.317)
   if low>6.26 and t.origin.z> -62.:ceiling=2
   var q=key+ceiling*16
   if key in [0,1,2,8] and groups[key].size()>206:
    var x=clampi(floori((t.origin.x+54.)/39.),0,2)
    var z=clampi(floori((86.-t.origin.z)/53.),0,6)
    q+=64*(1+x+3*z)
   if not sections.has(q):sections[q]=[]
   sections[q].append(op)
 for index in sections:upload_section(index,sections[index])
 groups.clear()

# Share the same partition and upload path with the incremental AIR build.
# Each job consumes a consecutive range; insertion order, lightmap offsets,
# cull bounds and draw batches stay identical to synchronous baking.
func airport_bins(sections,key,first,last):
 for i in range(first,last):
  var op=groups[key][i]
  var point=op[0].origin
  var col=clampi(floori((point.x+24.)/48.),0,16)
  var row=clampi(floori((point.z+32.)/36.),0,12)
  if annex:
   col=clampi(floori((point.x+750.)/86.),0,47)
   row=clampi(floori((point.z+800.)/80.),0,27)
  var bin_id=key+64*(1+col+48*row)
  if not sections.has(bin_id):sections[bin_id]=[]
  sections[bin_id].append(op)

func upload_section(index,set_data):
 var key=int(index)%16
 var mesh
 if key%4==0 or key==3:mesh=BoxMesh.new()
 if key%4==1:
  mesh=CylinderMesh.new()
  mesh.height=1.
  mesh.radial_segments=72 if name=="ClockHall" else 22
  mesh.rings=1
 if key==8:mesh=comfort_mesh().duplicate()
 if key==2:
  mesh=SphereMesh.new()
  mesh.radial_segments=10
  mesh.rings=5
 if key==3:
  var glaze=ShaderMaterial.new()
  glaze.shader=preload("res://shaders/glassrail.gdshader")
  glaze.set_shader_parameter("wipe",b.tex("flow.png"))
  glaze.set_shader_parameter("environment_map",surface.get_shader_parameter("hall"))
  mesh.material=glaze

 elif key==8:mesh.surface_set_material(0,surface)
 elif key in [4,5]:mesh.material=reflected
 else:mesh.material=surface
 var mm=MultiMesh.new()
 mm.transform_format=MultiMesh.TRANSFORM_3D
 mm.use_colors=true
 mm.use_custom_data=true
 mm.mesh=mesh
 mm.instance_count=set_data.size()
 for i in set_data.size():
  var op=set_data[i]
  mm.set_instance_transform(i,op[0])
  mm.set_instance_color(i,op[1])
  mm.set_instance_custom_data(i,op[2])
 var inst=MultiMeshInstance3D.new()
 inst.multimesh=mm
 if g:inst.layers=2
 if key in [4,5]:inst.layers=1<<18
 if key==3:inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(inst)
 var level_id=int(index/16)%4
 if level_id>0:level_groups[level_id].append(inst)

func lamp(p:Vector3,color,energy:float,reach:float,shadow=false,gloss=.084):
 var node=OmniLight3D.new()
 node.position=p
 node.light_color=Color(color)
 node.light_energy=energy
 node.omni_range=reach
 node.omni_attenuation=1.27
 # A staged airport may be built while the player is still on the street.
 # Set each lamp for its destination, not the active outdoor camera.
 var staged=e and e.room and e.room.has_meta("airport_preload")
 node.light_specular=gloss*(.329 if g and (g.air.indoors or staged) else 1.)
 node.light_size=.027
 node.shadow_enabled=shadow and g.quality>=1
 node.shadow_bias=.055
 node.shadow_normal_bias=.55
 node.shadow_opacity=.57
 node.shadow_blur=1.47
 add_child(node)
 lights.append(node)
 return node

# Scope the typeface to the construction pass. Terminal builds the airport
# station first and then draws the check-in hall on the same node.
var rail_lettering=false
func sign_font(value:String,light:bool=true)->Font:
 if rail_lettering:return _mtr_font(_has_cjk(value),light)
 return FONT if light else REGULAR

func text3(value:String,p:Vector3,height:float,code=PAPER,yaw=.0,width=999.,light=true,lettering:Font=null):
 var label=Label3D.new()
 var font=lettering if lettering else sign_font(value,light)
 var size=76
 label.font=font
 label.font_size=size
 label.text=value
 label.pixel_size=minf(height/float(size),width/maxf(1.,font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x))
 label.modulate=Color(code)
 label.position=p
 label.rotation.y=yaw
 label.outline_size=0
 label.shaded=not light or height>.085 and light and height<.331
 if label.shaded and light:label.modulate*=Color(1.27,1.27,1.27)
 label.double_sided=false
 label.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 label.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
 add_child(label)
 return label

func panel(at:Vector3,w:float,cn:String,en:String,yaw=.0,accent="",ht=.81,background=RAIL):
 var face=Basis(Vector3.UP,yaw)
 box(at,Vector3(w,ht,.123),background,BASIC,yaw,.67)
 strip(at+face*Vector3(.0,ht*-.421,.067),Vector3(w-.016,ht*.072,.017),accent if accent!="" else theme,.98,yaw)
 text3(cn,at+face*Vector3(0.,ht*.142,.067),ht*.36,WHITE,yaw,w-.24)
 text3(en,at+face*Vector3(0.,ht*-.184,.067),ht*.196,"d9e6ed",yaw,w-.22)

func upright(at:Vector3,h:float,diameter:float,code,kind=MARBLE):
 var size=Vector3(diameter,h,diameter)
 block(at+Vector3.UP*h*.5,size,code,kind)
 for y in [.117,h-.106]:
  box(at+Vector3.UP*y,Vector3(diameter+.031,.211,diameter+.031),SILVER,METAL)
 box(at+Vector3.UP*.249,Vector3(diameter+.018,.027,diameter+.018),CHARCOAL,METAL)

func person(style:String,at:Vector3,yaw:float,sit=false,hobby=""):
 var pos=at+Vector3.UP*(.499 if sit else .018)
 var human=e.add_passenger(style,pos,yaw,sit,false,self)
 e.occupants.append(human)
 human.set_deck(at.y,pos.y if sit else .0)
 var person_frame=e.room.global_transform.affine_inverse()*global_transform
 var c=e.person_body(person_frame*Vector3(pos.x,.0,pos.z),yaw+person_frame.basis.get_euler().y,sit)
 c.position.y+=at.y
 if hobby!="":human.journey_read(b,hobby,at.y,human.phase_offset)
 return human

# Only partition stationary passengers in the enclosed check-in halls.
# Do not cull the buildings, the ramp or window views across the apron.
# The rail core separates T1 from T2. The pier beyond each end of
# these rooms turns through a connector or a separate APM building.
var concourse=0
var hall_count=-1
var hall_eye=Vector3.INF
var hall_deck=false
var masked_passengers=[]
func hall_passengers(eye:Vector3):
 var p=eye-e.ORIGIN
 var zone=0
 if not g.free_cam and p.y> -19. and p.y<5.:
  if p.x>28. and p.x<109. and p.z> -12. and p.z<163.:zone=1
  elif p.x< -284. and p.x> -410. and p.z> -32. and p.z<101.:zone=2
 # Use the same escape openings as terminal.level_connection. Keep the
 # entire lower deck visible on both approaches to an escalator.
 var upper=p.y> -5.56 and p.y< -1.6 and ((zone==1 and p.x<87.) or (zone==2 and p.x> -402.))
 if zone==concourse and hall_count==e.occupants.size() and upper==hall_deck and (zone==0 or hall_eye.distance_squared_to(p)<4.):return
 hall_eye=p
 hall_deck=upper
 concourse=zone
 hall_count=e.occupants.size()
 var hidden={}
 if zone:
  # Do not hide architectural groups. Their shadows can reach the hall.
  if zone==2 and e.rail:
   for train in [e.rail,e.rail.partner]:
    if is_instance_valid(train):
     for rider in train.crowd:hidden[rider.actor]=true
 if not zone:
  for node in masked_passengers:
   if is_instance_valid(node):node.visible=true
  masked_passengers.clear()
  return
 for human in e.occupants:
  var q=human.global_position-e.ORIGIN
  var separated=q.x< -219. or q.x>768. or q.z< -439. or q.z>311.
  if zone==2:separated=q.x> -72. or q.z>518. or q.z< -223.
  if upper and q.y< -10. and absf(q.x-p.x)>10.:
   if zone==2:separated=q.x> -400. or absf(q.z-23.)>12.
   elif q.x>86. and q.z<49.:separated=true
  if zone==2 and p.x< -322. and q.z>118.:
   # The pier is entered through the opening at z = MID + 72.
   var entry=lerpf(p.x,q.x,(108.15-p.z)/(q.z-p.z))
   if entry< -321. or entry> -271.:separated=true
  if separated:hidden[human.actor]=true
 for node in masked_passengers:
  if is_instance_valid(node) and not hidden.has(node):node.visible=true
 for node in hidden:
  if node.visible:node.visible=false
 masked_passengers=hidden.keys()

var static_near=PackedInt32Array()
var static_eye=Vector3.INF
var anim_tick=0
var anim_saved=PackedFloat32Array()
var last_pose_frame=-1
var pose_time=.0
func stationary_passengers(dt:float):
 # Interleave distant poses while keeping people beside the camera at
 # full update rate. Accumulate the interval so every watch keeps time.
 var q=local()
 var airport=trace_layout=="metro_air"
 if airport and not is_visible_in_tree():return
 if airport and Engine.is_in_physics_frame():
  # During catch-up only the last skeleton reaches a viewport. Advance
  # the same clock at the next sample instead of reskinning twice.
  pose_time+=dt
  var drawing=Engine.get_process_frames()
  if last_pose_frame==drawing:return
  dt=pose_time
  pose_time=.0
  last_pose_frame=drawing
 var planes=g.cam.get_frustum() if airport else []
 anim_tick+=1
 if anim_saved.size()!=e.occupants.size():anim_saved.resize(e.occupants.size())
 var eye=g.cam.global_position if airport else Vector3.ZERO
 if airport:hall_passengers(eye)
 if airport and (primed_people!=e.occupants.size() or eye.distance_squared_to(static_eye)>16. or anim_tick%32==0):
  static_eye=eye
  static_near.clear()
  for j in e.occupants.size():
   if j>=primed_people or e.occupants[j].global_position.distance_squared_to(eye)<24025.:static_near.append(j)
 for i in (static_near if airport else range(e.occupants.size())):
  var n=e.occupants[i]
  if not n.visible:continue
  if airport and i<primed_people and not n.actor.visible:continue
  var r=n.global_position.distance_squared_to(eye) if airport else n.position.distance_squared_to(q)
  if airport and r>22500.:
   # Distant travellers beyond the reach of the floor mirror retain their
   # last seated/standing pose. Still solve once on entry, before the first view.
   if anim_tick>1 and i<primed_people:continue
  var mask=0 if r<144. else (1 if r<760. else (3 if r<3099. else 7))
  anim_saved[i]+=dt
  if (anim_tick+i)&mask and (not airport or i<primed_people):continue
  # Keep a generous margin behind the camera for shadows and turns.
  # Only spread poses outside the view. Keep their full elapsed time.
  if airport and i<primed_people and r>144. and ((anim_tick+i)&15) and planes.size()==6:
   var at=n.global_position
   if planes[2].distance_to(at)>18. or planes[4].distance_to(at)>18.:continue
  n.animate(minf(anim_saved[i],.272),.0,false,false,.0)
  anim_saved[i]=.0
 if airport:primed_people=e.occupants.size()

var primed_people=0
func build():pass
func adapt():g.cam.far=radius
func daylight(large=false):
 var d=DirectionalLight3D.new()
 d.sky_mode=DirectionalLight3D.SKY_MODE_LIGHT_ONLY
 d.light_angular_distance=.861
 d.light_specular=.454
 d.shadow_enabled=g.quality>0
 d.shadow_bias=.021
 d.shadow_normal_bias=.914
 d.shadow_blur=1.317
 d.shadow_opacity=.969
 d.shadow_caster_mask=2|16|(1<<18)
 d.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
 d.directional_shadow_split_1=.091
 d.directional_shadow_split_2=.263
 d.directional_shadow_split_3=.571
 d.directional_shadow_max_distance=145. if large else 51.
 d.directional_shadow_blend_splits=true
 d.directional_shadow_fade_start=.838
 add_child(d)
 return d

func mood(global_exposure:float,large=false,beam=0.):
 var env=g.air.env
 var q=g.quality
 env.ssao_power=1.43
 env.ssao_intensity=2.79 if not large else 3.03
 env.ssao_light_affect=.61
 env.ssao_radius=.81 if not large else 1.41
 env.ssao_detail=2.888
 env.ssil_enabled=q>=2 and not OS.get_cmdline_user_args().has("--no-ssil")
 env.ssil_radius=3.58 if not large else 6.467
 env.ssil_intensity=1.28
 env.ssil_sharpness=.845
 env.ssil_normal_rejection=.921
 env.ssr_enabled=false
 env.glow_hdr_threshold=1.51
 env.glow_intensity=.244
 g.air.local_exposure=global_exposure
 env.tonemap_exposure=global_exposure*pow(2.,g.air.compensation)
 env.volumetric_fog_enabled=q>=2 and beam>.0 and not OS.get_cmdline_user_args().has("--no-rays")
 if env.volumetric_fog_enabled:
  env.volumetric_fog_density=beam
  env.volumetric_fog_albedo=Color("ecf1f6")
  env.volumetric_fog_emission_energy=.0
  env.volumetric_fog_ambient_inject=.127
  env.volumetric_fog_gi_inject=.0
  env.volumetric_fog_anisotropy=.476
  env.volumetric_fog_length=96. if large else 38.
  env.volumetric_fog_detail_spread=1.78
  env.volumetric_fog_temporal_reprojection_enabled=true
  env.volumetric_fog_temporal_reprojection_amount=.805
 if observer:
  observer.environment.ambient_light_color=env.ambient_light_color
  observer.environment.ambient_light_energy=env.ambient_light_energy
  observer.environment.volumetric_fog_enabled=false
  observer.environment.fog_enabled=false
  observer.environment.ssil_enabled=false
 var space_type=0.
 if trace_layout=="metro_air":space_type=1.
 elif trace_layout=="west":space_type=2.
 elif trace_layout.begins_with("metro_"):space_type=3.
 elif trace_layout.is_valid_int():space_type=4.
 var grade=Vector4(1. if large else .0,g.air.night,g.air.clock_id,space_type)
 for mat in [surface,reflected]:
  if mat:mat.set_shader_parameter("room",grade)

func height_at(_p:Vector3)->float:return .0
func fit(w:Vector3):return w
func label()->String:return "回到街上"
func hints()->String:return ""
func interact():e.leave()
func action():e.leave()
func use():pass
func moving_lift()->bool:return busy
func tick(dt:float):total+=dt
func position_player():
 g.player.position=e.ORIGIN+start
 g.yaw=look
 g.pitch=tilt
 g.avatar.rotation.y=look+PI
 g.motion=Vector3.ZERO
 g.grounded=true
 g.fall=.0
 g.jump_buffer=.0
 g.player.reset_physics_interpolation()
 g.camera_reset=true
func local()->Vector3:return g.player.position-e.ORIGIN
func floor_at(x:float,z:float)->Vector3:return Vector3(x,height_at(Vector3(x,0.,z)),z)

func plant(at:Vector3,scale_m=1.,pot=CHARCOAL):
 var r=.29*scale_m
 var h=.511*scale_m
 post(at+Vector3.UP*(h*.5),r,h,pot,MARBLE)
 hull(at+Vector3.UP*(h*.5),Vector3(r*1.84,h,r*1.84))
 post(at+Vector3.UP*(h-.017),r+.007,.045,BRASS)
 post(at+Vector3.UP*(h+.007),r-.023,.017,"30241c",BASIC)
 var seed0=sin(at.z*1.63+at.x*5.97)*3.
 for i in 22:
  var phi=seed0+i*2.4
  var reach=(.061+.451*i/21.)*scale_m
  var end=at+Vector3(sin(phi)*reach,h+scale_m*(.346+.641*(1.-i/21.)+.184*sin(i*4.2)),cos(phi)*reach)
  var base=at.lerp(end,.17)
  base.y=at.y+h
  var bend=base.lerp(end,.64)+Vector3.UP*(.108*scale_m)
  rod(base,bend,.006*scale_m,"47632b",BASIC)
  var angle=Basis.looking_at((end-bend).normalized(),Vector3.UP)
  var hue=["45692f","2c5835","365b2d","487f39","87a351"][posmod(i,5)]
  part(2,bend.lerp(end,.51),Vector3(.132,.025,.441+.11*sin(i))*scale_m,angle,hue,BASIC,.143)
  part(2,bend.lerp(base,.136),Vector3(.112,.025,.337)*scale_m,Basis.looking_at((bend-base).normalized(),Vector3.UP),hue,BASIC,.083)

func seats(at:Vector3,n:int,yaw=.0,fabric="456172",upscale=false):
 var basis=Basis(Vector3.UP,yaw)
 var pitch=.694 if upscale else .626
 var length=pitch*n
 var deep=.704 if upscale else .544
 var btm=.408 if upscale else .166
 var arm="785741" if upscale else SILVER
 hull(at+basis*Vector3(0.,.394,-.046),Vector3(length,.83,deep+.112),yaw)
 box(at+basis*Vector3(0.,.298,-.041),Vector3(length-.067,.129,.236),CHARCOAL,METAL,yaw)
 for s in [-1.,1.]:
  box(at+basis*Vector3(s*(length*.5-.364),.179,.0),Vector3(.092,.358,.237),CHARCOAL,METAL,yaw)
  box(at+basis*Vector3(s*(length*.5-.364),.029,.0),Vector3(.093,.057,deep),SILVER,METAL,yaw)
 for i in n:
  var c=at+basis*Vector3((i-.5*(n-1))*pitch,.0,.0)
  box(c+basis*Vector3(.0,.496-btm*.5,.0),Vector3(pitch-.025,btm,deep),fabric,FABRIC,yaw)
  part(0,c+basis*Vector3(.0,.736,-deep*.471),Vector3(pitch-.023,.55,.139),basis*Basis(Vector3.RIGHT,-.127),fabric,FABRIC,.0)
  part(0,c+basis*Vector3(.0,.739,-deep*.471-.061),Vector3(pitch-.017,.555,.068),basis*Basis(Vector3.RIGHT,-.127),arm,WOOD if upscale else METAL,.0)
  for s in [-1.,1.]:
   if i>0 and s<.0:continue
   var side=c+basis*Vector3(s*pitch*.5,.0,.0)
   box(side+basis*Vector3(.0,.69,-.018),Vector3(.056,.053,.531),arm,WOOD if upscale else METAL,yaw)
   box(side+basis*Vector3(.0,.544,.192),Vector3(.038,.291,.048),SILVER,METAL,yaw)

func railing(a:Vector3,c:Vector3,width:float):
 # Extrude vertically along the flight. A tilted box exposes a sloped upper
 # face that can catch a descending capsule and rearm the jump buffer.
 var owner=body.create_shape_owner(body)
 var mid=(a+c)*.5
 var side=(c-a).cross(Vector3.UP).normalized()*width*.5
 var points=PackedVector3Array()
 for end in [a,c]:
  for edge in [-side,side]:
   for h0 in [-.218,1.87]:
    points.append(end-mid+edge+Vector3.UP*h0)
 var col=ConvexPolygonShape3D.new()
 col.points=points
 body.shape_owner_set_transform(owner,Transform3D(Basis.IDENTITY,mid))
 body.shape_owner_add_shape(owner,col)

func stairs(x:float,z0:float,z1:float,h0:float,h1:float,width:float,edge=true,tone="929a96"):
 var m=ceili(absf(h1-h0)/.168)
 var dz=(z1-z0)/m
 var dy=(h1-h0)/m
 for i in m:
  var p=Vector3(x,h0+dy*(i+.5),z0+dz*(i+.5))
  box(p-Vector3.UP*.153,Vector3(width,.285,absf(dz)+.003),tone,FLOOR)
  box(p+Vector3(0.,-.005,-.396*dz*signf(dy)),Vector3(width-.021,.026,.048),"cca456" if i==0 or i==m-1 or i%14==0 else "323839",METAL)
  box(p+Vector3(0.,-.004,.371*dz),Vector3(width-.02,.022,.016),CHARCOAL,METAL)
 for s in [-1.,1.]:
  var side=s*(width*.5-.071)
  var a=Vector3(x+side,h0,z0)
  var q=Vector3(x+side,h1,z1)
  if edge:
   beam(a+Vector3.UP*.466,q+Vector3.UP*.466,.093,.876,"698182",GLASS)
   beam(a,q,.185,.233,SILVER)
   beam(a+Vector3.UP*.909,q+Vector3.UP*.909,.122,.118,CHARCOAL)
   beam(a+Vector3.UP*.782,q+Vector3.UP*.782,.132,.044,"fff0cd",BASIC,1.57)
   railing(a,q,.125)
  var shift=Vector3(-s*.111,.912,.0)
  rod(a+shift,q+shift,.033,SILVER)
  var divs=ceili(absf(z1-z0)/1.39)
  for i in divs+1:
   var c=a.lerp(q,float(i)/divs)
   rod(c+shift,c+Vector3(-s*.111,.0,.0),.022,SILVER)

func inlay(x,y,z,length,depth,code=AMBER):
 box(Vector3(x,y+.009,z),Vector3(length,.017,depth),code,WARNING)

func ticket_bank(at:Vector3,count_m:int,dir=.0):
 var axis=Basis(Vector3.UP,dir)
 var w=1.046*count_m
 block(at+Vector3.UP*1.03,Vector3(w,2.06,.688),"3c4a54",METAL,dir)
 for i in count_m:
  var origin=at+axis*Vector3((i-(count_m-1.)*.5)*1.046,.0,.359)
  var c="176d82" if i%2==0 else "385870"
  box(origin+axis*Vector3(.0,1.016,.0),Vector3(1.021,2.028,.056),c,METAL,dir)
  box(origin+axis*Vector3(.0,1.338,.035),Vector3(.877,.79,.036),SILVER,METAL,dir)
  box(origin+axis*Vector3(-.099,1.426,.059),Vector3(.537,.416,.055),BLACK,BASIC,dir)
  strip(origin+axis*Vector3(-.099,1.426,.088),Vector3(.48,.358,.015),"a8d4e0",1.34,dir)
  for k in 4:strip(origin+axis*Vector3(-.106,1.324+k*.068,.099),Vector3(.38 if k<3 else .287,.039,.008),["147569","ddae4f","237599","153849"][k],.836,dir)
  for k in 3:
   box(origin+axis*Vector3(.28,1.535-k*.19,.054),Vector3(.154,.081,.058),BLACK,BASIC,dir)
   strip(origin+axis*Vector3(.28,1.535-k*.19,.085),Vector3(.124,.023,.009),JADE,1.44,dir)
  box(origin+axis*Vector3(0.,.782,.034),Vector3(.569,.193,.069),CHARCOAL,METAL,dir)
  strip(origin+axis*Vector3(.0,.863,.072),Vector3(.519,.016,.016),AMBER,1.48,dir)
  text3("車票   Tickets" if i%2==0 else "增值   Add Value",origin+axis*Vector3(0.,1.899,.062),.106,WHITE,dir,.931)
 panel(at+Vector3.UP*2.417,w+.08,"售票及增值","Tickets & Add Value",dir,AMBER,.592)

func roundel(at:Vector3,d:float,yaw=.0):
 var v=Basis(Vector3.UP,yaw)
 part(1,at,Vector3(d*1.076,.087*d,d),v*Basis(Vector3.RIGHT,PI*.5),"c80833",BASIC,.838)
 var shift=v.z*d*.054
 var t=d*.053
 var k=at+shift
 box(k,Vector3(t,.743*d,t*.552),WHITE,BASIC,yaw,1.488)
 for s in [-1.,1.]:
  var last=k+v*Vector3(-.321*d,s*.269*d,.0)
  for i in range(1,19):
   var a=float(i)*PI/18.
   var p=k+v*Vector3(-.321*d*cos(a),s*(.269-.269*sin(a))*d,0.)
   beam(last,p,t,t,WHITE,BASIC,1.415)
   part(2,p,Vector3(t,t,t),Basis.IDENTITY,WHITE,BASIC,1.46)
   last=p

func exit_tile(at:Vector3,code:String,yaw=.0,sz=1.,station="Hong Kong West Kowloon"):
 var v=Basis(Vector3.UP,yaw)
 box(at,Vector3(.557,.871,.047)*sz,RAIL,BASIC,yaw,.75)
 strip(at+v*Vector3(.0,.162,.028)*sz,Vector3(.432,.428,.012)*sz,"487da2",.96,yaw)
 var badge=text3(code,at+v*Vector3(.0,.163,.044)*sz,.344*sz,WHITE,yaw,.397*sz)
 strip(at+v*Vector3(.0,-.146,.028)*sz,Vector3(.555,.078,.017)*sz,"dad4c6",.85,yaw)
 text3("港鐵車站出入口",at+v*Vector3(.0,-.146,.044)*sz,.052*sz,RAIL,yaw,.47*sz)
 text3("06:00 – 24:00",at+v*Vector3(.0,-.254,.041)*sz,.064*sz,WHITE,yaw,.489*sz)
 strip(at+v*Vector3(.0,-.319,.03)*sz,Vector3(.534,.009,.013)*sz,WHITE,1.,yaw)
 text3(station,at+v*Vector3(.0,-.37,.046)*sz,.032*sz,WHITE,yaw,.49*sz)
 return badge

# A unit cube with support loops near the edges. The vertex shader rounds
# it in metres after scaling, preserving a consistent piping radius.
static var upholstered_mesh:ArrayMesh
var bevel_panels=false
func comfort_mesh():
 if upholstered_mesh:return upholstered_mesh
 var positions=PackedVector3Array()
 var directions=PackedVector3Array()
 var attrs=PackedVector2Array()
 var ids=PackedInt32Array()
 var r=[-.5,-.42,-.34,.34,.42,.5]
 var n=r.size()
 var axes=[Vector3.LEFT,Vector3.RIGHT,Vector3.DOWN,Vector3.UP,Vector3.FORWARD,Vector3.BACK]
 for f in 6:
  var m=axes[f]
  var u=Vector3.RIGHT if absf(m.x)<.5 else Vector3.UP
  var v=m.cross(u)
  for y in n:
   for x in n:
    var id=positions.size()
    positions.append(m*.5+u*r[x]+v*r[y])
    directions.append(m)
    attrs.append(Vector2(4.+f,.0))
    if x+1<n and y+1<n:ids.append_array(PackedInt32Array([id,id+n,id+1,id+1,id+n,id+n+1]))
 var data=[]
 data.resize(Mesh.ARRAY_MAX)
 data[Mesh.ARRAY_VERTEX]=positions
 data[Mesh.ARRAY_NORMAL]=directions
 data[Mesh.ARRAY_TEX_UV2]=attrs
 data[Mesh.ARRAY_INDEX]=ids
 upholstered_mesh=ArrayMesh.new()
 upholstered_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
 return upholstered_mesh

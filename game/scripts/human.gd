extends Node3D
# Captured full-body gaits with rolling ground contact, followed by activity layers.
var steps=preload("res://scripts/stride.gd").new()
var palette_buffer=preload("res://scripts/pose_buffer.gd").new()
var mid_hip=Vector3.ZERO
var rig: Skeleton3D
var actor:Node3D
var bones:Dictionary={}
var initial:Dictionary={}
var phase:float=0.
var breath:float=0.
var cycle:float=0.
var quick:float=0.
var aim_amt:float=0.
var airtime:float=0.
var kick:float=0.
var base:Vector3
var foot_bin:int=-999
var is_local=false
var cover:MeshInstance3D
var phone:MeshInstance3D
var onboard
var sitting=false
var wheel_pose
var reading=false
var task=""
var worktime=.0
var tempo=1.
var workplace=[]
var fingertip=.069
var finger_control=false
const PALM_DEPTH={"yan":.06653,"wan":.06397,"lin":.0646,"ho":.08001,"chi":.0712,"wing":.06661,"kwan":.07849,"yat":.08132}
var pulse:Node3D
var skip=0
var skin_id=""
var textile=""
static var cast_library={}
static var wardrobe={}
static var grooms={}
var suit:MeshInstance3D
var pinned:MeshInstance3D
var tweed:ShaderMaterial
var sling=preload("res://scripts/sling.gd").new()
var watch:MeshInstance3D
var past_air=false
var landing=0.
var lean=0.
var stumble=0.
var stumble_side=0.
var walk_dir=Vector3.BACK
var strain=0.
var lid_clock=.0
var blink_next=2.47
var attention=preload("res://scripts/attention.gd").new()
var brow_mat:StandardMaterial3D
var skin:ShaderMaterial
var draw_rate=.0
var dress_time=0.
var leg_data=[]
var distant=preload("res://scripts/street_stride.gd").new()
var knee_bend=.0
var motion_bias=.0
var head_yaw=.0
var still=0.
var rain_lens=.0
# One resident profile reused for all poses. Do not advance the city's
# random stream when adding variation to a passenger.
var tailoring=Vector4.ZERO
var bearing=.0
var handed=.0
var salutation=.0
var weight_shift=.0
var prior_yaw=0.
var grip_spring=.0
var target_heading=Vector3.BACK
var hip_q=Quaternion.IDENTITY
var chest_q=Quaternion.IDENTITY
var arm_pose=[]
var idle_shift=.0
var balance=preload("res://scripts/balance.gd").new()
var punch_state:Dictionary={"active":false,"hand":-1.,"weight":.0,"extend":.0,"windup":.0,"power":1.}
var flinch:float=.0
var flinch_cd:float=.0
var flinch_side:float=1.
var flinch_look:float=.0
var flinch_gesture:float=.0
var stagger_vel:Vector3=Vector3.ZERO
var stagger_time:float=.0

func build(key:String, main_actor=false,wardrobe_dye:String=""):
 skin_id=key
 is_local=main_actor
 if not cast_library.has(key):cast_library[key]=load("res://people/"+key+".glb")
 actor=cast_library[key].instantiate()
 add_child(actor)
 for mesh in actor.find_children("*","MeshInstance3D",true,false):
  mesh.layers=17
 rig=actor.find_child("Skeleton3D",true,false)
 for i in rig.get_bone_count():
  var tag=rig.get_bone_name(i)
  bones[tag]=i
  initial[tag]=rig.get_bone_pose_rotation(i)
 base=rig.get_bone_pose_position(bones.root)
 suit=actor.find_child("Costume",true,false)
 if not is_local:
  phase=randf()*TAU
  phase_offset=phase/TAU
  blink_next=1.631+2.531*phase_offset
  lid_clock=.471*phase_offset
  scale=Vector3.ONE*randf_range(.959,1.041)
  var build_width=sin(phase*9.23)
  bearing=sin(phase*7.09+.52)
  handed=cos(phase*5.83)
  # Alter the model under the actor, preserving the height, origin,
  # collision and the coordinate system used by the route planner.
  actor.scale*=Vector3(1.+.052*build_width,1.,1.+.041*build_width+.016*bearing)
  tailoring=Vector4(.0,cos(phase*4.76),sin(phase*2.83),build_width)
 if suit:
  var evan=key=="evan"
  for mat_i in suit.mesh.get_surface_count():
   var mat=suit.mesh.surface_get_material(mat_i)
   if not evan and mat_i==0:
    var shade=Color("dcd8cc")
    if not is_local:
     var palette=["f7f1e6","ae9290","99acb9","a5b0a3","bfc7d1","cab897","e7c9ad","b0b2ae"]
     if key in ["lin","yat","cho","wing"]:palette=["f3e8d2","eeb3a5","94b8d1","849388","b9c0c7","dfbda1","e3c8aa"]
     if wardrobe_dye in palette:shade=Color(wardrobe_dye)
     else:shade=Color(palette.pick_random())
     textile=shade.to_html(false)
    var code=key+shade.to_html()
    if not wardrobe.has(code):
     var base_key={"ming":"ho","lei":"yan","wan":"yan","wing":"lin"}.get(key,key)
     var cut=load("res://art/twill_"+base_key+".png")
     if key in ["lin","wing","yat","cho"]:
      var jersey=ShaderMaterial.new()
      jersey.shader=preload("res://shaders/knitwear.gdshader")
      jersey.set_shader_parameter("cotton",mat.albedo_texture)
      jersey.set_shader_parameter("twill",cut)
      if mat.normal_texture:jersey.set_shader_parameter("fold",mat.normal_texture)
      if mat.ao_texture:jersey.set_shader_parameter("shade",mat.ao_texture)
      jersey.set_shader_parameter("slub",load("res://art/flow.png"))
      jersey.set_shader_parameter("stripes",.88 if key in ["lin","cho"] else .0)
      jersey.set_shader_parameter("simple",1. if key=="yat" else .0)
      jersey.set_shader_parameter("dye",shade)
      wardrobe[code]=jersey
     else:
      var article={"ho":0,"yan":1,"chi":2,"wai":3,"kwan":4}.get(base_key,-1)
      if article<0:
       var top=mat.duplicate()
       top.albedo_color=shade
       top.roughness=.751
       wardrobe[code]=top
      else:
       var jacket=ShaderMaterial.new()
       jacket.shader=preload("res://shaders/attire.gdshader")
       jacket.set_shader_parameter("textile",mat.albedo_texture)
       jacket.set_shader_parameter("twill",cut)
       jacket.set_shader_parameter("weave",load("res://art/flow.png"))
       if mat.ao_texture:jacket.set_shader_parameter("seams",mat.ao_texture)
       if mat.normal_texture:jacket.set_shader_parameter("crumple",mat.normal_texture)
       else:jacket.set_shader_parameter("original",.0)
       var colours=["273442","323438","4b433f","313e47","36454b","413a3c","2d384b","484746"]
       if article==2:colours=["686459","655551","3f5159","384e5a","695a43","554949","464945","493f4a"]
       var token=posmod(code.hash(),colours.size())
       jacket.set_shader_parameter("thread",Color(colours[token]))
       jacket.set_shader_parameter("dye",shade)
       jacket.set_shader_parameter("article",article)
       jacket.set_shader_parameter("style",float(token)/7.)
       wardrobe[code]=jacket
    suit.set_surface_override_material(mat_i,wardrobe[code])
   if mat.resource_name=="Evan_Indigo" and evan:
    tweed=ShaderMaterial.new()
    tweed.shader=preload("res://shaders/chambray.gdshader")
    tweed.set_shader_parameter("cloth",mat.albedo_texture)
    tweed.set_shader_parameter("twill",load("res://art/twill_evan.png"))
    tweed.set_shader_parameter("dirt",mat.ao_texture)
    tweed.set_shader_parameter("creases",mat.normal_texture)
    tweed.set_shader_parameter("detail",load("res://art/flow.png"))
    suit.set_surface_override_material(mat_i,tweed)
   # Hair, brow, lashes, groom and eye materials are immutable within a
   # character. Keep them with the packed scene when a room unloads.
   var fiber_key=key+"@"+str(mat_i)
   if wardrobe.has(fiber_key) and not (is_local and mat.resource_name.ends_with("_Skin")):
    if mat.resource_name.ends_with("_Skin"):skin=wardrobe[fiber_key]
    suit.set_surface_override_material(mat_i,wardrobe[fiber_key])
    continue
   if mat.resource_name=="Evan_Groom":
    var strand=ShaderMaterial.new()
    strand.shader=preload("res://shaders/filament.gdshader")
    wardrobe[fiber_key]=strand
    suit.set_surface_override_material(mat_i,strand)
   if mat.resource_name.ends_with("_Skin"):
    skin=ShaderMaterial.new()
    skin.shader=preload("res://shaders/skin.gdshader")
    skin.set_shader_parameter("pigment",mat.albedo_texture)
    skin.set_shader_parameter("grain",load("res://art/skin_grain.png"))
    var face_path="res://art/mantle_"+key+".png"
    if ResourceLoader.exists(face_path):
     skin.set_shader_parameter("contour",load(face_path))
     skin.set_shader_parameter("contour_gain",1.)
     skin.set_shader_parameter("warmth",.12 if key in ["evan","ho","wai","ming"] else .421 if key in ["chi","kwan"] else .289)
    if evan:
     skin.set_shader_parameter("protagonist",true)
     skin.set_shader_parameter("character",load("res://art/portrait.png"))
    else:
     skin.set_shader_parameter("character",load("res://art/resident.png"))
     var traits={
      "lin":Vector4(.853,.016,.763,.005),"yan":Vector4(.938,.053,.677,.005),
      "cho":Vector4(.886,.026,.961,.005),"wan":Vector4(.911,.226,.539,.005),
      "wing":Vector4(.938,.082,.787,.005),"ho":Vector4(1.11,.122,.747,.391),
      "chi":Vector4(1.14,.216,.664,.764),"kwan":Vector4(1.13,.13,1.09,.721),
      "wai":Vector4(1.061,.043,.776,.417),"yat":Vector4(1.017,.039,.917,.21)}
     var f:Vector4=traits.get(key,Vector4(1.,.065,.88,.172))
     skin.set_shader_parameter("stubble",f.w)
     skin.set_shader_parameter("maturity",Vector3(f.x,f.y,f.z))
     skin.set_shader_parameter("skin_tint",Vector3(.846,.76,.671) if key in ["ho","wai","kwan","chi"] else Vector3(.895,.819,.773))
    if not is_local:wardrobe[fiber_key]=skin
    suit.set_surface_override_material(mat_i,skin)
   if mat.resource_name.ends_with("_Eyes"):
    var eyes=ShaderMaterial.new()
    eyes.shader=preload("res://shaders/iris.gdshader")
    eyes.set_shader_parameter("eye_atlas",mat.albedo_texture)
    eyes.set_shader_parameter("hazel",.0 if evan else 1.)
    wardrobe[fiber_key]=eyes
    suit.set_surface_override_material(mat_i,eyes)
   if mat.resource_name.ends_with("_Hair") or mat.resource_name.ends_with("_Brows") or mat.resource_name.ends_with("_Lashes"):
    var fiber=mat.duplicate()
    fiber.metallic_specular=.173
    fiber.roughness=.807
    if not mat.resource_name.ends_with("_Hair"):
     fiber.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
     fiber.albedo_color=Color(.537,.458,.362,.851) if not evan else Color(.721,.621,.527,.913)
    else:
     fiber.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
     fiber.alpha_scissor_threshold=.34 if evan else .311
     if not evan:
      fiber.rim_enabled=true
      fiber.rim=.024
      fiber.rim_tint=.842
      fiber.roughness=.675
      fiber.backlight_enabled=true
      fiber.backlight=Color(.083,.061,.023)
    if evan and mat.resource_name.ends_with("_Hair"):
     fiber.alpha_scissor_threshold=.271
     fiber.roughness=.744
     fiber.metallic_specular=.154
     fiber.rim_enabled=true
     fiber.rim=.027
     fiber.rim_tint=.831
     fiber.backlight_enabled=true
     fiber.backlight=Color(.061,.031,.014)
    if evan and mat.resource_name.ends_with("_Brows"):
     fiber.albedo_color=Color(.441,.368,.283,.284)
    if evan and mat.resource_name.ends_with("_Lashes"):
     fiber.albedo_color=Color(.531,.431,.373,.731)
    if not evan and mat.resource_name.ends_with("_Lashes"):
     fiber.albedo_color=Color(.419,.339,.294,.557)
    wardrobe[fiber_key]=fiber
    suit.set_surface_override_material(mat_i,fiber)
 if not is_local and suit and skin:suit.set_instance_shader_parameter("resident_detail",tailoring)
 for side in ["L","R"]:
  var hip=bones["Thigh"+side]
  var knee=bones["Shin"+side]
  var ankle=bones["Foot"+side]
  var h=rig.get_bone_pose_position(hip)
  var a=rig.get_bone_pose_position(knee)
  var b=rig.get_bone_pose_position(ankle)
  var info={"i":hip,"j":knee,"k":ankle,"hip":h,"a":a.length(),"b":b.length(),"u":a.normalized(),"v":b.normalized(),"rest":base+h+a+b,"side":1. if side=="L" else -1.}
  leg_data.append(info)
 mid_hip=(leg_data[0].hip+leg_data[1].hip)*.5
 steps.measure(leg_data)
 attention.begin(self)
 if not is_local:distant.bind(self)
 if key=="evan":add_groom()
 elif not is_local and FileAccess.file_exists("res://world/groom_"+key+".hkd"):add_groom()
 prior_yaw=rotation.y
 animate(.016,0.,false,false,0.)

func attachment(name_id:String)->BoneAttachment3D:
 var socket=BoneAttachment3D.new()
 rig.add_child(socket)
 socket.bone_name=name_id
 return socket

func strands():
 if grooms.has(skin_id):return grooms[skin_id]
 var stem="wisps" if skin_id=="evan" else "groom_"+skin_id
 var file=FileAccess.get_file_as_bytes("res://world/"+stem+".hkd")
 var data=file.slice(4).decompress(file.decode_u32(0),FileAccess.COMPRESSION_DEFLATE)
 var v=data.decode_u32(0)
 var ni=data.decode_u32(4)
 var arrays=[]
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=data.slice(8,8+12*v).to_vector3_array()
 arrays[Mesh.ARRAY_NORMAL]=data.slice(8+12*v,8+24*v).to_vector3_array()
 arrays[Mesh.ARRAY_TEX_UV]=data.slice(8+24*v,8+32*v).to_vector2_array()
 arrays[Mesh.ARRAY_INDEX]=data.slice(8+32*v,8+32*v+4*ni).to_int32_array()
 var layer=ArrayMesh.new()
 layer.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 var fiber=ShaderMaterial.new()
 fiber.shader=preload("res://shaders/filament.gdshader")
 fiber.set_shader_parameter("flyaway",true)
 if skin_id!="evan":
  var colors={
   "yan":Vector4(.76,.768,.747,.918),"ho":Vector4(.578,.612,.757,.723),
   "lin":Vector4(.479,.561,.716,.564),"wai":Vector4(.673,.732,.806,.753),
   "chi":Vector4(.589,.729,.916,.842),"cho":Vector4(1.18,1.151,1.089,1.0),
   "wan":Vector4(4.23,6.46,8.49,1.24),"kwan":Vector4(.819,.84,.834,.747),
   "yat":Vector4(.718,.769,.819,.774),"wing":Vector4(.761,.717,.694,.791)}
  fiber.set_shader_parameter("shade",colors.get(skin_id,Vector4.ONE))
 layer.surface_set_material(0,fiber)
 grooms[skin_id]=layer
 return layer

func add_groom():
 var w=MeshInstance3D.new()
 w.name="HairDetail"
 w.mesh=strands()
 w.layers=17
 w.visibility_range_end=7.1 if skin_id=="evan" else 5.86
 w.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 attachment("Head").add_child(w)
 
func costume(lib):
 if not is_local or watch:return
 sling.fit(self,lib)
 watch=lib.instance("watch",attachment("ElbowL"))
 pinned=null
 pulse=null
 animate(.0,.0,false,false,.0)

func set_punch_state(st:Dictionary):
 punch_state=st

func react_melee(from_pos:Vector3,power:float=1.0)->bool:
 if is_local or flinch_cd>.0 or balance.active:return false
 var rel=global_position-from_pos
 rel.y=.0
 var local_rel=basis.orthonormalized().inverse()*rel
 flinch_side=1. if local_rel.x>=.0 else -1.
 var to_attacker=basis.orthonormalized().inverse()*(-rel)
 flinch_look=clampf(atan2(to_attacker.x,maxf(.15,to_attacker.z)),-.72,.72)
 flinch=clampf(.78+.22*power,.75,1.0)
 flinch_cd=.55
 flinch_gesture=1.0
 brace(.42+.24*power,flinch_side)
 return true

func apply_safe_stagger(delta_vec:Vector3):
 var flat=delta_vec
 flat.y=.0
 if flat.length_squared()<.0001:return
 var safe_vec=flat
 var world=get_world_3d()
 if world!=null:
  var start=global_position+Vector3.UP*.92
  var dir=flat.normalized()
  var q=PhysicsRayQueryParameters3D.create(start,start+dir*(flat.length()+.38),1)
  var hit=world.direct_space_state.intersect_ray(q)
  if not hit.is_empty():
   var clear_dist=maxf(.0,hit.position.distance_to(start)-.38)
   safe_vec=dir*minf(flat.length(),clear_dist)
 if safe_vec.length_squared()>.0001:
  stagger_time=.16
  stagger_vel=safe_vec/stagger_time

func brace(strength:float,side:float):
 stumble=maxf(stumble,clampf(strength,.0,1.))
 stumble_side=clampf(side,-1.,1.)

func reset_stride():
 balance.reset()
 steps.reset()
 prior_yaw=rotation.y
 walk_dir=Vector3.BACK
 target_heading=Vector3.BACK
 lean=.0
 cycle=.0
 quick=.0
 landing=.0
 airtime=.0
 past_air=false
 head_yaw=.0
 salutation=.0
 weight_shift=.0
 social=.0
 gaze=.0
 greeting=.0
 rest=.0
 palette_buffer.reset()

func move_torso(local_dir:Vector3,dt:float,rain_amount:float):
 steps.position_delta=local_dir
 if local_dir.length_squared()>maxf(.00000021,.0225*dt*dt):
  target_heading=local_dir.normalized()
 elif steps.cycle<.22:target_heading=Vector3.BACK
 # Rebase the previous direction in the current body frame before filtering.
 walk_dir=Basis(Vector3.UP,-angle_difference(prior_yaw,rotation.y))*walk_dir
 walk_dir=walk_dir.lerp(target_heading,1.-exp(-dt*30.))
 if absf(rain_amount-rain_lens)>.005 and skin:
  rain_lens=rain_amount
  if is_local:skin.set_shader_parameter("rain_amount",rain_amount)
  else:
   tailoring.x=clampf(rain_amount,.0,1.)
   suit.set_instance_shader_parameter("resident_detail",tailoring)

func palm(hand:String):
 var bone=rig.get_bone_global_pose(bones["Hand"+hand])
 return to_local(rig.to_global(bone*Vector3(.0,-.064,.012)))

var specs_node:MeshInstance3D
func accessorise(lib,force=false):
 if specs_node or not skin_id in ["ho","chi","wing","wai","yan"]:return
 if not force:
  if skin_id=="yan" and phase_offset<.637:return
  if skin_id=="wing" and phase_offset>.762:return
  if skin_id=="wai" and phase_offset<.476:return
  if skin_id=="ho" and phase_offset<.25:return
 specs_node=lib.instance("frames_"+skin_id,attachment("Head"))
 specs_node.layers=17
 specs_node.visibility_range_end=14.3
 specs_node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

var last_shelter=-9.
func weather(lib,intensity:float):
 if last_shelter==intensity:return
 last_shelter=intensity
 accessorise(lib)
 var needed=intensity>.01 and not sitting and not is_local and (phase_offset>.26 or intensity>.7)
 if needed and not cover:
  var idx=posmod(roundi(phase_offset*131.),5)
  cover=lib.instance("umbrella"+str(idx),self,Vector3(-.238,1.229,.314))
  cover.rotation=Vector3(-.121,.07,-.109)
 if cover:cover.visible=needed

var phase_offset=.0
func rot(k:String,x:float,y:float=0.,z:float=0.):
 rig.set_bone_pose_rotation(bones[k],initial[k]*Quaternion.from_euler(Vector3(x,y,z)))

# Brief eye contact as two walkers pass. Work, phone and seated poses
# retain their own gaze. Decay in real time even on reduced pose cadence.
var social=.0
var gaze=.0
var greeting=.0
var rest=.0
func observe(target:Vector3,dt:float,near:bool):
 var yaw=.0
 var strength=.0
 rest=maxf(.0,rest-dt)
 greeting=maxf(.0,greeting-dt)
 if near and not onboard and flinch<.01 and stumble<.01:
  var rel=to_local(target)
  if absf(rel.y)<1.32 and rel.z>.16:
   var angle=atan2(rel.x,rel.z)
   strength=(1.-smoothstep(2.1,5.3,rel.length()))*(1.-smoothstep(.79,1.39,absf(angle)))
   yaw=clampf(angle,-.59,.59)
   if strength>.52 and rest<=.0:
    greeting=.66
    rest=5.+absf(sin(phase_offset*12.))*5.
 social=lerpf(social,strength,1.-exp(-dt*6.5))
 gaze=lerpf(gaze,yaw,1.-exp(-dt*8.))
 if social<.002 and strength==.0:social=.0

func animate(delta:float,speed:float,air:bool,armed:bool,tilt:float)->bool:
 if contact:shoeprints(delta,speed>.128)
 flinch_cd=maxf(.0,flinch_cd-delta)
 flinch=move_toward(flinch,.0,delta*1.45)
 flinch_gesture=move_toward(flinch_gesture,.0,delta*1.12)
 if stagger_time>.0:
  var step_dt=minf(delta,stagger_time)
  stagger_time-=step_dt
  position+=stagger_vel*step_dt
  stagger_vel=stagger_vel.move_toward(Vector3.ZERO,delta*4.2)
 var f_curve=sin(flinch*PI*.88)*flinch
 var g_curve=smoothstep(.0,.25,flinch_gesture)*(1.-smoothstep(.55,1.,1.-flinch_gesture))
 attention.react(self,delta,speed)
 if not is_local or sitting:
  lid_clock+=delta
  if lid_clock>blink_next+.193:
   lid_clock=.0
   if suit and suit.get_blend_shape_count()>0:suit.set_blend_shape_value(0,.0)
   blink_next=3.362+1.171*sin(breath*1.514+phase_offset*4.413)
  if suit and suit.get_blend_shape_count()>0 and lid_clock>=blink_next-.156:
   var k=smoothstep(blink_next-.081,blink_next,lid_clock)*(1.-smoothstep(blink_next,blink_next+.143,lid_clock))
   suit.set_blend_shape_value(0,k*.964)
 if sitting:
  if onboard:
   onboard.play(self,delta)
   if f_curve>.001:_apply_flinch_overlay(f_curve,g_curve)
   return false
  if not workplace.is_empty():
   work_cycle(delta)
   if f_curve>.001:_apply_flinch_overlay(f_curve,g_curve)
   return false
  breath+=delta*1.56
  var drift=sin(breath+phase)
  rig.set_bone_pose_position(bones.root,base+Vector3(0,.003*drift,0))
  if task=="watch":
   rot("Spine",-.071+.009*drift)
   rot("Chest",-.087+.012*drift)
   rot("Head",-.364+.051*sin(.39*breath+phase),.171*sin(.318*breath+phase))
  else:
   rot("Spine",.09+.018*drift)
   rot("Chest",.045+.017*drift)
   rot("Head",.162+.026*drift if reading else .065+.02*drift,-.055+.18*sin(.541*breath+phase))
  for s in [-1.,1.]:
   var k="L" if s==1. else "R"
   rot("Thigh"+k,-1.49,.087*s,.061*s)
   rot("Shin"+k,1.48)
   rot("Foot"+k,.002)
   rot("Arm"+k,-.178,0.,.027*s)
   rot("Elbow"+k,-1.71 if reading else -1.05,-.41*s)
   rot("Hand"+k,.102,.108*s,.10*s)
  if reading and phone:
   phone.position=(palm("R")+palm("L"))*.5+Vector3(0,.016,.015)
  if f_curve>.001:_apply_flinch_overlay(f_curve,g_curve)
  return false
 var pace=clampf(speed,0.,7.8)
 var yaw_delta=angle_difference(prior_yaw,rotation.y)
 prior_yaw=rotation.y
 steps.update(self,delta,pace,air,yaw_delta)
 cycle=steps.cycle
 phase=steps.phase*TAU
 var fast=smoothstep(1.657,5.79,steps.speed)
 quick=lerpf(quick,fast,1.-exp(-delta*17.11))
 breath+=delta*(1.65+.97*quick)
 still=0. if pace>.14 else minf(still+delta,12.)
 if not air and past_air:landing=1.
 past_air=air
 landing=move_toward(landing,.0,delta*4.5)
 airtime=move_toward(airtime,1. if air else 0.,delta*(6.6 if air else 8.2))
 stumble=move_toward(stumble,.0,delta*1.58)
 var jolt=sin(stumble*2.42)*stumble
 var sink=sin(PI*landing)
 var turn_speed=yaw_delta/maxf(delta,.001)
 var steering=clampf(turn_speed,-4.8,4.8)*(1.-airtime)
 var bank=steering*lerpf(.012,.042,quick)*cycle
 lean=lerpf(lean,bank,1.-exp(-delta*8.33))
 var v=sin(breath)
 kick=move_toward(kick,.0,delta*5.89)
 var recoil=.0
 aim_amt=.0
 var aim=.0
 var pw=float(punch_state.get("weight",.0)) if is_local else .0
 var p_ext=float(punch_state.get("extend",.0)) if is_local else .0
 var p_wind=float(punch_state.get("windup",.0)) if is_local else .0
 var p_hand=float(punch_state.get("hand",-1.)) if is_local else -1.
 var support=cos(phase)*cycle
 var load=smoothstep(.0,1.,cycle)
 var pose_weight=load*(1.-.55*airtime)
 var frame_weight=load*(1.-.672*airtime)
 var guide=lerpf(1.,.39,aim)
 var idle=.0057*clampf(still*.39,.0,1.)*sin(breath*.45+phase_offset)
 # Bias the pelvis towards the loaded foot. Use actual ankle contact from
 # the previous solve so the transfer lags heel strike. The new centre
 # still passes through the normal two-leg reach and contact constraints.
 var free_body=task.is_empty() and not onboard and not reading and not is_local
 var freedom=(1.-airtime)*(1.-quick)*(1.-maxf(jolt,maxf(f_curve,g_curve))) if free_body else .0
 var stroll=freedom*pose_weight
 var settled=freedom*smoothstep(.36,1.52,still)
 var contact_bias=(steps.force[0]-steps.force[1])*stroll*(.009+.003*bearing)
 var shift_phase=breath*(.36+.054*bearing)+phase_offset*TAU
 var planted=clampf(1.6*sin(shift_phase),-1.,1.)*settled
 var transfer=contact_bias+planted*(.023+.006*handed)
 weight_shift=lerpf(weight_shift,transfer,1.-exp(-delta*(11. if cycle>.15 else 4.2)))
 idle+=weight_shift*freedom
 var dip=.0033*v*(1.-.84*load)-.091*sink+.014*airtime-.124*jolt-.019*aim
 var sprint=quick*pose_weight*(1.-airtime)*(1.-aim)
 # The centre of mass rises between contacts and settles into mid-stance.
 # The planted ankle targets stay in world space throughout this motion.
 var flight=.5-.5*cos(2.*phase-.89)
 dip+=sprint*(.029*flight-.003)
 dip-=absf(weight_shift)*.18*freedom
 var pad=minf(steps.terrain[0],steps.terrain[1])*.74
 var centre=base+mid_hip+steps.pelvis()*pose_weight+Vector3(idle+.009*sprint*sin(phase-.49),dip+pad,.018*sprint)
 hip_q=Quaternion.IDENTITY.slerp(steps.q(1),frame_weight*guide)
 hip_q=Quaternion.from_euler(Vector3(.116*airtime+steps.drive*.249,-.046*planted,-lean*.273+weight_shift*freedom))*hip_q
 var left_foot=steps.foot(self,leg_data[0],0,delta,yaw_delta,is_local)
 var right_foot=steps.foot(self,leg_data[1],1,delta,yaw_delta,is_local)
 var origin=centre-hip_q*mid_hip
 # Accommodate different rig proportions and the transient extending leg
 # during a change of direction. Leave the pelvis free during jump flight.
 var target_y=origin.y
 for i in 2:
  var d=leg_data[i]
  var target=left_foot if i==0 else right_foot
  var hip:Vector3=origin+hip_q*d.hip
  var dy=Vector2(hip.x-target.x,hip.z-target.z).length_squared()
  var available=d.a+d.b-lerpf(.0006,.004,load)
  var limit=target.y+sqrt(maxf(.04,available*available-dy))
  var fix=clampf(hip.y-limit,0.,.093)
  target_y=minf(target_y,origin.y-fix*(1.-airtime))
 origin.y=target_y
 rig.set_bone_pose_position(bones.root,origin)
 rig.set_bone_pose_rotation(bones.root,hip_q)
 steps.solve(leg_data[0],rig,origin+hip_q*leg_data[0].hip,hip_q,left_foot,0)
 steps.solve(leg_data[1],rig,origin+hip_q*leg_data[1].hip,hip_q,right_foot,1)
 var fatigue=sin(breath*.48)*.009
 var stoop=.039*(1.-frame_weight)+.136*airtime+.174*sink+.271*jolt+steps.drive*1.16+.105*sprint
 var spine=Vector3(stoop*.64+.008*v+.09*p_ext-.19*f_curve,(p_wind*.18-p_ext*.26)*p_hand-.16*f_curve*flinch_side,-lean*.42-.13*jolt*stumble_side+.11*f_curve*flinch_side)
 var chest=Vector3(stoop*.36+.009*v+.07*p_ext-.24*f_curve+fatigue,(p_wind*.24-p_ext*.34)*p_hand-.22*f_curve*flinch_side,-lean*.33-.18*jolt*stumble_side+.15*f_curve*flinch_side)
 # Counter-rotate the ribs independently of pelvic tilt. A glance begins
 # with the eyes and head; the chest follows without twisting planted feet.
 var follow_gaze=gaze*social*freedom
 spine.z-=weight_shift*freedom*.65
 chest.z-=weight_shift*freedom*.86
 spine.y+=.031*planted+.087*follow_gaze
 chest.y+=.027*planted+.109*follow_gaze+.027*stroll*bearing*sin(phase-.21)
 chest.x+=.032*bearing*freedom+.008*stroll*cos(2.*phase-.48)
 spine.y+=sin(phase-.073)*.034*sprint
 chest.y+=sin(phase-.113)*.045*sprint+lean*.32*guide
 # Shift the shoulders over the supporting leg and absorb braking.
 chest.z-=.018*support*(1.-quick)*pose_weight*guide
 spine.x-=.036*steps.reaching*pose_weight*guide
 chest.x+=.017*sprint*cos(2.*phase-.56)
 var s_q=Quaternion.from_euler(spine)*Quaternion.IDENTITY.slerp(steps.q(2),frame_weight*guide)
 var c_q=Quaternion.from_euler(chest)*Quaternion.IDENTITY.slerp(steps.q(3),frame_weight*guide)
 rig.set_bone_pose_rotation(bones.Spine,s_q)
 rig.set_bone_pose_rotation(bones.Chest,c_q)
 chest_q=hip_q*s_q*c_q
 # Local forward is +Z. Look into the turn before the torso catches up.
 var look_in=steering*.046*(1.-aim)
 head_yaw=lerpf(head_yaw,look_in,1.-exp(-delta*(15. if absf(look_in)>absf(head_yaw) else 7.)))
 var glance=sin(.74*breath+phase_offset*13.9)*smoothstep(1.,4.,still)*.176
 if not is_local:
  var glance_clock=.432*breath+phase_offset*19.3
  var look=smoothstep(.317,.987,cos(glance_clock*1.351))
  glance+=.329*look*sin(.81*glance_clock)-.061*sin(1.652*glance_clock+.81)
 var nod=.0
 if social>.0:
  glance=lerpf(glance,gaze,social)-.196*follow_gaze
  nod=.124*social*pow(sin(PI*greeting/.66),2)
 var glance_q=Quaternion.from_euler(Vector3(nod-stoop*.87+.014*v-.344*tilt+.058*sink+.117*jolt-.24*f_curve,head_yaw+glance+flinch_look*f_curve,.119*lean+.21*jolt*stumble_side+.18*f_curve*flinch_side))
 rig.set_bone_pose_rotation(bones.Head,glance_q*Quaternion.IDENTITY.slerp(steps.q(4),frame_weight*guide))
 # Some stationary residents return a nod with a small open-palm
 # acknowledgement. Leave both hands to props, straps and reaction poses.
 var hello=.0
 if social>.18 and greeting>.0 and bearing>.22 and not (cover and cover.visible):
  hello=settled*social*sin(PI*greeting/.66)
 salutation=lerpf(salutation,hello,1.-exp(-delta*11.))
 for s in [-1.,1.]:
  var key="L" if s>0. else "R"
  var index=5 if s>0. else 8
  var counter=sin(phase-.162)*s*cycle
  var reach=.088-.021*v+airtime*(-.122+.397*s*steps.dominant)-.481*jolt
  var elbow=-.226-.019*v-.313*sink-.531*jolt-.496*airtime
  var out=(.014+.197*airtime+.321*jolt)*s
  var wrist=Vector3(-.081,-.081*s,.082*s)
  var clav=Vector3(reach,-.06*s,out)
  var bent=Vector3(elbow,-.097*s,.012*s)
  if is_local and pw>.001:
   var is_strike=(s*p_hand)>.0
   if is_strike:
    # Windup pulls shoulder/elbow back, strike drives fist straight forward
    var pitch_bias=clampf(tilt,-.68,.68)
    var wind_arm=Vector3(.38,-.22*s,.14*s)
    var wind_elb=Vector3(-1.58,-.24*s,.08*s)
    var ext_arm=Vector3((-1.54 if first_person else -1.36)-.58*pitch_bias,-.28*s if first_person else -.14*s,-.12*s if first_person else -.05*s)
    var ext_elb=Vector3(-.22 if first_person else -.16,-.06*s,.02*s)
    var punch_arm=wind_arm.lerp(ext_arm,p_ext)
    var punch_elb=wind_elb.lerp(ext_elb,p_ext)
    var punch_wrist=Vector3(.12,-.08*s,.18*s*p_ext)
    clav=clav.lerp(punch_arm,pw)
    bent=bent.lerp(punch_elb,pw)
    wrist=wrist.lerp(punch_wrist,pw)
   else:
    # Off-hand natural guard balance
    clav=clav.lerp(Vector3(-.52,-.18*s,.09*s),pw*.75)
    bent=bent.lerp(Vector3(-1.28,-.22*s,-.06*s),pw*.75)
    wrist=wrist.lerp(Vector3(.05,-.12*s,.08*s),pw*.75)
  elif not is_local and g_curve>.001:
   # Peaceful defensive / protest arm raise on NPC hit
   var guard_side=(s*flinch_side)>.0
   var lift=g_curve*(.95 if guard_side else .55)
   clav=clav.lerp(Vector3(-.88 if guard_side else -.42,-.24*s,.16*s),lift)
   bent=bent.lerp(Vector3(-1.32 if guard_side else -.92,-.32*s,.08*s),lift)
   wrist=wrist.lerp(Vector3(-.18,-.12*s,.15*s),lift)
  var layer=load*(1.-.816*airtime)*(1.-.413*sink)*(1.-.971*jolt)
  if is_local:layer*=1.-pw
  elif g_curve>.001:layer*=1.-g_curve*.85
  var a_q=Quaternion.from_euler(clav).slerp(steps.q(index),layer)
  var e_q=Quaternion.from_euler(bent).slerp(steps.q(index+1),layer)
  var w_q=Quaternion.from_euler(wrist).slerp(steps.q(index+2),layer)
  # Preserve the registered counter-swing while letting the elbow close
  # on the forward stroke. The wrist follows with a small phase lag.
  var forward_stroke=.5+.5*sin(phase-.264)*s
  var drive_weight=sprint*(1.-pw)
  var elbow_flex=.216+.201*forward_stroke
  if is_local:
   var settle=steps.reaching*load*(1.-airtime)*(1.-pw)
   a_q=Quaternion.from_euler(Vector3(-.084*settle,.0,s*(.092*settle+.28*absf(lean)*load)))*a_q
   e_q=Quaternion.from_euler(Vector3(-.076*settle,.0,.0))*e_q
  var roll=.039*sin(phase-.477)*cycle*s
  var follow=load*(1.-pw)*(1.-airtime)
  a_q=Quaternion.from_euler(Vector3(.136*drive_weight+.061*follow,-.046*drive_weight*s,roll*.37+.061*s*drive_weight))*a_q
  e_q=Quaternion.from_euler(Vector3(-elbow_flex*drive_weight-.112*follow,-.076*s*drive_weight,.0))*e_q
  w_q=Quaternion.from_euler(Vector3(.056*sin(phase-.83)*follow*s,.0,roll*.81))*w_q
  if free_body:
   var swing=.053*stroll*(bearing+.37*s*handed)*sin(phase-.19)*s
   a_q=Quaternion.from_euler(Vector3(swing-.057*settled*s*handed,.0,s*(.031+.013*bearing)*freedom))*a_q
   e_q=Quaternion(Vector3.RIGHT,-.094*freedom*(1.+.72*s*handed))*e_q
   w_q=Quaternion(Vector3.RIGHT,.043*stroll*s*cos(phase-.43))*w_q
   if s<.0 and salutation>.001:
    var wave=salutation*freedom
    a_q=a_q.slerp(Quaternion.from_euler(Vector3(-.59,.06,-.34)),wave)
    e_q=e_q.slerp(Quaternion.from_euler(Vector3(-1.68,.18,.09)),wave)
    w_q=w_q.slerp(Quaternion.from_euler(Vector3(-.25,-.17,.32)),wave)
  rig.set_bone_pose_rotation(bones["Arm"+key],a_q)
  rig.set_bone_pose_rotation(bones["Elbow"+key],e_q)
  rig.set_bone_pose_rotation(bones["Hand"+key],w_q)
 if cover and cover.visible:
  var breeze=sin(breath*.83+phase_offset*TAU)
  var gust=sin(breath*1.71+phase_offset*11.3)*(.35+.65*clampf(rain_lens,.25,1.))
  rot("ArmR",-.259+.018*support,-.04+.014*breeze,-.017+.012*gust)
  rot("ElbowR",-1.881+.024*sin(phase-.4)*cycle,.101+.016*breeze)
  rot("HandR",-.128+.022*gust,.018*breeze)
  cover.position=palm("R")
  cover.rotation=Vector3(-.121+.031*gust+.022*sin(phase*2.-.35)*cycle-.038*quick,.07+.042*breeze+.028*support,-.125+.041*support+.024*breeze-.085*lean)
 if onboard:onboard.play(self,delta)
 elif not task.is_empty():
  business(delta)
  if f_curve>.001:_apply_flinch_overlay(f_curve,g_curve)
 if balance.active or balance.guard>.0:balance.tick(self,delta)
 if is_local:
  performance(delta,aim,recoil)
  palette_buffer.commit(self)
 return steps.pulse

func _apply_flinch_overlay(f_curve:float,g_curve:float):
 var sp_q=Quaternion.from_euler(Vector3(-.18*f_curve,-.14*f_curve*flinch_side,.09*f_curve*flinch_side))
 var ch_q=Quaternion.from_euler(Vector3(-.22*f_curve,-.20*f_curve*flinch_side,.14*f_curve*flinch_side))
 var hd_q=Quaternion.from_euler(Vector3(-.22*f_curve,flinch_look*f_curve,.15*f_curve*flinch_side))
 rig.set_bone_pose_rotation(bones.Spine,(sp_q*rig.get_bone_pose_rotation(bones.Spine)).normalized())
 rig.set_bone_pose_rotation(bones.Chest,(ch_q*rig.get_bone_pose_rotation(bones.Chest)).normalized())
 rig.set_bone_pose_rotation(bones.Head,(hd_q*rig.get_bone_pose_rotation(bones.Head)).normalized())
 if g_curve>.001:
  var k="L" if flinch_side>0. else "R"
  var arm_q=Quaternion.from_euler(Vector3(-.65*g_curve,-.18*g_curve*flinch_side,.12*g_curve*flinch_side))
  rig.set_bone_pose_rotation(bones["Arm"+k],(arm_q*rig.get_bone_pose_rotation(bones["Arm"+k])).normalized())

func performance(dt:float,aim:float,recoil:float):
 lid_clock+=dt
 if lid_clock>blink_next+.135:
  lid_clock=.0
  blink_next=2.638+sin(1.516*breath)*1.108
 var blink=smoothstep(blink_next-.071,blink_next,lid_clock)*(1.-smoothstep(blink_next,blink_next+.129,lid_clock))
 if suit and suit.get_blend_shape_count()>=3:
  suit.set_blend_shape_value(0,blink)
  var loose=.034+.023*sin(breath*.8162)+cycle*.096+quick*.523
  var stress=cycle*sin(phase-.63)*.042
  var pw=float(punch_state.get("weight",.0))
  var p_hand=float(punch_state.get("hand",-1.))
  var clench_r=lerpf(loose+stress,.96,pw if p_hand<0. else pw*.55)
  var clench_l=lerpf(loose-stress,.96,pw if p_hand>0. else pw*.55)
  suit.set_blend_shape_value(1,clench_r)
  suit.set_blend_shape_value(2,clench_l)
 sling.update(self,dt)

func light_origin():
 return Vector3.INF

var first_person=false
func pov(enabled:bool):
 if first_person==enabled or not is_local:return
 first_person=enabled
 # Keep the actual animated sleeves and hands in first person.
 var head=bones.Head
 var rest=rig.get_bone_rest(head).origin
 rig.set_bone_pose_scale(head,Vector3.ONE*(.001 if enabled else 1.))
 rig.set_bone_pose_position(head,rest+(Vector3(0.,-.286,-.045) if enabled else Vector3.ZERO))
 sling.show(not enabled)

# Desk contacts in person-local metres. Rest shoulder and lower arm lengths are
# measured separately for each skeleton. Reach is solved after the torso moves.
func work(activity:String,cloth_index:int,offset:float):
 task=activity
 worktime=offset*32.712
 fingertip=PALM_DEPTH.get(skin_id,.069)*scale.y
 finger_control=suit and suit.get_blend_shape_count()>=3
 tempo=.844+.277*offset
 if cloth_index>=0 and suit:
  var dye=suit.get_surface_override_material(0)
  if dye:
   var fabric=dye.duplicate()
   var palette=["96aab5","e2dbbb","dee2e4","a49f96","92b0b5","ceafa1","787a72","a1aebe"]
   var color=Color(palette[cloth_index%palette.size()])
   if fabric is StandardMaterial3D:fabric.albedo_color=color
   if fabric is ShaderMaterial and not is_local:
    fabric.set_shader_parameter("dye",color)
    fabric.set_shader_parameter("oxford",.72)
   suit.set_surface_override_material(0,fabric)
 if not activity in ["type","mouse","meeting","discuss","study","dine","book","host","strap","aboard"]:return
 for side in [-1.,1.]:
  var key="L" if side>0 else "R"
  var i=bones["Arm"+key]
  var j=bones["Elbow"+key]
  var k=bones["Hand"+key]
  var a=rig.get_bone_pose_position(j)
  var b=rig.get_bone_pose_position(k)
  workplace.append({"i":i,"j":j,"k":k,"u":a.normalized(),"v":b.normalized(),"a":a.length(),"b":b.length(),"rest":rig.get_bone_pose_position(i),"sign":side})
 if activity in ["strap","aboard"]:return
 if activity=="host":business(.0)
 else:work_cycle(.0)

func reach(d,shoulders:Transform3D,p:Vector3,slope:float,roll:float,wrist:Quaternion=Quaternion(0.,0.,0.,0.)):
 var root=shoulders*d.rest
 var arrow=p-root
 var length=clampf(arrow.length(),absf(d.a-d.b)+.0017,d.a+d.b-.0031)
 var unit=arrow.normalized()
 var pole=d.get("pole",Vector3(d.sign*.319,-1.,-.419))
 var mid=(d.a*d.a-d.b*d.b+length*length)/maxf(.001,2.*length)
 var reach_up=sqrt(maxf(.00001,d.a*d.a-mid*mid))
 var middle=unit*mid+pole.slide(unit).normalized()*reach_up
 var lower=unit*length-middle
 var upper_q=Quaternion(d.u,middle.normalized())
 var lower_q=Quaternion(d.v,lower.normalized())
 var hand_q=wrist if wrist.length_squared()>.5 else Quaternion(Vector3.BACK,d.sign*roll)*Quaternion(Vector3.RIGHT,slope)
 var parent_q=shoulders.basis.orthonormalized().get_rotation_quaternion()
 rig.set_bone_pose_rotation(d.i,(parent_q.inverse()*upper_q).normalized())
 rig.set_bone_pose_rotation(d.j,(upper_q.inverse()*lower_q).normalized())
 rig.set_bone_pose_rotation(d.k,(lower_q.inverse()*hand_q).normalized())

func work_cycle(dt:float):
 worktime+=dt*tempo
 breath+=dt*1.51
 var t=worktime
 var b=sin(breath+phase)
 var typing=task=="type" or task=="mouse" or task=="study"
 var discussing=task=="discuss" or task=="meeting"
 var glance=smoothstep(.71,.981,sin(t*.724+.332))
 var swap=smoothstep(.31,.61,sin(t*.878-.663+(1.53 if task=="mouse" else .0)))
 var answer=smoothstep(.04,.86,sin(t*1.191+phase))
 var voice=sin(t*6.767)*sin(t*3.82)
 var yaw=.048*sin(.898*t)+(.26*glance-.063 if typing else .099*answer-.039)
 var song=.016*sin(.917*t)+.008*b
 var torso=.103 if typing else .052 if discussing else .143
 rig.set_bone_pose_position(bones.root,base+Vector3(.008*sin(t*.873),.003*b,.01*sin(t*.51)))
 rot("Spine",torso+song,.33*yaw,.009*b)
 rot("Chest",torso*.67+.012*b,.32*yaw,-.011*glance)
 var tilt=-.145+.281*glance if typing else -.043+.057*voice+.07*answer if discussing else .194+.069*glance
 rot("Head",tilt+.023*b,.67*yaw+.022*sin(t*1.97),.041*sin(t*.694))
 var shoulders=rig.get_bone_global_pose(bones.Chest)
 for d in workplace:
  var s=d.sign
  var key="L" if s>0 else "R"
  rot("Thigh"+key,-1.452,.076*s,.052*s)
  rot("Shin"+key,1.438+.037*sin(t*.61+s))
  rot("Foot"+key,.017)
  if typing:
   var m=swap if s<0 else .0
   var run=sin(t*16.93+s*1.618+.618*sin(5.619*t+s))
   var pressure=(1.-m)*smoothstep(-.643,.746,run)*(1.-glance)
   if finger_control:suit.set_blend_shape_value(1 if s>0. else 2,pressure)
   var home=Vector3(s*(.143+.035*sin(t*2.218+s*1.496)),.781+fingertip-.0044*pressure,.302+.027*sin(t*2.693-s))
   var mouse=Vector3(-.251+.013*sin(t*2.62),.789+fingertip-.004*maxf(.0,run),.314+.023*sin(2.538*t))
   var goal=home.lerp(mouse,m)
   goal.y+=.052*sin(PI*m)
   var wrist=Vector3(goal.x,goal.y-position.y,goal.z)/scale.y
   reach(d,shoulders,wrist,-1.444+.014*pressure,.983+.098*m)
  elif discussing:
   var show=answer if s<0. else .3*glance
   if task=="meeting":show*=.34
   var p=Vector3(s*(.183+.056*show),.831+.209*show+.014*voice,.262+.041*answer)
   p.y-=position.y
   reach(d,shoulders,p/scale.y,-1.43-.376*show,.774-.931*show)
  else:
   var flick=answer if s<0. else .0
   var high=.848 if task=="book" else .889
   var p=Vector3(s*(.155+.036*answer),high+.043*flick,.281+.043*glance)
   p.y-=position.y
   reach(d,shoulders,p/scale.y,-1.55-.061*flick,.55)


func business(dt:float):
 worktime+=dt*tempo
 var t=worktime
 var inspect=smoothstep(.22,.82,sin(t*1.046+phase))
 var return_glance=smoothstep(.527,.943,cos(t*.647))
 if task in ["counter","host"]:
  # A shopper reads the case, then glances at the attendant. Wrists
  # stay below the rim rather than signalling endlessly into the glass.
  var assisting=task=="host"
  var study=smoothstep(.064,.881,sin(t*.846+phase_offset*4.2))
  var agree=sin(t*5.03+phase_offset)*smoothstep(.771,.943,cos(t*.803))
  var across=sin(t*.938+phase_offset*3.1416)
  var bend=.026+study*(.064 if assisting else .113)
  rot("Spine",bend,.062*across,.013*across)
  rot("Chest",.019+.31*bend,.024*across,-.017*across)
  rot("Head",(.054 if assisting else .127)+(.114 if assisting else .174)*study+.053*agree,.18*across-.042*study,.027*return_glance)
  if assisting:
   var chest=rig.get_bone_global_pose(bones.Chest)
   for arm in workplace:
    var s=arm.sign
    var extension=study*smoothstep(.23,.782,cos(t*.784)) if s<.0 else .0
    var target=Vector3(s*(.103+.057*extension),base.y+.048+.043*s+.079*extension,.224+.041*extension)
    reach(arm,chest,target,-.439-.39*extension,.42+.113*extension)
   return
  for side in [-1.,1.]:
   var l="L" if side>0. else "R"
   var gesture=(1.-study)*smoothstep(.31,.981,sin(t*.577+1.331)) if side<.0 else .0
   var elbow=-.187
   rot("Arm"+l,-.135-.167*bend-.087*gesture,.021*side,side*.037)
   rot("Elbow"+l,elbow-.037*study-gesture*.321,side*.068,-.014*side)
   rot("Hand"+l,.059-.064*gesture,.124*side,-.042*side)
 elif task=="browse":
  rot("Head",.173*inspect-.049+.054*sin(t*.816),.261*sin(t*.915+phase),.048*return_glance)
  rot("Chest",.052+.088*inspect,-.071-.096*inspect)
  rot("ArmR",-.221-inspect*.77,-.034,-.065)
  rot("ElbowR",-.38-.56*inspect,-.288,-.023)
  rot("HandR",.13,-.11,.061)
 elif task in ["till","bar","chef"]:
  var cycle=sin(t*2.86)
  var extent=.067 if task=="till" else .16
  rot("Spine",.143-.079*return_glance,.13*cycle)
  rot("Chest",.074+.05*inspect,-.061*inspect)
  rot("Head",.33-.39*return_glance,.126*cycle+.29*return_glance,.014*inspect)
  rot("ArmR",-.421-cycle*extent,-.04,-.017)
  rot("ElbowR",-.974+.213*cos(t*3.11),-.457,.01)
  rot("HandR",.186,-.055,-.439)
  rot("ArmL",-.454+.114*inspect,.03,.064)
  rot("ElbowL",-1.03+.13*cycle,-.368,.056)
  rot("HandL",.097,.072,.203)


# Hold a real moving handle in the carriage's coordinate frame. Keep each
# passenger's own hand and forearm lengths when reaching above the shoulder.
func strap(point:Vector3,signum:float,drift:Vector2,dt:float)->float:
 var d=workplace[1 if signum>0. else 0]
 var v=basis.orthonormalized().inverse()*Vector3(drift.x,.0,drift.y)
 var roll=.037+.061*sin(breath*.527)
 var tilt=-2.924+.068*cos(breath*.792)
 var hand=Quaternion(Vector3.BACK,d.sign*roll)*Quaternion(Vector3.RIGHT,tilt)
 var from_joint=Vector3(.0,-.064,.012)
 var target=rig.to_local(point)
 var glove=target-hand*from_joint
 var breathing=.012*sin(breath+phase_offset*21.)
 # Keep both soles planted, using the pelvis and neck for counterbalance.
 rot("Spine",.007+v.z*.46+breathing,.037*sin(breath*.319),-v.x*.65)
 rot("Chest",-.016+v.z*.19,.081*sin(breath*.231+phase_offset),-v.x*.26-.036*signum)
 rot("Head",.062+.121*sin(breath*.417+phase_offset),.257*sin(breath*.244-1.12),.025*sin(breath*.663)+v.x*.44)
 var shoulders=rig.get_bone_global_pose(bones.Chest)
 reach(d,shoulders,glove,tilt,roll)
 if finger_control:suit.set_blend_shape_value(1 if signum>0. else 2,.943)
 var bone=rig.get_bone_global_pose(d.k)
 return rig.to_global(bone*from_joint).distance_to(point)
func stop_reading():
 if not onboard:return
 if is_instance_valid(onboard.item):
  onboard.item.visible=false
  onboard.item.queue_free()
 if suit and suit.get_blend_shape_count()>=7:
  for i in [1,2,5,6]:suit.set_blend_shape_value(i,.0)
 onboard=null
 workplace=[]
 task=""
func journey_read(lib,activity:String,deck:float,at:float):
 stop_reading()
 onboard=preload("res://scripts/onboard.gd").new()
 onboard.begin(self,lib,activity,deck,at)

func train_sway(swing:Vector2):
 if onboard:
  onboard.lean=swing
  return
 var local=basis.orthonormalized().inverse()*Vector3(swing.x,.0,swing.y)
 var q=Quaternion.from_euler(Vector3(.38*local.z,.0,-.475*local.x))
 var j=bones.Chest
 rig.set_bone_pose_rotation(j,(q*rig.get_bone_pose_rotation(j)).normalized())
 if reading and phone:phone.position=(palm("R")+palm("L"))*.5+Vector3(0,.016,.015)

var soles:ShaderMaterial
var contact:MeshInstance3D
var contact_delay=.0
func set_deck(height:float,seat_y=.0):
 if contact:return
 contact=MeshInstance3D.new()
 var q=PlaneMesh.new()
 q.size=Vector2(2.34,2.34)
 soles=ShaderMaterial.new()
 soles.shader=preload("res://shaders/footprint.gdshader")
 soles.set_shader_parameter("indoor",1.)
 q.material=soles
 contact.mesh=q
 contact.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 contact.position.y=(height-position.y+.0053)/scale.y
 add_child(contact)
 if sitting and seat_y>.0:
  var seat=MeshInstance3D.new()
  var mesh=PlaneMesh.new()
  mesh.size=Vector2(.717,.576)
  var m=ShaderMaterial.new()
  m.shader=preload("res://shaders/cushion.gdshader")
  mesh.material=m
  seat.mesh=mesh
  seat.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  seat.position=Vector3(.0,(seat_y-position.y+.005)/scale.y,.039)
  add_child(seat)
 shoeprints(.0,true)
func shoeprints(dt:float,moving:bool):
 if not contact:return
 contact_delay-=dt
 if not moving and contact_delay>.0:return
 contact_delay=.191 if sitting else .088
 var l=rig.get_bone_global_pose(bones.FootL)
 var r=rig.get_bone_global_pose(bones.FootR)
 var mat=global_transform.affine_inverse()*rig.global_transform
 var heel=Vector3(.0,-.077,-.038)
 var toe=Vector3(.0,-.073,.144)
 var a=mat*(l*heel)-contact.position
 var b=mat*(l*toe)-contact.position
 var c=mat*(r*heel)-contact.position
 var d=mat*(r*toe)-contact.position
 # Closed trouser cuffs and different shoe lasts are not all the same
 # height. A seated shoe may be lifted clear of the floor.
 if not moving:
  a.y=clampf(a.y,.0,.067 if sitting else .018)
  b.y=clampf(b.y,.0,.061 if sitting else .013)
  c.y=clampf(c.y,.0,.067 if sitting else .018)
  d.y=clampf(d.y,.0,.061 if sitting else .013)
 soles.set_shader_parameter("heel_l",a)
 soles.set_shader_parameter("fore_l",b)
 soles.set_shader_parameter("heel_r",c)
 soles.set_shader_parameter("fore_r",d)

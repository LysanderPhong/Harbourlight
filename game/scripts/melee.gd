extends Node3D
# Unarmed peaceful melee system: punch timing, first/third-person pose drive,
# material-aware impact audio, subtle impact ring, and non-lethal NPC flinch.

const HumanClass=preload("res://scripts/human.gd")

const WINDUP_DUR=.065
const STRIKE_DUR=.105
const RECOVER_DUR=.175
const TOTAL_DUR=WINDUP_DUR+STRIKE_DUR+RECOVER_DUR
const COOLDOWN_DUR=.355
const REACH=1.92
const NPC_RADIUS=.58

const MATERIAL_SOUNDS={
 "flesh":"melee_flesh",
 "glass":"melee_glass",
 "metal":"melee_metal",
 "wood":"melee_wood",
 "stone":"melee_stone",
 "soft":"melee_soft",
}

const MATERIAL_LABELS={
 "flesh":"接触",
 "glass":"玻璃",
 "metal":"金属",
 "wood":"木质",
 "stone":"砖石",
 "soft":"软面",
}

var g
var active=false
var elapsed=.0
var cooldown=.0
var idle_reset=.0
var hit_stop=.0
var buffered=false
var hand_sign=-1. # -1 = right, +1 = left
var power=1.0
var impact_checked=false
var hit_landed=false

# Camera & HUD feedback state
var cam_kick=.0
var cam_roll=.0
var cam_shake=.0
var hud_flash=.0
var hud_hit_timer=.0
var last_material=""
var last_sound_tag=""
var last_pitch=1.0
var last_hit_pos=Vector3.ZERO
var last_hit_normal=Vector3.UP
var last_hit_npc=null
var swing_count=0
var hit_count=0

# Subtle peaceful contact ripple (pooled, no per-hit allocations)
var ripple_mesh:MeshInstance3D
var ripple_mat:StandardMaterial3D
var ripple_t=.0
var ripple_dur=.18

func setup(game):
 g=game
 var ring=TorusMesh.new()
 ring.inner_radius=.055
 ring.outer_radius=.095
 ring.rings=16
 ring.ring_segments=8
 ripple_mat=StandardMaterial3D.new()
 ripple_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 ripple_mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 ripple_mat.albedo_color=Color(1.,.96,.88,.0)
 ripple_mat.no_depth_test=false
 ripple_mesh=MeshInstance3D.new()
 ripple_mesh.mesh=ring
 ripple_mesh.material_override=ripple_mat
 ripple_mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 ripple_mesh.visible=false
 add_child(ripple_mesh)

func clear():
 active=false
 elapsed=.0
 cooldown=.0
 hit_stop=.0
 buffered=false
 impact_checked=false
 hit_landed=false
 cam_kick=.0
 cam_roll=.0
 cam_shake=.0
 hud_flash=.0
 hud_hit_timer=.0
 ripple_t=.0
 if ripple_mesh:ripple_mesh.visible=false

func can_punch()->bool:
 if g==null:return false
 if g.panel!="" or g.free_cam or g.cars.driving:return false
 if g.explore.ride_id>=0 or g.explore.crossing>.0:return false
 if g.has_method("flying_hkg") and g.flying_hkg():return false
 if g.has_method("indoor_cart") and g.indoor_cart():return false
 if g.avatar and g.avatar.balance.active:return false
 return true

func trigger(strength:float=1.0)->bool:
 if not can_punch():return false
 if active or cooldown>.0:
  if active and elapsed>WINDUP_DUR+STRIKE_DUR*.55:
   buffered=true
  return false
 _start_punch(strength)
 return true

func _start_punch(strength:float=1.0):
 active=true
 elapsed=.0
 cooldown=COOLDOWN_DUR
 impact_checked=false
 hit_landed=false
 buffered=false
 if idle_reset>1.05:
  hand_sign=-1.
 else:
  hand_sign=-hand_sign if swing_count>0 else -1.
 idle_reset=.0
 var speed_bonus=.0
 if g and g.motion:
  speed_bonus=clampf(g.motion.length()/6.18,.0,1.)*.22
 power=clampf(strength+speed_bonus,.75,1.28)
 swing_count+=1
 hud_flash=1.0
 cam_roll=hand_sign*.022*power
 if g and g.sound:
  var swing_pitch=randf_range(.95,1.09)-(power-.95)*.12
  g.sound.cue("melee_swing",-2.2+power*1.2,swing_pitch)
  last_sound_tag="melee_swing"
  last_pitch=swing_pitch

func phase_name()->String:
 if not active:return "idle"
 if elapsed<WINDUP_DUR:return "windup"
 if elapsed<WINDUP_DUR+STRIKE_DUR:return "strike"
 return "recover"

func first_person_visible()->bool:
 return active or hud_flash>.04

func pose_state()->Dictionary:
 if not active:
  return {"active":false,"hand":hand_sign,"weight":.0,"extend":.0,"windup":.0,"power":power}
 var w=.0
 var ext=.0
 var wind=.0
 if elapsed<WINDUP_DUR:
  var u=clampf(elapsed/WINDUP_DUR,.0,1.)
  wind=sin(u*PI*.5)
  w=smoothstep(.0,1.,u)
 elif elapsed<WINDUP_DUR+STRIKE_DUR:
  var u=clampf((elapsed-WINDUP_DUR)/STRIKE_DUR,.0,1.)
  wind=1.-smoothstep(.0,.35,u)
  # Snappy punch extension peaking near 55% of strike window
  ext=sin(clampf(u/.72,.0,1.)*PI*.5) if u<.72 else lerpf(1.,.86,(u-.72)/.28)
  w=1.0
 else:
  var u=clampf((elapsed-WINDUP_DUR-STRIKE_DUR)/RECOVER_DUR,.0,1.)
  ext=lerpf(.86,.0,smoothstep(.0,1.,u))
  w=1.-smoothstep(.15,1.,u)
 return {"active":true,"hand":hand_sign,"weight":w,"extend":ext,"windup":wind,"power":power}

func camera_impulse()->Dictionary:
 return {
  "pitch":cam_kick,
  "roll":cam_roll,
  "shake":cam_shake,
  "fov_kick":cam_kick*16.
 }

func tick(dt:float):
 cooldown=maxf(.0,cooldown-dt)
 hud_flash=move_toward(hud_flash,.0,dt*4.2)
 hud_hit_timer=move_toward(hud_hit_timer,.0,dt*2.4)
 cam_kick=lerpf(cam_kick,.0,1.-exp(-dt*18.))
 cam_roll=lerpf(cam_roll,.0,1.-exp(-dt*14.))
 cam_shake=move_toward(cam_shake,.0,dt*6.5)

 if ripple_t>.0:
  ripple_t=maxf(.0,ripple_t-dt)
  var u=1.-ripple_t/ripple_dur
  if ripple_mesh:
   ripple_mesh.scale=Vector3.ONE*lerpf(.45,1.85,u)
   var col=ripple_mat.albedo_color
   col.a=(1.-u)*.52
   ripple_mat.albedo_color=col
   if ripple_t<=.0:ripple_mesh.visible=false

 if not active:
  idle_reset=minf(idle_reset+dt,5.)
  if buffered and cooldown<=.0:
   buffered=false
   if can_punch():_start_punch(1.0)
  return

 if hit_stop>.0:
  hit_stop=maxf(.0,hit_stop-dt)
  return

 elapsed+=dt
 var impact_at=WINDUP_DUR+STRIKE_DUR*.28
 if not impact_checked and elapsed>=impact_at:
  impact_checked=true
  _perform_hit_check()

 if elapsed>=TOTAL_DUR:
  active=false
  elapsed=.0
  if buffered and cooldown<=.0:
   buffered=false
   if can_punch():_start_punch(1.0)

func _perform_hit_check():
 if g==null or g.cam==null or g.player==null:return
 var origin=g.player.global_position+Vector3.UP*1.42
 var dir=-g.cam.global_transform.basis.z
 if not g.first:
  # In 3P, aim along camera forward projected gently from chest height
  origin=g.player.global_position+Vector3.UP*1.38
 var end=origin+dir*REACH

 # 1. Check direct proximity to indoor / standalone Human NPCs first (they may not have layer-16 colliders)
 var npc_hit=_find_nearby_human(origin,dir,REACH)
 var world=g.get_world_3d()
 var ray_hit={}
 if world!=null:
  var space=world.direct_space_state
  var q=PhysicsRayQueryParameters3D.create(origin,end,1|4|16)
  q.exclude=[g.player.get_rid()]
  q.hit_from_inside=false
  ray_hit=space.intersect_ray(q)
  # If central ray misses, try a narrow chest-level probe slightly left/right for forgiving melee feel
  if ray_hit.is_empty():
   var right=g.cam.global_transform.basis.x
   for side_off in [hand_sign*.18,-hand_sign*.18]:
    var q2=PhysicsRayQueryParameters3D.create(origin+right*side_off,end+right*side_off*.65,1|4|16)
    q2.exclude=[g.player.get_rid()]
    var h2=space.intersect_ray(q2)
    if not h2.is_empty():
     ray_hit=h2
     break

 # Decide whether the ray hit or indoor NPC hit is closer
 var ray_dist=origin.distance_to(ray_hit.position) if not ray_hit.is_empty() else INF
 var npc_dist=npc_hit.dist if not npc_hit.is_empty() else INF

 if npc_dist<ray_dist and npc_dist<=REACH:
  _apply_hit("flesh",npc_hit.pos,-dir,null,npc_hit.npc,npc_hit.who)
  return

 if not ray_hit.is_empty():
  var collider=ray_hit.get("collider",null)
  var pos:Vector3=ray_hit.position
  var nrm:Vector3=ray_hit.normal
  var outdoor_who=null
  var npc_node=null
  if collider!=null and g.cars and g.cars.impacts:
   var cid=collider.get_instance_id()
   if g.cars.impacts.actors.has(cid):
    outdoor_who=g.cars.impacts.actors[cid]
    npc_node=outdoor_who.m
  if npc_node==null and collider!=null:
   npc_node=_find_human_ancestor(collider)
  var mat_tag="flesh" if (npc_node!=null or outdoor_who!=null) else classify_hit(collider,pos,ray_hit)
  _apply_hit(mat_tag,pos,nrm,collider,npc_node,outdoor_who)
  return

 # Air swing: slight forward camera follow-through only
 cam_kick=-.018*power

func _find_human_ancestor(node:Node):
 var cur=node
 var depth=0
 while cur!=null and depth<5:
  if cur is HumanClass and not cur.is_local:
   return cur
  cur=cur.get_parent()
  depth+=1
 return null

func _find_nearby_human(origin:Vector3,dir:Vector3,max_reach:float)->Dictionary:
 var best={}
 var best_d=max_reach+1.
 var candidates=[]
 # Outdoor walkers
 if g.cars and g.cars.impacts:
  for who in g.cars.impacts.actors.values():
   if is_instance_valid(who.m) and not who.m.is_local:
    candidates.append({"npc":who.m,"who":who})
 # Indoor occupants
 if g.explore and g.explore.occupants:
  for occ in g.explore.occupants:
   if is_instance_valid(occ) and occ is HumanClass and not occ.is_local:
    candidates.append({"npc":occ,"who":null})
 # Any interior clerks/people attached to current room
 if g.explore and is_instance_valid(g.explore.room):
  for child in g.explore.room.get_children():
   if child is HumanClass and not child.is_local:
    candidates.append({"npc":child,"who":null})

 for entry in candidates:
  var npc:Node3D=entry.npc
  if not npc.visible:continue
  var chest=npc.global_position+Vector3.UP*(1.08 if npc.sitting else 1.28)
  var to_npc=chest-origin
  var d=to_npc.length()
  if d>max_reach+.25 or d<.05:continue
  var along=to_npc.dot(dir)
  if along<.15 or along>max_reach+.15:continue
  var perp=(to_npc-dir*along).length()
  if perp<=NPC_RADIUS and d<best_d:
   best_d=d
   best={"npc":npc,"who":entry.who,"dist":d,"pos":chest-dir*.22}
 return best

func classify_hit(collider,pos:Vector3,ray_hit:Dictionary={})->String:
 if collider==null:return "stone"
 # 1. Explicit metadata override (useful for props, rooms, and tests)
 if collider is Object and collider.has_meta("melee_material"):
  var meta_tag=str(collider.get_meta("melee_material")).to_lower()
  if MATERIAL_SOUNDS.has(meta_tag):return meta_tag
 if collider is Object and collider.has_meta("surface_type"):
  var st=str(collider.get_meta("surface_type")).to_lower()
  if MATERIAL_SOUNDS.has(st):return st

 # 2. Vehicle collider (metal chassis vs upper glass cabin)
 if g and g.cars and g.cars.impacts and collider is Object:
  var cid=collider.get_instance_id()
  if g.cars.impacts.cars.has(cid):
   var car=g.cars.impacts.cars[cid]
   if is_instance_valid(car.node):
    var local_y=pos.y-car.node.global_position.y
    if local_y>1.08 and local_y<1.92:return "glass"
   return "metal"

 # 3. Fragile scenery prop piece metadata
 if collider is StaticBody3D and collider.has_meta("fragile"):
  var shape_idx=int(ray_hit.get("shape",0))
  var owner_id=collider.shape_find_owner(shape_idx) if shape_idx>=0 else -1
  var shape_node=collider.shape_owner_get_owner(owner_id) if owner_id>=0 else null
  if shape_node and shape_node.has_meta("piece"):
   var model=str(shape_node.get_meta("piece").get("model","")).to_lower()
   if model in ["palm","plane0","plane1","shrub","pottedhk","crateshk","fruithk","paperlamp"]:
    return "wood"
   return "metal"

 # 4. Automatic glass storefront doors nearby
 if g and g.scenery and g.scenery.architecture and g.scenery.architecture.doors:
  var doors=g.scenery.architecture.doors
  if doors.closest!=null:
   var d_pos:Vector3=doors.closest.tf.origin
   if Vector2(pos.x-d_pos.x,pos.z-d_pos.z).length()<2.1 and absf(pos.y-d_pos.y)<2.4:
    return "glass"

 # 5. Inspect node name, parent name, and child MeshInstance3D material/name
 var tokens=""
 if collider is Node:
  tokens+=collider.name.to_lower()+" "
  if collider.get_parent():
   tokens+=collider.get_parent().name.to_lower()+" "
  var mat_hint=_inspect_mesh_material(collider)
  if mat_hint!="":return mat_hint

 var by_name=_classify_name(tokens)
 if by_name!="":return by_name

 # 6. Indoor vs outdoor sensible fallback
 if g and g.explore and g.explore.current>=0:
  # Indoor counters/furniture/doors tend to be wood or soft; walls stone/glass
  if pos.y-g.player.global_position.y<1.15:
   return "wood"
  return "stone"
 return "stone"

func _classify_name(tokens:String)->String:
 for k in ["human","person","npc","body","pedestrian","walker","flesh"]:
  if tokens.contains(k):return "flesh"
 for k in ["glass","window","glaz","vitrine","pane","mirror","crystal","acrylic","screen","shopfront"]:
  if tokens.contains(k):return "glass"
 for k in ["metal","steel","iron","rail","alu","chrome","car","tram","train","bus","gate","pole","lamp","lift","elevator","escalator","hydrant","fence","bin","shelter"]:
  if tokens.contains(k):return "metal"
 for k in ["wood","timber","plank","door","desk","bench","chair","table","counter","crate","tree","bark","bamboo","cabinet","shelf","book"]:
  if tokens.contains(k):return "wood"
 for k in ["soft","cloth","fabric","sofa","cushion","upholster","carpet","mat","plastic","pvc","vinyl","bag","luggage","seat","bed","curtain","pillow"]:
  if tokens.contains(k):return "soft"
 for k in ["stone","concrete","brick","masonry","wall","plinth","pavement","asphalt","kerb","road","slab","column","pillar","stair","granite","marble","street","floor"]:
  if tokens.contains(k):return "stone"
 return ""

func _inspect_mesh_material(node:Node)->String:
 var meshes=[]
 if node is MeshInstance3D:
  meshes.append(node)
 else:
  for child in node.get_children():
   if child is MeshInstance3D:
    meshes.append(child)
    if meshes.size()>=2:break
 for m in meshes:
  var mname=m.name.to_lower()
  var by_m=_classify_name(mname)
  if by_m!="":return by_m
  var mat=m.get_active_material(0)
  if mat!=null:
   var rname=mat.resource_name.to_lower()
   var by_r=_classify_name(rname)
   if by_r!="":return by_r
   if mat is StandardMaterial3D:
    if mat.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED or mat.albedo_color.a<.88:
     return "glass"
    if mat.metallic>.42:
     return "metal"
    if mat.roughness>.88 and mat.albedo_color.r>mat.albedo_color.b+.06:
     return "wood"
 return ""

func _apply_hit(mat_tag:String,pos:Vector3,normal:Vector3,collider,npc_node,outdoor_who):
 hit_landed=true
 hit_count+=1
 last_material=mat_tag
 last_hit_pos=pos
 last_hit_normal=normal
 last_hit_npc=npc_node
 hud_hit_timer=.45

 # Tactile hit-stop & camera feedback
 hit_stop=.045 if mat_tag=="flesh" else .028
 cam_kick=.042*power if mat_tag=="flesh" else .032*power
 cam_roll=hand_sign*.048*power
 cam_shake=(.75 if mat_tag=="flesh" else .55)*power

 # Visual peaceful contact ripple
 _spawn_ripple(pos,normal,mat_tag)

 # Audio feedback: distinct material sound + dynamic pitch/volume
 var sound_tag=MATERIAL_SOUNDS.get(mat_tag,"melee_stone")
 var dist=g.player.global_position.distance_to(pos) if g and g.player else 1.0
 var prox_db=clampf((1.4-dist)*1.8,-2.5,1.8)
 var power_db=(power-1.0)*4.2
 var base_pitch=1.0-(power-1.0)*.14
 var pitch=clampf(base_pitch*randf_range(.93,1.08),.82,1.22)
 last_sound_tag=sound_tag
 last_pitch=pitch
 if g and g.sound:
  g.sound.cue(sound_tag,prox_db+power_db,pitch)

 # NPC peaceful flinch & collision-respecting stagger
 if npc_node!=null and is_instance_valid(npc_node):
  var reacted=npc_node.react_melee(g.player.global_position,power)
  if reacted:
   if g and g.sound:
    g.sound.cue("melee_react",-1.5,randf_range(.92,1.12))
   if outdoor_who!=null and is_instance_valid(outdoor_who.body):
    var away=(outdoor_who.body.position-g.player.global_position).slide(Vector3.UP)
    if away.length_squared()<.001:
     away=-g.cam.global_transform.basis.z.slide(Vector3.UP)
    away=away.normalized()
    # Safe, bounded stagger impulse: moved via move_and_collide in impacts.people_step (never clips walls, never knocks down)
    outdoor_who.push=(outdoor_who.push+away*(1.45+.55*power)).limit_length(2.45)
    outdoor_who.hold=maxf(outdoor_who.hold,.58)
    outdoor_who.cool=maxf(outdoor_who.cool,.46)
    if outdoor_who.m.onboard:
     outdoor_who.m.stop_reading()
   else:
    # Indoor / standalone NPC safe wall-checked stagger
    var away=(npc_node.global_position-g.player.global_position).slide(Vector3.UP)
    if away.length_squared()<.001:
     away=-g.cam.global_transform.basis.z.slide(Vector3.UP)
    away=away.normalized()
    if not npc_node.sitting:
     npc_node.apply_safe_stagger(away*(.22+.12*power))

func _spawn_ripple(pos:Vector3,normal:Vector3,mat_tag:String):
 if ripple_mesh==null:return
 var n=normal.normalized() if normal.length_squared()>.01 else Vector3.UP
 var up=Vector3.UP if absf(n.y)<.98 else Vector3.RIGHT
 var axes=Basis.looking_at(n,up)
 # Torus lies in XZ plane; rotate so its normal faces along `n`
 ripple_mesh.global_transform=Transform3D(axes*Basis(Vector3.RIGHT,PI*.5),pos+n*.035)
 ripple_mesh.scale=Vector3.ONE*.45
 var col=Color("ffe9c4") if mat_tag=="flesh" else Color("d8f3ff") if mat_tag=="glass" else Color("f3f6fa") if mat_tag=="metal" else Color("f5dfc0")
 col.a=.55
 ripple_mat.albedo_color=col
 ripple_mesh.visible=true
 ripple_mesh.reset_physics_interpolation()
 ripple_t=ripple_dur

extends Node3D
# The broad, luminous discs and score are entirely fictional arcade objects.
var g
# Prebuild every transient mesh and material during the loading screen.
# An overlap of two bursts is possible at full rate. Never queue/free
# render nodes inside the physics tick.
var pool=[[],[],[],[],[]]
var discs=[]
var shapes=[]
var finishes=[]
const COLORS=["64e0ff","ffae5f","53e0ff","fff1ad","69e3fb"]
const CAPACITY=[2,3,3,24,12]
var rays=[]
var targets=[]
var flash:OmniLight3D
var cd:float=0.
var pulse:float=0.
var streak:int=0
var score:int=0
var fired:int=0
var hits:int=0
var practice:bool=false
var combo_t=0.
var record=0
var tm=0.
var victory=0.
var marker:float=0.
var cells=10.
var cooldown=false

func setup(game):
 g=game
 flash=OmniLight3D.new()
 flash.light_color=Color("62eafe")
 flash.light_energy=0.
 flash.omni_range=4.31
 add_child(flash)
 prepare()
func glow(col:Color,e:float=1.):
 var mat=StandardMaterial3D.new()
 mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 mat.albedo_color=col
 mat.emission_enabled=true
 mat.emission=col
 mat.emission_energy_multiplier=e
 return mat
func visual(parent,mesh,material):
 var m=MeshInstance3D.new()
 m.mesh=mesh
 m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 m.material_override=material
 parent.add_child(m)
 return m

func prepare():
 var box=BoxMesh.new()
 box.size=Vector3.ONE
 var ball=SphereMesh.new()
 ball.radius=1.
 ball.height=2.
 ball.radial_segments=12
 ball.rings=6
 for k in CAPACITY.size():
  var mat=glow(Color(COLORS[k]),1.23)
  var mesh=ball if k in [1,2] else box
  for i in CAPACITY[k]:
   var m=visual(self,mesh,mat)
   m.visible=false
   pool[k].append(m)
 for j in 3:
  var disc=CylinderMesh.new()
  disc.height=.038
  disc.bottom_radius=1.-.34*j
  disc.top_radius=disc.bottom_radius
  disc.radial_segments=36
  shapes.append(disc)
  finishes.append(glow([Color("31cfcf"),Color("042d46"),Color("ff9857")][j],.62))
 for i in 5:
  var trigger=Area3D.new()
  trigger.monitoring=false
  trigger.collision_layer=0
  trigger.collision_mask=0
  trigger.visible=false
  add_child(trigger)
  var col=CollisionShape3D.new()
  col.shape=SphereShape3D.new()
  trigger.add_child(col)
  for j in 3:
   var m=visual(trigger,shapes[j],finishes[j])
   m.rotation.x=PI/2
   m.position.z=-j*.035
  discs.append(trigger)

func retire(item):
 var trigger=item.m
 trigger.collision_layer=0
 trigger.visible=false

func recycle(row):
 var m=row[0]
 m.visible=false
 pool[row[3]].append(m)

func effect(p:Vector3,kind:int,size:Vector3,life:float,vector=Vector3.ZERO,velocity=Vector3.ZERO):
 if pool[kind].is_empty():return
 var m=pool[kind].pop_back()
 var axes=Basis.IDENTITY
 if vector.length_squared()>.0001:
  axes=Basis.looking_at(vector,Vector3.UP if absf(vector.normalized().y)<.9999 else Vector3.RIGHT)
 m.transform=Transform3D(axes,p)
 m.scale=size
 m.visible=true
 m.reset_physics_interpolation()
 rays.append([m,life,life,kind,size,velocity])

func begin():
 clear()
 var p=g.player.position+Vector3.UP*1.64
 var look=Basis(Vector3.UP,g.yaw)
 var world=get_world_3d().direct_space_state
 for i in 5:
  var vec=look*Vector3((i-2)*1.86,[-.12,1.52,.23,1.74,.54][i],-8.33-1.31*(i%2))
  var hit=world.intersect_ray(PhysicsRayQueryParameters3D.create(p,p+vec,5))
  if not hit.is_empty():
   var dist=hit.position.distance_to(p)
   if dist<2.21:continue
   vec=vec.normalized()*(dist-.74)
  var trigger=discs[i]
  var radius=clampf(vec.length()*.069,.21,.61)
  trigger.position=p+vec
  trigger.get_child(0).shape.radius=radius
  for j in 3:trigger.get_child(j+1).scale=Vector3(radius,1.,radius)
  trigger.look_at(p,Vector3.UP)
  trigger.collision_layer=8
  trigger.visible=true
  trigger.reset_physics_interpolation()
  targets.append({"m":trigger,"at":trigger.position,"seed":i*.7})
 if targets.is_empty():
  g.notice("前方太窄，面向空地再按 G")
  return
 practice=true
 fired=0
 score=0
 hits=0
 streak=0
 tm=0.
 g.notice("光靶挑战  ·  击中全部浮标")
func clear():
 for item in targets:retire(item)
 targets.clear()
 for row in rays:recycle(row)
 rays.clear()
 practice=false
 victory=0.
 combo_t=0.
 pulse=0.
 marker=0.
 cd=0.
 if flash:flash.light_energy=0.

func shoot():
 if cd>0. or cooldown:return
 var cam:Camera3D=g.cam
 var eye=cam.global_position
 var dir=-cam.global_transform.basis.z
 var origin=eye+dir*.44 if g.first else g.player.position+Vector3.UP*1.394+dir*.68+cam.global_transform.basis.x*.256
 var lens=g.avatar.light_origin()
 if lens.is_finite() and g.avatar.visible:origin=lens
 var query=PhysicsRayQueryParameters3D.create(eye,eye+dir*195.,13)
 query.collide_with_areas=true
 var space=get_world_3d().direct_space_state
 var hit=space.intersect_ray(query)
 var end=eye+dir*156.
 if not hit.is_empty():end=hit.position
 var obstruction=space.intersect_ray(PhysicsRayQueryParameters3D.create(origin,end,5))
 if not obstruction.is_empty() and obstruction.position.distance_to(end)>.17:
  hit=obstruction
  end=obstruction.position
 if g.first and not lens.is_finite():origin+=cam.global_transform.basis.x*.17-Vector3.UP*.127
 var dist=end.distance_to(origin)
 effect((origin+end)*.5,0,Vector3(.024,.024,maxf(.02,dist)),.096,end-origin)

 pulse=.126
 cd=.194
 cells=maxf(0.,cells-1.)
 if cells<.97:cooldown=true
 flash.position=origin
 g.sound.cue("pulse",0.,randf_range(.96,1.084))
 g.avatar.kick=1.
 var successful=false
 if practice:fired+=1
 if not hit.is_empty():
  for item in targets:
   if hit.collider==item.m:
    successful=true
    hits+=1
    streak+=1
    combo_t=2.43
    marker=.236
    score+=100*streak
    g.sound.cue("ping",1.,1.+hits*.047)
    retire(item)
    targets.erase(item)
    if targets.is_empty():
     practice=false
     victory=4.
     score+=roundi(maxf(.0,23.-tm)*10.)
     record=maxi(record,score)
     g.sound.cue("chime")
     g.notice("光靶全部命中    +"+str(score)+"   /   "+("%.1f" % tm)+" 秒")
    break
  effect(end,1 if successful else 2,Vector3.ONE*(.184 if successful else .082),.23)
  for j in (11 if successful else 5):
   var life=randf_range(.13,.29)
   var vec=Vector3(randf_range(-1,1),randf_range(-.6,1.2),randf_range(-1,1)).normalized()
   effect(end,3 if successful else 4,Vector3(.028,.028,.142),life,vec,vec*randf_range(1.51,4.72))

 if not successful:streak=0
func tick(dt):
 cd=maxf(0.,cd-dt)
 marker=maxf(0.,marker-dt)
 pulse=maxf(0.,pulse-dt)
 victory=maxf(0.,victory-dt)
 combo_t-=dt
 if combo_t<0:streak=0
 if cd<=0:cells=minf(10.,cells+dt*(6.32 if cooldown else 3.71))
 if cells>9.99:cooldown=false
 flash.light_energy=2.46*pulse/.126
 if practice:
  tm+=dt
  for item in targets:
   item.m.position.y=item.at.y+.15*sin(tm*1.97+item.seed)
   item.m.look_at(g.cam.global_position,Vector3.UP)
 for i in range(rays.size()-1,-1,-1):
  var row=rays[i]
  row[1]-=dt
  if row[1]<=0:
   recycle(row)
   rays.remove_at(i)
  else:
   row[0].position+=row[5]*dt
   var fade=row[1]/row[2]
   row[0].scale=row[4]*Vector3(fade,fade,1. if row[3]==0 else fade)

extends RefCounted
# The seat change is deferred briefly so alighting callbacks never
# change a vehicle list during iteration. Mobility already picked a safe exit.
var busy=false
var inbound=false
var subway=false
var trip=[]
var actor=null
var destination=-1
var held_view=false
var rail=null
var t=.0
var steps=0
const duration=.24
var arrival=Vector3.ZERO
var frame=Transform3D.IDENTITY
var start_cam=Transform3D.IDENTITY
var goal_cam=Transform3D.IDENTITY
var blend_cam=false

func reset(g,boarding,train):
 busy=true
 inbound=boarding
 subway=train
 actor=null
 trip=[]
 t=.0
 steps=0
 blend_cam=false
 rail=null
 destination=-1
 g.motion=Vector3.ZERO
 g.jump_buffer=.0
 g.fall=.0
 held_view=g.first
 g.first=false
 g.avatar.visible=false
 g.avatar.pov(false)
 g.shadow.visible=false
 g.avatar.reset_stride()
 g.clear_targets()
 g.dolly.valid=false
 g.nearest=null
 g.msg_time=.0

 arrival=g.player.position
 if is_instance_valid(g.cam):start_cam=g.cam.global_transform
 g.fade_in(.14)

func at(g,car,boarding,plan=[]):
 if busy or not car or not is_instance_valid(car.node):return false
 reset(g,boarding,false)
 trip=plan.duplicate()
 actor=car
 actor.held=true
 actor.speed=.0
 frame=car.node.global_transform
 if is_instance_valid(g.cam):
  var car_yaw:float=car.get("ang",frame.basis.get_euler().y)
  if boarding:
   var big=int(car.get("t",0))>=7
   var basis_c=Basis(Vector3.UP,car_yaw)*Basis(Vector3.RIGHT,-.18)
   var tgt=frame.origin+Vector3.UP*(2.58 if big else 1.426)
   var eye=tgt+basis_c.z*(g.veh_zoom+(4.36 if big else .0))
   var focus=tgt-basis_c.z*18.
   if eye.distance_squared_to(focus)>.01:
    goal_cam=Transform3D(Basis.looking_at(focus-eye,Vector3.UP),eye)
    blend_cam=true
  else:
   var walk_yaw=frame.basis.get_euler().y
   var basis_w=Basis(Vector3.UP,walk_yaw)*Basis(Vector3.RIGHT,-.177)
   var tgt_w=arrival+Vector3.UP*1.421
   var eye_w=tgt_w+basis_w.z*g.camera_zoom+basis_w.x*.334
   var focus_w=tgt_w-basis_w.z*22.
   if eye_w.distance_squared_to(focus_w)>.01:
    goal_cam=Transform3D(Basis.looking_at(focus_w-eye_w,Vector3.UP),eye_w)
    blend_cam=true
 g.sound.cue("door",-4.)
 return true

func metro(g,boarding,id=-1):
 if busy or not is_instance_valid(g.explore.interior) or not is_instance_valid(g.explore.rail):return
 if boarding and (id==g.explore.stop or not g.explore.metro.valid(id)):return
 reset(g,boarding,true)
 destination=id
 var hall=g.explore.interior
 rail=hall.chosen_rail()
 if not boarding:
  # Use the side with an open train for arrivals.
  if rail.opened<.8:rail=g.explore.rail
 rail.time=clampf(rail.time,6.1,14.77)
 rail.update_station(.0)
 frame=rail.global_transform
 # On arrival use the open side of the correct train, on the island.
 if not boarding:arrival=frame*Vector3(.77,.033,-1.42)

func finish(g):
 busy=false
 g.avatar.rotation.x=.0
 g.avatar.position=Vector3.ZERO
 g.camera_reset=true
 g.fade=.0
 g.first=held_view if subway else false
 g.motion=Vector3.ZERO
 g.grounded=true
 g.player.reset_physics_interpolation()
 if subway:
  if inbound:g.explore.start_rail(destination)
  else:
   g.yaw=rail.global_rotation.y+PI
   g.pitch=-.125
   g.avatar.rotation.y=g.yaw+PI
   g.avatar.visible=not g.first
   g.shadow.visible=not g.first
   g.update_camera(.0)
  rail=null
  return
 if actor and is_instance_valid(actor.node):
  actor.held=false
  if actor.driver:actor.driver.visible=true
  if inbound:g.complete_vehicle(actor,trip)
  else:
   if actor.t==8:actor.halt=1.52
   g.yaw=frame.basis.get_euler().y
   g.pitch=-.177
   g.shadow.visible=true
   g.avatar.visible=true
   g.update_camera(.0)
   g.ding.after_walk(g)
 actor=null

func tick(g,dt):
 if not busy:return
 var step=clampf(dt if is_finite(dt) and dt>.0 else (1./60.),.001,.1)
 t+=step
 steps+=1
 if subway:
  if not is_instance_valid(rail):
   cancel(g)
   return
  rail.time=minf(15.34,rail.time+step)
  rail.update_station(.0)
 elif not actor or not is_instance_valid(actor.node):
  cancel(g)
  return
 var u=smoothstep(.0,1.,clampf(t/duration,.0,1.))
 if not subway and blend_cam and is_instance_valid(g.cam):
  g.cam.global_transform=start_cam.interpolate_with(goal_cam,u*.72)
 g.fade_length=.24
 g.fade=.145*sin(u*PI)
 if t<duration and steps<48:return
 g.player.position=arrival
 finish(g)
 g.fade_in(.12)

func cancel(g):
 busy=false
 blend_cam=false
 if actor is Dictionary:actor.held=false
 actor=null
 rail=null
 g.fade=.0
 g.first=held_view
 g.avatar.visible=not held_view
 g.shadow.visible=not held_view
 g.camera_reset=true

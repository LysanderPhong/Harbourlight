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
const duration=.067
var arrival=Vector3.ZERO
var frame=Transform3D.IDENTITY

func reset(g,boarding,train):
 busy=true
 inbound=boarding
 subway=train
 actor=null
 trip=[]
 t=.0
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
 g.fade_in(.155)

func at(g,car,boarding,plan=[]):
 if busy or not car or not is_instance_valid(car.node):return false
 reset(g,boarding,false)
 trip=plan.duplicate()
 actor=car
 actor.held=true
 actor.speed=.0
 frame=car.node.global_transform
 g.sound.cue("door",-4.)
 return true

func metro(g,boarding,id=-1):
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
 t+=dt
 if subway:
  if not is_instance_valid(rail):
   cancel(g)
   return
  rail.time=minf(15.34,rail.time+dt)
  rail.update_station(.0)
 elif not actor or not is_instance_valid(actor.node):
  cancel(g)
  return
 g.fade_in(.14)
 if t<duration:return
 g.player.position=arrival
 finish(g)
 g.fade_in(.138)

func cancel(g):
 busy=false
 actor=null
 rail=null
 g.first=held_view
 g.avatar.visible=not held_view
 g.shadow.visible=not held_view
 g.camera_reset=true

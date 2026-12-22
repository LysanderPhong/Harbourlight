extends RefCounted
# Localised sources augment the non-directional room tone. Only the
# nearest walking feet and a passing motor are mixed, never a map scan.
const BUS="HarbourConcourse"
var room:AudioEffectReverb
var steps=[]
var motor:AudioStreamPlayer3D
var car
var walkers=[]
var poll=.0
var tick_no=0
var current=""
var motor_gain=.0
var occluded=false
var pulses=0

func install(host):
 var idx=AudioServer.get_bus_index(BUS)
 if idx<0:
  idx=AudioServer.bus_count
  AudioServer.add_bus()
  AudioServer.set_bus_name(idx,BUS)
  AudioServer.set_bus_send(idx,"Master")
 for i in AudioServer.get_bus_effect_count(idx):
  var effect=AudioServer.get_bus_effect(idx,i)
  if effect is AudioEffectReverb:room=effect
 if not room:
  room=AudioEffectReverb.new()
  room.room_size=.68
  room.predelay_msec=26.
  room.damping=.71
  room.dry=1.
  room.wet=.0
  AudioServer.add_bus_effect(idx,room)
 for id in host.TERMINAL_BEDS:host.loops[id].bus=BUS
 for j in 4:
  var p=AudioStreamPlayer3D.new()
  p.unit_size=1.7
  p.max_distance=8.
  p.max_db=-13.
  p.panning_strength=.85
  host.add_child(p)
  steps.append(p)
 motor=AudioStreamPlayer3D.new()
 motor.stream=host.loops.engine.stream
 motor.unit_size=4.
 motor.max_distance=32.
 motor.max_db=-14.
 motor.volume_db=-80.
 host.add_child(motor)

func reset():
 for node in steps:
  node.stop()
 motor.stop()
 car=null
 walkers.clear()
 motor_gain=.0
 poll=.0

func shutdown():
 reset()
 for node in steps:node.queue_free()
 steps.clear()
 motor.queue_free()

func scan(g,airport,eye):
 var closest=Vector2(64.,64.)
 var picks=[null,null]
 var crowd=g.explore.interior.near_routes if airport else g.cars.people
 for row in crowd:
  if airport and not row.has("label"):continue
  var node=row.actor if airport else row.body
  if not is_instance_valid(node) or not node.visible:continue
  var pos=node.global_position
  if absf(pos.y-eye.y)>2.9:continue
  var d=pos.distance_squared_to(eye)
  if d>=closest.y:continue
  var speed=row.pace if airport else row.get('gait',.0)
  if speed<.32:continue
  var j=1
  if d<closest.x:
   picks[1]=picks[0]
   closest.y=closest.x
   j=0
  closest[j]=d
  picks[j]=node
 var previous=walkers
 walkers=[]
 for n in picks:
  if n==null:continue
  var carry=previous.find_custom(func(x):return is_instance_valid(x.node) and x.node==n)
  walkers.append(previous[carry] if carry>=0 else {"node":n,"last":n.global_position,"remain":.15+walkers.size()*.29})
 if airport:return
 var range2=30.*30.
 var next=null
 for vehicle in g.cars.moving:
  if not is_instance_valid(vehicle.node) or vehicle.t==8 or absf(vehicle.get("speed",.0))<2.:continue
  var d=vehicle.node.global_position.distance_squared_to(eye)
  if car!=null and vehicle.node==car.node:d*=.58
  if d<range2:
   range2=d
   next=vehicle
 if next!=null:
  if car==null or not is_instance_valid(car.node) or car.node!=next.node:
   motor_gain=.0
  var query=PhysicsRayQueryParameters3D.create(eye,next.node.global_position+Vector3.UP,1)
  occluded=not g.get_world_3d().direct_space_state.intersect_ray(query).is_empty()
 car=next

func tick(host,g,dt,level):
 var sector=host.terminal_sector
 var inside=g.explore.current==7 and sector in ["check","gate","arrival","quiet"]
 var street=g.explore.current<0 and g.explore.ride_id<0 and not g.cars.driving
 var mode="hall" if inside else "street" if street else ""
 if host.muted or g.panel!="" or level<=.001 or g.flying_hkg():mode=""
 if mode!=current:
  reset()
  current=mode
 room.wet=lerpf(room.wet,(.075 if sector=="quiet" else .14 if sector=="arrival" else .105) if current=="hall" else .0,1.-exp(-dt*4.))
 if current=="":return
 var eye=g.cam.global_position
 poll-=dt
 if poll<=.0:
  scan(g,inside,eye)
  poll=.21
 if host.pa_speaking():level*=.46
 for walker in walkers:
  if not is_instance_valid(walker.node) or not walker.node.visible:continue
  var pos=walker.node.global_position
  var gap=pos.distance_to(walker.last)
  walker.last=pos
  if gap>1.8 or gap<.0001:continue
  walker.remain-=gap
  if walker.remain>.0:continue
  walker.remain=.64
  var player=steps[tick_no%steps.size()]
  player.bus=BUS if inside else "Master"
  player.global_position=pos+Vector3.UP*.06
  player.stream=host.bank["step"+str(tick_no%5)]
  player.pitch_scale=.9+.039*(tick_no%6)
  player.volume_linear=level*(.127 if inside else .084)
  player.play()
  pulses+=1
  tick_no+=1
 var active=car!=null and is_instance_valid(car.node)
 if active:
  var at=car.node.global_position+Vector3.UP*.69
  var velocity=clampf(absf(car.speed)/20.,.0,1.)
  motor.global_position=at
  motor.pitch_scale=lerpf(motor.pitch_scale,.69+velocity*.47,1.-exp(-dt*6.))
  motor.attenuation_filter_cutoff_hz=1600. if occluded else 9200.
  if not motor.playing:motor.play()
 motor_gain=lerpf(motor_gain,(.035 if occluded else .125)*level if active else .0,1.-exp(-dt*7.))
 motor.volume_linear=motor_gain
 if not active and motor_gain<.0005:motor.stop()

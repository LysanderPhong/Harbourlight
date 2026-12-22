extends RefCounted
# All roles use metre / second units and the same swept, horizontal collision solver.
# Layers: masonry and props 1, player 2, other vehicles 4, arcade discs 8, people 16.
const WALL=1
const PLAYER=2
const VEHICLE=4
const WALKER=16
const ALL=23
const MASS=[1515.,1610.,1890.,1430.,1445.,2090.,1630.,12340.,16530.]
const CityClass=preload("res://scripts/district.gd")
const Suspension=preload("res://scripts/suspension.gd")
const PersonClass=preload("res://scripts/human.gd")
var city:CityClass
var host
var scenery
var actors={}
var cars={}
var awake={}
var player_slide=Vector3.ZERO
var player_spin=.0
var foot_push=Vector3.ZERO
var oncoming=Vector3.ZERO
var car_contacts=0
var pedestrian_contacts=0
var broken=0
var last_impact_position=Vector3.ZERO
var last_impact_strength=.0
var last_impact_clock=0.
var wheel_noise=.0
var capsule:CapsuleShape3D
var low_shape:CapsuleShape3D
var falls=0
var test_hulls=[]
var max_error=.0
var pose_no=0
var next_batch=0
var sight=Vector3.ZERO
var observer=Vector3.ZERO
var observing=false

func setup(owner):
 host=owner
 city=host.d
 capsule=CapsuleShape3D.new()
 capsule.radius=.305
 capsule.height=1.67
 low_shape=CapsuleShape3D.new()
 low_shape.radius=.315
 low_shape.height=.719
 for i in host.specs.size():
  var sh=BoxShape3D.new()
  var a=host.specs[i]
  sh.size=Vector3(a[1]*.985,a[2]*.867,a[0]*.982)
  test_hulls.append(sh)

func clear_player():
 player_slide=Vector3.ZERO
 player_spin=.0
 foot_push=Vector3.ZERO
 oncoming=Vector3.ZERO
 if host and host.human:host.human.balance.reset()
 last_impact_strength=.0

func can_park(here:Vector3,t:int,yaw:float,check_player=true)->bool:
 if not city.is_land(here.x,here.z):return false
 var q=PhysicsShapeQueryParameters3D.new()
 q.shape=test_hulls[t]
 q.collision_mask=ALL if check_player else WALL|VEHICLE|WALKER
 q.transform=Transform3D(Basis(Vector3.UP,yaw),here+Vector3.UP*host.specs[t][2]*.511)
 return host.get_world_3d().direct_space_state.intersect_shape(q,1).is_empty()

func register_car(o:Dictionary):
 var id=o.node.get_instance_id()
 cars[id]=o
 o.glide=Vector3.ZERO
 o.first_delay=.0
 o.spin=0.
 o.recover=.0
 o.driver_check=.0
 o.signal_limit=40.
 o.braking=false
 o.shifted=false
 o.sway=.0
 o.position_id=id
 o.roll=0.
 o.drop=.0
 o.brake_level=0.

func store_position(o):
 if o.travelling or not o.shifted:return
 var pos=o.node.position
 if o.id>=0:host.gone[o.id]=true
 for row in host.changed:
  if row[4]==o.id:
   row[0]=pos.x
   row[1]=pos.z
   row[2]=o.ang
   return
 host.changed.append([pos.x,pos.z,o.ang,o.t,o.id])

func remove_car(o,claim:bool):
 if not claim:store_position(o)
 cars.erase(o.position_id)
 awake.erase(o.position_id)

func add_person(who):
 var n=CharacterBody3D.new()
 host.add_child(n)
 n.collision_mask=ALL
 n.collision_layer=WALKER
 n.motion_mode=CharacterBody3D.MOTION_MODE_FLOATING
 n.safe_margin=.007
 n.position=who.m.position
 var shape=CollisionShape3D.new()
 shape.shape=capsule
 shape.position.y=.856
 n.add_child(shape)
 who.body=n
 who.contact_shape=shape
 who.push=Vector3.ZERO
 who.dodge=Vector3.ZERO
 who.cool=.0
 who.pose_dt=.0
 who.jam=.0
 who.no_progress=.0
 who.home=n.position
 who.aside=Vector3.ZERO
 who.intent=0.
 who.gait=0.
 who.lane=next_batch
 next_batch+=1
 who.shadow=MeshInstance3D.new()
 who.shadow.mesh=host.mark_car
 who.shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 who.shadow.position.y=.024
 who.shadow.scale=Vector3(.704,1.,.543)
 n.add_child(who.shadow)
 actors[n.get_instance_id()]=who
 n.reset_physics_interpolation()
 who.m.reset_physics_interpolation()

func remove_person(who):
 var n=who.body
 n.collision_layer=0
 n.collision_mask=0
 actors.erase(n.get_instance_id())
 n.queue_free()

func repel(who,away:Vector3,point:Vector3,rate:float,by_car:bool,source_angle:float=.0):
 var from:Vector3=who.body.position-point
 from.y=0.
 var side=Vector3(cos(source_angle),0,-sin(source_angle))
 var hand=1. if side.dot(from)>.0 else -1.
 if who.m.balance.active:return
 if by_car:
  if who.m.balance.guard>.0:return
  var urgency=clampf(absf(rate)*.143,.15,1.)
  var rel=away+side*hand*1.21
  var escape=rel.normalized()*(1.35+4.24*urgency)
  if who.cool<=.01:
   who.m.brace(.52+.48*urgency,hand)
   pedestrian_contacts+=1
  who.push=who.push.lerp(escape,.86)
  who.cool=.364
  who.hold=.43+.415*urgency
  if who.m.balance.lose(who.m,rel,rate):
   who.push=rel.normalized()*clampf(.53*rate,2.21,6.31)
   who.hold=who.m.balance.rise_at+1.72
   who.cool=who.hold+.37
   who.pose_dt=.0
   who.intent=.0
   who.gait=.0
   who.pace=.0
   falls+=1
 else:
  if who.cool<.01:
   who.m.brace(.166+minf(.31,.039*absf(rate)),hand)
   who.push+=away*minf(1.82,.33+.267*absf(rate))
   who.cool=.232
   who.hold=.09
 who.dodge=side*hand*.33+away*.54
 who.push=who.push.limit_length(5.96)

func walker_contact(hit,pace:float):
 var target=actors.get(hit.get_collider_id())
 if not target:return
 var n=hit.get_normal().slide(Vector3.UP)
 if n.length_squared()<.019:return
 repel(target,-n.normalized(),host.actor.position,pace,false,host.human.rotation.y)

func walk_motion(delta:float)->Vector3:
 foot_push=foot_push.move_toward(Vector3.ZERO,delta*8.47)
 return foot_push*delta

func fallen_person(who,n:CharacterBody3D,m:PersonClass,dt:float):
 var bal=m.balance
 who.push=who.push.move_toward(Vector3.ZERO,dt*(5.1 if bal.low<.8 else 8.62))
 if who.push.length_squared()>.0001:
  var p=n.position
  var collision=n.move_and_collide(who.push*dt)
  if collision:who.push=who.push.slide(collision.get_normal())*.632
  if not city.is_land(n.position.x,n.position.z):n.position=p
  else:n.position.y=city.street_y(n.position.x,n.position.z)+.079
 var shape:CollisionShape3D=who.contact_shape
 var prone=bal.low>.57 and bal.elapsed<bal.rise_at+.47
 if prone and shape.shape!=low_shape:
  shape.shape=low_shape
  shape.position.y=.367
 elif not prone and shape.shape==low_shape:
  shape.shape=capsule
  shape.position.y=.856
 m.position=n.position
 m.animate(dt,.0,false,false,.0)
 who.shadow.scale=Vector3(.712+.41*bal.low,1.,.543+.774*bal.low)
 if not bal.active:
  who.push=Vector3.ZERO
  who.dodge=Vector3.ZERO
  who.jam=.0
  who.pace=.0
  who.hold=.39
  who.cool=.63
  who.shadow.scale=Vector3(.704,1.,.543)
  m.reset_physics_interpolation()

func people_step(who:Dictionary,player_pos:Vector3,delta:float):
 var n:CharacterBody3D=who.body
 var m:PersonClass=who.m
 var rain:float=host.b.rainfall
 if m.last_shelter!=rain:m.weather(host.b,rain)
 var apart=n.position.distance_squared_to(player_pos)
 who.cool=maxf(.0,who.cool-delta)
 who.hold=maxf(.0,who.hold-delta)
 if m.balance.active:
  if m.onboard:m.stop_reading()
  fallen_person(who,n,m,delta)
  return
 if who.arrived and who.hold<=.0:host.walks.resume(who,host,player_pos)
 var diff:Vector3=who.path[who.i]-n.position
 diff.y=.0
 # When someone stands on a sample point, keep following the pavement
 # past it. Crosswalk endpoints must still be visited and obey the signal.
 if not host.driving and apart<6.25 and not who.arrived and not who.has("cross_at") and who.s==1 and who.hold<=.0:
  for ahead_index in 3:
   if who.i+1>=who.path.size() or diff.length_squared()>4.85:break
   if who.path[who.i].distance_squared_to(player_pos)>1.47:break
   var onward:Vector3=(who.path[who.i+1]-n.position).slide(Vector3.UP)
   if onward.normalized().dot(diff.normalized())<-.13 and diff.length_squared()>1.44:break
   who.i+=1
   diff=onward
 var wait_here=diff.length_squared()<.145 and host.d.crossings.wait_for_green(who)
 if wait_here:who.hold=.086
 var close_waypoint=diff.length_squared()<(.145 if who.has("cross_at") else .3136)
 if not who.arrived and close_waypoint and who.hold<=.0:
  who.i+=who.s
  if who.i>=who.path.size() or who.i<0:
   host.walks.finish(who,host,player_pos)
  diff=who.path[who.i]-n.position
  diff.y=0.
 var pace:float=who.speed*who.room if who.hold<=.0 else .0
 var vec=diff.normalized()
 var facing=vec if not who.arrived else Vector3.ZERO
 if who.has("window"):
  if who.hold>.0:facing=-vec
  else:who.erase("window")
 if who.hold<=.0:
  var ahead=m.basis.z.dot(vec)
  pace*=lerpf(.04,1.,smoothstep(-.65,.56,ahead))
  if who.i>0 and not who.has("cross_at"):
   var origin:Vector3=who.path[who.i-1]
   var line:Vector3=(who.path[who.i]-origin).slide(Vector3.UP).normalized()
   var side=Vector3(line.z,.0,-line.x)
   var deviation=(n.position-origin).dot(side)
   vec=(vec+who.crowd-side*clampf(deviation*.82,-.68,.68)).normalized()
   facing=vec
  elif who.has("cross_at") and who.i!=2:
   vec=(vec+who.crowd).normalized()
  if who.i==who.path.size()-1 or (who.has("cross_at") and who.i==1 and host.d.crossings.wait_for_green(who)):
   pace*=lerpf(.26,1.,smoothstep(.34,1.07,diff.length()))

 if wait_here:
  facing=who.path[clampi(who.i+who.s,0,who.path.size()-1)]-n.position
  facing.y=.0
  facing=facing.normalized()
 # Give an approaching runner room one stride ahead. Keep the chosen side
 # through the encounter so the pedestrian does not ping-pong in the lane.
 who.intent=maxf(.0,who.intent-delta)
 if not host.driving and apart<51. and who.cool<=.0 and who.hold<=.0:
  var from=n.position-player_pos
  from.y=0.
  var pace2=oncoming.length_squared()
  if pace2>10.2 and absf(n.position.y-player_pos.y)<1.71:
   var axis=oncoming.normalized()
   var ahead=from.dot(axis)
   var closing=maxf(.01,sqrt(pace2)-pace*vec.dot(axis))
   var seconds=ahead/closing
   if seconds>.036 and seconds<.917:
    var tangent=Vector3(-axis.z,.0,axis.x)
    var lateral=from.dot(tangent)
    var projected=lateral+vec.dot(tangent)*pace*seconds
    if absf(projected)<.953 and absf(lateral)<1.49:
     if who.intent<.062 or absf(who.aside.dot(tangent))<.437:
      var sign_guess=lateral*.71+projected*.29
      if absf(sign_guess)<.071:sign_guess=sin(who.seed)
      who.aside=tangent*(1. if sign_guess>.0 else -1.)
     who.intent=.395
  if who.intent>.0:
   var offset=from.dot(who.aside)
   var take_step=1.-smoothstep(.69,1.155,offset)
   take_step*=smoothstep(.0,.225,who.intent)
   var sidestep=who.aside*1.676+vec*.19
   vec=vec.lerp(sidestep.normalized(),take_step).normalized()
   pace=lerpf(pace,1.711,take_step)
   facing=facing.lerp(vec,take_step*.873)
  elif apart<6.25 and absf(n.position.y-player_pos.y)<1.61:
   var separation=from.length()
   if separation<2.42:
    # Use a stable lane tangent on both sides of the closest point.
    # Recomputing it from the vector back to a blocked waypoint makes
    # walkers oscillate in front of a stationary player.
    var along=vec
    if who.i>0 and who.s==1:
     var span:Vector3=(who.path[who.i]-who.path[who.i-1]).slide(Vector3.UP)
     if span.length_squared()>.015:along=span.normalized()
    var side=Vector3(along.z,.0,-along.x)
    var forward=from.dot(along)
    var hand=from.dot(side)
    var move_side=side*(1. if hand>=.0 else -1.)
    if forward<1.06 and absf(hand)<1.52:
     var weight=1.-smoothstep(.985,1.49,absf(hand))
     weight*=1.-smoothstep(.39,1.065,forward)
     weight*=1.-smoothstep(1.74,2.42,separation)
     var lateral=clampf((1.114-absf(hand))*1.98,.0,1.57)
     lateral*=1.-smoothstep(.02,.76,forward)
     var bypass=along*lerpf(1.,.24,smoothstep(.53,1.18,lateral))+move_side*lateral
     if separation<.79:bypass+=from.normalized()*.42
     vec=vec.lerp(bypass.normalized(),weight).normalized()
     facing=vec
     pace*=lerpf(.69,1.,smoothstep(.64,1.228,separation))
 who.push=who.push.move_toward(Vector3.ZERO,delta*7.92)
 who.dodge=who.dodge.move_toward(Vector3.ZERO,delta*.821)
 who.pace=move_toward(who.pace,pace,delta*(3.64 if pace>who.pace else 5.91))
 if wait_here or who.cool>.0 or who.arrived:who.pace=.0
 var velocity:Vector3=(vec+who.dodge).limit_length(1.)*who.pace+who.push
 var old=n.position
 if velocity.length_squared()>.0001:
  var collision=n.move_and_collide(velocity*delta)
  if collision:
   var normal=collision.get_normal().slide(Vector3.UP).normalized()
   var remaining=collision.get_remainder().slide(normal)
   remaining.y=0.
   who.push=who.push.slide(normal)
   var z=Vector3(normal.z,0.,-normal.x)
   if remaining.length_squared()>.000002:n.move_and_collide(remaining)
   who.dodge=z*(1. if z.dot(vec)>.0 else -1.)*.803+normal*.441
   who.jam+=delta
   if who.jam>1.07 and who.cool<=.0:
    var physical=collision.get_collider()
    if physical is StaticBody3D and not who.has("cross_at"):
     who.arrived=true
     who.hold=randf_range(1.54,3.25)
    else:who.hold=.294
    who.jam=.0
  else:who.jam=maxf(.0,who.jam-delta)
  if not city.is_land(n.position.x,n.position.z):
   n.position=old
   who.push=Vector3.ZERO
   who.arrived=true
   who.hold=1.21
  var foot=n.position
  var ground=city.street_y(foot.x,foot.z)+.079+city.metro.outdoor_tread(foot.x,foot.z)
  if absf(foot.y-ground)>.00002:
   foot.y=ground
   n.position=foot
 # If several walkers have stopped nose-to-nose, make one deliberate
 # sidestep and yield to the person already crossing. Never flip the route.
 if who.hold<=.0 and who.cool<=.0 and not who.arrived:
  who.no_progress+=delta
  if n.position.distance_squared_to(who.home)>.33:
   who.home=n.position
   who.no_progress=.0
  if who.no_progress>1.28:
   var on_crossing=who.has("cross_at") and who.i==2
   var left=Vector3(vec.z,.0,-vec.x)
   var step=left*(.487 if on_crossing else .771)
   if n.test_move(n.transform,step):step=-step
   if not n.test_move(n.transform,step):
    who.dodge=step.normalized()*1.39-vec*.14
    who.no_progress=.53
   elif not on_crossing and who.no_progress>2.17:
    who.arrived=true
    who.hold=randf_range(1.6,3.3)
    who.no_progress=.0
 else:
  who.home=n.position
  who.no_progress=.0
 if m.position!=n.position:m.position=n.position
 if facing.length_squared()>.047:
  var desired_yaw=atan2(facing.x,facing.z)
  var yaw=m.rotation.y
  if absf(angle_difference(yaw,desired_yaw))>.00085:
   m.rotation.y=rotate_toward(yaw,lerp_angle(yaw,desired_yaw,1.-exp(-delta*10.6)),delta*4.62)
 who.gait=lerpf(who.gait,minf(3.2,(old-m.position).length()/maxf(delta,.0001)),1.-exp(-delta*19.))
 who.pose_dt+=delta
 # Update swept bodies every physics tick. Only skeleton display work is
 # phased across frames. Bodies in contact return to the full controller.
 var cadence=1
 if apart>164. and who.cool<=.0 and m.stumble<=.0001 and m.flinch<=.0001:
  var hidden=observing and (n.position-observer).dot(sight)<.145*sqrt(apart)
  if hidden:cadence=6 if apart<1174. else 11
  elif apart>2740.:cadence=8
  elif apart>1086.:cadence=5
  elif apart>536.:cadence=3
  else:cadence=2
 if cadence==1 or (pose_no+who.lane)%cadence==0 or who.pose_dt>delta*(cadence+.36):
  var elapsed:float=who.pose_dt
  who.pose_dt=.0
  # Near walkers retain sixty distinct samples per second. Reserve the
  # contact solver for foreground, turning and reacting actors.
  var reuse=cadence>1 or (apart>56.25 and who.cool<=.0 and who.intent<=.0 and m.flinch<=.0001 and absf(angle_difference(m.rotation.y,m.prior_yaw))<.037)
  var browse=apart<144. and who.cool<=.0 and rain<.1 and who.gait<.08 and who.seed<2.61 and ((who.arrived or who.has("window")) and who.hold>.51 or wait_here and host.d.crossings.phase(who.cross_at)<15.6)
  if browse and not m.onboard:m.journey_read(host.b,"chat" if who.seed<1.3 else "article",.0,who.seed*.35)
  elif not browse and m.onboard:m.stop_reading()
  if apart<36. or m.social>.0:m.observe(player_pos,elapsed,not browse and apart<36.)
  if not browse and reuse and m.distant.sample(m,elapsed,who.gait,apart>1700.):return
  m.animate(elapsed,who.gait,false,false,.0)

static func heading(yaw:float)->Vector3:
 return Vector3(-sin(yaw),0.,-cos(yaw))

func velocity(o)->Vector3:
 if o==null:return heading(host.yaw)*host.speed+player_slide
 if o.recover>.0 or awake.has(o.position_id):return o.glide
 return heading(o.ang)*o.speed

func yaw_of(o)->float:return host.yaw if o==null else o.ang
func kind_of(o)->int:return host.type_id if o==null else o.t
func body_of(o)->CharacterBody3D:return host.actor if o==null else o.node

func applied(o,v:Vector3,turn:float,crush:float):
 if not v.is_finite() or not is_finite(turn) or not is_finite(crush):return
 v.y=.0
 var change=v-velocity(o)
 if change.length_squared()>.49:
  if o==null and host.dampers:
   host.dampers.kick(host.actor.basis.inverse()*change)
  elif o!=null and not o.wheels.is_empty():
   if o.bogie==null:o.bogie=Suspension.new().setup(host.specs[o.t],o.t>=7)
   o.bogie.kick(o.node.basis.inverse()*change)
 if o==null:
  var forward=heading(host.yaw)
  host.speed=clampf(v.dot(forward),-13.5,53.)
  player_slide=v.slide(forward).limit_length(10.8)
  player_spin=clampf(player_spin+turn,-2.61,2.61)
  if crush>1.8:
   host.impact=maxf(host.impact,clampf(crush/18.,.123,.94))
   host.angular*=.49
  return
 o.speed=0.
 o.glide=v.limit_length(22.)
 o.spin=clampf(o.spin+turn,-2.11,2.11)
 o.recover=maxf(o.recover,clampf(.35+crush*.117,.49,2.34))
 o.sway=clampf(turn*.046,-.118,.118)
 o.drop=maxf(o.drop,clampf(crush*.003,.0,.083))
 o.shifted=true
 awake[o.position_id]=o

func inverse_inertia(t:int)->float:
 var record=host.specs[t]
 return 12./maxf(.1,MASS[t]*(record[0]*record[0]+record[1]*record[1]))

func support_extent(o,tangent:Vector3)->float:
 var fwd=heading(yaw_of(o))
 var spec=host.specs[kind_of(o)]
 return absf(fwd.dot(tangent))*spec[0]*.491+absf(fwd.cross(tangent).y)*spec[1]*.4925

func exchange(a,b,p:Vector3,n:Vector3):
 if not p.is_finite() or not n.is_finite():return
 var t=kind_of(a)
 var u=kind_of(b)
 if t<0 or u<0:return
 var va=velocity(a)
 var vb=velocity(b)
 if not va.is_finite() or not vb.is_finite():return
 var rel=va-vb
 var closing=-rel.dot(n)
 if closing<.023:return
 # A box cast returns an arbitrary corner when two faces are parallel.
 # Apply the impulse at the midpoint of their actual overlap, avoiding false yaw.
 var side=Vector3(n.z,.0,-n.x)
 var center_a=body_of(a).position.dot(side)
 var center_b=body_of(b).position.dot(side)
 var extent_a=support_extent(a,side)
 var extent_b=support_extent(b,side)
 var center=.5*(maxf(center_a-extent_a,center_b-extent_b)+minf(center_a+extent_a,center_b+extent_b))
 p+=side*(center-p.dot(side))
 var ra=(p-body_of(a).position).slide(Vector3.UP)
 var rb=(p-body_of(b).position).slide(Vector3.UP)
 # Spread force over the contact patch so a head-on contact stays nearly straight.
 var ca=clampf(ra.cross(n).y,-2.1,2.1)*.784
 var cb=clampf(rb.cross(n).y,-2.1,2.1)*.784
 var ia=inverse_inertia(t)
 var ib=inverse_inertia(u)
 var ma=1./MASS[t]
 var mb=1./MASS[u]
 var gain=1.+.186*smoothstep(.68,5.17,closing)
 var j=gain*closing/(ma+mb+ca*ca*ia+cb*cb*ib)
 var tangent=rel.slide(n)
 var tlen=tangent.length()
 var drag=(tangent/tlen)*minf(j*.284,tlen*.63/(ma+mb)) if tlen>.0001 else Vector3.ZERO
 var impulse=n*j-drag
 host.wear.mark(host,a,p,n,j*ma)
 host.wear.mark(host,b,p,-n,j*mb)
 applied(a,va+impulse*ma,j*ca*ia,closing)
 applied(b,vb-impulse*mb,-j*cb*ib,closing)
 car_contacts+=1
 last_impact_position=p
 if closing>2.4:contact_audio(p,closing)

func contact_audio(p:Vector3,impact:float,kind:String="crumple"):
 if last_impact_clock<=0. and p.distance_squared_to(host.actor.position)<324.:
  last_impact_clock=.274
  last_impact_strength=impact
  if host.audio_fx:host.audio_fx.cue(kind,clampf(-11.+impact*.76,-13.,-.3),randf_range(.912,1.082))

func between(o,hit)->bool:
 var p=hit.get_position()
 var other=hit.get_collider_id()
 var n=hit.get_normal().slide(Vector3.UP)
 if n.length_squared()<.016:return false
 n=n.normalized()
 var v=velocity(o)
 var closing=maxf(.0,-v.dot(n))
 var target=cars.get(other)
 if target!=null:
  exchange(o,target,p,n)
  return false
 if actors.has(other) or (other==host.actor.get_instance_id() and not host.driving):
  if actors.has(other):
   repel(actors[other],-n,body_of(o).position,closing,true,yaw_of(o))
  else:
   if not host.human.balance.active and host.human.balance.guard<=.0:
    foot_push=-n*minf(closing*.608,5.7)
    host.human.brace(clampf(.21+.13*closing,.0,.83),1.)
    if host.human.balance.lose(host.human,-n,closing):falls+=1
  # Slow down on contact and let the capsule clear the path via swept movement.
  var stop=v.slide(n)*.467+n*minf(.337,.06*closing)
  if o==null:applied(null,stop,.0,minf(3.2,closing))
  else:
   o.speed=.0
   o.glide=stop
   o.braking=true
   o.driver_check=.26
  return false
 if other==host.actor.get_instance_id() and host.driving:
  exchange(o,null,p,n)
  return false
 var object=hit.get_collider()
 if scenery and object is StaticBody3D and object.has_meta("fragile"):
  var i=hit.get_collider_shape_index()
  var owner=object.shape_find_owner(i) if i>=0 else -1
  var shape=object.shape_owner_get_owner(owner) if owner>=0 else null
  if shape and shape!=object and shape.has_meta("piece"):
   var impulse=closing*sqrt(MASS[kind_of(o)]/1540.)
   var loss=scenery.fracture(shape,v,impulse,p)
   if loss>.0:
    host.wear.mark(host,o,p,n,minf(closing,loss*1.7))
    applied(o,v*maxf(.37,1.-loss/maxf(1.,closing)),.0,loss)
    broken+=1
    contact_audio(p,loss+3.86,"bough" if shape.get_meta("piece").model in ["palm","plane0","plane1"] else "bendrail")
    return true
 if o==null or o.recover>.0:
  var glancing=v.slide(n)*.757
  var rebound=n*(.137*closing if closing>2.45 else .0)
  host.wear.mark(host,o,p,n,closing)
  applied(o,glancing+rebound,.0,closing)
  if closing>3.2:contact_audio(p,closing,"kerb")
 else:
  o.speed=0.
  o.braking=true
  o.driver_check=.24
 return false

func sweep(o,v:Vector3,delta:float)->bool:
 if delta<=.000001 or not is_finite(delta) or not v.is_finite():return false
 var body=body_of(o)
 if not is_instance_valid(body):return false
 var pos=body.position
 if not pos.is_finite():
  body.position=host.last_safe if o==null else Vector3.ZERO
  return true
 var motion=v*delta
 if motion.length_squared()<.000000024:return false
 var end=pos+motion
 var front=heading(yaw_of(o))
 var length=host.specs[kind_of(o)][0]
 var nose=end+front*signf(v.dot(front))*length*.372
 if not city.is_land(end.x,end.z) or not city.is_land(nose.x,nose.z) or absf(city.street_y(end.x,end.z,pos.y-.079)+.079-pos.y)>.68:
  applied(o,v*(-.127 if v.length()>2.28 else .0),.0,v.length())
  if v.length()>3.:contact_audio(pos,v.length())
  return true
 var hit=body.move_and_collide(motion)
 if hit:
  # The driver is swept first. A parked car that starts moving at the
  # end of this sweep must not be integrated for the whole elapsed tick.
  var id=hit.get_collider_id()
  var parked=cars.get(id) if o==null else null
  var resting=parked!=null and not parked.travelling and not awake.has(id)
  var again=between(o,hit)
  if resting and awake.has(id):
   var spent=clampf(hit.get_travel().length()/motion.length(),.0,.9999)
   parked.first_delay=delta*spent
  var n=hit.get_normal()
  var remainder=hit.get_remainder()
  var slide=remainder*.671 if again else remainder.slide(n)*.711
  slide.y=.0
  if slide.length_squared()>.000003:
   var secondary=body.move_and_collide(slide)
   if secondary and (again or secondary.get_collider_id()!=hit.get_collider_id()):between(o,secondary)
 var final=body.position
 if not final.is_finite() or not city.is_land(final.x,final.z):body.position=pos
 var tire=body.position
 var floor_y=city.street_y(tire.x,tire.z,pos.y-.079)+.079
 if absf(floor_y-pos.y)>1.047:
  body.position=pos
  applied(o,v*-.076,.0,v.length())
  return true
 if absf(floor_y-tire.y)>.00002:
  tire.y=floor_y
  body.position=tire
 return hit!=null

func rotate_hull(body:CharacterBody3D,yaw:float)->bool:
 var at=Transform3D(Basis(Vector3.UP,yaw),body.position)
 if body.test_move(at,Vector3.ZERO,null,.0015,true):return false
 body.rotation.y=yaw
 return true

func advance(delta:float):
 pose_no+=1
 host.wear.advance(delta)
 var viewer=host.get_viewport().get_camera_3d()
 observing=is_instance_valid(viewer)
 if observing:
  observer=viewer.global_position
  sight=-viewer.global_basis.z
 last_impact_clock=maxf(.0,last_impact_clock-delta)
 for id in awake.keys():
  var o=awake[id]
  if not is_instance_valid(o.node):
   awake.erase(id)
   continue
  var tick=maxf(.000001,delta-o.first_delay)
  o.first_delay=.0
  if o.spin!=0.:
   var turn=o.ang+o.spin*tick
   if rotate_hull(o.node,turn):o.ang=turn
   else:o.spin=-o.spin*.078
  var friction=5.268 if o.t<7 else 4.728
  o.glide=o.glide.move_toward(Vector3.ZERO,tick*friction*(1.-host.b.rainfall*.21))
  o.spin=move_toward(o.spin,.0,tick*1.125)
  o.sway*=exp(-tick*6.3)
  o.drop*=exp(-tick*8.1)
  o.recover=maxf(0.,o.recover-tick)
  if o.glide.length_squared()>.000007:sweep(o,o.glide,tick)
  orient(o,tick)
  if o.recover<=0. and o.glide.length_squared()<.00005 and absf(o.spin)<.001 and (o.bogie==null or not o.bogie.active):
   store_position(o)
   awake.erase(id)
   o.driver_check=0.
   o.shifted=false

func traffic_step(o:Dictionary,pos:Vector3,delta:float,phy:PhysicsDirectSpaceState3D):
 if awake.has(o.position_id):return
 if o.t==8 and o.has("line"):
  city.crossings.tramway.step(o,pos,delta,phy,self)
  return
 if o.has("range_m"):host.motors.step(o,pos,delta,phy,self)

func orient(o,dt:float):
 var velocity_now=velocity(o)
 if not o.wheels.is_empty():
  var nearby=host.actor.position.distance_squared_to(o.node.position)<658.
  if nearby or (o.bogie!=null and awake.has(o.position_id)):
   if o.bogie==null:o.bogie=Suspension.new().setup(host.specs[o.t],o.t>=7)
   o.bogie.traffic(host,o,dt,velocity_now)
   return
  if o.bogie!=null:
   # Release the detailed suspension without restarting the wheel rotation.
   o.bogie=null
   o.graphics.position=Vector3.ZERO
   for i in o.wheels.size():
    var pin:Array=host.specs[o.t][3][i]
    var rim:Node3D=o.wheels[i][0]
    rim.position=Vector3(pin[0],pin[1],pin[2])
    rim.rotation=Vector3(o.wheels[i][2],PI if pin[0]<.0 else .0,.0)
 var a=host.road_angle(o.node.position,o.ang,host.specs[o.t][0])
 var angles=Vector3(a.x+o.drop,.0,a.z+o.sway)
 if o.graphics.rotation!=angles:o.graphics.rotation=angles
 o.mark.transform=Transform3D(Basis.from_euler(Vector3(a.x,.0,a.z)).scaled_local(host.contact_sizes[o.t]),Vector3.UP*.023)
 if not o.wheels.is_empty():
  var spin=velocity_now.dot(heading(o.ang))*dt
  if absf(spin)>.0001:
   for wheel in o.wheels:
    wheel[2]=fposmod(wheel[2]-spin*wheel[1],TAU)
    wheel[0].rotation.x=wheel[2]

func player_drive(dt:float,turn:float,handbrake:bool)->bool:
 player_slide=player_slide.move_toward(Vector3.ZERO,dt*(6.6 if handbrake else 10.566)*(1.-host.b.rainfall*.28))
 player_spin=move_toward(player_spin,.0,dt*1.565)
 var change=(host.angular+player_spin)*dt
 if absf(change)>.000018:
  var desired=host.yaw+change
  if rotate_hull(host.actor,desired):host.yaw=desired
  else:
   host.angular=.0
   player_spin=-player_spin*.1
 return sweep(null,velocity(null),dt)

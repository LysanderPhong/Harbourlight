extends RefCounted
# A portable sidecar for a photograph. Only JSON numbers, booleans and
# known asset identifiers, without scripts, paths, computer names or save data.
# Capture the visible pose, not the input on a future physics tick.
const TYPE="harbourlight.lens/1"
const LIMIT=2097152
const Resident=preload("res://scripts/human.gd")
# Find the actors in a room in construction order. The file stores no paths.
# Queued rooms can exist for one tick after a passenger has disembarked.
static func gather(n:Node,out:Array):
 if not is_instance_valid(n) or n.is_queued_for_deletion() or out.size()>=72:return
 if n is Resident:
  if n.skin_id!="evan":out.append(n)
  return
 for child in n.get_children():gather(child,out)
static func theatre(e)->Array:
 var list=[]
 if e.current>=0 and e.room:gather(e.room,list)
 return list
static func vec(p:Vector3)->Array:return [p.x,p.y,p.z]
static func matrix(t:Transform3D)->Array:
 var q=t.basis.orthonormalized().get_rotation_quaternion()
 return vec(t.origin)+[q.x,q.y,q.z,q.w]+vec(t.basis.get_scale())

static func bones(skeleton:Skeleton3D,skin:MeshInstance3D):
 var pose=[]
 for joint in skeleton.get_bone_count():pose.append(matrix(skeleton.get_bone_pose(joint)))
 var shapes=[]
 if skin:
  for i in skin.get_blend_shape_count():shapes.append(skin.get_blend_shape_value(i))
 return {"bones":pose,"shapes":shapes}

static func body(person):
 var memo=bones(person.rig,person.suit)
 memo.skin=person.skin_id
 memo.dye=person.textile
 memo.at=matrix(person.global_transform)
 memo.phase=person.phase_offset
 memo.glasses=is_instance_valid(person.specs_node) and person.specs_node.visible
 memo.shade=is_instance_valid(person.cover) and person.cover.visible
 if person.onboard and is_instance_valid(person.onboard.item):
  memo.object=matrix(person.onboard.item.transform)
  memo.action=person.onboard.activity
 elif is_instance_valid(person.phone) and person.phone.visible:
  memo.object=matrix(person.phone.transform)
  memo.action="phone"
 return memo

static func stage(g):
 var c=g.cars
 var e=g.explore
 var a=g.air
 var cam=g.cam
 var anchor=e.back_position if e.current>=0 else g.player.global_position
 var size=g.get_viewport().get_visible_rect().size
 var data={
  "format":TYPE,"version":ProjectSettings.get_setting("application/config/version"),
  "camera":matrix(cam.global_transform),"fov":cam.fov,"ratio":size.x/size.y,
  "station":e.stop,"scene":0 if g.panel=="title" else g.locations.index,"room":e.current,"trip":e.ride_id,
  "door":e.suites.tag,"upper":e.suites.upper_floor,"venue":e.suites.name_key,
  "destination":e.destination,"timer":e.ride_time,"rail_scenic":e.rail_scenic,
  "view":e.rail.view if e.ride_id==0 and e.rail else 0,
  "anchor":vec(anchor),"facing":e.back_yaw if e.current>=0 else g.yaw,
  "light":a.clock_id,"rain":a.weather,"mist":a.vapour.mist,"golden":g.lens_controls.golden,
  "adjust":g.lens_controls.values.duplicate(),"drift":a.vapour.drift_clock,
  "traffic":g.city.crossings.timer,"waves":g.scenery.shipping.elapsed,"drops":a.rain_time,
  "actor":{},"vehicles":[],"pedestrians":[],"driver":{},"focus":[],
  "visible_sea":a.water_visible,"clock":g.time,
  "station_clock":e.rail.time if e.current==7 and e.rail else .0,
  "on_deck":e.deck_view if e.ride_id==1 else false,
  "riders":[],"benches":[],"inside":[]
 }
 var lens=cam.attributes
 if lens is CameraAttributesPractical:
  data.focus=[lens.dof_blur_amount,int(lens.dof_blur_near_enabled),lens.dof_blur_near_distance,lens.dof_blur_near_transition,int(lens.dof_blur_far_enabled),lens.dof_blur_far_distance,lens.dof_blur_far_transition]
 if g.avatar.is_visible_in_tree() and not c.driving and not g.first:data.actor=body(g.avatar)
 if c.driving:
  var inside=is_instance_valid(c.cab) and c.cab.visible
  var record={"kind":c.type_id,"colour":c.chassis_code,"speed":c.speed,"steering":c.steering,"brake":c.brake,
   "angle":c.yaw,"cockpit":inside,"upper":c.upper_view,
   "pitch":c.gears.tach,"kph":c.gears.speed,"frame":matrix(c.player_vehicle.global_transform),
   "goal":[],"arms":{},"stroke":[],"pedals":[]}
  if g.point_way.is_finite():record.goal=[g.point_way.x,g.point_way.y]
  if inside:
   record.arms=bones(c.first_arms.rig,c.first_arms.skin)
   record.stroke=[c.wipers.clock,c.wipers.elapsed,c.wipers.slip]
   for pad in c.first_arms.pads:record.pedals.append(vec(pad.position))
  data.driver=record
 if e.current>=0:
  for performer in theatre(e):
   data.inside.append(body(performer) if performer.is_visible_in_tree() else {})
 if g.cars.is_visible_in_tree():
  for i in c.deck.ready.size():
   var group=c.deck.ready[i]
   if not group.row.is_visible_in_tree():continue
   for j in group.cast.size():
    var seated=group.cast[j]
    if seated.is_visible_in_tree():data.riders.append([i,j,body(seated)])
  for i in c.waiting.cast.size():
   var sitter=c.waiting.cast[i]
   if sitter.p.is_visible_in_tree():data.benches.append([i,body(sitter.p)])
  for obj in c.moving+c.parked.values():
   if not obj.node.is_visible_in_tree():continue
   if obj.node.global_position.distance_squared_to(cam.global_position)>173.*173.:continue
   if data.vehicles.size()>=120:break
   var wheels=[]
   for pair in obj.wheels:wheels.append(matrix(pair[0].transform))
   data.vehicles.append([obj.t,obj.id,obj.code,obj.travelling,obj.ang,matrix(obj.node.global_transform),matrix(obj.graphics.transform),wheels])
  for who in c.people:
   if not who.m.is_visible_in_tree() or who.m.position.distance_squared_to(cam.global_position)>87.*87.:continue
   if data.pedestrians.size()<35:data.pedestrians.append(body(who.m))
 return data

static func store(data:Dictionary,path:String)->bool:
 if not path.ends_with(".hkshot") or FileAccess.file_exists(path):return false
 var serialized=JSON.stringify(data)
 if serialized.length()>LIMIT:return false
 var out=FileAccess.open(path,FileAccess.WRITE)
 if not out:return false
 out.store_string(serialized)
 out.flush()
 var ok=out.get_error()==OK
 out.close()
 return ok


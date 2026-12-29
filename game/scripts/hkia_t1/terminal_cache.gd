extends RefCounted
# One dormant airport. No second copy of T1/T2 while a station or a
# boarding scene is live. This is runtime-only state, never a saved trip.
const Terminal=preload("res://scripts/terminal.gd")
const EXTERIOR=["cheklapkok","terminal_shell","north_link","gatefit","gate_support","landside","airbridges","curbdoor"]
const KEEP_MS=45000
var room:Node3D
var hall
var rail
var people=[]
var panels=0
var tasks=[]
var next=0
var deadline=0
var model_index=0
var field
var assembly=[]

# Separate CPU-only jobs. No access to live nodes, textures or mesh RIDs.
# Once published on the game thread, paired T2 piers and later visits can
# reuse the same template. Cancelled trips simply leave the jobs running.
const Buggy=preload("res://scripts/hkia_t1/cart_model.gd")
const RoofShell=preload("res://scripts/hkia_t1/t2_envelope.gd")
const Bank=preload("res://scripts/library.gd")
const ROOFS=[
 [RoofShell.PIER,19.5,164.,85.,true],[RoofShell.LINK,12.,231.,86.,true],[RoofShell.PIER,19.,338.,104.,true],
 [RoofShell.PIER,19.5,164.,85.,false],[RoofShell.HALL,105.4,166.7,111.,false],[RoofShell.PORCH,14.74,107.,68.,false],
 [RoofShell.PIER,19.,338.,104.,false],[RoofShell.LINK,12.,231.,86.,false]]
# These static apron assets use the ordinary HK02 layout. Imported aircraft,
# terrain and dynamic objects use the general mesh_from path and modifiers.
const STATIC_MODELS=["airside","apron_env"]+EXTERIOR
var mesh_packets={}
var jobs={}
static func airside_meshes(pending):
 var data={}
 for stem in pending:
  var buf=Bank.unpack_hkm("res://models/"+stem+".hkm")
  if buf.size()<4:continue
  var offset=4
  var surfaces=[]
  for idx in buf.decode_u32(0):
   var fields=Bank.unpack_surface(buf,offset)
   offset=fields[0]
   var arr=fields[4]
   arr[Mesh.ARRAY_COLOR]=Bank.Streams.normalized_colors(fields[5],fields[2])
   surfaces.append([fields[1],fields[2],fields[3],arr])
  if not surfaces.is_empty():data[stem]=surfaces
 return data

func queue_models(t):
 for stem in STATIC_MODELS:
  if t.b.models.has(stem) or not mesh_packets.has(stem):continue
  var surfaces=mesh_packets[stem]
  var mesh=ArrayMesh.new()
  for idx in surfaces.size():
   t.subtasks.append(upload_surface.bind(t.b,stem,mesh,idx,surfaces[idx],idx+1==surfaces.size()))
 mesh_packets.clear()

func upload_surface(bank,stem,mesh,idx,packet,last):
 var key=packet[0]
 var levels=bank.streams.lookup(stem,idx,packet[1],packet[2])
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,packet[3],[],levels)
 mesh.surface_set_name(idx,key)
 mesh.surface_set_material(idx,bank.mats[key])
 # Task records are kept through arrival. Release staging arrays now.
 packet.clear()
 if last and not bank.models.has(stem):bank.models[stem]=mesh

var cart_builder

static func roof_packets(pending):
 var packets={}
 for spec in pending:
  var profile=RoofShell.new()
  profile.dimensions.callv(spec)
  packets[spec]=profile.surface_packet()
 return packets

func launch(tag,work):
 if jobs.has(tag):return
 var thread=Thread.new()
 if thread.start(work,Thread.PRIORITY_LOW)==OK:jobs[tag]=thread

func prepare_templates(bank):
 if OS.has_feature("web"):return
 var pending_models=STATIC_MODELS.filter(func(key):return not bank.models.has(key))
 if not pending_models.is_empty():launch("models",airside_meshes.bind(pending_models))
 if not bank.mats.has("ramp"):launch("field",Bank.decode_airside)
 var pending=ROOFS.filter(func(spec):return not RoofShell.templates.has(spec))
 if not pending.is_empty():launch("roof",roof_packets.bind(pending))

func poll_templates():
 if jobs.is_empty():return
 for key in jobs.keys():
  if jobs[key].is_alive():continue
  var packet=jobs[key].wait_to_finish()
  jobs.erase(key)
  if not packet:continue
  match key:
   "models":
    if room and hall.preparing and not hall.apron:mesh_packets=packet
   "field":
    if room and hall.preparing:hall.field_images=packet
   "roof":RoofShell.templates.merge(packet)

func _notification(what):
 if what==NOTIFICATION_PREDELETE:
  for job in jobs.values():job.wait_to_finish()


func forget():
 if room:
  if not hall.carts.get_parent():hall.add_child(hall.carts)
  room.queue_free()
 clear_refs()

func clear_refs():
 mesh_packets.clear()
 room=null
 hall=null
 cart_builder=null
 rail=null
 people=[]
 tasks.clear()
 next=0
 panels=0
 deadline=0

# The F3 shortcut may enter AIR before the first metro ride. Stage the
# normal station dependencies individually, using their original caches.
const STATION_MAPS=[
 "railart.png","railprops.png","flow.png","finish.png","granite_tile_diff.jpg",
 "crust.jpg","crust_n.jpg","marble_01_diff.jpg","concourse_l.jpg","concourse_r.png",
 "carriage_l.jpg","carriage_r.png","concrete_wall_003_diff.jpg","rackmark.png",
 "metrostrip.png","metropulse.png","pierwear.png","granite_tile_03_nor_gl.jpg",
 "granite_tile_03_arm.jpg","wood_floor_diff.jpg","granite_tile_03_diff.jpg",
 "wood_table_diff.jpg","plaster_grey_04_diff.jpg"]
const Cast=preload("res://scripts/human.gd")
static func cache_actor(key):
 if not Cast.cast_library.has(key):
  Cast.cast_library[key]=load("res://people/"+key+".glb")

func begin(e):
 prepare_templates(e.b)
 room=Node3D.new()
 room.set_meta("airport_preload",true)
 room.position=e.ORIGIN
 room.visible=false
 room.process_mode=Node.PROCESS_MODE_DISABLED
 e.add_child(room)
 hall=Terminal.new()
 hall.preparing=true
 room.add_child(hall)
 var startup=[]
 if e.ride_id!=0 and not Engine.has_meta("harbour_irradiance"):
  for file in STATION_MAPS:
   if not e.b.texture_cache.has(file):startup.append(e.b.tex.bind(file))
  startup.append(e.b.room_materials.bind(7))
  startup.append(hall.begin_interior.bind(e))
  for key in ["yan","ho","lin","chi","lei","ming","wan","yat","wai","cho"]:
   if not Cast.cast_library.has(key):startup.append(cache_actor.bind(key))
 else:
  hall.begin_interior(e)
 tasks=hall.build_sections()
 if Buggy.template.is_empty():
  cart_builder=Buggy.new(true)
  var parts=cart_builder.sections()
  for i in parts.size():tasks.insert(i+20,parts[i])
 tasks=startup+tasks
 tasks.append(hall.enqueue_bake.bind(hall))
 # station_start must bind the live player, line, and passengers on arrival.
 # Only the static train meshes can be warmed while the room is dormant.
 if e.ride_id!=0:
  for model in ["stock","railcar","transport","gateleaf0","stockleaf0","gateleaf1","stockleaf1","motorman"]:
   if not e.b.models.has(model):tasks.append(e.b.model.bind(model))

# Build only during the train ride to AIR. Bind the destination's private
# passengers and bodies for one synchronous slice. The active railcar,
# station choice, direction and camera are restored before returning.
func step(e):
 var m=e.metro
 var id=int(m.codes.AIR)
 var saved=[e.stop,e.room,e.occupants,e.station_panels,m.service,m.exit_number,e.g.cam.far]
 e.stop=id
 e.room=room
 e.occupants=people
 e.station_panels=panels
 m.service=int(m.stops[id].lines[0])
 m.exit_number=m.gate_id(id)
 tasks[next].call()
 next+=1
 if not hall.subtasks.is_empty():
  # Insert after the current task. Some counts depend on the actual number
  # of material buckets and cannot be known until the wing is furnished.
  for i in hall.subtasks.size():tasks.insert(next+i,hall.subtasks[i])
  hall.subtasks.clear()
 panels=e.station_panels
 e.stop=saved[0]
 e.room=saved[1]
 e.occupants=saved[2]
 e.station_panels=saved[3]
 m.service=saved[4]
 m.exit_number=saved[5]
 e.g.cam.far=saved[6]
 if next==tasks.size():
  hall.preparing=false

func advance(e,budget_us=6500):
 var end=Time.get_ticks_usec()+budget_us
 poll_templates()
 while next<tasks.size():
  step(e)
  if Time.get_ticks_usec()>=end:break

func frame(e):
 if not jobs.is_empty():poll_templates()
 var g=e.g
 var m=e.metro
 var inbound=e.ride_id==0 and e.destination==int(m.codes.AIR)
 if inbound:
  if not room:begin(e)
  if next<tasks.size():
   # Keep the first shell steps separate while the train itself loads.
   if next<20:step(e)
   else:advance(e)
   return
 elif room:
  if deadline==0 or Time.get_ticks_msec()>deadline or e.current>=0 or g.player.position.distance_squared_to(AIRFIELD)>2200.*2200.:
   forget()
 if field and (g.city.visible or e.city.airport or (e.ride_id!=0 and e.current!=7)):
  field.queue_free()
  field=null
  assembly.clear()
 var station=e.destination if e.ride_id==0 else e.stop if e.current==7 and e.ride_id<0 and g.city.visible==false else -1
 if station<0 or not m.valid(station):return
 if station==int(m.codes.AIR):
  if not inbound and (not is_instance_valid(e.interior) or e.interior.trip.active or not e.interior.kai_service.is_empty()):return
 if station==int(m.codes.AIR) or station==int(m.codes.AWE):
  if model_index<EXTERIOR.size() or not e.city.airport:
   exterior_step(e)
   return
 var gate=m.exit_number if e.ride_id<0 and m.exit_number>=0 else m.gate_id(station)
 var p=m.arrival_point(gate)
 var region=e.city.region
 if region.enabled and (region.centre!=Vector2i(floori(p.x/256.),floori(p.z/256.)) or (not region.queue.is_empty() and region.queue.back()[0]<=1540.)):
  region.refresh(e.city,p,false)

# Used by both rail arrivals and cold F3 jumps. A hidden exterior can
# be assembled in advance while the existing player remains untouched.
func exterior_step(e):
 if model_index<EXTERIOR.size():
  e.b.model(EXTERIOR[model_index])
  model_index+=1
  return
 if not e.city.airport:
  if not field:
   field=preload("res://scripts/flights.gd").new()
   field.process_mode=Node.PROCESS_MODE_DISABLED
   field.visible=false
   e.city.surface_root.add_child(field)
   assembly=field.assembly(e.b,false,true)
  elif not assembly.is_empty():
   assembly.pop_front().call()
  else:
   var pieces=field.ground_routes.chunks
   pieces.pop_front().call()
   if pieces.is_empty():
    field.process_mode=Node.PROCESS_MODE_INHERIT
    e.city.airport=field
    field=null
  return

const AIRFIELD=preload("res://scripts/flights.gd").WORLD
func hold(e):
 if not is_instance_valid(e.interior) or not e.interior is Terminal:return
 var t=e.interior
 if not t.kai_service.is_empty() or not t.apron or not e.rail or t.trip.active:return
 if room:forget()
 room=e.room
 hall=t
 rail=e.rail
 people=e.occupants
 e.occupants=[]
 panels=e.station_panels
 deadline=Time.get_ticks_msec()+KEEP_MS
 room.visible=false
 room.process_mode=Node.PROCESS_MODE_DISABLED
 if hall.mirror_pass:hall.mirror_pass.render_target_update_mode=SubViewport.UPDATE_DISABLED
 hall.public_hall.reset_bus()
 hall.stands.close(hall)
 e.room=null

func activate(e):
 if not room:return false
 while next<tasks.size():step(e)
 e.room.queue_free()
 if room.has_meta("airport_preload"):room.remove_meta("airport_preload")
 e.room=room
 e.interior=hall
 e.occupants=people
 e.station_panels=panels
 e.rail=rail
 if not rail:
  e.rail=preload("res://scripts/railway.gd").new()
  room.add_child(e.rail)
  e.rail.station_start(e,e.stop)
 else:
  rail.time=.0
  rail.partner.time=12.914
  rail.assign_line(e,e.metro.service)
  rail.update_station(.0)
 room.process_mode=Node.PROCESS_MODE_INHERIT
 room.visible=true
 hall.new_visit()
 clear_refs()
 return true

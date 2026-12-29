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

func forget():
 if room:
  if not hall.carts.get_parent():hall.add_child(hall.carts)
  room.queue_free()
 clear_refs()

func clear_refs():
 room=null
 hall=null
 rail=null
 people=[]
 tasks.clear()
 next=0
 panels=0
 deadline=0

func begin(e):
 room=Node3D.new()
 room.position=e.ORIGIN
 room.visible=false
 room.process_mode=Node.PROCESS_MODE_DISABLED
 e.add_child(room)
 hall=Terminal.new()
 hall.preparing=true
 room.add_child(hall)
 hall.begin_interior(e)
 tasks=hall.build_sections()
 tasks.append(hall.finish_interior)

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

func frame(e):
 var g=e.g
 var m=e.metro
 var inbound=e.ride_id==0 and e.destination==int(m.codes.AIR)
 if inbound:
  if not room:begin(e)
  if next<tasks.size():
   step(e)
   return
 elif room:
  if deadline==0 or Time.get_ticks_msec()>deadline or e.current>=0 or g.player.position.distance_squared_to(AIRFIELD)>2200.*2200.:
   forget()
 if field and (g.city.visible or e.city.airport or (e.ride_id!=0 and e.current!=7)):
  field.queue_free()
  field=null
 var station=e.destination if e.ride_id==0 else e.stop if e.current==7 and e.ride_id<0 and g.city.visible==false else -1
 if station<0 or not m.valid(station):return
 if station==int(m.codes.AIR):
  if not inbound and (not is_instance_valid(e.interior) or e.interior.trip.active or not e.interior.kai_service.is_empty()):return
 if station==int(m.codes.AIR) or station==int(m.codes.AWE):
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
    field.assemble(e.b,false,true)
   else:
    var pieces=field.ground_routes.chunks
    pieces.pop_front().call()
    if pieces.is_empty():
     field.process_mode=Node.PROCESS_MODE_INHERIT
     e.city.airport=field
     field=null
   return
 var gate=m.exit_number if e.ride_id<0 and m.exit_number>=0 else m.gate_id(station)
 var p=m.arrival_point(gate)
 var region=e.city.region
 if region.enabled and (region.centre!=Vector2i(floori(p.x/256.),floori(p.z/256.)) or (not region.queue.is_empty() and region.queue.back()[0]<=1540.)):
  region.refresh(e.city,p,false)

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

extends RefCounted
# Persistent IDs 16 to 25 continue to represent ferries and tunnel pairs.
# The station centre is used for geographic lines. A separately surveyed
# gate controls street entry, collision, facing, and the return location.
var city
var prints={}
var collars={}
var decks={}
var arriving_line=-1
var arriving_term=-1
var stops=[]
var lines=[]
var codes={}
var doors=[]
var paths={}
var grids={}
var stair_grids={}
var walks={}
var primary=-1
var arrival=false
var via_walk=false
var exit_number=-1
var focus=0
var service=0
var selected=-1
var target=-1
var legs=[]
# Only explicit choices persist between interchanges. Automatic suggestions
# are derived from the current pin and never overwrite a manually chosen exit.
var booked_gate=-1
var cached_pin=Vector2.INF
var cached_gate=-1
var waiting=false
var wait_left=0.
var visited={}
var recent=[]
var trip_cache={}
var next_line=0
var link_back=-1
var west_link=false
const RADIUS=24.
const WHEEL=999

func valid(id:int)->bool:
 return id>=0 and id<stops.size() and not stops[id].is_empty()
func where(id:int):
 var v=stops[id].xy
 return Vector2(v[0],v[1])
func coord(id:int):
 var el=doors[id]
 return Vector2(el.x,el.z)
func gate_id(id:int):
 return int(stops[id].gates.front())
func grid(v:Vector2):
 return Vector2i((v/RADIUS).floor())
func setup(c):
 city=c
 collars=c.library.json_file("res://world/collars.hkd")
 prints=c.library.json_file("res://world/prints.hkd")
 decks=c.library.json_file("res://world/metro_levels.hkd")
 for station_decks in decks.values():
  for pair in station_decks:
   for record0 in pair:
    for idx in 3:record0[idx]=int(record0[idx])
    for idx in record0[3].size():record0[3][idx]=int(record0[3][idx])
 var data=c.library.json_file("res://world/railplan.hkd")
 doors=data.portals
 stops=data.stations
 lines=data.lines
 for entry in lines:
  for i in entry.items.size():entry.items[i]=int(entry.items[i])
 for station in stops:
  if station.is_empty():continue
  for i in station.gates.size():station.gates[i]=int(station.gates[i])
  for i in station.lines.size():station.lines[i]=int(station.lines[i])
 codes=data.by_code
 var kat=stops[int(codes.KAT)]
 kat.cn="启德机场"
 kat.zh="啟德機場"
 kat.en="Kai Tak Airport"
 for idx in kat.gates:
  var gate=doors[idx]
  var axis=preload("res://scripts/hkia_t1/kai_tak.gd").R
  var p=preload("res://scripts/hkia_t1/kai_tak.gd").at(180. if gate.ref=="C" else 220.,0.,-699.)
  gate.x=p.x
  gate.z=p.z
  gate.s=1.
  gate.yaw=atan2(axis.x,axis.z)
  gate.spawn=[p.x+axis.x*4.64,p.z+axis.z*4.64]
  gate.label="啟德機場   Kai Tak Airport"
  collars.erase(str(idx))
 kat.xy=[doors[kat.gates[0]].x,doors[kat.gates[0]].z]
 kat.exits=[]
 for idx in kat.gates:
  var gate=doors[idx]
  kat.exits.append([gate.ref,gate.x,gate.z,gate.label,gate.node])
 # Kowloon E4 on the Elements side of Nga Cheung Road. Move the module,
 # walk-up axis and exit together, before indexing any spatial cells.
 var kow=gate_id(int(codes.KOW))
 var street=doors[kow]
 street.x=-964.6852
 street.z=-1131.1971
 street.yaw=-1.9426
 street.s=1.
 street.spawn=[street.x+sin(street.yaw)*4.6,street.z+cos(street.yaw)*4.6]
 # The old filler skirt was measured against the internal podium wall.
 collars.erase(str(kow))
 for link in data.walks:
  walks[int(link[0])]=int(link[1])
  walks[int(link[1])]=int(link[0])
 for i in stops.size():
  if not valid(i):continue
  var portal=doors[gate_id(i)]
  var row=[32+i,portal.x,portal.z,portal.yaw,portal.spawn[0],portal.spawn[1],0]
  if i<c.stops.size():c.stops[i]=row
  else:c.stops.append(row)
 for i in doors.size():
  var r=doors[i]
  var cell=grid(Vector2(r.x,r.z))
  if not grids.has(cell):grids[cell]=[]
  grids[cell].append(i)
  r.axis=Vector2(sin(r.yaw),cos(r.yaw))
  var info=stops[int(r.mid)]
  r.design=style_for(info,r.ref)
  r.stair=(.421 if r.design=="metal" else .323 if r.design in ["subway","marble"] else .0)
  r.width=1.248 if r.design=="metal" else 1.97
  if r.design=="marble":r.width=1.224
  if info.code=="KWT" and r.ref=="A1":r.width=5.814
  if r.stair>0.:
   for dx in [-1,0,1]:
    for dz in [-1,0,1]:
     var chunk=cell+Vector2i(dx,dz)
     if not stair_grids.has(chunk):stair_grids[chunk]=[]
     stair_grids[chunk].append(i)
func deploy():
 for entries in city.zones.values():
  for code in entries.keys():
   if code.begins_with("station"):entries.erase(code)
 for i in doors.size():
  var door=doors[i]
  var cell=city.key(city.cell(door.x,door.z))
  if not city.zones.has(cell):city.zones[cell]={}
  var group=city.zones[cell]
  if not group.has("subway"):group.subway=[]
  group.subway.append([door.x,door.z,door.yaw,door.s,1.,door.s,i])
func near(p:Vector2,heading=Vector2.ZERO):
 var cell=grid(p)
 var fallback=-1
 var score=47.846
 for dx in [-1,0,1]:
  for dz in [-1,0,1]:
   for i in grids.get(cell+Vector2i(dx,dz),[]):
    var gate=doors[i]
    var gap=p-Vector2(gate.x,gate.z)
    var d=gap.length_squared()
    if d>=score:continue
    var axis:Vector2=gate.axis
    if heading!=Vector2.ZERO:
     if heading.dot(axis)>-.38 or absf(gap.cross(axis))>gate.width*gate.s:continue
     var depth=gap.dot(axis)
     if depth<-.642 or depth>.86*gate.s:continue
    fallback=i
    score=d
 return fallback
func style_for(info,ref0):
 var key=info.code
 if key=="TST" and ref0 in ["E","B1"]:return "metal"
 if key=="ETS" and ref0=="L3":return "subway"
 if key=="ADM" and ref0=="C2":return "marble"
 if info.type=="elevated" or info.type=="airport":return "open"
 if info.type in ["mosaic","hub"] and key not in ["CEN","KWT","WAC","MOK","SWH"]:return "metal"
 return "subway"
func outdoor_tread(x:float,z:float)->float:
 var v=Vector2(x,z)
 var cell=grid(v)
 if not stair_grids.has(cell):return .0
 for idx in stair_grids[cell]:
  var d=doors[idx]
  var q=(v-Vector2(d.x,d.z))/d.s
  var u=q.dot(d.axis)
  if u>2.301 or u<-.391 or absf(q.cross(d.axis))>d.width+.088:continue
  return d.stair*smoothstep(.0,1.,(2.39-u)/1.028)
 return .0
func arrival_point(index:int):
 var hole=doors[index]
 var q=hole.spawn
 return city.grounded(q[0],q[1])
func sight(index:int):
 return wrapf(float(doors[index].yaw)+PI,-PI,PI)
func opener(e,index:int):
 var row=doors[index]
 var id=int(row.mid)
 primary=index
 exit_number=index
 arrival=false
 via_walk=false
 link_back=-1
 west_link=false
 clear_path()
 e.stop=id
 service=int(stops[id].lines[0])
 focus=service
 e.door=null
 e.enter(7,e.STOP_NAMES[id]+"站")
 e.back_position=arrival_point(index)
 e.back_yaw=sight(index)
 e.back_pitch=-.071
 visited[id]=true
 e.last_visited[str(-98000-id)]=true
func nearest_gate(pin:Vector2)->int:
 if not pin.is_finite():return -1
 var best=INF
 var result=-1
 for i in doors.size():
  var spawn=doors[i].spawn
  var score=pin.distance_squared_to(Vector2(spawn[0],spawn[1]))
  if score<best:
   best=score
   result=i
 return result

func marked_gate(g)->int:
 var pin:Vector2=g.point_way
 if not pin.is_finite() or g.taxi.stage!=0:return -1
 if pin!=cached_pin:
  cached_pin=pin
  cached_gate=nearest_gate(pin)
  if cached_gate>=0:
   var spawn=doors[cached_gate].spawn
   if pin.distance_to(Vector2(spawn[0],spawn[1]))>550.:cached_gate=-1
 return cached_gate

func suggested_gate(g,id:int)->int:
 if booked_gate>=0 and target==id and booked_gate in stops[id].gates:return booked_gate
 var gate=marked_gate(g)
 if gate>=0 and int(doors[gate].mid)==id:return gate
 return gate_id(id)

func clear_path():
 booked_gate=-1
 waiting=false
 legs=[]
 target=-1
 selected=-1
func plans(id:int):
 if paths.is_empty():paths=city.library.json_file("res://world/journeys.hkd")
 return paths[str(id)]
func find(source:int,to:int):
 if to==source:return []
 return plans(source).get(str(to),[])
func line_data(idx:int):
 if idx==10:return {"cn":"步行换乘","en":"Walk","zh":"行人通道","color":"d3b880"}
 return lines[idx]
func on_line(id:int,idx:int):
 return idx>=0 and idx<lines.size() and int(id) in lines[idx].items
func record(id:int):
 recent.erase(id)
 recent.push_front(id)
 if recent.size()>7:recent.pop_back()
func show(e):
 if e.current!=7 or e.ride_id>=0 or not is_instance_valid(e.interior) or e.g.boarding.busy:return
 if e.interior.has_method("goal_station") and not e.interior.kai_service.is_empty():return
 waiting=false
 var id=e.stop
 var marker=marked_gate(e.g)
 if target>=0:
  selected=target
  if not on_line(selected,focus):focus=int(stops[selected].lines.front())
 elif marker>=0 and int(doors[marker].mid)!=id:
  selected=int(doors[marker].mid)
  if not on_line(selected,focus):focus=int(stops[selected].lines.front())
 elif selected<0 or selected==id or not on_line(selected,focus):
  focus=service
  var group=lines[focus].items
  var loc=group.find(id)
  selected=int(group[loc+1] if loc<group.size()-1 else group[loc-1])
 e.g.hud.journey.plan_begin(self)
 e.g.open_panel("rail")
 e.g.hud.choice=selected
func pick(e,to:int,gate:int=-1):
 if not valid(to) or e.ride_id>=0 or e.current!=7 or e.g.boarding.busy or not is_instance_valid(e.interior):return
 if e.interior.has_method("goal_station") and not e.interior.kai_service.is_empty():return
 if to==e.stop:
  e.g.close_panel()
  clear_path()
  e.interior.route_mark()
  e.g.notice("已在本站，路线已取消")
  return
 var draft=find(e.stop,to)
 if draft.is_empty():
  e.g.close_panel()
  e.g.notice("暂无可用行程，按 M 重新选择")
  return
 booked_gate=gate if gate in stops[to].gates else (booked_gate if to==target else -1)
 legs=draft.duplicate(true)
 target=to
 selected=to
 waiting=false
 record(to)
 e.g.close_panel()
 prepare(e,true)
func prepare(e,pressed=false):
 if legs.is_empty():return
 var line=int(legs[0][0])
 var next=int(legs[0][1].back())
 focus=service if line==10 else line
 if line==10 and is_instance_valid(e.interior):e.interior.route_mark()
 if line!=10:
  service=line
  if e.rail:
   e.rail.assign_line(e,line)
  if is_instance_valid(e.interior):
   e.interior.route_mark()
   if pressed and e.interior.at_platform():
    board(e)
    return
 if line==10:
  e.g.notice("大堂右侧通道    →    "+stops[next].cn+"站   ·   步行换乘",4.1)
  return
 var platform=platform_no(e.stop,line,toward())
 var route=line_data(line).cn+" 往"+stops[toward()].cn
 if platform!="":route+="    "+platform+"号月台"
 var next_step="在"+stops[next].cn+("换乘" if legs.size()>1 else "下车")
 if e.interior.different_island():route="乘升降机    ·    "+route
 e.g.notice(route+"    ·    %d站后"%[legs[0][1].size()-1]+next_step,4.9)
func walk_next():
 return not legs.is_empty() and int(legs[0][0])==10
func destination():
 if legs.is_empty():return -1
 return int(legs[0][1].back())
func toward():
 if legs.is_empty() or walk_next():return -1
 return int(legs[0][2] if legs[0].size()>2 else legs[0][1][-1])
# Pairing and ordering matter on a cross-platform interchange.
# Left and right are always relative to a passenger leaving the concourse.
func deck_at(id:int,idx:int,terminal=-1,arrival0=false)->int:
 var sequence=decks[stops[id].code]
 var best=-1
 for i in sequence.size():
  var pair=sequence[i]
  for record0 in pair:
   if int(record0[0])!=idx:continue
   if terminal>=0 and terminal in record0[3]:return i
   if arrival0 and (record0[4]=="END" or terminal>=0 and terminal==id):return i
   if best<0 and record0[4]!="END":best=i
 return maxi(best,0)
func platform_pair(id:int,idx:int,terminal=-1)->Array:
 return decks[stops[id].code][deck_at(id,idx,terminal)]
func platform_no(k:int,idx:int,terminus:int)->String:
 if terminus<0:return ""
 var choices=[]
 for desc in platform_pair(k,idx,terminus):
  if desc[0]==idx and terminus in desc[3]:choices.append(str(desc[2]))
 return " / ".join(choices)

func action(e):
 if legs.is_empty() or walk_next():show(e)
 else:board(e)
func board(e):
 if legs.is_empty() or walk_next() or e.ride_id>=0 or e.g.boarding.busy:return
 if not is_instance_valid(e.interior) or e.interior.moving_lift() or not e.interior.at_platform():return
 if e.interior.different_island():
  e.interior.take_lift()
  return
 var train=e.interior.chosen_rail()
 if not is_instance_valid(train):
  waiting=false
  e.g.notice("列车未就绪，按 M 重新选择")
  return
 if train.opened<.76:
  if waiting:return
  waiting=true
  wait_left=train.CYCLE+1.
  e.g.notice("列车到站开门后自动上车    ·    Q  取消",3.6)
  return
 depart(e)
func depart(e):
 var id=destination()
 if id<0 or id==e.stop:return
 waiting=false
 if not e.g.boarding.busy:e.g.boarding.metro(e.g,true,id)
func station_tick(e,dt:float):
 if not waiting:return
 if not is_instance_valid(e.interior) or not e.interior.at_platform() or e.interior.moving_lift() or e.interior.different_island() or legs.is_empty():
  waiting=false
  return
 wait_left-=dt
 var train=e.interior.chosen_rail()
 if not is_instance_valid(train) or wait_left<=0.:
  waiting=false
  e.g.notice("候车已取消，按 E 重试或按 M 改路线")
 elif train.opened>.88:depart(e)
func same_stop(e,id):
 return id>=0 and e.current==7 and e.stop==id

func reach(e,id:int,on_foot=false):
 var g=e.g
 var previous=e.stop
 arriving_line=service if not on_foot else -1
 arriving_term=toward() if not on_foot else -1
 var continued=not legs.is_empty() and destination()==id
 if continued:legs.pop_front()
 else:clear_path()
 var exit_id=suggested_gate(g,id) if continued and legs.is_empty() else gate_id(id)
 primary=exit_id
 exit_number=exit_id
 arrival=not on_foot
 via_walk=on_foot
 link_back=previous if on_foot else -1
 west_link=false
 waiting=false
 if not on_line(id,service):service=int(stops[id].lines[0])
 if not legs.is_empty() and not walk_next():service=int(legs.front()[0])
 focus=service
 e.leave(false)
 # While underground there is no need to synchronously build two blocks
 # of traffic, street props and collision around every transfer.
 g.player.position=arrival_point(exit_id)
 g.yaw=sight(exit_id)
 g.cars.impacts.clear_player()
 e.poi=-1
 e.door=null
 e.stop=id
 e.enter(7,e.STOP_NAMES[id]+"站")
 e.back_position=arrival_point(exit_id)
 e.back_yaw=sight(exit_id)
 visited[id]=true
 if not on_foot:
  e.rail.time=10.87
  e.rail.update_station(.0)
 g.avatar.visible=not g.first
 g.shadow.visible=not g.first
 g.player.reset_physics_interpolation()
 g.camera_reset=true
 g.update_camera(.0)
 if not on_foot and e.current==7 and is_instance_valid(e.rail):g.boarding.metro(g,false)
 if not legs.is_empty():prepare(e)
 else:
  clear_path()
  var door=doors[exit_id]
  var note=door.ref+" 出口   "+str(door.label)
  if stops[id].gates.size()>1:note+="    ·    F 换出口"
  g.notice("抵达 "+e.STOP_NAMES[id]+"站    ·    "+note+"    ·    Q 出站",4.8)
func surface(e):
 var id=exit_number
 if id<0 or int(doors[id].mid)!=e.stop:id=gate_id(e.stop)
 e.back_position=arrival_point(id)
 e.back_yaw=sight(id)
 e.back_pitch=-.072
 clear_path()
 var pos=e.back_position
 var view=e.back_yaw
 var first=e.g.first
 e.leave(false)
 e.g.warp(pos.x,pos.z,view,false,true)
 e.g.first=first
 e.g.avatar.visible=not first
 e.g.shadow.visible=not first
 e.g.pitch=-.072
 e.g.player.reset_physics_interpolation()
 e.until_clear=true
 e.return_lock=.972
 e.g.notice(e.STOP_NAMES[e.stop]+"站    ·    "+doors[id].ref+" 出口")
func from_west(e,code:String):
 var g=e.g
 var id=int(codes[code])
 var gate=gate_id(id)
 if gate<0:return
 e.leave(false)
 var pos=arrival_point(gate)
 g.warp(pos.x,pos.z,sight(gate),false)
 primary=gate
 exit_number=gate
 arrival=false
 via_walk=false
 west_link=true
 link_back=-1
 clear_path()
 e.stop=id
 service=int(stops[id].lines.front())
 focus=service
 e.poi=-1
 e.door=null
 e.enter(7,e.STOP_NAMES[id]+"站")
 e.back_position=pos
 e.back_yaw=sight(gate)
 e.back_pitch=-.067
 visited[id]=true
 g.notice("沿连廊进入 "+stops[id].cn+"站大堂",2.799)
func to_west(e):
 var c=e.city
 var g=e.g
 var id=623740603
 if not c.accessible.has(id):return
 var from=e.stop
 e.leave(false)
 var gate=c.fronts[id]
 var offset=Basis(Vector3.UP,gate[3])*Vector3(.0,.0,4.37)
 g.warp(gate[1]+offset.x,gate[2]+offset.z,gate[3],false)
 e.poi=-1
 e.door=c.accessible[id]
 e.name_door()
 e.enter(1,e.show_door)
 e.back_yaw=wrapf(gate[3]+PI,-PI,PI)
 g.notice("抵达香港西九龙站   ·   从 "+stops[from].cn+" 经连廊到达",3.166)

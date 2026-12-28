extends RefCounted
# Street-level pedestrian network. Each directed CSR link was checked
# against the road, rail, building, parking and street furniture geometry.
const BIN=24.
const Clearance=preload("res://scripts/walk_clearance.gd")
var point:PackedVector2Array
var offsets:PackedInt32Array
var neighbors:PackedInt32Array
var sector:PackedInt32Array
var ranges={}
var city
var retired=[]
var rest_time=.0
var spawned=0
var wandering=0
var finished=0
var turns=0
var crossed=0

func setup(d):
 city=d
 var data=FileAccess.get_file_as_bytes("res://world/footgraph.hkd")
 var raw=data.slice(4).decompress(data.decode_u32(0),FileAccess.COMPRESSION_DEFLATE)
 assert(raw.slice(0,4).get_string_from_ascii()=="FW01")
 var count=raw.decode_u32(4)
 var joins=raw.decode_u32(8)
 var areas=raw.decode_u32(12)
 var off=16
 point=raw.slice(off,off+count*8).to_vector2_array()
 off+=count*8
 offsets=raw.slice(off,off+(count+1)*4).to_int32_array()
 off+=(count+1)*4
 neighbors=raw.slice(off,off+joins*4).to_int32_array()
 off+=joins*4
 for i in areas:
  ranges[raw.decode_u32(off)]=Vector2i(raw.decode_u32(off+4),raw.decode_u32(off+8))
  off+=12
 sector=raw.slice(off).to_int32_array()
 assert(point.size()==count and sector.size()==count and offsets[-1]==neighbors.size())

 for id in Clearance.MOVES:
  var fix:Vector4=Clearance.MOVES[id]
  if id<point.size() and point[id].distance_squared_to(Vector2(fix.x,fix.y))<.000001:
   point[id]=Vector2(fix.z,fix.w)
 reconcile()

# At the edge of the inner road survey, a few outer pavement links run
# through older city blocks. Reconcile those bins with the live street
# height and footprints once. Keep the CSR and the sector IDs intact.
# Rects are in 24 m bins from the FW01/grounded_shells overlap audit.
const SEAMS=[
 Rect2i(-153,-203,1,1),Rect2i(-144,-196,3,5),Rect2i(-138,-199,1,2),
 Rect2i(-133,-194,1,1),Rect2i(-122,-192,3,1),Rect2i(-64,-197,1,1),
 Rect2i(-60,-193,1,1),Rect2i(-11,-197,3,3),Rect2i(7,-195,2,2),
 Rect2i(10,-199,2,1),Rect2i(16,-200,7,8),Rect2i(33,-193,1,1),
 Rect2i(69,-205,2,2),Rect2i(73,-201,6,5),Rect2i(83,-197,2,2),
 Rect2i(96,-202,1,2),Rect2i(119,-201,6,7),Rect2i(138,-197,2,2),
 Rect2i(148,-201,1,1),Rect2i(151,-193,2,2),Rect2i(156,-196,3,5),
 Rect2i(342,-57,4,8),Rect2i(-37,135,1,2),Rect2i(269,143,1,1),
 Rect2i(273,143,2,2),Rect2i(285,136,6,9),Rect2i(303,133,1,2),
 Rect2i(336,138,1,1),Rect2i(337,134,5,5)]
var blocked={}
var blocked_link={}

func reconcile():
 blocked.clear()
 blocked_link.clear()
 for pair in Clearance.PINCHES:
  if pair.y>=point.size():continue
  for id in [pair.x,pair.y]:
   for j in range(offsets[id],offsets[id+1]):
    if neighbors[j]==pair.x+pair.y-id:blocked_link[j]=true
 # These three ground-level facades are in walls.hkd but missing
 # from grounded_shells. Do not close the street under raised decks.
 var extra=[]
 for tile in ["4,-26","16,-27","38,18"]:
  for b in city.buildings.get(tile,{}).get("b",[]):
   if int(b[5]) not in [186786771,263472368,247200862]:continue
   var poly=PackedVector2Array()
   var bounds=Rect2(Vector2(b[6][0],b[6][1]),Vector2.ZERO)
   for j in range(0,b[6].size(),2):
    var p=Vector2(b[6][j],b[6][j+1])
    poly.append(p)
    bounds=bounds.expand(p)
   extra.append([bounds,poly,b[2]])
 var candidates={}
 for pair in Clearance.PINCHES:
  for id in [pair.x,pair.y]:
   if id<point.size():candidates[id]=city.grounded(point[id].x,point[id].y)
 for rect in SEAMS:
  for z in range(rect.position.y,rect.end.y):
   for x in range(rect.position.x,rect.end.x):
    var span:Vector2i=ranges.get(2048+x+(2048+z)*4096,Vector2i.ZERO)
    for i in range(span.x,span.x+span.y):
     var n=sector[i]
     var p=point[n]
     var at=city.grounded(p.x,p.y)
     candidates[n]=at
     if city.in_shell(at):
      blocked[n]=true
      continue
     for f in extra:
      if at.y<f[2] and f[0].has_point(p) and Geometry2D.is_point_in_polygon(p,f[1]):
       blocked[n]=true
       break
 # A concave corner may clip a link even if both ends are free.
 # The graph stores both directions. Test the interior once per pair.
 for n in candidates:
  if blocked.has(n):continue
  var a:Vector3=candidates[n]
  for j in range(offsets[n],offsets[n+1]):
   var k=neighbors[j]
   if k<=n or not candidates.has(k) or blocked.has(k):continue
   var b:Vector3=candidates[k]
   if city.in_shell(a.lerp(b,.5)) or city.in_shell(a.lerp(b,.25)) or city.in_shell(a.lerp(b,.75)):
    blocked_link[j]=true
    for r in range(offsets[k],offsets[k+1]):
     if neighbors[r]==n:blocked_link[r]=true
 # Never snap a player or start an NPC on an isolated point.
 for n in candidates:
  if blocked.has(n):continue
  var open=false
  for j in range(offsets[n],offsets[n+1]):
   if blocked.has(neighbors[j]) or blocked_link.has(j):continue
   open=true
   break
  if not open:blocked[n]=true

func cell(p:Vector2)->int:
 return 2048+floori(p.x/BIN)+(2048+floori(p.y/BIN))*4096

func nearest(p:Vector2,radius:float,avoid=-1,allow_detour=false)->int:
 var base=cell(p)
 var best=radius*radius
 var node=-1
 var obstructed=false
 var reach=ceili(radius/BIN)
 for z in range(-reach*4096,(reach+1)*4096,4096):
  for dx in range(-reach,reach+1):
   var span:Vector2i=ranges.get(base+z+dx,Vector2i.ZERO)
   for i in range(span.x,span.x+span.y):
    var n=sector[i]
    if n==avoid:continue
    var dist=point[n].distance_squared_to(p)
    if dist<best:
     if blocked.has(n):
      obstructed=true
      continue
     best=dist
     node=n
 # Only extend map endpoints rejected at a real shell. Never widen
 # a station/shop connection or NPC recovery across the street.
 if node<0 and allow_detour and obstructed:return nearest(p,2.5*BIN,avoid)
 return node

func pick(p:Vector3,first:bool,near:bool)->int:
 var base=Vector2(p.x,p.z)
 var close=5.3 if first else 22.4
 var far=(33. if first else 49.) if near else (59. if first else 78.)
 var phi=randf_range(.0,TAU)
 for j in 9:
  var center=base+Vector2.from_angle(phi+j*2.39996)*randf_range(close+3.,far)
  var span:Vector2i=ranges.get(cell(center),Vector2i.ZERO)
  if not span.y:continue
  var id=sector[randi_range(span.x,span.x+span.y-1)]
  if blocked.has(id):continue
  var dist=point[id].distance_to(base)
  if dist>=close and dist<=far:return id
 return -1

func lane(start:int,direction:Vector2,avoid=-1,limit=126.):
 # Grow a self-avoiding route with one consistent destination bearing.
 # Prefer straight, open paths. A quiet dead end becomes a destination.
 var p=PackedVector3Array()
 var chosen={}
 var node=start
 var distance=.0
 var goal=direction.rotated(randf_range(-.63,.63))
 var previous=direction
 if avoid>=0:chosen[avoid]=true
 for j in 51:
  var pos=point[node]
  chosen[node]=true
  p.append(city.grounded(pos.x,pos.y))
  if distance>=limit:break
  var next=-1
  var best=-INF
  for i in range(offsets[node],offsets[node+1]):
   var k=neighbors[i]
   if chosen.has(k) or blocked.has(k) or blocked_link.has(i):continue
   var diff=point[k]-pos
   var along=diff.normalized()
   var head=previous.dot(along)
   if j>0 and head<-.423:continue
   var routes=offsets[k+1]-offsets[k]
   var score=1.61*head+.66*goal.dot(along)+.058*minf(diff.length(),4.2)+.109*minf(routes,4)+randf_range(.0,.238)
   if routes==1 and distance<52.:score-=2.1
   if score>best:
    best=score
    next=k
  if next<0:break
  previous=(point[next]-pos).normalized()
  distance+=point[next].distance_to(pos)
  node=next
 return [p,node,distance]

func route(start:int):
 var dir=Vector2.from_angle(randf()*TAU)
 var plan=lane(start,dir)
 if plan[2]<44.:
  var other=lane(start,-dir)
  if other[2]>plan[2]:plan=other
 if plan[2]<16.1:return []
 return plan

func finish(w,host,player_pos:Vector3):
 if w.get("into_shop",false):
  # Pause at the window and retrace the validated approach to the pavement.
  w.erase("into_shop")
  w.path.reverse()
  w.i=1
  w.s=1
  w.destination=-1
  w.hold=3.4+fposmod(w.seed*3.1,4.1)
  w.window=true
  return
 if w.get("into_station",false):
  w.i=w.path.size()-1
  w.arrived=true
  w.hold=.59
  retired.append(w)
  finished+=1
  return
 var pos:Vector3=w.body.position
 var prev:Vector3=w.path[clampi(w.i-2,0,w.path.size()-1)]
 var here=Vector2(pos.x,pos.z)
 var head=(here-Vector2(prev.x,prev.z)).normalized()
 var avoid=nearest(Vector2(prev.x,prev.z),1.7)
 var node=w.get("destination",-1)
 var from_cross=w.has("cross_at")
 if from_cross:
  crossed+=1
  w.erase("cross_at")
  w.erase("cross_span")
  w.erase("cross_center")
 if node<0 or point[node].distance_squared_to(here)>2.25:
  node=nearest(here,4.8 if from_cross else 2.61,avoid)
 if node>=0:
  var link=point[node]-here
  var ok=link.length()<.52
  if not ok and link.length()<5. and city.crossings.tramway.refuge_clear(here,point[node]):
   var origin=pos+Vector3.UP*.68
   var probe=PhysicsRayQueryParameters3D.create(origin,origin+Vector3(link.x,0.,link.y),5,[w.body.get_rid()])
   ok=host.get_world_3d().direct_space_state.intersect_ray(probe).is_empty()
  if ok:
   var next=lane(node,head,avoid)
   if next[2]>=11.3:
    var start:Vector3=next[0][1]-pos
    if head.dot(Vector2(start.x,start.z).normalized())>-.48:
     w.path=next[0]
     w.s=1
     w.i=1 if link.length()<.67 else 0
     w.destination=next[1]
     wandering+=1
     return
 # A person has reached an actual endpoint. Give them time to look
 # around. Retire only out of sight, or set off on a new errand.
 w.i=w.path.size()-1
 w.arrived=true
 w.hold=randf_range(3.6,9.1)
 w.dodge=Vector3.ZERO
 finished+=1

func resume(w,host,player_pos:Vector3):
 var v:Vector3=w.body.position-player_pos
 var hidden=host.impacts.observing and (w.body.position-host.impacts.observer).dot(host.impacts.sight)<-.73
 if v.length_squared()>60.*60. or (hidden and v.length_squared()>13.*13.):
  retired.append(w)
  w.hold=.54
  return
 var n=nearest(Vector2(w.body.position.x,w.body.position.z),1.87)
 var plan=[] if n<0 else route(n)
 if not plan.is_empty():
  w.path=plan[0]
  w.destination=plan[1]
  w.i=1
 else:
  w.path.reverse()
  w.destination=-1
  w.i=1
 w.s=1
 w.arrived=false
 w.jam=.0
 w.hold=.21
 turns+=1

func prepare(host):
 if not retired.is_empty():
  for w in retired:
   if is_instance_valid(w.body) and host.impacts.actors.has(w.body.get_instance_id()):host.release_person(w)
  retired.clear()
 # Separate nearby trajectories at a slower cadence than the physics sweep.
 # The sign of the sidestep is consistent for an entire encounter.
 for w in host.people:
  if (w.lane+host.impacts.pose_no)%6!=0:continue
  w.crowd=Vector3.ZERO
  w.room=1.
  if w.hold>.0 or w.arrived or (w.has("cross_at") and w.i==2):continue
  var pos:Vector3=w.body.position
  var dir:Vector3=(w.path[w.i]-pos).slide(Vector3.UP).normalized()
  var side=Vector3(dir.z,.0,-dir.x)
  for other in host.people:
   if other.lane==w.lane:continue
   var diff:Vector3=other.body.position-pos
   if diff.length_squared()>7.29:continue
   var ahead=diff.dot(dir)
   if ahead<.0:continue
   var across=diff.dot(side)
   # Match a neighbour briefly when walking shoulder to shoulder.
   if ahead<.62 and absf(across)>.76 and absf(across)<1.47 and other.hold<=.0 and other.m.basis.z.dot(dir)>.94 and not w.has("cross_at"):
    w.room=minf(w.room,clampf(other.speed/w.speed,.78,1.))
    continue
   if absf(across)>.941:continue
   if other.hold>.0 and other.has("cross_at") and w.has("cross_at") and ahead>.14 and ahead<1.28 and absf(across)<.63:
    w.room=minf(w.room,smoothstep(.74,1.27,ahead))
    continue
   var strength=(1.-smoothstep(.53,2.52,ahead))*(1.-smoothstep(.39,.94,absf(across)))
   var go=other.m.basis.z.dot(dir)
   if go>.5 and ahead>.41 and ahead<1.98 and absf(across)<.512:
    w.room=minf(w.room,lerpf(.52,1.,smoothstep(.59,1.84,ahead)))
   elif other.hold>.0 and ahead<.8:w.room=minf(w.room,.36)
   # Two approaching pedestrians both keep to their left.
   if ahead<.52 and go>.0 and other.lane>w.lane:continue
   var sign_w=1. if absf(across)<.27 else -signf(across)
   w.crowd+=side*sign_w*strength*(.414 if go>.2 else .778)
  w.crowd=w.crowd.limit_length(.65)

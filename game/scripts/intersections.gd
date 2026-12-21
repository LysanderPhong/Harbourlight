extends RefCounted
# Shared timing for the visible lanterns, pedestrian indicators and AI.
# The cycle freezes when the world pauses or an interior is active.
const RATE=34.0
const CELL=36.
var timer=.0
var posts={}
var stop_keys={}
var tramway=preload("res://scripts/tramway.gd").new()
var audible={}
var grid={}
var stream=PackedByteArray()
var index={}
var heads=0
var control_count=0
var lines=0
var built=0
var lamp:ShaderMaterial
func token(p:Vector3)->Vector2i:
 return Vector2i(roundi(p.x*100.),roundi(p.z*100.))
func at(p:Vector3)->float:
 return float(posts.get(token(p),.0))
func district(x:float,z:float)->Vector2i:
 return Vector2i(floori(x/CELL),floori(z/CELL))
func shelter(p:Vector3)->Color:
 return stop_keys.get(token(p),Color(.0,.0,.0,.0))
func load_plan(b):
 var labels=b.json_file("res://world/stoptext.hkd")
 for row in labels:
  var ref=int(row[2])
  stop_keys[Vector2i(roundi(row[0]*100.),roundi(row[1]*100.))]=Color(((ref%9)+.5)/9.,(floorf(ref/9.)+.5)/60.,(row[3]+.5)/16.,(row[4]+.5)/6.)
 var meta=b.json_file("res://world/signals.hkd")
 for a in meta.posts:
  posts[Vector2i(roundi(a[0]*100.),roundi(a[1]*100.))]=float(a[2])
  var p=Vector2(a[0],a[1])
  var id=district(p.x,p.y)
  if not audible.has(id):audible[id]=[]
  audible[id].append([p,float(a[2])])
 control_count=meta.signals.size()
 for a in meta.signals:
  var p=Vector2(a[0],a[1])
  var id=district(p.x,p.y)
  if not grid.has(id):grid[id]=[]
  grid[id].append([p,Vector2(a[2],a[3]),float(a[4])*.5,float(a[5]),int(a[6])])
 heads=posts.size()
 lamp=b.mats.lanterns
 lamp.set_shader_parameter("service_time",timer)
 stream=FileAccess.get_file_as_bytes("res://world/markings.hkd")
 var i=4
 while i<stream.size():
  var k=Vector2i(stream.decode_s16(i),stream.decode_s16(i+2))
  var n=stream.decode_u32(i+4)
  var m=stream.decode_u32(i+8)
  index[k]=Vector3i(i+12,n,m)
  i+=m+12

func roads(k:Vector2i,area,ink:Material,lod:int):
 if not index.has(k):return
 var block:Vector3i=index[k]
 var data=stream.slice(block.x,block.x+block.z).decompress(block.y,FileAccess.COMPRESSION_DEFLATE)
 var v=data.decode_u32(0)
 var n=data.decode_u32(4)
 var pos=data.slice(8,8+12*v).to_vector3_array()
 var uv=data.slice(8+12*v,8+20*v).to_vector2_array()
 var idx=PackedInt32Array()
 idx.resize(n)
 var cursor=8+20*v
 for i in n:idx[i]=data.decode_u16(cursor+i*2)
 var a=[]
 a.resize(Mesh.ARRAY_MAX)
 a[Mesh.ARRAY_VERTEX]=pos
 a[Mesh.ARRAY_TEX_UV]=uv
 a[Mesh.ARRAY_INDEX]=idx
 var geo=ArrayMesh.new()
 geo.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
 geo.surface_set_material(0,ink)
 var node=MeshInstance3D.new()
 node.mesh=geo
 node.name="RoadLegends"
 node.layers=2
 node.visibility_range_end=[92.,147.,204.][lod]
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 area.add_child(node)
 built+=1
 lines+=n/3

func advance(dt:float):
 timer=fposmod(timer+dt,RATE)
 lamp.set_shader_parameter("service_time",timer)
func phase(offset:float)->float:
 var f=timer+offset
 return f-RATE if f>=RATE else f
func green_walk(offset:float)->bool:
 var t=phase(offset)
 return t>=16.82 and t<26.67
func display(offset:float)->int:
 var t=phase(offset)
 if t<13.0:return 0
 if t<15.75:return 1
 if t<32.25:return 2
 return 3

# Direction is in world space. The target is a speed limit at the vehicle
# nose, rechecked at the same cadence as the driver's following distance.
# Keep the crossing clear until the last walker reaches the opposite kerb.
var occupied_crossings={}
func occupancy(people:Array):
 occupied_crossings.clear()
 for w in people:
  if w.has("cross_at") and w.i==2 and not w.arrived:
   var p=w.body.position
   var a=w.path[1]
   var b=w.path[2]
   var progress=(p-a).dot(a.direction_to(b))
   # A walker blocked on the pavement must not hold every lane on red.
   if progress>.94 and progress<a.distance_to(b)-.94 and w.pace>.17:
    occupied_crossings[w.cross_center]=true

func approach(pt:Vector3,direction:Vector3,half:float,speed:float)->float:
 var position=Vector2(pt.x,pt.z)
 var motion=Vector2(direction.x,direction.z)
 var centre=district(pt.x,pt.z)
 var distance=100.
 for x in range(centre.x-1,centre.x+2):
  for z in range(centre.y-1,centre.y+2):
   var cell=Vector2i(x,z)
   if not grid.has(cell):continue
   for row in grid[cell]:
    var shift:Vector2=row[0]-position
    if shift.length_squared()>1169.:continue
    var axis:Vector2=row[1]
    var go=motion.dot(axis)
    if absf(go)<.757:continue
    var mask:int=row[4]
    if (go<.0 and mask==1) or (go>.0 and mask==2):continue
    var lead=shift.dot(axis)*signf(go)
    if lead<.0:continue
    var along=(lead-2.914)/absf(go)-half
    if along<-.42 or along>23. or along>=distance:continue
    var side=axis.cross(shift-motion*lead/absf(go))
    if absf(side)>row[2]+.14:continue
    var color=display(row[3])
    if occupied_crossings.has(row[0]):color=2
    if color==0:continue
    if color==1 and speed>.4 and speed*speed/9.4>along:continue
    distance=along
 if distance>25.:return 40.
 return sqrt(maxf(.0,distance-.54)*6.31)


func blocks_crossing(p:Vector3,angle:float,spec:Array)->bool:
 var cell=district(p.x,p.z)
 var dir=Vector2(sin(angle),cos(angle))
 var at=Vector2(p.x,p.z)
 for x in range(cell.x-1,cell.x+2):
  for y in range(cell.y-1,cell.y+2):
   for row in grid.get(Vector2i(x,y),[]):
    var d=at-row[0]
    var axis=row[1]
    var half=absf(dir.dot(axis))*spec[0]*.5+absf(dir.cross(axis))*spec[1]*.5
    if absf(d.dot(axis))<half+2.86 and absf(d.cross(axis))<row[2]+4.7:return true
 return false

func closest(where:Vector3):
 var pos=Vector2(where.x,where.z)
 var key=district(pos.x,pos.y)
 var best=21.5*21.5
 var found
 for x in range(key.x-1,key.x+2):
  for z in range(key.y-1,key.y+2):
   var id=Vector2i(x,z)
   if not audible.has(id):continue
   for a in audible[id]:
    var ds=pos.distance_squared_to(a[0])
    if ds<best:
     found=a
     best=ds
 return found
func wait_for_green(who)->bool:
 if not who.has("cross_at"):return false
 if not ((who.s>0 and who.i==1) or (who.s<0 and who.i==2)):return false
 var eta:float=who.cross_span/maxf(.1,who.speed)+.68
 var t=phase(who.cross_at)
 return t<16.82 or t>=minf(26.67,31.24-eta)

func people(host,here:Vector3,first:bool):
 var target=Vector2(here.x,here.z)
 var key=district(here.x,here.z)
 var appetite=[1,2,4][host.config] if first else 1
 var existing=0
 var occupied=[]
 if not first:
  for q in host.people:
   if q.has("cross_at"):
    existing+=1
    occupied.append(q.cross_center)
 if existing>=[1,3,5][host.config]:return
 var list=[]
 var minimum=5.8 if first else 21.64
 var maximum=54. if first else 73.
 for x in range(key.x-2,key.x+3):
  for z in range(key.y-2,key.y+3):
   var cell=Vector2i(x,z)
   if not grid.has(cell):continue
   for row in grid[cell]:
    var ds=target.distance_to(row[0])
    if ds<minimum or ds>maximum or row[2]>8.1 or occupied.has(row[0]):continue
    list.append([ds,row])
 list.sort_custom(func(a,b):return a[0]<b[0])
 var tries=0
 # Use short, verified kerb-to-kerb paths. A visitor is never placed in
 # the middle of a live crossing. Traffic queues & crowd avoidance still
 # operate on the same CharacterBody3D as on the pavement.
 for selection in list:
  var row=selection[1]
  var centre:Vector2=row[0]
  var along:Vector2=row[1]
  var width:float=row[2]+1.13
  for index in 2:
   if appetite<=0 or tries>=(32 if first else 12):return
   tries+=1
   var side=-1. if index==0 else 1.
   var lateral=along.orthogonal()*side*width
   var offset=side*(.592+.16*sin(centre.x*.251+centre.y))
   var a=centre+lateral+along*offset
   var b=centre-lateral+along*offset
   var p1=host.d.grounded(a.x,a.y)
   var p2=host.d.grounded(b.x,b.y)
   if absf(p1.y-p2.y)>1.25:continue
   if not host.can_fit(p1,.371) or not host.can_fit(p2,.371):continue
   var check=PhysicsRayQueryParameters3D.create(p1+Vector3.UP*.78,p2+Vector3.UP*.78,1)
   if not host.get_world_3d().direct_space_state.intersect_ray(check).is_empty():continue
   var start=a-along*side*3.27
   var end=b+along*side*3.52
   if not tramway.refuge_clear(a,start) or not tramway.refuge_clear(b,end):continue
   # Check the full approach and exit, not just the ends of a 3 m leg.
   # Avoid spawning a walker on the far side of a railing or a seated rider.
   var entry=host.d.grounded(start.x,start.y)
   var exit_point=host.d.grounded(end.x,end.y)
   if not host.walker_clear(entry,p1-entry) or not host.walker_clear(p2,exit_point-p2):continue
   var route=[start.x,start.y,a.x,a.y,b.x,b.y,end.x,end.y]
   var person=host.add_person(here,first,route,0)
   if person==null:continue
   person.i=1
   person.destination=-1
   person.s=1
   person.speed=maxf(randf_range(1.235,1.692),width*2./11.)
   person.cross_span=2.*width
   person.cross_at=row[3]
   person.cross_center=centre
   occupied.append(centre)
   var facing=person.path[1]-person.m.position
   person.m.rotation.y=atan2(facing.x,facing.z)
   person.m.reset_physics_interpolation()
   appetite-=1
   if not first or appetite==0:break


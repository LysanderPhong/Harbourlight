extends RefCounted
# Core neighbourhoods overlap. Remote exits have their own walkable precinct.
var grid={}
var ready=false
const SIZE=512.
func build(g):
 if ready:return
 ready=true
 var m=g.explore.metro
 for d in m.doors:
  var center=Vector2(d.x,d.z)
  var dist=125.
  var idx=int(d.mid)
  for code in ["TUC","YUL","SHT","AIR","AWE","DIS"]:
   if m.codes.get(code,-2)==idx:
    dist={"TUC":172.,"YUL":270.,"SHT":205.,"AIR":165.,"AWE":145.,"DIS":150.}[code]
  add(center,dist)
 for r in g.arrival:
  add(Vector2(r[2],r[3]),180.)
 for r in g.city.stops:
  add(Vector2(r[4],r[5]),135.)
func add(c:Vector2,r:float):
 var k=Vector2i((c/SIZE).floor())
 for dx in range(-1,2):
  for dz in range(-1,2):
   var a=k+Vector2i(dx,dz)
   if not grid.has(a):grid[a]=[]
   grid[a].append(Vector3(c.x,c.y,r))
# Airport island includes the runway ends, midfield apron and SkyCity.
# Land and building collisions remain owned by the terrain and apron meshes.
const SHORE=[Vector2(-3360,-1500),Vector2(-1910,-1500),Vector2(-800,-1840),Vector2(0,-2100),Vector2(300,-2370),Vector2(600,-2550),Vector2(960,-2760),Vector2(1570,-2400),Vector2(2000,-1870),Vector2(2600,-1510),Vector2(3200,-1420),Vector2(3590,-1170),Vector2(4100,-1190),Vector2(4400,-1050),Vector2(5470,-990)]
static func airport(p:Vector2):
 var a=(p-Vector2(-24378.035,-2173.425)).rotated(-2.80822572)
 # The south coastline curves around Tung Chung Bay. Keep the limit
 # in the channel, including the western runway ends on the airport side.
 if not Rect2(-3360.,-2790.,8830.,5620.).has_point(a):return false
 if a.y>=-940.:return true
 for i in range(1,SHORE.size()):
  if a.x<=SHORE[i].x:
   var u=SHORE[i-1]
   var v=SHORE[i]
   return a.y>=lerpf(u.y,v.y,inverse_lerp(u.x,v.x,a.x))
 return false
func gap(p:Vector2):
 if airport(p):return .0
 var best=INF
 for box in [Rect2(-4750.,-320.,11500.,2540.),Rect2(-2510.,-4580.,6050.,4810.),Rect2(2880.,-2400.,3590.,2600.)]:
  if box.has_point(p):return .0
  best=minf(best,p.distance_to(p.clamp(box.position,box.end)))
 for a in grid.get(Vector2i((p/SIZE).floor()),[]):
  best=minf(best,p.distance_to(Vector2(a.x,a.y))-a.z)
 return maxf(best,.0)
func nearest_exit(g,p:Vector2):
 var m=g.explore.metro
 var best=INF
 var result=Vector2(g.arrival[0][2],g.arrival[0][3])
 for i in m.doors.size():
  var d=m.doors[i]
  var length_sq=p.distance_squared_to(Vector2(d.x,d.z))
  if length_sq>=best:continue
  var q=m.arrival_point(i)
  if not g.city.is_land(q.x,q.z):continue
  result=Vector2(q.x,q.z)
  best=length_sq
 return result

func constrain(g,before:Vector3):
 if not ready:build(g)
 var p=g.player.position
 if before.distance_squared_to(p)<.0000001:return
 var to=gap(Vector2(p.x,p.z))
 if to<=.0 or to<gap(Vector2(before.x,before.z)):return
 g.player.position=before
 g.motion=Vector3.ZERO
 if g.cars.driving:g.cars.speed=.0
 if g.notify_timer<=.0:
  g.notice("前方区域暂未开放   ·   请返回街区或乘港铁前往下一站",2.5)
  g.notify_timer=4.

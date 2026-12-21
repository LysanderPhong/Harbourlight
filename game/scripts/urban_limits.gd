extends RefCounted
# Access is the union of city centres, station neighbourhoods and the
# street network. Terrain, coast, height and collision tests remain in force.
const CORE=[
 Rect2(-4750.,-320.,11500.,2540.),
 Rect2(-2510.,-4580.,6050.,4810.),
 Rect2(2880.,-2400.,3590.,2600.)]
const TOWNS=["TUC","YUL","SHT","TUM","TKO","FAN","TAP","TSW","TIS","MOS","CHW","TSY","SHS"]
const LOCAL_CENTRES=["TAW","FOT","TWO","TWW","TIK","POA","LHP","HAH","WKS","KOB","WTS","WCH","SOH"]
const SIZE=512.
var grid={}
var ready=false
var motors
var walks
var region

func build(g):
 if ready:return
 var m=g.explore.metro
 motors=g.cars.motors
 walks=g.cars.walks
 region=g.city.region
 for d in m.doors:
  var code=m.stops[int(d.mid)].code
  var radius=900. if code in TOWNS else 640. if code in LOCAL_CENTRES else 420.
  add(Vector2(d.x,d.z),radius)
 for r in g.arrival:
  add(Vector2(r[2],r[3]),360.)
 for r in g.city.stops:
  add(Vector2(r[4],r[5]),180.)
 ready=true

func add(c:Vector2,r:float):
 # Index all intersecting cells even when the radius exceeds a tile.
 var lo=Vector2i(((c-Vector2.ONE*r)/SIZE).floor())
 var hi=Vector2i(((c+Vector2.ONE*r)/SIZE).floor())
 for x in range(lo.x,hi.x+1):
  for z in range(lo.y,hi.y+1):
   var k=Vector2i(x,z)
   if not grid.has(k):grid[k]=[]
   grid[k].append(Vector3(c.x,c.y,r))

# Use the existing spatial indexes. Never copy or iterate the millions of
# road and pavement samples when crossing into another district.
func corridor(p:Vector2)->bool:
 if not ready:return false
 var cell=Vector2i((p/motors.SPAN).floor())
 if motors.sectors.has(cell):return true
 if region.bridge_map.has(Vector2i((p/60.).floor())):return true
 if region.walk_bins.has(Vector2i((p/12.).floor())):return true
 var key=walks.cell(p)
 for dx in range(-1,2):
  for dz in range(-1,2):
   # Traffic spawn cells are sparse. Include the adjacent cell to cover
   # approach lanes, corners, the kerb, and getting out of a vehicle.
   if motors.sectors.has(cell+Vector2i(dx,dz)):return true
   if walks.ranges.has(key+dx+4096*dz):return true
 # Long on-ramps and links with no spawn point can span two sectors.
 for axis in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
  if motors.sectors.has(cell+axis*2):return true
 return false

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
 for box in CORE:
  if box.has_point(p):return .0
  best=minf(best,p.distance_to(p.clamp(box.position,box.end)))
 for a in grid.get(Vector2i((p/SIZE).floor()),[]):
  best=minf(best,p.distance_to(Vector2(a.x,a.y))-a.z)
  if best<=.0:return .0
 if corridor(p):return .0
 return best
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
 var here=Vector2(p.x,p.z)
 var prev=Vector2(before.x,before.z)
 var to=gap(here)
 if to<=.0:
  # Let drivers turn around before a hard stop. A projection is advisory
  # only, so a bend or a fork never brakes the vehicle automatically.
  if g.cars.driving and g.notify_timer<=.0 and absf(g.cars.speed)>7.:
   var ahead=here+prev.direction_to(here)*clampf(absf(g.cars.speed)*1.7,16.,58.)
   if gap(ahead)>.0:
    g.notice("接近漫游边界    ·    请沿道路转向或减速掉头",2.2)
    g.notify_timer=4.
  return
 if to<gap(prev):return
 g.player.position=before
 g.motion=Vector3.ZERO
 var reversing=g.cars.driving and g.cars.speed<.0
 if g.cars.driving:g.cars.speed=.0
 if g.notify_timer<=.0:
  if reversing:g.notice("已到漫游边界    ·    按住 W 驶回道路",2.5)
  elif g.cars.driving:g.notice("已到漫游边界    ·    按住 S 倒车，沿原路返回",2.5)
  else:g.notice("已到漫游边界    ·    请沿街道或步道继续探索",2.5)
  g.notify_timer=4.

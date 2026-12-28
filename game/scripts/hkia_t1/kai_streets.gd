extends RefCounted
# Positions in airport (runway, cross-runway) coordinates, metres.
const ACCESS=[-362.,479.]
const HALF=10.
const SOUTH_Y=.201 # Old footway triangles reach .178 m above datum.
const STRAIGHT_W=-432.
const STRAIGHT_E=718.
const SOUTH_CROSSINGS=[[-177,-141],[-119,-58],[58,108],[121,189],[207,270],[469,519],[535,573]]

static func approach(q,pad=.0):
 if q.y> -562.+pad or q.y< -692.-pad:return false
 return absf(q.x-ACCESS[0])<=HALF+pad or absf(q.x-ACCESS[1])<=HALF+pad

static func south(q):
 return q.x>=-225.5 and q.x<=691.5 and q.y>=211. and q.y<=229.

# Clear the whole shop bay, including awnings, at each crossing of the
# existing world/paving road triangles with the workshop frontage.
static func streetside_gap(s):
 for gap in SOUTH_CROSSINGS:
  if s>=gap[0] and s<=gap[1]:return true
 return false

static func build(k):
 # Landside of the maintenance sheds faces eastbound arrivals. Mirror
 # their bay rhythm on the street side, keeping the perimeter fence clear.
 for bay in 4:
  var x=477.+93.*bay
  k.bar(x,2.69,-505.68,88.9,5.36,.44,"54646d")
  k.bar(x,9.21,-505.69,88.9,6.64,.42,"284050")
  k.bar(x,9.25,-506.,88.9,.22,.24,"b8b8aa")
  k.bar(x,13.18,-506.64,89.,.35,2.36,"b8b8aa")
  k.bar(x,13.01,-507.66,88.96,.18,.26,"fff2c2")
  for j in range(-10,11):
   k.bar(x+4.2*j,9.22,-506.01,.13,6.75,.29,"b8b8aa")
  for j in range(-3,4):
   k.bar(x+13.8*j,10.52,-506.18,.56,21.06,.95,"d7d6cd")
   k.bar(x+13.8*j,1.4,-506.28,.74,2.8,1.1,"858685")
  for j in [-1.,1.]:
   k.bar(x+34.5*j,16.74,-505.95,10.7,3.11,.49,"54646d")
   for i in 5:k.bar(x+34.5*j,15.53+.6*i,-506.25,10.72,.15,.27,"b8b8aa")
  var caption="客運大樓    Terminal    →" if bay==0 else "飛機維修    Hangar  0%d"%(bay+1)
  k.signboard(x,17.1,-506.83,caption,45.,2.08)
  k.bar(x,15.27,-506.73,45.,.17,.21,"e7bf46")
 var pitch=atan2(k.THR.y-.14,124.)
 var slope=k.AXES*Basis(Vector3.RIGHT,-pitch)
 var center=(.08-k.THR.y-.06)*.5
 var length=124./cos(pitch)
 # The two city streets arrive at 0.08 m, the terminal is at 3.637 m.
 # Apply the identical gradient to the asphalt, lamps, rails and player.
 for x in ACCESS:
  k.box(k.at(x,center-.2,-624.),Vector3(2.*HALF,.4,length),"777878",slope)
  k.bar(x,-.138-k.THR.y,-689.,20.,.44,6.,"777878")
  for side in [-1.,1.]:
   k.box(k.at(x+side*6.55,center+.022,-624.),Vector3(.145,.022,length),"e7bf46",slope)
   k.box(k.at(x+side*8.35,center+.02,-624.),Vector3(3.25,.08,length),"c4c4b9",slope)
  for i in 17:
   var z=-683.+i*7.4
   var h=k.floor_at(Vector2(x,z))-k.THR.y
   k.box(k.at(x,h+.019,z),Vector3(.17,.018,3.4),"f1efe4",slope)
  k.bar(x,-.028,-541.,13.2,.123,42.,"777878")
  for i in range(-3,4):k.bar(x+i*1.42,.061,-556.9,.71,.018,3.1,"f1efe4")
  k.signboard(x,4.15,-561.4,"↑  客運大樓   Terminal",11.,.51)
  for s in [-1.,1.]:k.solid_bar(x+s*6.88,2.,-561.4,.18,4.5,.18,"54646d")
  k.bar(x,4.39,-561.41,14.,.14,.23,"54646d")
 # Full-depth retaining walls along all three slopes. Tops meet pavement,
 # so side views no longer expose a sheet floating over the former street.
 for x in [ACCESS[0]-HALF,ACCESS[0]+HALF,120.,280.,ACCESS[1]-HALF,ACCESS[1]+HALF]:
  k.box(k.at(x,center-2.25,-624.),Vector3(.34,4.52,length),"858685",slope)
  k.box(k.at(x,center+.98,-624.),Vector3(.13,.12,length-.32),"54646d",slope)
  k.box(k.at(x,center+.42,-624.),Vector3(.09,.08,length-.32),"54646d",slope)
  for j in 25:
   var w=-684.+j*5.
   k.bar(x,center+.5+(w+624.)*tan(pitch),w,.113,1.09,.113,"54646d")
  var hit=CollisionShape3D.new()
  hit.shape=BoxShape3D.new()
  hit.shape.size=Vector3(.18,1.14,length-.3)
  hit.transform=Transform3D(slope,k.at(x,center+.51,-624.))
  k.scene_body.add_child(hit)
 # The apron has a vertical retaining wall everywhere except the ramps.
 # Delineate its top and the two blind ends with visible roadside rails.
 for span in [[-465.,-372.],[-352.,120.],[280.,469.],[489.,755.]]:
  var wide=span[1]-span[0]
  var mid=(span[0]+span[1])*.5
  k.solid_bar(mid,.44,-561.8,wide,.99,.33,"858685")
  k.bar(mid,.986,-561.8,wide,.108,.265,"54646d")
 for x in [-464.85,754.85]:
  k.solid_bar(x,.44,-523.,.3,.99,78.,"858685")
  k.bar(x,.986,-523.,.26,.108,78.,"54646d")
 for x in [STRAIGHT_W,STRAIGHT_E]:
  k.bar(x,-.017,-537.5,37.,.056,35.1,"4b5257")
  var east=x>0.
  for i in 20:
   var a=PI*(float(i)+.5)/20.
   var side=1. if east else -1.
   k.box(k.at(x+side*17.*sin(a),.057,-537.5-17.*cos(a)),Vector3(2.72,.018,.16),"e7bf46",k.AXES*Basis(Vector3.UP,-side*a))

# The pre-airport traffic tape stores speed in Y, not height. Test segments
# in the airfield frame as some uninterrupted road sections are >100 m.
const CLOSED=[
 AABB(Vector3(-475.,-1.,-572.),Vector3(1240.,2.,512.)),
 AABB(Vector3(-535.,-1.,-217.),Vector3(91.,2.,164.)),
 AABB(Vector3(738.,-1.,-297.),Vector3(107.,2.,195.)),
 AABB(Vector3(-238.,-1.,-93.),Vector3(971.,2.,315.)),
 AABB(Vector3(-45.,-1.,-127.),Vector3(3446.,2.,230.)),
 AABB(Vector3(110.,-1.,-720.),Vector3(180.,2.,173.)),
 AABB(Vector3(-383.,-1.,-696.),Vector3(42.,2.,141.)),
 AABB(Vector3(458.,-1.,-696.),Vector3(42.,2.,141.))
]

# Keep public traffic off the T2 pier, four stands and their aircraft-access
# loop. The player service route at x=-356 and its cross street remain open.
# Stop short of the diagonal through routes past the south-west corner.
const T2_CLOSED=[
 AABB(Vector3(-604.,-1.,-479.),Vector3(144.,2.,343.)),
 AABB(Vector3(-646.,-1.,-443.),Vector3(43.,2.,307.))
]

static func trim_traffic(m,k):
 var hk=load("res://scripts/flights.gd")
 trim_field(m,k,Transform3D(Basis(Vector3.UP,hk.ROT),hk.WORLD),T2_CLOSED,true)
 trim_field(m,k,Transform3D(k.AXES,k.THR),CLOSED,false)

static func trim_field(m,k,field:Transform3D,bounds_list:Array,hkg:bool):
 var lanes={}
 var footprint:AABB=bounds_list[0]
 for bounds in bounds_list:footprint=footprint.merge(bounds)
 var limit=footprint.end
 var world_to_field=field.affine_inverse()
 var world=field*footprint
 var area=Rect2(Vector2(world.position.x,world.position.z),Vector2(world.size.x,world.size.z))
 # Find the local routes first and allow for more distant spawns on them.
 var collect=area.grow(560.)
 var repack=area.grow(2200.)
 for cell in m.sectors:
  var mid=(Vector2(cell)+Vector2(.5,.5))*m.SPAN
  if not collect.has_point(mid):continue
  var sector=m.sectors[cell]
  for i in range(sector.x,sector.x+sector.y):lanes[int(m.entries[i].x)]=true
 var shifted={}
 var stopped={}
 for route in lanes:
  var id=route*3
  var base=m.table[id]
  var count=m.table[id+1]
  var first=count
  var last=0
  var prev=Vector3.ZERO
  for j in count:
   var at=world_to_field*m.vertices[base+j]
   at.y=0.
   if j>0 and maxf(prev.x,at.x)>=footprint.position.x and minf(prev.x,at.x)<=limit.x and maxf(prev.z,at.z)>=footprint.position.z and minf(prev.z,at.z)<=limit.z:
    for bounds in bounds_list:
     if bounds.intersects_segment(prev,at)!=null:
      first=mini(first,j)
      last=j
      break
   prev=at
  if first==count:continue
  # Keep the longer connected city-side portion. A spawn entry still
  # refers to its original segment ordinal until we rebase it below.
  if count-last>first and count-last>=3:
   shifted[route]=last
   m.table[id]+=last
   m.table[id+1]=count-last
  else:
   m.table[id+1]=first if first>=3 else 0
   stopped[route]=true
   m.links.erase(str(route))
 for name in m.links.keys():
  var link=m.links[name]
  var next=int(link[0])*3
  if not (shifted.has(int(link[0])) or stopped.has(int(link[0]))):continue
  if link[1]<m.table[next] or link[1]+1>=m.table[next]+m.table[next+1]:
   m.links.erase(name)
   stopped[int(name)]=true
 for route in stopped:
  var id=route*3
  var base=m.table[id]
  var finish=base+m.table[id+1]-1
  for j in range(finish,base-1,-1):
   var p=m.vertices[j]
   p.y=.0 if j==finish else minf(p.y,sqrt(5.06*m.flat(m.vertices[j+1]-p).length()+pow(m.vertices[j+1].y,2.)))
   m.vertices[j]=p
   if p.y>14.:break
 # Repack affected cells only. The old car park and runway-side drive
 # cannot feed new cars into an inactive road or a removed lane tail.
 var changed={}
 for cell in m.sectors:
  var mid=(Vector2(cell)+Vector2(.5,.5))*m.SPAN
  if not repack.has_point(mid):continue
  var span=m.sectors[cell]
  var valid=PackedVector3Array()
  var dirty=false
  for i in range(span.x,span.x+span.y):
   var e=m.entries[i]
   var route=int(e.x)
   if shifted.has(route):
    dirty=true
    e.y-=shifted[route]
   if e.y<0. or e.y+1.>=m.table[route*3+1]:
    dirty=true
    continue
   valid.append(e)
  if dirty:changed[cell]=valid
 if not hkg:install_loop(m,k,changed)
 for cell in changed:
  m.sectors[cell]=Vector2i(m.entries.size(),changed[cell].size())
  m.entries.append_array(changed[cell])
 k.set_meta("t2_lane_changes" if hkg else "kai_lane_changes",Vector2i(shifted.size(),stopped.size()))

static func install_loop(m,k,changed):
 var route=m.table.size()/3
 var start=m.vertices.size()
 var width=STRAIGHT_E-STRAIGHT_W
 # The stationary buses are in the outer bays, 2.83 m from each road axis.
 var line=PackedVector3Array()
 for side in [1.,-1.]:
  var end=STRAIGHT_E if side>0 else STRAIGHT_W
  for i in 230:
   var x=end-side*width*(1.-float(i)/230.)
   line.append(k.at(x,0.,-539.5-side*11.5))
  for i in 15:
   var a=PI*i/15.
   line.append(k.at(end+side*11.5*sin(a),0.,-539.5-side*11.5*cos(a)))
 line.append(line[0])
 for j in line.size():
  var p=line[j]
  var x=k.coords(p.x,p.z).x
  var edge=minf(x-STRAIGHT_W,STRAIGHT_E-x)
  p.y=clampf(3.25+edge*.18,3.25,7.2)
  line[j]=p
  if j%5!=0 or j==line.size()-1 or edge<15.:continue
  var cell=Vector2i((Vector2(p.x,p.z)/m.SPAN).floor())
  if not changed.has(cell):
   var span=m.sectors.get(cell,Vector2i.ZERO)
   changed[cell]=m.entries.slice(span.x,span.x+span.y)
  changed[cell].append(Vector3(route,j,.25))
 m.table.append_array(PackedInt32Array([start,line.size(),0]))
 m.vertices.append_array(line)
 m.links[str(route)]=[route,start+1,0]

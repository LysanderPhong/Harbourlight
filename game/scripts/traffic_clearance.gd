extends RefCounted

# RD02 stores (world x, speed limit, world z). Keep route IDs, entry
# fractions, link offsets and bus eligibility intact. Distances are metres.
# Each checked dead end leaves the nose clear with the longest eligible car
# (including the double-decker at Nam Cheong and Choi Hung).
# Route, expected last X/Z, distance to draw the stopping point back.
const STOPS=[
 [16872,-5970.57,-23134.68,1.7],
 [12347,7505.48,-14840.49,1.3],
 [14032,7505.47,-14840.28,1.5],
 [20123,7505.5,-14840.9,0.8],
 [16930,7505.51,-14841.24,0.5],
 [13984,-11002.44,-16742.43,1.4],
 [10159,-10687.51,-16215.65,0.8],
 [10183,-10199.91,-14720.16,1.1],
 [12095,-10235.11,-14565.68,1.2],
 [13716,-8825.07,-14355.85,0.7],
 [12413,-18225.85,-18816.85,0.9],
 [12416,-16647.54,-16591.91,0.8],
 [13605,-15456.84,-18526.59,1.2],
 [12768,-15013.64,-16921.95,1.2],
 [17986,-15014.18,-16921.93,0.7],
 [14409,11748.76,-2107.14,1.7],
 [13324,9217.59,-5138.09,0.7],
 [19659,1917.84,-9635.96,0.6],
 [2486,2964.18,593.4,1.3],
 [2949,457.42,-514.6,1.1],
 [13796,-4048.08,3741.08,0.9],
 [9963,-4028.47,3796.42,1.7],
 [12732,-4028.48,3796.43,1.7],
 [13798,-4027.8,3795.63,0.7],
 [1482,-113.43,2054.01,1.5],
 [2241,4153.45,-4349.12,1.1],
 [3198,4153.45,-4349.12,4.8],
 [14019,2430.59,-5554.93,0.6],
 [3522,-1848.07,-3623.95,2.7],
 [4085,-1848.07,-3623.95,2.7],
 [7859,-1848.07,-3623.95,2.7],
 [13869,-4418.03,-7610.95,1.5],
 [14886,-4676.4,-9799.48,1.2],
 [17348,-6006.36,-9096.26,0.7],
 [21477,-23651.08,-2384.11,1.1], # HKG, Street_-132_-14
]

# Localised outward corner easing. Both tapes for the same curve receive
# the same offset as a continuous function of position, not point number.
const BENDS=[
 [[16829],-3485.,-22416.,10.,-1.05,-.24], # Fanling
 [[14530],11883.,-1574.,9.,.24,-.15], # Hang Hau
 [[10548],1101.,-9983.5,10.,-.28,.16], # Sha Tin
 [[5054,15068],-1545.,3282.5,12.,-.68,.81], # The Peak
 [[294,3158],116.,3614.5,5.,-.05,-.23] # Happy Valley
]

static func adjust(m):
 for row in STOPS:
  var i=int(row[0])*3
  if i+2>=m.table.size() or m.table[i+1]<2 or m.links.has(str(row[0])):continue
  var first=m.table[i]
  var last=first+m.table[i+1]-1
  var end=m.vertices[last]
  if end.y!=.0 or Vector2(end.x,end.z).distance_to(Vector2(row[1],row[2]))>.025:continue
  var toward=m.flat(m.vertices[last-1]-end)
  if toward.length()<row[3]+.5:continue
  m.vertices[last]=end+toward.normalized()*row[3]
  for j in range(last-1,first-1,-1):
   var p=m.vertices[j]
   var next=m.vertices[j+1]
   var limit=sqrt(next.y*next.y+5.06*m.flat(next-p).length())
   if p.y<=limit:break
   p.y=limit
   m.vertices[j]=p
 for curve in BENDS:
  var pivot=Vector2(curve[1],curve[2])
  var delta=Vector3(curve[4],.0,curve[5])
  for route in curve[0]:
   var i=int(route)*3
   if i+2>=m.table.size():continue
   var first=m.table[i]
   for j in range(first,first+m.table[i+1]):
    var p=m.vertices[j]
    var distance=pivot.distance_to(Vector2(p.x,p.z))
    if distance<curve[3]:
     m.vertices[j]=p+delta*(1.-smoothstep(.0,curve[3],distance))

# Three isolated arcade shells project across pre-existing carriageways.
# Move their actual mesh and static collision together. The first folds
# back along its existing frontage, the second turns to line the block on
# the other side of the interchange, and the third retreats from the bend.
static func parcel(p:Vector3):
 if p.x>=-3100. and p.x<=-3094. and p.z>=-4672.9 and p.z<=-4643.8:return 1
 if p.x>=-2209. and p.x<=-2191. and p.z>=-4516. and p.z<=-4492.:return 2
 if p.x>=-2168. and p.x<=-2129. and p.z>=-4505.9 and p.z<=-4482.:return 3
 return 0

static func move_shop(p,id):
 match id:
  1:return Vector3(p.x,p.y,-4671.85+(p.z+4671.85)*.5)
  2:return Vector3(-2180.-(p.z+4504.),p.y,-4475.+(p.x+2200.))
  3:return p+Vector3(0.,0.,1.8)
 return p

static func shopfront(arr):
 var verts=arr[Mesh.ARRAY_VERTEX]
 var normals=arr[Mesh.ARRAY_NORMAL]
 for i in verts.size():
  var id=parcel(verts[i])
  if id==0:continue
  verts[i]=move_shop(verts[i],id)
  var normal=normals[i]
  if id==1:normals[i]=Vector3(normal.x,normal.y,normal.z*2.).normalized()
  if id==2:normals[i]=Vector3(-normal.z,normal.y,normal.x)
 arr[Mesh.ARRAY_VERTEX]=verts
 arr[Mesh.ARRAY_NORMAL]=normals

static func arcade_walls(cells):
 for key in [Vector2i(-18,-26),Vector2i(-13,-26),Vector2i(-13,-25),Vector2i(-12,-26),Vector2i(-12,-25)]:
  if not cells.has(key):continue
  var faces=cells[key]
  for j in faces.size():
   var id=parcel(faces[j])
   if id:faces[j]=move_shop(faces[j],id)

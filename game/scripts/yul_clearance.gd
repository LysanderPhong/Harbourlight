extends RefCounted
# Yuen Long, two lots on either side of the light rail. The 14 terraces, the
# angled southern annex and both northern slabs are not in range_structures.
# Remove their streaming addresses too, or loose doors respawn on every visit.
const DOORS={
 800000013506:1,800000013521:1,800000013535:1,800000013550:1,
 800000013571:1,800000013583:1,800000013595:1,800000013616:1,
 800000013637:1,800000013662:1,800000013694:1,800000013716:1,
 800000013739:1,800000013759:1,800000013565:1,800000013507:1,
 800000013629:1
}
# Half-open triangle ranges matched by wall segment AND roof elevation.
# The east face of lot 800000013629 touches Yuen Long Centre, whose own
# 51.64 m facade and 52.39 m parapet use the same plan coordinates.
const FACES=[[4912,4946],[7646,7662],[10444,10492],[10694,10702],[10726,10766],[10862,10894]]
const ROOFS=[[2058,2073],[3247,3251],[4286,4302],[4365,4367],[4375,4385],[4417,4425]]
# Access boxes, aerials and parapets are five separate batches of quads.
const FITTINGS=[[2411,2434],[3845,3875],[5509,5521],[5573,5576],[5591,5600],[5624,5636]]
const NORTH=Vector2i(-83,-93)
const SOUTH=Vector2i(-83,-92)

static func on_site(p:Vector3)->bool:
 if p.z< -16594. and p.z> -16616.:
  return p.x> -14838. and p.x< -14774. and (p.y<13. or p.y>91.8)
 return p.x> -14838. and p.x< -14760. and p.z> -16541. and p.z< -16472. and p.y<39.2

static func strip_mesh(key:String,arrays:Array)->bool:
 var ids:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
 var verts:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
 var cuts=[]
 var n=0
 match key:
  "facade":
   n=16874
   cuts=FACES
  "roof":
   n=6297
   cuts=ROOFS
  "solid":
   n=66620
   for batch in 5:
    for span in FITTINGS:cuts.append([batch*13324+span[0]*2,batch*13324+span[1]*2])
  _:return false
 if ids.size()!=3*n:
  push_error("Yuen Long tile changed: "+key)
  return false
 var keep=PackedInt32Array()
 var first=0
 for span in cuts:
  for i in range(3*span[0],3*span[1]):
   if not on_site(verts[ids[i]]):
    push_error("Yuen Long mesh range changed: "+key+" "+str(verts[ids[i]]))
    return false
  keep.append_array(ids.slice(first,3*span[0]))
  first=3*span[1]
 keep.append_array(ids.slice(first))
 arrays[Mesh.ARRAY_INDEX]=keep
 return true

static func clear_walls(cell:Vector2i,tris:PackedVector3Array)->PackedVector3Array:
 var n=402 if cell==NORTH else 634
 var cuts=[[298,314]] if cell==NORTH else [[0,34],[482,538],[562,634]]
 if tris.size()!=n*3:
  push_error("Yuen Long collision pack changed: "+str(cell))
  return tris
 var keep=PackedVector3Array()
 var first=0
 for span in cuts:
  for i in range(3*span[0],3*span[1]):
   if not on_site(tris[i]):
    push_error("Yuen Long wall range changed: "+str(tris[i]))
    return tris
  keep.append_array(tris.slice(first,3*span[0]))
  first=3*span[1]
 keep.append_array(tris.slice(first))
 return keep

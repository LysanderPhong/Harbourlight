extends "res://scripts/suburb_partner/street.gd"
# LOHAS Park exit B opens inside an enclosed arcade. Replace two bays,
# including its backing wall and collision. Coordinates are in the exit frame.
const BASE=Vector2(10150.474,-57.962)
const YAW=-2.661773
const WALL=19.28
const CELL=Vector2i(56,-1)
const TILE="res://world/territory/v1742.hkm"

static func local_frame():
 return Transform3D(Basis(Vector3.UP,YAW),Vector3(BASE.x,1.902,BASE.y)).affine_inverse()

static func open_wall(tris:PackedVector3Array):
 var frame0=local_frame()
 var found=[]
 for i in range(0,tris.size(),3):
  var a=frame0*tris[i]
  if absf(a.z-22.966)<.4 and absf(absf(a.x-3.475)-3.615)<.03:
   var e=frame0*tris[i+1]
   var d=frame0*tris[i+2]
   if max(a.x,e.x,d.x)-min(a.x,e.x,d.x)>7.2 and max(a.z,e.z,d.z)-min(a.z,e.z,d.z)<.75:found.append(i)
   continue
  if absf(absf(a.x)-8.)>.03 or absf(a.z-WALL)>.03:continue
  var b=frame0*tris[i+1]
  var c=frame0*tris[i+2]
  if absf(b.z-WALL)<.03 and absf(c.z-WALL)<.03 and max(a.x,b.x,c.x)-min(a.x,b.x,c.x)>15.9:found.append(i)
 if found.size()!=4:return false
 found.reverse()
 for i in found:
  for n in 3:tris.remove_at(i)
 return true

# The display, lights and rear wall are parts of separate baked surfaces.
# Inspect only this tile at decode time. Keep the other shops and their UVs.
static func open_bay(arr):
 var vertices:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
 var indices:PackedInt32Array=arr[Mesh.ARRAY_INDEX]
 var frame0=local_frame()
 var kept=PackedInt32Array()
 var start=0
 for i in range(0,indices.size(),3):
  var a=frame0*vertices[indices[i]]
  if a.z<18.25 or a.z>24.3 or absf(a.x)>8.05:continue
  var b=frame0*vertices[indices[i+1]]
  var c=frame0*vertices[indices[i+2]]
  if a.z<20.:
   if min(b.z,c.z)<18.25 or max(b.z,c.z)>19.65:continue
   if min(a.x,b.x,c.x)>=2.59 or max(a.x,b.x,c.x)<=-2.59:continue
  else:
   if min(a.z,b.z,c.z)<22.35 or max(a.z,b.z,c.z)>24.3:continue
   if min(a.x,b.x,c.x)>=6.98 or max(a.x,b.x,c.x)<=.05:continue
  if min(a.y,b.y,c.y)>4.16:continue
  if start<i:kept.append_array(indices.slice(start,i))
  start=i+3
 if start==0:return false
 kept.append_array(indices.slice(start))
 arr[Mesh.ARRAY_INDEX]=kept
 return true

func install(street):
 init(street,BASE)
 var entrance=Basis(UP,YAW)*Vector3(0,0,WALL)
 at(entrance.x,entrance.z,YAW)
 door(8.)
 # Bring the arcade floor to both staggered thresholds. The survey mesh
 # leaves exposed turf between the shop fronts and the station path.
 strip(0.,-4.05,15.8,8.06,"756f65",.018,"tile")
 strip(1.66,1.88,8.14,3.78,"887f73",.019,"tile")
 for j in 7:strip(0.,-1.-j,15.8,.016,"4b4c4b",.022)
 for side in [-1.,1.]:
  strip(side*1.49,-4.,.074,8.,"e1b665",.025)
  strip(1.72,1.76+side*1.16,3.51,.068,"e1b665",.026)
 box(3.41,1.86,.193,1.62,.65,.082,"193840")
 words(3.41,1.86,.238,"←   B 出口",.196)
 var v=Basis(UP,YAW)*Vector3(3.475,0,22.965)
 at(v.x,v.z,YAW-.098)
 door(3.63)
 strip(0,1.,4.54,2.82,"756f65",.023,"tile")
 for side in [-1.,1.]:strip(side*1.49,.3,.074,4.14,"e1b665",.028)
 box(-2.97,1.86,-.193,1.01,.69,.082,"193840")
 words(-2.97,1.86,-.238,"← 出口",.178,"fff1c4",PI)
 finish()

func door(half):
 for side in [-1.,1.]:
  box((half+2.35)*.5*side,4.84,0,half-2.35,11.02,.317,"aba18b",true,"stone")
  box(2.43*side,1.69,0,.28,3.57,.88,"29444a",true,"metal")
  box(2.28*side,1.67,0,.04,3.31,.13,"ffe6b7",false,"lit")
  for face in [-1.,1.]:
   box(2.43*side,1.68,.45*face,.16,3.35,.025,"cc9d59",false,"metal")
 box(0,6.84,0,4.71,7.02,.32,"aba18b",true,"stone")
 box(0,3.62,0,5.15,.88,1.14,"193840",true,"metal")
 box(0,3.17,0,4.5,.035,.114,"ffedcf",false,"lit")
 words(0,3.748,-.579,"公共通道    ↖" if half>4. else "公共通道    ↑",.344,"fff1c4",PI)
 words(0,3.37,-.579,"Public Passage",.19,"e4f6f2",PI)
 words(0,3.748,.579,"康城站    B",.344)
 words(0,3.37,.579,"LOHAS Park Station",.19)
 for z in [-.9,.9]:light(0,2.97,z,4.6,1.16,"ffeacc")

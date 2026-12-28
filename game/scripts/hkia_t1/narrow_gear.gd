extends RefCounted
# Build once per shared narrowbody mesh. Use the surveyed A320 axle in both
# variants. fold_gear applies the A321 offset and retraction exactly once.
var st=SurfaceTool.new()
var family=4
var lod=0

func rebuild(arr,m,tier):
 family=m
 lod=tier
 var vertices=arr[Mesh.ARRAY_VERTEX]
 var features=arr[Mesh.ARRAY_TEX_UV2]
 var ids=arr[Mesh.ARRAY_INDEX]
 # Keep long runs of unaffected triangles as packed arrays.
 var keep=PackedInt32Array()
 var start=0
 for k in range(0,ids.size(),3):
  var i=ids[k]
  var kind=roundi(features[i].x)
  if kind==2:
   # Fixed old lug bolts were visible with gear up.
   var p=vertices[i]
   if p.y>=.78 or absf(p.z-17.71)>=.17:continue
  elif kind==12:
   # Original rectangular shields only. Preserve the axle and stays.
   var p=vertices[i]
   if not (absf(p.x)>=3.974 and p.y>1.29 and p.z>17.19 and p.z<18.23) and not (absf(absf(p.x)-.36)<.001 and p.y>1.47 and p.z<4.81):continue
  elif kind!=13:continue
  if k>start:keep.append_array(ids.slice(start,k))
  start=k+3
 if start<ids.size():keep.append_array(ids.slice(start))
 arr[Mesh.ARRAY_INDEX]=keep
 var nose=wheel(.38,.12)
 var main=wheel(.56,.177)
 for side in [-1.,1.]:
  append_part(arr,nose,Vector3(side*.25,.38,5.07))
  for offset in [-.36,.36]:append_part(arr,main,Vector3(3.795*side+offset,.56,17.71))
  st.begin(Mesh.PRIMITIVE_TRIANGLES)
  shield(side,false)
  shield(side,true)
  st.index()
  append_part(arr,st.commit_to_arrays(),Vector3.ZERO)

func append_part(arr,extra,center):
 var base=arr[Mesh.ARRAY_VERTEX].size()
 var idx:PackedInt32Array=extra[Mesh.ARRAY_INDEX].duplicate()
 for j in idx.size():idx[j]+=base
 arr[Mesh.ARRAY_INDEX].append_array(idx)
 arr[Mesh.ARRAY_VERTEX].append_array(Transform3D(Basis.IDENTITY,center)*extra[Mesh.ARRAY_VERTEX])
 for slot in [Mesh.ARRAY_NORMAL,Mesh.ARRAY_COLOR,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TEX_UV2]:
  arr[slot].append_array(extra[slot])

# One radial mesh per wheel size. Share a ring between adjacent bands
# except where the tyre/rim material, UV or deformation channel changes.
func wheel(radius,width):
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var count=[48,32,16][lod]
 # Axial section from the inner bead to the outer bead. All bands share
 # the same centre, so the sidewall and rim remain concentric in turns.
 var rings=[Vector2(-1.19,.0),Vector2(-1.19,.213),Vector2(-1.05,.31),Vector2(-1.12,.465),Vector2(-1.04,.491),
  Vector2(-.93,.503),Vector2(-1.02,.71),Vector2(-1.,.843),Vector2(-.901,.954),Vector2(-.68,.995),
  Vector2(.0,1.),Vector2(.68,.995),Vector2(.901,.954),Vector2(1.,.843),Vector2(1.02,.71),Vector2(.93,.503),
  Vector2(1.04,.491),Vector2(1.12,.465),Vector2(1.05,.31),Vector2(1.19,.213),Vector2(1.19,.0)]
 # Four recessed circumferential channels only on the close model.
 if lod==0:
  var crown=[]
  for x in [-.51,-.173,.173,.51]:
   var surface=1.-.01*x*x
   crown.append_array([Vector2(x-.045,surface),Vector2(x-.026,surface-.021),Vector2(x+.026,surface-.021),Vector2(x+.045,surface)])
  rings=rings.slice(0,10)+crown+rings.slice(11)
 var first=0
 var stride=count+1
 var angles=PackedVector2Array()
 for i in stride:angles.append(Vector2.from_angle(i*TAU/count))
 var row=0
 for j in range(1,rings.size()):
  var rubber=j>=5 and j<=rings.size()-5
  st.set_uv2(Vector2(13 if rubber else 12,family))
  st.set_color(Color("232629") if rubber else Color("bec5c6"))
  var split=j==1 or j==5 or j==rings.size()-4
  first=row if split else row-stride
  for q in range(j-1 if split else j,j+1):
   var r=rings[q]
   var delta=rings[mini(q+1,rings.size()-1)]-rings[maxi(0,q-1)]
   for i in stride:
    var spoke=angles[i]
    var norm=Vector3(-delta.y*radius,spoke.x*delta.x*width,spoke.y*delta.x*width).normalized()
    st.set_normal(norm)
    st.set_uv(Vector2(i*TAU/count,r.x) if rubber else Vector2(-5.,r.y))
    st.add_vertex(Vector3(r.x*width,spoke.x*radius*r.y,spoke.y*radius*r.y))
   row+=stride
  for i in count:
   var a=first+i
   if j!=1:
    st.add_index(a)
    st.add_index(a+stride)
    st.add_index(a+1)
   if j!=rings.size()-1:
    st.add_index(a+stride)
    st.add_index(a+stride+1)
    st.add_index(a+1)
 return st.commit_to_arrays()

func face(a,b,c,col):
 var n=(c-a).cross(b-a).normalized()
 st.set_normal(n)
 st.set_color(Color(col))
 st.set_uv(Vector2(-3.,0.))
 st.set_uv2(Vector2(12,family))
 for p in [a,b,c]:st.add_vertex(p)

func quad(a,b,c,d,col):
 face(a,b,c,col)
 face(a,c,d,col)

func shield(side,front):
 var z=5.07 if front else 17.71
 var x=.287 if front else 4.069
 var top=2.04 if front else 2.78
 var panel=[Vector2(-.453,2.04),Vector2(.36,2.04),Vector2(.29,1.46),Vector2(-.21,1.341),Vector2(-.394,1.44)] if front else [
  Vector2(-.63,2.78),Vector2(.663,2.78),Vector2(.601,2.06),Vector2(.37,1.32),Vector2(.15,1.222),Vector2(-.35,1.272),Vector2(-.56,1.574)]
 var span=Vector3.RIGHT*side
 var depth=.042*span
 var outer=[]
 for pt in panel:outer.append(Vector3(side*(x+(top-pt.y)*.048),pt.y,z+pt.x))
 for j in panel.size():
  var a=outer[j]
  var b=outer[(j+1)%panel.size()]
  quad(a,b,b-depth,a-depth,"667781")
  if j>0 and j<panel.size()-1:
   face(outer[0],a,b,"d7dce0")
   face(outer[0]-depth,b-depth,a-depth,"687784")
 if lod==2:return
 for k in range(1,4):
  var y=top-k*(.135 if front else .332)
  var mid=Vector3(side*(x+(top-y)*.048),y,z)
  var u=Vector3.BACK*(.254 if front else .484-k*.038)
  var v=.016*Vector3.UP
  var q=mid-depth
  quad(q-u-v,q+u-v,q+u+v-span*.052,q-u+v-span*.052,"c9cdd0")
  quad(q-u+v-span*.052,q+u+v-span*.052,q+u+v,q-u+v,"879396")
  var pin=mid-span*(.273 if front else .262)
  quad(pin-v,pin+v,q+v,q-v,"838c91")
  if k==1:
   var line=mid+span*.003
   quad(line-u-v*.53,line+u-v*.53,line+u+v*.53,line-u+v*.53,"879399")

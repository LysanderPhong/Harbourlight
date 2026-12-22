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
 var keep=PackedInt32Array()
 for k in range(0,ids.size(),3):
  var i=ids[k]
  var kind=roundi(features[i].x)
  if kind==13:continue
  # The old LOD0 lug bolts were tagged as fixed fairings. They stayed
  # below the wing with the gear up. The new rim supplies rotating bolts.
  if kind==2 and vertices[i].y<.78 and absf(vertices[i].z-17.71)<.17:continue
  if kind==12:
   var p=vertices[i]
   # Original rectangular main and nose shields only. Preserve axle and stays.
   if absf(p.x)>=3.974 and p.y>1.29 and p.z>17.19 and p.z<18.23:continue
   if absf(absf(p.x)-.36)<.001 and p.y>1.47 and p.z<4.81:continue
  keep.append(i)
  keep.append(ids[k+1])
  keep.append(ids[k+2])
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for side in [-1.,1.]:
  wheel(Vector3(side*.25,.38,5.07),.12)
  for offset in [-.36,.36]:wheel(Vector3(3.795*side+offset,.56,17.71),.177)
  shield(side,false)
  shield(side,true)
 st.index()
 var extra=st.commit_to_arrays()
 for j in extra[Mesh.ARRAY_INDEX]:keep.append(vertices.size()+j)
 for slot in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_COLOR,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TEX_UV2]:
  arr[slot].append_array(extra[slot])
 arr[Mesh.ARRAY_INDEX]=keep

func wheel(center,width):
 var radius=center.y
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
 for j in range(1,rings.size()):
  var rubber=j>=5 and j<=rings.size()-5
  st.set_uv2(Vector2(13 if rubber else 12,family))
  st.set_color(Color("232629") if rubber else Color("bec5c6"))
  for i in count:
   var corners=[1,3,2] if j==1 else ([0,1,2] if j==rings.size()-1 else [0,1,2,1,3,2])
   for id in corners:
    var q=j-1+(id&1)
    var seg=i+(id>>1)
    var angle=seg*TAU/count
    var spoke=Vector2.from_angle(angle)
    var r=rings[q]
    var delta=rings[mini(q+1,rings.size()-1)]-rings[maxi(0,q-1)]
    var norm=Vector3(-delta.y*radius,spoke.x*delta.x*width,spoke.y*delta.x*width).normalized()
    st.set_normal(norm)
    st.set_uv(Vector2(angle,r.x) if rubber else Vector2(-5.,r.y))
    st.add_vertex(center+Vector3(r.x*width,spoke.x*radius*r.y,spoke.y*radius*r.y))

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

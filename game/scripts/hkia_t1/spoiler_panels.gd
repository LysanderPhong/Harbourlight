extends RefCounted

# Sample both skins at the hinge and trailing seam. Carry the upper one
# onto a separate panel so the wing box remains stationary underneath.
static func mount(jet,m):
 var ar=jet.mesh.surface_get_arrays(0)
 var tags=ar[Mesh.ARRAY_TEX_UV2]
 var uv=ar[Mesh.ARRAY_TEX_UV]
 var pos=ar[Mesh.ARRAY_VERTEX]
 var rows={}
 for i in tags.size():
  if int(tags[i].x+.5)!=3 or pos[i].x<.0:continue
  var f=uv[i]
  if f.y<.138 or f.y>.709:continue
  var edge=0 if absf(f.x-.50)<.016 else 1 if absf(f.x-.69)<.016 else -1
  if edge<0:continue
  var key=roundi(f.y*10000.)
  if not rows.has(key):rows[key]=[null,null]
  var row=rows[key]
  if row[edge]==null or row[edge].y<pos[i].y:row[edge]=pos[i]
 var keys=rows.keys()
 keys.sort()
 var samples=[]
 for key in keys:
  if not rows[key].has(null):samples.append(rows[key])
 if samples.size()<2:return null
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var flex=Vector3(4.2,17.9,1.45) if m in [4,5] else Vector3(6.,40. if m==8 else 33.,1.81) if m>=6 else Vector3(4.6,31.1,2.967)
 for side in [-1.,1.]:
  for i in samples.size()-1:
   var left=samples[i]
   var right=samples[i+1]
   var seam=i%4
   for v in [0,1,2,2,1,3]:
    var t=.024 if v<2 and seam==0 else .976 if v>=2 and seam==3 else float(v/2)
    var p=left[v%2].lerp(right[v%2],t)
    var pivot=left[0].lerp(right[0],t)
    var w=smoothstep(flex.x,flex.y,p.x)
    st.set_uv(Vector2((seam+t)*.25,float(v%2)))
    st.set_uv2(Vector2(p.z-pivot.z,w*w*flex.z))
    st.set_normal(Vector3.UP)
    st.add_vertex(Vector3(side*p.x,p.y+.014,p.z))
 var panel=MeshInstance3D.new()
 panel.mesh=st.commit()
 panel.layers=2
 var mat=ShaderMaterial.new()
 mat.shader=preload("res://shaders/lift_dump.gdshader")
 panel.material_override=mat
 jet.add_child(panel)
 return panel

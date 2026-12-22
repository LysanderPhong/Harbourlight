extends RefCounted
# Open L1 leaf, folded forward alongside the port skin. All distances are
# measured from the same sill as the upper landing, before cabin scaling.
var mesh=SurfaceTool.new()
var bend=.09

func point(d,y,z):
 return Vector3(d+bend*pow(y-1.,2.),y,z)

func face(a,b,c,tint,normal):
 mesh.set_color(Color(tint).srgb_to_linear())
 mesh.set_normal(normal)
 for p in [a,b,c]:mesh.add_vertex(p)

# Loft a rounded side profile through the gasket, shell and bevel.
func pad(y,z,h,w,r,layers):
 var prior=[]
 for layer in layers:
  var ring=[]
  for i in 4:
   var center=Vector2((h*.5-r)*(1. if i==0 or i==3 else -1.),(w*.5-r)*(1. if i<2 else -1.))
   for j in 6:
    var q=center+Vector2.from_angle((i+j*.2)*PI*.5)*(r-layer[1])
    ring.append(point(layer[0],y+q.x,z+q.y))
  for i in ring.size():
   var next=(i+1)%ring.size()
   if prior.is_empty() or layer==layers.back():
    var n=Vector3(1.,-2.*bend*(y-1.),0.).normalized()
    face(point(layer[0],y,z),ring[i],ring[next],layer[2],n if prior.is_empty() else -n)
   if prior.is_empty():continue
   var normal=(ring[next]-ring[i]).cross(ring[i]-prior[i]).normalized()
   face(prior[i],ring[i],ring[next],layer[2],normal)
   face(prior[i],ring[next],prior[next],layer[2],normal)
  prior=ring

func build(c,bridge=false):
 var nb=c.model in [4,5]
 var width=.989 if nb else 1.12
 bend=.125 if nb else .085
 var limit=(3.26 if nb else 2.62) if bridge else c.LIMITS[c.model]
 var anchor=Vector3(limit-.246,c.drop,17.-.866-width*.5)
 # Thick perimeter seal and an off-white interior moulding.
 mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
 pad(1.044,0.,2.044,width,.146,[[.092,.035,"c1c7ca"],[.062,.0,"d4dcdf"],[.018,.0,"303638"],[.008,.018,"171e21"],[-.084,.04,"b8b5ab"],[-.101,.058,"eceae1"]])
 pad(1.34,.013,.397,.298,.126,[[-.105,0.,"c1bdb4"],[-.136,.02,"faf7ee"],[-.143,.045,"686960"],[-.148,.057,"14252e"]])
 pad(1.38,.018,.16,.15,.071,[[-.151,.0,"28434e"],[-.156,.003,"4f6570"]])
 pad(.372,0.,.601,width-.117,.116,[[-.098,.0,"a2a29b"],[-.214,.025,"d3d3cb"],[-.247,.066,"f0eee3"]])
 pad(.493,0.,.054,.236,.022,[[-.248,.0,"a1a299"],[-.251,.003,"878c86"]])
 pad(.916,0.,.168,.466,.069,[[-.102,.0,"bac0be"],[-.131,.014,"7a8182"],[-.135,.026,"393f42"]])
 pad(.917,.013,.075,.369,.033,[[-.136,.0,"abafac"],[-.19,.015,"e0e1db"]])
 pad(1.66,0.,.073,.26,.012,[[-.109,.0,"eeeeea"],[-.112,.004,"b02520"]])
 for side in [-1.,1.]:
  pad(1.299,side*(width*.5-.183),.374,.078,.036,[[-.096,.0,"a3a39d"],[-.145,.014,"dfdcd3"]])
  for i in 5:pad(.377+.318*i,side*(width*.5-.029),.074,.053,.019,[[.039,.0,"535f61"],[-.041,.009,"899397"]])
 var mat=StandardMaterial3D.new()
 mat.vertex_color_use_as_albedo=true
 mat.roughness=.64
 mat.albedo_color=Color("d9dce0")
 mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 mesh.set_material(mat)
 var leaf=MeshInstance3D.new()
 leaf.name="OpenL1"
 leaf.layers=2
 leaf.mesh=mesh.commit()
 leaf.position=anchor
 leaf.visibility_range_end=185.
 leaf.visibility_range_end_margin=20.
 if bridge:
  # Stow the open door against the forward bellows. The recessed
  # liner faces the passenger and stays outside the central walkway.
  leaf.rotation.y=PI*.5
  leaf.position=Vector3(limit-width*.5,c.drop,16.235)
  c.add_child(leaf)
  for h in [.81,1.79]:
   c.post(Vector3(limit-.029,c.drop+h,16.33),.043,.172,"737875")
  return
 c.add_child(leaf)
 # Hinges sit above the cut-back forward rail. The lip and the two
 # returns close the reveal between the port skin and the cabin liner.
 var inner=3.44 if nb else 2.61
 for h in [.81,1.79]:
  var pin=Vector3(limit-.26,c.drop+h,16.113)
  c.post(pin,.051,.22,"667076")
  c.box(pin+Vector3(.185,.0,.065),Vector3(.41,.088,.078),"939b9e",c.METAL,-.35)
 for s in [-1.,1.]:
  var edge=Vector3(limit-.019,c.drop+1.023,17.+s*.758)
  c.box(edge+Vector3.RIGHT*((inner-limit)*.5),Vector3(inner-limit+.046,2.084,.147),"dedcd5",c.PANEL)
  c.box(edge-Vector3.RIGHT*.022,Vector3(.046,2.074,.063),"383e40",c.METAL)
 c.box(Vector3((inner+limit)*.5,c.drop+2.073,17.),Vector3(inner-limit+.084,.135,1.654),"dedcd5",c.PANEL)
 c.box(Vector3(limit-.04,c.drop+2.06,17.),Vector3(.042,.067,1.53),"404649",c.METAL)

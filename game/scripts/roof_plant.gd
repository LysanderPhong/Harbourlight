extends RefCounted
# Roof coordinates in the shipped HK02 meshes. Each pad has an inscribed
# clearance of at least 7.8 m on a single horizontal triangle, and no higher
# shell or existing rooftop detail within the 16 x 16 m clearance column.
# The fourth component is a heading in radians. Equipment is decorative.
const SITES={
 "b1742":[
  Vector4(10187.66, 26.509, -35.98, 0.982),
  Vector4(10156.74, 26.509, 10.38, 0.982),
  Vector4(10251.07, 26.509, -93.5, 0.982),
  Vector4(10125.81, 26.509, 56.74, 0.982),
  Vector4(10094.89, 26.509, 103.09, 0.982),
  Vector4(10060.06, 26.509, 61.49, 0.982),
  Vector4(10174.82, 26.509, 114.39, 1.076),
  Vector4(10341.54, 26.509, -77.48, 1.15),
  Vector4(10150.85, 26.509, 158.77, 1.076),
  Vector4(10373.16, 26.509, -132.68, 1.15),
  Vector4(10097.23, 26.509, 155.87, 0.982),
  Vector4(10313.7, 26.509, -168.62, 0.982),
  Vector4(10123.38, 26.509, 200.64, 1.076),
  Vector4(10400.06, 26.509, -192.79, 1.15),
  Vector4(10474.65, 26.509, -244.39, 1.487),
  Vector4(10443.86, 26.509, -278.47, 1.487),
  Vector4(10500.18, 26.509, -282.72, 1.487)],
 "10_-4":[
  Vector4(5690.58, 30.0, -2127.81, 1.053),
  Vector4(5653.21, 30.0, -2149.11, 1.053),
  Vector4(5871.9, 46.8, -1827.14, 0.267),
  Vector4(5848.55, 47.1, -1744.87, 1.089),
  Vector4(5554.79, 47.0, -1776.67, 1.427),
  Vector4(5586.6, 13.52, -1737.74, 0.685)],
 "12_6":[
  Vector4(6844.48, 55.75, 3500.0, 1.413)],
 "b1928":[
  Vector4(6788.94, 47.332, 3563.97, 1.057)],
 "b1231":[
  Vector4(1803.83, 20.576, -9768.08, 1.252),
  Vector4(1848.11, 20.576, -9758.4, 0.628),
  Vector4(1866.11, 20.576, -9810.21, 0.691),
  Vector4(1927.56, 45.205, -9570.98, 1.509),
  Vector4(1808.91, 24.298, -9448.59, 1.088),
  Vector4(1992.29, 22.995, -9502.65, 0.841)],
 "b776":[
  Vector4(-14065.86, 26.819, -16731.28, 0.571),
  Vector4(-14021.03, 26.819, -16728.41, 1.567),
  Vector4(-13956.43, 26.819, -16728.17, 1.567)],
 "b1776":[
  Vector4(-23430.04, 30.834, 680.27, 0.151)]
}

# Signed bay counts along each local axis. The first bay is centered at
# the anchor and a negative count extends the deck in the opposite direction.
# Outer corners checked against the same HK02 triangle and a clear column
# over the entire footprint, including the spaces between the bays.
const BAYS={
 "b1742":[
  Vector2i(2,-2),Vector2i(-2,2),Vector2i(1,3),Vector2i(-2,-3),Vector2i(2,2),
  Vector2i(2,1),Vector2i(1,-2),Vector2i(2,-2),Vector2i(-2,3),Vector2i(2,-2),
  Vector2i(-2,2),Vector2i(-2,2),Vector2i(1,3),Vector2i(2,3),Vector2i(2,1),
  Vector2i(1,3),Vector2i(1,-2)],
 "10_-4":[
  Vector2i(-2,1),Vector2i(1,2),Vector2i(1,1),Vector2i(1,1),Vector2i(-2,1),
  Vector2i(1,-2)],
 "12_6":[Vector2i(1,3)],
 "b1928":[Vector2i(1,1)],
 "b1231":[
  Vector2i(2,1),Vector2i(2,1),Vector2i(1,-2),Vector2i(1,1),Vector2i(1,2),
  Vector2i(1,1)],
 "b776":[Vector2i(2,1),Vector2i(1,-2),Vector2i(1,2)],
 "b1776":[Vector2i(2,1)]
}
const LINKS={"b1742":[Vector2i(1,4),Vector2i(6,8),Vector2i(9,13)],"10_-4":[Vector2i(1,0)]}
const PITCH_X=13.4
const PITCH_Z=8.2

var boxes=[]
var drums=[]
var frame:Transform3D

func setup(city):
 # Reuse the registered material so the light atlas and weather bindings
 # continue to follow the existing renderer. Only upward roof faces retile.
 var roof=city.library.mats.roof
 var detail=roof.get_shader_parameter("detail")
 roof.shader=preload("res://shaders/district_roof.gdshader")
 roof.set_shader_parameter("detail",detail)
 for id in [Vector2i(10,-4),Vector2i(12,6)]:
  if city.high_rises.has(id):
   var key="%d_%d"%[id.x,id.y]
   install(city.high_rises[id],key)

func install(parent,key):
 if not SITES.has(key):return
 build(parent,key)
 boxes.clear()
 drums.clear()

func build(parent,key):
 var sites=SITES[key]
 for link in LINKS.get(key,[]):
  inspection_strip(sites[link.x],sites[link.y])
 for i in sites.size():
  var p=sites[i]
  var bays=BAYS[key][i]
  var row=Transform3D(Basis(Vector3.UP,p.w),Vector3(p.x,p.y,p.z))
  var dx=PITCH_X*(bays.x-signi(bays.x))
  var dz=PITCH_Z*signi(bays.y)
  var rows=absi(bays.y)
  var w=12.9+absf(dx)
  var d=7.2+(rows-1)*PITCH_Z
  var cx=dx*.5
  var cz=dz*(rows-1)*.5
  frame=row
  # Sink the sill into the measured deck, with a walkway between banks.
  slab(cx,.04,cz,w,.12,d,"464e50")
  slab(cx,.13,cz,w-.16,.08,d-.16,"888b85")
  for j in rows-1:
   slab(cx,.18,dz*(j+.5),w-.35,.035,1.34,"c6bb9f")
  if i%4==1:
   frame=row.translated_local(Vector3(cx,0,0))
   lanterns(w-2.)
  else:
   if i%4==2:louvres()
   else:coolers(i%4==0)
   if dx!=0.:
    frame=row.translated_local(Vector3(dx,0,0))
    service_room(11.4,3.6 if i%3==0 else 4.48)
  if rows==3:
   frame=row.translated_local(Vector3(cx,0,dz))
   lanterns(w-2.)
  if rows>1:
   frame=row.translated_local(Vector3(cx,0,dz*(rows-1)))
   if i%3==1:lanterns(w-2.)
   elif i%3==2:service_room(w-1.6,4.24)
   else:air_handlers(w-1.4)
 var unit=BoxMesh.new()
 unit.size=Vector3.ONE
 batch(parent,unit,boxes,"RoofDeck")
 var fan=CylinderMesh.new()
 fan.top_radius=.5
 fan.bottom_radius=.5
 fan.height=1.
 fan.radial_segments=10
 fan.rings=0
 fan.cap_bottom=false
 batch(parent,fan,drums,"CondenserFans")

func batch(parent,mesh,items,title):
 if items.is_empty():return
 var mat=StandardMaterial3D.new()
 mat.vertex_color_use_as_albedo=true
 mat.roughness=.63
 mat.metallic=.21
 mesh.material=mat
 var multi=MultiMesh.new()
 multi.transform_format=MultiMesh.TRANSFORM_3D
 multi.use_colors=true
 multi.mesh=mesh
 multi.instance_count=items.size()
 for i in items.size():
  multi.set_instance_transform(i,items[i][0])
  multi.set_instance_color(i,items[i][1])
 var group=MultiMeshInstance3D.new()
 group.name=title
 group.layers=2
 group.multimesh=multi
 group.visibility_range_end=1450.
 group.visibility_range_end_margin=120.
 parent.add_child(group)

func slab(x,y,z,w,h,d,paint,tilt=.0):
 var axes=Basis(Vector3.RIGHT,tilt).scaled_local(Vector3(w,h,d))
 boxes.append([frame*Transform3D(axes,Vector3(x,y,z)),Color(paint)])

func rotor(x,y,z,diameter,paint):
 var shape=Basis.from_scale(Vector3(diameter,.09,diameter))
 drums.append([frame*Transform3D(shape,Vector3(x,y,z)),Color(paint)])

func coolers(tall):
 # Paired condenser racks, raised cowls and return duct.
 var h=1.92 if tall else 1.38
 for side in [-1.,1.]:
  var z=side*1.63
  slab(-.91,.17+h*.5,z,8.45,h,2.28,"65747b")
  slab(-.91,.21+h,z,8.58,.12,2.39,"c8c9bd")
  for j in 4:
   var x=-4.05+j*2.08
   rotor(x,h+.30,z,1.69,"4e6068")
   rotor(x,h+.38,z,1.41,"233540")
   rotor(x,h+.46,z,.38,"9aa1a1")
   slab(x+.98,.17+h*.5,z+side*1.14,.10,h,.09,"bcc2bf")
  slab(3.92,.75,z,1.3,.58,.88,"a7b1b2")
 slab(5.04,.86,0,1.56,1.4,4.65,"808988")
 slab(5.04,1.62,0,1.67,.13,4.82,"b1bbb9")

func inspection_strip(a,b):
 # Three straight runs on the depot podium and one on a Kwun Tong roof.
 # A thin coating sits above the roof but below the equipment plinths.
 var p=Vector3(a.x,a.y,a.z)
 var dir=Vector3(b.x,b.y,b.z)-p
 frame=Transform3D(Basis(Vector3.UP,atan2(-dir.z,dir.x)),p+dir*.5)
 slab(0,.02,0,dir.length(),.06,2.32,"777971")
 slab(0,.055,0,dir.length(),.026,1.91,"b1ab99")

func service_room(w,h):
 # Recessed vent panels under a projecting cap with a dark fascia.
 slab(0,.17+h*.5,0,w,h,5.47,"9e9d8d")
 slab(0,h+.22,0,w+.23,.19,5.69,"49565b")
 slab(0,h+.36,0,w+.54,.12,5.97,"b6bdbb")
 for side in [-1.,1.]:
  slab(-w*.15,h*.51,side*2.75,w*.56,h*.59,.06,"35454a")
  for j in 5:slab(-w*.15,h*(.27+j*.12),side*2.82,w*.57,.11,.18,"75888b")
  slab(w*.32,1.26,side*2.75,1.66,2.2,.08,"4e646b")
  slab(w*.32,2.4,side*2.94,1.94,.13,.58,"d2cbbc")
 for j in 6:
  slab(w*(j-2.5)/6.,h+.46,0,.09,.09,5.95,"d3d7d0")
 slab(-w*.26,h+.62,0,2.68,.4,2.44,"718184")
 slab(-w*.26,h+.86,0,2.91,.11,2.68,"c6c8bd")

func air_handlers(w):
 # A raised supply duct and short feeders break up long condenser banks.
 var count=4 if w>15. else 2
 slab(0,.94,2.04,w,.83,1.01,"a3b3b7")
 for j in count:
  var x=w*((float(j)+.5)/count-.5)
  slab(x,1.18,-.8,4.58,2.03,3.54,"53696f")
  slab(x,2.25,-.8,4.77,.15,3.68,"bac2bf")
  slab(x,.94,1.29,1.16,.82,1.26,"94a2a3")
  slab(x,.35,2.04,.49,.38,1.31,"707978")
  for side in [-1.,1.]:
   rotor(x+side*1.08,2.36,-.8,1.87,"314653")
   rotor(x+side*1.08,2.44,-.8,.44,"899596")

func lanterns(w):
 # Low northlight monitors with paired roof slopes.
 var ribs=ceili(w/3.1)
 for i in 3:
  var z=2.12*(i-1)
  slab(0,.51,z,w,.69,1.84,"64777c")
  for side in [-1.,1.]:
   slab(0,.98,z+side*.46,w+.04,.12,.99,"496975" if side<0 else "8aa3aa",side*.32)
   for j in ribs+1:
    slab((w-.16)*(float(j)/ribs-.5),1.05,z+side*.46,.085,.092,1.01,"c1cace",side*.32)
  slab(0,1.18,z,w+.14,.10,.135,"c9d3d6")

func louvres():
 for i in 2:
  var x=-2.94+5.88*i
  slab(x,1.32,0,4.93,2.32,4.88,"758488")
  slab(x,2.52,0,5.24,.18,5.22,"c5c5bc")
  for s in [-1.,1.]:
   slab(x,1.43,2.44*s,4.48,1.49,.094,"31434a")
   for j in 6:slab(x,.81+j*.25,2.54*s,4.49,.085,.17,"9ba8a7")
  slab(x,2.69,.14,2.4,.21,2.32,"455962")
  for j in 6:slab(x,2.82,-.87+j*.4,2.34,.12,.16,"8a9f9e")

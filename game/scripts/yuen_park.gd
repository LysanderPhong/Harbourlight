extends "res://scripts/suburb_partner/street.gd"

# Northwest Yuen Long. All coordinates below are in metres relative to the
# light rail reservation. The two gardens end at the surveyed through paths.
const BASE=Vector2(-14886.,-16556.)
const COPPER="936745"
const FRAME="33433e"
const SEAT="b17745"
var route=[]
var local_paths={}
var stems=[]
var finishers={}
var rock={}
var contour_trails=false
var dice=RandomNumberGenerator.new()

# Input records are (absolute x,z,scale,species). Keep individual plantings
# out of the scene tree and use the same canopy models as suburban streets.
static func plant(city0,parent:Node3D,records:Array):
 var groups=[[],[],[]]
 var inv=parent.global_transform.affine_inverse() if parent.is_inside_tree() else parent.transform.affine_inverse()
 for v in records:
  var species=clampi(int(v.w),0,2)
  var angle=fposmod(v.x*.831+v.y*.31,TAU)
  var height=v.z*(1.+sin(v.x*.74+v.y*.59)*.126)
  var y=city0.ground(v.x,v.y)-(.036 if species==2 else .069)
  var frame0=Basis(Vector3.UP,angle).scaled_local(Vector3(v.z,height,v.z*.943))
  groups[species].append(inv*Transform3D(frame0,Vector3(v.x,y,v.y)))
 for i in 3:
  if groups[i].is_empty():continue
  for lod in (1 if i==2 else 2):
   var stem=["plane0","plane1","shrub"][i]+("d" if lod else "")
   var mm=MultiMesh.new()
   mm.transform_format=MultiMesh.TRANSFORM_3D
   mm.mesh=city0.library.model(stem)
   mm.instance_count=groups[i].size()
   for j in mm.instance_count:mm.set_instance_transform(j,groups[i][j])
   var crown=MultiMeshInstance3D.new()
   crown.name="Copse_"+stem
   crown.layers=2
   crown.multimesh=mm
   crown.visibility_range_begin=151. if lod else 0.
   crown.visibility_range_end=479. if lod else 151.
   crown.visibility_range_end_margin=18. if lod else 0.
   if lod:crown.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   parent.add_child(crown)

static func install(city0,parent:Node3D):
 var garden=new()
 garden.name="TerraceGardens"
 parent.add_child(garden)
 garden.city=city0
 garden.bank=city0.library
 garden.origin=BASE
 garden.global_position=Vector3(BASE.x,.0,BASE.y)
 garden.body=StaticBody3D.new()
 garden.body.collision_mask=0
 garden.body.collision_layer=1
 garden.add_child(garden.body)
 garden.compose()
 return garden

func elevation(v:Vector2)->float:
 if not contour_trails:return city.ground(origin.x+v.x,origin.y+v.y)
 if not rock.has(v):rock[v]=city.ground(origin.x+v.x,origin.y+v.y)
 return rock[v]

func place(v:Vector2,yaw:float=0.):
 frame=Transform3D(Basis(UP,yaw),Vector3(v.x,elevation(v)+.044,v.y))

# Split the paving at the terrain grid's X, Z and diagonal creases. Large
# corner quads can otherwise bridge the hillside or disappear into it.
func grade_polygon(poly:Array,kind:String,lift:float,tint:Color,axis:int=0):
 for j in range(axis,3):
  var axis2=[Vector2.RIGHT,Vector2.DOWN,Vector2.ONE][j]
  var lo=INF
  var hi=-INF
  for p in poly:
   var m=axis2.dot(p)
   lo=minf(lo,m)
   hi=maxf(hi,m)
  var offset=fposmod(-origin.dot(axis2),12.)
  var stop=offset+12.*ceilf((lo+.001-offset)/12.)
  if stop>hi-.001:continue
  var a=[]
  var b=[]
  var prev:Vector2=poly[-1]
  var last=axis2.dot(prev)-stop
  for p in poly:
   var delta=axis2.dot(p)-stop
   if delta*last<0.:
    var point=prev.lerp(p,last/(last-delta))
    a.append(point)
    b.append(point)
   if delta<=.0:a.append(p)
   if delta>=.0:b.append(p)
   prev=p
   last=delta
  if a.size()>2:grade_polygon(a,kind,lift,tint,j+1)
  if b.size()>2:grade_polygon(b,kind,lift,tint,j)
  return
 if not paving.has(kind):
  var chart=SurfaceTool.new()
  chart.begin(Mesh.PRIMITIVE_TRIANGLES)
  paving[kind]=chart
 var st:SurfaceTool=paving[kind]
 var coords=[]
 for p in poly:coords.append(Vector3(p.x,elevation(p)+lift,p.y))
 for k in range(1,coords.size()-1):
  var normal:Vector3=(coords[k+1]-coords[0]).cross(coords[k]-coords[0])
  if normal.length_squared()<.00000001:continue
  var order=[0,k,k+1]
  if normal.y<.0:
   order=[0,k+1,k]
   normal=-normal
  normal=normal.normalized()
  for m in order:
   st.set_normal(normal)
   st.set_uv(poly[m]*(.157 if kind=="sward" else .411))
   st.set_color(tint)
   st.add_vertex(coords[m])

func material(kind):
 if kind not in ["sward","aggregate"]:return super.material(kind)
 if finishers.has(kind):return finishers[kind]
 var mat=StandardMaterial3D.new()
 mat.vertex_color_use_as_albedo=true
 mat.roughness=.947
 mat.metallic_specular=.127
 mat.albedo_texture=bank.tex("aerial_grass_rock_diff.jpg" if kind=="sward" else "granite_tile_03_diff.jpg")
 mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
 if kind=="aggregate":
  mat.normal_enabled=true
  mat.normal_texture=bank.tex("granite_tile_03_nor_gl.jpg")
  mat.normal_scale=.58
 finishers[kind]=mat
 return mat

func lawn(x,z,w,d):
 grade_polygon([Vector2(x,z),Vector2(x+w,z),Vector2(x+w,z+d),Vector2(x,z+d)],"sward",.014,Color("c7ec96"))

func trail(points:Array,width:float,lift:float):
 var path=Curve2D.new()
 for i in points.size():
  var dir=points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)]
  path.add_point(points[i],-dir*.145,dir*.145)
 path.bake_interval=1.56
 var baked=path.get_baked_points()
 var rows=baked
 # Retain every bend but skip almost collinear intermediate samples.
 if contour_trails:
  rows=PackedVector2Array([baked[0]])
  for j in range(1,baked.size()-1):
   var a=rows[-1]
   var b=baked[j+1]
   if a.distance_squared_to(b)>15.21 or Geometry2D.get_closest_point_to_segment(baked[j],a,b).distance_squared_to(baked[j])>.002025:rows.append(baked[j])
  rows.append(baked[-1])
 var old=[]
 for i in rows.size():
  var normal=(rows[mini(i+1,rows.size()-1)]-rows[maxi(i-1,0)]).normalized().orthogonal()
  var ends=[rows[i]-normal*width,rows[i]-normal*(width-.133),rows[i]+normal*(width-.133),rows[i]+normal*width]
  if i:
   route.append([rows[i-1],rows[i],width])
   for k in 3:
    grade_polygon([old[k],old[k+1],ends[k+1],ends[k]],"aggregate",lift,Color("fff1d3") if k==1 else Color("b38e63"))
  old=ends

func widening(v:Vector2,r:float):
 route.append([v,v,r])
 var fan=[]
 for i in 24:fan.append(v+Vector2.RIGHT.rotated(TAU*i/24.)*r)
 grade_polygon(fan,"aggregate",.045,Color("e3c8a3"))

func at_path(p:Vector2,gap:float)->bool:
 if local_paths.is_empty():index_routes()
 var key=Vector2i((p*.125).floor())
 for row in local_paths.get(key,[]):
  var pt=row[0] if row[0]==row[1] else Geometry2D.get_closest_point_to_segment(p,row[0],row[1])
  if pt.distance_squared_to(p)<(row[2]+gap)*(row[2]+gap):return true
 return false

func footing(x:float,z:float,top:float,w:float,d:float,tint:String):
 var loc=frame*Vector3(x,top,z)
 var base=elevation(Vector2(loc.x,loc.z))-frame.origin.y-.19
 var height=top-base
 if height>.01:box(x,top-.5*height,z,w,height,d,tint,false,"metal")

func bench_at(v:Vector2,yaw:float):
 place(v,yaw)
 for x in [-.782,.782]:
  footing(x,.0,.39,.09,.491,FRAME)
  box(x,.636,-.224,.079,.559,.068,FRAME,false,"metal")
  box(x,.631,.0,.059,.042,.492,FRAME,false,"metal")
  box(x,.52,.192,.052,.247,.048,FRAME,false,"metal")
 for j in 5:box(.0,.433,j*.107-.209,1.917,.061,.095,SEAT,false,"wood")
 for j in 3:box(.0,.631+j*.118,-.186,1.908,.098,.044,SEAT,false,"wood")
 block(frame*Transform3D(Basis.IDENTITY,Vector3(0,.415,0)),Vector3(1.903,.902,.538))

func trellis(v:Vector2):
 place(v)
 for x in [-3.12,.0,3.12]:
  for z in [-2.105,2.105]:
   footing(x,z,3.074,.136,.136,FRAME)
   block(frame*Transform3D(Basis.IDENTITY,Vector3(x,1.408,z)),Vector3(.153,3.501,.153))
   for s in [-1.,1.]:bar(Vector3(x,2.271,z),Vector3(x+.687*s,3.059,z),.039,COPPER)
 for z in [-2.105,2.105]:
  box(.0,3.079,z,7.88,.167,.15,FRAME,false,"metal")
  box(.0,2.99,z,7.29,.026,.039,"ffdfa0",false,"lit")
 for j in 31:
  var x=(j-15)*.249
  var depth=5.59+.53*sin(x*.792)
  box(x,3.239,.262*sin(x*.792),.118,.199,depth,SEAT,false,"wood")
 for x in [-1.52,1.52]:
  bench_at(v+Vector2(x,-1.735),.0)

func chess(v:Vector2):
 place(v)
 footing(.0,.0,.74,.261,.261,FRAME)
 box(.0,.754,.0,1.07,.096,1.07,"bc9f79",false,"stone")
 for i in 9:
  box((i-4)*.083,.805,.0,.005,.005,.748,FRAME)
  box(.0,.805,(i-4.5)*.083,.664,.005,.005,FRAME)
 box(.0,.805,.374,.664,.005,.005,FRAME)
 block(frame*Transform3D(Basis.IDENTITY,Vector3(.0,.4,.0)),Vector3(1.05,.81,1.05))
 for x in [-.92,.92]:
  var seat_at=frame*Vector3(x,.0,.0)
  var rise=elevation(Vector2(seat_at.x,seat_at.z))-frame.origin.y+.463
  footing(x,.0,rise,.32,.32,FRAME)
  box(x,rise,.0,.457,.074,.457,SEAT,false,"wood")
  block(frame*Transform3D(Basis.IDENTITY,Vector3(x,rise-.239,.0)),Vector3(.44,.54,.44))

func lantern(v:Vector2):
 place(v)
 footing(.0,.0,.684,.097,.097,FRAME)
 box(.0,.762,.0,.096,.155,.096,"ffe6b1",false,"lit")
 box(.0,.846,.0,.135,.039,.135,FRAME,false,"metal")
 block(frame*Transform3D(Basis.IDENTITY,Vector3(0,.412,0)),Vector3(.11,.93,.11))

func index_routes():
 for row in route:
  var key=Vector2i((row[0]*.125).floor())
  for x in range(-1,2):
   for y in range(-1,2):
    var cell=key+Vector2i(x,y)
    if not local_paths.has(cell):local_paths[cell]=[]
    local_paths[cell].append(row)

func arboretum():
 var sites=[Vector2(14,-18),Vector2(24,-18),Vector2(39,-19),Vector2(35,-24),Vector2(18,-29),
            Vector2(13,-36),Vector2(28,-37),Vector2(39,-40),Vector2(18,-45),Vector2(33,-48),
            Vector2(13,-55),Vector2(24,-56),Vector2(39,-56),Vector2(18,-60),Vector2(35,-62),
            Vector2(14,-68),Vector2(28,-68),Vector2(39,-73),Vector2(23,-75),Vector2(33,-76),
            Vector2(51,-18),Vector2(64,-19),Vector2(75,-19),Vector2(86,-19),Vector2(53,-28),
            Vector2(67,-29),Vector2(79,-29),Vector2(87,-27),Vector2(53,-36),Vector2(70,-36),
            Vector2(83,-36),Vector2(50,-44),Vector2(61,-44),Vector2(76,-45),Vector2(97,-44),
            Vector2(54,-53),Vector2(66,-54),Vector2(76,-54),Vector2(88,-54),Vector2(101,-54)]
 var seed0=0
 for site in sites:
  var found=false
  for j in 13:
   var v=site+Vector2.from_angle(float(j)*2.4)*(.24*j)
   if at_path(v,1.45):continue
   if v.x<12.65 or (v.x>41.58 and v.x<49.61) or v.y> -16.5:continue
   if v.x>46. and (v.y< -56.4 or (v.x>89. and v.y> -41.7)):continue
   var too_close=false
   for other in stems:
    var delta=Vector2(other.x,other.y)-BASE-v
    if other.w<2. and delta.length_squared()<26.:too_close=true
   if too_close:continue
   var size=dice.randf_range(.784,1.239)
   stems.append(Vector4(BASE.x+v.x,BASE.y+v.y,size,seed0%2))
   block(Transform3D(Basis.IDENTITY,Vector3(v.x,elevation(v)+1.227,v.y)),Vector3(.385,2.64,.385)*size)
   for k in 5:
    var nearby=v+Vector2.from_angle(seed0*.69+2.4*k)*dice.randf_range(.87,2.496)
    if at_path(nearby,.491):continue
    if nearby.x<12.1 or (nearby.x>42.45 and nearby.x<48.65) or nearby.y> -15.8:continue
    if nearby.x>46. and (nearby.y< -57. or (nearby.x>90. and nearby.y> -41.)):continue
    stems.append(Vector4(BASE.x+nearby.x,BASE.y+nearby.y,dice.randf_range(.341,.84),2))
   found=true
   break
  if found:seed0+=1
 plant(city,self,stems)
 local_paths.clear()

func compose():
 contour_trails=true
 dice.seed=721948
 lawn(11.62,-79.53,31.53,64.03)
 lawn(47.93,-58.42,60.37,17.31)
 lawn(47.93,-41.11,42.18,26.94)
 trail([Vector2(11.12,-24.4),Vector2(19,-23.35),Vector2(28.7,-25.4),Vector2(35,-31.6),Vector2(43.59,-33.1)],1.43,.036)
 trail([Vector2(18.01,-15.55),Vector2(19.47,-19.6),Vector2(19,-23.35)],1.17,.04)
 trail([Vector2(35,-31.6),Vector2(28,-32.7),Vector2(19,-36),Vector2(19.6,-40.3),Vector2(29.12,-44.2),
         Vector2(32.17,-49.8),Vector2(25.72,-51.4),Vector2(18.78,-51.74),Vector2(16.9,-56.8),Vector2(23.8,-61.9),
         Vector2(34.97,-65.6),Vector2(44.73,-68.25)],1.133,.039)
 trail([Vector2(47.51,-33.1),Vector2(55.48,-32.5),Vector2(62.8,-35.2),Vector2(64.4,-42.3),
         Vector2(72,-47.6),Vector2(82,-47.1),Vector2(92.15,-48.81),Vector2(101.4,-47.1)],1.27,.037)
 trail([Vector2(47.59,-20.5),Vector2(54.38,-21.42),Vector2(62.32,-24.74),Vector2(72.4,-24.21),
         Vector2(78.47,-21.47),Vector2(80.21,-13.72)],1.43,.036)
 trail([Vector2(62.32,-24.74),Vector2(61.5,-29.98),Vector2(62.8,-35.2)],1.177,.039)
 trail([Vector2(72.4,-24.21),Vector2(82.5,-30.42),Vector2(88.27,-34.95),Vector2(88.91,-44.61),
         Vector2(92.15,-48.81)],1.083,.039)
 for v in [Vector2(26.17,-25.01),Vector2(28.55,-44.57),Vector2(33.23,-65.46),Vector2(62.6,-34.14),Vector2(73.25,-24.76),Vector2(101.4,-47.1)]:
  widening(v,3.29)
 widening(Vector2(82.,-47.1),5.01)
 bench_at(Vector2(26.24,-27.27),.27)
 bench_at(Vector2(27.65,-46.73),.37)
 bench_at(Vector2(32.88,-67.72),.22)
 bench_at(Vector2(60.27,-35.87),.98)
 bench_at(Vector2(74.16,-27.07),-.29)
 bench_at(Vector2(103.52,-47.16),-1.54)
 trellis(Vector2(82.,-47.1))
 chess(Vector2(81.41,-44.1))
 for v in [Vector2(16.26,-20.81),Vector2(33,-26.65),Vector2(21.24,-38.42),Vector2(29.55,-53.22),
           Vector2(35.92,-63.94),Vector2(57.6,-30.86),Vector2(55.22,-19.62),Vector2(70.69,-21.65),
           Vector2(87.1,-36.4),Vector2(69.06,-43.41),Vector2(95.76,-45.97)]:lantern(v)
 arboretum()
 finish()
 rock.clear()

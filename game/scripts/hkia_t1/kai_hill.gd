extends RefCounted
# Local X points along the last straight leg of the 13 approach.
var mark:Vector3
var frame:Basis
var site
var rng=RandomNumberGenerator.new()
const TILE=3.28
const RUN=.83147
const RISE=.55557
const W=16.4
const LOW=20.
const BASE=65.
const CENTER=Vector3(1491.,3.697,-4410.)
const TOE=169.
const CELL=1.85
const N=188
# These 13 polygons intersect the reconstructed relief in structures.hkd.
const CLEARED=[221042884,922423559,428908102,428908103,444208960,444230106,563537545,114127075,114127078,1551978475,1551978476,1551978477,1551978521]
static func contains(x,z,pad=.0):
 if absf(x-CENTER.x)>148.+pad or absf(z-CENTER.z)>TOE+pad:return false
 return Vector2((x-CENTER.x)/(148.+pad),(z-CENTER.z)/(TOE+pad)).length_squared()<1.

var heights=PackedFloat32Array()

func surface(x,z,base):
 if heights.is_empty() or absf(x-CENTER.x)>TOE or absf(z-CENTER.z)>TOE:return base
 var v=frame.transposed()*(Vector3(x,CENTER.y,z)-CENTER)
 if v.length_squared()>=TOE*TOE:return base
 var tx=v.x/CELL+N*.5
 var tz=v.z/CELL+N*.5
 var i=floori(tx)
 var j=floori(tz)
 var a=i*(N+1)+j
 var dx=tx-i
 var dz=tz-j
 var h=heights[a+N+1]*dx+heights[a+1]*dz+heights[a]*(1.-dx-dz)
 if dx+dz>1.:h=heights[a+1]*(1.-dx)+heights[a+N+1]*(1.-dz)+heights[a+N+2]*(dx+dz-1.)
 if absf(v.x)<8. and absf(v.z)<6.5:h=maxf(h,64.2)
 for p in [Vector2(-v.x,v.z),Vector2(v.z,v.x)]:
  if absf(p.y)<W and p.x>BASE-19.68*RUN and p.x<BASE:h=maxf(h,LOW+(BASE-p.x)*RISE/RUN+.21)
 return maxf(base,CENTER.y+h)

# Each spur has a steeper shoulder, easing down to zero grade at
# the toe. Different bearings and lengths keep ravines between them.
func ridge(x,z,w,d):
 var dist=sqrt(x*x/(w*w)+z*z/(d*d)+.001)
 return pow(maxf(1.-dist,.0),1.83)

func height(x,z):
 var world=frame*Vector3(x,.0,z)
 var r=Vector2(world.x/148.,world.z/169.).length()
 var a=x+.42*z+4.*sin(.06*z)
 var b=z-.32*x
 var crest=68.*ridge(a,b,139.,186.)
 var west=47.*ridge(a+29.,b+29.,108.,136.)
 var north=34.*ridge(x-29.+.21*z,z+68.,92.,102.)
 var east=28.*ridge(x-65.-.25*z,z-24.,94.,102.)
 var south=19.*ridge(x+55.-.25*z,z-64.,82.,95.)
 var y=pow(pow(crest,4.)+pow(west,4.)+pow(north,4.)+pow(east,4.)+pow(south,4.),.25)
 var strata=sin(z*.102+.7)*cos(x*.08)*1.36+sin((x+z)*.127)*.63+cos((x-z)*.24)*.32
 y+=strata*smoothstep(1.,12.,y)
 if absf(x)<8. and absf(z)<6.5:y=maxf(y,63.9)
 for p in [Vector2(-x,z),Vector2(z,x)]:
  if p.x<18.:continue
  var blend=smoothstep(18.,47.,p.x)*(1.-smoothstep(18.,45.,absf(p.y)))
  var face=LOW-.39+(BASE-p.x)*RISE/RUN
  if p.x>BASE:face=(LOW-.39)*pow(maxf(1.-(p.x-BASE)/60.,.0),2.)
  y=lerpf(y,face,blend*(1.-smoothstep(73.,112.,p.x)))
 y-=3.96*(1.-smoothstep(.0,9.,y))
 return lerpf(y,-4.3,smoothstep(.75,1.,r))

func place(x,y,z):
 return mark+frame*Vector3(x,y,z)

func build(k,g):
 site=k
 rng.seed=130731
 mark=CENTER
 var aim=mark-k.bend(k.TURN)
 frame=Basis(Vector3.UP,atan2(-aim.z,aim.x))
 var ground=SurfaceTool.new()
 ground.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in N+1:
  for j in N+1:
   var x=(i-N*.5)*CELL
   var z=(j-N*.5)*CELL
   var y=height(x,z)
   heights.append(y)
   var n=Vector3(height(x-1.,z)-height(x+1.,z),2.,height(x,z-1.)-height(x,z+1.)).normalized()
   var tint=Color("35442a").lerp(Color("7b844f"),.48+.19*sin(.27*x+.12*z)+rng.randf_range(-.23,.23))
   ground.set_color(tint.lerp(Color("756953"),1.-smoothstep(.43,.79,n.y)).srgb_to_linear())
   ground.set_normal(frame*n)
   ground.add_vertex(place(x,y,z))
   if i*j>0:
    var a=(i-1)*(N+1)+j-1
    for v in [a,a+N+1,a+1,a+1,a+N+1,a+N+2]:ground.add_index(v)
 var mat=ShaderMaterial.new()
 mat.shader=preload("res://shaders/kai_hill.gdshader")
 mat.set_shader_parameter("stone",g.bank.tex("aerial_grass_rock_diff.jpg"))
 ground.set_material(mat)
 var hill=MeshInstance3D.new()
 hill.mesh=ground.commit()
 hill.layers=2
 k.add_child(hill)
 var tree_sites=[]
 for i in 5040:
  var x=rng.randf_range(-150.,150.)
  var z=rng.randf_range(-169.,169.)
  var root=place(x,.0,z)
  if not contains(root.x,root.z):continue
  if absf(x)<11. and absf(z)<12.:continue
  # Keep both faces visible from the flight path.
  if (absf(z)<20. and x< -43. and x> -93.) or (absf(x)<20. and z>43. and z<93.):continue
  tree_sites.append([root.x,root.z])
 plant(k,g,tree_sites)
 for side in 2:panel(frame*Basis(Vector3.UP,side*PI*.5))
 k.box(place(0.,63.96,0.),Vector3(16.,.48,13.),"928875",frame)
 k.box(place(0.,65.69,0.),Vector3(7.,3.,5.),"d3cbb9",frame)
 for i in 5:k.box(place(1.,68.1+i*1.72,1.),Vector3(.36,1.73,.36),"da493b" if i%2 else "ece5cf",frame)

func panel(face):
 var slope=face*Basis(Vector3.BACK,atan2(RISE,RUN))
 var toe=mark+face*Vector3(-BASE,LOW,0.)
 site.box(toe+slope*Vector3(9.84,-.85,0.),Vector3(20.42,1.7,34.),"8b857a",slope)
 for i in 6:
  for j in 10:
   var shade=["c52b20","dd3328","d53523"] if (i+j)%2 else ["efedde","fff8e9","f8f4e6"]
   site.box(toe+slope*Vector3((i+.5)*TILE,.06,(j-4.5)*TILE),Vector3(TILE-.012,.15,TILE-.012),shade[rng.randi_range(0,2)],slope)
 for side in [-1.,1.]:
  site.box(toe+slope*Vector3(9.84,.12,side*(W+.28)),Vector3(20.3,.45,.48),"d5cdb9",slope)
  for i in 62:
   site.box(toe+slope.x*i*.317+face.z*side*17.61,Vector3(.53,.38,1.28),"97948c",face)
 var edge=toe+slope.x*19.68
 site.box(edge+face*Vector3(.49,-1.,0.),Vector3(2.3,2.4,36.),"afa696",face)
 for j in range(-9,10):site.box(edge+face*Vector3(-.55,.79,2.*j),Vector3(.085,1.15,.085),"525855",face)
 for h in [.69,1.34]:site.box(edge+face*Vector3(-.55,h,0.),Vector3(.075,.075,36.),"e1e1d9",face)

func plant(k,g,tree_sites):
 var forest=MultiMesh.new()
 forest.transform_format=MultiMesh.TRANSFORM_3D
 forest.use_custom_data=true
 forest.mesh=g.bank.model("treetop")
 forest.instance_count=tree_sites.size()
 # Share one CPU buffer with woodland and headless clearance tests.
 var trees=PackedFloat32Array()
 trees.resize(tree_sites.size()*16)
 for i in tree_sites.size():
  var x=tree_sites[i][0]
  var z=tree_sites[i][1]
  var local=frame.transposed()*(Vector3(x,CENTER.y,z)-CENTER)
  var y=surface(x,z,g.city.ground(x,z))
  var n=Vector3.UP
  if contains(x,z):
   n=frame*Vector3(height(local.x-1.,local.z)-height(local.x+1.,local.z),2.,height(local.x,local.z-1.)-height(local.x,local.z+1.)).normalized()
  var vigor=rng.randf()
  var h=clampf(8.4+2.2*cos(x*.078-z*.048)+1.36*sin(z*.147)+rng.randf_range(-2.,2.),5.6,12.6)
  if x>1780.:h=minf(h,7.8)
  if (local.x< -40. and absf(local.z)<24.) or (local.z>40. and absf(local.x)<24.):h*=.66
  var tf=Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(.79,1.,.79)*h),Vector3(x,y-.16,z))
  var b=tf.basis
  var p=tf.origin
  var values=[b.x.x,b.y.x,b.z.x,p.x,b.x.y,b.y.y,b.z.y,p.y,b.x.z,b.y.z,b.z.z,p.z,n.x,n.y,n.z,vigor]
  for j in 16:trees[i*16+j]=values[j]
 forest.buffer=trees
 var grove=MultiMeshInstance3D.new()
 grove.layers=2
 grove.multimesh=forest
 grove.visibility_range_end=4500.
 grove.visibility_range_end_margin=240.
 k.add_child(grove)
 grove.set_instance_shader_parameter("closed_canopy",1.)
 g.city.region.woods.remember("kai"+str(grove.get_instance_id()),Vector2(920.,-4600.),1180.,trees)
 k.set_meta("kai_trees",k.get_meta("kai_trees",0)+tree_sites.size())

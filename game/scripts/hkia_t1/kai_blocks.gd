extends RefCounted
# The original infill omitted side streets. Intersect each oriented footprint
# expanded by 35 cm with world/paving road triangles, then trim the obstructing
# edge(s) in whole metres. A cut shifts the centre by half the signed distance
# in local X/Z and can never expand the parcel. Zero means the remaining lot
# is under 9 m wide/deep or less than half its area. Key by cm, not row ID.
const ROAD_CUTS={
 Vector2i(-153197,-376114):Vector2.ZERO, Vector2i(-151687,-375114):Vector2.ZERO,
 Vector2i(-148281,-410133):Vector2.ZERO, Vector2i(-147734,-371423):Vector2(0,8),
 Vector2i(-147282,-382384):Vector2(0,-4), Vector2i(-146719,-409342):Vector2(0,4),
 Vector2i(-146024,-381081):Vector2(0,-4), Vector2i(-144913,-357152):Vector2(-6,0),
 Vector2i(-144005,-379364):Vector2(0,-3), Vector2i(-143271,-426453):Vector2.ZERO,
 Vector2i(-143194,-372176):Vector2(-9,0), Vector2i(-142602,-354859):Vector2.ZERO,
 Vector2i(-141911,-419115):Vector2(2,0), Vector2i(-141577,-377593):Vector2.ZERO,
 Vector2i(-141241,-369406):Vector2(0,2), Vector2i(-140350,-376278):Vector2(0,2),
 Vector2i(-139306,-431359):Vector2.ZERO, Vector2i(-138765,-448737):Vector2.ZERO,
 Vector2i(-134178,-430118):Vector2(0,-5), Vector2i(-134063,-370595):Vector2(0,2),
 Vector2i(-132786,-369261):Vector2.ZERO, Vector2i(-127534,-399681):Vector2(-3,0),
 Vector2i(-122636,-351350):Vector2.ZERO, Vector2i(-120485,-349714):Vector2(-6,0),
 Vector2i(-119331,-392654):Vector2(-2,0), Vector2i(-111498,-419286):Vector2(3,0),
 Vector2i(-108030,-393099):Vector2.ZERO, Vector2i(-104721,-397149):Vector2.ZERO,
 Vector2i(-103504,-398540):Vector2.ZERO, Vector2i(-101774,-400302):Vector2.ZERO,
 Vector2i(-100846,-401873):Vector2.ZERO, Vector2i(-77899,-456557):Vector2(0,-1),
 Vector2i(-49753,-433558):Vector2.ZERO, Vector2i(-48308,-432481):Vector2.ZERO,
 Vector2i(-18499,-424370):Vector2(-1,-6), Vector2i(-17242,-423067):Vector2.ZERO,
 Vector2i(-15668,-430138):Vector2.ZERO, Vector2i(-15445,-446828):Vector2(0,1),
 Vector2i(-12402,-431826):Vector2.ZERO, Vector2i(-8234,-428393):Vector2.ZERO,
 Vector2i(-7746,-456034):Vector2(0,2), Vector2i(-1524,-430302):Vector2.ZERO,
 Vector2i(1042,-416400):Vector2.ZERO, Vector2i(2821,-440290):Vector2(0,8),
 Vector2i(8084,-406327):Vector2.ZERO, Vector2i(9988,-451462):Vector2(6,2),
 Vector2i(10012,-405858):Vector2.ZERO, Vector2i(17129,-431410):Vector2.ZERO,
 Vector2i(19530,-377982):Vector2.ZERO, Vector2i(19879,-376190):Vector2(-5,0),
 Vector2i(19893,-365332):Vector2(0,-5), Vector2i(19957,-367112):Vector2(0,-4),
 Vector2i(20009,-363536):Vector2(0,-5), Vector2i(23985,-405212):Vector2.ZERO,
 Vector2i(28575,-450896):Vector2(0,6), Vector2i(30042,-448417):Vector2(-2,3),
 Vector2i(40089,-349887):Vector2(3,0), Vector2i(50781,-425418):Vector2(-1,0),
 Vector2i(66541,-441848):Vector2(3,0), Vector2i(67373,-433869):Vector2.ZERO,
 Vector2i(67723,-435646):Vector2.ZERO, Vector2i(67762,-354893):Vector2.ZERO,
 Vector2i(67873,-437440):Vector2(-3,0), Vector2i(78639,-456270):Vector2(4,0),
 Vector2i(86096,-377488):Vector2.ZERO, Vector2i(95312,-356340):Vector2(-1,0),
 Vector2i(106859,-364917):Vector2.ZERO, Vector2i(119133,-439383):Vector2(0,-2),
 Vector2i(119575,-446929):Vector2(1,0), Vector2i(125635,-396392):Vector2.ZERO,
 Vector2i(130436,-430760):Vector2(3,0), Vector2i(132662,-456700):Vector2(-2,0),
 Vector2i(157817,-393916):Vector2.ZERO, Vector2i(160076,-430642):Vector2.ZERO,
 Vector2i(172095,-435000):Vector2.ZERO, Vector2i(178037,-392950):Vector2(-1,0),
 Vector2i(181119,-425764):Vector2.ZERO, Vector2i(182128,-446684):Vector2(-1,0),
 Vector2i(189266,-448813):Vector2(5,0)
}

func build(k,g):
 var plan=g.bank.json_file("res://world/kai_blocks.hkd")
 var sites=[]
 for p in plan[2]:
  if g.city.is_land(p[0],p[1]) and not g.city.in_shell(Vector3(p[0],0.,p[1])):sites.append(p)
 k.hill.plant(k,g,sites)
 var cells={}
 var rng=RandomNumberGenerator.new()
 rng.seed=7098
 var mat=ShaderMaterial.new()
 mat.shader=preload("res://shaders/kai_blocks.gdshader")
 g.bank.mats.kai_homes=mat
 var count=0
 for row in plan[0]:
  var x=row[0]
  var z=row[1]
  if g.city.Checker.contains(x,z,18.):continue
  if z< -4568. or not g.city.is_land(x,z):continue
  var basis=Basis(Vector3.UP,-row[2])
  var width=row[3]
  var depth=row[4]
  var corner=Vector2i(roundi(x*100.),roundi(z*100.))
  if ROAD_CUTS.has(corner):
   var cut=ROAD_CUTS[corner]
   if cut==Vector2.ZERO:continue
   var move=basis*Vector3(cut.x*.5,.0,cut.y*.5)
   x+=move.x
   z+=move.z
   width-=absf(cut.x)
   depth-=absf(cut.y)
   if g.city.Checker.contains(x,z,18.) or not g.city.is_land(x,z):continue
  var floor0=g.city.street_y(x,z)
  var valid=true
  for s in [-1.,1.]:
   for t in [-1.,1.]:
    var p=Vector3(x,0.,z)+basis*Vector3(s*width*.5,0.,t*depth*.5)
    if not g.city.is_land(p.x,p.z) or absf(g.city.street_y(p.x,p.z)-floor0)>1.32 or k.reserved(k.coords(p.x,p.z)):valid=false
  if not valid:continue
  var cap=clampf((2180.-x)*.044,8.,72.)
  var stories=minf(row[5],floor((cap-floor0-3.4)/3.04))
  if stories<3.:continue
  var size=Vector3(width,stories*3.04+1.21,depth)
  var center=Vector3(x,floor0+size.y*.5-1.21,z)
  var id=Vector2i(floori(x/500.),floori(z/500.))
  if not cells.has(id):cells[id]=[]
  cells[id].append([Transform3D(basis.scaled_local(size),center),Color(rng.randf()*512.,rng.randf(),.0)])
  var hit=CollisionShape3D.new()
  hit.shape=BoxShape3D.new()
  hit.shape.size=size
  hit.transform=Transform3D(basis,center)
  k.scene_body.add_child(hit)
  var top=center+Vector3.UP*size.y*.5
  k.box(top+basis*Vector3(-size.x*.22,1.18,1.5),Vector3(4.3,2.36,5.1),"a79e90",basis)
  k.box(top+basis*Vector3(-size.x*.22,2.375,1.5),Vector3(4.52,.16,5.29),"cbc6b5",basis)
  for j in 3:
   k.box(top+basis*Vector3(size.x*.26,.42,1.77*j-2.4),Vector3(1.38,.84,1.15),"8f958f",basis)
  count+=1
 for id in cells:
  var mm=MultiMesh.new()
  mm.transform_format=MultiMesh.TRANSFORM_3D
  mm.use_custom_data=true
  mm.mesh=k.base
  mm.instance_count=cells[id].size()
  for i in mm.instance_count:
   mm.set_instance_transform(i,cells[id][i][0])
   mm.set_instance_custom_data(i,cells[id][i][1])
  var node=MultiMeshInstance3D.new()
  node.multimesh=mm
  node.material_override=mat
  node.layers=2
  node.visibility_range_end=3700.
  node.visibility_range_end_margin=180.
  k.add_child(node)
 var stripes=0
 for row in plan[1]:
  var x=row[0]
  var z=row[1]
  if z< -4588. or not g.city.is_land(x,z):continue
  var y=g.city.street_y(x,z)
  var axis=Basis(Vector3.UP,-row[2])
  var step0=axis.x*1.63
  if absf(g.city.street_y(x+step0.x,z+step0.z)-y)>.105:continue
  k.box(Vector3(x,y+.075,z),Vector3(3.21,.019,.158),"d6d2bd",axis)
  stripes+=1
 k.set_meta("kai_infill",Vector2i(count,stripes))

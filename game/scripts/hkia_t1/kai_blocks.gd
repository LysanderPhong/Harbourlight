extends RefCounted
# The offline lot plan excludes existing building footprints and reserves
# the road widths. Check for shorelines and slope against the current map.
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
  var floor0=g.city.street_y(x,z)
  var valid=true
  for s in [-1.,1.]:
   for t in [-1.,1.]:
    var p=Vector3(x,0.,z)+basis*Vector3(s*row[3]*.5,0.,t*row[4]*.5)
    if not g.city.is_land(p.x,p.z) or absf(g.city.street_y(p.x,p.z)-floor0)>1.32 or k.reserved(k.coords(p.x,p.z)):valid=false
  if not valid:continue
  var cap=clampf((2180.-x)*.044,8.,72.)
  var stories=minf(row[5],floor((cap-floor0-3.4)/3.04))
  if stories<3.:continue
  var size=Vector3(row[3],stories*3.04+1.21,row[4])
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

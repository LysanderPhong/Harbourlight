extends RefCounted
# The packed forest stays authoritative for positions, species seeds and
# thinning. Only retain a small moving selection of actual trunks and crowns.
var sources={}
var nearby=PackedFloat32Array()
var shortlist_at=Vector3.INF
var last=Vector3.INF
var lod=-1
var draws=[]
var visible_count=0

func remember(key,origin:Vector2,size:float,buf:PackedFloat32Array):
 sources[key]=[Rect2(origin,Vector2.ONE*size),buf]
 invalidate(sources[key][0])

func forget(key):
 if sources.has(key):
  invalidate(sources[key][0])
  sources.erase(key)

func invalidate(bounds:Rect2):
 if shortlist_at.is_finite() and bounds.grow(348.).has_point(Vector2(shortlist_at.x,shortlist_at.z)):
  shortlist_at=Vector3.INF
  last=Vector3.INF

func select_tiles(at:Vector3):
 nearby.clear()
 var p=Vector2(at.x,at.z)
 for entry in sources.values():
  if not entry[0].grow(348.).has_point(p):continue
  var f:PackedFloat32Array=entry[1]
  for j in range(0,f.size(),16):
   var location=Vector3(f[j+3],f[j+7],f[j+11])
   if location.distance_squared_to(at)>348.*348.:continue
   var base=nearby.size()
   nearby.resize(base+7)
   nearby[base]=location.x
   nearby[base+1]=location.y
   nearby[base+2]=location.z
   nearby[base+3]=f[j+5]
   nearby[base+4]=f[j+13]
   nearby[base+5]=f[j+15]
   nearby[base+6]=atan2(f[j+2],f[j])
 shortlist_at=at

func init_draws(city):
 for stem in ["plane0","plane1","plane0d","plane1d","treewell","shrub"]:
  var group=MultiMeshInstance3D.new()
  var mm=MultiMesh.new()
  mm.transform_format=MultiMesh.TRANSFORM_3D
  mm.mesh=city.library.model(stem)
  group.multimesh=mm
  group.layers=2
  group.name="Broadleaf_"+stem
  city.surface_root.add_child(group)
  draws.append(mm)

func update(city,at:Vector3,quality:int):
 if last.is_finite() and last.distance_squared_to(at)<100. and lod==quality:return
 if not shortlist_at.is_finite() or shortlist_at.distance_squared_to(at)>88.*88.:select_tiles(at)
 if draws.is_empty():init_draws(city)
 last=at
 lod=quality
 var radius=[143.,185.,236.][clampi(quality,0,2)]
 var high=[52.,71.,88.][clampi(quality,0,2)]
 var groups=[[],[],[],[],[],[]]
 visible_count=0
 for j in range(0,nearby.size(),7):
  var foot=Vector3(nearby[j],nearby[j+1],nearby[j+2])
  var dist=foot.distance_to(at)
  if dist>=radius:continue
  var salt=fposmod(foot.x*.1234+foot.z*.9325,1.)
  var seed=clampf(nearby[j+5],.0,1.)
  var kind=1 if salt>.523 else 0
  var tall=nearby[j+3]
  var rise=smoothstep(290.,805.,foot.y)
  var slope=1.-smoothstep(.72,.904,nearby[j+4]+.076*(seed-.5))
  var factor=clampf(tall/(9.17 if kind else 7.7),.67,1.39)
  var sy=factor*(.847+.174*seed)*(1.-.269*rise-.196*slope)
  var sx=sy*(.781+.27*salt-.139*slope)
  var scale0=Vector3(sx,sy,sx*(1.13-.23*seed))
  # Preserve the surveyed root under bridges. A small foot extension
  # prevents a gap at the downhill edge of the trunk.
  foot.y-=.092*slope
  var basis=Basis(Vector3.UP,nearby[j+6]).scaled_local(scale0)
  var far=dist>high+salt*21.
  if far:
   var mix_in=1.-smoothstep(radius-48.,radius,dist)
   basis=basis.scaled_local(Vector3.ONE*maxf(.018,mix_in))
  groups[kind+(2 if far else 0)].append(Transform3D(basis,foot))
  visible_count+=1
  if dist>high+6. or nearby[j+4]<.75:continue
  # Ground rather than street_y avoids attaching a trunk to a viaduct.
  var ground=city.ground(foot.x,foot.z)
  if absf(ground-foot.y)>.67:continue
  var dx=city.ground(foot.x+.71,foot.z)-ground
  var dz=city.ground(foot.x,foot.z+.71)-ground
  var up=Vector3(-dx,.71,-dz).normalized()
  var plane=Basis(Quaternion(Vector3.UP,up))
  var size0=.884+.363*seed
  var flat=up.y>.998 and nearby[j+4]>.997
  if flat and nearby[j+3]<13.6:
   var size_well=Vector3(size0,1.3,size0)
   groups[4].append(Transform3D(plane.scaled_local(size_well),Vector3(foot.x,ground+.012,foot.z)))
  # Low planting gathers at the root flare, with an open edge on steeper banks.
  var angle=nearby[j+6]
  for n in (2 if flat else 3):
   var a=angle+n*2.4
   var r=.327 if flat else .54+.22*salt
   var x=foot.x+r*sin(a)
   var z=foot.z+r*cos(a)
   var y=city.ground(x,z)
   if absf(y-ground)>.32:continue
   var extent=(.29 if flat else .51)+.223*salt
   var scale1=Vector3(extent,extent*(.762+n*.164),extent*.78)
   groups[5].append(Transform3D(Basis(Vector3.UP,a).scaled_local(scale1),Vector3(x,y+.027,z)))
 for i in groups.size():
  var mm:MultiMesh=draws[i]
  var n=groups[i].size()
  if mm.instance_count<n:mm.instance_count=ceili(n/32.)*32
  mm.visible_instance_count=n
  for j in n:mm.set_instance_transform(j,groups[i][j])
 city.library.mats.crown.set_shader_parameter("woodland",Vector4(at.x,at.y,at.z,radius))

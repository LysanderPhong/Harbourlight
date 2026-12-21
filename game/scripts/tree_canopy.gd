extends RefCounted
# HK02 near trees. Retain original vertex slots for the distant index
# streams and leave all trunk, collision, destruction and impostor data alone.
static func refine(stem:String,key:String,arr:Array,levels:Dictionary)->void:
 if key=="leaf" and stem in ["plane0","plane1","shrub"]:
  var v:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
  var uv:PackedVector2Array=arr[Mesh.ARRAY_TEX_UV]
  var count0=4 if stem=="shrub" else 6
  var old:PackedInt32Array=arr[Mesh.ARRAY_INDEX]
  if v.is_empty() or v.size()%count0 or old.size()!=v.size()/count0*(count0-2)*3:return
  # Only the laurel fan with a base and tip at known atlas coordinates.
  # Alternate foliage exports can use a different strip order.
  for j in range(0,v.size(),count0):
   if uv[j]!=Vector2(0,1) or uv[j+count0-2]!=Vector2(1,0):return
  crowns(stem,arr,count0)
  if levels.is_empty() and not OS.get_cmdline_user_args().has("--full-geometry"):
   levels[.033]=old
 elif stem=="palm" and key=="frond":
  pinnae(arr)

static func crowns(stem:String,arr:Array,stride:int)->void:
 var v:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
 var n:PackedVector3Array=arr[Mesh.ARRAY_NORMAL]
 var uv:PackedVector2Array=arr[Mesh.ARRAY_TEX_UV]
 var atlas:PackedVector2Array=arr[Mesh.ARRAY_TEX_UV2]
 var c:PackedColorArray=arr[Mesh.ARRAY_COLOR]
 var faces=PackedInt32Array()
 var shrub=stride==4
 var high=9.17 if stem=="plane1" else 7.7
 var rng=RandomNumberGenerator.new()
 rng.seed=8271 if stem=="plane1" else 1374
 var original=v.size()
 for i in range(0,original,stride):
  var last=i+stride-2
  var root=(v[i]+v[i+stride/2-1])*.5
  var tip=(v[last]+v[last+1])*.5
  var axis=tip-root
  var across=v[i+stride/2-1]-v[i]
  var curl=axis.cross(across).normalized()
  if curl.y<0.:curl=-curl
  var center=(root+tip)*.5 if shrub else (v[i+1]+v[i+3])*.5
  # Dense interior leaves are cooler. The exposed new growth at the rim
  # is lighter, with separate hues for the two species and the hedge.
  var radius=Vector2(center.x,center.z).length()
  var light=clampf(center.y/high*.75+radius*.12,.0,1.)
  if shrub:light=smoothstep(.08,1.21,center.y)
  var shade=Color(.69,.746,.823) if stem=="plane1" else Color(.742,.802,.773)
  var exposed=Color(1.056,1.096,.91) if stem=="plane1" else Color(.976,1.074,1.025)
  var tone=shade.lerp(exposed,light)
  var fold=rng.randf_range(.061,.164)*minf(axis.length(),across.length())
  var skew=rng.randf_range(-.102,.102)
  var top_half=(v[last]-v[last+1])*.5
  var width=rng.randf_range(.668,.966)
  # The base is welded to the source twig. Twist only the outer half.
  var bend=axis.normalized()
  if bend.is_normalized():
   top_half=top_half.rotated(bend,rng.randf_range(-.45,.45))*width
  var drop=clampf((tip.y-(.21 if shrub else 2.84))*.33,.0,fold)
  var peak=tip+across*skew-Vector3.UP*drop
  v[last]=peak+top_half
  v[last+1]=peak-top_half
  for j in range(i,i+stride):
   var lightness=lerpf(1.113,.794,uv[j].y)
   c[j]=tint(c[j],tone,lightness)
  var mid=v.size()
  v.append(center+curl*fold)
  n.append(n[i])
  uv.append(Vector2(.5,.5))
  atlas.append(atlas[i])
  c.append(c[i].lerp(c[last],.516))
  if shrub:
   faces.append_array(PackedInt32Array([i,mid,i+1,i,i+3,mid,mid,i+2,i+1,i+3,i+2,mid]))
  else:
   faces.append_array(PackedInt32Array([i,mid,i+2,i,i+3,mid,mid,i+1,i+2,i+3,i+5,mid,mid,i+5,i+4,mid,i+4,i+1]))
 arr[Mesh.ARRAY_VERTEX]=v
 arr[Mesh.ARRAY_NORMAL]=n
 arr[Mesh.ARRAY_TEX_UV]=uv
 arr[Mesh.ARRAY_TEX_UV2]=atlas
 arr[Mesh.ARRAY_COLOR]=c
 arr[Mesh.ARRAY_INDEX]=faces

static func tint(c:Color,t:Color,amount:float)->Color:
 return Color(minf(1.,c.r*t.r*amount),minf(1.,c.g*t.g*amount),minf(1.,c.b*t.b*amount),c.a)

static func pinnae(arr:Array)->void:
 # Keep paired blade roots fixed to the rachis. Vary tip droop, length
 # and angle, taking care to move the two duplicated seam vertices together.
 var v:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
 var c:PackedColorArray=arr[Mesh.ARRAY_COLOR]
 var uv:PackedVector2Array=arr[Mesh.ARRAY_TEX_UV]
 if v.size()%7:return
 var rng=RandomNumberGenerator.new()
 rng.seed=15679
 for j in range(0,v.size(),7):
  if uv[j+5]!=Vector2(.5,0) or v[j+1]!=v[j+6] or v[j+3]!=v[j+4]:continue
  var base=(v[j]+v[j+2])*.5
  var spine=v[j+5]-base
  var age=smoothstep(5.77,9.63,base.y)
  var sag=(1.-age)*rng.randf_range(.116,.298)
  var reach=spine*rng.randf_range(-.12,.087)-Vector3.UP*spine.length()*sag
  var tip=v[j+5]+reach
  var mid=(v[j+1]+v[j+3])*.5+reach*.213
  var half=(v[j+1]-v[j+3])*.5
  if spine.length_squared()>.001:
   half=half.rotated(spine.normalized(),rng.randf_range(-.523,.523))
  v[j+1]=mid+half
  v[j+6]=v[j+1]
  v[j+3]=mid-half
  v[j+4]=v[j+3]
  v[j+5]=tip
  var tone=Color(.925,.979,.961).lerp(Color(.957,1.132,1.047),age)
  for k in 7:
   var factor=.736 if k in [0,2] else (1.161 if k==5 else 1.005)
   c[j+k]=tint(c[j+k],tone,factor)
 arr[Mesh.ARRAY_VERTEX]=v
 arr[Mesh.ARRAY_COLOR]=c

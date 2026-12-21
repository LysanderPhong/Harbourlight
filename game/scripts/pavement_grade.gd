extends RefCounted
# Surveyed pavement only, within 14 m of buried triangle centres. Entries are
# source face count followed by inclusive ranges in the HK02 surface. Leave
# bridge decks, coast modifications and unrelated roads alone.
const PATCHES={
 "d533.walk":[27686,2766,2773,2789,2799,2918,2921,2927,2927,4692,4703,4706,4707,5136,5143,5145,5147,7090,7090,7098,7121,7134,7137,7756,7771,7779,7793,7938,7947,8102,8105,8124,8133,12380,12383,12403,12407,13958,13959,13982,13993,14000,14001,14771,14771,15020,15027,15734,15755,18370,18377,18424,18429,18434,18435,25436,25447,25457,25459],
 "d534.walk":[15260,7969,7975,14464,14473,14477,14489],
 "d776.walk":[7364,703,711,6964,6973],
 "d851.walk":[15688,3735,3739,3916,3917,4088,4091,4096,4103,4116,4131,4208,4223,4229,4231,4468,4487,5234,5249,7676,7701,7737,7739],
 "d1085.walk":[23548,1742,1750,21541,21547],
 "d1148.walk":[18264,5312,5334,5402,5411],
 "d1149.walk":[15934,3932,3952,3970,3971,13812,13815],
 "d1167.walk":[10170,4454,4459,4692,4699,4720,4725,4729,4739,5232,5235,5924,5929],
 "d1230.road":[40340,100,112,156,157,160,183,16224,16235,17692,17692,18332,18364,18404,18405,18408,18410,18412,18431,27196,27211,27580,27583,27586,27586,32457,32457,32459,32471,34896,34896,34900,34900,34904,34904],
 "d1230.walk":[23438,690,693,718,725,876,885,10676,10693,10856,10861,11000,11001,11006,11007,16290,16305,16388,16393,16410,16419,17788,17799,17832,17841,17848,17849,17852,17853],
 "d1231.walk":[24048,8366,8366,8416,8429,8432,8437,10142,10157],
 "d1468.road":[3476,598,599,601,611,996,1003,1100,1107,1264,1287,1880,1891,1893,1895,1898,1899,2220,2251,3244,3312,3314,3315],
 "d1531.walk":[2820,2086,2095,2760,2769],
 "d1532.walk":[7956,2684,2693],
 "d1776.walk":[9826,8214,8223],
}

# Split in barycentric space so both sides of every seam keep the same UVs.
# Each 12 m terrain cell has a diagonal from (12,0) to (0,12).
static func split(polys:Array,axis:Vector3):
 var first=minf(axis.x,minf(axis.y,axis.z))
 var last=maxf(axis.x,maxf(axis.y,axis.z))
 for i in range(floori(first/12.)+1,ceili(last/12.)):
  var line=axis-Vector3.ONE*(12.*i)
  for j in polys.size():
   var poly=polys[j]
   var low=[]
   var high=[]
   var a:Vector3=poly.back()
   var da=line.dot(a)
   for b in poly:
    var db=line.dot(b)
    if absf(db)<.00001:db=0.
    if da*db<0.:
     var cut=a.lerp(b,da/(da-db))
     low.append(cut)
     high.append(cut)
    if db<=0.:low.append(b)
    if db>=0.:high.append(b)
    a=b
    da=db
   if low.size()>=3 and high.size()>=3:
    polys[j]=low
    polys.append(high)

static func conform(path:String,key:String,arr:Array,region)->bool:
 var patches=PATCHES.get(path.get_file().get_basename()+"."+key)
 if patches==null:return false
 var indices:PackedInt32Array=arr[Mesh.ARRAY_INDEX]
 if indices.size()!=patches[0]*3:return false
 var pos:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
 var additions=PackedInt32Array()
 var normals:PackedVector3Array=arr[Mesh.ARRAY_NORMAL]
 var sum={}
 var touched={}
 # Preserve the average road camber across the new cuts. Using individual
 # split faces for wet reflections makes a visible fan of bright triangles.
 for pair in range(1,patches.size(),2):
  for face in range(patches[pair],patches[pair+1]+1):
   var a=indices[face*3]
   var b=indices[face*3+1]
   var c=indices[face*3+2]
   var n=(pos[b]-pos[a]).cross(pos[c]-pos[a])
   if n.y<0.:n=-n
   if n.y<=.0001:continue
   for index in [a,b,c]:
    touched[index]=true
    sum[pos[index]]=sum.get(pos[index],Vector3.ZERO)+n
 for index in touched:normals[index]=sum[pos[index]].normalized()
 arr[Mesh.ARRAY_NORMAL]=normals
 for pair in range(1,patches.size(),2):
  for face in range(patches[pair],patches[pair+1]+1):
   var offset=face*3
   var a=indices[offset]
   var b=indices[offset+1]
   var c=indices[offset+2]
   var base=pos[a]
   var ab=pos[b]-base
   var ac=pos[c]-base
   if maxf(ab.length(),ac.length())>24.:continue
   var x=Vector3(base.x,pos[b].x,pos[c].x)
   var z=Vector3(base.z,pos[b].z,pos[c].z)
   var polys=[[Vector3.RIGHT,Vector3.UP,Vector3.BACK]]
   split(polys,x)
   split(polys,z)
   split(polys,x+z)
   if polys.size()==1:continue
   var corrected={}
   var lift=false
   for poly in polys:
    for w in poly:
     if corrected.has(w):continue
     var p=base+ab*w.y+ac*w.z
     var floor_y=region.raw(p.x,p.z)+.024
     if floor_y>p.y:
      p.y=floor_y
      lift=true
     corrected[w]=p
   if not lift:continue
   var first=true
   for poly in polys:
    var start=pos.size()
    for w in poly:
     pos.append(corrected[w])
     for field in [Mesh.ARRAY_NORMAL,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TEX_UV2,Mesh.ARRAY_COLOR]:
      var value=arr[field][a]*w.x+arr[field][b]*w.y+arr[field][c]*w.z
      if field==Mesh.ARRAY_NORMAL:value=value.normalized()
      arr[field].append(value)
    for i in range(1,poly.size()-1):
     if first:
      indices[offset]=start
      indices[offset+1]=start+i
      indices[offset+2]=start+i+1
      first=false
     else:
      additions.append(start)
      additions.append(start+i)
      additions.append(start+i+1)
 if additions.is_empty():return false
 indices.append_array(additions)
 arr[Mesh.ARRAY_VERTEX]=pos
 arr[Mesh.ARRAY_INDEX]=indices
 return true

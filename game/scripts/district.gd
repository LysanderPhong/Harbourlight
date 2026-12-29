extends Node3D
# Read-only city. Static surfaces are split into blocks so the camera can cull whole streets.
var paths=preload("res://scripts/footpaths.gd").new()
var edgefield=preload("res://scripts/edgefield.gd").new()
var region=preload("res://scripts/territory.gd").new()
var library
var elevation:PackedFloat32Array
var dry:Image
var plan:Texture2D
var buildings:Dictionary={}
var heights={}
var station_evening=false
var fronts={}
var accessible={}
var units=preload("res://scripts/nearby_units.gd").new()
var main_gates={}
var addresses_by_block={}
var core_portals=[]
func index_gate(tag:int,x:float,z:float,yaw:float,width:float,style:int):
 var q=Vector2i(floori(x/DOOR_CELL),floori(z/DOOR_CELL))
 if not main_gates.has(q):main_gates[q]=[]
 var n=Vector2(sin(yaw),cos(yaw))
 var half=clampf(width*(.087 if style==1 else .103 if style==2 else .24),.52,1.328)
 if style==3:half=1.161
 main_gates[q].append([tag,Vector2(x,z),n,half,style])

func gate(at:Vector3,move:Vector3):
 var p=Vector2(at.x,at.z)
 var heading=Vector2(move.x,move.z)
 if heading.length_squared()<.012:return -1
 heading=heading.normalized()
 var base=Vector2i((p/DOOR_CELL).floor())
 var score=999.
 var found=-1
 for a in range(-1,2):
  for z in range(-1,2):
   for d in main_gates.get(base+Vector2i(a,z),[]):
    var n:Vector2=d[2]
    var toward=-heading.dot(n)
    if toward<.557:continue
    var v=p-d[1]
    var front=v.dot(n)
    var offset=absf(v.cross(n))
    var reach=1.23 if d[4]==2 or d[4]==0 else (.973 if d[4]==3 else 1.08)
    if front<-.136 or front>reach or offset>d[3]:continue
    var cost=offset+.298*absf(front-.691)+.366*(1.-toward)
    if cost<score and accessible.has(d[0]):
     found=d[0]
     score=cost
 return found

func on_threshold(p:Vector2):
 var base=Vector2i((p/DOOR_CELL).floor())
 var score=99.
 var found=-1
 for x in range(-1,2):
  for z in range(-1,2):
   for row in main_gates.get(base+Vector2i(x,z),[]):
    var v=p-row[1]
    var depth=v.dot(row[2])
    var side=absf(v.cross(row[2]))
    if depth<-.161 or depth>1.944 or side>row[3]+.114:continue
    var cost=absf(depth-.691)*.629+side
    if cost<score:
     found=row[0]
     score=cost
 return found

var interactive_grid:Dictionary={}
var road_meshes:Dictionary={}
var wire_meshes:Dictionary={}
var cached_blocks=false
const DOOR_CELL=24.0
var zones:Dictionary={}
var traffic:Array=[]
var crossings=preload("res://scripts/intersections.gd").new()
var stops:Array=[]
var metro=preload("res://scripts/metro_network.gd").new()
var trams:Array=[]
var high_rises:Dictionary={}
var closeups=[]
var rooftops=[]
var deferred_envelopes=[]
var warm_queue:Array=[]
var warm_envelope_cursor:int=0
func apply_cladding_lod(shape:MeshInstance3D,tier:int,q:int):
 # Retain broad landmark facades longer, within the 1240 m streaming radius.
 var size=shape.mesh.get_aabb().size
 var span=maxf(size.x,size.z)
 var landmark=smoothstep(42.,112.,span)
 var reach=[156.,384.,881.][q] if tier==1 else [41.,116.,229.][q]
 shape.visibility_range_end=reach*(1.+landmark*[.0,.061,.156][q])
 shape.visibility_range_end_margin=clampf(reach*.04,3.,30.)
 shape.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if (tier==1 and q>0) or q==2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func cladding(full:bool=false,origin:Vector3=Vector3.ZERO):
 var schedule=JSON.parse_string(FileAccess.get_file_as_string("res://world/ensemble.hkd"))
 deferred_envelopes=schedule if schedule is Array else []
 warm_envelope_cursor=0
 clad_cell(origin,full)

func clad_cell(origin:Vector3,preload_all:bool=false):
 if deferred_envelopes.is_empty():return
 var remaining=[]
 var at=Vector2(origin.x,origin.z)
 for item in deferred_envelopes:
  if item[2]>1400. and item[2]<5400. and Kai.reserved(Kai.coords(item[2],item[4])):continue
  if not preload_all and at.distance_squared_to(Vector2(item[2],item[4]))>1240.*1240.:
   remaining.append(item)
   continue
  var split=item[0].split("_")
  var id=Vector2i(int(split[0]),int(split[1]))
  if not high_rises.has(id):continue
  var tier=int(item[6])
  var shape=library.instance(item[1],high_rises[id],Vector3(item[2],item[3],item[4]),item[5],Vector3.ONE,10 if tier==1 else 2)
  shape.name="Envelope_"+item[1]
  apply_cladding_lod(shape,tier,world_lod)
  closeups.append([shape,tier])
 deferred_envelopes=remaining
 if warm_envelope_cursor>deferred_envelopes.size():warm_envelope_cursor=0

func cladding_quality(q:int):
 for link in closeups:
  apply_cladding_lod(link[0],link[1],q)

var paving:Dictionary={}
var ridges:Array=[]
var selected=Vector2i(999,999)
var paving_active={}
var surface_root:Node3D
var world_lod:int=2
var built=false
var stage="维港海岸"
var minimum=Vector2(-6240,-4590)
var maximum=Vector2(8090,3190)

var core:OccluderInstance3D
func occlusion():
 if DisplayServer.get_name()=="headless" or OS.get_cmdline_user_args().has("--no-hide"):return
 if not FileAccess.file_exists("res://world/visibility.hkd"):return
 var src=FileAccess.get_file_as_bytes("res://world/visibility.hkd")
 var length=src.decode_u32(0)
 if length%48!=0:return
 var verts=src.slice(4).decompress(length,FileAccess.COMPRESSION_DEFLATE).to_vector3_array()
 library.passages.occluders(verts)
 var n=verts.size()/4
 var faces=PackedInt32Array()
 faces.resize(6*n)
 for i in n:
  var x=i*4
  var mid=(verts[x]+verts[x+2])*.5
  if mid.x>1750. and mid.x<1846. and mid.z> -4749. and mid.z< -4663. and absf(verts[x+2].y-34.3)<.005:continue
  if mid.x>1500. and mid.x<5300. and Kai.reserved(Kai.coords(mid.x,mid.z)):continue
  var j=i*6
  faces[j]=x
  faces[j+1]=x+2
  faces[j+2]=x+1
  faces[j+3]=x
  faces[j+4]=x+3
  faces[j+5]=x+2
 var rects=ArrayOccluder3D.new()
 rects.set_arrays(verts,faces)
 core=OccluderInstance3D.new()
 core.name="HighRiseCores"
 core.occluder=rects
 surface_root.add_child(core)
 # Only the main viewport uses these occluders. Reflected cameras are often
 # behind a facade and must see through their host building.
 get_viewport().use_occlusion_culling=true

func prepare(b):
 library=b
 region.setup()
 paths.build()
 edgefield.load_field(library.mats.road)
 elevation=FileAccess.get_file_as_bytes("res://world/elevation.hkd").to_float32_array()
 plan=library.tex("plan.png")
 dry=library.tex("dry.png").get_image()
 if dry.is_compressed():dry.decompress()
 surface_root=Node3D.new()
 add_child(surface_root)
 occlusion()
 static_mesh("res://world/coreland.hkm",surface_root,1,false)
 # Seven separately anchored stainless and luminous letter sets at real roof height.
 var high_signs=static_mesh("res://world/CentralHeights.hkm",surface_root,2,false)
 high_signs.visibility_range_end=4916.
 high_signs.visibility_range_end_margin=328.
 preload("res://scripts/foothills.gd").populate(surface_root,b,region.woods)
 stops=JSON.parse_string(FileAccess.get_file_as_string("res://world/visits.hkd"))
 metro.setup(self)
 trams=JSON.parse_string(FileAccess.get_file_as_string("res://world/trams.hkd"))
 crossings.tramway.build(trams)
 railway_clock()

var clocks=[]
func railway_clock():
 if not FileAccess.file_exists("res://world/towerclock.hkd"):return
 var list=JSON.parse_string(FileAccess.get_file_as_string("res://world/towerclock.hkd"))
 for axis in list:
  var loc=Vector3(axis[0],axis[1],axis[2])
  var w=library.instance("clock_minute",surface_root,loc,axis[3],Vector3.ONE,10)
  var h=library.instance("clock_hour",surface_root,loc,axis[3],Vector3.ONE,10)
  w.name="Minute_"+str(clocks.size())
  h.name="Hour_"+str(clocks.size())
  clocks.append([w,h,Basis(Vector3.UP,axis[3])])
 show_time(1)

func show_time(idx:int):
 station_evening=idx in [2,3]
 # The four clocks on the former railway station agree with the current sky.
 var minutes=[14*60+30,18*60+21,18*60+54,21*60+10][posmod(idx,4)]
 var minute=Basis(Vector3.FORWARD,TAU*float(minutes%60)/60.)
 var hour=Basis(Vector3.FORWARD,TAU*float(minutes%720)/720.)
 for dial in clocks:
  dial[0].basis=dial[2]*minute
  dial[1].basis=dial[2]*hour

var variants={}
var public_front={}
var addresses={}

func shop_id(tag:int,room:int)->int:
 return int(variants.get(str(tag),room*4+posmod(tag,4)))

func main_entrance(line:Array)->bool:
 var id=str(int(line[5]))
 if not addresses.has(id):return true
 var site=addresses[id]
 return absf(site[0]-line[0])<.028 and absf(site[1]-line[1])<.028

const Checker=preload("res://scripts/hkia_t1/kai_hill.gd")
var checker_sites=[]
# The airfield cuts whole connected buildings. Keep the same decision for
# doorway colliders, street recovery, and shells crossing the parcel line.
var airport_corners={}
var airport_lots={}
# Profiles and detached roof/AC inserts stream in 56 m cells. A building
# often straddles a cell boundary and these transforms have no building ID.
var airport_detail={}
var airport_kept={}
func mark_detail(poly,keep=false):
 var target=airport_kept if keep else airport_detail
 var rect=Rect2(Vector2(poly[0],poly[1]),Vector2.ZERO)
 var footprint=PackedVector2Array()
 for i in range(0,poly.size(),2):
  var pt=Vector2(poly[i],poly[i+1])
  footprint.append(pt)
  rect=rect.expand(pt)
 rect=rect.grow(2.2)
 var parcel=[rect,footprint]
 for i in range(floori(rect.position.x/56.),floori(rect.end.x/56.)+1):
  for j in range(floori(rect.position.y/56.),floori(rect.end.y/56.)+1):
   var id=Vector2i(i,j)
   if keep and not airport_detail.has(id):continue
   if not target.has(id):target[id]=[]
   target[id].append(parcel)

func trim_detail(buf:PackedFloat32Array,stride:int,cell:Vector2i)->PackedFloat32Array:
 if not airport_detail.has(cell):return buf
 var rects=airport_detail[cell]
 var out=PackedFloat32Array()
 var start=0
 for j in range(0,buf.size(),stride):
  var anchor=Vector2(buf[j+3],buf[j+11])
  for parcel in rects:
   if not parcel[0].has_point(anchor):continue
   if j>start:out.append_array(buf.slice(start,j))
   start=j+stride
   break
 if start==0:return buf
 if start<buf.size():out.append_array(buf.slice(start))
 return out

func lot_cut(x,z):
 if airport_corners.has(Vector2i(roundi(x*100.),roundi(z*100.))):return true
 # The static HK02 tiles also contain inset roof plant and lobby partitions
 # disconnected from the outside walls. Check the exact demolished outline,
 # never the padded streaming rectangle or the adjacent building lot.
 var cell=Vector2i(floori(x/56.),floori(z/56.))
 if not airport_detail.has(cell):return false
 var pt=Vector2(x,z)
 for parcel in airport_detail[cell]:
  if not parcel[0].has_point(pt) or not Geometry2D.is_point_in_polygon(pt,parcel[1]):continue
  # Some towers share a podium. A retained parcel wins in the overlap.
  for kept in airport_kept.get(cell,[]):
   if kept[0].has_point(pt) and Geometry2D.is_point_in_polygon(pt,kept[1]):return false
  return true
 return false

func airport_polygon(poly):
 if poly[0]<1000. or poly[0]>5400. or poly[1]< -5100. or poly[1]> -600.:return false
 for i in range(0,poly.size(),2):
  if Kai.reserved(Kai.coords(poly[i],poly[i+1])):return true
 return false

func clear_airfield():
 # Spawn reservations come from the original city and bypass scenery's
 # object filter. In particular, bay 1652 lies across the west ramp.
 for zone in zones.values():
  if not zone.has("car"):continue
  for i in range(zone.car.size()-1,-1,-1):
   var bay=zone.car[i]
   if bay[0]<1600. or bay[0]>5000. or bay[1]> -810.:continue
   var q=Kai.coords(bay[0],bay[1])
   if Kai.site(q) or Kai.Streets.approach(q,2.):zone.car.remove_at(i)
 for block in buildings.values():
  if not block.has("b"):continue
  for n in range(block.b.size()-1,-1,-1):
   var lot=block.b[n]
   if not airport_polygon(lot[6]):continue
   var tag=int(lot[5])
   airport_lots[tag]=true
   mark_detail(lot[6])
   for i in range(0,lot[6].size(),2):
    airport_corners[Vector2i(roundi(lot[6][i]*100.),roundi(lot[6][i+1]*100.))]=true
   block.b.remove_at(n)
 for block in buildings.values():
  for lot in block.get("b",[]):
   if lot[0]>1000. and lot[0]<5400. and lot[1]> -5100. and lot[1]< -600.:mark_detail(lot[6],true)
  if not block.has("s"):continue
  for i in range(block.s.size()-1,-1,-1):
   if airport_lots.has(int(block.s[i][5])):block.s.remove_at(i)
 for tag in airport_lots:fronts.erase(tag)
 for gates in main_gates.values():
  for i in range(gates.size()-1,-1,-1):
   if airport_lots.has(gates[i][0]):gates.remove_at(i)

func cleared_for_hill(x,z):
 if x<1210. or x>1780. or z< -4690. or z> -4010.:return false
 if Checker.contains(x,z):return true
 var pt=Vector2(x,z)
 for site in checker_sites:
  if site[0].has_point(pt) and Geometry2D.is_point_in_polygon(pt,site[1]):return true
 return false

const StreetPassages=preload("res://scripts/street_passages.gd")

func read_life():
 var tenant=library.json_file("res://world/tenancy.hkd")
 var portals=library.json_file("res://world/fronts.hkd")
 portals.append_array(library.json_file("res://world/range_fronts.hkd"))
 for row in portals:
  var tag=int(row[0])
  if tag in Checker.CLEARED or StreetPassages.removed(tag):continue
  StreetPassages.align_entry(row,tenant.front)
  fronts[tag]=row
  if tag==623740603:
   for dx in [-5.08,.0,5.08]:
    var pos=Vector3(row[1],.0,row[2])+Basis(Vector3.UP,row[3])*Vector3(dx,.0,1.672)
    index_gate(tag,pos.x,pos.z,row[3],2.55,3)
  else:index_gate(tag,row[1],row[2],row[3],row[4],int(row[5]))
 variants=tenant.variant
 addresses=tenant.front
 for id in tenant.civic:public_front[int(id)]=true
 buildings=library.json_file("res://world/structures.hkd")
 var addition=library.json_file("res://world/range_structures.hkd")
 for key0 in addition:
  if not buildings.has(key0):buildings[key0]={}
  for t in addition[key0]:
   if not buildings[key0].has(t):buildings[key0][t]=[]
   buildings[key0][t].append_array(addition[key0][t])
 var decks=library.json_file("res://world/decks.hkd")
 zones=library.json_file("res://world/street.hkd")
 for key0 in ["range_street","district_props","garden_props","parks_props"]:
  var outside=library.json_file("res://world/"+key0+".hkd")
  for grid0 in outside:
   if not zones.has(grid0):zones[grid0]=outside[grid0]
   else:
    for part0 in outside[grid0]:
     if not zones[grid0].has(part0):zones[grid0][part0]=[]
     zones[grid0][part0].append_array(outside[grid0][part0])
 var terraces=library.json_file("res://world/terraces.hkd")
 for tile in terraces:
  if not zones.has(tile):zones[tile]={}
  for part in terraces[tile]:
   if not zones[tile].has(part):zones[tile][part]=[]
   zones[tile][part].append_array(terraces[tile][part])
 for block in buildings.values():
  # Shop render rows are independent of both the footprint and the door.
  if block.has("s"):
   for j in range(block.s.size()-1,-1,-1):
    if StreetPassages.shop_removed(block.s[j]):block.s.remove_at(j)
  if not block.has("b"):continue
  for i in range(block.b.size()-1,-1,-1):
   var f=block.b[i]
   if StreetPassages.removed(int(f[5])):
    block.b.remove_at(i)
    continue
   if int(f[5]) not in Checker.CLEARED:continue
   var poly=PackedVector2Array()
   var rect=Rect2(Vector2(f[6][0],f[6][1]),Vector2.ZERO)
   for j in range(0,f[6].size(),2):
    var pt=Vector2(f[6][j],f[6][j+1])
    poly.append(pt)
    rect=rect.expand(pt)
   checker_sites.append([rect.grow(.05),poly])
   block.b.remove_at(i)
 clear_airfield()
 index_footprints()
 metro.deploy()
 traffic=library.json_file("res://world/traffic.hkd")
 crossings.load_plan(library)
 # This grid keeps the wall proximity query local, even in dense older streets.
 for block in buildings.values():
  for building in block.get("b",[]):
   var poly0=building[6]
   if poly0[0]>1580. and poly0[0]<5200. and Kai.reserved(Kai.coords(poly0[0],poly0[1])):continue
   if public_front.has(int(building[5])):building[3]=1
   heights[int(building[5])]=float(building[2])
   if decks.has(str(int(building[5]))) and not fronts.has(int(building[5])):continue
   accessible[int(building[5])]=building
   var poly=building[6]
   var low=Vector2(poly[0],poly[1])
   var high=low
   for j in range(2,poly.size(),2):
    var corner=Vector2(poly[j],poly[j+1])
    low=low.min(corner)
    high=high.max(corner)
   var rect=Rect2(low,high-low).grow(3.35)
   var first=Vector2i((rect.position/DOOR_CELL).floor())
   var last=Vector2i((rect.end/DOOR_CELL).floor())
   var ref=[rect,building]
   for x in range(first.x,last.x+1):
    for y in range(first.y,last.y+1):
     var k=Vector2i(x,y)
     if not interactive_grid.has(k):interactive_grid[k]=[]
     interactive_grid[k].append(ref)

 units.setup(self)

func doors_at(at:Vector2):
 return interactive_grid.get(Vector2i((at/DOOR_CELL).floor()),[])

func near_keys(pos:Vector3,reach:float):
 var p=Vector2(pos.x,pos.z)
 var out=[]
 var a=Vector2i(((p-Vector2.ONE*reach)/180.).floor())
 var b=Vector2i(((p+Vector2.ONE*reach)/180.).floor())
 for i in range(a.x,b.x+1):
  for j in range(a.y,b.y+1):out.append(str(i)+","+str(j))
 return out

func static_mesh(path:String,parent:Node3D,layer:int=1,shadows=true) -> MeshInstance3D:
 var p=MeshInstance3D.new()
 if road_meshes.has(path):p.mesh=road_meshes[path]
 elif wire_meshes.has(path):p.mesh=wire_meshes[path]
 else:
  var m=library.mesh_from(path,region)
  if path.begins_with("res://world/paving/") or path.begins_with("res://world/ridge/"):road_meshes[path]=m
  elif path.begins_with("res://world/wires/"):wire_meshes[path]=m
  p.mesh=m
 p.layers=layer
 if not shadows:p.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(p)
 return p

func load_city(origin:Vector3,full=true,frame_pacing=false):
 var start=Time.get_ticks_msec()
 var timer=start
 var po=Vector2(origin.x,origin.z)
 for category in ["blocks","coreland","paving"]:
  var files=DirAccess.get_files_at("res://world/"+category)
  var step=540. if category=="blocks" else 410.
  if category=="blocks":stage="维港天际线"
  elif category=="coreland":stage="太平山与九龙山脊"
  else:stage="街道与电车轨道"
  for f in files:
   if not f.ends_with(".hkm"):continue
   var file="res://world/"+category+"/"+f
   var xy=f.get_basename().split("_")
   if category=="coreland":
    var center=Vector2(-15840.+1248.*(int(xy[1])+.5),-13080.+1248.*(int(xy[2])+.5))
    if center.distance_to(po)<(14500 if full else 6750):
     var h=static_mesh(file,surface_root,2,false)
     h.visibility_range_end=9500.
     ridges.append(h)
   else:
    var id=Vector2i(int(xy[0]),int(xy[1]))
    var center=(Vector2(id)+Vector2(.5,.5))*step
    var distance=center.distance_to(po)
    if category=="blocks":
     if full or distance<4480:
      var tower=static_mesh(file,surface_root,2,true)
      tower.visibility_range_end=5700.
      high_rises[id]=tower
      var tops="res://world/skyline/"+f
      if FileAccess.file_exists(tops):
       var cap=static_mesh(tops,surface_root,2,false)
       cap.name="Crown_"+f.get_basename()
       cap.visibility_range_end_margin=128.
       rooftops.append(cap)
    else:
     paving[id]=file
     if distance<1850.:road_meshes[file]=library.mesh_from(file)
     elif full:warm_queue.append([distance,file,0,center])
   if frame_pacing and Time.get_ticks_msec()-timer>67:
    await get_tree().process_frame
    timer=Time.get_ticks_msec()
 for f in DirAccess.get_files_at("res://world/wires"):
  if f.ends_with(".hkm"):
   var path="res://world/wires/"+f
   var wxy=f.get_basename().split("_")
   var wcenter=(Vector2(int(wxy[0]),int(wxy[1]))+Vector2(.5,.5))*180. if wxy.size()>=2 else po
   var wdist=wcenter.distance_to(po)
   if wdist<1850.:wire_meshes[path]=library.mesh_from(path)
   elif full:warm_queue.append([wdist,path,1,wcenter])
   if frame_pacing and Time.get_ticks_msec()-timer>45:
    await get_tree().process_frame
    timer=Time.get_ticks_msec()
 warm_queue.sort_custom(func(a,b0):return a[0]>b0[0])
 cladding(false,origin)
 update_area(origin,true)
 cached_blocks=full
 built=true
 print("Harbourlight | built ",high_rises.size()," urban blocks and ",ridges.size()," ridges in ",Time.get_ticks_msec()-start," ms")

func reprioritize_warm(origin:Vector3):
 if warm_queue.size()<=1:return
 var po=Vector2(origin.x,origin.z)
 for entry in warm_queue:
  entry[0]=entry[3].distance_to(po)
 warm_queue.sort_custom(func(a,b0):return a[0]>b0[0])

func background_warm(budget_usec:int=1400):
 if not built or library==null:return
 var t0=Time.get_ticks_usec()
 if not library.district_lines_loaded:
  if library.poll_district_lines() and Time.get_ticks_usec()-t0>=budget_usec:return
 while not warm_queue.is_empty() and Time.get_ticks_usec()-t0<budget_usec:
  var entry=warm_queue.pop_back()
  var path:String=entry[1]
  if entry[2]==0:
   if not road_meshes.has(path):road_meshes[path]=library.mesh_from(path)
  else:
   if not wire_meshes.has(path):wire_meshes[path]=library.mesh_from(path)
 while warm_envelope_cursor<deferred_envelopes.size() and Time.get_ticks_usec()-t0<budget_usec:
  var mkey:String=deferred_envelopes[warm_envelope_cursor][1]
  warm_envelope_cursor+=1
  if not library.models.has(mkey):library.model(mkey)

var airport
var kai_tak
var avenue
var machines=[]
func promenade(pos:Vector3,seconds:float):
 var within=absf(pos.x+12811.25)<450. and absf(pos.z+2157.)<494.
 if not within:
  if is_instance_valid(avenue):avenue.visible=false
  return
 if not is_instance_valid(avenue):
  avenue=Node3D.new()
  surface_root.add_child(avenue)
  for j in 2:
   var point=Vector3(-12811.25+(-18.936 if j==0 else 18.936),2.339,-2132.27)
   machines.append(library.instance(["roundabout","teagarden"][j],avenue,point,.0,Vector3.ONE,2))
  for row in library.json_file("res://world/garden_signs.hkd"):
   var sign0=Label3D.new()
   sign0.font=preload("res://ui/strong.otf")
   sign0.font_size=91
   sign0.text=row[4]
   sign0.pixel_size=minf(row[5]/91.,row[6]/maxf(1.,sign0.font.get_string_size(row[4],HORIZONTAL_ALIGNMENT_LEFT,-1,91).x))
   sign0.position=Vector3(row[0],row[1],row[2])
   sign0.rotation.y=row[3]
   sign0.outline_size=0
   sign0.modulate=Color(row[7])
   sign0.double_sided=false
   sign0.layers=2
   sign0.visibility_range_end=164.
   sign0.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
   avenue.add_child(sign0)
 avenue.visible=true
 machines[0].rotation.y=fmod(seconds*.274,TAU)
 machines[1].rotation.y=fmod(-seconds*.396,TAU)
var overflights
func air_traffic(pos:Vector3,seconds:float,force=false):
 if is_instance_valid(kai_tak):kai_tak.traffic(pos,seconds,is_instance_valid(airport) and airport.clearance!=null)
 var near_harbour=absf(pos.x+838.)<13500. and absf(pos.z+550.)<8150.
 if near_harbour:
  if not is_instance_valid(overflights):
   overflights=preload("res://scripts/hkia_t1/harbour_traffic.gd").new()
   surface_root.add_child(overflights)
   overflights.setup(library)
  overflights.visible=true
  overflights.update(pos,seconds,is_instance_valid(airport) and airport.clearance!=null)
 elif is_instance_valid(overflights):overflights.visible=false
 promenade(pos,seconds)
 if absf(pos.x+25640.)>8300. or absf(pos.z+2211.)>7100.:
  if is_instance_valid(airport):airport.visible=false
  return
 if not is_instance_valid(airport):
  airport=preload("res://scripts/flights.gd").new()
  surface_root.add_child(airport)
  airport.assemble(library)
 airport.visible=true
 airport.update(pos,seconds,force)

func update_area(pos:Vector3,force=false):
 if force:
  air_traffic(pos,.0,true)
  reprioritize_warm(pos)
 units.update(self,pos,force)
 region.refresh(self,pos,force)
 edgefield.follow(pos,force)
 var id=Vector2i(floori(pos.x/410.),floori(pos.z/410.))
 if id==selected and not force:return
 selected=id
 clad_cell(pos)
 var r=1 if world_lod==0 else 2
 for i in range(-r,r+1):
  for j in range(-r,r+1):
   var k=id+Vector2i(i,j)
   if paving.has(k) and not paving_active.has(k):
    var street=static_mesh(paving[k],surface_root,1,false)
    street.visibility_range_end=990.
    paving_active[k]=street
 for k in paving_active.keys():
  if abs(k.x-id.x)>r+1 or abs(k.y-id.y)>r+1:
   paving_active[k].queue_free()
   paving_active.erase(k)

func set_lod(q:int):
 cladding_quality(q)
 world_lod=q
 for t in rooftops:t.visibility_range_end=[1250.,2850.,4180.][q]
 for k in high_rises:high_rises[k].visibility_range_end=[2750.,4630.,6790.][q]
 for h in ridges:h.visibility_range_end=[5100.,7050.,9500.][q]

func ground(x:float,z:float)->float:
 if x< -6240. or x>8100. or z< -4596. or z>3192.:return region.raw(x,z)
 var xx=(x+6672.)/12.
 var zz=(z+4800.)/12.
 var i=int(xx)
 var j=int(zz)
 if i<0 or i>=1246 or j<0 or j>=700:return 0.
 var u=xx-i
 var v=zz-j
 var t=j*1247+i
 if u+v<=1.:
  return elevation[t]*(1.-u-v)+elevation[t+1]*u+elevation[t+1247]*v
 return elevation[t+1248]*(u+v-1.)+elevation[t+1247]*(1.-u)+elevation[t+1]*(1.-v)

const Kai=preload("res://scripts/hkia_t1/kai_tak.gd")
func street_y(x:float,z:float,reference=-5000.)->float:
 if x>1600. and x<5000. and z< -810.:
  var q=Kai.coords(x,z)
  if Kai.site(q):return Kai.floor_at(q)
 var level=ground(x,z)+paths.rise(x,z)
 if x>1341. and x<1641. and z> -4581. and z< -4239. and is_instance_valid(kai_tak):
  level=kai_tak.hill.surface(x,z,level)
 if x>=-12845.25 and x<=-12776.25 and z>=-2231. and z<=-2092.:return 2.142
 if (x>=minimum.x and x<=maximum.x and z>=minimum.y and z<=maximum.y) or region.bridge_map.is_empty():return level
 if reference< -4000. and region.land_at(x,z):
  if region.walk_bins.has(Vector2i(floori(x/12.),floori(z/12.))):return region.local_walk(x,z,level,reference)
  return level
 if reference> -4000.:return region.local_walk(x,z,level,reference)
 return region.upper(x,z,level,reference)

func grounded(x:float,z:float)->Vector3:
 return Vector3(x,street_y(x,z)+.079,z)

func is_land(x:float,z:float)->bool:
 if x>1600. and x<5000. and z< -810. and Kai.site(Kai.coords(x,z)):return true
 # A short approach deck joins this waterfront doorway to the bank.
 if absf(x-7045.5)<3.49 and absf(z-855.)<3.76:
  var p=Vector2(x-7044.467,z-856.71)
  var axis=Vector2(.67933,-.73383)
  if absf(p.cross(axis))<1.744 and p.dot(axis)>=-.05 and p.dot(axis)<=4.411:return true
 if x<minimum.x or x>maximum.x or z<minimum.y or z>maximum.y:return region.land_at(x,z) or region.upper(x,z)> -4000.
 return dry.get_pixel(int((x+7200.)*.5),int((z+5400.)*.5)).r>.4

func cell(x:float,z:float)->Vector2i:
 return Vector2i(floori(x/180.),floori(z/180.))

func key(c:Vector2i)->String:
 return str(c.x)+","+str(c.y)

func neighbors(p:Vector3,r=1):
 var a=cell(p.x,p.z)
 var data=[]
 for x in range(a.x-r,a.x+r+1):
  for z in range(a.y-r,a.y+r+1):
   data.append(str(x)+","+str(z))
 return data

# A concave mesh tests faces, not the solid behind them. Retain a small
# spatial index for door returns, vehicle dismounts and old save positions.
var solids={}
func index_footprints():
 var idx=-1
 for row in library.json_file("res://world/grounded_shells.hkd"):
  idx+=1
  if row.size()==36 and absf(row[0]-1750.33)<.002 and absf(row[1]+4739.78)<.002:continue
  if airport_polygon(row) or lot_cut(row[0],row[1]):continue
  var vertices=PackedVector2Array()
  var bounds=Rect2(Vector2(row[0],row[1]),Vector2.ZERO)
  for i in range(0,row.size(),2):
   var pt=Vector2(row[i],row[i+1])
   bounds=bounds.expand(pt)
   vertices.append(pt)
  if cleared_for_hill(row[0],row[1]) or cleared_for_hill(bounds.get_center().x,bounds.get_center().y):continue
  var entry=library.passages.shell(idx,bounds,vertices)
  for i in range(floori(bounds.position.x/38.),floori(bounds.end.x/38.)+1):
   for j in range(floori(bounds.position.y/38.),floori(bounds.end.y/38.)+1):
    var k=Vector2i(i,j)
    if not solids.has(k):solids[k]=[]
    solids[k].append(entry)

func in_shell(at:Vector3)->bool:
 if at.x>1600. and at.x<5000. and at.z< -810. and Kai.site(Kai.coords(at.x,at.z)):return false
 var pt=Vector2(at.x,at.z)
 var key=Vector2i((pt/38.).floor())
 if not solids.has(key):return false
 for row in solids[key]:
  if preload("res://scripts/street_passages.gd").blocks(row,pt,at.y+1.95):return true
 return false

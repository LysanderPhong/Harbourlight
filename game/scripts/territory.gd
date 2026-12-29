extends RefCounted
# Sector coordinates follow the same metre grid as the original harbour survey.
const ORIGIN_X=-37440.
const ORIGIN_Z=-31680.
const NX=63
const NZ=44
const X_COUNT=6049
const Z_COUNT=4177
const ROW_BYTES=3025
const PITCH=1152.
const PATH="res://world/territory/"
var grade=preload("res://scripts/suburb_foundation.gd").new()
var roof_plant=preload("res://scripts/roof_plant.gd").new()
var levels:PackedByteArray
var land:PackedByteArray
var index={}
var active={}
var queue=[]
var centre=Vector2i(9999,9999)
var grain=2
var enabled=false
var installed=0
var requests=0
var bridge_map={}
var walk_faces:PackedByteArray
var walk_bins={}
# Vertical surface queries use the triangles that actually appear in the road
# mesh. Only the occupied cell is decoded and there is no ray from sky level.
var ridge_tiles={}
var ridge_thin={}
var bank_plants={}
func index_walks():
 var trails=JSON.parse_string(inflate("ridge_index").get_string_from_utf8())
 bank_plants=trails.plants
 for tile in trails.tiles:ridge_tiles[Vector2i(int(tile[0]),int(tile[1]))]=true
 for sector in trails["clear"]:ridge_thin[int(sector)]=trails["clear"][sector]
 walk_faces=inflate("walk_faces")
 walk_faces.append_array(inflate("ridge_treads"))
 var pos=0
 while pos+8<=walk_faces.size():
  var key=Vector2i(walk_faces.decode_s16(pos),walk_faces.decode_s16(pos+2))
  var n=walk_faces.decode_u32(pos+4)
  pos+=8
  walk_bins[key]=Vector2i(pos,pos+n)
  pos+=n

func local_walk(x:float,z:float,ground:float,ref:float)->float:
 var key=Vector2i(floori(x/12.),floori(z/12.))
 if not walk_bins.has(key):return upper(x,z,ground,ref)
 var span=walk_bins[key]
 var best=ground
 for ix in range(span.x,span.y,36):
  var a=Vector2(walk_faces.decode_float(ix),walk_faces.decode_float(ix+8))
  var b=Vector2(walk_faces.decode_float(ix+12),walk_faces.decode_float(ix+20))-a
  var c=Vector2(walk_faces.decode_float(ix+24),walk_faces.decode_float(ix+32))-a
  var delta=Vector2(x,z)-a
  var area=b.cross(c)
  if absf(area)<.001:continue
  var u=delta.cross(c)/area
  var v=b.cross(delta)/area
  if u<-.001 or v<-.001 or u+v>1.001:continue
  var h=walk_faces.decode_float(ix+4)*(1.-u-v)+walk_faces.decode_float(ix+16)*u+walk_faces.decode_float(ix+28)*v
  # A newly spawned walker may be well above the underlying hillside.
  if ref< -4000. or h<=maxf(ground,ref)+.248:best=maxf(best,h)
 return best

var elevations:PackedByteArray
var forest_table={}
var forest_data:PackedByteArray
var stream_time=0
var started=false
var last_rebuild=0
var cache={}
var order=[]
var ranges={"t":2850.,"r":12800.,"b":5600.,"d":2600.,"f":4200.,"c":2200.,"u":3000.,"p":1600.,"v":1750.,"j":1600.}
func inflate(file:String)->PackedByteArray:
 var path="res://world/"+file+".hkd"
 if not FileAccess.file_exists(path):return PackedByteArray()
 var raw=FileAccess.get_file_as_bytes(path)
 if raw.size()<4:return PackedByteArray()
 return raw.slice(4).decompress(raw.decode_u32(0),FileAccess.COMPRESSION_DEFLATE)
var near_grid=Vector2i(-500,-500)
var lighting_tiles={}
var field_layers={}
var shadegrid:FileAccess
var atlas:Texture2DArray
const LIT_SURFACES=["facade","terrain","road","roof","crown","walk","track","runway"]
var shade_queue=[]
var shade_mask=Vector4i.ZERO
var shade_last_frame=-1
var shade_uploads=0
func publish_mask(city):
 for name in LIT_SURFACES:
  city.library.mats[name].set_shader_parameter("districts_ready",shade_mask)

func occlusion_at(city,center:Vector2i):
 if shadegrid==null or center==near_grid:return
 if atlas==null:
  atlas=Texture2DArray.new()
  var layers:Array[Image]=[]
  var neutral=Image.create(384,384,false,Image.FORMAT_RGBA8)
  neutral.fill(Color(0.,0.,1.,0.))
  for i in 81:layers.append(neutral)
  if atlas.create_from_images(layers)!=OK:
   shadegrid=null
   return
  for name in LIT_SURFACES:city.library.mats[name].set_shader_parameter("districts_light",atlas)
 near_grid=center
 # A teleport invalidates previous requests. Keep overlapping ring slots, but
 # never sample a tile from the other edge until its replacement is ready.
 shade_mask=Vector4i.ZERO
 shade_queue.clear()
 for y in range(-4,5):
  for x in range(-4,5):
   var at=center+Vector2i(x,y)
   if at.x<0 or at.x>=NX or at.y<0 or at.y>=NZ:continue
   var k=at.x+at.y*NX
   if not lighting_tiles.has(k):continue
   var layer=posmod(at.x,9)+9*posmod(at.y,9)
   if field_layers.get(layer,-1)==k:
    shade_mask[layer/21]|=1<<(layer%21)
   else:shade_queue.append(Vector3i(x*x+y*y,k,layer))
 shade_queue.sort_custom(func(a,b):return a.x>b.x)
 for name in LIT_SURFACES:city.library.mats[name].set_shader_parameter("districts_centre",Vector2(center))
 publish_mask(city)

var estate_light:Image

func shade_image(k:int,data:PackedByteArray)->Image:
 var tile=Image.create_from_data(384,384,false,Image.FORMAT_RGBA8,data)
 if k!=838:return tile
 # The two old 92 m podiums still darken the public footpath. Only patch
 # the original survey, never overwrite a rebaked atlas or the whole tile.
 if tile.get_pixel(245,32).to_rgba32()!=0x4c5e270f or tile.get_pixel(250,57).to_rgba32()!=0x26434f00:return tile
 if estate_light==null:
  var compressed=FileAccess.get_file_as_bytes("res://scripts/yul_838.hkd")
  if compressed.is_empty():return tile
  var patch=compressed.decompress(61*78*4,FileAccess.COMPRESSION_DEFLATE)
  if patch.size()!=61*78*4:return tile
  estate_light=Image.create_from_data(61,78,false,Image.FORMAT_RGBA8,patch)
 tile.blit_rect(estate_light,Rect2i(0,0,61,78),Vector2i(225,13))
 return tile

func publish_shade(city):
 if shade_queue.is_empty() or shade_last_frame==Engine.get_process_frames():return
 shade_last_frame=Engine.get_process_frames()
 var began=Time.get_ticks_usec()
 for i in 2:
  if shade_queue.is_empty() or (i>0 and Time.get_ticks_usec()-began>=1200):break
  var task:Vector3i=shade_queue.pop_back()
  var item=lighting_tiles[task.y]
  shadegrid.seek(item.x)
  var data=shadegrid.get_buffer(item.y).decompress(589824,FileAccess.COMPRESSION_DEFLATE)
  if data.size()!=589824:continue
  atlas.update_layer(shade_image(task.y,data),task.z)
  field_layers[task.z]=task.y
  shade_mask[task.z/21]|=1<<(task.z%21)
  shade_uploads+=1
 publish_mask(city)

func setup():
 if RenderingServer.get_rendering_device()!=null and FileAccess.file_exists("res://world/shadegrid.hkd"):
  shadegrid=FileAccess.open("res://world/shadegrid.hkd",FileAccess.READ)
  while shadegrid.get_position()+8<=shadegrid.get_length():
   var k=shadegrid.get_32()
   var size=shadegrid.get_32()
   lighting_tiles[k]=Vector2i(shadegrid.get_position(),size)
   shadegrid.seek(shadegrid.get_position()+size)
 levels=inflate("altitudes")
 land=inflate("coast")
 enabled=levels.size()==X_COUNT*Z_COUNT*2 and land.size()==ROW_BYTES*((Z_COUNT-1)*4+1)
 if not enabled:
  push_error("Region surface data is incomplete")
  return
 index_walks()
 for file in DirAccess.get_files_at(PATH):
  if not file.ends_with(".hkm"):continue
  var tag=file.get_basename()
  var k=int(tag.substr(1))
  if not index.has(k):index[k]={}
  index[k][tag.left(1)]=tag
 if FileAccess.file_exists("res://world/transoms.hkd"):
  elevations=inflate("transoms")
  var pos=0
  while pos+6<=elevations.size():
   var key=Vector2i(elevations.decode_s16(pos),elevations.decode_s16(pos+2))
   var n=elevations.decode_u16(pos+4)
   bridge_map[key]=Vector2i(pos+6,n)
   pos+=6+n*32
 if FileAccess.file_exists("res://world/ranges.hkd"):
  forest_data=inflate("ranges")
  var pos=0
  while pos+8<=forest_data.size():
   var k=forest_data.decode_u32(pos)
   var sz=forest_data.decode_u32(pos+4)
   forest_table[k]=Vector2i(pos+8,sz)
   pos+=8+64*sz
   if not index.has(k):index[k]={}
   index[k].f="f"+str(k)
 print("Hong Kong | ",index.size()," sectors   ",bridge_map.size()," viaduct cells   ",forest_table.size()," woods")
func raw(x:float,z:float)->float:
 var fx=(x-ORIGIN_X)/12.
 var fz=(z-ORIGIN_Z)/12.
 if fx<.0 or fz<.0 or fx>=X_COUNT-1 or fz>=Z_COUNT-1 or not enabled:return .0
 var xx=int(fx)
 var zz=int(fz)
 var t=(xx+zz*X_COUNT)*2
 var u=fx-xx
 var v=fz-zz
 if u+v<=1.:
  return .02*(float(levels.decode_u16(t))*(1.-u-v)+float(levels.decode_u16(t+2))*u+float(levels.decode_u16(t+X_COUNT*2))*v)
 return .02*(float(levels.decode_u16(t+X_COUNT*2+2))*(u+v-1.)+float(levels.decode_u16(t+X_COUNT*2))*(1.-u)+float(levels.decode_u16(t+2))*(1.-v))
func land_at(x:float,z:float)->bool:
 if not enabled:return false
 var i=roundi((x-ORIGIN_X)/3.)
 var j=roundi((z-ORIGIN_Z)/3.)
 if i<0 or i>(X_COUNT-1)*4 or j<0 or j>(Z_COUNT-1)*4:return false
 return (land[(i>>3)+j*ROW_BYTES] & (1<<(i&7)))!=0
func upper(x:float,z:float,baseline=-5000.,ref=-5000.)->float:
 var pin=Vector2i(floori(x/60.),floori(z/60.))
 if not bridge_map.has(pin):return baseline
 var p=bridge_map[pin]
 var best=baseline
 var pt=Vector2(x,z)
 var delta=absf(ref-best)
 for j in p.y:
  var ix=p.x+32*j
  var a=Vector2(elevations.decode_float(ix),elevations.decode_float(ix+4))
  var d=Vector2(elevations.decode_float(ix+8),elevations.decode_float(ix+12))
  var frac=clampf((pt-a).dot(d)*elevations.decode_float(ix+16),0.,1.)
  if (pt-a-d*frac).length_squared()>elevations.decode_float(ix+20):continue
  var deck=elevations.decode_float(ix+24)+elevations.decode_float(ix+28)*frac
  if ref< -4000.:
   best=maxf(best,deck)
  elif deck<=ref+.248 and absf(ref-deck)<delta:
   best=deck
   delta=absf(ref-deck)
 return best
var woods=preload("res://scripts/woodland.gd").new()
var grove_horizon=4050.
func tree_patch(city,k:int):
 var v=forest_table[k]
 var mm=MultiMesh.new()
 mm.transform_format=MultiMesh.TRANSFORM_3D
 mm.use_custom_data=true
 mm.mesh=city.library.model("treetop")
 var buf=forest_data.slice(v.x,v.x+64*v.y).to_float32_array()
 var count:int=v.y
 if ridge_thin.has(k):
  # Indices are sorted in the source pack. Swap from the tail backwards.
  var skip=ridge_thin[k]
  for j in range(skip.size()-1,-1,-1):
   var at=int(skip[j])
   if at<0 or at>=count:continue
   count-=1
   for t in 16:buf[16*at+t]=buf[16*count+t]
  buf.resize(count*16)
 var corner=Vector2(ORIGIN_X+(k%NX)*PITCH,ORIGIN_Z+floori(float(k)/NX)*PITCH)
 woods.remember(k,corner,PITCH,buf)
 mm.instance_count=count
 if count>0:mm.buffer=buf
 var node=MultiMeshInstance3D.new()
 node.multimesh=mm
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 node.layers=2
 city.surface_root.add_child(node)
 node.set_instance_shader_parameter("grove_horizon",grove_horizon)
 return node
# Four independent pages bound both in-flight decodes and decoded data.
# A job holds no reference to the region, city, shared library or nodes.
class Page:
 extends RefCounted
 var path:String
 var done=Semaphore.new()
 var received=false
 var surfaces:Array
 var mesh:ArrayMesh
 func decode():
  surfaces=preload("res://scripts/library.gd").decode_surfaces(path)
  done.post()
 func collect(block:bool)->bool:
  if received:return true
  if block:done.wait()
  elif not done.try_wait():return false
  received=true
  return true

# Forward+ competes for the project's single low-priority pool slot.
# Dedicated readers sleep when idle. They share only the bounded mailbox,
# never file handles, survey state, scene objects or renderer resources.
class Readers:
 extends RefCounted
 var lock=Mutex.new()
 var wake=Semaphore.new()
 var jobs=[]
 var threads=[]
 var stopping=false

 func start():
  for i in 2:
   var thread=Thread.new()
   if thread.start(read)==OK:threads.append(thread)
 func dispatch(page):
  if threads.is_empty():
   page.decode()
   return
  lock.lock()
  jobs.append(page)
  lock.unlock()
  wake.post()
 func read():
  while true:
   wake.wait()
   lock.lock()
   if stopping:
    lock.unlock()
    return
   var page=jobs.pop_front()
   lock.unlock()
   page.decode()
 func stop():
  lock.lock()
  stopping=true
  jobs.clear()
  lock.unlock()
  for worker in threads:wake.post()
  for worker in threads:worker.wait_to_finish()
  threads.clear()

const PAGE_LIMIT=4
var pages={}
var readers
func _notification(what):
 if what==NOTIFICATION_PREDELETE and readers:readers.stop()

func close_stream():
 if readers:
  readers.stop()
  readers=null
 pages.clear()

func prefetch(city):
 if not readers:
  readers=Readers.new()
  readers.start()
  if not city.tree_exiting.is_connected(close_stream):city.tree_exiting.connect(close_stream,CONNECT_ONE_SHOT)
 var wanted={}
 for j in range(queue.size()-1,-1,-1):
  var key:String=queue[j][1]
  if key.begins_with("f") or cache.has(key) or active.has(key):continue
  wanted[key]=true
  if wanted.size()>=PAGE_LIMIT:break
 for key in pages.keys():
  if not wanted.has(key) and pages[key].collect(false):pages.erase(key)
 for key in wanted:
  if pages.size()>=PAGE_LIMIT:break
  if pages.has(key):continue
  var page=Page.new()
  page.path=PATH+key+".hkm"
  readers.dispatch(page)
  pages[key]=page

func put(city,key:String,k:int,ready:ArrayMesh=null):
 var kind=key.left(1)
 if active.has(key):return
 var node
 if kind=="f":
  node=tree_patch(city,k)
 else:
  var layer=1 if kind in ["t","r","d"] else 2
  var shade=kind in ["p","b","c","u","v","j"]
  if cache.has(key):
   node=cache[key]
   cache.erase(key)
   order.erase(key)
   node.visible=true
  else:
   if ready:
    node=MeshInstance3D.new()
    node.mesh=ready
    node.layers=layer
    if not shade:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    city.surface_root.add_child(node)
   else:node=city.static_mesh(PATH+key+".hkm",city.surface_root,layer,shade)
   if kind=="b":
    if k==838:preload("res://scripts/yuen_estate.gd").new().install(city,node)
    roof_plant.install(node,key)
    node.set_instance_shader_parameter("hillside_lot",1.)
 node.name="HK_"+key
 node.visibility_range_end=ranges[kind]+1100.+(2900. if kind in ["f","b","c"] else .0)
 node.visibility_range_end_margin=160.
 if kind=="b" and flight_view:node.visibility_range_end=12500.
 active[key]=node
 installed+=1
 if kind=="t" or kind=="r":
  var alt=("r" if kind=="t" else "t")+str(k)
  if active.has(alt):drop(alt)
func drop(key):
 if key.begins_with("f"):woods.forget(int(key.substr(1)))
 var obj=active[key]
 active.erase(key)
 if key.left(1) in ["t","r","b","d"]:
  obj.visible=false
  cache[key]=obj
  order.append(key)
  # Trim only inactive meshes, without polling the renderer per tile.
  for surplus in mini(3,order.size()-[48,88,128][clampi(grain,0,2)]):
   var first=order.pop_front()
   cache[first].queue_free()
   cache.erase(first)
 else:obj.queue_free()
var expansion=1.
var flight_view=false
func set_flight_view(enabled_now:bool):
 if flight_view==enabled_now:return
 flight_view=enabled_now
 for key in active:
  if key.begins_with("b"):active[key].visibility_range_end=12500. if flight_view else ranges.b+4000.
 # Invalidate the cell on both transitions, even if the player has not moved.
 centre=Vector2i(9999,9999)

var last_slice=-1
func refresh(city,p0:Vector3,force:bool,budget_us:int=0):
 if not enabled:return
 if not started:roof_plant.setup(city)
 var p=Vector2(p0.x,p0.z)
 var center=Vector2i(((p-Vector2(ORIGIN_X,ORIGIN_Z))/PITCH).floor())
 if center!=near_grid:occlusion_at(city,center)
 var new_cell=Vector2i((p/256.).floor())
 var full=grain!=city.world_lod
 if new_cell!=centre or force or full:
  grade.follow(city,new_cell)
  requests+=1
  centre=new_cell
  grain=city.world_lod
  var factor=[.72,.92,1.15][grain]
  # An uninterrupted sightline at Chek Lap Kok exposes entire ridges across
  # the water. Extend those parts of the skyline on the highest profile.
  var gulf=expansion*(1.-smoothstep(2617.,4986.,p.distance_to(Vector2(-25041.,-2408.)))) if grain==2 else .0
  # Account for the diagonal of a 1152 m cell and the 256 m update grid.
  # Distant crowns finish fading before their sector leaves the working set.
  var horizon=minf(7400.,ranges.f*factor-780.+2420.*gulf)
  if not is_equal_approx(grove_horizon,horizon):
   grove_horizon=horizon
   for key in active:
    if key.begins_with("f"):active[key].set_instance_shader_parameter("grove_horizon",horizon)
  var count=ceili((ranges.r*factor+975.)/PITCH)
  var wanted={}
  queue.clear()
  for j in range(maxi(0,center.y-count),mini(NZ,center.y+count+1)):
   for i in range(maxi(0,center.x-count),mini(NX,center.x+count+1)):
    var k=i+j*NX
    if not index.has(k):continue
    var d=p.distance_to(Vector2(ORIGIN_X+(i+.5)*PITCH,ORIGIN_Z+(j+.5)*PITCH))
    var near_distance=985.+factor*823.+1435.*gulf
    var close=d<near_distance or (d<near_distance+315. and active.has("t"+str(k)))
    for kind in index[k]:
     var key=index[k][kind]
     if kind=="t" and not close or kind=="r" and close:continue
     var keep=ranges[kind]*factor+395.+(460. if active.has(key) else .0)
     if gulf>.0:
      if kind=="f":keep+=2420.*gulf
      elif kind=="b":keep+=1707.*gulf
      elif kind=="c":keep+=625.*gulf
     if flight_view and kind=="b":
      keep=maxf(keep,[7750.,9600.,12050.][grain]+(360. if active.has(key) else .0))
     if d>keep and kind!="t":continue
     wanted[key]=true
     if not active.has(key):
      var priority=d+(.0 if kind=="t" else 4. if kind=="b" else 8.)
      if flight_view:
       # Draw the terrain and skyline before loading small props after a long skip.
       if kind=="b":priority=d*.46
       elif kind in ["t","r"]:priority=d*.55
       elif kind not in ["d","c"]:priority+=1320.
      queue.append([priority,key,k])
  for key in active.keys():
   if not wanted.has(key):
    if key.left(1) in ["t","r"]:
     var paired=("r" if key.left(1)=="t" else "t")+key.substr(1)
     if wanted.has(paired):continue
    drop(key)
  queue.sort_custom(func(a,b0):return a[0]>b0[0])
  last_rebuild=Time.get_ticks_msec()
 # Several physics ticks may run before one rendered frame. Spend the
 # streaming budget once, except for warps and fast airborne traversal.
 var frame=Engine.get_process_frames()
 if not force and not flight_view and last_slice==frame and started:return
 last_slice=frame
 var started_us=Time.get_ticks_usec()
 var room_time=2010 if grain>=1 else 1530
 if flight_view and not queue.is_empty() and queue.back()[0]<2450.:room_time=3700
 if budget_us>0:room_time=budget_us
 if not queue.is_empty() or not pages.is_empty():prefetch(city)
 while not queue.is_empty():
  var next=queue.back()
  if (not force or next[0]>(4220. if flight_view else 1540.)) and Time.get_ticks_usec()-started_us>room_time:break
  var ready:ArrayMesh
  var key:String=next[1]
  if not key.begins_with("f") and not cache.has(key):
   var immediate=force and next[0]<=(4220. if flight_view else 1540.)
   var page=pages.get(key)
   if not page:
    if not immediate:break
   else:
    if not page.collect(immediate):break
    ready=city.library.mesh_from(PATH+key+".hkm",self,page,0 if immediate else started_us+room_time)
    if not ready:break
    pages.erase(key)
  queue.pop_back()
  put(city,key,next[2],ready)
  if ready:prefetch(city)
 woods.update(city,p0,grain)
 stream_time=Time.get_ticks_usec()-started_us
 started=true

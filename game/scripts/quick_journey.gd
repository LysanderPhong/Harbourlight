extends RefCounted

# Only one jump may own the terminal or the terrain loader. Keep the
# current player, trip and save state intact until a complete destination
# is ready. Local warps and hot terminal entries still run immediately.
var airport=-1
var site=-1
var destination=Vector3.ZERO
var title=""
var fraction=.0
var first=false
var peak_count=0

var covered=false
func uncover(g):
 if covered:g.get_viewport().disable_3d=false
 covered=false

func open(g):
 first=true
 peak_count=0
 fraction=.0
 g.open_panel("journey")
 # The full-window loading card is opaque. Do not submit the hidden
 # source city while the destination is being uploaded.
 covered=g.panel=="journey" and not g.get_viewport().disable_3d and g.hud.visible
 if covered:g.get_viewport().disable_3d=true

func residence(g):
 var courts=g.scenery.residences
 var i=courts.next_stop
 var area=courts.sites[i]
 var h=area.homes[0]
 var mark=h.door+Vector2.DOWN.rotated(-h.angle)*8.3
 if not g.is_processing() or not g.city.region.enabled or Vector2(g.player.position.x,g.player.position.z).distance_squared_to(mark)<14400.:
  courts.visit(g)
  return
 site=i
 title=area.title
 destination=g.city.grounded(mark.x,mark.y)
 open(g)

# Read the cold station dependencies while the player chooses a gate.
# Resources go through Godot's original importer and the normal game
# caches. Limit outstanding work, even across repeated F3 / Esc presses.
var requests={}
var pending_files=[]
var file_count=0
var outside_steps=0
func prime(g):
 var e=g.explore
 if e.current>=0 or e.airport_cache.room or not g.is_processing():return
 pending_files.clear()
 for item in e.airport_cache.STATION_MAPS:
  var path="res://art/"+item
  if not e.b.texture_cache.has(item) and not requests.has(path):
   pending_files.append([path,item,false])
 for key in ["yan","ho","lin","chi","lei","ming","wan","yat","wai","cho"]:
  var path="res://people/"+key+".glb"
  if not e.airport_cache.Cast.cast_library.has(key) and not requests.has(path):
   pending_files.append([path,key,true])
 file_count=pending_files.size()+requests.size()
 poll(g)

func poll(g):
 if requests.is_empty() and pending_files.is_empty():return
 var e=g.explore
 for path in requests.keys():
  var status=ResourceLoader.load_threaded_get_status(path)
  if status==ResourceLoader.THREAD_LOAD_IN_PROGRESS:continue
  var item=requests[path]
  requests.erase(path)
  if status==ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:continue
  var asset=ResourceLoader.load_threaded_get(path)
  if not asset:continue
  if item[2]:e.airport_cache.Cast.cast_library[item[1]]=asset
  else:e.b.texture_cache[item[1]]=asset
 if g.panel!="hkg" and airport<0:
  pending_files.clear()
  return
 while requests.size()<4 and not pending_files.is_empty():
  var item=pending_files.pop_front()
  if ResourceLoader.load_threaded_request(item[0])==OK:requests[item[0]]=item

func terminal(g,id):
 var c=g.explore.airport_cache
 if id in [20,21] or g.explore.current>=0 or not g.is_processing() or (c.room and c.next==c.tasks.size()):return false
 airport=id
 outside_steps=0
 title=g.airport_menu.ITEMS[id][0]
 open(g)
 return true

func cancel(g):
 uncover(g)
 if airport>=0 and g.explore.airport_cache.room:g.explore.airport_cache.forget()
 if site>=0 and not first:
  # The source is still occupied. Re-request any distant terrain evicted
  # by the new site, including the previous height and lighting origin.
  g.city.region.refresh(g.city,g.player.position,true)
 site=-1
 airport=-1
 g.close_panel()

func frame(g):
 if first:
  first=false
  return
 if airport>=0:
  var e=g.explore
  var c=e.airport_cache
  if not c.room:
   var remaining=pending_files.size()+requests.size()
   if remaining:
    fraction=.22*(1.-float(remaining)/maxi(1,file_count))
    return
   c.begin(e)
   return
  if c.next<c.tasks.size():
   c.advance(e,10500)
   # The assembly list can grow as each satellite reveals its own bins.
   fraction=maxf(fraction,.22+.59*float(c.next)/maxi(1,c.tasks.size()))
   return
  if not e.city.airport:
   var start=Time.get_ticks_usec()
   while not e.city.airport and Time.get_ticks_usec()-start<9000:
    c.exterior_step(e)
    outside_steps+=1
   fraction=.81+.17*float(outside_steps)/(12.+outside_steps)
   return
  uncover(g)
  var id=airport
  airport=-1
  g.airport_menu.click(g,4100+id)
  return
 if site>=0:
  var region=g.city.region
  region.refresh(g.city,destination,false,8500)
  var left=0
  for j in range(region.queue.size()-1,-1,-1):
   if region.queue[j][0]>1540.:break
   left+=1
  peak_count=maxi(peak_count,left+1)
  fraction=1.-float(left)/peak_count
  if left:return
  uncover(g)
  site=-1
  g.close_panel()
  g.scenery.residences.visit(g)

func draw(u):
 var w=u.w
 var h=u.h
 var x=.5*w
 var y=.51*h
 var span=minf(w*.6,520.)
 u.fill(0,0,w,h,Color("091a26"))
 u.txt("HKG     /     HONG KONG INTERNATIONAL" if airport>=0 else "暮 港     /     HARBOURLIGHT",x,y-65.,17,u.GOLD,u.BOLD,1)
 u.txt(title,x,y-12.,36,u.PAPER,u.BOLD,1)
 u.fill(x-span*.5,y+42.,span,3.,Color("324650"))
 u.fill(x-span*.5,y+42.,maxf(2.,span*fraction),3.,u.GOLD)
 u.txt("正在前往     ·     Esc 取消",x,y+87.,18,u.MUTED,u.REG,1)

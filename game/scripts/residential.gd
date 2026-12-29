extends RefCounted

# Small infill sites. +Z goes out of the garden to the surveyed edge of
# the public walk, independently of the axes of individual buildings.
# address, X, Z, bearing, walk length, lawn radius, plan of the ground,
# house rows [right, forward, bearing relative to street, style, storeys].
const SITES=[
 ["元朗  棠溪里",-13834,-15972,2.558,67.1,42,0,[
  [-20,-9,1.22,0,1],[3,-25,-.14,1,1],[21,-4,-1.46,0,1],[-16,17,1.97,1,1],[15,19,-2.37,0,1]]],
 ["沙田  松庭邨",2478,-10221,-2.356,38.2,31,1,[
  [-14,-6,1.24,3,13],[13,-5,-1.38,3,18]]],
 ["港島西  碼頭工舍",-3809,1397,-1.168,51.1,35,2,[
  [-17,4,PI*.5,5,5],[2,-18,0,6,7],[17,5,-PI*.5,5,4]]],
 ["粉嶺  竹嶺別墅",-2109,-21060,2.665,67.5,44,3,[
  [-21,13,1.81,2,1],[-19,-12,1.33,2,1],[5,-26,-.23,0,1],[22,-6,-1.56,2,1],[19,19,-2.15,2,1]]],
 ["屯門  青瓷臺",-19070,-13428,1.431,57.6,39,1,[
  [-19,5,1.62,4,12],[-8,-20,.18,7,16],[17,-13,-.73,4,9],[19,14,-2.29,7,6]]],
 ["元朗  榕蔭坊",-13881,-17592,.771,48.8,35,3,[
  [-17,0,1.57,1,1],[2,-20,-.19,1,1],[16,6,-1.95,2,1]]],
 ["東涌  海風里",-23671,1370,-1.027,44.4,31,2,[
  [-14,-6,1.57,7,9],[13,-4,-1.57,4,8]]],
 ["鰂魚涌  南窗社",5578,1788,2.016,48.8,36,0,[
  [-17,-5,1.37,6,8],[3,-19,-.21,5,5],[16,5,-1.93,6,11]]],
 ["元朗  芒溪苑",-14774,-16808,1.651,62.2,42,1,[
  [-21,-13,1.28,3,11],[5,-24,-.23,3,14],[22,-3,-1.41,4,9],[-17,15,2.23,4,7],[16,23,-2.77,3,8]]],
 ["屯門  赤嶺花園",-18503,-14233,.869,51.1,36,0,[
  [-18,2,1.38,0,1],[1,-19,0,0,1],[18,4,-1.75,1,1]]],
 ["沙田  禾塘里",1944,-8741,2.504,33.6,28,2,[
  [-13,0,PI*.5,5,4],[13,0,-PI*.5,6,6]]],
 ["港島  銅庭",2532,1762,-.887,49.,35,3,[
  [-16,3,1.77,4,11],[3,-17,-.18,7,8],[17,8,-1.93,7,13]]],
 ["港島東  山茶徑",6804,1843,-.943,49.4,35,0,[
  [-16,4,1.76,2,1],[0,-19,.08,1,1],[17,1,-1.56,2,1]]]]
const FIRST=940050000
const SIZE=[Vector2(8.2,7.),Vector2(8.2,7.),Vector2(8.2,7.),Vector2(9.,6.9),Vector2(8.3,6.4),Vector2(9.42,5.6),Vector2(7.25,6.),Vector2(7.24,6.56)]
const EXTERIOR=preload("res://scripts/courts.gd")
const GARDEN=preload("res://scripts/court_garden.gd")
const HOME=preload("res://scripts/court_home.gd")
var sites=[]
var cells={}
var next_stop=0

static func owns(tag:int):
 return tag>=FIRST and tag<FIRST+SITES.size()*10

func install(city):
 for i in SITES.size():
  var a=SITES[i]
  var origin=Vector2(a[1],a[2])
  var site={"id":i,"centre":origin,"yaw":a[3],"road":a[4],"radius":a[5],"form":a[6],"title":a[0],"homes":[],"paths":[]}
  for j in a[7].size():
   var row=a[7][j]
   var yaw=a[3]+row[2]
   var at=origin+Vector2(row[0],row[1]).rotated(-a[3])
   var style=row[3]
   var dim=SIZE[style]
   var door=at+Vector2.DOWN.rotated(-yaw)*dim.y
   var datum=city.street_y(door.x,door.y)
   var plan=0 if style<=2 else (2 if style in [5,6] else 1)
   var pitch=[6.21,3.15,3.72][plan]
   var height=(row[4]-1)*pitch+(6.21 if plan==0 else 3.93)
   var poly=[]
   var corners=PackedVector2Array()
   for uv in [Vector2(-1,-1),Vector2(1,-1),Vector2.ONE,Vector2(-1,1)]:
    var pt=at+(uv*dim).rotated(-yaw)
    corners.append(pt)
    poly.append(pt.x)
    poly.append(pt.y)
   var tag=FIRST+i*10+j
   var title=a[0]+"  "+"ABCDE"[j]+(" 號" if plan==0 else " 座")
   var entry=[at.x,at.y,datum+height,1,title,tag,poly]
   site.homes.append({"at":at,"angle":yaw,"door":door,"dim":dim,"base":datum,"plan":plan,"pitch":pitch,"h":height,"style":style,"floors":row[4],"entry":entry,"outline":corners})
  sites.append(site)
  var cell=Vector2i((origin/180.).floor())
  if not cells.has(cell):cells[cell]=[]
  cells[cell].append(site)
  EXTERIOR.new().build_site(city,site)
  GARDEN.prepare(city,site)
  var bounds=Rect2(origin,Vector2.ZERO)
  for path in site.paths:
   for point in path:bounds=bounds.expand(point)
  for home in site.homes:
   for point in home.outline:bounds=bounds.expand(point)
  site.map_bounds=bounds.grow(.04)
 HOME.prepare(city.library)

func visit(g):
 var site=sites[next_stop]
 next_stop=(next_stop+1)%sites.size()
 var home=site.homes[0]
 var v=home.door+Vector2.DOWN.rotated(-home.angle)*8.3
 g.warp(v.x,v.y,home.angle,false,true)
 g.notice(site.title+"   ·   E 入户"+("   F 选层" if home.floors>1 else "")+"   Shift+M 下一站",3.5)

func probe(e,p:Vector3)->bool:
 var at=Vector2(p.x,p.z)
 for site in sites:
  if at.distance_squared_to(site.centre)>2500.:continue
  for home in site.homes:
   var v=(at-home.door).rotated(home.angle)
   if absf(v.x)>1.73 or v.y<-.14 or v.y>2.86 or absf(p.y-home.base)>1.25:continue
   var entry=home.entry
   if e.estate_id!=entry[5]:
    e.estate_id=entry[5]
    e.estate_level=mini(home.floors,2)
   e.estate_plan=home.plan
   var pane=home.at-Vector2.DOWN.rotated(-home.angle)*(home.dim.y+(3.35 if home.plan==0 else 1.61))
   var y=home.base+(.11 if home.plan==0 else 3.93+(e.estate_level-2)*home.pitch)
   e.estate_window=Vector3(pane.x,y,pane.y)
   e.estate_yaw=PI+home.angle
   e.door=entry
   e.poi=-1
   e.show_door=entry[4]+(" · "+str(e.estate_level)+" 楼   F 选层" if home.floors>1 else "")
   return true
 return false

func select_floor(e)->bool:
 if e.current>=0 or e.g.cars.driving or not probe(e,e.g.player.position):return false
 var k=e.estate_id-FIRST
 var levels=sites[floori(k*.1)].homes[k%10].floors
 if levels==1:return false
 e.estate_level=2 if e.estate_level>=levels else e.estate_level+1
 probe(e,e.g.player.position)
 e.g.sound.cue("click",-6.)
 e.g.notice(e.show_door,1.2)
 return true

# The survey pages predate these houses. Draw the surveyed outlines and
# entrance dots over the local map, clipping before they reach the frame.
func draw_plan(ui,area,centre,scale0):
 if scale0<.49:return
 var offset=area.get_center()
 var edge=area.grow(-2.)
 var clip=PackedVector2Array()
 for site in sites:
  var focus=offset+(site.centre-centre)*scale0
  if not area.grow(72.*scale0).has_point(focus):continue
  var plane=Transform2D(Vector2.RIGHT*scale0,Vector2.DOWN*scale0,offset-centre*scale0)
  # Skip polygon clipping on every HUD frame when the whole courtyard
  # fits inside the local map. Partial outlines still clip at the edge.
  var fits=edge.encloses(plane*site.map_bounds)
  if not fits and clip.is_empty():clip=PackedVector2Array([edge.position,Vector2(edge.end.x,edge.position.y),edge.end,Vector2(edge.position.x,edge.end.y)])
  for track in site.paths:
   var path=plane*track
   var strips=[path] if fits else Geometry2D.intersect_polyline_with_polygon(path,clip)
   for strip in strips:
    if strip.size()>1:ui.draw_polyline(strip,Color("729392"),maxf(1.,scale0*1.76),true)
  for home in site.homes:
   var outline=plane*home.outline
   var parts=[outline] if fits else Geometry2D.intersect_polygons(outline,clip)
   for part in parts:
    if part.size()<3:continue
    ui.draw_colored_polygon(part,Color(["977558","547a81","846858"][home.plan]))
    part.append(part[0])
    ui.draw_polyline(part,Color("bdc8b9"),1.,true)
   var door=offset+(home.door-centre)*scale0
   if edge.grow(-3.).has_point(door):ui.draw_circle(door,2.4,Color("ffcf84"))

func streets(sc,k,area,sb):
 for site in cells.get(k,[]):
  for home in site.homes:
   var pos=Vector3(home.at.x,home.base+(home.h-3.)*.5,home.at.y)
   sc.add_box(sb,pos,Vector3(2.*home.dim.x,home.h+3.,2.*home.dim.y),home.angle)
  GARDEN.attach(sc,area,site)

extends RefCounted
# Local in-game routing. The graph follows the rendered street centres and the
# game's fast crossings, with no dependencies on an outside service.
const SIZE=512.
var patches={}
var last_used=[]
var graph=AStar2D.new()
var line=PackedVector2Array()
var total=0.
var foot=preload('res://scripts/foot_guide.gd').new()
var next_cross=-1
var destination=Vector2.INF
var previous=Vector2.INF
var elapsed=.0
var stops=[]
# The regional map extends well beyond the central driving graph.
const MAX_APPROACH=580.
const OFF_MAP=Color("061321b0")
var masks={}
var sampling=Rect2()
var draft:Image
var sample_row=0
func build(data):
 stops=data
 var file=FileAccess.get_file_as_bytes("res://world/steering.hkd")
 var raw=file.slice(4).decompress(file.decode_u32(0),FileAccess.COMPRESSION_DEFLATE)
 var size=raw.decode_u32(0)
 var nodes=raw.slice(4,4+size).to_vector2_array()
 var links=raw.slice(8+size).to_int32_array()
 graph.reserve_space(nodes.size())
 for j in nodes.size():graph.add_point(j,nodes[j])
 for j in range(0,links.size(),2):graph.connect_points(links[j],links[j+1],false)

func fetch(i:Vector2i):
 if not patches.has(i):
  var file="res://world/atlas/%s_%s.hkd"%[i.x,i.y]
  if not FileAccess.file_exists(file):file="res://world/borough/%s_%s.hkd"%[i.x,i.y]
  var tile=null
  if FileAccess.file_exists(file):
   var picture=Image.new()
   if picture.load_png_from_buffer(FileAccess.get_file_as_bytes(file))==OK:
    tile=ImageTexture.create_from_image(picture)
  patches[i]=tile
  if last_used.size()>29:patches.erase(last_used.pop_front())
 else:last_used.erase(i)
 last_used.append(i)
 return patches[i]

func draw_land(control:Control,bounds:Rect2,mid:Vector2,rate:float):
 var sz=bounds.size/rate
 var extent=Rect2(mid-sz*.5,sz)
 var first=(extent.position/SIZE).floor()
 var last=(extent.end/SIZE).floor()
 control.draw_rect(bounds,Color("0e3043"))
 for x in range(int(first.x),int(last.x)+1):
  for y in range(int(first.y),int(last.y)+1):
   var key=Vector2i(x,y)
   var page=fetch(key)
   if not page:continue
   var space=Rect2(Vector2(key)*SIZE,Vector2.ONE*SIZE)
   var area=extent.intersection(space)
   if not area.has_area():continue
   var box=Rect2(bounds.position+(area.position-extent.position)*rate,area.size*rate+Vector2(.19,.19))
   var scale0=page.get_width()/SIZE
   var src=Rect2((area.position-space.position)*scale0,area.size*scale0)
   control.draw_texture_rect_region(page,box,src)

# Only the two full maps call this. Sample the actual access rule and
# shoreline, so a broad open zone never paints the sea as a street.
# 0 = water, 1 = restricted land, 2 = within the roaming limits.
func access_at(g,p:Vector2)->int:
 if not g.city.is_land(p.x,p.y):return 0
 return 2 if g.limits.gap(p)<=.0 else 1

# Keep a coarse preview while the fine mask is being prepared. Each
# generation is tied to a world rectangle, including fractional pan offsets.
func sample_mask(g,view:Rect2):
 var width=256 if masks.has(view) else 64
 var height=(width*9)>>4
 if draft==null or sampling!=view:
  sampling=view
  draft=Image.create_empty(width,height,false,Image.FORMAT_RGBA8)
  draft.fill(Color(OFF_MAP,.0))
  sample_row=0
 var step=view.size/Vector2(width,height)
 var shade=OFF_MAP if width>=256 else Color(OFF_MAP,.29)
 var region=g.city.region
 # At overview scale a texel can span an entire town. Sample the land
 # mask directly here. Bridges remain clear because the road grid is
 # already open on the decks. Cursor queries always use exact terrain.
 var broad=region.enabled and step.x>=100.
 var until=Time.get_ticks_usec()+2000
 while sample_row<height:
  var row=sample_row
  var z=view.position.y+(row+.5)*step.y
  for col in width:
   var x=view.position.x+(col+.5)*step.x
   if broad:
    if not region.land_at(x,z):continue
   elif not g.city.is_land(x,z):continue
   if g.limits.gap(Vector2(x,z))>.0:draft.set_pixel(col,row,shade)
  sample_row+=1
  if Time.get_ticks_usec()>=until:return
 if masks.size()>=6 and not masks.has(view):masks.erase(masks.keys()[0])
 masks[view]=ImageTexture.create_from_image(draft)
 draft=null

func drive_edge(g)->String:
 var car=g.cars
 if not car.driving or car.guide or g.taxi.stage!=0:return ""
 var pos=Vector2(g.player.position.x,g.player.position.z)
 if g.limits.gap(pos)>.0:return "已在漫游区外"
 var motion=car.impacts.velocity(null)
 var direction=Vector2(motion.x,motion.z)
 if direction.length_squared()<.25:direction=Vector2(-sin(car.yaw),-cos(car.yaw))
 direction=direction.normalized()
 for metres in range(4,121,4):
  var state=access_at(g,pos+direction*metres)
  if state!=2:
   var where="倒车" if car.speed<-.5 else "前方"
   return where+"约 %d m"%metres+(" 到岸边" if state==0 else " 到漫游边界")
 return ""

func draw_limits(control,g,bounds:Rect2,mid:Vector2,rate:float)->String:
 g.limits.build(g)
 var size=bounds.size/rate
 var view=Rect2(mid-size*.5,size)
 if not control.map_drag and (not masks.has(view) or masks[view].get_width()<256):
  sample_mask(g,view)
 var caption="漫游范围测绘中"
 if masks.has(view):
  control.draw_texture_rect(masks[view],bounds,false)
  caption="暗色陆地为漫游区外 · 范围示意"
 var pointer=control.get_local_mouse_position()
 if bounds.has_point(pointer):
  var state=access_at(g,mid+(pointer-bounds.get_center())/rate)
  caption+="    /    指针 · "+["水面","漫游区外","漫游区内"][state]
 var edge=drive_edge(g)
 if edge!="":caption+="    /    "+edge
 return caption

# Plan from the closest usable entrance on the regional map. This preview
# never sets metro.legs or changes the click-to-travel destination.
func rail_preview(ui,g,coords,selected:int,boundary:PackedVector2Array)->String:
 var m=g.explore.metro
 var pin=m.marked_gate(g)
 if selected<0 and pin>=0:selected=int(m.doors[pin].mid)
 if not m.valid(selected):return ""
 var pos=g.player.position
 var entry=m.nearest_gate(Vector2(pos.x,pos.z))
 if entry<0:return ""
 var origin=int(m.doors[entry].mid)
 if origin==selected:return ""
 var route=m.find(origin,selected)
 if route.is_empty():return ""
 var start=m.stops[origin].cn+" "+m.doors[entry].ref+"口"
 var first=route[0]
 var kind=int(first[0])
 var steps=0
 var transfers=[]
 for leg in route:
  var idx=int(leg[0])
  if idx!=10:steps+=leg[1].size()-1
  var points=PackedVector2Array()
  for k in leg[1]:points.append(coords[int(k)])
  var end=int(leg[1][-1])
  if end!=selected:transfers.append(m.stops[end].cn)
  for stroke in Geometry2D.intersect_polyline_with_polygon(points,boundary):
   if stroke.size()<2:continue
   ui.draw_polyline(stroke,ui.INK,11.,true)
   ui.draw_polyline(stroke,ui.PAPER,8.,true)
   ui.draw_polyline(stroke,Color(m.line_data(idx).color),4.6,true)
  for k in [int(leg[1][0]),end]:
   var at=coords[k]
   if ui.mp.grow(-13.).has_point(at):ui.ring(at.x,at.y,10.,ui.GOLD,2.7)
 var direction="步行换乘"
 if kind!=10:
  var terminal=int(first[2])
  direction=m.line_data(kind).cn+"往"+m.stops[terminal].cn
  var no=m.platform_no(origin,kind,terminal)
  if no!="":direction+=" "+no+"号月台"
 var via="经"+"、".join(transfers) if not transfers.is_empty() else ("直达" if kind!=10 else "通道")
 var last=pin if pin>=0 and int(m.doors[pin].mid)==selected else m.gate_id(selected)
 var goal=m.stops[selected].cn+" "+m.doors[last].ref+"口"
 var count="   ·   %d 站"%steps if steps>0 else ""
 return "%s   →   %s    /    %s    ·    %s%s"%[start,goal,direction,via,count]

# The street scene streams out between visits. Derive its location from
# the same exit and local offset as Stalls.build, even while it is unloaded.
func shop_anchor(ui,metro,id:int,site)->Vector2:
 if ui.zoom_level<2:return ui.to_map(metro.where(id))
 var gate=metro.doors[metro.gate_id(id)]
 var delta=Basis(Vector3.UP,gate.yaw)*Vector3(site[0],0.,site[1])
 return ui.to_map(Vector2(gate.spawn[0]+delta.x,gate.spawn[1]+delta.z))

func shop_slot(anchor:Vector2,area:Rect2,taken:Array,width:float)->Rect2:
 var dim=Vector2(width,30.)
 var nearby=[]
 var reach=Rect2(anchor-Vector2(width+58.,116.),Vector2(2.*width+116.,232.))
 for rect in taken:
  if reach.intersects(rect):nearby.append(rect.grow(3.))
 for dy in [0.,-32.,32.,-64.,64.,-96.,96.]:
  for dx in [width*.5+15.,-width*.5-15.,.0,width*.5+49.,-width*.5-49.]:
   if dx==.0 and dy==.0:continue
   var box=Rect2((anchor+Vector2(dx,dy)-dim*.5).round(),dim)
   if not area.encloses(box):continue
   var fits=true
   for rect in nearby:
    if rect.intersects(box):
     fits=false
     break
   if fits:return box
 return Rect2()

func shop_icon(ui,p:Vector2,tone:Color):
 # Striped awning, two posts and a counter. The symbol also keys the legend.
 ui.fill(p.x-9.,p.y-8.,18.,7.,tone)
 for dx in [-6.,.0,6.]:ui.fill(p.x+dx-1.5,p.y-8.,3.,5.,ui.INK)
 for dx in [-7.,5.]:ui.fill(p.x+dx,p.y-1.,2.,9.,tone)
 ui.fill(p.x-7.,p.y+4.,14.,4.,tone)

func draw_shops(ui,g,marker:Vector2,selected:int)->String:
 var metro=g.explore.metro
 var sites=g.districts.Stalls.SITES
 var memory=g.districts.memory
 var area=ui.mp.grow(-6.)
 var taken=[Rect2(marker-Vector2(19.,19.),Vector2(38.,38.))]
 for hit in ui.boxes:
  if hit[2]=="node":taken.append(hit[0])
 if g.point_way.is_finite():
  taken.append(Rect2(ui.to_map(g.point_way)-Vector2(14.,14.),Vector2(28.,28.)))
 # Mark the active errand without replacing the player's own road waypoint.
 var errand=g.districts.Errands.current(memory)
 if errand!="":
  var stop=g.districts.Errands.city(errand.left(3)) if memory.has("parcel") else errand.left(3)
  var target=ui.to_map(metro.where(int(metro.codes[stop])))
  if area.grow(-13.).has_point(target):
   ui.ring(target.x,target.y,11.,ui.INK,4.)
   ui.ring(target.x,target.y,11.,ui.GOLD,2.5)
   taken.append(Rect2(target-Vector2(12.,12.),Vector2(24.,24.)))
 var press=g.districts.press
 var assignment=press.target(memory)
 if metro.codes.has(assignment):
  var pin=ui.to_map(metro.where(int(metro.codes[assignment])))
  if area.grow(-18.).has_point(pin):
   ui.ring(pin.x,pin.y,15.,ui.INK,5.)
   ui.ring(pin.x,pin.y,15.,Color("65edcd"),2.7)
   taken.append(Rect2(pin-Vector2(17.,17.),Vector2(34.,34.)))
 var visits=0
 var stamps=0
 for code in sites:
  var site=sites[code]
  var count=int(memory.get(code+"0",false))+int(memory.get(code+"1",false))
  if count>0:visits+=1
  stamps+=count
  if not metro.codes.has(code):continue
  var id=int(metro.codes[code])
  var anchor=shop_anchor(ui,metro,id,site)
  if not area.has_point(anchor):continue
  var text=site[2].get_slice(" • ",1)+"   %d/2"%count
  var box=Rect2()
  if ui.zoom_level>=1:
   var width=ui.BOLD.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+43.
   box=shop_slot(anchor,area,taken,width)
  if not box.has_area():box=shop_slot(anchor,area,taken,30.)
  if not box.has_area():continue
  var tone=ui.ICE if count==2 else ui.GOLD
  var middle=box.get_center()
  var tip=anchor.clamp(box.position,box.end)
  # A short leader is enough at overview scale. Don't trace a long
  # displaced label across unrelated stations in a dense cluster.
  var start=anchor.move_toward(tip,9. if ui.zoom_level<2 else 3.)
  var leader=Rect2(start,Vector2.ZERO).expand(tip).grow(1.)
  var clear_line=tip.distance_to(anchor)<60.
  var show_point=ui.zoom_level>=2
  for rect in taken:
   if clear_line and rect.intersects(leader):clear_line=false
   if show_point and rect.grow(4.).has_point(anchor):show_point=false
   if not clear_line and not show_point:break
  if clear_line:ui.line(start,tip,Color(tone,.73),1.5)
  if show_point:
   ui.cx(anchor.x,anchor.y,3.8,ui.INK)
   ui.cx(anchor.x,anchor.y,2.4,tone)
  taken.append(box)
  ui.fill(box.position.x,box.position.y,box.size.x,30.,Color("081b26f5"))
  shop_icon(ui,Vector2(box.position.x+15.,middle.y),tone)
  if box.size.x>30.:ui.txt(text,box.position.x+32.,middle.y,16,tone,ui.BOLD)
  if selected==id:ui.frame(box.position.x,box.position.y,box.size.x,30.,tone,1.6)
  # Reuse the station's click target and travel rules, without a new input.
  ui.track(box,1000+id,"node")
 var trip=g.districts.Errands.route(g)
 if assignment!="":
  return "街坊晚报  %d/7    "%press.count(memory)+press.brief(g)+("    ·    "+trip if trip!="" else "")
 if trip!="":return trip+"    ·    摊位中央可取消"
 return "街角小店 %d/%d    印章 %d/%d    ·    托带回条 %d/14    ·    晚报 %d/7  旺角、尖沙咀、中环接稿"%[visits,sites.size(),stamps,sites.size()*2,g.districts.Errands.total(memory),press.count(memory)]

func shop_details(g,id:int)->String:
 var metro=g.explore.metro
 var code=metro.stops[id].code
 var sites=g.districts.Stalls.SITES
 if code in g.districts.Errands.ROUTES:
  var helper=g.districts.Errands
  var current=g.districts.caller if g.districts.active==code else null
  var recipient=current.guest if current else helper.recipient(g,code)
  if current and current.signed:return helper.destination(g,recipient)+"   ·   "+helper.PEOPLE[recipient][0]+" 已签收"
  return helper.destination(g,recipient)+"   ·   "+helper.PEOPLE[recipient][0]+"   /   "+helper.goods(g,recipient)
 if not sites.has(code):return ""
 var site=sites[code]
 var gate=metro.doors[metro.gate_id(id)]
 var count=0
 var goods=""
 for i in 2:
  var done=g.districts.memory.get(code+str(i),false)
  if done:count+=1
  goods+="    "+site[6+i]+(" 已集" if done else " 待集")
 if code in g.districts.Trip.SPOTS:
  var visit="已访" if g.districts.memory.get("visit_"+code,false) else "可游"
  var activity=g.districts.Trip.SPOTS[code][3]
  return "%s %s口 · %s · %s %s"%[site[2],gate.ref,goods.replace("    "," ").strip_edges(),activity,visit]
 return "%s    %s 口    %d/2"%[site[2],gate.ref,count]+goods

func set_point(pos:Vector2,dest:Vector2,force=false):
 if not dest.is_finite():dest=Vector2.INF
 if destination!=dest:foot.clear()
 if not force and destination==dest and (dest==Vector2.INF or previous.distance_to(pos)<14.):return
 destination=dest
 previous=pos
 line.clear()
 total=.0
 next_cross=-1
 if dest==Vector2.INF:return
 var origin=graph.get_closest_point(pos)
 var finish=graph.get_closest_point(dest)
 # Never invent a road to the nearest city node from the airport or a
 # remote town. An empty line uses the existing dashed bearing indicator.
 total=pos.distance_to(dest)
 if origin<0 or finish<0:return
 if pos.distance_to(graph.get_point_position(origin))>MAX_APPROACH:return
 if dest.distance_to(graph.get_point_position(finish))>MAX_APPROACH:return
 var points=graph.get_point_path(origin,finish)
 if points.is_empty():return
 total=.0
 var old=pos
 line.append(old)
 for next in points:
  var gap=old.distance_to(next)
  if gap<.4:continue
  if gap>580. and next_cross<0:
   for j in range(20,26):
    var s=stops[j]
    if old.distance_squared_to(Vector2(s[4],s[5]))<16.:
     next_cross=j
     break
  total+=gap
  old=next
  line.append(next)
 total+=old.distance_to(dest)
 line.append(dest)

func update(dt:float,p:Vector2,dest:Vector2):
 elapsed-=dt
 if elapsed<0. or destination!=dest:
  elapsed=.45
  set_point(p,dest)

var tested_mark=Vector2.INF
var on_land=false
func guide(g,pos:Vector2):
 if tested_mark!=destination:
  tested_mark=destination
  on_land=destination.is_finite() and access_at(g,destination)==2
 var walking=on_land and not g.cars.driving and g.explore.current<0 and g.explore.ride_id<0 and not g.ding.active and g.taxi.stage==0
 foot.update(g.cars.walks,pos,destination,walking)

func on_foot():return foot.goal==destination and not foot.path.is_empty()

func dist_text():
 if on_foot():return '%.0f m'%foot.distance
 var prefix="直线 " if destination!=Vector2.INF and line.is_empty() else ""
 if total>=1050.:return prefix+"%.1f km"%(total*.001)
 return prefix+"%.0f m"%total

func draw_line(control:Control,p:Rect2,world:Vector2,sc:float,full:bool,who:Vector2):
 var walk=on_foot()
 var route=foot.path if walk else line
 if route.size()<2:return
 var center=p.get_center()
 var o=PackedVector2Array()
 var area=p.grow(-3.)
 var clip=PackedVector2Array([area.position,Vector2(area.end.x,area.position.y),area.end,Vector2(area.position.x,area.end.y)])
 var first=foot.cursor if walk else 0
 if walk:
  for link in [[who,route[first]],[route[-1],destination]]:
   var pair=Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([center+(link[0]-world)*sc,center+(link[1]-world)*sc]),clip)
   for segment in pair:
    if segment.size()>1:control.draw_dashed_line(segment[0],segment[-1],Color('87ecd6'),2.,4.)
 for i in range(first,route.size()):
  if i-first>95 and not full:break
  var point=who if i==0 and not walk else route[i]
  var pt=center+(point-world)*sc
  if o.size()>0 and o[-1].distance_squared_to(pt)<.34:continue
  o.append(pt)
  if i-first>2 and not full and not p.grow(15).has_point(pt):break
 if o.size()<2:return
 var strokes=Geometry2D.intersect_polyline_with_polygon(o,clip)
 for segment in strokes:
  if segment.size()<2:continue
  control.draw_polyline(segment,Color("152129ea"),6.7 if full else 8.42,true)
  control.draw_polyline(segment,Color("87ecd6" if walk else "ffbc75"),3.9 if full else 5.13,true)

extends RefCounted
# Local in-game routing. The graph follows the rendered street centres and the
# game's fast crossings, with no dependencies on an outside service.
const SIZE=512.
var patches={}
var last_used=[]
var graph=AStar2D.new()
var line=PackedVector2Array()
var total=0.
var next_cross=-1
var destination=Vector2.INF
var previous=Vector2.INF
var elapsed=.0
var stops=[]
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

func set_point(pos:Vector2,dest:Vector2,force=false):
 if not force and destination==dest and (dest==Vector2.INF or previous.distance_to(pos)<14.):return
 destination=dest
 previous=pos
 line.clear()
 total=.0
 next_cross=-1
 if dest==Vector2.INF:return
 var origin=graph.get_closest_point(pos)
 var finish=graph.get_closest_point(dest)
 if origin<0 or finish<0:return
 var points=graph.get_point_path(origin,finish)
 if points.is_empty():return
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

func dist_text():
 if total>=1050.:return "%.1f km"%(total*.001)
 return "%.0f m"%total

func draw_line(control:Control,p:Rect2,world:Vector2,sc:float,full:bool,who:Vector2):
 if line.size()<2:return
 var center=p.get_center()
 var o=PackedVector2Array()
 var area=p.grow(-3.)
 var clip=PackedVector2Array([area.position,Vector2(area.end.x,area.position.y),area.end,Vector2(area.position.x,area.end.y)])
 for i in line.size():
  if i>95 and not full:break
  var point=who if i==0 else line[i]
  var pt=center+(point-world)*sc
  if o.size()>0 and o[-1].distance_squared_to(pt)<.34:continue
  o.append(pt)
  if i>2 and not full and not p.grow(15).has_point(pt):break
 if o.size()<2:return
 var strokes=Geometry2D.intersect_polyline_with_polygon(o,clip)
 for segment in strokes:
  if segment.size()<2:continue
  control.draw_polyline(segment,Color("152129ea"),6.7 if full else 8.42,true)
  control.draw_polyline(segment,Color("ffbc75"),3.9 if full else 5.13,true)

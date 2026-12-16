extends Node2D

const REG=preload("res://ui/regular.otf")
const BOLD=preload("res://ui/strong.otf")
const PAPER=Color("fff8e9")
const MAP_SIZE=Vector2(16384.,9216.)
const MAP_OFFSET=Vector2(7200.,5400.)
var network=preload("res://scripts/ding.gd").new()
var panel=network.map
var w=1580.
var h=896.
var hover=-1
var buttons=[]
var g
var city
var player={"position":Vector3.ZERO}
var sound

func json_file(path):
 var bytes=FileAccess.get_file_as_bytes(path)
 var decoded=bytes.slice(4).decompress(bytes.decode_u32(0),FileAccess.COMPRESSION_DEFLATE)
 return JSON.parse_string(decoded.get_string_from_utf8())

func _ready():
 g=self
 sound=self
 city={"library":self,"plan":preload("res://art/plan.png")}
 network.init(city)
 panel.setup(network)
 panel.start="石塘咀總站"
 panel.finish="跑馬地總站"
 panel.refresh()
 panel.update()
 if "--smoke-tram" in OS.get_cmdline_user_args():
  get_tree().quit(check_routes())

func check_routes():
 if network.lines.size()!=12 or panel.preview.size()!=2:return 1
 var total=0
 for a in panel.STATIONS:
  for b in panel.STATIONS:
   if a==b:continue
   var legs=panel.route(a[0],b[0])
   var current=a[0]
   for leg in legs:
    var row=network.lines[leg[0]].stops
    if row[leg[1]][0]!=current or leg[1]>=leg[2]:return 2
    current=row[leg[2]][0]
   if current!=b[0]:
    printerr("Unreachable ",a[0]," to ",b[0])
    return 3
   total+=1
 print("Tram smoke OK: ",total," trips, ",panel.catalog.size()," stops, ",network.lines.size()," directions")
 return 0

func cue(_name,_db):
 pass
func close_panel():
 get_tree().quit()
func track(rect,id,_context):
 buttons.append([rect,id])
func hit(p):
 for j in range(buttons.size()-1,-1,-1):
  if buttons[j][0].has_point(p):return buttons[j][1]
 return -1
func _input(event):
 if event is InputEventMouseMotion:
  var next=hit(event.position)
  if hover==next:return
  hover=next
 elif event is InputEventMouseButton and event.pressed:
  if event.button_index==MOUSE_BUTTON_WHEEL_UP:panel.key(network,self,KEY_UP)
  elif event.button_index==MOUSE_BUTTON_WHEEL_DOWN:panel.key(network,self,KEY_DOWN)
  elif event.button_index==MOUSE_BUTTON_LEFT:
   var id=hit(event.position)
   if id==6000 and not panel.origin_edit:panel.zoom_trip=true
   elif id>=0:panel.click(network,self,id)
 elif event is InputEventKey and event.pressed:
  if event.keycode in [KEY_ENTER,KEY_KP_ENTER] and not panel.origin_edit:panel.zoom_trip=true
  else:panel.key(network,self,event.keycode)
 else:return
 queue_redraw()

func _draw():
 buttons.clear()
 if not panel.preview.is_empty():
  var leg=panel.preview[0]
  var line0=network.lines[leg[0]]
  var start=network.TRACK.at(line0,line0.stops[leg[1]][3])
  player.position=Vector3(start.x,0,start.y)
 panel.draw(network,self)
 fill(0,896,w,40,Color("071f26"))
 txt("HARBOURLIGHT   /   TRAM PREVIEW        Enter   Zoom to trip        Esc   Exit",32,916,16,Color("93afac"))
 txt("© OpenStreetMap contributors   ·   openstreetmap.org/copyright",1547,916,16,PAPER,REG,2)

func txt(s,x,y,sz=24,col=PAPER,font=REG,align=0,maxw=-1.,shadow=false):
 var t=str(s)
 if t=="前往车站并乘车    Enter":t="查看路线    Enter"
 if t.contains("换视角"):t="↑ ↓   或滚轮选站      ← →   筛选线路      Enter   查看路线      Esc   退出"
 if t.contains("当前位置"):t="●  起点       点击站点选站"
 var fsize=int(sz)
 var len_px=font.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,fsize).x
 if maxw>0. and len_px>maxw:
  fsize=maxi(12,int(sz*maxw/maxf(1.,len_px)))
  len_px=font.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,fsize).x
 var p=Vector2(roundf(x-len_px*align*.5),roundf(y+fsize*.375))
 if shadow:draw_string(font,p+Vector2(1.,2.),t,HORIZONTAL_ALIGNMENT_LEFT,-1,fsize,Color("000000bb"))
 draw_string(font,p,t,HORIZONTAL_ALIGNMENT_LEFT,-1,fsize,col)
 return len_px
func line(a,b,c,size_px=1.):
 draw_line(a,b,c,size_px,true)
func fill(x,y,ww,hh,col):
 draw_rect(Rect2(x,y,ww,hh),col)
func frame(x,y,ww,hh,col,t=1.):
 draw_rect(Rect2(x,y,ww,hh),col,false,t)
func cx(x,y,r,c):
 draw_circle(Vector2(x,y),r,c,true,-1.,true)

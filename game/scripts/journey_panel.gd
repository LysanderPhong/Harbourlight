extends RefCounted
# One line catalogue serves both travel in a station and street exploration.
# Only the boarding action in metro_network may start a train journey.
const PAPER=Color("faf8ed")
const AQUA=Color("9ce1d6")
const GOLD=Color("ffd38a")
const DARK=Color("071720")
const GRAY=Color("9aacb4")
const BOLD_BASE=preload("res://ui/mtr_sung.ttf")
const REG_BASE=preload("res://ui/mtr_sans.ttf")
var BOLD:Font
var REG:Font

func _init():
 var b=FontVariation.new()
 b.base_font=BOLD_BASE
 b.variation_opentype={2003265652:700}
 BOLD=b
 var r=FontVariation.new()
 r.base_font=REG_BASE
 r.variation_opentype={2003265652:600}
 REG=r
const RULE=Color("29404d")
const ROW=Color("122934")
const HOVER=Color("24414d")
var gate_index=0
var map_tex
var regions={}
var cached_scale=0.
var last_sel=-1
var planned_stop=-1
var planned_gate=-1

func plan_begin(m):
 planned_stop=m.selected
 planned_gate=m.booked_gate if planned_stop==m.target else -1

func planned_exit(g):
 var m=g.explore.metro
 if planned_stop==m.selected and planned_gate in m.stops[m.selected].gates:return planned_gate
 return m.suggested_gate(g,m.selected)

func cycle_exit(ui):
 var g=ui.g
 var m=g.explore.metro
 if g.panel!="rail" or m.selected==g.explore.stop or not m.valid(m.selected):return
 var exits=m.stops[m.selected].gates
 if exits.size()<2:return
 var current=planned_exit(g)
 planned_stop=m.selected
 planned_gate=int(exits[posmod(exits.find(current)+1,exits.size())])
 g.sound.cue("click",-6.)

func open(ui):
 var g=ui.g
 var m=g.explore.metro
 var v=g.player.position
 var near=m.near(Vector2(v.x,v.z))
 if near>=0:
  m.selected=int(m.doors[near].mid)
  gate_index=m.stops[m.selected].gates.find(near)
 elif m.selected<0 or not m.valid(m.selected):
  var best=INF
  for i in m.doors.size():
   var dd=m.coord(i).distance_squared_to(Vector2(v.x,v.z))
   if dd<best:
    best=dd
    m.selected=int(m.doors[i].mid)
    gate_index=m.stops[m.selected].gates.find(i)
 else:gate_index=0
 last_sel=m.selected
 if not m.on_line(m.selected,m.focus):m.focus=int(m.stops[m.selected].lines[0])
 g.open_panel("stations")
 ui.choice=m.selected
func switch(ui,index:int):
 var m=ui.g.explore.metro
 m.focus=posmod(index,m.lines.size())
 var list=m.lines[m.focus].items
 if not m.selected in list:
  var k=m.selected
  var found=false
  if m.valid(k):
   if k in m.walks and m.walks[k] in list:
    k=m.walks[k]
    found=true
  if not found:k=int(list[0])
  m.selected=k
 gate_index=0
 ui.choice=m.selected
 ui.g.sound.cue("click",-7.)
func select_station(ui,k:int):
 var m=ui.g.explore.metro
 if not m.valid(k):return
 if k!=m.selected:gate_index=0
 m.selected=k
 ui.choice=k
 if not m.on_line(k,m.focus):m.focus=int(m.stops[k].lines[0])
 ui.g.sound.cue("click",-9.)
func confirm(ui):
 var g=ui.g
 var m=g.explore.metro
 var k=m.selected
 if not m.valid(k):return
 if g.panel=="rail":
  m.pick(g.explore,k,planned_gate if planned_stop==k else -1)
  return
 var gates=m.stops[k].gates
 var id=int(gates[posmod(gate_index,gates.size())])
 var item=m.doors[id]
 m.record(k)
 m.clear_path()
 g.close_panel()
 g.warp(item.spawn[0],item.spawn[1],float(item.yaw),false,true)
 g.notice(m.stops[k].cn+"站    "+item.ref+" 出口     ·     朝站口走，或按 E 进站",4.)
func cycle(ui):
 var g=ui.g
 var m=g.explore.metro
 if g.panel=="rail":g.explore.rail_scenic=not g.explore.rail_scenic
 else:gate_index=posmod(gate_index+1,m.stops[m.selected].gates.size())
 g.sound.cue("click",-6.)
func key_input(ui,key):
 var m=ui.g.explore.metro
 var seq=m.lines[m.focus].items
 if key in [KEY_M,KEY_I,KEY_ESCAPE,KEY_Q]:ui.back()
 elif key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_E]:confirm(ui)
 elif key==KEY_F:cycle(ui)
 elif key==KEY_R:cycle_exit(ui)
 elif key in [KEY_LEFT,KEY_A,KEY_PAGEUP]:switch(ui,m.focus-1)
 elif key in [KEY_RIGHT,KEY_D,KEY_PAGEDOWN,KEY_TAB]:switch(ui,m.focus+1)
 elif key>=KEY_0 and key<=KEY_9:switch(ui,9 if key==KEY_0 else key-KEY_1)
 elif key in [KEY_UP,KEY_W,KEY_DOWN,KEY_S,KEY_HOME,KEY_END]:
  var d=1 if key in [KEY_DOWN,KEY_S] else -1
  var i=posmod(seq.find(m.selected)+d,seq.size())
  if key==KEY_HOME:i=0
  if key==KEY_END:i=seq.size()-1
  select_station(ui,int(seq[i]))
func row(ui,pos:Vector2,dimensions:Vector2,id:int,tag:String,on=false):
 ui.track(Rect2(pos,dimensions),id,tag)
 if on or ui.hover==id:ui.draw_rect(Rect2(pos,dimensions),PAPER if on else HOVER)
func draw(ui):
 var g=ui.g
 var m=g.explore.metro
 var inside=g.panel=="rail"
 if not m.valid(m.selected):m.selected=int(m.lines[m.focus].items[0])
 if last_sel!=m.selected:
  gate_index=0
  last_sel=m.selected
 var sel=m.stops[m.selected]
 var focus=m.lines[m.focus]
 var tone=Color(focus.color)
 var width=minf(ui.w-86.,1784.)
 var zh=clampf(width/1690.,.78,1.)
 var x=roundf((ui.w-width)*.5)
 var y=roundf((ui.h-944.)*.5)
 var t=x+width
 var l=x+width*.213
 var r=x+width*.685
 var aw=t-r
 var track_w=r-l-48.
 ui.fill(.0,.0,ui.w,ui.h,Color("030a10a9"))
 ui.fill(x,y,width,944.,Color("081a24fa"))
 ui.fill(x,y,width,4.,tone.lightened(.12))
 ui.badge(x+30.,y+29.)
 ui.txt("港铁行程" if inside else "港铁车站",x+89.,y+42.,33,PAPER,BOLD)
 ui.txt("TRIP PLANNER" if inside else "STATION INDEX",x+89.,y+78.,15,AQUA,BOLD)
 ui.txt("从  "+m.stops[g.explore.stop].cn+"站  出发" if inside else "香港   /   市区、新界及离岛",l+27.,y+47.,27,PAPER,BOLD)
 ui.txt("站厅选路线，抵达月台后按 E 乘车" if inside else "选择街面出入口，步行进入车站",l+27.,y+82.,17,GRAY,REG)
 ui.txt("%02d   线路      /      %02d   车站"%[m.lines.size(),m.codes.size()],t-152.,y+59.,20,AQUA,BOLD,2,aw-170.)
 row(ui,Vector2(t-114.,y+33.),Vector2(88.,51.),2931,"back")
 ui.txt("关闭  ×",t-70.,y+59.,19,PAPER,BOLD,1)
 ui.fill(x,y+116.,width,1.,RULE)
 ui.fill(l,y+116.,1.,746.,RULE)
 ui.fill(r,y+116.,1.,746.,RULE)
 for j in m.lines.size():
  var info=m.lines[j]
  var top=y+136.+j*71.
  var here=m.focus==j
  row(ui,Vector2(x+15.,top),Vector2(l-x-30.,66.),2600+j,"r_line",here)
  ui.fill(x+27.,top+10.,7.,46.,Color(info.color))
  ui.txt(str((j+1)%10),x+60.,top+32.,17,DARK if here else GRAY,BOLD,1)
  ui.txt(info.cn,x+90.,top+20.,23*zh,DARK if here else PAPER,BOLD)
  ui.txt(info.en,x+91.,top+48.,16*zh,Color("445561") if here else GRAY,REG,0,l-x-113.)
 ui.txt(focus.en.to_upper(),l+26.,y+153.,18,AQUA,BOLD,0,track_w*.54)
 ui.txt("换乘线  ●     已到访  ✓",r-26.,y+153.,16,GRAY,REG,2,track_w*.44)
 var group=focus.items
 var n=group.size()
 var cols=2 if n>14 else 1
 var count=ceili(float(n)/cols)
 var stride=minf(63.,652./count)
 var cw=(track_w+13.)/cols-13.
 for j in n:
  var k=int(group[j])
  var item=m.stops[k]
  var hl=k==m.selected
  var me=inside and k==g.explore.stop
  var fg=DARK if hl else GOLD if me else PAPER
  var x0=l+24.+floori(float(j)/count)*(cw+13.)
  var y0=y+182.+floori(j%count)*stride
  var mid=y0+stride*.5
  row(ui,Vector2(x0,y0+1.),Vector2(cw,stride-2.),2700+k,"r_pick",hl)
  if j%count!=0:ui.fill(x0+20.,y0,5.,stride*.5,tone)
  if j%count!=count-1 and j<n-1:ui.fill(x0+20.,mid,5.,stride*.5,tone)
  ui.cx(x0+22.5,mid,9.,DARK if hl else PAPER)
  ui.cx(x0+22.5,mid,5.,tone if not me else GOLD)
  var extra=item.lines.size()-1
  var used=66.+extra*17.+(24. if k in m.visited else 0.)
  var label_w=(cw-used)*(.40 if cols==2 else .36)
  if cols==2 and cw<340.:
   ui.txt(item.cn,x0+47.,mid-10.,19.,fg,BOLD,0,cw-used)
   ui.txt(item.en,x0+47.,mid+10.,13.,Color("3b5665") if hl else GRAY,REG,0,cw-used)
  else:
   ui.txt(item.cn,x0+47.,mid,21.,fg,BOLD,0,label_w-8.)
   ui.txt(item.en,x0+47.+label_w,mid+1.,16.,Color("3b5665") if hl else GRAY,REG,0,cw-used-label_w)
  var sx=x0+cw-18.
  if k in m.visited:
   ui.txt("✓",sx,mid,16.,DARK if hl else AQUA,BOLD,1)
   sx-=24.
  for idx in item.lines:
   if int(idx)==m.focus:continue
   ui.cx(sx,mid,6.75,Color(m.lines[int(idx)].color))
   sx-=17.
 var ax=r+29.
 var end=t-29.
 var inner=end-ax
 ui.txt(sel.code+"     /     "+("目的地" if inside else "街面入口"),ax,y+153.,16,AQUA,BOLD)
 ui.txt(sel.cn+"站",ax,y+212.,43*zh,PAPER,BOLD,0,inner)
 ui.txt(sel.en+" Station",ax,y+258.,21*zh,GRAY,REG,0,inner)
 ui.fill(ax,y+291.,inner,1.,RULE)
 var allowed=true
 var caption="前往车站街面"
 var mode=""
 if inside:
  var path=m.find(g.explore.stop,m.selected)
  allowed=not path.is_empty()
  itinerary(ui,m,ax,y+308.,inner,path)
  if allowed:
   var exit_id=planned_exit(g)
   var door=m.doors[exit_id]
   var multiple=sel.gates.size()>1
   var caption0=door.ref+" 出口"
   if door.label!="":caption0+="   "+door.label
   if planned_stop==m.selected and planned_gate==exit_id:caption0+="   ·   已选"
   elif m.marked_gate(g)==exit_id:caption0+="   ·   近标点"
   if multiple:
    row(ui,Vector2(ax,y+635.),Vector2(inner,51.),2926,"r_exit")
    ui.keycap("R",ax+13.,y+660.,GOLD)
    ui.txt("换出口",end-10.,y+660.,17,GOLD,REG,2)
   ui.txt(caption0,ax+(63. if multiple else .0),y+660.,19,PAPER,BOLD,0,inner-(145. if multiple else .0))
  if not allowed:caption="当前所在车站"
  elif int(path[0][0])==10:caption="步行换乘指引"
  elif g.explore.interior.at_platform():
   var hall=g.explore.interior
   var seg=path[0]
   if hall.deck_index>=0 and m.deck_at(g.explore.stop,int(seg[0]),int(seg[2]))!=hall.deck_index:caption="指引至换乘升降机"
   else:caption="确认乘车"
  else:caption="确定路线"
  mode="观景行程" if g.explore.rail_scenic else "快速行程"
 else:
  var exits=sel.gates
  var door=m.doors[int(exits[posmod(gate_index,exits.size())])]
  overview(ui,m,ax,y+315.,inner,238.)
  ui.txt(door.ref+" 出口",ax,y+607.,26,PAPER,BOLD)
  ui.txt(door.label if door.label!="" else sel.zh+"站街面",ax,y+649.,20,GRAY,REG,0,inner)
  mode="换一个出入口    %d / %d"%[1+posmod(gate_index,exits.size()),exits.size()]
 row(ui,Vector2(ax,y+695.),Vector2(inner,52.),2925,"r_cycle")
 ui.frame(ax,y+695.,inner,52.,RULE)
 ui.keycap("F",ax+13.,y+721.,AQUA)
 ui.txt(mode,ax+63.,y+721.,19,AQUA,BOLD,0,inner-76.)
 ui.fill(ax,y+763.,inner,68.,(AQUA if ui.hover==2924 else PAPER) if allowed else RULE)
 if allowed:
  ui.track(Rect2(ax,y+763.,inner,68.),2924,"r_go")
  ui.txt("↵",end-34.,y+796.,24,DARK,BOLD,1)
 ui.txt(caption,ax+23.,y+796.,24.,DARK if allowed else GRAY,BOLD,0,inner-71.)
 ui.fill(x,y+861.,width,1.,RULE)
 ui.txt("← →  切换线路       ↑ ↓  选择车站       1 – 0  线路快选       回车  确定",x+31.,y+902.,20,PAPER,REG,0,width*.72)
 ui.txt("ESC   返回",t-34.,y+902.,19,AQUA,BOLD,2)

func itinerary(ui,m,px:float,py:float,span:float,path):
 var count=0
 var walk=0
 var trains=0
 for leg in path:
  if int(leg[0])==10:walk+=1
  else:
   trains+=1
   count+=leg[1].size()-1
 var note="本站" if path.is_empty() else ("%d 站"%count if count else "")
 if trains>1:note+="    ·    换乘 %d 次"%(trains-1)
 elif trains==1 and walk==0:note+="    ·    直达"
 if walk>0:note+=("    ·    " if trains else "")+"步行接驳"
 ui.txt(note,px,py+11.,18,AQUA,BOLD,0,span)
 if path.is_empty():
  ui.txt("请选择其他目的地",px,py+61.,21,GRAY,REG,0,span)
  return
 var stride=minf(72.,268./path.size())
 for j in path.size():
  var leg=path[j]
  var idx=int(leg[0])
  var line=m.line_data(idx)
  var col=Color(line.color)
  var begin=int(leg[1][0])
  var finish=int(leg[1][-1])
  var y=py+49.+j*stride
  ui.fill(px+6.,y,5.,stride,col)
  ui.cx(px+8.5,y,7.,PAPER)
  var toward="   往 "+m.stops[int(leg[2])].cn if leg.size()>2 else ""
  var platform=m.platform_no(begin,idx,int(leg[2])) if idx!=10 else ""
  var prefix=platform+"号月台   " if platform!="" else ""
  ui.txt(prefix+line.cn+toward,px+31.,y+6.,18,col.lightened(.44),BOLD,0,span-107.)
  ui.txt("%d 站"%(leg[1].size()-1) if idx!=10 else "通道",px+span,y+6.,16,GRAY,REG,2)
  ui.txt(m.stops[begin].cn+"    →    "+m.stops[finish].cn,px+31.,y+32.,21,PAPER,BOLD,0,span-38.)
 ui.cx(px+8.5,py+49.+stride*path.size(),7.,PAPER)
func land():
 if map_tex:return map_tex
 var data=FileAccess.get_file_as_bytes("res://world/hkplan.hkd")
 var expanded=data.slice(4).decompress(data.decode_u32(0),FileAccess.COMPRESSION_DEFLATE)
 var img=Image.create_from_data(3024,2088,false,Image.FORMAT_RGB8,expanded)
 img.generate_mipmaps()
 map_tex=ImageTexture.create_from_image(img)
 return map_tex
func overview(ui,m,x:float,y:float,w:float,h:float):
 var ratio=minf(w/52700.,h/38100.)
 var center=Vector2(x+w*.5,y+h*.5)
 var origin=Vector2(-6810.,-10341.)
 var rect=Rect2(Vector2(x,y),Vector2(w,h))
 var bbox=Rect2((origin-rect.size*.5/ratio-Vector2(-37440.,-31680.))/24.,rect.size/ratio/24.)
 ui.draw_texture_rect_region(land(),rect,bbox)
 for idx in m.lines.size()+1:
  var main=idx==m.lines.size()
  if idx==m.focus:continue
  var route=m.lines[m.focus if main else idx]
  var tone=Color(route.color).lightened(.11)
  for seq in route.routes:
   var points=PackedVector2Array()
   for k in seq:points.append(center+(m.where(int(k))-origin)*ratio)
   if points.size()>1:ui.draw_polyline(points,Color(tone,1. if main else .618),3.9 if main else 1.6,true)
 for k in m.lines[m.focus].items:
  var at=center+(m.where(int(k))-origin)*ratio
  ui.cx(at.x,at.y,2.84,PAPER)
  ui.cx(at.x,at.y,1.62,Color(m.lines[m.focus].color))
 var pt=center+(m.where(m.selected)-origin)*ratio
 ui.cx(pt.x,pt.y,6.52,GOLD)
 ui.ring(pt.x,pt.y,10.77,PAPER,1.87)
 ui.txt("N ↑",x+15.,y+20.,14,MUTED_TONE,BOLD)
 ui.txt("© OpenStreetMap contributors",x+w-9.,y+h-14.,12,MUTED_TONE,REG,2,w-41.)
const MUTED_TONE=Color("b6cfd2")

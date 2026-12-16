extends Control
const REG=preload("res://ui/regular.otf")
const BOLD=preload("res://ui/strong.otf")
const DISPLAY=preload("res://ui/title.otf")
const INK=Color("08141b")
const PAPER=Color("fff8e9")
const ICE=Color("a4e0d9")
const GOLD=Color("ffc379")
const MUTED=Color("b8c8cb")
const RED=Color("ed6e50")
const TIERS=["流畅","均衡","高画质"]
const MAP_SIZE=Vector2(16384.,9216.)
const MAP_OFFSET=Vector2(7200.,5400.)
const HELP=[
 ["W A S D","行走 / 驾驶"],["鼠标移动","转动镜头"],["Shift / Tab","按住跑步 / 切换常跑"],["空格","跳跃 / 驻车制动"],["F","上车 / 下车"],["W / E","走进正门 / 靠近外墙进入、互动"],["Q","室内活动 / 离开站台"],["V / 滚轮","第一人称、驾驶座、上层或船头 / 调距离"],["C / B","驾车时回望 / 鸣笛"],
 ["鼠标左键 / 右键","光能射击 / 瞄准"],["G","开启或结束浮动光靶"],["M / I / U","城市地图 / 港铁 / 叮叮车线路图"],["T / Y / K","切换时段 / 天气 / 夕阳光雾"],["P / F2 / F12","自由摄影 / 城市取景点 / 存照片"],["H / N / J","隐藏界面 / 电台 / 静音"],["F5 / F9","保存 / 读取进度"],["R / Home","脱困 / 返回中环"],["L / F11 / F8","切换画质 / 全屏 / 帧时间"]]
var g
var journey=preload("res://scripts/journey_panel.gd").new()
var choice=0
var hover=-1
var map_hover=-1
var boxes=[]
var grad:GradientTexture2D
var fade_grad:GradientTexture2D
var upper_grad:GradientTexture2D
var w=1920.
var h=1080.
var center=Vector2(960,540)
var title_rect:Rect2
var mp:Rect2
var zoom_level=0
var map_scale=1.
var map_origin=MAP_SIZE*.5-MAP_OFFSET
var map_drag=false
var last_drag=Vector2.ZERO
var mouse=Vector2(-100,-100)
var subhover=-1
var legend=""
var nav=Vector2.INF
var settings_rect={}
var is_pad=false
var mini_size=Vector2(324.,195.)
var clock_id=0
var start_ticks=Time.get_ticks_msec()

func _ready():
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 grad=GradientTexture2D.new()
 grad.width=1024
 grad.height=8
 grad.gradient=Gradient.new()
 grad.gradient.offsets=PackedFloat32Array([.0,.315,.72,1.])
 grad.gradient.colors=PackedColorArray([Color("061018f4"),Color("09131bc7"),Color("0c1c2559"),Color("0b162000")])
 fade_grad=GradientTexture2D.new()
 fade_grad.width=4
 fade_grad.height=128
 fade_grad.fill_from=Vector2(0,1)
 fade_grad.fill_to=Vector2(0,0)
 fade_grad.gradient=Gradient.new()
 fade_grad.gradient.colors=PackedColorArray([Color("07121beb"),Color("06121b00")])
 upper_grad=fade_grad.duplicate()
 upper_grad.fill_from=Vector2.ZERO
 upper_grad.fill_to=Vector2.DOWN
 grad.fill_from=Vector2(0,0)
 grad.fill_to=Vector2(1,0)

func txt(s,x,y,sz=24,col=PAPER,font=REG,align=0,maxw=-1.,shadow=false):
 var t=str(s)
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
func ring(x,y,r,c,t=2.):
 draw_arc(Vector2(x,y),r,.0,TAU,48,c,t,true)
func keycap(label,x,y,tone=PAPER):
 var ww=maxf(34.,BOLD.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+18.)
 fill(x,y-15,ww,30,tone)
 txt(label,x+ww*.5,y-.5,17,INK,BOLD,1)
 return ww
func keyline(key,s,x,y,col=PAPER):
 var left=keycap(key,x,y,col)
 return left+11.+txt(s,x+left+11.,y,20,col,REG,0,-1.,true)
func track(r:Rect2,n:int,tag=""):
 boxes.append([r,n,tag])
func arrow(p,angle,sz,col):
 var ps=PackedVector2Array([Vector2(0,-1),Vector2(.66,.78),Vector2(0,.47),Vector2(-.66,.78)])
 for j in ps.size():ps[j]=p+ps[j].rotated(angle)*sz
 draw_colored_polygon(ps,col)
func label_rule(s,x,y,ww):
 var width=txt(s,x,y,18,ICE,BOLD)
 line(Vector2(x+width+19,y),Vector2(x+ww,y),Color("9fdad856"),1.2)
func badge(x,y):
 fill(x,y,37.,53.,RED)
 txt("維",x+18.5,y+14.,19,PAPER,BOLD,1)
 txt("港",x+18.5,y+36.,19,PAPER,BOLD,1)
func signature(x,y):
 fill(x,y-8.,7.,16.,GOLD)
 txt("H A R B O U R L I G H T",x+23.,y,16,PAPER,BOLD)

func _draw():
 if not g:return
 w=size.x
 h=size.y
 center=size*.5
 boxes.clear()
 settings_rect.clear()
 if g.busy:
  fill(0,0,w,h,INK)
  var k=Time.get_ticks_msec()*.002783
  txt("暮  港",center.x,center.y-47.,100,PAPER,DISPLAY,1)
  var dx=center.x-134.
  fill(dx,center.y+64.,268.,2.,Color("33454c"))
  fill(dx+108.*(1.+sin(k)),center.y+63.,52.,4.,GOLD)
  txt("正在退出",center.x,center.y+115.,21,MUTED,REG,1)
  return
 if g.panel=="loading":
  loading()
  return
 if not g.loaded:return
 match g.panel:
  "title":title()
  "pause":pause_menu()
  "help":help()
  "map":map_view()
  "promenade":promenade_view()
  "rail","stations":journey.draw(self)
  "ding":g.ding.draw(self)
  "reception":g.explore.hotel.draw(g.explore,self)
  "guide","lift":floors()
  "express":intercity_board()
  "ferry":transfer(true)
  "settings":settings()
  _:
   if not g.hide_hud:
    playing()
    if g.timing.active:g.timing.render(self)
 if g.fade>.0:
  fill(0,0,w,h,Color(INK,pow(g.fade/maxf(.01,g.fade_length),1.68)))

func loading():
 fill(0,0,w,h,Color("07131b"))
 var p=center-Vector2(0.,31.)
 txt("暮  港",p.x,p.y-62.,101,PAPER,DISPLAY,1)
 txt("H  A  R  B  O  U  R  L  I  G  H  T",p.x,p.y+41.,18,ICE,BOLD,1)
 var xx=center.x-262.
 fill(xx,h-146.,524.,2.,Color("425661"))
 fill(xx,h-147.,524.*g.load_progress,3.,GOLD)
 txt(g.load_text,xx,h-103.,20,MUTED)
 txt(str(int(g.load_progress*100))+" %",xx+524.,h-103.,19,GOLD,BOLD,2)
 txt("© OpenStreetMap contributors   ·   ODbL",w-42.,h-35.,15,Color("81949c"),REG,2)

func title_list():
 if not g.last_save.is_empty():return [["继续漫游","CONTINUE","resume"],["从中环出发","CENTRAL","start"],["维港斜阳","F2    /    HARBOUR","preview"],["操作指南","CONTROLS","help"],["游玩设置","SETTINGS","settings"],["退出","EXIT","quit"]]
 return [["从中环出发","ENTER  CITY","start"],["维港斜阳","F2    /    HARBOUR","preview"],["操作指南","CONTROLS","help"],["游玩设置","SETTINGS","settings"],["退出","EXIT","quit"]]

func title():
 draw_texture_rect(grad,Rect2(0,0,w*.69,h),false)
 draw_texture_rect(fade_grad,Rect2(0,h*.69,w,h*.31),false)
 var x=maxf(91.,.072*w)
 var yy=h*.259
 line(Vector2(x,88.),Vector2(x+48,88.),GOLD,3.)
 txt("香 港     /     H O N G   K O N G",x+71.,88.,19,PAPER,BOLD,0,-1,true)
 txt("暮港",x-9.,yy,157,PAPER,DISPLAY,0,-1,true)
 badge(x+335.,yy-65.)
 txt("H  A  R  B  O  U  R  L  I  G  H  T",x+2.,yy+131.,21,ICE,BOLD,0,-1,true)
 var list=title_list()
 var y=maxf(yy+220.,h*.505)
 for i in list.size():
  title_button(list[i],i,x,y+i*71.,426.)
 var edge=h-68.
 txt("星光大道    /    18:21       F2  维港取景       F12  拍照",x,edge,20,PAPER,BOLD,0,-1.,true)
 txt("22°17′ N    114°10′ E",w-94.,edge-31,20,PAPER,BOLD,2,-1,true)
 txt("体验版  "+g.version+"     ·     "+TIERS[g.quality]+"     /     F11  全屏",w-94.,edge+5.,18,Color("d3dcdb"),REG,2,-1.,true)
 if g.msg_time>.0 and g.msg.contains("保存"):
  txt(g.msg,w-94.,edge-83.,21,GOLD,BOLD,2,-1.,true)
 txt("地图数据 © OpenStreetMap contributors  ·  ODbL",x,h-27,14,Color("a1b3b6"))
func title_button(data,i,x,y,ww):
 var is_active=i==choice
 var r=Rect2(x,y-30.,ww,61.)
 if is_active:
  fill(x,y-30,ww,61.,PAPER)
  fill(x-6,y-30,6,61.,RED)
 else:
  fill(x,y-30,ww,61.,Color("07141b5a"))
  line(Vector2(x,y+30),Vector2(x+ww,y+30),Color("eee6d130"))
 txt(data[0],x+22.,y-1.,26,INK if is_active else PAPER,BOLD)
 if is_active:
  txt("↗",x+ww-25,y-1.,24,INK,BOLD,2)
 txt(data[1],x+ww-(69. if is_active else 26.),y+1.,16,Color("40535a") if is_active else Color("a8bfbe"),BOLD,2)
 track(r,i,data[2])
func pause_list():
 var q=[["继续","RESUME","return"]]
 if g.explore.ride_id<0:
  if g.explore.current<0:q.append(["城市地图","CITY MAP","map"])
  q.append(["街坊指南","LOCAL GUIDE","promenade"])
  q.append(["保存进度","SAVE","save"])
  q.append(["回到中环","CENTRAL","reset"])
 q.append_array([["操作指南","CONTROLS","help"],["游玩设置","SETTINGS","settings"],["保存并退出","EXIT","quit"]])
 return q
func pause_menu():
 fill(0,0,w,h,Color("0412188f"))
 draw_texture_rect(grad,Rect2(0,0,w*.703,h),false)
 var x=.082*w
 signature(x,96.)
 txt("暂停漫游",x,211.,68,PAPER,BOLD)
 txt(g.last_district+"     /     "+g.air.LABELS[g.air.clock_id],x,288.,24,ICE)
 txt("Evan Brooks     ·     美国西雅图     /     街头摄影师",x,327.,19,PAPER,REG)
 var items=pause_list()
 for i in items.size():title_button(items[i],i,x,391.+i*74.,422.)
 txt("已到访  %d / %d     进楼  %d     里程  %.1f km" % [g.visited.size(),g.arrival.size(),g.explore.last_visited.size(),g.sum_distance/1000.],x,h-95.,21,MUTED)
 keyline("Esc","继续漫游",w-261.,h-90.)
 if g.msg_time>0. and g.msg.contains("保存"):txt(g.msg,w-105,h-175.,24,GOLD,BOLD,2)
func panel_base(title_text:String,secondary:String):
 fill(0,0,w,h,Color("06121af1"))
 signature(.066*w,74.)
 txt(title_text,.066*w,160.,53,PAPER,BOLD)
 txt(secondary,w*.934,163.,22,ICE,REG,2)
 line(Vector2(.066*w,226),Vector2(w*.934,226),Color("6f8989a0"),1.5)
 var back=Rect2(.066*w,h-101.,260,62.)
 keyline("Esc","返回",back.position.x,h-73.)
 track(back,500,"back")
func help():
 panel_base("操作指南","键盘与鼠标   /   键盘请切换到英文输入")
 var width=.412*w
 for n in HELP.size():
  var x=.066*w+int(n/9)*w*.462
  var y=287.+(n%9)*68.
  var key=HELP[n][0]
  fill(x,y-21.,155.,42.,Color("214049"))
  txt(key,x+77.5,y,19,ICE,BOLD,1,142.)
  txt(HELP[n][1],x+188.,y,23,PAPER,REG,0,width-193.)
  line(Vector2(x,y+31.),Vector2(x+width,y+31.),Color("48626862"))
 txt("在室外按 F4 看维港暖阳。F2 切换取景点，F3 微调光影，回车留下，P 原路返回。",w*.934,h-72.,20,MUTED,REG,2,w*.68)
func settings():
 panel_base("游玩设置","可在漫游中使用快捷键切换")
 var x=.12*w
 var choices=[["画面质量",TIERS[g.quality],"L"],["显示方式","全屏" if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN else "窗口","F11"],["鼠标灵敏度",str(roundi(g.mouse_factor/.00266*100.))+" %","←  →"],["游戏声音","关闭" if g.sound.muted else "开启","J"],["音乐电台","播放中" if g.sound.radio_on else "关闭","N"],["天气",g.air.WEATHER_LABELS[g.air.weather],"Y"],["夕阳光雾",g.air.vapour.ATMOSPHERE[g.air.vapour.mist],"K"],["楼宇玻璃光追",g.air.rayglass.info(),"F6"],["渲染分辨率",g.air.scaled_label(),"F7"]]
 for i in choices.size():
  var y=268.+i*66.
  var wid=w*.76
  var active=i==choice
  fill(x,y-30.,wid,61.,Color("214048") if active else Color("11232c"))
  if active:fill(x-5,y-30.,5,61.,GOLD)
  txt(choices[i][0],x+31.,y,27,PAPER,BOLD)
  txt(choices[i][2],x+331.,y,19,MUTED)
  txt("‹     "+choices[i][1]+"     ›",w-x-32.,y,26,GOLD if active else ICE,BOLD,2)
  track(Rect2(x,y-30,wid,61),i,"opt")
 var tip="室外按 K 调整夕阳光雾。中、高画质可见体积光束。"
 if choice==7:
  tip="追踪城市建筑的反射与日照。首次开启需载入场景，仅本次游玩有效。"
  if not g.air.rayglass.capable:tip="当前渲染设备未提供 Vulkan 光追管线。中、高画质仍有动态环境反射。"
 if choice==8:tip="超采样可让细小边缘更平滑。FSR 2 降低内部渲染分辨率，减轻显卡负担。仅本次游玩有效。"
 txt(tip,x,866.,21,MUTED,REG,0,w*.76)
 txt("按左右键调整，按 Esc 返回。",x,909.,20,MUTED)
func to_map(p:Vector2):
 return mp.get_center()+(p-map_origin)*map_scale*mp.size.x/MAP_SIZE.x
func from_map(p:Vector2):
 return map_origin+(p-mp.get_center())*MAP_SIZE.x/(mp.size.x*map_scale)
const EXTENT=Vector2(72576.,50112.)
const START=Vector2(-37440.,-31680.)
var regional=false
var terrain_texture
func in_region()->bool:
 var pos=g.player.position
 return not Rect2(-MAP_OFFSET,MAP_SIZE).has_point(Vector2(pos.x,pos.z))
func switch_map(wide:bool):
 map_reset()
 regional=wide
 if wide:
  map_origin=Vector2(-1152.,-10128.)
  map_scale=MAP_SIZE.x/EXTENT.x
  if not terrain_texture and DisplayServer.get_name()!="headless":
   var pack=g.city.region.inflate("territorymap")
   if pack.size()==6048*4176*3:
    var image=Image.create_from_data(6048,4176,false,Image.FORMAT_RGB8,pack)
    image.generate_mipmaps()
    terrain_texture=ImageTexture.create_from_image(image)
 hover=-1
 queue_redraw()
func chart_view():
 var metro=g.explore.metro
 var left=.045*w
 var mw=minf(w-left*2.,(h-254.)*16./9.)
 mp=Rect2((w-mw)*.5,(h-mw*.5625)*.5-7.,mw,mw*.5625)
 var x=mp.position.x
 var y=mp.position.y-52.
 txt("全港地图",x,y,39,PAPER,BOLD)
 txt("港铁网络     /     车站位置示意",x+197.,y+2.,19,MUTED,REG)
 txt("Tab   维港街道图",mp.end.x,y,22,ICE,BOLD,2)
 track(Rect2(mp.end.x-207.,y-26.,213.,57.),2510,"region")
 if terrain_texture:
  var dim=MAP_SIZE/map_scale
  var part0=Rect2((map_origin-START-dim*.5)/12.,dim/12.)
  draw_texture_rect_region(terrain_texture,mp,part0)
 else:fill(x,mp.position.y,mp.size.x,mp.size.y,Color("17303d"))
 frame(x,mp.position.y,mw,mp.size.y,Color("78949b"),1.1)
 var rect=mp.grow(-2.)
 var boundary=PackedVector2Array([rect.position,Vector2(rect.end.x,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y)])
 var coords={}
 var pick=-1
 var least=INF
 var current=Vector2(g.player.position.x,g.player.position.z)
 for i in metro.stops.size():
  if not metro.valid(i):continue
  var pos=metro.where(i)
  coords[i]=to_map(pos)
  if pos.distance_squared_to(current)<least:
   least=pos.distance_squared_to(current)
   pick=i
 for line0 in metro.lines:
  for route in line0.routes:
   var points=PackedVector2Array()
   for index in route:points.append(coords[int(index)])
   if points.size()<2:continue
   for part0 in Geometry2D.intersect_polyline_with_polygon(points,boundary):
    if part0.size()<2:continue
    draw_polyline(part0,Color("07151fbe"),6.2,true)
    draw_polyline(part0,Color(line0.color),3.27,true)
 var selected=hover-1000 if hover-1000 in coords else -1
 var names=[]
 if selected>=0:names.append(selected)
 if pick>=0:names.append(pick)
 for code in ["AIR","HOK","SHT","TUC","FAN","TUM","YUL","DIS","TSY","AWE","KOW","TST","KWT","LOW","WCH","ADM","TKO"]:
  if metro.codes.has(code):names.append(int(metro.codes[code]))
 for id in coords:
  var p=coords[id]
  if not rect.grow(-9.).has_point(p):continue
  var important=metro.stops[id].lines.size()>1
  var r=5.6 if important else 3.9
  if zoom_level>1:r+=1.7
  cx(p.x,p.y,r+1.58,INK)
  cx(p.x,p.y,r,GOLD if id==selected else PAPER if important else ICE)
  if important:cx(p.x,p.y,r*.57,INK)
  if id==selected:ring(p.x,p.y,r+4.,GOLD,2.)
  var d=clampf(4.9+zoom_level*1.76,5.3,12.)
  track(Rect2(p-Vector2(d,d),Vector2(2.*d,2.*d)),1000+id,"node")
  if zoom_level>=1:names.append(id)
 var marker=to_map(current)
 var labels=[]
 var printed={}
 var area=mp.grow(-9.)
 for i in names:
  if printed.has(i) or not area.has_point(coords[i]):continue
  printed[i]=true
  var p=coords[i]
  var value=g.explore.STOP_NAMES[i]
  var width=BOLD.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+18.
  for delta in [Vector2(12.,-15.),Vector2(-width-12.,-15.),Vector2(-width*.5,13.),Vector2(-width*.5,-43.)]:
   var box=Rect2(p+delta,Vector2(width,30.))
   if not area.encloses(box):continue
   var ok=not box.grow(4.).has_point(marker)
   for b in labels:
    if b.grow(4.).intersects(box):ok=false;break
   if ok:
    for key in coords:
     if box.grow(3.5).has_point(coords[key]):ok=false;break
   if not ok:continue
   labels.append(box)
   fill(box.position.x,box.position.y,width,30.,Color("071822da"))
   txt(value,box.get_center().x,box.get_center().y,17,GOLD if selected==i else PAPER,BOLD,1)
   track(box,1000+i,"node")
   break
 if mp.grow(-18.).has_point(marker):
  cx(marker.x,marker.y,15.,INK)
  arrow(marker,-g.yaw,12.,GOLD)
  ring(marker.x,marker.y,15.,GOLD,1.73)
 var active=selected if selected>=0 else pick
 if active>=0:
  var v=metro.stops[active]
  var label0=("前往  " if selected>=0 else "最近车站  ")+g.explore.STOP_NAMES[active]+"站    "+v.en
  txt(label0,x,mp.end.y+36.,23,GOLD if selected>=0 else ICE,BOLD,0,mw*.53)
 txt("滚轮缩放    拖动平移    点击车站前往入口",mp.end.x,mp.end.y+36.,19,MUTED,REG,2)
 keyline("Esc","返回",x,h-47.)
 track(Rect2(x-7.,h-78.,151.,62.),501,"back")
 keyline("0","总览",x+186.,h-47.)
 keyline("I","车站与换乘",x+342.,h-47.,ICE)
 track(Rect2(x+337.,h-78.,175.,58.),2511,"to_stations")
 txt("© OpenStreetMap contributors   ·   ODbL     /     Mapzen",mp.end.x,h-47.,15,MUTED,REG,2)

func map_reset():
 regional=false
 zoom_level=0
 map_scale=1.
 map_drag=false
 map_origin=MAP_SIZE*.5-MAP_OFFSET
func show_region():
 var e=.5*MAP_SIZE/map_scale
 if regional:
  map_origin=map_origin.clamp(START+e,START+EXTENT-e)
  return
 map_origin=map_origin.clamp(e-MAP_OFFSET,MAP_SIZE-MAP_OFFSET-e)
func map_zoom(point:Vector2,step:int):
 if not regional and zoom_level==0 and step<0:
  switch_map(true)
  return
 var focus=from_map(point)
 zoom_level=clampi(zoom_level+step,0,7)
 map_scale=[1.,1.76,3.,5.,8.1,12.,18.,26.][zoom_level]
 if regional:map_scale*=MAP_SIZE.x/EXTENT.x
 map_origin+=focus-from_map(point)
 show_region()
 hover=-1
 if zoom_level==0:switch_map(regional)
 queue_redraw()
func link_across(a:Vector2,b:Vector2,shade:Color):
 var rect=mp.grow(-1.5)
 var poly=PackedVector2Array([rect.position,Vector2(rect.end.x,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y)])
 for seg in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([a,b]),poly):
  if seg.size()>=2:draw_dashed_line(seg[0],seg[1],shade,2.1,6.)
func local_caption(mark:Vector2,s:String,active:bool):
 if zoom_level<=3 or not mp.grow(-28).has_point(mark):return
 var width=BOLD.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+15
 var x=mark.x-width*.5
 var y=mark.y+22.
 if mp.grow(-2).encloses(Rect2(x,y,width,29)):
  fill(x,y,width,29,Color("081821dc"))
  txt(s,mark.x,y+14.,17,GOLD if active else PAPER,BOLD,1)
func ico(p:Vector2,k:int,scale_val=1.,a=true):
 var color=[Color("e46a59"),ICE,GOLD][k]
 if a:cx(p.x,p.y,12.*scale_val,INK)
 cx(p.x,p.y,10.*scale_val,color)
 txt(["M","F","T"][k],p.x,p.y,13.*scale_val,INK,BOLD,1)
func map_slot(origin:Vector2,extent:float,blocked:Array)->Vector2:
 var offset=Vector2.ZERO
 for i in range(81):
  var candidate=origin+offset
  var ok=mp.grow(-extent).has_point(candidate)
  if ok:
   for prev in blocked:
    if candidate.distance_squared_to(prev[0])<(extent+prev[1]+2.)**2:
     ok=false
     break
  if ok:
   blocked.append([candidate,extent])
   return candidate
  offset=Vector2.from_angle(i*2.39996-PI*.5)*(14.5+7.*sqrt(float(i)+1.))
 blocked.append([origin,extent])
 return origin

func map_view():
 fill(0,0,w,h,Color("07161efa"))
 if regional:
  chart_view()
  return
 var left=.044*w
 var yy=84.
 signature(left,yy-22)
 txt("城市地图",left,yy+51.,43,PAPER,BOLD)
 txt("Tab   全港地图",left+201.,yy+54.,19,ICE,BOLD)
 track(Rect2(left+188.,yy+29.,145.,48.),2510,"region")
 var idx=clampi(choice,0,g.arrival.size()-1)
 var slot=g.arrival[idx]
 var mw=minf(w-510.,(h-272.)*16./9.)
 mp=Rect2(w-mw-63.,(h-mw*.5625)*.5-8.,mw,mw*.5625)
 var lines_y=199.
 var row_step=minf(38.3,(h-305.)/maxf(1.,g.arrival.size()-1.))
 for i in g.arrival.size():
  var row=g.arrival[i]
  var py=lines_y+i*row_step
  var ww=mp.position.x-left-30
  var active=idx==i
  if active:fill(left-7.,py-row_step*.45,ww,row_step*.9,PAPER)
  txt("%02d" % (i+1),left+9,py,17,INK if active else ICE,BOLD)
  txt(row[0],left+61.,py,21,INK if active else PAPER,BOLD if active else REG)
  if g.visited.has(str(i)):cx(left+ww-31.,py,4.4,INK if active else GOLD)
  track(Rect2(left-7.,py-row_step*.48,ww,row_step*.96),i,"maprow")
 txt("%02d   /   %s   ·   %s" % [idx+1,slot[0],slot[1]],mp.position.x,mp.position.y-38.,26,PAPER,BOLD)
 txt("已到访    %d / %d"%[g.visited.size(),g.arrival.size()],mp.end.x,mp.position.y-38.,21,ICE,BOLD,2)
 var ratio=map_scale*mp.size.x/MAP_SIZE.x
 if zoom_level<4:
  var texels=g.city.plan.get_size()
  var sub=Rect2((map_origin+MAP_OFFSET)/MAP_SIZE*texels-texels*.5/map_scale,texels/map_scale)
  draw_texture_rect_region(g.city.plan,mp,sub)
 else:g.atlas.draw_land(self,mp,map_origin,ratio)
 frame(mp.position.x,mp.position.y,mp.size.x,mp.size.y,Color("7a9b9caa"),1.1)
 var pos=g.player.position
 var current=to_map(Vector2(pos.x,pos.z))
 if g.point_way!=Vector2.INF:
  g.atlas.draw_line(self,mp,map_origin,ratio,true,Vector2(pos.x,pos.z))
 if zoom_level==0:
  txt("维   多   利   亚   港",to_map(Vector2(548,767)).x,to_map(Vector2(548,767)).y,18,Color("92b9bd"),REG,1)
  txt("港   岛",to_map(Vector2(2320,2777)).x,to_map(Vector2(2320,2777)).y,25,Color("b4c3bc"),BOLD,1)
  txt("九   龙",to_map(Vector2(1130,-3860)).x,to_map(Vector2(1130,-3860)).y,25,Color("b4c3bc"),BOLD,1)
 for j in [20,22,24]:
  var a=g.city.stops[j]
  var b=g.city.stops[j+1]
  link_across(to_map(Vector2(a[1],a[2])),to_map(Vector2(b[1],b[2])),Color(GOLD,.45))
 var used=[[current,16.]]
 var pins=[]
 var stops=[]
 for row in g.arrival:
  var original=to_map(Vector2(row[2],row[3]))
  if not mp.has_point(original):
   pins.append(Vector2.INF)
   continue
  var pin=map_slot(original,16.,used)
  pins.append(pin)
  if pin!=original:line(original,pin,Color(PAPER,.65),1.43)
 for row in g.city.stops:
  var original=to_map(Vector2(row[4],row[5]))
  if not mp.has_point(original):
   stops.append(Vector2.INF)
   continue
  var pt=map_slot(original,12.6,used)
  stops.append(pt)
  if pt!=original:line(original,pt,Color(ICE,.65),1.45)
 for i in g.city.stops.size():
  var row=g.city.stops[i]
  var p=stops[i]
  if not p.is_finite():continue
  if zoom_level>=5:local_caption(p,g.explore.STOP_NAMES[i]+("站" if g.explore.metro.valid(i) else ""),false)
  ico(p,int(row[6]),1.04)
  if hover==1000+i:ring(p.x,p.y,15.28,ICE,2.)
  track(Rect2(p-Vector2(12,12),Vector2(24,24)),1000+i,"node")
 for i in g.arrival.size():
  var p=pins[i]
  if not p.is_finite():continue
  var active=idx==i
  local_caption(p,g.arrival[i][0],active)
  cx(p.x,p.y,15.,INK)
  cx(p.x,p.y,12.9,GOLD if active else PAPER)
  txt(str(i+1),p.x,p.y-.3,16,INK,BOLD,1)
  track(Rect2(p-Vector2(15,15),Vector2(30,30)),i,"pin")
 var place=pins[idx]
 if place.is_finite():ring(place.x,place.y,20.,GOLD,2.7)
 if g.point_way!=Vector2.INF:
  var target=to_map(g.point_way)
  if g.atlas.line.is_empty():link_across(current,target,GOLD)
  if mp.grow(-12.).has_point(target):ring(target.x,target.y,12.,GOLD,3.)
 if mp.grow(-18.).has_point(current):
  arrow(current,-g.yaw,14.,ICE)
  ring(current.x,current.y,18.,ICE,1.9)
 if zoom_level>0:
  var distance=50 if zoom_level>5 else 100 if zoom_level>=4 else 500
  var x0=mp.position.x+24.
  var y0=mp.end.y-31.
  fill(x0-11.,y0-21.,distance*ratio+88.,39.,Color("0a1d26ed"))
  line(Vector2(x0,y0),Vector2(x0+distance*ratio,y0),PAPER,2.)
  for x1 in [x0,x0+distance*ratio]:line(Vector2(x1,y0-7.),Vector2(x1,y0+4.),PAPER,1.8)
  txt(str(distance)+" m",x0+distance*ratio+11.,y0-1.,16,PAPER,REG)
 
 var fx=mp.position.x+15
 var fy=mp.end.y+41.
 for j in 3:
  ico(Vector2(fx,fy),j,1.04,false)
  txt(["地铁","渡轮","行车隧道"][j],fx+21.,fy,19,MUTED)
  fx+=136.
 txt("滚轮缩放   拖动平移   0 快速总览",fx+35.,fy,18,ICE,REG,0,344.)
 txt("© OpenStreetMap contributors  ·  ODbL",mp.end.x,fy,15,MUTED,REG,2)
 var y=h-68.
 keyline("Esc","返回",left,y)
 keyline("↑  ↓","切换地点",mp.position.x,y)
 keyline("Enter","前往所选地点",mp.position.x+223,y,GOLD)
 keyline("鼠标右键","设路线 / 再点清除",mp.position.x+514,y)
 var info="点击车站图标可到入口"
 if g.point_way!=Vector2.INF:info="驾车参考   "+g.atlas.dist_text()
 if hover>=1000 and hover<1000+g.city.stops.size():
  info="前往  "+g.explore.STOP_NAMES[hover-1000]+("站" if g.explore.metro.valid(hover-1000) else "")
 txt(info,mp.end.x,y,20,ICE,REG,2)
 track(Rect2(left-10.,y-29.,189,65),500,"back")
func transfer(ferry):
 var s=g.explore.stop
 panel_base("渡轮航线" if ferry else "维港铁路","出发   /   "+g.explore.STOP_NAMES[s]+("" if ferry else "站"))
 var base=16 if ferry else 0
 var n=4 if ferry else 16
 var columns=2 if ferry else 4
 var width=w*.859/columns
 var h0=177. if ferry else 111.
 txt("选择目的地",w*.066,292.,28,PAPER,BOLD)
 var seq=0
 for i in range(base,base+n):
  var selected=i==choice
  var x=w*.066+(i-base)%columns*width
  var y=353.+int((i-base)/columns)*h0
  var area=Rect2(x,y,width-13.,h0-14.)
  draw_rect(area,(GOLD if ferry else ICE) if selected else Color("122e39") if i!=s else Color("101e25"))
  var fg=INK if selected else PAPER if i!=s else MUTED
  txt("%02d"%(i-base+1),x+24.,y+.5*h0-8.,18,fg,BOLD)
  txt(g.explore.STOP_NAMES[i],x+80.,y+.5*h0-8.,26,fg,BOLD)
  if i==s:txt("本站" if not ferry else "当前码头",area.end.x-28.,y+.5*h0-8.,17,MUTED,REG,2)
  else:track(area,i,"travel")
  seq+=1
 if ferry:txt("选择目的地后乘船过海，途中可以切换到甲板。",w*.066,861.,21,MUTED)
 else:
  var trip=g.explore.rail_scenic
  var button=Rect2(w*.066,804.,339.,68.)
  draw_rect(button,Color("183940"))
  keyline("F","沿途看景   ·   32 秒" if trip else "快速直达   ·   12 秒",button.position.x+22.,838.,GOLD)
  track(button,801,"train_mode")
  txt("到站后留在月台，可继续换乘或按 Q 出站。" if trip else "到站后直接回到街上。按 F 切换乘车方式。",button.end.x+31.,838.,22,PAPER)
  txt("游戏线路经过简化，各站可直达。粤语报站使用合成语音。",w*.066,912.,19,MUTED)
 keyline("Enter","出发",w*.934-194.,h-73.,GOLD)

func minimap():
 var xx=52.
 var yy=h-285.
 var sz=mini_size
 var pos=g.player.position
 var mid=Vector2(pos.x,pos.z)
 var sc=1.04 if g.cars.driving else 1.59
 var source_dim=sz/sc
 var local_offset=Vector2(0.,0.)
 if g.cars.driving:local_offset=Vector2(-sin(g.cars.yaw),-cos(g.cars.yaw))*29.
 var vp=mid+local_offset
 var p=Rect2(Vector2(xx,yy),sz)
 fill(xx-5.,yy-5.,sz.x+10.,sz.y+10.,Color("08161fd8"))
 g.atlas.draw_land(self,p,vp,sc)
 if g.point_way!=Vector2.INF:
  g.atlas.draw_line(self,p,vp,sc,false,mid)
 fill(xx,yy,sz.x,sz.y,Color("071d2512"))
 frame(xx,yy,sz.x,sz.y,Color("f3ead274"),1.)
 var map_center=p.get_center()
 var player_pt=map_center-local_offset*sc
 for row in g.city.stops:
  var p2=map_center+(Vector2(row[4],row[5])-vp)*sc
  if p.grow(-12.).has_point(p2):ico(p2,int(row[6]),1.15)
 var ferris=map_center+(Vector2(-834.7,1054.1)-vp)*sc
 if p.grow(-14).has_point(ferris):
  cx(ferris.x,ferris.y,11.,INK)
  ring(ferris.x,ferris.y,8.,GOLD,2.)
  cx(ferris.x,ferris.y,2.,GOLD)
 for o in g.cars.parked.values():
  var m=o.node.position
  var dot=map_center+(Vector2(m.x,m.z)-vp)*sc
  if not p.grow(-4.).has_point(dot):continue
  if o.t==0:cx(dot.x,dot.y,2.5,Color("ff8b72"))
  else:cx(dot.x,dot.y,1.96,Color("deede2ba"))
 if g.point_way!=Vector2.INF:
  var dest=map_center+(g.point_way-vp)*sc
  var offset=dest-map_center
  var edge=maxf(absf(offset.x)/(sz.x*.5-13.),absf(offset.y)/(sz.y*.5-13.))
  dest=map_center+offset/maxf(1.,edge)
  if g.atlas.line.is_empty():draw_dashed_line(player_pt,dest,GOLD,2.03,5.)
  ring(dest.x,dest.y,7.,GOLD,2.3)
  fill(xx+sz.x-111.,yy+sz.y-38.,111.,38.,Color("0b1b25ec"))
  txt(g.atlas.dist_text(),xx+sz.x-8,yy+sz.y-18,17,GOLD,BOLD,2,-1,true)
  if g.atlas.next_cross>=0:
   fill(xx,yy+sz.y-38.,sz.x-111.,38.,Color("0b1b25ec"))
   txt(g.explore.STOP_NAMES[g.atlas.next_cross],xx+9.,yy+sz.y-18.,17,ICE,BOLD)
 cx(player_pt.x,player_pt.y,14.,Color("0f2834aa"))
 arrow(player_pt,-(g.cars.yaw if g.cars.driving else g.yaw),12.,PAPER)
 fill(xx+sz.x-35.,yy,35.,36.,Color("091a1ef2"))
 txt("N",xx+sz.x-17.5,yy+17.,17,PAPER,BOLD,1)
 var qy=yy-8.
 fill(xx-5.,qy-54.,sz.x+10.,53.,Color("07151bdc"))
 txt(g.last_district,xx+9.,qy-29.,24,PAPER,BOLD,0,139.)
 txt((g.air.WEATHER_LABELS[g.air.weather]+"  " if g.air.weather else "")+g.air.LABELS[g.air.clock_id].right(5),xx+sz.x-10.,qy-29.,19,ICE,BOLD,2)
 var street=g.street
 if street=="" or street==g.last_district:street="全港地图" if in_region() else "维多利亚港"
 if is_instance_valid(g.city.airport) and mid.distance_squared_to(Vector2(-24086.,-2302.))<164000.:
  street="赤鱲角  ·  一号客运大楼"
 txt(street,xx,yy+sz.y+33.,20,PAPER,BOLD,0,240.,true)
 txt("[ M ]",xx+sz.x,yy+sz.y+33.,18,ICE,BOLD,2,-1,true)

func terminal_card(hall):
 var info=hall.travel_guide()
 if info.is_empty():return
 var y=h-235.
 var x=53.
 fill(x,y,461.,86.,Color("071928ed"))
 fill(x,y,5.,86.,GOLD)
 var dir=info[2]
 var highlight=GOLD if not hall.passed else ICE
 var pt=Vector2(x+44.,y+43.)
 cx(pt.x,pt.y,23.,Color("203743"))
 ring(pt.x,pt.y,23.,highlight,1.71)
 if dir.length()>3. and not hall.passed:
  arrow(pt,atan2(dir.x,-dir.y)+g.yaw,12.72,highlight)
 else:cx(pt.x,pt.y,6.,highlight)
 txt(info[0],x+85.,y+27.,22,PAPER,BOLD,0,334.)
 txt(info[1],x+85.,y+57.,19,highlight,REG,0,273.)
 if not hall.passed:
  txt(str(ceili(dir.length()))+" m",x+441.,y+57.,19,highlight,BOLD,2,76.)
func hint_box(a,b="",extra=""):
 var l=REG.get_string_size(b,HORIZONTAL_ALIGNMENT_LEFT,-1,22).x+98.
 var x=center.x-l*.5
 var y=h-147.
 fill(x,y-29,l,58.,Color("05151eea"))
 fill(x-4,y-29.,4.,58.,GOLD)
 keycap(a,x+17.,y,GOLD)
 txt(b,x+70.,y,22,PAPER,BOLD)
 if extra!="":txt(extra,center.x,y+63.,19,PAPER,BOLD,1,778.,true)

func playing():
 if g.explore.ride_id>=0:
  var e=g.explore
  fill(0,0,w,h*.066,Color("020a0ef9"))
  fill(0,h*.891,w,h*.11,Color("020a0ef9"))
  fill(.066*w,h*.93,w*.49,3.,Color("31424b"))
  fill(.066*w,h*.93,w*.49*e.ride_time/e.ride_total,3.,ICE)
  txt(e.ride_label,.066*w,h*.962,23,PAPER,BOLD)
  if e.ride_id in [0,1,2]:keyline("空格","跳过行程",w-263.,h*.948)
  elif e.ride_id in [4,5]:
   keyline("Q",("回办公室" if e.suites.upper_floor else "回到大堂") if e.ride_id==4 else "离座",w-263.,h*.948,GOLD)
   var tips="移动鼠标环顾   F12 拍照"
   if e.ride_id==4:
    if e.viewer_side!=0:tips="V 放下望远镜    滚轮变焦    F12 拍照"
    elif e.nearby_viewer()!=0:tips="V 使用望远镜    T 切换时段    F12 拍照"
    else:tips="WASD 移动   前排两侧有望远镜   F12 拍照"
   elif e.suites.page_shader!=null:tips="A / D 翻页    鼠标环顾    F12 拍照"
   elif e.suites.name_key=="planetarium":tips="A / D 切换放映    鼠标环顾    F12 拍照"
   elif e.suites.name_key in ["hotelcourt","museashop","westhall","xiquopera"]:tips="A / D 换视角    鼠标环顾    F12 拍照"
   elif e.suites.plan.has("views"):tips="A / D 换作品    鼠标环顾    F12 拍照"
   elif e.suites.audition:tips="F 播放或暂停    鼠标环顾    F12 拍照"
   txt(tips,w-326.,h*.948,19,MUTED,REG,2)
  if e.ride_id==0:
   var message=e.rail.exterior.caption
   if message!="":txt(message,w*.5,h*.034,23,PAPER,REG,1)
   keyline("V",["靠窗座位","车门视角","回到过道"][e.rail.view],w-589.,h*.948,ICE)
   txt("移动鼠标环顾",w-627.,h*.948,19,MUTED,REG,2)
  if e.ride_id==1:
   keyline("V","艇外视角" if e.deck_view else "船头看海",w-589.,h*.948,ICE)
   txt("移动鼠标环顾    T 切换时段",w-627.,h*.948,19,MUTED,REG,2)
  if e.ride_id==2:txt("移动鼠标环顾    T 切换时段",w-334.,h*.948,20,MUTED,REG,2)
  return
 if g.free_cam:
  # Keep the meter and lens metadata legible even against the setting sun.
  draw_texture_rect(upper_grad,Rect2(0.,0.,w,minf(262.,.248*h)),false,Color(1.,1.,1.,.87))
  var lower=minf(245.,.241*h)
  draw_texture_rect(fade_grad,Rect2(0.,h-lower,w,lower),false,Color(1.,1.,1.,.95))
  var gap=47.
  for s in [-1.,1.]:
   for t in [-1.,1.]:
    var x=gap if s==1 else w-gap
    var y=gap if t==1 else h-gap
    line(Vector2(x+42*s,y),Vector2(x,y),PAPER,2.)
    line(Vector2(x,y+42*t),Vector2(x,y),PAPER,2.)
  if g.lens_controls.shown:g.lens_controls.render(self)
  if g.locations.active():
   txt(g.locations.caption(),99.,85.,24,PAPER,BOLD,0,w*.55,true)
   txt(g.air.LABELS[g.air.clock_id]+("   ·   "+g.air.vapour.ATMOSPHERE[g.air.vapour.mist] if g.air.clock_id==1 else "")+("   ·   暖阳" if g.lens_controls.in_sun(g) else "")+"      /      "+str(roundi(g.photo_fov))+"°",w-99.,85.,20,PAPER,BOLD,2,-1,true)
   var state="定格车流" if g.locations.live else "继续车流"
   var drift=("    C 停止运镜" if g.lens_controls.tracking else "    C 运镜") if g.locations.index<2 else ""
   txt("F2 下一站    WASD 移动    E/Q 升降    滚轮 变焦"+drift+"    空格 "+state+"    T/Y 时段/天气    K 光雾    F3 微调    F4 暖阳    H 隐藏    F12 拍照    回车 步行    "+("Esc 主菜单" if not g.title_preview.is_empty() else "P 返回"),center.x,h-78.,21,PAPER,BOLD,1,w-202.,true)
   if g.msg_time>0.:txt(g.msg,center.x,133.,23,ICE,BOLD,1,-1,true)
  else:
   txt("摄影   /   "+str(int(g.photo_fov))+"°",99.,85.,24,PAPER,BOLD,0,-1,true)
   txt("WASD  移动      E / Q  升降      滚轮  变焦      T  时段      Y  天气      K  光雾      F3  微调      F4  暖阳      H  隐藏      F12  拍照      P  退出",center.x,h-78.,21,PAPER,BOLD,1,-1,true)
   if g.msg_time>0:txt(g.msg,center.x,93.,24,ICE,BOLD,1,-1,true)
  return
 var c=g.cars
 var e=g.explore
 var range_game=g.arcade
 var indoor=e.current>=0
 if not indoor:minimap()
 else:
  fill(53.,h-142.,461.,84.,Color("06171ddc"))
  fill(53.,h-142.,5.,84.,ICE)
  var room_label=e.room_name
  if is_instance_valid(e.interior) and e.interior.has_method("travel_guide") and e.interior.terminal_zone()!="station":
   room_label="香港国际机场   /   T1"
   terminal_card(e.interior)
  txt(room_label,78.,h-113.,23,PAPER,BOLD,0,425.)
  txt(e.interior.detail if is_instance_valid(e.interior) else e.ROOMS[e.current]+"   /   "+g.air.LABELS[g.air.clock_id],78.,h-80.,18,ICE,REG,0,416.)
 if c.driving:
  if g.ding.active:g.ding.status(self)
  var x=w-337.
  var y=h-195.
  fill(x,y,279,145,Color("06141ccf"))
  txt(c.brand(c.type_id,c.chassis_code),x+18.,y+27.,19,MUTED,BOLD)
  var km=absf(c.speed)*3.6
  txt("%03d"%roundi(km),x+19.,y+84.,62,PAPER,BOLD)
  txt("km/h",x+154.,y+93.,19,ICE,BOLD)
  txt("R" if c.speed<-.1 else "D" if km>1. else "P",x+242.,y+79.,37,GOLD,BOLD,1)
  for j in range(21):fill(x+17.+j*11.91,y+127.,9.,4.,ICE if j<km/8.72 else Color("496066"))
  if g.sound.radio_on:txt("港湾电台  ·  失重夜航",x+276.,y-27.,19,GOLD,BOLD,2,-1,true)
 if g.tutorial>0. and not range_game.practice:
  var pairs=[["U","叮叮车"],["F","上下车"],["E","进楼或乘车"],["M","地图"],["F2","取景点"],["F1","操作指南"]]
  if c.driving:pairs=[["空格","制动"],["V","视角"],["R","脱困"],["F","下车"]]
  if c.guide:pairs=[["U","线路图"],["W / S","行车"],["空格","制动"],["V","视角"],["B","响铃"],["F","下车"]]
  if indoor:pairs=[]
  var x=w-56.
  for i in range(pairs.size()-1,-1,-1):
   var pair=pairs[i]
   var l=BOLD.get_string_size(pair[1],HORIZONTAL_ALIGNMENT_LEFT,-1,20).x+maxf(36.,BOLD.get_string_size(pair[0],HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+18.)+39.
   x-=l
   fill(x-5.,39.,l,51.,Color("06131dcc"))
   keyline(pair[0],pair[1],x+6.,64.)
 else:
  if not range_game.practice:txt("U   叮叮车       F2   取景点       F4   暖阳       F1   操作指南" if not c.driving and not indoor else "F1   操作指南",w-55.,57.,18,Color("f4f1e5d9"),BOLD,2,-1,true)
 if g.msg_time>0:
  var caption=g.msg
  var ww=minf(BOLD.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,23).x+70.,676.)
  var yy=126. if g.tutorial>0. else 67.
  fill(center.x-ww*.5,yy-26.,ww,52.,Color("05151dd8"))
  fill(center.x-ww*.5,yy-26.,3.,52.,ICE)
  txt(caption,center.x,yy,23,PAPER,BOLD,1,ww-46.)
 if is_instance_valid(e.interior) and e.interior.busy:
  var place=e.interior.detail
  fill(center.x-218.,h*.13,436.,78.,Color("041217e6"))
  txt(place,center.x,h*.13+39.,29,GOLD,BOLD,1,392.)
  return
 var current_hint=e.label()
 var use_car=not indoor and not c.driving and g.nearest!=null and is_instance_valid(g.nearest.node)
 var firearm=g.armed or g.weapon_time>0. or range_game.practice
 if not firearm:
  if current_hint!="":
   var extra=""
   if indoor:extra=e.interior.hints() if is_instance_valid(e.interior) else e.suites.hints(e.current)
   if e.hotel.available and not e.hotel.floor_open:extra="F  入住、参观客房与退房"
   elif use_car:extra="F   上车  ·  "+c.brand(g.nearest.t,g.nearest.code)
   hint_box("E",current_hint,extra)
  elif use_car:hint_box("F","乘坐叮叮车    U 线路图" if g.nearest.t==8 else "驾驶   "+c.brand(g.nearest.t,g.nearest.code))
  elif not c.driving and g.tutorial>0. and g.msg_time<=0.:
   txt("Shift  跑步      空格  跳跃      右键  瞄准      G  光靶挑战",center.x,h-59.,20,PAPER,BOLD,1,-1,true)
 if not c.driving and firearm:
  cx(center.x,center.y,2.22,PAPER)
  for dir in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
   var start=center+dir*(7.+range_game.pulse*64.)
   line(start,start+dir*8.,PAPER,2.15)
  if range_game.marker>0.:
   for k in range(4):
    var vec=Vector2.UP.rotated(PI*.25+k*PI*.5)
    line(center+vec*11.,center+vec*17.,GOLD,3.)
  var n=w-264.;var y=h-121.
  fill(n-12.,y-31.,218.,85.,Color("0a1821cb"))
  txt("光能  /  "+("回充" if range_game.cooldown else str(int(range_game.cells))+"  ·  10"),n+4.,y,21,ICE,BOLD)
  for i in 10:fill(n+4+i*18.42,y+26,15.,6.,ICE if i<range_game.cells-.5 else Color("466270"))
  if range_game.practice:
   fill(w-422.,32.,369.,78.,Color("06161ddb"))
   txt("浮动光靶   %d" % range_game.score,w-397.,58.,24,GOLD,BOLD)
   txt("%.1f s"%range_game.tm,w-75.,58.,22,PAPER,BOLD,2)
   txt("剩余 %d      连中 ×%d      G 收起" % [range_game.targets.size(),range_game.streak],w-397.,91.,17,MUTED)

func opt(n:int,dir:int):
 match n:
  0:g.quality_pick(g.quality+dir)
  1:g.toggle_fullscreen()
  2:g.mouse_factor=clampf(g.mouse_factor+dir*.000266,.001064,.00532)
  3:g.sound.muted=!g.sound.muted;g.sound.levels()
  4:g.sound.radio()
  5:g.air.set_weather(g.air.weather+dir)
  6:g.light_pick(dir)
  7:g.air.rayglass.request(not g.air.rayglass.enabled)
  8:g.render_pick(g.air.scaler+dir)
 g.sound.cue("click")
func action(tag:String,n:int):
 if tag=="reception":
  g.explore.hotel.apply(g.explore,n)
  return
 if tag=="ding":
  g.ding.click(g,n)
  return
 match tag:
  "resume":g.begin(true)
  "start":g.begin(false)
  "preview":g.view_harbour()
  "help":g.open_panel("help")
  "settings":
   g.origin_panel=g.panel
   g.open_panel("settings")
  "map":
   g.open_panel("map")
  "opt":opt(n,1)
  "quit":
   g.save_progress()
   g.shutdown()
  "save":
   g.close_panel()
   g.save_progress(true)
  "return":g.close_panel()
  "reset":g.visit(0)
  "back":back()
  "promenade":g.open_panel("promenade")
  "local":
   last_local=n
   g.explore.suites.arrive(g,n)
  "local_page":local_section(n-601)
  "go_local":action("local",choice)
  "maprow","pin":g.visit(n)
  "book_service":
   if is_instance_valid(g.explore.interior):g.explore.interior.choose_service(n)
  "lift_go":
   if g.panel=="guide":g.close_panel()
   elif is_instance_valid(g.explore.interior):g.explore.interior.travel(n)
  "r_line":journey.switch(self,n-2600)
  "r_pick":journey.select_station(self,n-2700)
  "r_go":journey.confirm(self)
  "r_cycle":journey.cycle(self)
  "train_mode":
   g.explore.rail_scenic=not g.explore.rail_scenic
   g.sound.cue("click",-4.)
  "travel":
   if g.panel=="ferry":g.explore.start_ferry(n)
  "region":switch_map(not regional)
  "to_stations":open_stations()
  "node":
   var row=g.city.stops[n-1000]
   g.close_panel()
   var tunnel=int(row[6])==2
   g.warp(row[4],row[5],row[3],tunnel and g.cars.driving)
   if tunnel and not g.cars.driving:
    g.notice("行车隧道  ·  先找辆车，再到入口按 E",4.5)
   else:g.notice("已到达   "+g.explore.STOP_NAMES[n-1000])
func back():
 if g.panel=="help":
  if g.help_back=="":g.close_panel()
  else:g.open_panel(g.help_back)
 elif g.panel=="settings":g.open_panel(g.origin_panel)
 elif g.panel=="title":choice=title_list().size()-1
 else:g.close_panel()
func keyboard(key):
 if g.panel=="reception":
  g.explore.hotel.key(g.explore,key)
  return
 if g.panel=="ding":
  g.ding.key(g,key)
  return
 if g.panel=="title" and key==KEY_F12:
  g.photo()
  return
 if g.panel=="title" and key==KEY_F2:
  g.view_harbour()
  return
 if g.panel=="express":
  if key in [KEY_ESCAPE,KEY_Q]:back()
  elif key in [KEY_UP,KEY_W,KEY_DOWN,KEY_S]:
   choice=posmod(choice+(-1 if key in [KEY_UP,KEY_W] else 1),g.explore.interior.SERVICES.size())
  elif key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_E,KEY_F]:action("book_service",choice)
  elif key>=KEY_1 and key<KEY_1+g.explore.interior.SERVICES.size():action("book_service",key-KEY_1)
  return
 if g.panel in ["guide","lift"]:
  if key in [KEY_ESCAPE,KEY_Q]:
   back()
   return
  if key in [KEY_UP,KEY_W,KEY_DOWN,KEY_S]:
   choice=posmod(choice+(-1 if key in [KEY_UP,KEY_W] else 1),g.explore.interior.options.size()+1)
  elif key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_E,KEY_F]:action("lift_go",choice)
  elif key>=KEY_1 and key<=KEY_4 and key-KEY_1<=g.explore.interior.options.size():action("lift_go",key-KEY_1)
  return
 if g.panel in ["rail","stations"]:
  journey.key_input(self,key)
  return
 if g.panel=="map" and key in [KEY_TAB,KEY_I]:
  if key==KEY_TAB:switch_map(not regional)
  else:open_stations()
  return
 if g.panel=="map" and key in [KEY_0,KEY_MINUS,KEY_EQUAL,KEY_PLUS,KEY_KP_SUBTRACT,KEY_KP_ADD]:
  if key==KEY_0:switch_map(regional)
  else:map_zoom(mp.get_center(),-1 if key in [KEY_MINUS,KEY_KP_SUBTRACT] else 1)
  return
 if key==KEY_ESCAPE or (g.panel=="promenade" and key==KEY_F10) or (g.panel=="map" and key==KEY_M) or (g.panel=="help" and key==KEY_F1):
  back()
  return
 var pass_by=1
 var num=1
 var start=0
 match g.panel:
  "title":num=title_list().size()
  "pause":num=pause_list().size()
  "map":num=g.arrival.size()
  "promenade":
   num=g.explore.suites.promenade.size()
   if key in [KEY_LEFT,KEY_A,KEY_PAGEUP,KEY_RIGHT,KEY_D,KEY_PAGEDOWN]:
    local_section(floori(float(choice)/SECTION)+(-1 if key in [KEY_LEFT,KEY_A,KEY_PAGEUP] else 1))
    return
  "settings":num=9
  "help":
   if key in [KEY_ENTER,KEY_SPACE]:back()
   return
  "ferry":num=4;pass_by=2;start=16
 if key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
  match g.panel:
   "title":action(title_list()[choice][2],choice)
   "pause":action(pause_list()[choice][2],choice)
   "map":g.visit(choice)
   "promenade":action("local",choice)
   "ferry":action("travel",choice)
   "settings":opt(choice,1)
  return
 if g.panel=="settings" and key in [KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D]:
  opt(choice,1 if key in [KEY_RIGHT,KEY_D] else -1)
  return
 var step=0
 if key in [KEY_DOWN,KEY_S]:step=pass_by
 if key in [KEY_UP,KEY_W]:step=-pass_by
 if key in [KEY_LEFT,KEY_A]:step=-1
 if key in [KEY_RIGHT,KEY_D]:step=1
 if step:
  choice=posmod(choice-start+step,num)+start
  if g.panel=="ferry" and choice==g.explore.stop:choice=posmod(choice-start+step,num)+start
  g.sound.cue("click",-8.)
func event_input(ev):
 if ev is InputEventKey and ev.pressed and not ev.echo:
  keyboard(ev.physical_keycode if ev.physical_keycode else ev.keycode)
 elif ev is InputEventMouseMotion or ev is InputEventMouseButton:
  var xy=ev.position
  var click=ev is InputEventMouseButton and ev.pressed
  if g.panel in ["promenade","rail","stations","ding"] and ev is InputEventMouseButton and ev.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
   if click:keyboard(KEY_UP if ev.button_index==MOUSE_BUTTON_WHEEL_UP else KEY_DOWN)
   return
  if g.panel=="map":
   if ev is InputEventMouseButton and not click and ev.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_MIDDLE]:
    map_drag=false
   if ev is InputEventMouseMotion and map_drag:
    map_origin+=from_map(last_drag)-from_map(xy)
    show_region()
    last_drag=xy
    return
   if click and mp.has_point(xy):
    if ev.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
     map_zoom(xy,1 if ev.button_index==MOUSE_BUTTON_WHEEL_UP else -1)
     return
    if (zoom_level>0 or regional) and ev.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_MIDDLE]:
     map_drag=true
     last_drag=xy
     if ev.button_index==MOUSE_BUTTON_MIDDLE:return
  if g.panel=="map" and click and ev.button_index==MOUSE_BUTTON_RIGHT and mp.has_point(xy):
   if regional:return
   var here=g.player.position
   var point=from_map(xy)
   for button in boxes:
    if not button[0].has_point(xy):continue
    if button[2]=="pin":
     var stop_row=g.arrival[button[1]]
     point=Vector2(stop_row[2],stop_row[3])
    elif button[2]=="node":
     var row=g.city.stops[button[1]-1000]
     point=Vector2(row[4],row[5])
   if g.point_way!=Vector2.INF and (to_map(g.point_way).distance_to(xy)<19. or g.point_way.distance_to(point)<2.):point=Vector2.INF
   g.point_way=point
   g.atlas.set_point(Vector2(here.x,here.z),g.point_way,true)
   g.sound.cue("ticket")
   return
  hover=-1
  for item in boxes:
   if item[0].has_point(xy):
    hover=int(item[1])
    if hover<500 and (ev is InputEventMouseMotion or click):choice=hover
    if click and ev.button_index==MOUSE_BUTTON_LEFT:
     map_drag=false
     action(item[2],hover)
    return

const BOOK_TAB=["街角日常","寻味与艺文","高楼与地标","机场与港铁"]
const SECTION=8
var last_local=0
var local_texture:ImageTexture
var local_photo=""
func local_section(p:int):
 var n=g.explore.suites.promenade.size()
 var page=posmod(p,ceili(float(n)/SECTION))
 choice=mini(n-1,page*SECTION+posmod(choice,SECTION))
 last_local=choice
 g.sound.cue("click",-8.)
func load_local_photo(slug:String):
 if local_photo==slug:return
 local_photo=slug
 local_texture=null
 var addr="res://world/journal/"+slug+".hkd"
 if not FileAccess.file_exists(addr):return
 var img=Image.new()
 if img.load_jpg_from_buffer(FileAccess.get_file_as_bytes(addr))==OK:
  local_texture=ImageTexture.create_from_image(img)
func promenade_view():
 panel_base("街坊指南","")
 var places=g.explore.suites.promenade
 if places.is_empty():return
 choice=clampi(choice,0,places.size()-1)
 last_local=choice
 var page=floori(float(choice)/SECTION)
 var x=w*.066
 var right=w*.934
 var col=w*.341
 var px=w*.433
 var pw=right-px
 var top=260.
 var bottom=h-143.
 var gap=(bottom-top)/SECTION
 var tab_w=pw/BOOK_TAB.size()
 for j in BOOK_TAB.size():
  var left=px+j*tab_w
  var hover_tab=hover==601+j
  var r=Rect2(left,124.,tab_w,102.)
  if hover_tab and j!=page:fill(left,134.,tab_w,91.,Color("31434b66"))
  var tone=GOLD if j==page else (PAPER if hover_tab else MUTED)
  txt("%02d"%(1+j),left+tab_w*.21,169.,18,tone,BOLD,1)
  txt(BOOK_TAB[j],left+tab_w*.56,167.,26,tone,BOLD,1,tab_w*.64)
  if j==page:fill(left,222.,tab_w,5.,GOLD)
  track(r,601+j,"local_page")
 var count=0
 for row in places:
  if g.explore.last_visited.has(str(int(row[1]))):count+=1
 txt("已到访   %02d   /   %02d"%[count,places.size()],x+col-12.,169.,20,ICE,REG,2,col*.45)
 var first=page*SECTION
 for i in range(first,mini(places.size(),first+SECTION)):
  var slot=places[i]
  var y=top+(i-first)*gap
  var hot=choice==i
  var tint=INK if hot else PAPER
  var subtle=Color("364545") if hot else MUTED
  var visited=g.explore.last_visited.has(str(int(slot[1])))
  var r=Rect2(x,y,col,gap)
  if hot:fill(x,y,col,gap-2.,GOLD)
  else:line(Vector2(x,y+gap-1.),Vector2(x+col,y+gap-1.),Color("5f7a8366"))
  var yy=y+gap*.5-1.
  txt("%02d"%(i+1),x+22.,yy,20,subtle,BOLD)
  if visited:fill(x+22.,yy+18.,23.,3.,INK if hot else ICE)
  txt(slot[2],x+col*.124,yy,28,tint,BOLD,0,col*.482)
  txt(slot[7],x+col*.665,yy,20,subtle,REG,0,col*.18)
  txt(slot[3],x+col*.962,yy,21,tint,REG,2,col*.115)
  track(r,i,"local")
 var item=places[choice]
 load_local_photo(str(item[9]))
 var pic_h=minf(pw*.5625,bottom-top-132.)
 var face=Rect2(px,top,pw,pic_h)
 if local_texture:
  var dims=Vector2(local_texture.get_size())
  var scale_photo=minf(dims.x/pw,dims.y/pic_h)
  var src=Rect2((dims-face.size*scale_photo)*.5,face.size*scale_photo)
  draw_texture_rect_region(local_texture,face,src)
 else:
  draw_rect(face,Color("152932"))
  txt(str(item[3])+"   /   "+str(item[7]),face.get_center().x,face.get_center().y,40,MUTED,BOLD,1)
 var low=top+pic_h
 var mid=(bottom+low)*.5
 var stamp=hover==552
 txt(item[2],px,mid-27.,37,PAPER,BOLD,0,pw*.664)
 txt(item[8],px,mid+31.,23,MUTED,REG,0,pw*.66)
 var x1=right-minf(224.,pw*.311)
 fill(x1,mid-33.,right-x1,70.,PAPER if stamp else ICE)
 var dx=(x1+right)*.5
 var lc=64.
 fill(dx-81.,mid-15.,lc,33.,INK)
 txt("Enter",dx-81.+lc*.5,mid+1.,18,ICE,BOLD,1)
 txt("前往门口",dx-81.+lc+13.,mid+1.,22,INK,BOLD)
 track(Rect2(px,top,pw,bottom-top),552,"go_local")
 line(Vector2(x,bottom+24.),Vector2(right,bottom+24.),Color("70888a75"))
 keyline("↑ ↓","选择地点",x+w*.18,h-72.,MUTED)
 keyline("← →","切换分组",x+w*.35,h-72.,MUTED)
 keyline("E","进门或返回街上",x+w*.528,h-72.,MUTED)
 keyline("F10","收起指南",right-149.,h-72.,MUTED)

func floors():
 var a=g.explore.interior
 if not is_instance_valid(a):return
 var on=g.panel=="lift"
 var vw=clampf(w*.491,691.,983.)
 var ht=166.+(a.options.size()+1)*102.+102.
 var x=center.x-vw*.5
 var y=center.y-ht*.5
 fill(.0,.0,w,h,Color("020e17b4"))
 fill(x,y,vw,ht,Color("051822f5"))
 fill(x,y,5.,ht,GOLD)
 txt(a.lobby_title,x+42.,y+48.,31,PAPER,BOLD,0,vw-274.)
 txt(a.lifts[a.cab].letter+"   /   选择楼层" if on else "大堂楼层指南",x+vw-46.,y+48.,23,ICE,BOLD,2)
 line(Vector2(x+42.,y+91.),Vector2(x+vw-44.,y+91.),Color("486275"))
 txt("G     首层大堂      /      L O B B Y",x+45.,y+126.,18,MUTED,BOLD)
 for i in a.options.size()+1:
  var roof=i==a.options.size()
  var name_en="Observation Terrace" if roof else a.ENAME[a.options[i][0]]
  var name_zh="天台观景" if roof else ["建筑设计室","编辑部","研究部"][a.options[i][0]]
  var floorname="R" if roof else str(a.options[i][1])+"F"
  var active=choice==i and on
  var top=y+162.+i*102.
  fill(x+39.,top,vw-78.,91.,Color("c3e4dc" if active else "12313e"))
  txt(floorname,x+68.,top+43.,32,INK if active else GOLD,BOLD)
  txt(name_zh,x+196.,top+31.,24,INK if active else PAPER,BOLD)
  txt(name_en,x+196.,top+63.,17,Color("244953") if active else MUTED)
  if on:
   txt("↑    "+str(i+1),x+vw-71.,top+45.,25,INK if active else ICE,BOLD,2)
   track(Rect2(x+39.,top,vw-78.,91.),i,"lift_go")
 txt("↑ ↓  选层    回车  确认    Esc  取消" if on else "走向内侧电梯，按 F 呼叫     ·     Esc  返回",center.x,y+ht-52.,20,MUTED,BOLD,1,vw-49.)
 track(Rect2(x+28.,y+ht-99.,vw-56.,91.),502,"back")

func intercity_board():
 var s=g.explore.interior
 if not is_instance_valid(s):return
 var count=s.SERVICES.size()
 var v=clampf(w*.602,792.,1127.)
 var ht=minf(h-48.,817.)
 var x=center.x-v*.5
 var y=center.y-ht*.5
 var line_h=(ht-251.)/count
 fill(.0,.0,w,h,Color("051525b2"))
 fill(x,y,v,ht,Color("071b28f8"))
 fill(x,y,v,4.,GOLD)
 txt("香港西九龙站",x+43.,y+53.,34,PAPER,BOLD)
 txt("高铁离港    /    模拟班次",x+v-43.,y+53.,22,GOLD,BOLD,2)
 txt("WEST KOWLOON     /     HIGH SPEED RAIL",x+46.,y+96.,16,MUTED,BOLD)
 line(Vector2(x+43.,y+120.),Vector2(x+v-43.,y+120.),Color("385163"))
 var cols=[.078,.192,.395,.687,.83]
 for i in cols.size():txt(["时间","车次","目的地","站台","车程"][i],x+v*cols[i],y+146.,18,MUTED,BOLD)
 var clock=[870,1101,1134,1270][posmod(g.air.clock_id,4)]+floori(s.board_time/120.)*2+2
 for i in count:
  var active=choice==i
  var k=s.SERVICES[i]
  var top=y+167.+i*line_h
  var yy=top+line_h*.5
  var tc=INK if active else PAPER
  var dep=posmod(clock+9*i+floori(i*.5)*5,1440)
  fill(x+38.,top,v-76.,line_h-2.,Color("d0ebe3" if active else ("133347" if i%2==0 else "0d2739")))
  if i==g.explore.wek_route:fill(x+38.,top,6.,line_h-2.,GOLD)
  txt("%02d:%02d"%[floori(dep/60.),dep%60],x+v*cols[0],yy,22,tc,BOLD)
  txt(k[0],x+v*cols[1],yy-9.,21,tc,BOLD)
  txt("动感号" if k[6]==0 else "复兴号",x+v*cols[1],yy+13.,15,INK if active else (Color("ffac69") if k[6]==0 else Color("ffa297")),BOLD)
  txt(k[1],x+v*cols[2],yy,24,tc,BOLD)
  txt(k[2],x+v*cols[2]+92.,yy,16,INK if active else MUTED,REG,0,v*.156)
  txt("%02d"%k[3],x+v*cols[3],yy,26,INK if active else GOLD,BOLD)
  txt(str(k[5])+" 秒",x+v*cols[4],yy,19,tc,BOLD)
  track(Rect2(x+38.,top,v-76.,line_h-2.),i,"book_service")
 txt("↑ ↓  选班次     回车  取票并步行去站台     Esc  取消",center.x,y+ht-44.,19,ICE,BOLD,1,v-72.)
 track(Rect2(x+30.,y+ht-76.,v-60.,71.),681,"back")
func open_stations():
 journey.open(self)


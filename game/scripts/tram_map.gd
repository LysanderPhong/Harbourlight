extends RefCounted
# Stop names form interchange groups. A directed leg always refers to the
# actual boarding and alighting indexes in its operating direction.
const COLORS=["097e70","d56220","bd3757","2168b1","7745a8","aa7917"]
const PAPER=Color("fff9eb")
const INK=Color("092d34")
const ICE=Color("93afac")
const GOLD=Color("ffcf75")
const MINT=Color("6ae1be")
const BUSY=Color("183f46")
const STATIONS=[
 ["堅尼地城總站","Kennedy Town"],
 ["山道","Hill Road"],
 ["石塘咀總站","Shek Tong Tsui"],
 ["上環（西港城）總站","Western Market"],
 ["畢打街","Pedder St"],
 ["金鐘港鐵站","Admiralty"],
 ["柯布連道","O’Brien Rd"],
 ["銅鑼灣總站","Causeway Bay"],
 ["跑馬地總站","Happy Valley"],
 ["維多利亞公園","Victoria Park"],
 ["北角總站","North Point"],
 ["康山","Kornhill"],
 ["筲箕灣總站","Shau Kei Wan"]]
var zoom_trip=false

var catalog=[]
var index={}
var order=[]
var lines=[]
var start=""
var finish=""
var focus=0
var origin_edit=false
var aboard=false
var lock_line=-1
var lock_at=0
var preview=[]
var note=""
var scale=.0
var margin=Vector2.ZERO
var filter=-1
var visible_stops=[]
var chosen_line=-1
func simple(s):
 return s.replace("總站","").replace("上環（西港城）","西港城")
func setup(d):
 if not catalog.is_empty():return
 lines=d.lines
 var keys={}
 for r in lines.size():
  var line=lines[r]
  for i in line.stops.size():
   var stop=line.stops[i]
   var id=stop[0]
   if not keys.has(id):
    keys[id]=d.TRACK.at(line,stop[3]).x
    catalog.append(id)
    index[id]=[]
   index[id].append([r,i])
 catalog.sort_custom(func(a,b):return keys[a]<keys[b])
 filter=-1
 refresh()

func refresh():
 visible_stops.clear()
 for name in catalog:
  if filter>=0 and not index[name].any(func(v):return v[0]>>1==filter):continue
  visible_stops.append(name)
 focus=maxi(0,visible_stops.find(start if origin_edit else finish))

func route(source,target,first_service=-1,first_stop=0):
 if source==target or not index.has(source) or not index.has(target):return []
 var costs={source:.0}
 var paths={source:[]}
 var pending=[source]
 while not pending.is_empty():
  var node=pending[0]
  for key in pending:
   if costs[key]<costs[node]:node=key
  pending.erase(node)
  if node==target:return paths[node]
  for start0 in index[node]:
   var line_id=start0[0]
   var left=start0[1]
   if node==source and first_service>=0 and (line_id!=first_service or left!=first_stop):continue
   if not paths[node].is_empty() and paths[node].back()[0]==line_id:continue
   var stops=lines[line_id].stops
   for j in range(left+1,stops.size()):
    var to=stops[j][0]
    var cost=costs[node]+11.+(j-left)+.00038*(stops[j][3]-stops[left][3])
    if cost>=costs.get(to,INF):continue
    costs[to]=cost
    paths[to]=paths[node]+[[line_id,left,j]]
    if to not in pending:pending.append(to)
 return []

func show(d,g):
 setup(d)
 aboard=g.cars.driving
 lock_line=d.service if aboard else -1
 lock_at=d.origin
 start=lines[d.service].stops[d.origin][0]
 finish=lines[d.service].stops[d.target][0]
 if not d.remaining.is_empty():
  var leg=d.remaining.back()
  finish=lines[leg[0]].stops[leg[2]][0]
  if d.connect:
   var first=d.remaining.front()
   start=lines[first[0]].stops[first[1]][0]
 origin_edit=false
 zoom_trip=false
 filter=-1
 refresh()
 update()

func update():
 preview=route(start,finish,lock_line,lock_at)
 note=""
 if start==finish:note="请选择另一站"
 elif preview.is_empty():note="本车已到总站，请下车后再选站"
func select(name,clicked=false):
 if origin_edit:
  start=name
  if clicked:origin_edit=false
 else:finish=name
 refresh()
 update()

func apply(d,g):
 if origin_edit:
  origin_edit=false
  refresh()
  return
 if preview.is_empty():return
 var leg=preview[0]
 d.service=leg[0]
 d.origin=leg[1]
 d.target=leg[2]
 d.edit_start=false
 d.new_trip=not aboard
 d.remaining=preview.slice(1)
 d.connect=false
 d.confirm(g)
 note=d.panel_note
func key(d,g,k):
 match k:
  KEY_ESCAPE,KEY_U:g.close_panel()
  KEY_F:
   if aboard:g.close_panel();g.f_key()
  KEY_ENTER,KEY_KP_ENTER:apply(d,g)
  KEY_TAB:
   if not aboard:origin_edit=not origin_edit;refresh()
  KEY_X:
   if not aboard:
    var temp=start
    start=finish
    finish=temp
    refresh()
    update()
  KEY_LEFT,KEY_A,KEY_RIGHT,KEY_D:
   filter=posmod(filter+1+(1 if k in [KEY_RIGHT,KEY_D] else -1),7)-1
   refresh()
  KEY_UP,KEY_W,KEY_DOWN,KEY_S,KEY_PAGEUP,KEY_PAGEDOWN,KEY_HOME,KEY_END:
   var step=-1 if k in [KEY_UP,KEY_W] else 1 if k in [KEY_DOWN,KEY_S] else -9 if k==KEY_PAGEUP else 9 if k==KEY_PAGEDOWN else -999 if k==KEY_HOME else 999
   focus=clampi(focus+step,0,visible_stops.size()-1)
   select(visible_stops[focus])
  _:return
 g.sound.cue("click",-9.)
func click(d,g,i):
 if i==6201:zoom_trip=not zoom_trip
 elif i==6000:apply(d,g)
 elif i==6002:g.close_panel()
 elif i==6001:key(d,g,KEY_X)
 elif i==6003 or i==6004:
  origin_edit=i==6003 and not aboard
  filter=-1
  refresh()
 elif i>=6300 and i<6300+catalog.size():select(catalog[i-6300],true)
 elif i>=6100 and i<=6106:
  filter=-1 if i==6106 or filter==i-6100 else i-6100
  refresh()
 g.sound.cue("click",-9.)

func area(u,x,y,w,h,i):
 u.track(Rect2(margin+scale*Vector2(x,y),Vector2(w,h)*scale),i,"ding")
func button(u,x,y,w,h,i,txt,bg,fg,size=19):
 area(u,x,y,w,h,i)
 u.fill(x,y,w,h,bg)
 if u.hover==i:u.frame(x,y,w,h,MINT,3.)
 u.txt(txt,x+w*.5,y+h*.5,size,fg,u.BOLD,1,w-12.)
func draw(d,u):
 scale=minf(u.w/1580.,u.h/896.)
 margin=(Vector2(u.w,u.h)-Vector2(1580.,896.)*scale)*.5
 u.fill(0,0,u.w,u.h,Color("071f26f9"))
 u.draw_set_transform(margin,.0,Vector2.ONE*scale)
 u.fill(32,29,7,60,MINT)
 u.txt("港岛电车",58,48,32,PAPER,u.BOLD)
 u.txt("HONG KONG TRAMWAYS",60,81,15,MINT,u.BOLD)
 button(u,357,25,295,68,6003,("乘车中   " if aboard else "从   ")+simple(start),MINT if origin_edit else BUSY,INK if origin_edit else PAPER,21)
 button(u,663,25,71,68,6001,"→" if aboard else "⇄",BUSY,MINT,28)
 button(u,745,25,314,68,6004,"到   "+simple(finish),GOLD if not origin_edit else BUSY,INK if not origin_edit else PAPER,21)
 button(u,1445,25,103,68,6002,"返回",BUSY,PAPER)
 u.txt("Tab   切换起终点    X   对调" if not aboard else "F   下一站下车",1415,59,18,ICE,u.REG,2)
 draw_city(d,u)

 for j in 6:
  var r=lines[j*2].stops
  var x=32+(j%3)*359
  var y=577+floori(float(j)/3.)*48
  button(u,x,y,352,42,6100+j,"T"+str(j+1)+"     "+simple(r[0][0])+"  –  "+simple(r.back()[0]),Color(COLORS[j]) if filter==j else BUSY,PAPER,17)
  u.fill(x,y,8,42,Color(COLORS[j]))
 u.fill(1119,114,429,553,Color("10343b"))
 u.txt("选起点" if origin_edit else "选终点",1142,146,23,PAPER,u.BOLD)
 button(u,1354,126,175,42,6106,("全部 "+str(catalog.size())+" 站" if filter<0 else "T"+str(filter+1)+"    返回全部"),BUSY,MINT,17)
 var base=clampi(focus-5,0,maxi(0,visible_stops.size()-11))
 for i in range(base,mini(visible_stops.size(),base+11)):
  var name=visible_stops[i]
  var id=6300+catalog.find(name)
  var top=180.+(i-base)*43.
  var tint=MINT if origin_edit else GOLD
  var col=INK if focus==i else PAPER
  if i==focus or u.hover==id:u.fill(1130,top,392,41.,tint if i==focus else BUSY)
  area(u,1130,top,392,41,id)
  u.txt(simple(name),1144,top+20,19,col,u.BOLD,0,185.)
  if name in [start,finish]:u.txt("起点" if name==start else "终点",1508,top+20,17,col,u.BOLD,2)
  else:
   var seen=[]
   for pair in index[name]:
    var sid=pair[0]>>1
    if sid in seen:continue
    var x=1505-seen.size()*26
    u.cx(x,top+20,10.5,Color(COLORS[sid]))
    u.txt(str(sid+1),x,top+20,14,PAPER,u.BOLD,1)
    seen.append(sid)
 u.fill(1534,182+432.*base/maxi(1,visible_stops.size()-11),4,38,MINT)
 u.fill(32,686,1070,136,BUSY)
 var n=0
 for leg in preview:n+=leg[2]-leg[1]
 var heading="直达" if preview.size()==1 else "换乘 "+str(preview.size()-1)+" 次"
 u.txt(note if note!="" else heading+"    /    "+str(n)+" 站",55,714,22,MINT,u.BOLD)
 var width=1025./maxi(1,preview.size())
 for i in preview.size():
  var leg=preview[i]
  var index0=leg[0]>>1
  var r=lines[leg[0]].stops
  var x=55+width*i
  u.fill(x,742,56,54,Color(COLORS[index0]))
  u.txt("T"+str(index0+1),x+28,769,21,PAPER,u.BOLD,1)
  u.txt(("换乘  " if i>0 else "")+simple(r[leg[1]][0])+"  →  "+simple(r[leg[2]][0]),x+69,753,21,PAPER,u.BOLD,0,width-86)
  u.txt("往 "+simple(r[-1][0])+"    ·    "+str(leg[2]-leg[1])+" 站",x+69,785,17,ICE,u.REG,0,width-85)
 button(u,1119,686,429,136,6000,"下一步    Enter" if origin_edit else "确认换站    Enter" if aboard else "前往车站并乘车    Enter",MINT if preview.size()>0 else BUSY,INK if preview.size()>0 else ICE,24)
 u.txt("↑ ↓   或滚轮选站      ← →   筛选线路      Enter   确认      V   换视角      F   下车",37,858,18,ICE,u.REG)
 u.txt("HONG KONG ISLAND     /     TRAM",1547,858,17,ICE,u.BOLD,2)
 u.draw_set_transform(Vector2.ZERO,.0,Vector2.ONE)

func route_path(d,line,first=0,last=-1):
 var a=line.stops[first][3]
 var b=line.stops[last][3]
 var pts=PackedVector2Array([d.TRACK.at(line,a)])
 for j in range(line.s.bsearch(a),line.s.bsearch(b)):
  pts.append(line.p[j])
 pts.append(d.TRACK.at(line,b))
 return pts

func draw_city(d,u):
 var box=Rect2(32,114,1070,449)
 var mid=Vector2(840.,1510.)
 var factor=.088
 var focus_stops={}
 var paths=[]
 var bounds=Rect2()
 for leg in preview:
  var row=lines[leg[0]]
  var path=route_path(d,row,leg[1],leg[2])
  if paths.is_empty():bounds=Rect2(path[0],Vector2.ZERO)
  for pt in path:bounds=bounds.expand(pt)
  paths.append([path,leg[0]>>1])
  for j in [leg[1],leg[2]]:focus_stops[row.stops[j][0]]=d.TRACK.at(row,row.stops[j][3])
 if zoom_trip and not paths.is_empty():
  factor=clampf(minf(876./maxf(bounds.size.x,1.),261./maxf(bounds.size.y,1.)),.088,.86)
  mid=bounds.get_center()
 var t=Transform2D(.0,Vector2.ONE*factor,.0,box.get_center()-mid*factor+Vector2(0,10))
 var texels=u.g.city.plan.get_size()
 var size0=box.size/factor
 var src=Rect2((mid+u.MAP_OFFSET-size0*.5)*texels/u.MAP_SIZE,size0*texels/u.MAP_SIZE)
 u.draw_texture_rect_region(u.g.city.plan,box,src)
 u.draw_rect(box,Color("041f293e"))
 if not zoom_trip:
  for j in range(0,lines.size(),2):
   if filter>=0 and j>>1!=filter:continue
   var path=t*route_path(d,lines[j])
   u.draw_polyline(path,Color("062027"),7.,true)
   u.draw_polyline(path,Color("95c9bf") if filter<0 else Color(COLORS[j>>1]),3.8,true)
 for i in paths.size():
  var path=t*paths[i][0]
  u.draw_polyline(path,INK,12.,true)
  u.draw_polyline(path,PAPER,8.,true)
  u.draw_polyline(path,Color(COLORS[paths[i][1]]),5.4,true)
 var here=t*Vector2(u.g.player.position.x,u.g.player.position.z)
 if box.grow(-13.).has_point(here):
  u.cx(here.x,here.y,10.,Color("46b7ff60"))
  u.cx(here.x,here.y,6.,PAPER)
  u.cx(here.x,here.y,4.,Color("279ef1"))
 var labels=[]
 for name in focus_stops:labels.append(name)
 for q in STATIONS:
  if q[0] not in labels and q[0] in visible_stops:labels.append(q[0])
 var dots={}
 for name in catalog:
  var slot=index[name][0]
  var p=t*focus_stops.get(name,d.TRACK.at(lines[slot[0]],lines[slot[0]].stops[slot[1]][3]))
  if not box.grow(-11.).has_point(p) or (name not in visible_stops and name not in focus_stops):continue
  dots[name]=p
  var id=catalog.find(name)+6300
  var strong=id==u.hover or name in focus_stops
  var r=8. if strong else 4.7 if name in labels else 2.86
  var col=MINT if name==start else GOLD if name==finish else PAPER
  u.cx(p.x,p.y,r+1.8,INK)
  u.cx(p.x,p.y,r,col)
  if strong:u.cx(p.x,p.y,3.2,INK)
  area(u,p.x-7.,p.y-7.,14.,14.,id)
  if id==u.hover and name not in labels:labels.push_front(name)
 var used=[]
 var n=0
 for name in labels:
  if not dots.has(name):continue
  var p=dots[name]
  var text=simple(name)
  var active=name in focus_stops
  if active:text=("起  " if name==start else "终  " if name==finish else "换  ")+text
  var w=clampf(text.length()*18.+13.,68.,183.)
  var x=clampf(p.x-w*.5,39.,1095.-w)
  var y=.0
  for shift in [-46.,44.,-88.,86.,-123.,124.]:
   var attempt=p.y+shift*(1. if n%2==0 else -1.)
   var rect=Rect2(x-4.,attempt-18.,w+8.,36.)
   if rect.position.y<166. or rect.end.y>551.:continue
   if used.any(func(r):return r.intersects(rect)):continue
   y=attempt
   used.append(rect)
   break
  if y==.0:continue
  n+=1
  var tint=MINT if name==start else GOLD if name==finish else PAPER
  var anchor=clampf(p.x,x+8.,x+w-8.)
  u.line(p+Vector2(0,signf(y-p.y)*8.),Vector2(anchor,y),tint,1.36)
  u.fill(x,y-15.,w,30.,tint if active else Color("0b2834f5"))
  u.txt(text,x+w*.5,y,17,INK if active else PAPER,u.BOLD,1,w-5.)
  area(u,x,y-15,w,30,6300+catalog.find(name))
 u.fill(32,114,1070,48,Color("102e36ee"))
 u.txt("港岛电车    /    沿线车站",51,137,19,PAPER,u.BOLD)
 u.txt("●  当前位置       点击站点选站",896,137,16,ICE,u.REG,2)
 button(u,920,121,168,34,6201,"显示全线" if zoom_trip else "放大行程",BUSY,MINT,16)
 u.frame(32,114,1070,449,Color("537777"),1.)

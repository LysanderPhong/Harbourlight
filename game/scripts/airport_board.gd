extends RefCounted

const ROWS = 8
const GOLD = Color("#F5CD72")
const WHITE = Color("#F4F8FF")
const MUTED = Color("#A5BEDA")
const NAVY = Color("#06162F")
const BLUE = Color("#123765")
const Stands = preload("res://scripts/hkia_t1/stands.gd")
const LABELS = ["離港時間  Time", "航空公司  Airline", "目的地  Destination", "彩繪機  Liveries", "特殊機型  Fleet","啟德  Kai Tak"]
const LIVERIES = 3
const FLEET = 4
const BRANDS = {
 "CX":"#006B65", "UO":"#65389C", "HX":"#BD2941", "HB":"#176278",
 "BA":"#234A92", "JL":"#BC2639", "NH":"#1556AC", "SQ":"#284780",
 "EK":"#B92332", "QR":"#81234D", "TG":"#713D96", "KE":"#2673A5",
 "BR":"#087653", "CI":"#A33679", "CA":"#B52E39", "MU":"#27579A",
 "CZ":"#087C9C", "QF":"#C32A35", "LH":"#263F76", "UA":"#2355AF"
}

var _order: Array[int] = []
var _cursor: int = 0
var _mode: int = 0
var _zoom: float = 1.0
var _origin: Vector2 = Vector2.ZERO

func open(g,hall):
 _mode = 5 if hall.traveller()[6]=="KAI" else 0
 _sort_rows(hall.schedule,hall.flight_pick)
 g.open_panel("departures")

func _sort_rows(rows,selected):
 var fields = [0,5,3,0,0,0]
 var ranks: Array[String] = []
 _order.clear()
 for i in range(rows.size()):
  var r = rows[i]
  if (_mode==5 and r[6]!="KAI") or (_mode==LIVERIES and not Stands.is_painted(r)) or (_mode==FLEET and not Stands.scheme(r)):
   ranks.append("")
   continue
  ranks.append(str(r[fields[_mode]]) + "|" + str(r[0]) + "|" + str(r[1]))
  _order.append(i)
 _order.sort_custom(func(a,b):
  var cmp = ranks[a].naturalnocasecmp_to(ranks[b])
  return a < b if cmp == 0 else cmp < 0
 )
 _cursor = maxi(0,_order.find(selected))

func _page_start() -> int:
 return _cursor - _cursor % ROWS

func _move(amount:int):
 if not _order.is_empty():
  _cursor = clampi(_cursor + amount,0,_order.size()-1)

func key(g,k):
 match k:
  KEY_UP,KEY_W:
   _move(-1)
  KEY_DOWN,KEY_S:
   _move(1)
  KEY_LEFT,KEY_PAGEUP:
   click(g,3020)
  KEY_RIGHT,KEY_PAGEDOWN:
   click(g,3021)
  KEY_TAB:
   click(g,3010 + (_mode + 1) % LABELS.size())
  KEY_ENTER,KEY_KP_ENTER:
   click(g,3022)
  KEY_ESCAPE:
   click(g,3023)

func click(g,n:int):
 if n == 3023:
  g.close_panel()
  return
 var hall = g.explore.interior
 if n >= 3010 and n < 3010 + LABELS.size():
  _mode = n - 3010
  _sort_rows(hall.schedule,hall.flight_pick if _order.is_empty() else _order[_cursor])
  return
 if _order.is_empty():
  return
 if n >= 3000 and n < 3000 + ROWS:
  var pos = _page_start() + n - 3000
  if pos < _order.size():
   _cursor = pos
 elif n == 3020 and _page_start() > 0:
  _move(-ROWS)
 elif n == 3021 and _page_start() + ROWS < _order.size():
  _move(ROWS)
 elif n == 3022:
  var idx = _order[_cursor]
  var r = hall.schedule[idx]
  var msg = "已選擇 %s    F3 本班機登機口    ·    %s %s 區可選值機" % [r[1]+"  "+hall.stands.aircraft_label(r),r[9],r[7]]
  hall.choose(idx)
  g.close_panel()
  g.notice(msg,4.)

func _hit(u,x,y,w,h,n):
 u.track(Rect2(_origin + Vector2(x,y) * _zoom,Vector2(w,h) * _zoom),n,"departures")

func _button(u,x,y,w,h,n,label,active=false,enabled=true):
 if enabled:
  _hit(u,x,y,w,h,n)
 var bg = Color("#23558B") if u.hover == n and enabled else BLUE
 u.fill(x,y,w,h,GOLD if active else bg if enabled else Color("#102743"))
 var ink = NAVY if active else WHITE if enabled else Color("#587391")
 u.txt(label,x+15,y+h*0.5,18,ink,u.BOLD,0,w-26)

func _draw_row(u,r,i,pos):
 var y = 224 + i * 60
 var n = 3000 + i
 _hit(u,56,y,1488,59,n)
 var chosen = pos == _cursor
 var bg = Color("#0B2447") if i % 2 == 0 else Color("#0D2A50")
 if u.hover == n:
  bg = Color("#194575")
 u.fill(56,y,1488,59,Color("#125C9D") if chosen else bg)
 if chosen:
  u.fill(56,y,6,59,GOLD)
 var code = str(r[1]).strip_edges().left(2).to_upper()
 var secondary = Color("#D9EBFF") if chosen else MUTED
 u.txt(str(r[0]),78,y+30,27,GOLD,u.BOLD,0,112)
 u.fill(201,y+13,54,34,Color(BRANDS.get(code,"#315C87")))
 u.txt(code,211,y+30,19,WHITE,u.BOLD,0,42)
 u.txt(str(r[1]),270,y+30,22,WHITE,u.BOLD,0,120)
 var airline = str(r[5])
 u.txt(airline,400,y+19,19 if airline.length() < 29 else 16,WHITE,u.BOLD,0,316)
 u.txt(u.g.explore.interior.stands.aircraft_label(r),400,y+43,16,secondary,u.REG,0,316)
 u.txt(str(r[8]),735,y+30,21,GOLD,u.BOLD,0,62)
 u.txt(str(r[2]),808,y+18,21,WHITE,u.BOLD,0,250)
 u.txt(str(r[3]),808,y+43,16,secondary,u.REG,0,250)
 u.txt(str(r[9]),1080,y+30,23,WHITE,u.BOLD,0,135)
 u.txt(str(r[7]),1240,y+30,25,GOLD,u.BOLD,0,125)
 u.txt(str(r[4]),1400,y+30,23,WHITE,u.BOLD,0,128)

func draw(u):
 var rows = u.g.explore.interior.schedule
 var total = _order.size()
 var first = _page_start()
 _zoom = minf(u.w / 1600.0,u.h / 900.0)
 _origin = (u.size - Vector2(1600,900) * _zoom) * 0.5
 u.fill(0,0,u.w,u.h,Color("#030C1D"))
 u.draw_set_transform(_origin,0.0,Vector2.ONE * _zoom)
 u.fill(0,0,1600,900,NAVY)
 u.fill(0,0,1600,100,Color("#0A2347"))
 u.draw_colored_polygon(PackedVector2Array([Vector2(60,65),Vector2(82,51),Vector2(65,35),Vector2(73,32),Vector2(99,43),Vector2(119,33),Vector2(129,34),Vector2(126,41),Vector2(105,54),Vector2(101,78),Vector2(94,81),Vector2(90,60),Vector2(67,70)]),WHITE)
 u.fill(58,84,73,3,GOLD)
 u.txt("離港航班",151,52,42,WHITE,u.BOLD,0,185)
 u.txt("Departures",350,54,39,WHITE,u.BOLD,0,350)
 u.txt("選擇航班  Select a flight",1110,54,22,MUTED,u.REG,0,278)
 u.txt("T1 / T2",1410,53,27,GOLD,u.BOLD,0,130)
 u.fill(56,100,1488,3,GOLD)
 for j in range(LABELS.size()):
  _button(u,56+j*180,116,174,46,3010+j,LABELS[j],_mode == j)
 u.txt("Tab  切換分類",1150,139,18,MUTED,u.REG,0,175)
 u.txt("%d 班航班  Flights" % total,1340,139,18,WHITE,u.BOLD,0,200)
 u.fill(56,176,1488,46,Color("#173E6B"))
 var heads = ["時間  Time","航班  Flight","航空公司 / 機型  Airline / Aircraft","目的地  Destination","航站樓  Terminal","櫃台  Check-in","登機閘  Gate"]
 var xs = [78,201,400,735,1080,1240,1400,1544]
 for j in range(heads.size()):
  u.txt(heads[j],xs[j],199,17,WHITE,u.BOLD,0,xs[j+1]-10)
 u.fill(56,222,1488,2,GOLD)
 for i in range(ROWS):
  var pos = first + i
  if pos < total:
   _draw_row(u,rows[_order[pos]],i,pos)
  else:
   u.fill(56,224+i*60,1488,59,Color("#0B2140"))
 if total == 0:
  u.txt("暫無航班  No flights available",610,460,24,MUTED,u.REG,0,500)
 _button(u,56,718,170,44,3020,"上一頁  Prev",false,first > 0)
 var page = floori(float(first)/ROWS)+1 if total > 0 else 0
 u.txt("%02d  /  %02d" % [page,ceili(float(total)/ROWS)],256,740,21,WHITE,u.BOLD,0,145)
 _button(u,414,718,170,44,3021,"下一頁  Next",false,first+ROWS < total)
 u.txt("↑ ↓  /  W S    選擇航班  Select flight",650,740,18,MUTED,u.REG,0,397)
 u.txt("← →  /  PgUp PgDn    翻頁  Change page",1080,740,18,MUTED,u.REG,0,458)
 u.fill(56,778,1488,2,GOLD)
 _button(u,56,803,363,66,3022,"Enter   確認選擇航班  Confirm flight",total > 0,total > 0)
 _button(u,433,803,180,66,3023,"Esc   返回  Back")
 if total > 0:
  var r = rows[_order[_cursor]]
  u.txt("F3 前往登機閘    ·    可選值機  %s 航站樓 %s 區" % [r[9],r[7]],640,821,19,WHITE,u.BOLD,0,586)
  u.txt("F3 for gate    ·    Optional check-in at %s in %s" % [r[7],r[9]],640,851,17,MUTED,u.REG,0,586)
 u.fill(1240,806,1,60,Color("#365679"))
 u.txt("離線樣本    18 DEC 2026",1270,821,19,GOLD,u.BOLD,0,270)
 u.txt("Offline sample flights",1270,851,17,MUTED,u.REG,0,270)
 u.draw_set_transform(Vector2.ZERO,0.0,Vector2.ONE)

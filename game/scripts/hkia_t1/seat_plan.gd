extends RefCounted
# Preview only. Uses the actual row batches and clear window reveals, not
# a second seat layout. The flight and camera continue while browsing.
const INK=Color("092332")
const PALE=Color("eff7f5")
const ICE=Color("83dfda")
const GOLD=Color("ffd181")
var active=false
var row=0
var col=0

func key(view,tr,k):
 if tr.g.hide_hud:active=false
 if k==KEY_TAB and not tr.g.hide_hud and view.seated:
  active=not active
  row=view.row
  col=view.column
  return true
 if not active:return false
 if k in [KEY_ENTER,KEY_KP_ENTER]:
  active=false
  view.select_seat(row,col)
  tr.g.notice("已入座    "+view.label,1.6)
  return true
 if k==KEY_F:
  # Cycle rows on the chosen side. Window seats beside doors and closed
  # blinds remain selectable by hand but are not advertised as open views.
  var right=view.rows[row].p[col].x>0.
  var start=1 if col==0 or col==view.rows[row].p.size()-1 else 0
  for i in view.rows.size():
   var target=(row+i+start)%view.rows.size()
   if view.rows[target].window.is_finite():
    row=target
    col=view.rows[row].p.size()-1 if right else 0
    break
  return true
 if k in [KEY_UP,KEY_W,KEY_DOWN,KEY_S,KEY_PAGEUP,KEY_PAGEDOWN,KEY_LEFT,KEY_A,KEY_RIGHT,KEY_D]:
  var step=5 if k in [KEY_PAGEUP,KEY_PAGEDOWN] else 1
  var dr=int(k in [KEY_DOWN,KEY_S,KEY_PAGEDOWN])-int(k in [KEY_UP,KEY_W,KEY_PAGEUP])
  var dc=int(k in [KEY_RIGHT,KEY_D])-int(k in [KEY_LEFT,KEY_A])
  var next=clampi(row+step*dr,0,view.rows.size()-1)
  col=view.next_column(row,col,next,dc)
  row=next
  return true
 if k in [KEY_R,KEY_C,KEY_E,KEY_V,KEY_Q,KEY_SPACE,KEY_N]:active=false
 return false

func caption(panel,font,at,text,size,color):
 panel.draw_string(font,at,text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func draw(panel,regular,bold,view):
 var scale0=minf(1.55,minf(panel.size.x*.46/474.,panel.size.y*.52/339.))
 if scale0<=0.:return
 panel.draw_set_transform(Vector2(minf(54.,panel.size.x*.04),minf(100.,panel.size.y*.14)),.0,Vector2.ONE*scale0)
 panel.draw_rect(Rect2(0,0,474,339),Color("071e2cf8"))
 panel.draw_rect(Rect2(0,0,4,339),GOLD)
 var dest=view.rows[row]
 var window=col==0 or col==dest.p.size()-1
 var info="公务舱" if dest.premium else "经济舱"
 if window:info+="   ·   "+("窗景" if dest.window.is_finite() else "无直视窗景")
 caption(panel,bold,Vector2(23,35),"%02d%s"%[row+1,dest.letters[col]],25,GOLD)
 caption(panel,bold,Vector2(88,33),info,17,PALE)
 caption(panel,regular,Vector2(335,33),view.cabin.TYPES[view.cabin.model],16,ICE)
 var top=clampi(row-2,0,maxi(0,view.rows.size()-5))
 for r in range(top,mini(top+5,view.rows.size())):
  var line=view.rows[r]
  var y=73.+float(r-top)*34.
  if r==row:panel.draw_rect(Rect2(16,y-16,442,32),Color("183c4d"))
  caption(panel,bold,Vector2(20,y+6),("↑" if line.p[0].y>1. else "")+"%02d"%(r+1),16,GOLD if r==row else PALE)
  var spread=70. if view.cabin.is_widebody() else 112.
  for c in line.p.size():
   var x=252.+spread*line.p[c].x
   var current=r==view.row and c==view.column
   var cursor=r==row and c==col
   var color=GOLD if cursor else (ICE if current else Color("395564"))
   var box=Rect2(x-13.,y-12.,26.,24.)
   panel.draw_rect(box,color)
   panel.draw_rect(Rect2(x-10,y+9,20,2),INK)
   caption(panel,bold,Vector2(x-5.5,y+5),line.letters[c],15,INK if current or cursor else PALE)
   if line.window.is_finite() and (c==0 or c==line.p.size()-1):
    panel.draw_rect(Rect2(62 if c==0 else 441,y-8,3,16),ICE)
 panel.draw_rect(Rect2(463,57,3,170),Color("385362"))
 panel.draw_rect(Rect2(463,57+170.*top/view.rows.size(),3,850./view.rows.size()),ICE)
 caption(panel,regular,Vector2(24,253),"当前 "+view.label,15,ICE)
 caption(panel,regular,Vector2(240,253),"两侧亮条表示有直视窗景",15,ICE)
 panel.draw_rect(Rect2(23,267,428,1),Color("36505b"))
 caption(panel,regular,Vector2(24,293),"方向键 选座      PgUp / PgDn 翻页      F 下一处窗景",16,PALE)
 caption(panel,bold,Vector2(24,321),"Enter 确认换座      Tab 取消",16,GOLD)
 panel.draw_set_transform(Vector2.ZERO,.0,Vector2.ONE)

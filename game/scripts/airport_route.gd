extends RefCounted

const BG = Color("#071D38")
const PANEL = Color("#0B294B")
const GOLD = Color("#FFDA36")
const WHITE = Color("#F5F8FF")
const SOFT = Color("#ABC4DD")
const MUTED = Color("#587592")
const INK = Color("#09213D")
const HERE=Color("65e5ce")
const PLACES=["海天中转大楼","二号客运大楼","T1 东大堂","T1 西大堂","中场客运廊","T2 卫星廊"]
const LINKS=["仅开放月台","值机 · 301–304 · 抵港","1–36 · 511–525","40–71 号登机口","201–230 号登机口","305–352 号登机口"]

func planner(u,t):
 var a=t.apm
 var z=minf(u.w/1600.,u.h/900.)
 var off=(u.size-Vector2(1600,900)*z)*.5
 var d=u.hover-4200 if u.hover>=4200 and u.hover<4206 else a.cursor
 var s=a.station
 var dir=signi(d-s)
 var door=a.at_door(t)
 var destination=t.goal_station()
 u.fill(0,0,u.w,u.h,Color("020d19cb"))
 u.draw_set_transform(off,0.,Vector2.ONE*z)
 u.fill(64,130,1472,640,BG)
 u.fill(64,130,1472,7,GOLD)
 u.txt("APM",114,201,40,GOLD,u.BOLD)
 u.txt("选择下车站",246,201,36,WHITE,u.BOLD)
 u.txt(t.traveller()[1]+"   ·   "+t.traveller()[4]+" 号口    "+PLACES[destination]+"下车",500,203,23,GOLD,u.BOLD)
 u.txt("Esc    返回",1475,202,22,GOLD if u.hover==4299 else WHITE,u.BOLD,2)
 u.track(Rect2(off+Vector2(1320,166)*z,Vector2(171,72)*z),4299,"apm_map")
 u.fill(114,258,1372,1,MUTED)
 u.txt("本站",115,308,23,HERE,u.BOLD)
 u.txt(PLACES[s],200,307,28,WHITE,u.BOLD)
 u.txt("→",454,307,30,GOLD,u.BOLD)
 u.txt(PLACES[d],535,307,28,GOLD,u.BOLD)
 u.txt("%d 站    ·    中途无需换车    ·    到站自动下车"%absi(d-s),1485,307,23,WHITE,u.REG,2)
 var origin=210.
 var step=236.
 u.fill(origin,398,step*5,8,MUTED)
 u.fill(origin+mini(s,d)*step,398,absi(s-d)*step,8,GOLD)
 for j in range(mini(s,d),maxi(s,d)):
  var mid=Vector2(origin+(j+.5)*step,402.)
  for side in [-1.,1.]:u.line(mid+Vector2(-dir*7.,side*10.),mid+Vector2(dir*5.,0.),GOLD,5.)
 for i in 6:
  var x=origin+i*step
  var c=HERE if i==s else GOLD if i==d else SOFT
  u.cx(x,402,17,c)
  u.cx(x,402,10,BG)
  if i==s or i==d:u.cx(x,402,6,c)
  var legend="本站" if i==s else "下车" if i==d else ""
  if i==destination:
   legend+=("  ·  " if legend!="" else "")+str(t.traveller()[4])+" 号口"
   u.frame(x-109,443,218,168,GOLD,2.)
  u.txt(legend,x,365,20,GOLD if i==destination else c,u.BOLD,1)
  var tint=INK if i==d else c
  u.fill(x-109,443,218,168,GOLD if i==d else PANEL)
  if i==s:u.frame(x-109,443,218,168,HERE,2.)
  else:u.track(Rect2(off+Vector2(x-109,353)*z,Vector2(218,259)*z),4200+i,"apm_map")
  u.txt(PLACES[i],x,480,26,INK if i==d else WHITE,u.BOLD,1,211.)
  u.txt(a.EN[i],x,516,17,tint,u.REG,1,211.)
  u.txt(LINKS[i],x,565,19,tint,u.REG,1,211.)
 u.txt("鼠标选站    /    ← →  选择    Enter  确认",115,690,22,SOFT,u.REG)
 u.txt("点击目的地，立即上车" if door else "选好站后，走到车门前按 E 上车",1485,690,25,GOLD,u.BOLD,2)
 u.draw_set_transform(Vector2.ZERO,0.,Vector2.ONE)

func draw(u,t):
 var a=t.apm
 var s=a.station
 var ride=a.on_board
 var d=a.next if ride and a.request_exit else a.dest
 var x0=u.center.x-460.
 var show=ride or a.selected
 var pos=float(s)
 if ride:
  pos=0.
  for i in 5:pos+=clampf(inverse_lerp(a.X[i],a.X[i+1],a.x),0.,1.)
 var stop=ride and a.phase in ["open","stop","exit"]
 var title="本站  "+PLACES[s] if not ride else ("到站  " if stop else "下一站  ")+PLACES[a.next]
 u.fill(x0-125.,24.,1170.,132.,BG)
 u.fill(x0-125.,24.,1170.,4.,GOLD)
 u.txt("APM",x0-92.,56.,23,GOLD,u.BOLD)
 u.txt(title,x0+6.,56.,22,WHITE,u.BOLD)
 u.txt("下车站    "+PLACES[d] if show else "M   打开线路图选站",x0+1009.,56.,22,GOLD,u.BOLD,2)
 u.fill(x0,93.,920.,5.,MUTED)
 if show:u.fill(x0+184.*minf(pos,d),93.,184.*absf(pos-d),5.,GOLD)
 for i in 6:
  var x=x0+i*184.
  var c=GOLD if show and i==d else HERE if absf(pos-i)<.001 else SOFT
  u.cx(x,95.,9.,c)
  u.cx(x,95.,4.,BG)
  u.txt(PLACES[i],x,128.,19,c,u.BOLD,1,216.)
 u.cx(x0+184.*pos,95.,7.,HERE)

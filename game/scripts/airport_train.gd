extends RefCounted
# Distances in metres, time in seconds. The West Hall to Midfield span is an estimate.
const X=[-1180.,-430.,0.,750.,1750.,2800.]
const CN=["海天中轉大樓","二號客運大樓","一號客運大樓東大堂","一號客運大樓西大堂","T1 中場客運廊","T2 衛星廊"]
const EN=["SkyPier Terminal","Terminal 2","T1 East Hall","T1 West Hall","T1 Midfield Concourse","T2 Satellite"]
const RETURN=[Vector2.ZERO,Vector2(-291.,-2.),Vector2(150.,-1.8),Vector2(628.,-2.),Vector2(1750.,-2.),Vector2(2800.,-2.)]
const FLOOR=-43.
const SPEED=60./3.6
const RAMP=11.
var model
var active=false
var station=2
var dest=3
var next=2
var on_board=false
var phase="platform"
var elapsed=.0
var x=.0
var speed=.0
var doors=1.
var was_first=false
var skip=false
var request_exit=false
var ride_offset=3.
var cabin_z=.0
var selected=false
var cursor=0
const SHORT=["海天","T2","T1 东大堂","T1 西大堂","中场","T2 卫星廊"]
const HOTKEYS=[2,1,3,4,0,5]
func planner(t):
 if not active or on_board:return
 cursor=dest
 t.g.open_panel("apm_map")
func choose(t,i):
 if i==station or i<0 or i>=X.size():return
 t.g.close_panel()
 select_stop(t,i)
 if at_door(t):interact(t)
func map_key(t,k):
 if k in [KEY_ESCAPE,KEY_M,KEY_F]:
  t.g.close_panel()
 elif k in [KEY_LEFT,KEY_A,KEY_RIGHT,KEY_D]:
  var step=-1 if k in [KEY_LEFT,KEY_A] else 1
  cursor=posmod(cursor+step,X.size())
  if cursor==station:cursor=posmod(cursor+step,X.size())
  t.g.hud.hover=-1
 elif k in [KEY_ENTER,KEY_KP_ENTER,KEY_E,KEY_SPACE]:choose(t,cursor)
 elif k>=KEY_1 and k<=KEY_6:choose(t,HOTKEYS[k-KEY_1])
func at_door(t):
 var q=t.local()
 var axis=clampf(roundf((q.x-x-3.)/6.)*6.+3.,-21.,21.)
 return absf(q.x-x-axis)<=1.72 and q.z<=t.MID+4.85

func enter(t,i:int,goal:int):
 if not model:
  model=preload("res://scripts/apm_scenery.gd").new()
  t.add_child(model)
  model.position=Vector3(0,FLOOR,t.MID)
  model.build(X,CN,EN)
 selected=goal==5 and i!=5
 request_exit=false
 active=true
 station=i
 dest=goal if i!=goal else (2 if i!=2 else 3)
 phase="platform"
 model.visible=true
 x=X[i]
 doors=1.
 model.pose(x,doors)
 t.land(Vector2(x+3.,6.67),FLOOR,.115)
 t.detail="L1    "+CN[i]
 model.service(CN[station],CN[dest],CN[dest],false,"platform",dest>station)

func clamp_platform(t):
 var q=t.local()
 q.x=clampf(q.x,x-30.25,x+30.25)
 var behind=absf(absf(q.x-x)-12.)<2.58 or absf(absf(q.x-x)-24.)<2.58
 q.z=clampf(q.z,t.MID+2.08,t.MID+(8.61 if behind else 9.08))
 t.g.player.position=t.e.ORIGIN+q
func fit(t,q):
 q.y=clampf(q.y,FLOOR+.18,FLOOR+(2.12 if on_board else 3.65))
 if on_board:
  q.x=clampf(q.x,x-23.,x+23.)
  q.z=clampf(q.z,t.MID-1.2,t.MID+1.2)
 else:
  q.x=clampf(q.x,x-30.7,x+30.7)
  q.z=clampf(q.z,t.MID+1.86,t.MID+9.19)
 return q

func near_lift(t):
 var q=t.local()
 return station!=0 and absf(q.x-x)<2.21 and q.z>t.MID+6.37

func label(t):
 if on_board:return "取消提前下车" if request_exit else "提前下车"
 if near_lift(t):return "升降机    ↑    "+SHORT[station]
 if not selected:return "选站乘车"
 return "上车去 "+SHORT[dest] if at_door(t) else "查看线路图"
func hint(t):
 if on_board:return "空格 直达原选站    ·    E 取消提前下车" if request_exit else "空格 直达所选站    ·    全程无需换车"
 if station==1 and near_lift(t):return "E 离港大堂    ·    F 抵港层    ·    M 选站"
 if near_lift(t):return "E 离开月台    ·    M 选站"
 return "M 选站    ·    E 上车，到站自动下车" if selected else "M 打开线路图    ·    站在车门前选站即可上车"
func select_stop(t,i):
 if i==station:
  t.g.notice("已在"+SHORT[i]+"月台")
  return
 selected=true
 dest=i
 model.service(CN[station],CN[dest],CN[dest],false,"platform",dest>station)
 if not at_door(t):t.g.notice("已选 "+SHORT[dest]+"    ·    走到车门前按 E")
func use(t):
 if active and not on_board and station==1 and near_lift(t):
  reset(t)
  t.land(Vector2(-284.,-3.52),t.h+t.LOWER,PI*.5)
  t.g.notice("二号客运大楼    抵港规划演示    ·    前往入境检查")
  return
 if on_board:
  request_exit=not request_exit
  return
 planner(t)

func interact(t):
 if on_board:
  use(t)
  return
 if near_lift(t):
  leave(t)
  return
 var q=t.local()
 var axis=clampf(roundf((q.x-x-3.)/6.)*6.+3.,-21.,21.)
 if not selected or not at_door(t):
  planner(t)
  return
 ride_offset=axis
 cabin_z=.0
 was_first=t.g.first
 t.g.armed=false
 t.g.weapon_time=.0
 t.g.first=true
 request_exit=false
 on_board=true
 t.g.release_controls()
 t.g.motion=Vector3.ZERO
 t.g.jump_buffer=0.
 t.g.fall=0.
 t.g.grounded=true
 t.g.yaw=PI
 t.g.pitch=-.048
 t.g.camera_reset=true
 t.g.sound.cue("chime")
 set_phase("board")
 next=station+signi(dest-station)

func leave(t):
 if on_board or station==0:return
 model.visible=false
 active=false
 t.land(RETURN[station],t.h,-PI*.5)
 t.g.notice(CN[station]+"   /   "+EN[station])
func reset(t):
 if on_board:t.g.first=was_first
 on_board=false
 active=false
 if is_instance_valid(model):model.visible=false

func set_phase(s):
 phase=s
 elapsed=0.
 speed=.0
 skip=false
func ride_time():
 return absf(X[next]-X[station])/SPEED+RAMP
func tick(t,dt:float):
 model.service(CN[station],CN[dest],CN[next if on_board else dest],on_board,phase,dest>station)
 if not on_board:
  clamp_platform(t)
  t.detail="L1    "+CN[station]
  return
 elapsed+=dt
 var z=.0
 if skip and phase!="exit":
  next=dest
  request_exit=false
  set_phase("open")
  x=X[next]
  doors=.0
  t.g.camera_reset=true
  t.g.fade_in(.25)
 match phase:
  "board":
   z=2.86*(1.-smoothstep(.0,1.14,elapsed))
   if elapsed>=1.14:set_phase("close")
  "close":
   doors=1.-smoothstep(.2,1.74,elapsed)
   if elapsed>2.1:set_phase("run")
  "run":
   var duration=ride_time()
   var d=absf(X[next]-X[station])
   var u=minf(duration,elapsed)
   var rem=duration-u
   speed=SPEED*minf(1.,minf(u,rem)/RAMP)
   var pos=SPEED*(u-RAMP*.5)
   if u<RAMP:pos=SPEED*u*u/(2.*RAMP)
   elif rem<RAMP:pos=d-SPEED*rem*rem/(2.*RAMP)
   x=X[station]+signf(X[next]-X[station])*pos
   if elapsed>=duration:
    x=X[next]
    set_phase("open")
    t.g.sound.cue("chime")
  "open":
   doors=smoothstep(.15,1.68,elapsed)
   if elapsed>1.72:set_phase("stop")
  "stop":
   if request_exit or next==dest:set_phase("exit")
   elif elapsed>6.:
    station=next
    next=station+signi(dest-station)
    t.g.sound.cue("chime")
    set_phase("close")
  "exit":
   z=.0
   if elapsed>=1.86:
    station=next
    selected=false
    request_exit=false
    dest=2 if station!=2 else 3
    t.g.first=was_first
    on_board=false
    set_phase("platform")
    t.land(Vector2(x+ride_offset,3.62),FLOOR,PI)
    t.g.notice(CN[station]+"   ·   月台中央后方乘升降机" if station!=0 else "海天中转大楼   ·   码头暂未开放，F 选择回程",4.)
 if on_board and phase in ["close","run","open","stop"]:
  var input=Vector3(t.g.down(KEY_D)-t.g.down(KEY_A),0,t.g.down(KEY_S)-t.g.down(KEY_W)).limit_length(1.)
  var step=Basis(Vector3.UP,t.g.yaw)*input*dt*1.39
  ride_offset=clampf(ride_offset+step.x,-22.,22.)
  cabin_z=clampf(cabin_z+step.z,-.48,.48)
  z=cabin_z
 if phase=="exit":
  var aligned=clampf(roundf((ride_offset-3.)/6.)*6.+3.,-21.,21.)
  ride_offset=move_toward(ride_offset,aligned,dt*4.7)
  z=lerpf(cabin_z,3.62,smoothstep(.656,1.86,elapsed))
 model.pose(x,doors)
 if on_board:
  t.g.player.position=t.e.ORIGIN+Vector3(x+ride_offset,FLOOR+.033,t.MID+z)
  t.detail="L1    捷运    %02d km/h    %s"%[roundi(speed*3.6),CN[next]]

func guide(t):
 if on_board:return []
 if not selected:return []
 var axis=clampf(roundf((t.local().x-x-3.)/6.)*6.+3.,-21.,21.)
 return ["前往    "+SHORT[dest],"车门前按 E 上车",Vector2(x+axis,3.42)-t.xy()]

extends RefCounted

# These adjustments belong to the camera session. They do not change the
# chosen time, weather or saved lighting preset. Presets can still be compared
# at the same exposure, and Backspace always restores the art-directed image.
const WORDS=["曝光补偿","冷暖偏移","海雾浓度","光束强度"]
const LIMIT_LOW=[-6,-8,-8,-10]
const LIMIT_HIGH=[6,8,10,10]
var values=[0,0,0,0]
var shown=false
var choice=0
var tracking=false
var start:Transform3D
var angles:Vector3
var elapsed=.0

func available(g,i:int)->bool:
 if i<=1:return true
 if g.air.indoors or g.air.clock_id!=1:return false
 return i==2 or g.quality>=1

func apply(g):
 var a=g.air
 a.compensation=float(values[0])/6.
 a.expose()
 g.vignette.material.set_shader_parameter("balance",float(values[1])*.125)
 var sky=a.vapour
 sky.haze_scale=1.+float(values[2])*.1
 sky.beam_scale=1.+float(values[3])*.1
 sky.calibrate(a)

# Keep the saved outdoor look separate from temporary F3 camera trims.
# Neutral exposure is restored in buildings and other times of day.
const LATE_SUN=[-1,3,1,1]
const NORMAL=[0,0,0,0]
var golden=false
var applied=false
var tweaked=false

func in_sun(g)->bool:
 return golden and g.air.clock_id==1 and not g.air.indoors

func follow_time(g):
 if not tweaked and applied!=in_sun(g):defaults(g)

func defaults(g):
 tweaked=false
 applied=in_sun(g)
 values=(LATE_SUN if applied else NORMAL).duplicate()
 apply(g)

func warm_key(g):
 var a=g.air
 if a.indoors:
  g.notice("走到室外后按 F4 看维港暖阳")
  return
 var disable=in_sun(g) and a.vapour.mist==2 and a.weather==0
 golden=not disable
 a.vapour.mist=2 if golden else 1
 if a.weather!=0:a.set_weather(0)
 if a.clock_id!=1:g.change_time(1,false)
 else:
  a.vapour.switch(a)
  g.sound.cue("click",-4.)
 defaults(g)
 var tips="维港暖阳   ·   18:21   ·   雨后" if golden else "已还原夕阳微雾"
 if golden and g.quality==0:tips+="   ·   按 L 切换至均衡画质可见光束"
 g.notice(tips,2.28)

func clear(g):
 if tweaked or applied!=in_sun(g) or values!=(LATE_SUN if in_sun(g) else NORMAL):defaults(g)
 shown=false
 choice=0
 tracking=false
 elapsed=.0


func key(g,k:int,echo:bool)->bool:
 if k==KEY_F3:
  if not echo:
   shown=not shown or g.hide_hud
   if shown:g.hide_hud=false
   g.msg_time=.0
  return true
 if not shown or g.hide_hud:return false
 match k:
  KEY_ESCAPE:
   if not echo:shown=false
  KEY_BACKSPACE:
   if not echo:defaults(g)
  KEY_UP,KEY_DOWN:
   choice=posmod(choice+(1 if k==KEY_DOWN else -1),4)
  KEY_LEFT,KEY_RIGHT:
   if available(g,choice):
    var next=clampi(values[choice]+(1 if k==KEY_RIGHT else -1),LIMIT_LOW[choice],LIMIT_HIGH[choice])
    if next!=values[choice]:
     tweaked=true
     values[choice]=next
     apply(g)
  _:
   return false
 return true

func caption(i:int)->String:
 if i==0:return ("+" if values[i]>0 else "")+("%.2f EV"%(float(values[0])/6.))
 if i==1:
  if values[i]==0:return "原色"
  return ("暖 " if values[i]>0 else "冷 ")+str(absi(values[i]))
 return str(100+values[i]*10)+"%"

func render(h):
 var x=94.
 var w=447.
 var y=h.h-503.
 h.fill(x,y,w,341.,Color("08141bee"))
 h.fill(x,y,w,2.,h.GOLD)
 h.txt("光影微调   ·   暖阳" if in_sun(h.g) else "光影微调",x+24.,y+37.,26,h.PAPER,h.BOLD)
 h.txt("F3   /   收起",x+w-23.,y+37.,17,h.ICE,h.BOLD,2)
 for i in 4:
  var on=choice==i
  var can=available(h.g,i)
  var c=h.GOLD if on else h.PAPER if can else Color("9aacb6")
  var cy=y+93.+i*48.
  if on:
   h.fill(x+13.,cy-20.,w-26.,40.,Color("ffffff13"))
   h.fill(x,cy-20.,4.,40.,h.GOLD)
  h.txt(WORDS[i],x+24.,cy,21,c,h.BOLD)
  h.txt(caption(i) if can else "—",x+w-25.,cy,19,c,h.BOLD,2)
  var ax=x+142.
  var aw=166.
  var t=inverse_lerp(float(LIMIT_LOW[i]),float(LIMIT_HIGH[i]),float(values[i]))
  var centre=aw*inverse_lerp(float(LIMIT_LOW[i]),float(LIMIT_HIGH[i]),0.)
  h.fill(ax,cy-1.,aw,2.,Color("52616c"))
  if can:
   h.fill(ax+centre-1.,cy-5.,2.,10.,Color("9ca7a9"))
   h.fill(ax+minf(centre,aw*t),cy-1.,absf(aw*t-centre),2.,c)
   h.cx(ax+aw*t,cy,4.5,c)
 h.txt("上下选择    左右调整    Backspace  还原",x+24.,y+291.,18,h.PAPER,h.BOLD,0,w-44.)
 var tip="取景微调仅本次有效。F4 切换维港暖阳。"
 if h.g.air.indoors:tip="到室外看夕阳，才能调整海雾和光束。"
 elif h.g.air.clock_id!=1:tip="按 K 切换至夕阳，可调整海雾和光束。"
 elif h.g.quality==0:tip="均衡或高画质可调整光束。"
 h.txt(tip,x+24.,y+318.,17,h.MUTED,h.REG,0,w-44.)

# Subtle camera travel at the two waterfront stops. The track starts at
# the current free camera, and always yields to manual motion without a cut.
func travel(g):
 if tracking:
  tracking=false
  return
 start=g.cam.transform
 angles=Vector3(g.photo_pitch,g.photo_yaw,g.photo_fov)
 elapsed=0.
 tracking=true
func follow(g,dt:float):
 if not tracking or not g.locations.live:return
 elapsed=fposmod(elapsed+dt,32.)
 var v=TAU*elapsed/32.
 var slow=.5-.5*cos(2.*v)
 var rise=sin(v)*slow
 var clear_view=g.locations.index==1
 var move=Vector3(.691*rise,.116*slow,-.88*rise) if clear_view else Vector3(-.132,.036,.209)*slow
 var drift=.067*rise if clear_view else -.0122*slow
 g.cam.position=start.origin+start.basis*move
 g.photo_yaw=angles.y-drift
 g.photo_pitch=clampf(angles.x+(.009*slow if clear_view else -.0034*slow),-1.515,1.515)
 g.photo_fov=clampf(angles.z+(1.54 if not clear_view else -2.07)*slow,19.,89.)

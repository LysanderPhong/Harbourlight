extends RefCounted
# Optional local frame pacing display. Measure real time between rendered
# process callbacks, not physics ticks or the engine's clamped game delta.
const CAPACITY=1024
const PERIOD=8000000
var active=false
var last=0
var published=0
var cursor=0
var filled=0
var stamp=PackedInt64Array()
var lengths=PackedFloat32Array()
var p99=.0
var recent=.0
var rate=.0
var worst=.0
var delayed=0
var count=0
var span=.0
var video=.0

func _init():
 stamp.resize(CAPACITY)
 lengths.resize(CAPACITY)

func reset():
 last=0
 published=0
 cursor=0
 filled=0
 p99=.0
 recent=.0
 rate=.0
 worst=.0
 delayed=0
 count=0
 span=.0
 video=.0

func toggle(restart:bool=false):
 active=true if restart else not active
 reset()

func sample(now:int):
 if not active:return
 if last<=0 or now<=last or now-last>PERIOD:
  last=now
  published=now
  return
 var ms=float(now-last)*.001
 last=now
 lengths[cursor]=ms
 stamp[cursor]=now
 cursor=(cursor+1)%CAPACITY
 filled=mini(CAPACITY,filled+1)
 if now-published<247000:return
 published=now
 var ordered=PackedFloat32Array()
 delayed=0
 span=0.
 recent=0.
 var n=0
 for i in filled:
  var idx=posmod(cursor-1-i,CAPACITY)
  if now-stamp[idx]>=PERIOD:break
  var v=lengths[idx]
  span+=v*.001
  if v>33.33333:delayed+=1
  if now-stamp[idx]<600000:
   recent+=v
   n+=1
  ordered.append(v)
 count=ordered.size()
 if not count or not n:return
 recent/=float(n)
 rate=1000./maxf(.00001,recent)
 ordered.sort()
 p99=ordered[maxi(0,ceili(.99*count)-1)]
 worst=ordered[count-1]
 video=float(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED))/1073741824.

func render(hud):
 var x=91. if hud.g.free_cam else 52.
 var y=119. if hud.g.free_cam else 51.
 var w=358.
 var h=178.
 if hud.g.explore.ride_id>=0:y=152.
 hud.fill(x,y,w,h,Color("06151eed"))
 hud.fill(x,y,3.,h,hud.ICE)
 var dpi=hud.get_window().size
 var preset=hud.TIERS[hud.g.quality]
 if hud.g.air.rayglass.active:preset+="  RT"
 if hud.g.air.scaler==1:preset+="  125%"
 if hud.g.air.scaler>=2:preset+="  FSR2"
 hud.txt(preset+"   "+str(dpi.x)+" × "+str(dpi.y),x+17.,y+24.,18,hud.PAPER,hud.BOLD,0,w-69.)
 hud.txt("F8",x+w-15.,y+24.,17,hud.ICE,hud.BOLD,2)
 if count<=0:
  hud.txt("正在采样",x+17.,y+62.,23,hud.PAPER,hud.REG)
  return
 hud.txt("%.0f FPS"%rate,x+17.,y+58.,27,hud.ICE,hud.BOLD)
 hud.txt("%.1f ms"%recent,x+w-15.,y+58.,22,hud.PAPER,hud.BOLD,2)
 var floor_y=y+116.
 var left=x+19.
 var amplitude=37.
 # Each line represents one frame. Reference line is 16.67 ms.
 var a=Vector2(left,floor_y-amplitude/3.)
 hud.line(a,a+Vector2(321.,.0),Color("94adc078"),1.)
 for i in mini(107,filled):
  var idx=posmod(cursor-1-i,CAPACITY)
  if last-stamp[idx]>=PERIOD:break
  var v=lengths[idx]
  var col=hud.RED if v>33.33333 else (hud.GOLD if v>20. else Color("64bab5"))
  var py=clampf(amplitude*v/50.,1.,amplitude)
  hud.fill(left+3.*(106-i),floor_y-py,2.,py,col)
 hud.txt("P99  %.1f ms    峰值  %.1f ms"%[p99,worst],x+17.,y+134.,18,hud.PAPER,hud.REG,0,w-28.)
 hud.txt("%.1f 秒内 > 33 ms    %d 帧"%[span,delayed],x+17.,y+160.,16,hud.MUTED,hud.REG,0,212.)
 if video>.0:hud.txt("%.2f GiB"%video,x+w-15.,y+160.,17,hud.ICE,hud.REG,2)


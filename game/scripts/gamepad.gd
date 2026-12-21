extends RefCounted

# Pass button actions through the same mode checks as keyboard events.
# Axes are sampled in physics time; they never generate OS key presses.
var device=-1
var move=Vector2.ZERO
var look=Vector2.ZERO
var throttle=.0
var reverse=.0
var run=false
var brake=false
var nav=Vector2i.ZERO
var sensitivity=1.
var deadzone=.18
var inverted=false

func reset():
 move=Vector2.ZERO
 look=Vector2.ZERO
 nav=Vector2i.ZERO
 throttle=.0
 reverse=.0
 run=false
 brake=false

func connection(id:int,connected:bool):
 if not connected and id==device:
  reset()
  device=-1

func stick(v:Vector2)->Vector2:
 var length=v.length()
 if length<=deadzone:return Vector2.ZERO
 return v.normalized()*clampf((length-deadzone)/(1.-deadzone),.0,1.)

func amount(g,k:Key)->float:
 var v=stick(move)
 match k:
  KEY_A:return maxf(.0,-v.x)
  KEY_D:return maxf(.0,v.x)
  KEY_W:return throttle if g.cars.driving and not g.free_cam else maxf(.0,-v.y)
  KEY_S:return reverse if g.cars.driving and not g.free_cam else maxf(.0,v.y)
  KEY_SHIFT:return float(run)
  KEY_SPACE:return float(brake)
  KEY_E:return throttle if g.free_cam else .0
  KEY_Q:return reverse if g.free_cam else .0
 return .0

func camera(g,dt:float):
 if device<0 or g.panel!="" or g.boarding.busy:return
 var delta=stick(look)
 if delta==Vector2.ZERO:return
 if inverted:delta.y=-delta.y
 var motion=InputEventMouseMotion.new()
 motion.relative=delta*Vector2(2.625,1.887)*sensitivity*dt/g.mouse_factor
 g._input(motion)

func send(g,k:Key):
 if k==KEY_NONE:return
 var ev=InputEventKey.new()
 ev.keycode=k
 ev.physical_keycode=k
 ev.pressed=true
 g._input(ev)
 ev.pressed=false
 g._input(ev)

func handle(g,event):
 if device!=event.device:
  if event is InputEventJoypadMotion and absf(event.axis_value)<.42:return
  if event is InputEventJoypadButton and not event.pressed:return
  reset()
  device=event.device
 var in_menu=g.panel!=""
 if event is InputEventJoypadMotion:
  var v=clampf(event.axis_value,-1.,1.)
  if in_menu:
   if event.axis in [JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y]:
    var i=int(event.axis)
    if absf(v)<.32:nav[i]=0
    elif absf(v)>.67 and nav[i]!=signi(roundi(v)):
     nav[i]=signi(roundi(v))
     send(g,(KEY_RIGHT if v>0. else KEY_LEFT) if i==0 else (KEY_DOWN if v>0. else KEY_UP))
   return
  match event.axis:
   JOY_AXIS_LEFT_X:move.x=v
   JOY_AXIS_LEFT_Y:move.y=v
   JOY_AXIS_RIGHT_X:look.x=v
   JOY_AXIS_RIGHT_Y:look.y=v
   JOY_AXIS_TRIGGER_LEFT:reverse=clampf((v-.06)/.94,.0,1.)
   JOY_AXIS_TRIGGER_RIGHT:throttle=clampf((v-.06)/.94,.0,1.)
  return
 var button=event.button_index
 if not in_menu:
  if button==JOY_BUTTON_LEFT_SHOULDER:run=event.pressed
  if button==JOY_BUTTON_RIGHT_SHOULDER:brake=event.pressed
 if not event.pressed:return
 if in_menu:
  match button:
   JOY_BUTTON_A:send(g,KEY_ENTER)
   JOY_BUTTON_START,JOY_BUTTON_B:send(g,KEY_ESCAPE)
   JOY_BUTTON_X:send(g,KEY_F)
   JOY_BUTTON_Y:send(g,KEY_TAB)
   JOY_BUTTON_DPAD_UP:send(g,KEY_UP)
   JOY_BUTTON_DPAD_DOWN:send(g,KEY_DOWN)
   JOY_BUTTON_DPAD_LEFT:send(g,KEY_LEFT)
   JOY_BUTTON_DPAD_RIGHT:send(g,KEY_RIGHT)
   JOY_BUTTON_LEFT_SHOULDER:send(g,KEY_PAGEUP)
   JOY_BUTTON_RIGHT_SHOULDER:send(g,KEY_PAGEDOWN)
  return
 match button:
  JOY_BUTTON_A:send(g,KEY_ENTER if g.locations.active() else (KEY_Z if not g.free_cam and g.districts.hint(g)!="" else KEY_E))
  JOY_BUTTON_B:send(g,KEY_ESCAPE if g.free_cam or g.explore.crossing>0. else KEY_Q)
  JOY_BUTTON_X:send(g,KEY_F)
  JOY_BUTTON_Y:send(g,KEY_V)
  JOY_BUTTON_START:send(g,KEY_ESCAPE)
  JOY_BUTTON_BACK:send(g,KEY_P)
  JOY_BUTTON_RIGHT_SHOULDER:send(g,KEY_SPACE)
  JOY_BUTTON_DPAD_UP:send(g,KEY_M)
  JOY_BUTTON_DPAD_DOWN:send(g,KEY_R)
  JOY_BUTTON_DPAD_LEFT:send(g,KEY_U)
  JOY_BUTTON_DPAD_RIGHT:send(g,KEY_I)
  JOY_BUTTON_RIGHT_STICK:send(g,KEY_F12 if g.free_cam else KEY_B)
  JOY_BUTTON_LEFT_STICK:send(g,KEY_O if g.free_cam or run else KEY_TAB)

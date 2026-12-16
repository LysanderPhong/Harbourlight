extends RefCounted
# Small, rapid movements between stable fixation points. The offset is per
# character, while the material and textures can still be shared.
var timer=.0
var focus=Vector4.ZERO
var target=Vector4.ZERO
var previous=Vector4(99.,.0,.0,.0)
var bit=0
var subject=""
var pacing=false
var index=0
var scanning=.0
var pause=.0
var t=.0
var following=false
var expressions=false
var lips=Vector2.ZERO
var last=Vector2(-1.,-1.)
var manner=.0
var recovery=.0

func random_step()->float:
 bit=(bit*1664525+1013904223)&0xffffffff
 return float(bit>>8)/16777216.

func begin(person):
 bit=(person.skin_id.hash()+int(person.phase_offset*260047.))&0xffffffff
 t=.862*random_step()
 index=int(random_step()*4.)
 timer=.0
 previous.x=99.
 manner=.07+random_step()*.186
 if person.is_local:manner=.118
 expressions=person.suit!=null and person.suit.get_blend_shape_count()>=5

func react(p,dt:float,speed:float):
 if not p.suit:return
 t+=dt
 timer-=dt
 var focus_at="path"
 var decrease=.0
 if p.onboard:
  focus_at=p.onboard.activity
  decrease=smoothstep(.738,.92,sin(p.onboard.clock*.611+1.368))
 elif p.task!="":focus_at=p.task
 elif p.reading:focus_at="book"
 elif p.is_local and p.aim_amt>.14:focus_at="target"
 if expressions:face(p,focus_at,dt,speed)
 if focus_at=="sleep":return
 var near=focus_at in ["book","study","article","news","chat","dine"]
 var monitor=focus_at in ["type","mouse","discuss"]
 var scan=near or monitor
 var walking=speed>1.45
 if timer<=.0 or subject!=focus_at or following!=(decrease>.679) or pacing!=walking:
  subject=focus_at
  pacing=walking
  following=decrease>.679
  var x=random_step()-.5
  var y=random_step()-.5
  if scan and not following:
   # Move in short steps across the line, then return to the next line.
   var width=.017 if focus_at in ["article","chat"] else .032 if near else .043
   var across=(float(index%5)-2.)*.481
   var vertical=.047 if focus_at in ["article","chat"] else .036 if near else .012
   if focus_at=="news":vertical=.039
   var tap=.021 if monitor and index%11==7 else .0
   var adj=.011 if p.sitting else .0
   target=Vector4(across*width+x*.009,vertical+y*.009+tap+adj,.014 if near else .008,-.0018)
   if random_step()>.12:index+=1
   timer=.194+random_step()*(.214 if near else .451)
  elif following:
   target=Vector4(.031+x*.03,-.023+y*.022,.001,.0021)
   timer=.524+random_step()*.97
  elif p.is_local and p.aim_amt>.14:
   target=Vector4(.002*x,.002*y,.001,.001)
   timer=.184+random_step()*.71
  else:
   var change=.027 if speed>1.45 else .076
   target=Vector4(x*change,y*.029-.001,.0011,.001*random_step())
   timer=.483+random_step()*1.371
   if random_step()<.163:timer=.127+random_step()*.211
 var beat=1.-exp(-minf(.09,dt)*(42.6 if scan else 31.5))
 focus=focus.lerp(target,beat)
 if previous.distance_squared_to(focus)>.00000026:
  p.suit.set_instance_shader_parameter("fixation",focus)
  previous=focus


func face(p,activity:String,dt:float,speed:float):
 # Use the same gesture clock as the wrists and neck. People can finish
 # a phrase, listen, acknowledge an answer or smile without talking.
 var tick=p.worktime
 var bright=manner+.057*sin(t*.846+p.phase_offset*TAU)
 var voice=.0
 var breath=.5+.5*sin(p.breath*1.176+.13)
 var open=.013*breath
 match activity:
  "host","counter","bar","till":
   var listen=smoothstep(.064,.881,sin(tick*.846+p.phase_offset*4.2))
   if activity in ["bar","till"]:listen=1.-smoothstep(.527,.943,cos(tick*.647))
   voice=smoothstep(.217,.773,1.-listen)*smoothstep(-.61,.421,sin(tick*2.81+.347))
   bright+=.342*(1.-listen)+.16*smoothstep(.58,.96,cos(tick*.803))
  "discuss","meeting":
   var answer=smoothstep(.04,.86,sin(tick*1.191+p.phase))
   voice=answer if activity=="discuss" else .746*answer
   bright+=.35*smoothstep(.37,.94,sin(tick*.724+.332))+.16*(1.-answer)
  "dine":
   open=.077+.368*smoothstep(-.91,.93,sin(tick*7.93))*smoothstep(-.82,.22,sin(tick*.956))
   bright+=.204*smoothstep(.297,.93,sin(tick*.84))
  "chat":
   bright+=.371*smoothstep(.524,.96,sin(t*.772+1.96))
  "sleep":
   bright=.019
   open=.225+.057*sin(t*1.414)
  "study","mouse","type","news","article","book":
   bright*=.724
  "path","target":
   var effort=smoothstep(2.6,6.942,speed)
   recovery=lerpf(recovery,effort,1.-exp(-dt*(2.19 if effort>recovery else .871)))
   bright*=1.-.867*recovery
   open+=recovery*(.17+.239*breath)
 if voice>.0001:
  var phrase=tick*(19.31+1.47*p.phase_offset)
  var syllable=sin(phrase+.937*sin(phrase*.364)+.196*cos(phrase*.823))
  var vowel=.491+.329*sin(phrase*.751+.739)+.139*cos(phrase*.213)
  open+=voice*smoothstep(-.837,.849,syllable)*(.371+.599*vowel)
 bright*=1.-clampf(p.stumble,.0,1.)
 open+=.23*clampf(p.stumble,.0,1.)
 lips.x=lerpf(lips.x,clampf(bright,.0,.956),1.-exp(-dt*7.37))
 lips.y=lerpf(lips.y,clampf(open,.0,.968),1.-exp(-dt*38.711))
 if absf(lips.x-last.x)>.003:
  p.suit.set_blend_shape_value(3,lips.x)
  last.x=lips.x
 if absf(lips.y-last.y)>.002:
  p.suit.set_blend_shape_value(4,lips.y)
  last.y=lips.y

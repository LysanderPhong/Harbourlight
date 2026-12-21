extends RefCounted
# Same coordinate system as Cabin.origin. The stair runs aft along the centreline.
const START=1.82
const N=16
const RUN=.303
const END=START+N*RUN

static func stair_y(c,z):
 return c.deck_rise()*clampf(floor((z-START)/RUN)+1.,0.,N)/N

static func height(c,v):
 if absf(v.x)<.652 and v.z>=START-.02 and v.z<=END+.07:
  if v.z>=END and v.y<.55:return .0
  return stair_y(c,v.z)
 if v.y>=c.deck_rise()-.42 and v.z>END-.1:return c.deck_rise()
 return .0

static func build(c,row):
 var o=c.origin
 var rise=c.deck_rise()
 var w=c.upper_width()
 var end=c.upper_end()
 var mid=(end+END)*.5
 var span=end-END
 var up=o+Vector3.UP*rise
 var wood=c.pal.panel
 var metal=c.pal.trim
 var pitch=rise/N
 c.bevel_panels=false
 # The character controller uses the same tread index as the visible nosings.
 # Physics bodies only occupy the stringers, closed soffit and railings.
 for j in N:
  var h=pitch*(j+1)
  var center=o+Vector3(0,h,START+(j+.5)*RUN)
  c.box(center-Vector3.UP*(h*.5+.015),Vector3(1.29,h+.016,RUN+.001),wood,c.WOOD)
  c.box(center-Vector3.UP*.005,Vector3(1.264,.01,RUN-.009),c.pal.carpet2,c.FLOOR)
  c.strip(center+Vector3(0,.001,-RUN*.44),Vector3(1.219,.006,.019),"ffdda1",.7)
  for s in [-1.,1.]:
   c.box(center+Vector3(.643*s,.14,0),Vector3(.069,1.59,RUN),c.LINER,c.PANEL)
   c.strip(center+Vector3(.603*s,.213,0),Vector3(.009,.031,.081),"ffe0a6",.87)
 for s in [-1.,1.]:
  var tilt=Basis(Vector3.RIGHT,-atan(pitch/RUN))
  var length=Vector2(rise,N*RUN).length()
  var base=o+Vector3(s*.643,rise*.5,(START+END)*.5)
  c.part(0,base+Vector3(.0,1.03,.0),Vector3(.096,.123,length+.17),tilt,wood,c.WOOD,.0)
  c.part(0,base+Vector3(-s*.084,.961,.0),Vector3(.062,.053,length+.14),tilt,metal,c.METAL,.0)
  c.part(0,base+Vector3(-s*.079,.914,.0),Vector3(.016,.012,length),tilt,"ffe8c0",c.BASIC,.85)
  c.hull(base+Vector3.UP*.45,Vector3(.093,rise+2.12,N*RUN+.018))
  c.box(o+Vector3(.694*s,1.13,(START+END)*.5),Vector3(.079,2.28,N*RUN),wood,c.WOOD)
  c.box(o+Vector3(.699*s,2.288,(START+END)*.5),Vector3(.121,.176,N*RUN),c.LINER,c.PANEL)
  # Cheek walls join the upper vestibule, closing the gap above the handrails.
  c.box(up+Vector3(.703*s,.916,(START+END)*.5),Vector3(.069,2.46,N*RUN),c.SHELL,c.PANEL)
  c.box(up+Vector3(s*(w+.706)*.5,1.078,END),Vector3(w-.706,2.21,.089),wood,c.WOOD)
  c.hull(up+Vector3(s*(w+.706)*.5,1.06,END),Vector3(w-.706,2.1,.09))
  c.text3("↓  主层  MAIN",up+Vector3(s*1.41,1.36,END+.049),.103,"ffeecc",0.,1.12)
  c.strip(up+Vector3(s*1.42,1.15,END+.055),Vector3(1.24,.017,.016),"f9d287",.9)
 c.box(o+Vector3(0,1.11,END-.016),Vector3(1.35,2.23,.078),wood,c.WOOD)
 c.hull(o+Vector3(0,1.07,END-.03),Vector3(1.35,2.14,.09))
 c.box(up+Vector3(0,1.095,START),Vector3(1.43,2.26,.09),c.SHELL,c.PANEL)
 c.box(up+Vector3(0,2.168,(START+END)*.5),Vector3(1.434,.116,N*RUN+.12),c.SHELL,c.PANEL)
 c.box(o+Vector3(0,2.12,(START-.95)*.5),Vector3(1.41,.12,START+.95),c.SHELL,c.PANEL)
 c.box(o+Vector3(0,2.49,START),Vector3(1.39,.87,.076),wood,c.WOOD)
 c.text3("↑  上层   UPPER DECK",o+Vector3(0,2.344,START-.048),.089,"fff4df",PI,1.21)
 c.lamp(o+Vector3(0,3.7,4.55),"ffdec1",.78,4.)
 c.box(up+Vector3(0,-.109,mid),Vector3(2.*w+.058,.218,span+.004),c.pal.carpet,c.FLOOR)
 c.box(up+Vector3(0,2.182,mid),Vector3(w*2.,.095,span+.08),c.SHELL,c.PANEL)
 c.box(up+Vector3(0,1.08,end),Vector3(w*2.,2.17,.125),wood,c.WOOD)
 c.hull(up+Vector3(0,1.07,end),Vector3(w*2.,2.16,.125))
 c.text3("UPPER DECK    /    "+c.flight[1],up+Vector3(0,1.47,end-.078),.083,"ffefcf",PI,1.9)
 for s in [-1.,1.]:
  var x=s*w
  c.hull(up+Vector3(x,1.1,mid),Vector3(.104,2.24,span+.02))
  c.box(up+Vector3(x,.323,mid),Vector3(.103,.65,span),c.LINER,c.PANEL)
  c.box(up+Vector3(x,1.748,mid),Vector3(.098,.816,span),c.SHELL,c.PANEL)
  var ports=floori((span-.4)/.623)
  var spacing=span/ports
  for j in ports:
   var z=END+(j+.5)*spacing
   var p=up+Vector3(x,1.,z)
   c.box(p,Vector3(.092,.706,spacing+.001),c.SHELL,c.TILE)
   c.box(p+Vector3(.056*s,0,0),Vector3(.008,.51,.37),"a4bfcd",c.GLASS)
   if s>0.:c.upper_windows.append(Vector2(z,1.))
  var boxes=ceili(span/1.31)
  for j in boxes:
   var z=END+(j+.5)*span/boxes
   var bin0=up+Vector3(s*(w-.379),1.928,z)
   c.box(bin0,Vector3(.746,.406,span/boxes-.009),c.LINER,c.PANEL)
   c.part(0,bin0-Vector3(.37*s,.012,0),Vector3(.09,.398,span/boxes-.014),Basis(Vector3.BACK,.16*s),c.SHELL,c.PANEL,.0)
   c.box(bin0-Vector3(.427*s,.062,0),Vector3(.025,.044,.143),metal,c.METAL)
  c.strip(up+Vector3(s*(w-.844),2.116,mid),Vector3(.062,.027,span),c.mood_tint,1.26)
  c.strip(up+Vector3(s*(w-.221),1.703,mid),Vector3(.038,.018,span),"ffebd2",1.18)
  c.box(up+Vector3(s*1.09,.003,mid),Vector3(.574,.006,span),c.pal.carpet2,c.FLOOR)
  c.box(up+Vector3(s*.781,.006,mid),Vector3(.014,.006,span),metal,c.METAL)
 for z in range(8,int(end),4):
  c.lamp(up+Vector3(0,2.04,z),"fff0d9",.49,4.9)
  for s in [-1.,1.]:c.downlight(up+Vector3(.51*s,2.128,z))
 # Recessed light wells and an overhead service spine above the upper aisles.
 for side in [-1.,1.]:
  var line=up+Vector3(side*.615,2.082,mid)
  c.box(line,Vector3(.185,.103,span),c.LINER,c.PANEL)
  c.strip(line-Vector3.UP*.053,Vector3(.044,.009,span),"ffeacb",.84)
  c.box(line+Vector3(.108*side,.013,0),Vector3(.013,.069,span),metal,c.METAL)
  for bay in range(ceili(span/1.66)):
   var marker=up+Vector3(side*.342,2.116,END+.74+bay*1.66)
   if marker.z>up.z+end-.24:continue
   c.box(marker,Vector3(.418,.034,.37),c.LINER,c.PANEL)
   for dz in [-.098,.098]:
    c.downlight(marker+Vector3(0,-.032,dz),.044,.89)
  # Two short service units flank the stairs with a clear through aisle.
  for bay in 2:
   var p=o+Vector3(side*2.334,.0,2.65+bay*1.47)
   c.hull(p+Vector3(0,.474,0),Vector3(.812,.945,1.438))
   c.box(p+Vector3(0,.494,0),Vector3(.811,.978,1.444),wood,c.WOOD)
   c.box(p+Vector3(-side*.042,1.,0),Vector3(.923,.064,1.452),"ebdfc6",c.PANEL)
   c.strip(p+Vector3(-side*.423,.917,0),Vector3(.023,.019,1.41),"ffcf84",.97)
   for j in [-1,0,1]:
    var door=p+Vector3(-side*.418,.464,j*.46)
    c.box(door,Vector3(.027,.803,.448),c.pal.shell,c.PANEL)
    c.box(door+Vector3(-side*.024,.275,0),Vector3(.028,.039,.212),metal,c.METAL)
   c.box(p+Vector3(0,1.057,-.645),Vector3(.814,.08,.023),metal,c.METAL)
   for j in 4:
    var drink=p+Vector3(.144*side,1.116,j*.153-.33)
    c.part(1,drink,Vector3(.089,.166,.089),Basis.IDENTITY,"72a6ac" if j%2 else "985036",c.GLASS,.0)
    c.part(1,drink+Vector3.UP*.106,Vector3(.045,.065,.045),Basis.IDENTITY,metal,c.METAL,.0)
  var placard=o+Vector3(side*.748,1.24,4.25)
  c.text3(c.TYPES[c.model]+"    /    "+c.flight[1],placard,.101,"ffebbf",side*PI*.5,1.75)
  c.strip(placard-Vector3.UP*.18,Vector3(.013,.016,2.09),"ffdd9e",.57)
 var z=END+1.885
 var outer=1.79 if c.model==6 else 2.12
 var n=0
 while z<end-.86:
  var premium=c.model==6 or n<6
  var layout=[-outer,-.46,.46,outer] if premium else c.ECONOMY_WIDE
  for x in layout:c.chairs.place(c,up+Vector3(x,0,z),premium,x,row+n+1)
  if n%3==0:
   for s in [-1.,1.]:
    c.text3(str(row+n+1),up+Vector3(s*(w-.845),1.92,z),.065,"283340",-s*PI*.5,.18)
  z+=1.56 if premium else 1.035
  n+=1
  if n==6:z+=.92
 c.bevel_panels=true

extends RefCounted
# Four different fit-outs for the public cross between the lift banks.
# All trim stays on the solid cores. The four axes and doorways remain open.
const THEMES=[
 # floor, stone, directory, door, trim, light, ceiling, floor inset
 ["c8c2b2","36414a","20333b","afa897","ddb477","ffeacc","eee5d6","545960"],
 ["a5a89c","cdc4af","364836","788777","bea071","fff1ce","e7e3d9","6b533e"],
 ["798285","b0bac0","254354","b9cacc","95b9bc","e4f8ff","dce8e8","364855"],
 ["b68f72","984e35","542f28","99745a","d39657","ffe1a4","d5bb99","4d342c"]]
var style:int
var tone:Array

func _init(tag,level):
 style=posmod((tag>>3)+level,THEMES.size())
 if tag==25589595:style=posmod(level/3,4)
 elif tag==148554945:style=posmod(1+level/2,4)
 elif tag==89024395:style=posmod(2+level/3,4)
 tone=THEMES[style]

func circle(r,y,radius,width,shade,energy=.0):
 for j in 40:
  var a=j*TAU/40.
  var p=Vector3(radius*sin(a),y,radius*cos(a))
  r.box(p,Vector3(radius*.159,.018,width),shade,r.METAL,a,energy)

func cross_hall(r):
 var h=r.clear
 var extent=r.ring
 for k in 4:
  var angle=-k*PI*.5
  var frame=Basis(Vector3.UP,angle)
  var len0=extent-1.87
  var mid=1.87+len0*.5
  r.box(frame*Vector3(0,.002,-mid),Vector3(2.49,.005,len0),tone[7],r.FLOOR,angle)
  for side in [-1.,1.]:
   r.box(frame*Vector3(side*1.13,.006,-mid),Vector3(.031,.004,len0),tone[4],r.METAL,angle)
   r.box(frame*Vector3(side*1.79,h-.07,-mid),Vector3(.24,.145,len0),tone[2],r.PANEL,angle)
  var steps=maxi(3,roundi(len0/1.52))
  for j in steps:
   var z=1.87+(j+.5)*len0/steps
   if style==1 or style==3:
    for i in range(-2,3):
     r.box(frame*Vector3(0,h-.075,-z+i*.175),Vector3(2.86,.126,.081),tone[7],r.WOOD,angle)
   else:
    r.box(frame*Vector3(0,h-.043,-z),Vector3(2.94,.079,.085),tone[4],r.METAL,angle)
   for s in [-1.,1.]:
    var p=frame*Vector3(s*1.79,h-.155,-z)
    r.post(p,.085,.038,r.CHARCOAL)
    r.post(p-Vector3.UP*.023,.059,.015,tone[5],r.BASIC,3.1)
 r.box(Vector3(0,.003,0),Vector3(3.74,.007,3.74),tone[7],r.FLOOR)
 r.box(Vector3(0,h-.033,0),Vector3(3.77,.071,3.77),tone[2],r.PANEL)
 if style==0:
  for rad in [1.49,1.28,.77]:
   circle(r,h-.08,rad,.095,tone[4])
   circle(r,h-.096,rad,.041,tone[5],2.12)
   circle(r,.006,rad,.025,tone[4])
  for j in 16:
   var a=j*PI/8.
   r.box(Vector3(.57*sin(a),.008,.57*cos(a)),Vector3(.038,.006,.327 if j%2 else .68),tone[4],r.METAL,a)
 elif style==1:
  for j in range(-9,10):
   var y=h-.139+cos(j*.52)*.046
   r.box(Vector3(.184*j,y,0),Vector3(.099,.17,3.59),"956641",r.WOOD)
  for x in [-1.16,.0,1.16]:
   r.strip(Vector3(x,h-.288,0),Vector3(.047,.045,3.43),tone[5],2.45)
  for j in range(-5,6):
   r.box(Vector3(0,.007,j*.30),Vector3(2.86,.006,.018),tone[4],r.METAL)
 else:
  for i in range(-1,2):
   for j in range(-1,2):
    r.box(Vector3(i*1.14,h-.091,j*1.14),Vector3(1.016,.06,1.016),tone[5],r.PANEL,0.,1.13 if (i+j)%2==0 else .49)
    r.box(Vector3(i*1.14,.006,j*1.14),Vector3(1.052,.006,1.052),tone[0],r.FLOOR)
 r.lamp(Vector3(0,h-.36,0),tone[5],1.13,5.6)

func core_face(r,i,j,mid,width):
 var h=r.clear
 # Split a long directory wall into the actual directory and a relief panel.
 var x=i*mid
 var z=j*2.146
 var facing=PI if j>0. else .0
 var span=clampf(width*.46,1.4,3.64)
 var plate=Vector3(x,1.477,z)
 r.box(plate,Vector3(span,2.386,.042),tone[2],r.PANEL,facing,.16)
 for sign_s in [-1.,1.]:
  r.box(plate+Vector3(sign_s*span*.5,0,-j*.017),Vector3(.024,2.38,.047),tone[4],r.METAL)
  var side=(width-span)*.5
  var ribs=maxi(3,int(side/.132))
  for t in ribs:
   var shift=span*.5+(t+.5)*side/ribs
   var depth=.044+(.03+.029*sin(t*.77))*(1. if style==1 else .3)
   var p=Vector3(x+shift*sign_s,h*.5,z+.027*j)
   r.box(p,Vector3(side/ribs*.61,h-.205,depth),tone[4] if t%4==0 else tone[7],r.WOOD if style%2 else r.METAL)
 for yy in [.083,h-.081]:
  r.box(Vector3(x,yy,z),Vector3(width,.155,.078),tone[2],r.METAL)
  r.strip(Vector3(x,yy,-j*.047+z),Vector3(width-.028,.027,.022),tone[5],1.67)
 var lead=plate-Vector3(0.,0.,j*.032)
 r.text3(str(r.top)+" F",lead+Vector3.UP*.695,.397,tone[5],facing,span*.88)
 r.strip(lead+Vector3.UP*.403,Vector3(span*.79,.009,.009),tone[4],.86)
 for n in 4:
  var tenant=r.wings[n]
  var label=r.LETTERS[n]+"   "+tenant.suite_number()+"    "+(tenant.unit if tenant.satellite else tenant.company[0])
  r.text3(label,lead+Vector3.UP*(.209-n*.252),.121,r.WHITE,facing,span*.92)
 r.lamp(plate+Vector3(0,.28,-j*.87),tone[5],.73,3.22)
 # A continuous reveal and a kick plate frame the lift doors.
 for yy in [.083,h-.08]:
  r.box(Vector3(i*2.217,yy,j*mid),Vector3(.068,.146,width),tone[2],r.METAL)
  r.strip(Vector3(i*2.18,yy,j*mid),Vector3(.027,.019,width),tone[5],1.31)
 r.lamp(Vector3(i*1.14,2.41,j*mid),tone[5],1.14,4.73)

extends RefCounted
# Ordinary lobbies use the same footprint, lift bank and circulation plan.
# All finishes go into the room's existing instance streams and reflection pass.
const M=preload("res://scripts/interior.gd")
# Walls, ground, frame, highlights, upholstery, illumination, legacy trim, title.
const PALETTES=[
 ["f7eedc","d6c9b3","293c36","b98a52","17605d","fff0d6",0,"云石礼宾厅"],
 ["d0d8da","838e94","1b3441","9aafb8","305c72","e3f4ff",5,"银灰接待厅"],
 ["e0caaa","be9267","493327","946042","305049","ffe5ba",2,"胡桃木书廊"],
 ["eee0c5","c6a278","553730","a26a42","863f36","ffedd1",2,"橡木阅览厅"],
 ["ece9d9","c6caba","264540","557262","3d7568","edfff4",3,"玻璃花房"],
 ["efe2c7","c2b697","37473e","9c6943","506960","fff3db",3,"暖庭花园"],
 ["d0c9bd","6d7176","202933","b08546","2e4a5c","ffecd2",4,"青铜展厅"],
 ["efede6","d3d2cf","253642","9e4336","365467","eff6ff",1,"白盒展廊"]
]
var alt=false
var title=""
var gloss=.28
var trim=""
var spacing=.0

func configure(a):
 if a.upper:
  title=a.STYLES[a.style][5]
  trim=M.SILVER if a.style in [1,3,5] else M.BRASS
  gloss=.333
  return
 alt=bool(((a.tag>>11)^(a.tag>>3))&1)
 var palette=PALETTES[2*a.layout+int(alt)]
 a.cream=palette[0]
 a.rock=palette[1]
 a.dark=palette[2]
 a.accent=palette[3]
 a.textile=palette[4]
 a.light_color=palette[5]
 a.style=palette[6]
 title=palette[7]
 trim=M.SILVER if a.style in [1,5] else M.BRASS
 gloss=[.342,.123,.231,.214][a.layout]
 spacing=2.12+.18*posmod(a.tag>>6,5)

func shell(a):
 var w=a.wide
 var d=a.depth
 var h=a.high
 var n=clampi(roundi((d-a.bank_z)/spacing),3,16)
 var span=d-a.bank_z-.46
 var pitch=span/n
 var centre=(d+a.bank_z)*.5
 var floor_finish=[M.MARBLE,M.WOOD,M.FLOOR,M.FLOOR][a.layout]
 a.box(Vector3(0,-.156,0),Vector3(2.*w+.314,.31,2.*d+.314),a.rock,floor_finish)
 floor_inlay(a,span,centre)
 for sign0 in [-1.,1.]:
  a.block(Vector3(sign0*(w+.121),h*.5,0),Vector3(.242,h+.112,d*2.),a.cream,M.PANEL)
  a.box(Vector3(sign0*(w-.066),.128,centre),Vector3(.144,.256,span),a.dark,M.MARBLE)
  a.box(Vector3(sign0*(w-.092),.267,centre),Vector3(.146,.029,span),trim,M.METAL)
  for i in n:
   var z=centre+pitch*(i+.5-n*.5)
   wall_panel(a,sign0,z,pitch,i)
 a.block(Vector3(0,h*.5,-d-.1),Vector3(2.*w,h,.191),a.dark,M.MARBLE)
 a.hull(Vector3(0,h*.5,d+.146),Vector3(w*2.,h,.31))
 a.box(Vector3(0,.021,d-.693),Vector3(minf(w*1.47,4.817),.035,1.318),a.dark,M.FABRIC)

func floor_inlay(a,span,centre):
 # Floor insets end before both thresholds. Top faces stay below 16 mm.
 var length=span-1.4
 var z=centre-.61
 var run=clampf(a.wide*.226,1.13,1.72)
 var n=clampi(roundi(length/1.22),5,30)
 var pitch=length/n
 for s in [-1.,1.]:
  var edge=clampf(a.wide*.125,.43,.92)
  a.box(Vector3(s*(a.wide-edge*.5),.002,centre),Vector3(edge,.011,span),a.dark,M.WOOD if a.layout==1 else M.MARBLE)
  a.box(Vector3(s*(a.wide-edge-.04),.003,centre),Vector3(.026,.012,span),trim,M.METAL)
 match a.layout:
  0:
   for s in [-1.,1.]:
    a.box(Vector3(s*run,.002,z),Vector3(.31,.01,length),a.dark,M.MARBLE)
    a.box(Vector3(s*run,.007,z),Vector3(.024,.008,length),trim,M.METAL)
    for j in n:
     var pt=Vector3(s*run,.01,z+(j+.5-n*.5)*pitch)
     a.box(pt,Vector3(.176,.006,.176),trim,M.METAL,PI*.25)
     a.box(pt+Vector3.UP*.003,Vector3(.104,.005,.104),a.cream,M.MARBLE,PI*.25)
  1:
   var width=run*1.82
   a.box(Vector3(0,.003,z),Vector3(width,.012,length),a.textile,M.FABRIC)
   for s in [-1.,1.]:
    for j in 2:
     a.box(Vector3(s*(width*.5-.081-j*.061),.01,z),Vector3(.032-j*.018,.005,length-.085),a.rock,M.FABRIC)
    for j in 4:
     a.box(Vector3(0,.011,z+s*(length*.5-.091-j*.081)),Vector3(width-.41,.005,.042),a.cream if j==1 else a.accent,M.FABRIC)
  2:
   # Staggered terrazzo flags and inset green ceramic edges.
   for j in n:
    var p=Vector3(sin(j*.74)*.16,.002,z+(j+.5-n*.5)*pitch)
    a.box(p,Vector3(run*1.67,.011,pitch-.047),a.cream,M.MARBLE)
    for s in [-1.,1.]:
     a.box(p+Vector3(s*(run*.835+.082),0,0),Vector3(.1,.011,pitch-.047),a.textile,M.TILE)
  3:
   for s in [-1.,1.]:
    a.box(Vector3(s*run,.003,z),Vector3(.037,.01,length),a.dark,M.METAL)
    for j in n:
     var p=Vector3(s*(run+.3),.003,z+(j+.5-n*.5)*pitch)
     a.box(p,Vector3(.56,.01,.082 if j%3==0 else .027),a.accent if j%3==0 else a.dark,M.METAL)

func wall_panel(a,s,z,pitch,index):
 # Shallow reveals stay inside the original skirting/fixture envelope.
 var h=a.high
 var x=a.wide
 var p=Vector3(s*(x-.07),h*.5+.052,z)
 var width=pitch-.048
 match a.layout:
  0:
   a.box(p,Vector3(.132,h-.47,width),a.cream if index%2==0 else a.rock,M.MARBLE)
   a.box(Vector3(s*(x-.147),h*.5,z+.48*pitch),Vector3(.086,h-.36,.096),a.dark,M.METAL)
   for j in [-1.,1.]:
    a.box(Vector3(s*(x-.173),h*.5,z+j*width*.39),Vector3(.077,h-.46,.039),trim,M.METAL)
   if index%2==0:
    var q=Vector3(s*(x-.171),minf(2.1,h*.58),z)
    a.box(q,Vector3(.128,1.16,.293),a.dark,M.METAL)
    a.strip(q-Vector3(s*.087,0,0),Vector3(.064,.92,.129),a.light_color,1.93)
  1:
   var rail=1.29
   a.box(Vector3(s*(x-.081),.775,z),Vector3(.154,1.01,width),a.dark,M.WOOD)
   a.box(Vector3(s*(x-.169),rail,z),Vector3(.11,.073,pitch),a.accent,M.WOOD)
   a.box(Vector3(s*(x-.044),.5*(h+rail),z),Vector3(.083,h-rail-.22,width),a.cream,M.FABRIC)
   for j in [-1.,1.]:
    a.box(Vector3(s*(x-.108),h*.5,z+j*pitch*.465),Vector3(.18,h-.39,.083),a.accent,M.WOOD)
   a.strip(Vector3(s*(x-.127),h-.376,z),Vector3(.106,.055,width*.89),a.light_color,1.64)
  2:
   a.box(Vector3(s*(x-.061),.752,z),Vector3(.117,.943,width),a.textile,M.TILE)
   a.box(Vector3(s*(x-.104),1.25,z),Vector3(.194,.073,pitch),a.rock,M.MARBLE)
   var green=index%3!=1
   var height=h-1.648
   var at=Vector3(s*(x-.048),1.311+.5*height,z)
   a.box(at,Vector3(.085,height,width),a.dark if green else a.cream,M.PANEL)
   if green:
    var leaves=clampi(roundi(height*width*5.5),25,54)
    var length=minf(.724,minf(width*.335,height*.327))
    for j in leaves:
     var phi=j*2.4+index*.781
     var up=(height-length-.12)*((j+.5)/leaves-.5)
     var off=Vector3(-s*.074,up,width*(fposmod(.618*j+.17*index,1.)-.5)*.637)
     var orientation=Basis(Vector3.RIGHT,cos(phi)*1.23)
     var leaf=Vector3(.092,length*(.76+.157*sin(phi)),length*.493)
     a.part(2,at+off,leaf,orientation,["345141","4e7049","789052","577946"][j%4],M.FABRIC,.067)
    a.box(at+Vector3(-s*.073,-.5*height+.032,0),Vector3(.173,.089,width),a.accent,M.WOOD)
   for j in [-1.,1.]:
    a.box(at+Vector3(-s*.094,0,j*width*.481),Vector3(.149,height,.089),a.accent,M.WOOD)
   a.strip(at+Vector3(-s*.117,.5*height-.042,0),Vector3(.113,.068,width*.94),a.light_color,1.56)
  3:
   a.box(p,Vector3(.123,h-.46,width),a.cream,M.PANEL)
   var edge=z-width*.473
   a.box(Vector3(s*(x-.117),h*.5,edge),Vector3(.178,h-.46,.099),a.dark,M.METAL)
   a.strip(Vector3(s*(x-.196),h*.52,edge),Vector3(.04,h*.69,.052),a.light_color,1.68)
   if index%3==0:
    for j in 4:
     var rise=(h-.92)*(.41+.14*j)
     a.box(Vector3(s*(x-.15),.31+rise*.5,z+(.29-j*.131)*width),Vector3(.102,rise,width*.104),a.accent if j==1 else a.dark,M.METAL)

func ceiling(a):
 # The central fittings stop clear of the lift fascia and vestibule.
 var h=a.high
 var span=a.depth-a.bank_z-.95
 var centre=(a.depth+a.bank_z)*.5
 var n=clampi(roundi(span/spacing),3,15)
 var pitch=span/n
 var lane=clampf(a.wide*.294,1.15,2.29)
 for s in [-1.,1.]:
  var width=a.wide-lane
  var x=s*(lane+width*.5)
  a.box(Vector3(x,h-.077,centre),Vector3(width,.153,span),a.dark if a.layout in [1,3] else a.rock,M.WOOD if a.layout==1 else M.PANEL)
  a.box(Vector3(s*lane,h-.126,centre),Vector3(.13,.237,span),a.accent,M.WOOD if a.layout in [1,2] else M.METAL)
  a.strip(Vector3(s*(lane-.079),h-.163,centre),Vector3(.044,.068,span),a.light_color,1.91)
  for i in n:
   var z=centre+(i+.5-n*.5)*pitch
   if a.layout in [0,2]:
    a.box(Vector3(x,h-.181,z),Vector3(width-.17,.071,pitch-.12),a.cream,M.PANEL)
   elif a.layout==1:
    for j in 3:
     a.box(Vector3(x,h-.193,z+pitch*(j-1)/3.),Vector3(width,.162,.116),a.accent,M.WOOD)
   else:
    for j in 4:
     var axis=Basis(Vector3.RIGHT,s*(.27 if alt else -.39))
     a.part(0,Vector3(x,h-.242,z+pitch*(j-1.5)*.25),Vector3(width-.14,.216,.066),axis,a.cream if alt else a.rock,M.PANEL,.0)
   var p=Vector3(x,h-.259,z)
   a.post(p,.162,.215,a.dark)
   a.post(p-Vector3.UP*.111,.122,.022,a.light_color,M.BASIC,2.33)
 if h>4.64 and span>7.6:
  if a.layout==3:
   flight(a,lane,centre,span)
   return
  if a.layout==1:
   lanterns(a,lane,centre,span)
   return
 match a.layout:
  0:pendants(a,lane,centre,span)
  1:
   # Timber crossheads with luminous fabric inserts over the aisle.
   for i in n:
    var z=centre+(i+.5-n*.5)*pitch
    var y=h-.231
    a.box(Vector3(0,h-.104,z),Vector3(lane*2.,.205,pitch-.06),a.dark,M.WOOD)
    a.box(Vector3(0,y,z),Vector3(lane*1.61,.091,pitch*.772),a.accent,M.WOOD)
    a.strip(Vector3(0,y-.054,z),Vector3(lane*1.49,.02,pitch*.692),a.light_color,1.37)
    var bars=5 if alt else 3
    for j in bars:
     a.box(Vector3(lane*1.49*((j+.5)/bars-.5),y-.102,z),Vector3(.041,.093,pitch*.731),a.dark,M.WOOD)
  2:
   # Shallow pitched glazing with a luminous diffuser behind the mullions.
   var rise=.364
   var slope=atan2(rise,lane)
   var slope_len=Vector2(lane,rise).length()
   a.box(Vector3(0,h-.096,centre),Vector3(.1,.193,span),a.dark,M.METAL)
   for s in [-1.,1.]:
    var axis=Basis(Vector3.BACK,-s*slope)
    for j in n:
     var z=centre+pitch*(j+.5-n*.5)
     var p=Vector3(s*lane*.5,h-.072-rise*.5,z)
     a.part(0,p,Vector3(slope_len,.073,pitch-.048),axis,"c0e3dc" if not alt else "f0dfb8",M.PANEL,1.29)
     a.part(0,p+Vector3(0,-.055,pitch*.5),Vector3(slope_len+.038,.121,.085),axis,a.dark,M.METAL,.0)
    a.box(Vector3(s*lane,h-.302,centre),Vector3(.137,.364,span),a.dark,M.METAL)
    a.box(Vector3(s*lane*.5,h-.126-rise*.5,centre),Vector3(.061,.066,span),a.accent,M.METAL)
  3:
   # Linear track heads. The drop scales with headroom, not floor area.
   for i in n:
    var z=centre+(i+.5-n*.5)*pitch
    var drop=clampf(h*.166,.29,h-2.86)
    if i==0:drop=minf(.21,drop)
    var tilt=.28 if i%2==0 else -.28
    var span0=lane*1.48
    var p=Vector3(0,h-drop,z)
    for s in [-1.,1.]:
     var pin=p+Basis(Vector3.UP,tilt)*Vector3(span0*.42*s,0,0)
     a.rod(pin,pin+Vector3.UP*drop,.012,a.dark)
    a.box(p,Vector3(span0,.14,.097),a.dark,M.METAL,tilt)
    a.strip(p-Vector3.UP*.078,Vector3(span0-.08,.028,.082),a.light_color,2.38,tilt)

func pendants(a,lane,centre,span):
 var count=clampi(floori(span/3.52),2,5)
 var y=maxf(2.84,a.high*.748)
 var r=minf(lane*.72,.981)
 for j in count:
  var z=centre+span*((j+.5)/count-.5)
  var p=Vector3(0,maxf(y,a.high-.43) if j==0 else y,z)
  a.post(Vector3(0,a.high-.049,z),.166,.098,a.dark)
  a.rod(p,Vector3(0,a.high,z),.026,trim)
  if alt:
   for k in 3:
    var pt=p+Vector3.UP*(k*.143)
    var size=Vector3(2.*r-.38*k,.131,.513)
    a.box(pt,size,trim,M.METAL,k*PI/3.)
    a.strip(pt-Vector3.UP*.066,size-Vector3(.066,.105,.066),a.light_color,1.91,k*PI/3.)
  else:
   a.post(p+Vector3.UP*.153,r,.116,trim)
   a.post(p+Vector3.UP*.011,r*.927,.211,a.light_color,M.BASIC,1.51)
   a.post(p-Vector3.UP*.094,r*.74,.074,trim)
   a.post(p-Vector3.UP*.147,r*.57,.073,a.light_color,M.BASIC,1.93)
   for k in 12:
    var phi=TAU*k/12.
    var q=p+Vector3(sin(phi),0,cos(phi))*r*.928
    a.box(q,Vector3(.031,.251,.039),trim,M.METAL,phi)

func lift_wing(a,s,span,space):
 # Furniture starts outside the face of the bank. These trims stay behind
 # the existing 23 cm relief and leave the lift openings and controls alone.
 var h=a.high
 var width=space-.26
 var cx=s*(span+width*.5+.043)
 var z=a.bank_z
 var profile=a.layout if not a.upper else [3,1,0][a.tenant]
 var count=clampi(roundi(width/.206),3,23)
 var pitch=width/count
 if not a.upper and width>2.34 and a.high>=3.89:
  if profile==0:fans(a,cx,width,s)
  elif profile==1:grove(a,cx,width,s)
  else:landscape(a,cx,width,s)
  return
 match profile:
  0:
   a.box(Vector3(cx,h*.5,z+.056),Vector3(width,h-.133,.088),a.rock,M.MARBLE)
   for side in [-1.,1.]:
    a.box(Vector3(cx+side*width*.454,h*.5,z+.107),Vector3(.047,h-.156,.044),trim,M.METAL)
   if width>.96:
    var mid=Vector3(cx,minf(2.02,h*.54),z+.135)
    a.box(mid,Vector3(.306,1.56,.09),a.dark,M.METAL)
    a.strip(mid+Vector3.BACK*.054,Vector3(.127,1.38,.056),a.light_color,1.94)
  1:
   a.box(Vector3(cx,h*.5,z+.049),Vector3(width,h-.129,.073),a.dark,M.WOOD)
   for j in count:
    var x=cx+pitch*(j+.5-count*.5)
    a.box(Vector3(x,h*.5,z+.119),Vector3(pitch*.6,h-.173,.119),a.accent,M.WOOD)
   for j in 3:
    a.box(Vector3(cx,1.17+j*.067,z+.184),Vector3(width,.027,.035),trim,M.METAL)
  2:
   a.box(Vector3(cx,h*.5,z+.069),Vector3(width,h-.137,.107),a.textile,M.TILE)
   for j in count:
    var x=cx+pitch*(j+.5-count*.5)
    var length=h*(.341+.576*pow(sin(PI*(j+.5)/count),2.))
    a.box(Vector3(x,h-.071-length*.5,z+.147),Vector3(pitch*.54,length,.074),a.dark,M.WOOD)
   a.strip(Vector3(cx,.227,z+.148),Vector3(width,.042,.062),a.light_color,1.53)
  3:
   a.box(Vector3(cx,h*.5,z+.033),Vector3(width,h-.137,.052),a.dark,M.METAL)
   for j in count:
    var x=cx+pitch*(j+.5-count*.5)
    var phase=sin(j*.53+.87*a.tenant)
    a.box(Vector3(x,h*.5,z+.102),Vector3(pitch*.757,h-.169,.068),a.accent if j%6==0 else a.rock,M.METAL,clampf(.11/pitch,.12,.59)*phase)
 a.strip(Vector3(s*(span+.037),h*.471,z+.202),Vector3(.032,h*.897,.042),a.light_color,1.84)

func lift_header(a,y,height):
 var w=a.bank_width-.2
 var z=a.bank_z
 var panel=a.dark if a.layout!=1 else a.accent
 var finish=[M.MARBLE,M.WOOD,M.TILE,M.METAL][a.layout]
 a.box(Vector3(0,y,z+.116),Vector3(w,height*1.703,.125),panel,finish)
 var text_height=minf(height*.683,.619)
 var letters=preload("res://scripts/shop_letters.gd")
 var face=letters.written(a.logo) if a.layout==1 else letters.literary()
 a.text3(a.logo,Vector3(0,y+.122*height,z+.199),text_height,M.PAPER,0,w*.58 if a.layout in [1,3] else w-.52,true,face)
 a.text3("升 降 機    /    L I F T S",Vector3(0,y-.466*height,z+.199),minf(.155,height*.221),trim,0,w-.52)
 for s in [-1.,1.]:
  a.box(Vector3(s*(w*.5-.071),y,z+.182),Vector3(.039,height*1.626,.027),trim,M.METAL)
  if a.layout==1 or a.layout==3:
   a.strip(Vector3(s*w*.376,y,z+.181),Vector3(w*.127,.022,.031),a.light_color,1.41)

func lift_directory(a,j,x,cap):
 # Use the active lift options, not a guessed floor count or fictitious tenants.
 # Each caption is one item of the directory. All cars serve every listed floor.
 var slot=a.options[j%a.options.size()]
 var name0=a.CNAME[slot[0]]
 var caption=str(slot[1])+"F   /   "+name0
 if a.count_lifts<a.options.size():
  caption=""
  for option in a.options:
   if not caption.is_empty():caption+="   ·   "
   caption+=["設計","編輯","研究"][option[0]]+" "+str(option[1])+"F"
 var top=minf(cap-.169,a.gallery_y-.681) if a.upper else cap-.169
 var y=(3.06+top)*.5
 var height=minf(.71,top-3.068)
 if height<.218:return
 var z=a.bank_z
 a.box(Vector3(x,y,z+.285),Vector3(2.983,height,.046),a.dark,M.METAL)
 a.text3(caption,Vector3(x,y,z+.317),minf(.239,.53*height),M.PAPER,0,2.567)
 for s in [-1.,1.]:
  a.strip(Vector3(x+1.397*s,y,z+.314),Vector3(.033,.71*height,.019),a.light_color,1.61)

func study_light(a,at,y,length):
 for s in [-1.,1.]:
  var q=at+Vector3(0,y,s*length*.409)
  a.rod(q,Vector3(q.x,a.high,q.z),.014,trim)
 a.box(at+Vector3.UP*y,Vector3(.219,.126,length),a.dark,M.WOOD)
 a.strip(at+Vector3.UP*(y-.07),Vector3(.161,.035,length-.052),a.light_color,2.07)

func sculpture(a,at):
 # The relief emerges from the plinth. Both versions occupy the same pedestal.
 if alt:
  for i in 9:
   var u=i/8.
   var foot=at+Vector3((u-.5)*.786,.704,.118*cos(TAU*u))
   var height=1.21+.453*sin(PI*u)+.18*cos(4.81*u)
   var bend=Vector3(.12*sin(TAU*u),height*.51,.33*cos(PI*u))
   var top=Vector3(-foot.x+at.x,height,.15*sin(PI*u))
   a.beam(foot,foot+bend,.058,.098,a.accent if i%4==0 else trim)
   a.beam(foot+bend,foot+top,.058,.098,a.accent if i%4==0 else trim)
 else:
  a.post(at+Vector3.UP*1.475,.054,1.57,a.dark)
  for i in 21:
   var t=i/20.
   var size=Vector3(.316+.836*sin(PI*t),.037,.231)
   a.box(at+Vector3.UP*(.726+1.546*t),size,trim if i%3!=1 else a.accent,M.METAL,PI*1.32*t)

func office_islands(a,side,centre):
 # Large floor plates can otherwise put both furniture groups outside the
 # entrance view. Leave a clear central lane and an unobstructed lift queue.
 var x=clampf(a.wide*.295,4.31,5.61)
 var p=Vector3(side*x,0,centre+.27)
 var skin=[M.MARBLE,M.WOOD,M.TILE,M.METAL][a.layout]
 a.block(p+Vector3.UP*.465,Vector3(2.96,.93,.788),a.dark,skin)
 a.box(p+Vector3.UP*.968,Vector3(3.08,.081,.924),a.cream,M.MARBLE)
 a.strip(p+Vector3(0,.914,.411),Vector3(2.88,.025,.036),a.light_color,1.69)
 for i in 19:
  a.box(p+Vector3((i-9)*.147,.437,.411),Vector3(.103,.793,.059),a.accent,skin)
 a.box(p+Vector3(0,.567,.461),Vector3(2.21,.355,.066),a.dark,M.METAL)
 a.text3("訪 客 登 記    /    R E C E P T I O N",p+Vector3(0,.568,.511),.122,M.PAPER,0,1.981)
 a.monitor(p+Vector3(-side*.472,1.011,0),PI)
 a.magazines(p+Vector3(side*.873,1.009,.126),.081,3)
 a.visitor("yan",p+Vector3(0,0,-.81),0,"host",2)
 var q=Vector3(-side*x,0,centre)
 a.box(q+Vector3.UP*.005,Vector3(3.08,.018,3.55),a.rock,M.FABRIC)
 a.salon(q+Vector3(0,.014,-1.105),0,3,a.textile,a.accent,"chi","article")
 a.table_low(q+Vector3(0,.014,.172),.882,a.cream)
 a.salon(q+Vector3(side*.689,.014,1.163),PI+.31*side,1,a.accent,a.dark)
 a.plant(q+Vector3(-side*1.026,.014,1.116),1.36,a.dark)

# Carved contour panels follow the lift return, with a thin lit sky between
# overlapping timber ridges. Keep the relief inside the 22 cm lift reveal.
func landscape(a,cx,w,side):
 var z=a.bank_z
 var h=a.high
 var warm=a.layout==1 or (a.layout==3 and alt)
 var sky="f4d7a2" if warm else "bcd5cc"
 var colors=["c89162","8b4c35","482c2a"] if warm else ["679495","29616a","123a41"]
 var frame="5c3527" if warm else "183034"
 var height=minf(h*.754,w*1.03)
 var base_y=(h-height)*.44
 var y=base_y+height*.5
 var mid=Vector3(cx,y,z)
 a.box(mid+Vector3.BACK*.062,Vector3(w-.026,height+.224,.093),frame,M.WOOD)
 var span=w-.243
 a.box(mid+Vector3.BACK*.12,Vector3(span,height,.046),sky,M.PANEL,.0,.36)
 var rad=minf(span,height)*.155
 var sun=mid+Vector3(side*span*.183,height*.208,.151)
 if side>0:a.part(1,sun,Vector3(rad*2.,.01,rad*2.),Basis(Vector3.RIGHT,PI*.5),"ffd28e" if warm else "fff1c7",M.BASIC,1.37)
 # Profile variations are sampled independently on either side of the lifts.
 if side<0:
  for j in 5:
   var p=mid+Vector3(span*(j-2)*.12,height*(.26+.08*sin(j*1.27)),.182)
   for s in [-1.,1.]:
    var wing=p+Vector3(s*rad*.35,rad*.17,0)
    a.rod(p,wing,.021,frame)
    a.rod(wing,wing+Vector3(s*rad*.246,-rad*.053,0),.016,frame)
 var n=clampi(roundi(span*12.),28,76)
 var pitch=span/n
 for i in n:
  var u=(i+.5)/n
  var x=cx+span*(u-.5)
  var v=(u-.5)*side
  for layer in 3:
   var phase=v*7.+layer*1.48+side*.56
   var ridge=.492-.135*layer+.091*cos(phase)+.036*sin(phase*2.47)+.018*cos(phase*5.)+.038*v
   var rise=height*ridge
   var pt=Vector3(x,base_y+rise*.5,z+.163+.016*layer)
   a.box(pt,Vector3(pitch*.998,rise,.014),colors[layer],M.WOOD if warm else M.PANEL,.0,.116)
   if layer==1:a.box(pt+Vector3.UP*(rise*.5),Vector3(pitch,.023,.018),"e4af6a",M.METAL,.0,.73)
 for s in [-1.,1.]:
  a.box(mid+Vector3(s*(span*.5+.028),0,.157),Vector3(.055,height+.134,.106),trim,M.METAL)
  a.strip(mid+Vector3(0,s*(height*.5+.017),.155),Vector3(span,.032,.071),"ffe1ad",1.29)
 a.box(Vector3(cx,.193,z+.092),Vector3(w-.042,.381,.159),frame,M.MARBLE)

# Folded brass leaves sweep from the vestibule towards the lifts. Each
# pendant hangs from its own ceiling pin. The middle stays clear of signs.
func flight(a,lane,centre,span):
 var count=clampi(roundi(span*1.47),14,27)
 var width=minf(a.wide*.394,4.6)
 var reach=span*.636
 var h=a.high
 for i in count:
  var u=float(i)/(count-1)
  var phi=TAU*u
  var x=width*(.54*sin(phi+.71)+.31*cos(2.7*phi))
  var z=centre+(u-.5)*reach
  var drop=(h-2.92)*(.459+.257*sin(1.77*phi-.51)+.102*cos(phi*4.))
  var y=h-.352-drop*minf(1.,.53+1.29*u)
  var p=Vector3(x,y,z)
  var turn=.711*sin(phi*1.5)+.38*cos(3.*phi)
  var spin=Basis(Vector3.UP,turn)
  var span0=.39+.246*pow(sin(2.*phi),2.)
  var tilt=.244+.36*sin(i*1.67)
  var top=Vector3(x,h-.104,z)
  a.rod(p,top,.008,trim)
  a.post(top,.049,.224,trim)
  for s in [-1.,1.]:
   var joint=p+spin*Vector3(span0*s,span0*tilt,-.133)
   var tip=joint+spin*Vector3(span0*s*.74,.18-.06*cos(i),-.192)
   a.beam(p,joint,.283,.047,"c48e4c",M.METAL,.227)
   a.beam(joint,tip,.159,.032,trim,M.METAL,.316)
   a.beam(p-Vector3.UP*.027,joint-Vector3.UP*.027,.202,.015,"ffdc9d",M.BASIC,1.63)
   a.beam(joint-Vector3.UP*.023,tip-Vector3.UP*.023,.11,.013,"fff6d9",M.BASIC,1.54)
  a.part(2,p-Vector3.UP*.048,Vector3(.139,.147,.233),spin,"ffe9bf",M.BASIC,2.46)
 for s in [-1.,1.]:
  var x=s*lane*.898
  a.strip(Vector3(x,h-.119,centre),Vector3(.043,.047,span),a.light_color,1.47)
  a.box(Vector3(x,h-.046,centre),Vector3(.117,.11,span),trim,M.METAL)
  a.lamp(Vector3(x,h*.664,centre+.233*span*s),"ffdeae",.72,5.81,false,.029)

func lanterns(a,lane,centre,span):
 # A constellation of ribbed lanterns replaces the continuous ceiling grid.
 var h=a.high
 for i in 13:
  var u=i/12.
  var phi=i*2.4
  var x=lane*.648*sin(phi)
  var z=centre+(u-.5)*span*.679
  var len0=.44+.28*(.5+.5*cos(phi))
  var y=h-.694-(h-3.72)*(.42+.39*sin(phi*.541))
  var p=Vector3(x,y,z)
  var r=.158+.08*pow(cos(i*.88),2.)
  a.rod(p,Vector3(x,h,z),.011,trim)
  a.post(p,r,len0,"ffdfa1",M.BASIC,1.54)
  for s in [-1.,1.]:
   a.post(p+Vector3.UP*s*(len0*.5),r*1.053,.041,a.dark)
  for j in 9:
   var v=Vector3(cos(j*TAU/9.),0.,sin(j*TAU/9.))*r
   a.post(p+v,.011,len0,trim)
 a.lamp(Vector3(0,h*.68,centre),"ffce8a",1.28,5.1,false,.063)

func fans(a,x,w,side):
 var h=a.high
 var z=a.bank_z+.089
 var navy="102e3d" if alt else "164140"
 var bronze="d7a467" if alt else "b99c70"
 var ctr=Vector3(x,h*.5,z)
 a.box(ctr,Vector3(w,h-.09,.117),navy,M.MARBLE)
 for s in [-1.,1.]:
  a.box(ctr+Vector3(s*(w*.5-.131),0,.08),Vector3(.038,h-.21,.059),bronze,M.METAL)
 # Paired Art Deco sunbursts sit flush against the stone panel.
 for row in 3:
  var at=Vector3(x+side*w*(.17-.17*row),h*(.14+.22*row),z+.083+.016*row)
  var r=minf(w*(.28 if row!=1 else .407),h*.295)
  for i in 23:
   var phi=PI*i/22.
   var dir=Vector3(cos(phi),sin(phi),0)
   var edge=at+r*dir
   a.rod(at+dir*r*.16,edge,.013 if i%3 else .022,bronze)
   if i<22:
    var b=Vector3(cos(phi+PI/22.),sin(phi+PI/22.),0)
    for scale in [.921,1.]:
     a.rod(at+dir*r*scale,at+b*r*scale,.014,bronze)
  a.part(1,at+Vector3.BACK*.012,Vector3(r*.379,.048,r*.379),Basis(Vector3.RIGHT,PI*.5),a.light_color,M.BASIC,1.26)
 a.strip(ctr+Vector3(0,h*.452,.071),Vector3(w-.29,.033,.053),"ffda9c",1.49)

func grove(a,cx,w,side):
 var h=a.high
 var z=a.bank_z+.09
 var bg="e1cda5" if alt else "c3bd96"
 a.box(Vector3(cx,h*.5,z),Vector3(w,h-.18,.127),a.dark,M.WOOD)
 var n=clampi(roundi(w/1.18),3,8)
 var pitch=(w-.32)/n
 for j in n:
  var x=cx+pitch*(j+.5-n*.5)
  a.box(Vector3(x,h*.529,z+.072),Vector3(pitch-.038,h*.782,.032),bg,M.FABRIC,0,.27)
  var start=Vector3(x-side*pitch*.131,h*.139,z+.111)
  var tilt=sin(j*2.74+side)*.22
  var segments=6+posmod(j*7+int(side),5)
  var unit=(h*.762)/10.
  for i in segments:
   var end=start+Vector3(tilt*unit*.83,unit,0)
   a.rod(start,end,.043-.018*i/10.,"3c5842",M.WOOD)
   a.rod(end-Vector3.UP*.03,end,.047,"577447")
   if i>1 and i%2==j%2:
    var dir=1. if i%4<2 else -1.
    var twig=end+Vector3(dir*pitch*.286,unit*.379,.011)
    a.rod(end,twig,.014,"315549")
    for v in 4:
     var ang=dir*(.61+v*.51)
     var axis=Basis(Vector3.BACK,-ang)
     var size=minf(pitch*.318,.387)
     var point=twig+axis.y*size*.44
     a.part(2,point,Vector3(size*.226,size,.027),axis,["325551","537454","708459","38573f"][v],M.FABRIC,.11)
   start=end
 a.strip(Vector3(cx,h*.92,z+.093),Vector3(w-.178,.042,.066),"ffd9a1",1.91)
 a.box(Vector3(cx,h*.139,z+.097),Vector3(w-.186,.112,.077),trim,M.METAL)

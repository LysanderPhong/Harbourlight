extends "res://scripts/interior.gd"
# A separate instance stream for the changeable fittings. Never allocate
# indices in the parent floor's irradiance atlas or add collision bodies.
const INKS=["234953","863f32","466151","363e69","925d35","354347"]
const RUGS=["859698","c09c7e","b3ae90","9591a4","92715b","85918a"]
const LACQUER=["433332","664431","886442","3b2b2a","633b28","423931"]
const ART_TITLES=["帆影","暮港","荷塘"]
const EDITIONS=["西環碼頭","電車街景","維港兩岸","西九漫步","上環櫥窗","維港散步","九龍天際線","海濱步道"]

static func house(scene):
 var tag=scene.suites.tag
 if tag<=0 and scene.building_data.size()>5:tag=int(scene.building_data[5])
 if tag in [120833435,152073879]:return 0
 if tag<=0:tag=scene.hotel.address.hash()
 return 1+posmod(tag^(tag>>6),5)

func attach(host):
 host.add_child(self)
 g=host.g
 surface=host.surface.duplicate()
 surface.set_shader_parameter("use_gather",false)

func ceiling_light(at:Vector3,style:int,tone:String):
 # Three fixture constructions: opal glass mobile, silk drum, brass louvers.
 post(at-Vector3.UP*.045,.145,.09,tone,METAL)
 if style==0:
  post(at-Vector3.UP*.149,.013,.182,BRASS)
  for j in 5:
   var a=j*TAU/5.
   var arm=Vector3(cos(a),0.,sin(a))*.37
   var knot=at-Vector3.UP*.22
   var end=knot+arm-Vector3.UP*(.17+.23*(j%3))
   rod(knot,knot+arm,.012,BRASS)
   rod(knot+arm,end,.009,BRASS)
   post(end,.054,.092,BRASS)
   part(2,end-Vector3.UP*.149,Vector3(.24,.265,.24),Basis.IDENTITY,"ffe7bf",PANEL,1.52)
 elif style==1:
  var drum=at-Vector3.UP*.683
  rod(at,drum,.014,BRASS)
  post(drum,.421,.393,"ffd8a5",FABRIC,.79)
  post(drum-Vector3.UP*.198,.384,.021,"ffedcf",PANEL,1.63)
  for j in 32:
   var a=j*TAU/32.
   post(drum+Vector3(cos(a),0.,sin(a))*.421,.007,.403,tone,WOOD)
  for dy in [-.21,.205]:post(drum+Vector3.UP*dy,.435,.027,BRASS)
 else:
  var c=at-Vector3.UP*.57
  rod(at,c,.015,BLACK)
  post(c,.213,.38,"fff1d1",FABRIC,1.3)
  for k in 7:
   post(c+Vector3.UP*(k-3)*.067,.27+.165*cos((k-3)*.42),.022,BRASS if k%2 else tone,METAL)

func guest(floor0,home):
 attach(floor0)
 for i in 3:
  var family=(home+i)%INKS.size()
  var tone=INKS[family]
  var style=(home+i)%3
  var a=floor0.EDGES[i]+.094
  var end=floor0.EDGES[i+1]-.094
  var x=floor0.e.hotel.AXES[i]
  var desk=Vector3(end-2.339,3.54,-9.4)
  ceiling_light(desk,style,tone)
  vanity(a,tone,style)
  if i==2:moon_gate(x-.596,tone,style)
  else:reading_desk(a,tone,style)
  # Recessed wood and brass around the long print, facing the bed.
  var frame=Vector3(a+.23,2.793,-5.519)
  wall_print(frame,PI*.5,3.49,.935,style,home*3+i)
  for s in [-1.,1.]:
   box(frame+Vector3(.003,.48*s,0.),Vector3(.017,.017,3.543),BRASS,METAL)
   box(frame+Vector3(.003,0.,1.762*s),Vector3(.017,.967,.017),BRASS,METAL)
   # Small framed woven headboard returns with a recessed side light.
   var z=-5.519+s*2.235
   box(Vector3(a+.106,1.634,z),Vector3(.173,3.252,.121),LACQUER[home],WOOD)
   strip(Vector3(a+.197,1.681,z),Vector3(.016,2.953,.017),"ffce85",1.28)
  # Feather the ceiling over the bed, leaving the lamps and curtains free.
  var count0=[9,3,14][style]
  for k in count0:
   var z=lerpf(-7.523,-3.514,float(k)/(count0-1))
   var half=1.46 if style!=2 else 1.25+.238*sin(PI*k/(count0-1))
   if absf(z+5.316)<.232:half=minf(half,(x-a-.688)*.5)
   var point=Vector3(a+.44+half,3.489,z)
   box(point,Vector3(2.*half,.105,.127 if style==0 else .062),LACQUER[home],WOOD)
   if style==1 or k in [0,count0-1]:
    strip(point-Vector3.UP*.055,Vector3(2.*half-.08,.013,.027),"ffe6bb",1.32)
  # Inlaid band at the foot, above the original rug's woven edge.
  for k in 16:
   var c=Vector3(a+3.79,.026,-7.502+k*.262)
   if style==0:
    box(c,Vector3(.157,.004,.157),tone,FABRIC,PI*.25)
    box(c+Vector3.UP*.003,Vector3(.085,.003,.085),RUGS[family],FABRIC,PI*.25)
   elif style==1:
    box(c,Vector3(.423,.004,.031),tone,FABRIC,.35 if k%2 else -.35)
   else:
    box(c,Vector3(.334 if k%3 else .579,.004,.097),tone,FABRIC)
  # A framed title card, clear of the moving door, identifies the room.
  box(Vector3(x-2.066,1.613,.132),Vector3(.812,.844,.052),LACQUER[home],WOOD)
  box(Vector3(x-2.066,1.613,.163),Vector3(.766,.795,.019),"e4d4b9",PANEL)
  text3(ART_TITLES[style],Vector3(x-2.066,1.681,.179),.211,tone,0.,.676,false)
  text3("香 港    /    0"+str(1+style),Vector3(x-2.066,1.396,.179),.064,tone,0.,.63,false)
 bake()

func vanity(a,tone,style):
 # Flush mirror fittings sit above the vanity's existing collision box.
 for side in [-1.,1.]:
  var p=Vector3(a+.082,1.719,-1.43+.859*side)
  box(p,Vector3(.153,1.363,.079),tone,METAL)
  strip(p+Vector3(.081,0.,0.),Vector3(.016,1.162,.041),"ffdeb0",1.33)
  for dy in [-.612,.612]:box(p+Vector3(.083,dy,0.),Vector3(.017,.072,.086),BRASS,METAL)
 for k in 3:
  var q=Vector3(a+.634,.467,-2.011+k*.617)
  box(q,Vector3(.029,.769,.596),tone,WOOD if style==0 else PANEL)
  box(q+Vector3(.024,.296,0.),Vector3(.027,.021,.217),BRASS,METAL)
  if style==2:
   for j in 9:box(q+Vector3(.017,.0,(j-4)*.059),Vector3(.008,.711,.007),BRASS,METAL)
 # Wall-mounted mixer above the stone basin.
 box(Vector3(a+.137,1.239,-1.41),Vector3(.232,.116,.193),BRASS,METAL)
 rod(Vector3(a+.174,1.241,-1.41),Vector3(a+.364,1.241,-1.41),.022,BRASS)
 post(Vector3(a+.364,1.22,-1.41),.022,.067,BRASS)

func reading_desk(a,tone,style):
 var foot=Vector3(a+.421,.732,-9.277)
 post(foot+Vector3.UP*.019,.132,.037,tone,MARBLE)
 var elbow=foot+Vector3(-.09,.389,0.)
 var head=foot+Vector3(.183,.606,.139)
 rod(foot,elbow,.014,BRASS)
 rod(elbow,head,.012,BRASS)
 part(2,elbow,Vector3.ONE*.053,Basis.IDENTITY,BRASS,METAL,.0)
 if style==1:
  part(2,head,Vector3.ONE*.229,Basis.IDENTITY,"ffdcaf",PANEL,.97)
 else:
  post(head,.159,.113,tone,METAL)
  post(head-Vector3.UP*.061,.153,.012,"ffe6bc",PANEL,1.17)

func moon_gate(x,tone,style):
 # The suite has a free-standing timber screen beside the bath.
 var p=Vector3(x,1.583,-7.056)
 var axis=Basis(Vector3.RIGHT,PI*.5)
 part(1,p,Vector3(1.295,.061,1.295),axis,BRASS,METAL,0.)
 part(1,p+Vector3.BACK*.034,Vector3(1.213,.034,1.213),axis,tone,PANEL,.0)
 for j in 12:
  var az=TAU*j/12.+style*.144
  var tip=Vector3(sin(az),cos(az),0.)
  var loc=p+tip*.316+Vector3.BACK*.067
  part(2,loc,Vector3(.119,.491,.039),Basis(Vector3.FORWARD,az+.292),BRASS,METAL,.112)
 part(1,p+Vector3.BACK*.081,Vector3(.211,.061,.211),axis,"e4be81",METAL,.156)

func office(w,tenant,variant):
 attach(w)
 var kind=(tenant+variant)%3
 var metal=BRASS if w.role!=2 else SILVER
 var trim=LACQUER[variant]
 var center=w.reception
 var rear=center+Vector3(0.,0.,-1.671 if w.large else -1.219)
 emblem(w,rear+Vector3(1.488,w.ht*.5+.191,.112),metal)
 partitions(w)
 workbench(w,variant)
 conference(w)
 # Reception portal and the independently lit reveal along its sides.
 for s in [-1.,1.]:
  var upright0=rear+Vector3(s*2.214,w.ht*.5,.101)
  box(upright0,Vector3(.197,w.ht,.038),trim,WOOD)
  for k in 3:
   box(upright0+Vector3((k-1)*.059,0.,.03),Vector3(.017,w.ht,.041),metal,METAL)
  strip(upright0+Vector3(-s*.107,0.,.018),Vector3(.017,w.ht-.31,.026),"ffdb9d",1.22)
  var cheek=center+Vector3(s*1.552,.524,.477)
  if kind==0:
   for k in 5:box(cheek+Vector3(0.,(k-2)*.157,0.),Vector3(.529,.054,.048),w.brand,PANEL)
  elif kind==1:
   box(cheek,Vector3(.539,.914,.062),trim,WOOD)
   for k in 3:box(cheek+Vector3((k-1)*.142,0.,.045),Vector3(.017,.887,.039),metal,METAL)
  else:
   for k in 3:
    var slat=cheek+Vector3((k-1)*.156,0.,.0)
    beam(slat+Vector3(-.067,.406,0),slat+Vector3(.067,-.406,0),.063,.05,w.brand,PANEL)
 # A project exhibition on the back of the reception wall. Only 12 cm
 # from the partition, clear of the most compact suite's desk chairs.
 var p=rear+Vector3(0.,1.621,-.117)
 box(p,Vector3(4.17,1.922,.069),trim,WOOD)
 box(p+Vector3(0.,.115,-.04),Vector3(4.063,1.483,.029),"e6dac2",PANEL)
 var scene=[3,1,4,0,2,0,1,3][tenant]
 wall_print(p+Vector3(0.,.115,-.059),PI,3.932,1.354,scene,tenant*7+variant)
 text3(EDITIONS[tenant]+"    /    "+w.company[4],p+Vector3(0.,-.776,-.042),.128,PAPER,PI,3.802)
 box(p+Vector3(0.,.997,-.05),Vector3(4.191,.063,.173),metal,METAL)
 strip(p+Vector3(0.,.964,-.104),Vector3(4.01,.012,.047),"ffe5b0",1.69)
 # Set off the waiting area with a low woven inset and a pendant.
 var wait_yaw=w.lounge.basis.get_euler().y
 var rug=w.lounge*Vector3(.0,.023,.536)
 box(rug,Vector3(3.114,.012,2.121),RUGS[variant],FABRIC,wait_yaw)
 for s in [-1.,1.]:
  for k in 2:
   box(rug+w.lounge.basis.z*(.952+k*.05)*s+Vector3.UP*.008,Vector3(2.951,.003,.021),w.brand,FABRIC,wait_yaw)
   box(rug+w.lounge.basis.x*(1.4+k*.046)*s+Vector3.UP*.008,Vector3(.023,.003,2.061),w.brand,FABRIC,wait_yaw)
 ceiling_light(w.lounge*Vector3(0.,w.ht,1.087),kind,w.brand)
 bake()

# Slatted lounge dividers, industry-specific suspended lighting and soft
# panels attach to the actual furniture frames, never to the room origin.
func partitions(w):
 var wait:Transform3D=w.lounge
 var face=wait.basis.get_euler().y
 if w.role==0 or w.role==3:
  var pos=wait*Vector3(0.,0.,-.59)
  for j in 15:
   var x=(j-7)*.167
   var height=w.ht if w.role==0 else 1.69+.423*cos(j*.443)
   var p=pos+wait.basis.x*x
   box(p+Vector3.UP*(height*.5),Vector3(.078,height,.147),w.wood,WOOD,face+.315)
   box(p+Vector3.UP*(height-.068),Vector3(.081,.074,.15),BRASS,METAL,face+.315)
  if w.role==3:
   box(pos+Vector3.UP*.57,Vector3(2.418,1.14,.058),w.brand,FABRIC,face)
  else:
   strip(pos+Vector3.UP*(w.ht-.121)+wait.basis.z*.105,Vector3(2.441,.024,.046),"ffdb9e",1.3,face)
 elif w.role==1:
  # A display rack at the side of the waiting bench, kept within its
  # solid end panel to leave the entrance clear.
  var at=wait*Vector3(-1.155,.0,-.186)
  for j in 3:
   var pt=at+Vector3.UP*(.742+j*.374)
   box(pt,Vector3(.224,.036,.455),w.wood,WOOD,face)
   for k in 5:
    var point=pt+wait.basis.z*(k-2)*.074
    box(point+Vector3.UP*.167,Vector3(.198,.296,.061),INKS[(j+k)%6],PANEL,face)
    box(point+Vector3.UP*.212-wait.basis.x*.101,Vector3(.008,.067,.048),PAPER,PANEL,face)
  for s in [-1.,1.]:
   var p=at+wait.basis.z*s*.228
   rod(p+Vector3.UP*.661,p+Vector3.UP*1.854,.019,BRASS)
 for bay in w.banks:
  if bay.project:continue
  var t:Transform3D=bay.pose
  var az:float=bay.yaw
  var n=3 if w.large else 2
  var length=n*bay.pitch
  if w.role==3:
   # Felt wings at the end of each pod separate the consultation bays.
   for end in [-1.,1.]:
    var at=t*Vector3(end*(length*.5+.029),.0,.0)
    box(at+Vector3.UP*.691,Vector3(.058,1.382,1.508),w.brand,FABRIC,az)
    for k in range(-4,5):
     box(at+t.basis.z*.167*k+Vector3.UP*.621,Vector3(.068,1.197,.029),w.wood,WOOD,az)
    box(at+Vector3.UP*1.402,Vector3(.072,.042,1.517),BRASS,METAL,az)
  if w.role==2:
   # Long cool-white task lights pick out the rows of trading desks.
   var lens=t.origin+Vector3.UP*2.276
   for s in [-1.,1.]:
    var hook=lens+t.basis.x*s*(length*.5-.17)
    rod(hook,hook+Vector3.UP*(w.ht-2.276),.013,CHARCOAL)
   box(lens,Vector3(length,.113,.273),CHARCOAL,METAL,az)
   strip(lens-Vector3.UP*.059,Vector3(length-.08,.018,.228),"d9f4ff",1.62,az)
  elif w.role==1 and bay.row:
   for k in n:
    var x=(k-(n-1)*.5)*bay.pitch
    var at=t*Vector3(x,1.383,.0)
    for s in [-1.,1.]:
     post(at+t.basis.x*s*.483-Vector3.UP*.224,.016,.322,BRASS)
    box(at,Vector3(1.091,.36,.094),w.wood,WOOD,az)
    for j in 8:
     var pt=at+t.basis.x*(j-3.5)*.119
     box(pt,Vector3(.112,.31,.151),INKS[j%6],PANEL,az)
     box(pt+Vector3.UP*.044,Vector3(.082,.118,.156),PAPER,PANEL,az)

func emblem(w,c,metal):
 # Full-height niche on the public face of reception. Keep the company
 # lettering, desk monitor and the member of staff to the left of it.
 var h=w.ht-.591
 box(c,Vector3(.964,h,.061),w.wood,WOOD)
 for s in [-1.,1.]:
  strip(c+Vector3(s*.481,0.,.041),Vector3(.018,h-.024,.017),"ffcf84",1.12)
 var at=c+Vector3(0.,.0,.055)
 match w.role:
  0:
   # Stepped architectural model on a stone plinth.
   box(at+Vector3(0.,-.723,.054),Vector3(.821,.076,.236),"c7b496",MARBLE)
   for j in 5:
    var rise=[.597,.956,1.341,1.476,.807][j]
    var pt=at+Vector3((j-2)*.152,-.686,.033)
    box(pt+Vector3.UP*rise*.5,Vector3(.127,rise,.127),PAPER,PANEL)
    for k in range(1,int(rise/.087)):
     box(pt+Vector3(.0,k*.087,.066),Vector3(.107,.013,.01),w.brand,METAL)
  1:
   # Actual proof artwork from the press, displayed on brass picture rails.
   for s in [-1.,1.]:
    var page=at+Vector3(0.,.525*s,.0)
    box(page,Vector3(.723,.919,.057),PAPER,PANEL)
    w.print_proof(page+Vector3(0.,.0,.033),.672,0.,2,w.index+int(s>0.))
    box(page+Vector3(0.,-.464,.027),Vector3(.806,.038,.096),metal,METAL)
  2:
   for j in 9:
    var span=.291+1.267*pow(sin(j*.327+.1),2.)
    var pt=at+Vector3(.091*(j-4),.111*(j-4),.033)
    box(pt,Vector3(.042,span,.115),metal,METAL)
    strip(pt+Vector3(0.,span*.29,.061),Vector3(.041,.167,.01),"ffe0a8",1.24)
  3:
   for j in 4:
    var a=at+Vector3(-.362,-.949+j*.479,.053)
    var z=a+Vector3(.724,.479,0.)
    beam(a,z,.056,.064,metal)
    beam(a+Vector3(.724,0.,-.059),z-Vector3(.724,0.,.059),.056,.064,BRASS)
    part(2,a,Vector3(.081,.081,.081),Basis.IDENTITY,BRASS,METAL,.13)

func workbench(w,variant):
 var n=3 if w.large else 2
 var desk=w.banks[0]
 var pitch:float=desk.pitch
 var az:float=desk.yaw
 var span=n*pitch
 var t:Transform3D=desk.pose
 var c=t.origin
 var y=2.223
 # The new elements all sit on the centre divider or hang above a desk.
 if w.role==2:
  # Continuous row of dual-sided research terminals above the keyboard
  # stations. Both sides are readable, even when the room is entered aft.
  box(c+Vector3.UP*1.45,Vector3(span-.128,.047,.077),BLACK,METAL,az)
  for j in n:
   var pt=t*Vector3((j-(n-1)*.5)*pitch,1.689,0.)
   post(pt-Vector3.UP*.346,.032,.469,SILVER)
   box(pt,Vector3(1.243,.497,.087),BLACK,METAL,az)
   for side in [-1.,1.]:
    var yaw=.0 if side>0 else PI
    preload("res://scripts/display_finish.gd").lcd(w,pt+Vector3(0.,.0,side*.049),yaw,1.203,.451,11,(variant+j+int(side>0.))%6)
  return
 for s in [-1.,1.]:
  var joint=t*Vector3((span*.5-.297)*s,y,0.)
  rod(joint,Vector3(joint.x,w.ht,joint.z),.012,BLACK)
  box(joint,Vector3(.084,.067,1.329),CHARCOAL,METAL,az)
  strip(t*Vector3(0.,y-.041,s*.566),Vector3(span-.352,.035,.076),"ffefcb",1.55,az)
 if w.role==0:
  for j in 7:
   var p=t*Vector3(.0,y+.061,(j-3)*.194)
   box(p,Vector3(span-.115,.104,.082),w.wood,WOOD,az)
  for s in [-1.,1.]:
   var pt=t*Vector3((span*.5-.113)*s,.779,.172*s)
   post(pt+Vector3.UP*.134,.095,.268,w.brand,METAL)
   for j in 4:
    post(pt+t.basis*Vector3((j%2-.5)*.057,.233,(j/2-.5)*.057),.026,.459+.083*sin(j*1.76),PAPER,PANEL)
 else:
  box(c+Vector3.UP*(y+.069),Vector3(span-.132,.073,1.14),w.wood,WOOD,az)
  for j in n:
   var pt=t*Vector3((j-(n-1)*.5)*pitch,1.637,0.)
   if w.role==1:
    rod(pt+Vector3.UP*.28,pt+Vector3.UP*.623,.013,BRASS)
    box(pt,Vector3(1.121,.682,.057),w.brand,FABRIC,az)
    for side in [-1.,1.]:
     for k in 2:
      var sheet=pt+Vector3((k-.5)*.503,0.,.034*side)
      w.print_proof(sheet,.448,.0 if side>0 else PI,2,j+k+variant)
      box(sheet+Vector3(0.,.293,.014*side),Vector3(.067,.045,.022),BRASS)
   else:
    for k in 5:
     var p=pt+t.basis*Vector3((k-2)*.191,.246,0.)
     box(p,Vector3(.155,.695-.066*(k%3),.241),[w.brand,RUGS[variant],w.wood][k%3],FABRIC,az)

# Acoustic fins over the long axis, aligned to the two existing pendants.
# Leave the fixture stems and the glazing clear even on compact floors.
func acoustic(w,t,yaw):
 var half=w.board_length*.5
 for edge in [-1.,1.]:
  var corner=t*Vector3(0.,-.775,edge*1.991)
  box(corner,Vector3(half*2.+.84,.007,.062),w.brand,FABRIC,yaw)
  var x0=half+.42
  box(t*Vector3(x0*edge,-.775,0.),Vector3(.062,.007,4.046),w.brand,FABRIC,yaw)
  var y=w.ht-.795
  var span=half*2.+.238
  var bar=t*Vector3(0.,y-.136,edge*.83)
  box(bar,Vector3(span,.067,.083),w.wood,METAL,yaw)
  for x in [-half+.21,half-.21]:
   var p=bar+t.basis.x*x
   rod(p,p+Vector3.UP*.136,.016,BRASS)
  var n=19 if w.role==0 else 9 if w.role==1 else 3 if w.role==2 else 12
  for j in n:
   var pos=(float(j)+.5)/n
   var center=t*Vector3((pos-.5)*span,y-.174,.846*edge)
   var across=span/n
   match w.role:
    0:
     var drop=.114+.23*pow(sin(pos*PI*2.+edge*.4),2.)
     box(center-Vector3.UP*drop*.5,Vector3(across*.53,drop,1.146),"b88a60",WOOD,yaw)
    1:
     var turn=t.basis*Basis(Vector3.FORWARD,.21*edge)
     part(0,center-Vector3.UP*.121,Vector3(across*.963,.086,1.217),turn,"cead87" if j%3 else w.brand,FABRIC,.0)
    2:
     box(center-Vector3.UP*.08,Vector3(across-.036,.192,1.067),"273c4c",PANEL,yaw)
     strip(center-Vector3.UP*.182+t.basis.z*edge*.49,Vector3(across-.061,.016,.051),"d3eaff",1.5,yaw)
    3:
     var d=.175 if j%2 else .289
     box(center-Vector3.UP*d*.5,Vector3(across*.86,d,.813 if j%2 else 1.14),w.brand if j%2 else w.wood,FABRIC,yaw)
   if w.role==1:
    var hook=center+Vector3.UP*.038
    rod(hook,hook-Vector3.UP*.169,.014,BRASS)
 # One continuous rounded client table, a review table with a removable
 # architectural model, a proofing surface or a recessed trading console.
 if w.role==3:
  for s in [-1.,1.]:
   var c=t*Vector3(s*(half-.541),-.057,0.)
   post(c,w.board_width*.5,.106,"825b39" if w.studio==3 else "765742",WOOD)
   post(c-Vector3.UP*.027,w.board_width*.5+.005,.011,BRASS)
 elif w.role==0:
  var base=t*Vector3(1.214,.026,.0)
  box(base,Vector3(1.02,.052,.506),"45666d",PANEL,yaw)
  for j in 6:
   var h=.135+.314*pow(sin(j*.966),2.)
   var at=base+t.basis.x*(j-2.5)*.146
   box(at+Vector3.UP*(.026+h*.5),Vector3(.121,h,.188),PAPER,PANEL,yaw)
   for k in floori(h/.06):
    box(at+Vector3.UP*(.053+.06*k),Vector3(.123,.016,.191),"acc4c6",PANEL,yaw)
 elif w.role==1:
  for s in [-1.,1.]:
   var at=t*Vector3(s*(half-.347),.008,.0)
   box(at,Vector3(.546,.016,.73),PAPER,PANEL,yaw)
   w.print_proof(at+Vector3.UP*.013,.505,yaw,3,int(s>0))
 else:
  for j in 4:
   var at=t*Vector3(.683+j*.274,.006,.0)
   box(at,Vector3(.249,.011,.226),BLACK,METAL,yaw)
   for s in [-1.,1.]:
    box(at+Vector3(0.,.008,s*.051),Vector3(.169,.007,.017),SILVER,METAL,yaw)
 # Narrow inset at the table edge, leaving the original papers visible.
 for s in [-1.,1.]:
  box(t*Vector3(0.,.002,s*(w.board_width*.5-.044)),Vector3(2.*half-(1.135 if w.role==3 else .12),.004,.014),BRASS if w.role!=2 else SILVER,METAL,yaw)

func conference(w):
 # A low confidence monitor shares this suite's presentation state, never
 # another wing's. Its base and the conference puck use the free table axis.
 var t:Transform3D=w.meeting_frame
 t.origin.y=.795
 var yaw=t.basis.get_euler().y
 acoustic(w,t,yaw)
 var at=t*Vector3(-.696,.0,0.)
 box(at+Vector3.UP*.017,Vector3(.384,.034,.225),BLACK,METAL,yaw)
 post(at+Vector3.UP*.085,.024,.118,SILVER)
 var screen=at+Vector3.UP*.241
 var angle=t.basis*Basis(Vector3.RIGHT,-.32)
 part(0,screen,Vector3(.572,.337,.03),angle,BLACK,METAL,0.)
 for id in w.slides:
  var page=preload("res://scripts/display_finish.gd").lcd(w,screen+angle.z*.018,yaw,.547,.311,w.SCREENS[w.role],id,0,.0,true)
  page.basis=angle
  page.visible=w.presenter_screens.is_empty()
  w.presenter_screens.append(page)
 var puck=t*Vector3(.221,.0,0.)
 post(puck+Vector3.UP*.028,.114,.054,BLACK)
 post(puck+Vector3.UP*.056,.102,.008,"77c8bd",PANEL,1.21)
 post(puck+Vector3.UP*.064,.093,.013,CHARCOAL)
 for j in 12:
  var a=j*TAU/12.
  post(puck+Vector3(.072*cos(a),.071,.072*sin(a)),.005,.003,BLACK)

# Original prints, made once on entering the floor. All use the same paper
# size in pixels. Mipmaps keep narrow mullions and line work stable at range.
const PW=864
const PH=264
func wall_print(at:Vector3,yaw:float,width:float,height:float,scene:int,edition:int):
 var sheet=Image.create(PW,PH,false,Image.FORMAT_RGB8)
 var rng=RandomNumberGenerator.new()
 rng.seed=95771+edition*397
 match scene:
  2:lotus(sheet,rng)
  3:truss(sheet,rng)
  4:market(sheet,rng)
  _:harbour(sheet,rng,scene==0)
 sheet.generate_mipmaps()
 var canvas=MeshInstance3D.new()
 var quad=QuadMesh.new()
 quad.size=Vector2(width,height)
 canvas.mesh=quad
 var ink=StandardMaterial3D.new()
 ink.albedo_texture=ImageTexture.create_from_image(sheet)
 ink.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
 ink.roughness=.863
 ink.emission_enabled=true
 ink.emission_texture=ink.albedo_texture
 ink.emission=Color.WHITE
 ink.emission_energy_multiplier=.109
 canvas.material_override=ink
 canvas.layers=2
 canvas.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 canvas.position=at
 canvas.rotation.y=yaw
 add_child(canvas)

func stroke(page:Image,a:Vector2,z:Vector2,dye:Color,weight=2):
 var delta=(a-z).abs()
 var n=maxi(1,ceili(maxf(delta.x,delta.y)))
 for k in n+1:
  var pt=a.lerp(z,float(k)/n)
  page.fill_rect(Rect2i(roundi(pt.x),roundi(pt.y),weight,weight),dye)

func oval(page:Image,x:int,y:int,rx:int,ry:int,ink:Color,lean=.0):
 for j in range(-ry,ry+1):
  var r=roundi(rx*sqrt(maxf(0.,1.-float(j*j)/(ry*ry))))
  page.fill_rect(Rect2i(x-r+roundi(lean*j),y+j,2*r+1,1),ink)

func harbour(page,rng,junk):
 var top=Color("b9cfbf" if junk else "474762")
 var dusk=Color("f5d9a4" if junk else "f5a16f")
 var deep=Color("17434b" if junk else "292e47")
 var bright=Color("cc5935" if junk else "ffde96")
 var sun_x=rng.randi_range(178,323)
 for y in PH:
  page.fill_rect(Rect2i(0,y,PW,1),top.lerp(dusk,minf(y/157.,1.)))
 oval(page,sun_x,80,55,55,bright)
 for layer in 3:
  var phase=rng.randf_range(.0,TAU)
  var pigment=deep.lerp(dusk,.74-layer*.216)
  for x in PW:
   var h=32.+27.*sin(phase+x*.015)+14.*cos(phase+x*.037)+4.*cos(x*.106)+2.*sin(x*.31)
   var y=clampi(roundi(135.+layer*24.-h),42,180)
   page.fill_rect(Rect2i(x,y,1,182-y),pigment)
 if not junk:
  var x=0
  while x<PW:
   var w=rng.randi_range(7,23)
   var h=rng.randi_range(18,71)
   if x>406 and x<664:h+=rng.randi_range(12,64)
   var ink=deep.lerp(Color("944c54"),rng.randf_range(.0,.36))
   page.fill_rect(Rect2i(x,182-h,w,h),ink)
   if h>77:
    page.fill_rect(Rect2i(x+3,176-h,w-6,7),ink)
    page.fill_rect(Rect2i(x+4,166-h,2,14),ink)
   for j in range(5,h-4,6):
    if rng.randf()<.52:page.fill_rect(Rect2i(x+2,182-j,w-4,1),bright)
   x+=w+rng.randi_range(1,4)
 page.fill_rect(Rect2i(0,182,PW,82),deep.lerp(top,.293))
 for j in 460:
  var x=rng.randi_range(0,PW)
  var y=rng.randi_range(182,PH)
  var c=deep.lerp(dusk,rng.randf_range(.0,.42))
  if absf(x-sun_x)<rng.randf_range(4.,54.):c=bright
  page.fill_rect(Rect2i(x,y,rng.randi_range(3,42),rng.randi_range(1,2)),c)
 if junk:
  var hull0=Color("462c23")
  for j in 14:page.fill_rect(Rect2i(464+j,206+j,165-2*j,1),hull0)
  for mast in [[525,48,61],[585,88,44]]:
   var x=mast[0]
   var y=mast[1]
   page.fill_rect(Rect2i(x-2,y-6,5,213-y),hull0)
   for j in range(y,195):
    var t=float(j-y)/(195-y)
    var w=roundi(mast[2]*(.46+.54*sin(PI*t*.812)))
    var color0=bright.lerp(hull0,.09+.24*fposmod(7.*t,1.))
    if fposmod(t*7.,1.)<.09:color0=hull0
    page.fill_rect(Rect2i(x-w,j,w,1),color0)
 for k in 8:
  var v=Vector2(67+k*21,54+rng.randi_range(-16,19))
  stroke(page,v-Vector2(6,4),v,deep)
  stroke(page,v,v+Vector2(7,-6),deep)

func lotus(page,rng):
 page.fill(Color("e6dcc0"))
 oval(page,592,97,71,71,Color("cf7149"))
 var stem=Color("3b5548")
 for j in 19:
  var x=rng.randi_range(0,863)
  var y=rng.randi_range(154,254)
  var col=stem.lerp(Color("94ab83"),rng.randf_range(0.,1.))
  oval(page,x,y,68,18,col,.62)
  for k in 5:stroke(page,Vector2(x,y),Vector2(x+(k-2)*21,y-12),col.lightened(.17),1)
 for stem0 in [[176,92],[301,155],[653,199],[762,112]]:
  var x=stem0[0]
  var y=stem0[1]
  stroke(page,Vector2(x,y),Vector2(x-17,PH),stem,3)
  for k in [0,-1,1,-2,2]:
   oval(page,x+k*15,y-25+5*absi(k),15,32-4*absi(k),Color("ae4547").lerp(Color("ffdfc3"),.41*absi(k)),-.39*k)
  oval(page,x,y,11,5,Color("d8ac47"))
 for k in 14:
  var x=rng.randi_range(0,108)
  var y=rng.randi_range(8,123)
  stroke(page,Vector2.ZERO,Vector2(x,y),stem,1)
  oval(page,x+9,y+14,6,20,stem,-.59)

func truss(page,rng):
 page.fill(Color("164254"))
 var chalk=Color("d9ebde")
 var fine=Color("56848c")
 for x in range(0,PW,20):page.fill_rect(Rect2i(x,0,1,PH),fine)
 for y in range(0,PH,20):page.fill_rect(Rect2i(0,y,PW,1),fine)
 for x in range(72,793,72):
  var height0=rng.randi_range(10,42)
  page.fill_rect(Rect2i(x-6,222,12,height0),fine)
  stroke(page,Vector2(x,193),Vector2(x,221),chalk,4)
 for j in 10:
  var x=72+j*72
  var a=Vector2(x,174.-118.*sin(PI*j/10.))
  var c=Vector2(x+72,174.-118.*sin(PI*(j+1)/10.))
  stroke(page,a,c,chalk,5)
  stroke(page,a+Vector2(0,14),c+Vector2(0,14),chalk,2)
  stroke(page,a,Vector2(x,197),chalk)
  stroke(page,a,Vector2(x+72,197),Color("edbd72"),2)
  stroke(page,c,Vector2(x,197),fine,2)
 page.fill_rect(Rect2i(45,196,774,6),chalk)
 page.fill_rect(Rect2i(45,208,774,2),chalk)

func market(page,rng):
 page.fill(Color("1d2b3c"))
 for y in range(26,241,26):page.fill_rect(Rect2i(35,y,794,1),Color("405361"))
 var gold=Color("e7b775")
 var last=Vector2(41.,199.)
 for k in 55:
  var x=42+k*14
  var y=clampi(roundi(174.-k*2.24+28.*sin(k*.4)+rng.randf_range(-11.,11.)),23,195)
  page.fill_rect(Rect2i(x,216-y/6,7,y/6),Color("426e76"))
  var q=Vector2(x,y)
  stroke(page,last,q,gold,3)
  if k%7==0:oval(page,x,y,6,6,Color("fff0bb"))
  last=q

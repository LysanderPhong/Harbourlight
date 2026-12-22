extends RefCounted

const BLACK="0b1119"
const DARK="193546"
const CHAMPAGNE="c29356"
const MILK="f7f3e9"
const MINT="54edc1"
const FACE=preload("res://scripts/display_finish.gd")

static func header(w,hall,code,at,yaw,span):
 var ax=Basis(Vector3.UP,yaw)
 var frame=at+ax*Vector3(.0,.0,-.02)
 var lcd=span-1.72
 var x=.776
 w.box(frame,Vector3(span,1.83,.276),BLACK,w.METAL,yaw)
 w.box(frame+ax*Vector3(0.,-.88,.011),Vector3(span+.016,.073,.307),"414d54",w.METAL,yaw)
 var number=frame+ax*Vector3(-span*.5+.783,.0,.16)
 w.box(number,Vector3(1.49,1.691,.064),"132d42",w.PANEL,yaw,.19)
 w.text3(code,number+ax*Vector3(0,.104,.046),.845,"ffcf57",yaw,1.409)
 w.text3("登機閘   Gate",number+ax*Vector3(0,-.478,.047),.177,MILK,yaw,1.282).shaded=false
 w.strip(number+ax*Vector3(0,.782,.049),Vector3(1.405,.043,.018),"ffbb42",1.25,yaw)
 var centre=frame+ax*Vector3(x,.008,.162)
 w.box(centre,Vector3(lcd+.103,1.713,.071),"26303b",w.METAL,yaw)
 w.box(centre+ax*Vector3(0,0,.045),Vector3(lcd+.067,1.668,.048),BLACK,w.PANEL,yaw)
 w.strip(centre+ax*Vector3(lcd*.5-.14,-.868,.029),Vector3(.043,.019,.014),MINT,1.3,yaw)
 if w==hall:
  # On the T1 pier the aluminium suspension rail occupies the eighth
  # housing surface, preserving chart order for the rods and concourse.
  w.box(frame+ax*Vector3(0.,.635,-.186),Vector3(span-.15,.151,.118),"565f64",w.METAL,yaw)
 if hall.lcds:
  hall.lcds.install(code,centre+ax.z*.082,yaw,lcd,1.593)
  hall.gate_labels[code]=[]
  hall.update_gate(code)
 else:hall.gate_type(code,centre+ax.z*.082,yaw,lcd)

static func counter(w,code,at,yaw,wide):
 var hall=w.hall
 var ax=Basis(Vector3.UP,yaw)
 var width=3.94 if wide else 2.61
 var satellite=int(code)>=305 and int(code)<=352
 var line=DARK if not satellite or int(code)<329 else "30504f"
 # A continuous stone top above a recessed kick, fluted wood and a lit fascia.
 w.block(at+Vector3.UP*.495,Vector3(width,.99,.924),line,w.PANEL,yaw)
 w.box(at+Vector3.UP*1.048,Vector3(width+.127,.124,1.086),MILK,w.MARBLE,yaw)
 w.box(at+ax*Vector3(.0,.207,.467),Vector3(width+.04,.125,.085),"657579",w.METAL,yaw)
 w.strip(at+ax*Vector3(.0,.964,.509),Vector3(width-.03,.038,.035),"ffe0a2",1.22,yaw)
 for s in [-1.,1.]:
  var edge=at+ax*Vector3((width*.5-.052)*s,.602,.0)
  w.box(edge,Vector3(.136,.74,1.),"b17e4c",w.WOOD,yaw)
  w.strip(edge+ax.z*.511,Vector3(.041,.734,.024),"ffe0a6",1.12,yaw)
  var n=10 if wide else 4
  for i in n:
   var bar=at+ax*Vector3((width*.5-.188-i*.082)*s,.599,.481)
   w.box(bar,Vector3(.056,.668,.074),"9c693d" if i%3 else "c19362",w.WOOD,yaw)
 var face=at+ax*Vector3(0,.615,.503)
 w.box(face,Vector3(1.754,.592,.063),BLACK,w.METAL,yaw)
 var badge=hall.logo_board(face+ax.z*.041,yaw,1.685,.459)
 badge.visible=false
 hall.gate_logos[code]=badge
 for i in ([-.945,.945] if wide else [-.51]):
  var foot=at+ax*Vector3(i,1.107,.074)
  w.box(foot,Vector3(.346,.044,.242),"57626c",w.METAL,yaw)
  w.post(foot+Vector3.UP*.148,.044,.273,"536175")
  var monitor=foot+Vector3.UP*.339
  w.box(monitor,Vector3(.606,.361,.085),BLACK,w.METAL,yaw)
  w.box(monitor+ax.z*.051,Vector3(.31,.199,.045),"2e3a44",w.METAL,yaw)
  FACE.monitor(w,monitor-ax.z*.049,yaw+PI,.57,.329)
  w.box(foot-ax.z*.293+Vector3.UP*.022,Vector3(.423,.038,.152),BLACK,w.PANEL,yaw)
 var scan=at+ax*Vector3(.347,1.164,.296)
 w.box(scan,Vector3(.323,.107,.312),BLACK,w.PANEL,yaw)
 w.box(scan+Vector3.UP*.061,Vector3(.231,.021,.196),"586f7a",w.METAL,yaw)
 w.strip(scan+ax*Vector3(0.,.035,.159),Vector3(.246,.023,.013),MINT,1.68,yaw)
 # The post remains within the counter footprint, outside the L1 approach.
 for s in [-1.,1.]:
  var p=at+ax*Vector3((width*.5-.108)*s,1.881,-.386)
  w.box(p,Vector3(.126,1.56,.183),"374a55",w.METAL,yaw)
  w.strip(p+ax.z*.096,Vector3(.031,1.533,.012),"ffdfa7",.77,yaw)
 var board=at+ax*Vector3(0,3.227,-.194)
 header(w,hall,code,board,yaw,5.36 if wide else 5.03)
 if int(code)>=301 and int(code)<=352:canopy(w,at,ax,code)
 if satellite:w.person(["yan","ho","wai","lei"][int(code)%4],at+ax*Vector3(.073,.0,-1.133),yaw)
 if not wide and not satellite:return
 for s in [-1.,1.]:
  var reader=at+ax.x*(s*(3.24 if wide else 2.76))
  w.block(reader+Vector3.UP*.507,Vector3(.363,1.014,1.58),"acbdc4",w.METAL,yaw)
  w.box(reader+Vector3.UP*1.036,Vector3(.383,.094,1.633),BLACK,w.PANEL,yaw)
  w.box(reader+ax*Vector3(.0,.623,.801),Vector3(.318,.73,.044),line,w.PANEL,yaw)
  w.strip(reader+ax*Vector3(0,.882,.831),Vector3(.236,.047,.03),MINT,1.6,yaw)
  w.post(reader+ax*Vector3(.0,1.231,.125),.031,.357,"738c95")
  w.box(reader+ax*Vector3(.0,1.419,.133),Vector3(.291,.379,.071),BLACK,w.METAL,yaw)
  FACE.lcd(w,reader+ax*Vector3(.0,1.419,.179),yaw,.251,.335,8,0)
  w.strip(reader+ax*Vector3(.0,1.092,.549),Vector3(.228,.012,.21),MINT,.92,yaw)
  # Short guide rails only at the outside edge. Leave the central queue clear.
  if satellite:
   for j in 3:
    var p=reader+ax*Vector3(.0,.0,1.21+j*1.387)
    w.post(p+Vector3.UP*.477,.035,.954,"859ca6")
    w.post(p+Vector3.UP*.026,.176,.052,"485761")
    w.post(p+Vector3.UP*.916,.063,.125,BLACK)
    if j>0:w.box(p+ax*Vector3(0.,.916,-.694),Vector3(.025,.083,1.353),line,w.PANEL,yaw)
   w.hull(reader+ax*Vector3(.0,.46,2.56),Vector3(.139,.92,2.88),yaw)

static func canopy(w,at,ax,code):
 var colour="ae7442" if int(code)<329 else "976043"
 var prev=[]
 var count=18
 for j in range(count+1):
  var u=-1.+2.*j/count
  var x=4.69*u
  var h=4.57+.655*pow(u,2.)
  var lip=1.67-.774*u*u
  var pair=[Vector3(x,h,-1.39+.47*u*u),Vector3(x,h,lip)]
  if j>0:
   var size0=lip-pair[0].z
   var p=at+ax*((pair[0]+pair[1])*.5)
   var q=at+ax*((prev[0]+prev[1])*.5)
   var depth=(size0+prev[1].z-prev[0].z)*.5
   w.beam(p,q,depth-.012,.242,colour,w.WOOD)
   var a=at+ax*pair[1]
   var b=at+ax*prev[1]
   w.beam(b,a,.19,.351,"284351",w.METAL)
   w.beam(a-Vector3.UP*.092,b-Vector3.UP*.092,.219,.032,"ffdba2",w.PANEL,1.42)
   for s in [-.718,.718]:
    var off=ax.z*s-Vector3.UP*.132
    w.beam(p+off,q+off,.071,.04,"fff0ca",w.PANEL,1.61)
   if j%2==0:
    w.beam(at+ax*pair[0]-Vector3.UP*.132,a-Vector3.UP*.132,.061,.068,"724832",w.WOOD)
  if j in [3,15]:
   for r in [-.77,.74]:
    var pos=at+ax*Vector3(x,h,r)
    var y=preload("res://scripts/hkia_t1/t2_envelope.gd").anchor(pos.x,pos.z-w.origin.z)
    w.rod(pos,Vector3(pos.x,w.origin.y+y,pos.z),.032,"576069")
  prev=pair
 for s in [-1.,1.]:
  w.post(at+ax*Vector3(s*1.62,4.33,-.202),.049,.524,BLACK)

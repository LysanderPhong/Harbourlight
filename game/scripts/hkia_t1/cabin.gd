extends "res://scripts/interior.gd"
# Local +Z runs down the extension. Turn toward +X through L1, then aft.
const FRAME="d6d0c2"
const TRIM="8d8b82"
const INK0="152a33"
const DEPTH=17.
const AXIS=5.16
const DOOR=[6.874,6.683,5.87,6.311,5.04,5.00,9.47,5.87,6.4]
const LEVEL=[5.865,5.708,5.076,5.081,3.71,3.75,4.99,5.16,5.34]
var camera_solids:Array[AABB]=[]
var airborne=false
var recording=false
var lens_rows={}
var last_lens=Vector3.INF
# Cabin coordinates. Only query bins and seat shells in the swept rows.
func store_solid(box:AABB):
 if airborne:
  camera_solids.append(box)
  return
 var padded=box.grow(.118)
 for row in range(floori(padded.position.z),floori(padded.end.z)+1):
  if not lens_rows.has(row):lens_rows[row]=[]
  lens_rows[row].append(padded)

func trim_lens(start:Vector3,end:Vector3):
 var held=end
 for row in range(floori(minf(start.z,end.z)),floori(maxf(start.z,end.z))+1):
  if not lens_rows.has(row):continue
  for box in lens_rows[row]:
   if box.has_point(start):
    # An arm starting within the padding must not cross the actual shell.
    var core=box.grow(-.062)
    if core.intersects_segment(start,held)!=null:return start
    continue
   var hit=box.intersects_segment(start,held)
   if hit!=null:held=start.move_toward(hit,maxf(.0,start.distance_to(hit)-.012))
 return held

func lens(cam,player,first):
 var p=inverse*player-origin
 if code=="remote":get_node("WindowReveals").visible=p.x>(-2.74 if is_widebody() else -1.78)
 # The spring arm can lag behind a 90 degree turn or a steep ramp.
 # Recheck the final eye in the actual door frame, after interpolation.
 if p.z< -1. or p.x<(-2.79 if is_widebody() else -1.78):
  var target=global_transform.affine_inverse()*cam.global_position
  var resolved=inverse*camera_fit(transform*target,player)
  if resolved.distance_squared_to(target)>.0004:cam.reset_physics_interpolation()
  cam.global_position=global_transform*resolved
  return
 var world=global_transform.translated_local(origin)
 var desired=world.affine_inverse()*cam.global_position
 # After the dolly spring, re-test the actual lens including near-plane corners.
 var pivot=p+Vector3.UP*(1.61 if first else 1.505)
 var eye=trim_lens(pivot,desired)
 cam.global_position=world*eye
 if not last_lens.is_finite() or last_lens.distance_squared_to(eye)>.12 or trim_lens(last_lens,eye).distance_squared_to(eye)>.000001:
  cam.reset_physics_interpolation()
 last_lens=eye
const Upper=preload("res://scripts/hkia_t1/upper_deck.gd")
var upper_windows:Array[Vector2]=[]
var cut_open=false
func is_widebody():return model<4 or model>=6
func twin():return model in [6,8]
func deck_rise():return 2.67 if model==6 else 2.775
func upper_end():return 15.55 if model==6 else 44.0
func upper_width():return 2.27 if model==6 else 2.81

var sightlines:Array[Vector2]=[]
var drop=.0
var model=0
var flight=[]
var code=""
var inverse:Transform3D
func link(t,key,tf,type):
 if loading_step>0:
  # Walking straight through the sensor may beat the final warm-up step.
  while loading_step<READY_STEP:stage_next()
  loading_step=0
  radius=3430.
  reparent(t,false)
  transform=tf
  inverse=tf.affine_inverse()
  surface.set_shader_parameter("to_cabin",global_transform.translated_local(origin).affine_inverse())
  body.collision_layer=1
  process_mode=Node.PROCESS_MODE_INHERIT
  visible=true
  reset_physics_interpolation()
  g.cam.far=radius
  return
 transform=tf
 inverse=tf.affine_inverse()
 code=key
 model=type
 flight=t.traveller()
 drop=LEVEL[type]-.31-14.262-tf.origin.y
 radius=3430.
 t.add_child(self)
 setup(t.e)
func length_m():return [47.8,53.6,44.6,42.8,28.1,35.0,48.55,48.3,51.1][model]
func entry_x():return AXIS if twin() else 4.31 if is_widebody() else AXIS
var link_run=0.
var link_rise=0.
func entry_height(z):
 return link_rise*clampf(z/link_run,-1.,0.) if link_run>0. else .0
func inside(q):
 var v=inverse*q
 if link_run>0. and v.z<0.:return v.z>=-link_run and absf(v.x)<1.38
 var hw=2.84 if is_widebody() else 1.855
 if not is_widebody():
  return (v.z>=-.05 and v.z<18.37 and absf(v.x)<1.29) or (absf(v.z-17.)<.748 and v.x>=0. and v.x<AXIS+hw) or (v.z>15.6 and v.z<17.35+length_m() and absf(v.x-AXIS)<hw)
 return (v.z>=-.05 and v.z<18.4 and absf(v.x)<1.72) or (v.z>15.98 and v.z<18.01 and v.x>=.0 and v.x<AXIS+hw) or (v.z>15.6 and v.z<17.35+length_m() and v.x>AXIS-hw and v.x<AXIS+hw)
func level(q):
 if link_run>0. and (inverse*q).z<0.:return position.y+entry_height((inverse*q).z)
 if twin() and (inverse*q).z>=16.:
  return transform.origin.y+drop+Upper.height(self,inverse*q-origin)
 return transform.origin.y+drop*clampf((inverse*q).z/15.5,.0,1.)
func camera_fit(q,player):
 var v=inverse*q
 var p=inverse*player
 # The gate end of a sloping jetway can be higher than deck two.
 # Only the interior beyond the sill can select an upper-deck camera.
 if twin() and p.z>=15.6 and p.x>AXIS-2.84:
  var local_p=p-origin
  if local_p.y>deck_rise()-.43 and (local_p.z>Upper.END or absf(local_p.x)>.68):
   var w=upper_width()-.19
   v-=origin
   v.x=clampf(v.x,-w,w)
   v.z=clampf(v.z,Upper.END+.11,upper_end()-.18)
   v.y=clampf(v.y,deck_rise()+.22,deck_rise()+1.63)
   return transform*(origin+v)
  if absf(local_p.x)<.665 and local_p.z>Upper.START-.58 and local_p.z<=Upper.END+.32:
   v-=origin
   v.x=clampf(v.x,-.465,.465)
   v.z=clampf(v.z,maxf(.41,local_p.z-1.58),minf(Upper.END+.86,local_p.z+1.05))
   var tread=Upper.stair_y(self,v.z)
   var roof=2.016 if v.z<Upper.START+.15 else deck_rise()+1.97
   v.y=clampf(v.y,tread+.62,minf(roof,local_p.y+1.84))
   return transform*(origin+v)
 var hw=2.84 if is_widebody() else 1.855
 var sill=AXIS-hw
 if p.z<15.8 or (p.x<sill and p.z<18.4):
  var width=1.23 if is_widebody() else .929
  # Keep the boom continuous over the fixed/sloping joint, then shorten
  # gradually before turning into the accordion vestibule.
  var corner=smoothstep(14.,16.86,p.z)
  var open_side=corner*smoothstep(-.22,1.45,p.x)
  v.x=clampf(v.x,-width,lerpf(width,5.44,open_side))
  var arm=lerpf(3.25,1.53,smoothstep(11.4,15.4,p.z))
  v.z=clampf(v.z,maxf(-link_run+.15 if link_run>0. else -7.,p.z-arm),minf(17.97,p.z+arm))
  var cross=maxf(v.x,p.x)
  var seal=smoothstep(.55,1.09,cross)*corner
  v.z=lerpf(v.z,clampf(v.z,16.54,17.46),seal)
  v.y=minf(v.y,lerpf(2.015,1.84,seal)+drop*clampf(v.z/15.5,.0,1.))
 else:
  # Follow a person walking through L1 in either direction. Do not
  # snap a rear-facing camera from the bellows to the inboard wall.
  var pass_through=(1.-smoothstep(sill,sill+2.96,p.x))*(1.-smoothstep(.33,.71,absf(p.z-17.)))
  v.x=clampf(v.x,lerpf(sill+.12,-1.,pass_through),AXIS+hw-.12)
  var entry=1.-smoothstep(sill,sill+.51,v.x)
  v.z=clampf(v.z,lerpf(16.22,16.54,entry),lerpf(15.76+length_m(),17.46,entry))
  if entry>.0:v.y=minf(v.y,drop+1.84)
  # Include the whole camera arm, including a sweep across the centre bins.
  if maxf(p.z,v.z)>17.86:
   var outer=maxf(absf(p.x-AXIS),absf(v.x-AXIS))
   var edge=1.43 if is_widebody() else .91
   var ceiling=1.71 if is_widebody() else 1.86
   v.y=minf(v.y,drop+lerpf(ceiling,1.492,smoothstep(edge-.22,edge,outer)))
  if v.z<17.89:v.x=minf(v.x,AXIS+1.22)
  if v.z>17.+length_m()-5.28 and absf(v.x-AXIS)<.76:v.y=minf(v.y,drop+1.625)
 var base=drop*clampf(v.z/15.5,.0,1.)+entry_height(v.z)
 v.y=clampf(v.y,base+.19,base+(1.862 if not is_widebody() and v.x>1. else 2.015))
 return transform*v

var origin:Vector3
var tone:String
var trim:String
var mood_tint:String
var accent:String
var pal={}
var chairs=preload("res://scripts/hkia_t1/cabin_seats.gd").new()
# Visual-only lateral scale used while a seat is being assembled. Collision
# hulls are emitted through hull() (not part()) and stay on the original pitch,
# so widening the visible cushions does not narrow the walkable aisles.
var widen=1.0
var widen_x=.0
# Structural cross-section scale for the widebody shell (3-4-3 needs 5.7 m).
var shell_widen=1.0
func part(kind:int,p:Vector3,sz:Vector3,basis:Basis,code,finish:int,emission:float):
 if shell_widen!=1.0:
  p.x=AXIS+(p.x-AXIS)*shell_widen
  sz.x*=shell_widen
 if widen!=1.0:
  p.x=widen_x+(p.x-widen_x)*widen
  sz.x*=widen
 if cut_open and p.y-origin.y>1.69 and absf(p.x-origin.x)-sz.x*.5<.652:
  var back=p.z+sz.z*.5
  var edge=origin.z+Upper.END+.22
  if back<edge:return
  if p.z-sz.z*.5<edge:
   sz.z=back-edge
   p.z=edge+sz.z*.5
 if recording and p.y+sz.y*.5>origin.y+.62 and p.y-sz.y*.5<origin.y+(4.91 if twin() else 2.22) and (sz.y>.25 or sz.z>.41 or sz.x>.48):
  # Store in the moving cabin frame. Do not attach thousands of moving physics bodies.
  store_solid(Transform3D(basis,p-origin)*AABB(-sz*.5,sz))
 super.part(kind,p,sz,basis,code,finish,emission)
func hull(p:Vector3,sz:Vector3,yaw=.0):
 if airborne:return
 if shell_widen!=1.0:
  p.x=AXIS+(p.x-AXIS)*shell_widen
  sz.x*=shell_widen
 g.scenery.add_box(body,p,sz,yaw)
const SHELL="e2dccf"
const LINER="c9c4b7"
const JOINT="3b4244"
const SEAT="25323a"
const PITCH=[.635,.6096,.5334,.629,.762,.762,.516,.533,.634]
# terminal_zone() uses x > 3.37. Keep the port seat centres and
# the full standing capsule within that boundary, including at the sill.
# Widebody layouts: business 1-2-1, economy 3-4-3. Cabin cross-section is
# widened by 1.24 below so the ten-abreast cabin has real 50 cm aisles.
const FRONT=[[-2.12,-.46,.46,2.12],[-2.12,-.46,.46,2.12],[-2.12,-.46,.46,2.12],[-2.12,-.46,.46,2.12],[-1.30,-.69,.69,1.30],[-1.30,-.69,.69,1.30],[-2.12,-.46,.46,2.12],[-2.12,-.46,.46,2.12],[-2.12,-.46,.46,2.12]]
const ROWS=[6,8,8,7,3,4,3,7,3]
const ECONOMY_WIDE=[-2.38,-1.91,-1.44,-.68,-.227,.227,.68,1.44,1.91,2.38]
const ECONOMY_NARROW=[-1.48,-.98,-.48,.48,.98,1.48]
# Legacy name retained for old tests/scripts; widebody economy 3-4-3.
const ECONOMY=ECONOMY_WIDE
const TYPES=["A350-900","B777-300W","A330-300","B787-9","A320neo","A321neo","747-400","A340-300","A380-800"]
# Real-world cabin references: one muted fabric family per operator, with
# warm greige sidewalls, champagne metal, and a restrained LED accent.
const LOOK_KEYS=["fabric","fabric2","fabric3","head","band","trim","mood","carpet","shell","panel"]
const LOOKS={
 "LH":["1c314b","34455a","24344b","ded5b8","e4ad33","aa9371","ffd28a","252c39","ebe8df","343f4a"],
 "LX":["602431","833342","4c3038","ece6dd","c02433","ae9576","ffe2b5","383539","e4dfd6","674333"],
 "W5":["18564b","307261","254b42","d4e3cd","9cba83","a99a76","fff0bf","273e3a","dce5db","425a50"],
 "EY":["593b55","76465b","4c3e56","e7d2ac","bc873d","b99c6a","ffd1a1","322739","e1d4bf","51403d"],
 "CX":["2a4a44","355a52","234039","b3ac97","c3a76d","cbb486","9cc4b3","2b3134","343c3e","21423d"],
 "QR":["592b33","6d3741","48222a","c7bead","c7a66e","c9ae7c","d8ba8f","312c30","393638","472129"],
 "MM":["44444b","525159","393940","a84a78","d08aa6","bcbcc0","d9a9bd","303036","33363a","352f39"],
 "NH":["22395a","2c4a70","1b304e","c4c7cb","4fa0ae","b4bbbf","9db9d8","2c333c","333b43","1b2e49"],
 "BA":["1d2b4c","293c64","182443","d3cfc2","b23a3b","b9b5a8","cfc1a7","2b2f36","343a41","17223c"],
 "SQ":["316064","417679","285054","b4a384","c9a85f","c8ab6a","d7c090","2c363a","353d41","26484d"],
 "CI":["654a5b","77596b","543d4b","c7c0b1","c9a76f","c1ab86","d7b7c6","312e33","393639","4f3847"],
 "CA":["6b2d36","813943","5a252c","c8c1b1","c9a766","c5ab79","d8b18e","322d2f","393637","57232b"],
 "JX":["59422f","6f533c","4a3727","c7bba2","c9a86c","c3aa7a","d6bd96","312d28","393735","463324"],
 "JL":["5b2e3b","743948","4b2530","cdc5b6","b6414d","c6b08d","d9b8b0","2f2c2f","383537","45232d"],
 "BR":["204b40","2d6052","193d34","c2c6b9","c8a75f","c0ad7f","a9cdb2","2b3231","323a38","193d34"],
 "MU":["2a3f68","354e7a","223457","c4c5c3","c7a568","b9b7a8","a9bddc","2c3037","333942","22345a"],
 "QF":["682d2b","7e3a35","552320","c8c1b1","c9a35e","c4a777","d7b592","312c2c","393535","502321"],
 "AY":["293859","35466c","212e4b","c5c3bc","9a8ec0","b5b5b1","b6b3dd","2c3038","343940","223052"],
 "EK":["38383d","48474c","2d2d31","b29a6d","c8a45d","c3a468","d8be92","2f2f32","363639","2a2a2e"],
 "TG":["473758","5a466c","392b46","c7bdac","c8a25f","c3ab7c","ceb5d6","2f2c34","36333b","3a2d47"],
 "KE":["29476c","355b83","213b58","c8c6bd","c7a666","b9b8ac","a9c4df","2c3138","333a42","223b5a"],
 "HX":["4a4268","5b527c","3b3454","c6c0b3","c7a86a","bab6aa","c2b4dd","2e2d36","36353d","332d4f"],
 "UO":["44444b","4b4b52","414249","512767","9f80bc","d4cfca","eee7fc","322b43","a8a6ab","40384b"],
 "5J":["344453","354856","364651","196d69","e8b738","b8c5cc","deedf2","263643","505c65","243c4a"],
 "HB":["414e60","455365","414c5c","25789a","81d1de","a7b5bd","dbedf3","293845","414c56","273d4e"],
 "CZ":["274a63","325d7b","1e3a4e","c6c5be","c7a36a","b9b7ab","a9c6dc","2c3238","333b42","1f3c53"]
}
const MODEL_LOOKS=["CX","QR","MM","NH","CX","CX","CA","LH","SQ"]
const PAINTS=preload("res://scripts/flights.gd").PAINTS

func _hex(c:Color)->String:
 return c.to_html(false)
func _darken(code0:String,amount:float)->String:
 return _hex(Color(code0).darkened(amount))
func _lighten(code0:String,amount:float)->String:
 return _hex(Color(code0).lightened(amount))

# Curated palettes for the carriers that pick this aircraft, painted hues
# derived from the livery for everything else. Never use the raw neon brand
# RGB as upholstery: desaturate and deepen it into a cabin fabric first.
func _resolve_look(brand:String)->Dictionary:
 var d={}
 if LOOKS.has(brand):
  d={}
  for i in LOOK_KEYS.size():d[LOOK_KEYS[i]]=LOOKS[brand][i]
 else:
  var base:Array=LOOKS[MODEL_LOOKS[model]]
  d={}
  for i in LOOK_KEYS.size():d[LOOK_KEYS[i]]=base[i]
  if PAINTS.has(brand):
   var pair:Array=PAINTS[brand]
   var c0=Color(pair[0])
   var c1=Color(pair[1])
   var src=c0
   if c1.s>c0.s and c1.get_luminance()<.86:src=c1
   if src.s>.14:
    var hue=src.h
    var sat=src.s
    d.fabric=_hex(Color.from_hsv(hue,clampf(sat*.62,.28,.55),.215))
    d.fabric2=_hex(Color.from_hsv(hue,clampf(sat*.55,.25,.52),.275))
    d.fabric3=_hex(Color.from_hsv(hue,clampf(sat*.68,.30,.58),.175))
    d.panel=_hex(Color.from_hsv(hue,clampf(sat*.70,.30,.62),.145))
    d.mood=_hex(Color.from_hsv(hue,clampf(sat*.35,.18,.42),.82))
    d.carpet="2e3135"
    d.shell="353a3c"
 d["carpet2"]=_lighten(d.carpet,.06)
 d["cloth_dark"]=_darken(d.fabric,.18)
 d["blanket"]=_lighten(d.head,.10)
 d["shell"]=_lighten(d.shell,.055)
 return d

func prepare_cabin_style():
 origin=Vector3(AXIS,drop,DEPTH)
 bevel_panels=true
 var brand=flight[1].left(2)
 pal=_resolve_look(brand)
 chairs.prepare(self)
 tone=pal.panel
 trim=pal.trim
 mood_tint=pal.mood
 accent=pal.band
 var logo_path="res://art/checkin/"+brand+".png"
 if not ResourceLoader.exists(logo_path):logo_path="res://art/checkin/CX.png"
 surface.shader=preload("res://shaders/cabin.gdshader")
 surface.set_shader_parameter("to_cabin",global_transform.translated_local(origin).affine_inverse())
 surface.set_shader_parameter("grade",drop/15.5)
 surface.set_shader_parameter("apron_door",code=="remote")
 surface.set_shader_parameter("narrow_liner",not is_widebody())
 surface.set_shader_parameter("upper_level",deck_rise() if twin() else .0)
 surface.set_shader_parameter("upper_span",upper_width() if twin() else .0)
 surface.set_shader_parameter("collection",float(chairs.theme))
 surface.set_shader_parameter("divider",b.mats.aero.get_shader_parameter("festival_ink"))
 surface.set_shader_parameter("mood_color",Color(mood_tint))
 surface.set_shader_parameter("accent_color",Color(accent))
 surface.set_shader_parameter("brand_logo",g.city.airport.west_paint.get_shader_parameter("mahan") if brand=="W5" else load(logo_path))

# Preassemble only the chosen flight. Hidden nodes remain in the
# scene so shader parameters and passenger rigs can use real transforms.
# Disable physics as well as rendering until link() claims this exact flight.
const READY_STEP=11
var loading_step=0

func stage_aircraft(scene,row,key,tf,kind):
 process_mode=Node.PROCESS_MODE_DISABLED
 visible=false
 loading_step=1
 transform=tf
 inverse=tf.affine_inverse()
 code=key
 model=kind
 flight=row
 drop=LEVEL[kind]-.31-14.262-tf.origin.y
 radius=scene.g.cam.far
 scene.add_child(self)
 setup(scene)
 body.collision_layer=0

func stage_next():
 if loading_step<=0 or loading_step>=READY_STEP:return
 var aft=length_m()-2.65
 var cross_at=lerpf(14.,aft,.5)
 var first_light=lights.size()
 match loading_step:
  1:prepare_cabin_style()
  2:
   if code=="remote":call("stair_frame")
   else:build_link()
  3:preload("res://scripts/hkia_t1/open_leaf.gd").new().build(self,code!="remote")
  4:cabin_shell()
  5:cabin_wall(-1.)
  6:cabin_wall(1.)
  7:cabin_front()
  8:premium_seats()
  9:coach_seats(aft,cross_at)
  10:
   cabin_aft()
   if code!="remote" and is_widebody():preload("res://scripts/hkia_t1/cabin_joints.gd").finish(self)
   bake()
 # Preserve the original interior lighting if we build in the street.
 if not g.air.indoors:
  for i in range(first_light,lights.size()):lights[i].light_specular*=.329
 loading_step+=1

func build():
 if loading_step>0:return
 prepare_cabin_style()
 if airborne:
  body.collision_layer=0
  cabin()
  return
 build_link()
 preload("res://scripts/hkia_t1/open_leaf.gd").new().build(self,true)
 cabin()
 if is_widebody():preload("res://scripts/hkia_t1/cabin_joints.gd").finish(self)

func build_link():
 if not is_widebody():preload("res://scripts/hkia_t1/boarding_nb.gd").bridge(self)
 else:bridge()

# All heights are vertical offsets from the same ramp as level().
func run_at(x,y,z):
 return Vector3(x,y+drop*z/15.5,z)
func runner(x,y,w,h,color,finish,lum=.0):
 var dz=.062
 beam(run_at(x,y,-dz),run_at(x,y,15.5+dz),w,h,color,finish,lum)

# Recessed ceiling spot: brushed bezel ring over a warm opal lens.
func downlight(p:Vector3,r=.028,lum=1.12):
 part(1,p,Vector3(r*2.35,.011,r*2.35),Basis.IDENTITY,"67645b",PANEL,0.)
 part(1,p-Vector3(0,.007,0),Vector3(r*1.5,.008,r*1.5),Basis.IDENTITY,"ffe8c4",BASIC,lum)

func bridge():
 if code=="remote":
  block(Vector3(0,.53,-.15),Vector3(3.22,1.06,.14),INK0,PANEL)
  panel(Vector3(0,1.92,-.07),2.76,"接駁巴士   E","Return shuttle",.0,"ffd163",.54,INK0)
 var slope=Basis(Vector3.RIGHT,-atan(drop/15.5))
 var thick=.235*slope.y.y
 runner(0,-.118,3.34,thick,"536674",WARNING)
 runner(0,-.27,3.39,.12,TRIM,METAL)
 runner(0,2.66,3.38,.19,SHELL,PANEL)
 for s in [-1.,1.]:
  hull(run_at(1.55*s,1.21,7.75),Vector3(.12,3.45+absf(drop),15.55))
  runner(1.55*s,.16,.15,.94,"c3cacf",PANEL)
  runner(1.55*s,1.51,.069,1.98,"84afba",GLASS)
  runner(1.55*s,2.49,.17,.36,FRAME,PANEL)
  runner(1.46*s,.091,.075,.192,JOINT,METAL)
  runner(1.417*s,.175,.028,.026,"ffe7b4",BASIC,1.05)
  runner(1.54*s,.568,.21,.073,TRIM,METAL)
  runner(1.54*s,1.02,.124,.091,JOINT,METAL)
  rod(run_at(1.35*s,1.,0),run_at(1.35*s,1.,15.5),.037,"bbc6c7")
  runner(1.19*s,.004,.052,.006,"ffcd66",BASIC,.3)
  runner(1.255*s,.004,.018,.006,"efe2bf",BASIC,.22)
  runner(.965*s,2.545,.217,.063,JOINT,PANEL)
  runner(.965*s,2.509,.117,.021,"fff0d8",BASIC,1.42)
  for i in 10:
   var z=i*15.5/9.
   box(run_at(1.55*s,1.31,z),Vector3(.16,2.74,.128),SHELL,METAL)
   box(run_at(1.445*s,.98,z),Vector3(.19,.046,.056),TRIM,METAL)
   if i%3==0:
    box(run_at(1.49*s,1.25,z),Vector3(.17,2.77,.245),JOINT,METAL)
    box(run_at(1.393*s,1.25,z),Vector3(.044,2.73,.079),SILVER,METAL)
 for i in 10:
  var z=i*15.5/9.
  part(0,run_at(0,2.54,z),Vector3(2.98,.049,.078),slope,TRIM,METAL,0.)
  var seam=i%3==0
  part(0,run_at(0,.004,z),Vector3(2.89,.013,.19 if seam else .026),slope,"a3afb2",METAL,0.)
  if seam:
   for k in [-1.,0.,1.]:
    part(0,run_at(0,.012,z+.051*k),Vector3(2.84,.007,.014),slope,JOINT,PANEL,0.)
   if i==0 or i==9:continue
   var sign_pos=run_at(0,2.304,z)
   panel(sign_pos,1.75,"↑   登機    Boarding",flight[1]+"    /    "+flight[3],PI,AMBER,.388,INK0)
   panel(sign_pos+Vector3.BACK*.136,1.75,"↑   返回航站樓","To terminal   ·   "+str(flight[9]),0.,JADE,.388,INK0)
 for z in [3.,12.]:
  var top=transform.origin.y+14.262+z*drop/15.5
  # End below the sloping tread, even at the downhill rim of the post.
  var support=maxf(.04,top-.225)
  post(Vector3(0,-14.262-transform.origin.y+support*.5,z),.31,support,TRIM,METAL)
  part(0,run_at(0,-.356,z),Vector3(2.491,.125,.794),slope,TRIM,METAL,0.)
  lamp(run_at(0,2.32,z),"fff1d6",1.04,5.)
 var turn=Vector3(0,drop,17.)
 block(turn+Vector3(-1.54,1.26,0),Vector3(.16,2.86,3.18),SHELL,PANEL)
 block(turn+Vector3(0,1.26,1.35),Vector3(3.32,2.86,.16),LINER,PANEL)
 box(turn+Vector3(0,-.146,-.055),Vector3(3.34,.29,3.04),"596e7b",WARNING)
 box(turn+Vector3(0,2.61,-.055),Vector3(3.37,.14,3.04),SHELL,PANEL)
 box(turn+Vector3(-1.435,.09,0),Vector3(.06,.19,3.06),JOINT,METAL)
 box(turn+Vector3(0,.09,1.244),Vector3(3.1,.19,.06),JOINT,METAL)
 panel(turn+Vector3(0,1.51,1.196),2.48,"←  "+flight[1]+"   "+flight[2],"Boarding    /    "+flight[3],PI,"ffc454",.64,INK0)
 strip(turn+Vector3(0,2.52,0),Vector3(2.31,.041,.153),"fff1ce",1.36)
 lamp(turn+Vector3(0,2.21,0),"ffebd7",1.18,3.7)
 # Telescoping vestibule. Solid cheek fillers on BOTH sides of the opening.
 box(turn+Vector3(2.29,-.159,0),Vector3(2.11,.30,1.92),JOINT,METAL)
 box(turn+Vector3(2.28,-.022,0),Vector3(2.05,.051,1.59),"697985",WARNING)
 for s in [-1.,1.]:
  block(turn+Vector3(1.535,1.25,s*1.128),Vector3(.19,2.86,.778),FRAME,PANEL)
  block(turn+Vector3(2.19,1.07,s*.844),Vector3(2.21,2.34,.158),JOINT,PANEL)
  box(turn+Vector3(2.19,.097,s*.716),Vector3(2.21,.21,.094),TRIM,METAL)
  # Accordion bellows: slim overlapping folds that read as dark pleated fabric
  # instead of a row of fat organ pipes.
  for i in 24:
   var bx=1.14+i*.083
   var fold=.036+.024*(.5+.5*cos(i*2.2))
   var shade0="545c5e" if i%2==0 else "3e4648"
   if i%6==0:shade0="2f3638"
   box(turn+Vector3(bx,1.135,s*(.752+fold)),Vector3(.060,2.24+.03*cos(i*1.7),.046+.032*(.5+.5*sin(i*2.2))),shade0,FABRIC)
  strip(turn+Vector3(2.19,.17,s*.66),Vector3(2.13,.025,.022),"ffdf87",.86)
 for x in [1.26,3.04]:
  box(turn+Vector3(x,.009,0),Vector3(.36,.016,1.45),"a6b2b8",METAL)
  for j in 6:box(turn+Vector3(x-.14+j*.056,.018,0),Vector3(.019,.005,1.39),AMBER if j in [0,5] else JOINT)
 box(turn+Vector3(2.155,2.157,0),Vector3(2.39,.18,1.83),FRAME,PANEL)
 box(turn+Vector3(1.48,2.42,0),Vector3(.24,.44,1.76),LINER,PANEL)
 for x in [1.63,2.71]:strip(turn+Vector3(x,2.052,0),Vector3(.089,.029,1.21),"fff1d1",1.26)

# Sweep a sectional profile along the fuselage, in the same MultiMesh as trim.
func profile(s,z,len0,points,thickness,color,finish=PANEL):
 for i in range(1,points.size()):
  var a:Vector2=points[i-1]
  var d:Vector2=points[i]-a
  var mid=a+d*.5
  part(0,origin+Vector3(s*mid.x,mid.y,z),Vector3(d.length()+.006,thickness,len0),Basis(Vector3.BACK,atan2(d.y,s*d.x)),color,finish,0.)

var reveals={}
var smooth:SurfaceTool
func cabin():
 cabin_shell()
 cabin_wall(-1.)
 cabin_wall(1.)
 cabin_front()
 var aft=length_m()-2.65
 seating(aft,lerpf(14.,aft,.5))
 cabin_aft()

func cabin_shell():
 recording=true
 bevel_panels=false
 shell_widen=1.24 if is_widebody() else .81
 var end=length_m()
 var mid=(end-1.)*.5
 # Keep the original floor rectangle: every sample point in floor_check()
 # stays covered, and the visual surface remains walkable.
 box(origin+Vector3(0,-.085,mid),Vector3(4.61,.17,end+1.07),pal.carpet,FLOOR)
 for stop in [-.94,end-.22]:
  hull(origin+Vector3(0,1.06,stop),Vector3(4.57,2.13,.11))
  for k in 20:
   var y=(k+.5)*.115
   var half=2.29-maxf(0.,(y-1.5)/.84)**2*1.16
   box(origin+Vector3(0,y,stop),Vector3(half*2.,.118,.10),LINER if y<1.55 else SHELL,PANEL)
 if not is_widebody():
  for side in [-1.,1.]:
   for offset in [.209,.229]:
    box(origin+Vector3(side*offset,.002,mid),Vector3(.009,.003,end-.42),pal.band,FABRIC)
 cut_open=twin()
 # --- ceiling: centre panel, sculpted shoulder coves, recessed LED lines
 box(origin+Vector3(0,2.238,mid),Vector3(1.06,.074,end+1.07),SHELL,PANEL)
 box(origin+Vector3(0,2.197,mid),Vector3(.086,.028,end-.9),"8a8579",PANEL)
 strip(origin+Vector3(0,2.181,mid),Vector3(.020,.007,end-1.1),"ffe6c2",.58)
 for s in [-1.,1.]:
  # Inner mood cove tucked into a dark reveal beside the centre panel.
  part(0,origin+Vector3(s*.600,2.137,mid),Vector3(.118,.062,end+.72),Basis.IDENTITY,LINER,PANEL,0.)
  strip(origin+Vector3(s*.600,2.118,mid),Vector3(.036,.010,end+.55),mood_tint,.70)
  # Main warm-white cove at the shoulder, recessed under a dark lip.
  part(0,origin+Vector3(s*1.128,2.121,mid),Vector3(.118,.052,end+.7),Basis.IDENTITY,LINER,PANEL,0.)
  strip(origin+Vector3(s*1.128,2.100,mid),Vector3(.048,.012,end+.52),"ffe9ce",1.02)
  # Stop all three window trims at the aft jamb. A continuous strip
  # across L1 used to intersect the eye and collapse the third-person arm.
  var trim_start=.944 if s<0. and not airborne else -.18
  var trim_length=end-.82-trim_start
  var trim_z=trim_start+trim_length*.5
  for rail in [Vector4(2.205,1.566,.030,.030),Vector4(2.228,.515,.020,.016),Vector4(2.243,.420,.024,.176)]:
   part(0,origin+Vector3(s*rail.x,rail.y,trim_z),Vector3(rail.z,rail.w,trim_length),Basis.IDENTITY,"b7b1a3" if rail.y<.5 else pal.trim, METAL if rail.y>.5 else PANEL,0.)
 # recessed ceiling downlights in pairs along both sides of the centre line
 for k in range(0,int((end-2.2)/1.72)):
  var dz0=1.35+k*1.72
  for s in [-1.,1.]:downlight(origin+Vector3(s*.305,2.196,dz0),.027,1.04)
 # --- aisle runners and champagne/brass binding lines
 part(0,origin+Vector3(-.76,.002,(end-1.)*.5),Vector3(1.20,.010,end-1.42),Basis.IDENTITY,pal.carpet2,FLOOR,0.)
 part(0,origin+Vector3(.83,.002,(end-1.)*.5),Vector3(1.08,.010,end-1.42),Basis.IDENTITY,pal.carpet2,FLOOR,0.)
 for xx in [-1.02,-.53,.53,1.02]:
  part(0,origin+Vector3(xx,.006,(end-1.)*.5),Vector3(.013,.005,end-1.52),Basis.IDENTITY,pal.trim,METAL,0.)

func cabin_wall(s):
 var end=length_m()
 var aft=end-2.65
 var cross_at=lerpf(14.,aft,.5)
 var mid=(end-1.)*.5
 var span=end-1.
 var center_z=span*.5+.9
 hull(origin+Vector3(s*2.29,1.06,center_z),Vector3(.12,2.27,span+.18))
 profile(s,center_z,span,[Vector2(2.13,-.05),Vector2(2.215,.19),Vector2(2.27,.396)],.058,LINER)
 box(origin+Vector3(s*2.182,.124,center_z),Vector3(.092,.137,span),JOINT,METAL)
 windows(s,end,cross_at)
 if is_widebody():
  profile(s,(end+.21)*.5,end-1.38,[Vector2(2.219,1.475),Vector2(2.124,1.602),Vector2(1.973,1.683)],.037,"d7d7d3")
 if not is_widebody():
  profile(s,(end+.21)*.5,end-1.38,[Vector2(2.25,1.53),Vector2(2.11,1.684),Vector2(1.92,1.811)],.032,"dbdfe2")
  strip(origin+Vector3(2.11*s,1.655,mid+.65),Vector3(.032,.022,end-1.74),"e1efff",.81)
 bins(s,end)
 bevel_panels=true
 for z in [12.84,cross_at,aft+.34]:exit_door(s,z)
 curtain(s,12.2 if is_widebody() else club_end())
 curtain(s,aft-.1)
 bevel_panels=false

func cabin_front():
 var end=length_m()
 cut_open=false
 # R1 is closed on the ground too. Only L1 opens onto the jetway.
 for side in [-1.,1.]:
  if side>0. or airborne:
   box(origin+Vector3(side*2.253,1.08,-.035),Vector3(.074,2.19,1.94),LINER,PANEL)
   hull(origin+Vector3(side*2.253,1.08,-.035),Vector3(.074,2.19,1.94))
   exit_door(side,0.)
  # Join the curved shoulder to the front pressure bulkhead and door header.
  box(origin+Vector3(side*1.44,2.126,-.19),Vector3(1.68,.18,1.58),SHELL,PANEL)
  if side>0. or airborne:box(origin+Vector3(side*2.202,1.845,-.02),Vector3(.127,.556,1.93),LINER,PANEL)
 # L1 opening with a rigid door frame, no geometry across the threshold.
 for s in [-1.,1.]:
  box(origin+Vector3(-2.118,1.012,s*.838),Vector3(.39,2.13,.18),LINER,PANEL)
 if not airborne:
  box(origin+Vector3(-1.39,2.163,.0),Vector3(1.89,.087,1.87),SHELL,PANEL)
 box(origin+Vector3(-1.99,2.073,0),Vector3(.66,.137,1.86),SHELL,PANEL)
 box(origin+Vector3(-1.57,2.007,0),Vector3(.18,.282,1.85),SHELL,PANEL)
 door_sign(Vector3(-1.382,1.955,.0),PI*.5)
 # an entry mat at the door, with a pair of low-contrast brass binding lines
 bevel_panels=true
 part(0,origin+Vector3(-1.08,.004,.56),Vector3(1.62,.010,1.08),Basis.IDENTITY,pal.carpet2,FLOOR,0.)
 for zz in [.08,1.04]:part(0,origin+Vector3(-1.08,.010,zz),Vector3(1.54,.004,.012),Basis.IDENTITY,pal.trim,METAL,0.)
 if is_widebody():
  var divide=origin+Vector3(0,0,12.32)
  box(divide+Vector3(0,.841,0),Vector3(1.414,1.682,.094),pal.panel,PANEL)
  box(divide+Vector3(0,1.212,0),Vector3(1.451,.87,.102),"916c4d",WOOD)
  for side in [-1.,1.]:
   box(divide+Vector3(0,1.382,.059*side),Vector3(1.36,.486,.013),"0b1722",BRICK)
   strip(divide+Vector3(0,.991,.056*side),Vector3(1.368,.012,.015),"ffe3aa",.79)
   var plaque=text3(flight[1]+"   /   "+flight[6],divide+Vector3(0,.876,.063*side),.066,"ffefca",0. if side>0 else PI,.99)
   plaque.visibility_range_end=11.
  hull(divide+Vector3(0,.842,0),Vector3(1.33,1.68,.069))
 curved_ceiling(end)
 finish_reveals()
 forward_station()
 shell_widen=1.0

func cabin_aft():
 var end=length_m()
 var mid=(end-1.)*.5
 shell_widen=1.24 if is_widebody() else .81
 galley(end)
 if is_widebody():
  for side in [-1.,1.]:
   strip(origin+Vector3(.611*side,2.031,mid+(3.95 if twin() else 0.)),Vector3(.053,.077,end-(9.52 if twin() else 1.62)),mood_tint,1.28)
 for k in range(0,int(end),5):
  lamp(origin+Vector3(0,1.985,k),"fff0de",.52,5.1)
 lamp(origin+Vector3(0,1.87,end-1.67),"fff0de",.84,3.6)
 shell_widen=1.0
 # At 3-4-3 width the old flat window belt sits just outside the upper
 # fuselage taper. A continuous inner return (at the original lining radius)
 # closes that gap so the exterior livery skin can never show inside the cabin.
 for s in [-1.,1.]:
  var bx=2.65 if is_widebody() else 1.78
  box(origin+Vector3(s*bx,1.806,(end-1.)*.5),Vector3(.052,.606,end-2.35),LINER,PANEL)
  box(origin+Vector3(s*(bx-.026),1.905,(end-1.)*.5),Vector3(.020,.028,end-2.45),pal.trim,METAL)
  strip(origin+Vector3(s*(bx-.038),1.508,(end-1.)*.5),Vector3(.024,.012,end-2.45),"fff0dc",.72)

 recording=false

# One continuous, smoothly shaded shoulder cove per side replaces the old
# chain of flat ceiling strips. The cubic follows the A350 / Sky Interior
# shoulder: steep at the sidewall, tangent at the centre ceiling.
func curved_ceiling(end):
 smooth=SurfaceTool.new()
 smooth.begin(Mesh.PRIMITIVE_TRIANGLES)
 var col=Color("d9d3c5").srgb_to_linear()
 var p0=Vector2(.53,2.226)
 var p1=Vector2(1.15,2.20)
 var p2=Vector2(1.82,2.02)
 var p3=Vector2(2.259,1.549)
 var segs=30
 var z1=end+.25
 for s in [-1.,1.]:
  # Leave L1 open up to the door header. The low edge of the continuous
  # cove sits at eye height and would otherwise cut across the vestibule.
  var z0=.914 if s<0. and not airborne else -.6
  var prev_a=Vector3.ZERO
  var prev_b=Vector3.ZERO
  var prev_n=Vector3.ZERO
  for i in segs+1:
   var t=float(i)/segs
   var u=1.-t
   var pt=u*u*u*p0+3.*u*u*t*p1+3.*u*t*t*p2+t*t*t*p3
   var tan=3.*u*u*(p1-p0)+6.*u*t*(p2-p1)+3.*t*t*(p3-p2)
   var nrm=Vector2(tan.y,-tan.x).normalized()
   var a=origin+Vector3(s*pt.x*shell_widen,pt.y,z0)
   var b=origin+Vector3(s*pt.x*shell_widen,pt.y,z1)
   var nn=Vector3(s*nrm.x,nrm.y,0.).normalized()
   if i>0:
    for v in [[prev_a,prev_n],[prev_b,prev_n],[a,nn],[prev_b,prev_n],[b,nn],[a,nn]]:
     smooth.set_color(col)
     smooth.set_normal(v[1])
     smooth.add_vertex(v[0])
   prev_a=a
   prev_b=b
   prev_n=nn
 var node=MeshInstance3D.new()
 node.name="CurvedCove"
 node.layers=2
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 node.mesh=smooth.commit()
 node.material_override=surface
 add_child(node)
 smooth=null

func windows(s,end,cross_at):
 bevel_panels=false
 var pitch=PITCH[model]
 var prev=.88
 for i in range(2,110):
  var z=i*pitch
  if not is_widebody():z=(2.70 if model==4 else 1.14)+(i-2)*.5334
  if z>end-3.08:break
  if absf(z+DOOR[model]-[18.849,17.09,17.71,18.314,18.849,18.849,18.87,17.71,16.71][model])<1.05 or absf(z-12.84)<.81 or absf(z-cross_at)<.89:continue
  var h=.31+[.646,.431,.713,.729,.835,.755,.69,.742,.742][model]+(.0054*(z+DOOR[model])-.047 if model==2 else .0)
  var w=origin+Vector3(2.27*s,h,z)
  var start_z=z-.234
  box(origin+Vector3(s*2.27,.965,(prev+start_z)*.5),Vector3(.064,1.216,start_z-prev+.002),SHELL,PANEL)
  prev=z+.234
  for d in [-1.,1.]:
   var y=h+d*.315
   var edge=.36 if d<0 else 1.574
   box(origin+Vector3(2.27*s,(edge+y)*.5,z),Vector3(.064,absf(edge-y)+.002,.468),SHELL,PANEL)
  # TILE is the perforated sidewall sheet: the shader cuts the oval aperture
  # (open front windows) or draws the lowered roller blind (aft windows).
  var opened=z<12.4 or (z<end-5. and i%5!=1)
  if not is_widebody():
   var local_z=z+DOOR[model]
   if (model==4 and absf(local_z-14.9)<1.33) or (model==5 and (absf(local_z-13.69)<.84 or absf(local_z-25.0)<1.28)):opened=false
  box(w,Vector3(.066,.631,.469),SHELL,TILE,0.,0. if opened else .01)
  if opened:
   if s>0.:chairs.windows.append(Vector2(z,h))
   if airborne and s>0.:sightlines.append(Vector2(z,h))
   reveal(s,z,h)
   box(w+Vector3(s*.05,0,0),Vector3(.009,.532,.379),"a8c8d2",GLASS)
  bevel_panels=true
  # A flush shade track sits in the reveal. Only the tab projects from the trim.
  var tab_h=.192 if opened else -.185
  part(0,origin+Vector3(s*2.222,h+tab_h,z),Vector3(.033,.019,.096),Basis.IDENTITY,"bcb8ae",PANEL,0.)
  part(0,origin+Vector3(s*2.209,h+tab_h-.006,z),Vector3(.009,.007,.058),Basis.IDENTITY,"77756f",PANEL,0.)
  bevel_panels=false
 box(origin+Vector3(s*2.27,.965,(prev+end)*.5),Vector3(.064,1.216,end-prev),SHELL,PANEL)

func bins(s,end):
 # Widebody centre cabinets and the two outboard pivot bins have separate sections.
 var n=ceili((end-2.2)/1.395)
 var pitch=(end-2.2)/n
 var mid=.97+(end-2.2)*.5
 var wide=is_widebody()
 var x0=1.264 if wide else 1.252
 var outer=2.038
 bevel_panels=false
 strip(origin+Vector3(s*(x0-.109),2.026,mid),Vector3(.092,.038,end-2.28),mood_tint,1.31)
 box(origin+Vector3(s*(x0-.018),1.992,mid),Vector3(.081,.037,end-2.28),"544f51",METAL)
 strip(origin+Vector3(s*2.122,1.608,mid),Vector3(.093,.031,end-2.33),"fff0d9",1.31)
 for i in n:
  var z=.97+(i+.5)*pitch
  if wide:
   # Recessed centre-bin latch and light rail, aligned with the twin aisles.
   part(0,origin+Vector3(.475*s,1.865,z),Vector3(.106,.013,.19),Basis.IDENTITY,"716d67",PANEL,0.)
   part(0,origin+Vector3(.473*s,1.855,z),Vector3(.058,.011,.143),Basis.IDENTITY,"cbc6bd",METAL,0.)
   part(0,origin+Vector3(.567*s,2.107,z),Vector3(.019,.041,pitch-.02),Basis.IDENTITY,mood_tint,BASIC,.68)
  var section=[Vector2(x0,2.066),Vector2(x0-.017,1.966),Vector2(x0-.022,1.885),Vector2(x0-.003,1.817),Vector2(x0+.045,1.768),Vector2(x0+.118,1.732),Vector2(x0+.225,1.701),Vector2(1.739,1.673),Vector2(outer,1.665)]
  profile(s,z,pitch-.014,section,.036,"e0e2e1")
  profile(s,z+pitch*.5,pitch*.014,section,.017,"736f70")
  if wide:
   profile(s,z,pitch-.017,[Vector2(.008,1.843),Vector2(.372,1.846),Vector2(.481,1.874),Vector2(.547,1.957),Vector2(.559,2.17)],.049,"dcdeda")
   part(0,origin+Vector3(.538*s,1.943,z),Vector3(.034,.031,.205),Basis.IDENTITY,"6b6862",METAL,0.)
  part(0,origin+Vector3(s*(x0-.04),1.881,z),Vector3(.019,.058,.228),Basis.IDENTITY,"716e67",PANEL,0.)
  part(0,origin+Vector3(s*(x0-.056),1.879,z),Vector3(.025,.032,.189),Basis.IDENTITY,"c4c3be",METAL,0.)
  part(0,origin+Vector3(s*1.764,1.641,z),Vector3(.402,.05,pitch-.033),Basis.IDENTITY,"afafab",PANEL,0.)
  for k in [-1,0,1]:
   var p=origin+Vector3(s*1.756,1.611,z+k*pitch*.302)
   part(0,p,Vector3(.277,.018,.202),Basis.IDENTITY,"e0dfd8",PANEL,0.)
   for a in [-1.,1.]:
    part(1,p+Vector3(a*.072,-.014,0),Vector3(.076,.015,.076),Basis.IDENTITY,"646668",METAL,0.)
    part(1,p+Vector3(a*.072,-.024,0),Vector3(.054,.009,.054),Basis.IDENTITY,"fff1db" if a>0 else "2c3136",BASIC,.87 if a>0 else 0.)
 bevel_panels=true

func value_service():
 return not is_widebody() and flight[1].left(2) in ["5J","UO","HB"]
func club_pitch():
 return 1.125 if value_service() else 1.21
func economy_pitch():
 return .995 if value_service() else 1.035
func club_end():
 return 2.14+(ROWS[model]-1)*club_pitch()+.625
func seating(aft,cross_at):
 premium_seats()
 coach_seats(aft,cross_at)

func premium_seats():
 var front=FRONT[model]
 var count0=ROWS[model]
 for j in count0:
  var z=8.49+j*1.55 if twin() else 2.14+j*(9.49/(count0-1) if is_widebody() else club_pitch())
  row_sign(j+1,z,front)
  for x in front:
   var p=origin+Vector3(x,0,z)
   var taken=not airborne and absf(x)>1.57 and (j+int(x>0)*2)%3==1 and j!=0
   if taken:
    var guest=e.add_passenger(["chi","lei","ho","wan"][(j+int(x>0))%4],p+Vector3.UP*.566,PI,true,false,self)
    preload("res://scripts/hkia_t1/seat_pose.gd").rest(guest,p,1.,0.)
    guest.set_deck(p.y,p.y+.504)
   chairs.place(self,p,true,x,j,taken)

func coach_seats(aft,cross_at):
 var econ=ECONOMY_WIDE if is_widebody() else ECONOMY_NARROW
 var row=ROWS[model]
 var station=13.85 if is_widebody() else club_end()+.728
 while station<aft-.58:
  if absf(station-cross_at)>=1.13 and (is_widebody() or absf(station-12.84)>.931):
   row+=1
   row_sign(row,station,econ)
   for x in econ:chairs.place(self,origin+Vector3(x,0,station),false,x,row)
  station+=economy_pitch()
 if twin():Upper.build(self,row)
 chairs.finish(self)

func row_sign(number,z,layout):
 for s in [-1.,1.]:
  var p=origin+Vector3(s*(1.521 if is_widebody() else .996),1.801,z)
  # Include the centre seats reachable from this aisle.
  var letters="A C" if s<0 else "H K"
  if is_widebody():
   if layout.size()==4:letters="A  ·  D" if s<0 else "G  ·  K"
   else:letters="ABC  ·  DE" if s<0 else "FG  ·  HJK"
  elif layout.size()>4:letters="A B C" if s<0 else "H J K"
  var title=("%02d"%number)+"   "+letters
  var span=.333 if is_widebody() else .272
  part(0,p,Vector3(.026,.062,span),Basis.IDENTITY,"20272a",PANEL,0.)
  part(0,p+Vector3(0,.027,0),Vector3(.028,.006,span-.016),Basis.IDENTITY,pal.band,PANEL,.30)
  part(0,p+Vector3(s*.006,.060,0),Vector3(.014,.080,.060),Basis.IDENTITY,"4a4d4b",METAL,0.)
  var label0=text3(title,p+Vector3(-s*.017,0,0),.038,"f3eddd",-s*PI*.5,span-.031)
  label0.visibility_range_end=9.

func curtain(s,z):
 # A gathered divider curtain: a slim pleated bundle with a header, a
 # champagne tie-back and a brushed ceiling track.
 var p=origin+Vector3(s*(1.57 if is_widebody() else 1.21),0,z)
 part(0,origin+Vector3(s*1.19,1.982,z),Vector3(.52,.036,.060),Basis.IDENTITY,"6a675f",METAL,0.)
 for i in 11:
  var t=float(i)/10.-.5
  var wig=.038*sin(i*1.85+.7)*(.45+absf(t)*1.2)
  var col=pal.fabric if i%2==0 else pal.fabric2
  part(0,p+Vector3(t*.29,1.01,wig),Vector3(.050,1.86,.024),Basis(Vector3.UP,s*t*.42),col,FABRIC,0.)
 part(0,p+Vector3(0,1.928,.005),Vector3(.322,.096,.080),Basis.IDENTITY,pal.fabric2,FABRIC,0.)
 part(0,p+Vector3(0,1.015,.006),Vector3(.286,.086,.080),Basis.IDENTITY,pal.band,FABRIC,0.)
 part(0,p+Vector3(0,.990,.052),Vector3(.052,.030,.022),Basis.IDENTITY,"b9b09a",METAL,0.)

func door_sign(offset,yaw):
 # Text and mesh must share the same scaled lateral datum.
 var scale_x=shell_widen
 shell_widen=1.
 offset.x*=scale_x
 panel(origin+offset,.73,"出口    EXIT","Emergency exit",yaw,"ff694a",.187,"962b27")
 shell_widen=scale_x

func exit_door(s,z):
 # Sidewall emergency exit: framed plug door with a tinted porthole, silver
 # handle, red arming lever and an illuminated EXIT placard.
 var p=origin+Vector3(s*2.205,0,z)
 part(0,p+Vector3(0,.81,0),Vector3(.098,1.68,1.045),Basis.IDENTITY,"575a57",PANEL,0.)
 part(0,p+Vector3(-s*.042,.81,0),Vector3(.062,1.58,.955),Basis.IDENTITY,"cbc6b8",PANEL,0.)
 part(0,p+Vector3(-s*.076,.818,0),Vector3(.018,1.52,.885),Basis.IDENTITY,"b8b2a3",PANEL,0.)
 # porthole: layered cylinders turned to face the cabin
 var axis=Basis(Vector3.BACK,PI*.5)
 part(1,p+Vector3(-s*.082,1.305,0),Vector3(.244,.026,.244),axis,"8c8a81",METAL,0.)
 part(1,p+Vector3(-s*.094,1.305,0),Vector3(.186,.018,.186),axis,"283b45",PANEL,0.)
 part(1,p+Vector3(-s*.100,1.305,0),Vector3(.146,.014,.146),axis,"45616e",PANEL,0.)
 # signage
 door_sign(Vector3(s*2.084,1.515,z),-s*PI*.5)
 # handle bar and red arming lever
 part(0,p+Vector3(-s*.090,.868,-.02),Vector3(.036,.048,.320),Basis.IDENTITY,"a3a299",METAL,0.)
 for k in [-1.,1.]:part(0,p+Vector3(-s*.068,.868,-.02+k*.145),Vector3(.030,.060,.040),Basis.IDENTITY,"555b59",METAL,0.)
 part(0,p+Vector3(-s*.092,.774,.345),Vector3(.034,.038,.100),Basis.IDENTITY,"b23a31",METAL,0.)
 part(0,p+Vector3(-s*.070,.774,.345),Vector3(.020,.020,.052),Basis.IDENTITY,"7c231d",PANEL,0.)
 part(0,p+Vector3(-s*.074,.045,0),Vector3(.102,.060,1.000),Basis.IDENTITY,"696a63",METAL,0.)

func forward_station():
 # The welcome credenza occupied the only cross-aisle route from L1 to H/K.
 # Keep the forward bulkhead, lavatory wall and crew seat; no collider here.
 # ---- forward lavatory wall
 var wall=origin+Vector3(0,0,-.83)
 part(0,wall+Vector3(0,1.0,0),Vector3(1.06,2.02,.13),Basis.IDENTITY,"333a3c",PANEL,0.)
 part(0,wall+Vector3(0,.99,.070),Vector3(.972,1.94,.060),Basis.IDENTITY,"c9c4b6",PANEL,0.)
 part(0,wall+Vector3(0,.985,.108),Vector3(.800,1.84,.034),Basis.IDENTITY,"b8b3a5",PANEL,0.)
 part(0,wall+Vector3(0,1.150,.128),Vector3(.720,.470,.022),Basis.IDENTITY,pal.panel,PANEL,0.)
 part(0,wall+Vector3(0,.860,.128),Vector3(.720,.010,.012),Basis.IDENTITY,pal.band,PANEL,0.)
 text3("洗手間    LAVATORY",wall+Vector3(0,1.236,.142),.068,WHITE,0.,.655).shaded=false
 text3("使用中    OCCUPIED",wall+Vector3(0,1.090,.143),.042,"ffdba4",0.,.535)
 part(0,wall+Vector3(-.318,.800,.148),Vector3(.190,.048,.050),Basis.IDENTITY,"a6a398",METAL,0.)
 part(0,wall+Vector3(-.345,.792,.172),Vector3(.070,.034,.030),Basis.IDENTITY,"3c4243",METAL,0.)
 # occupancy indicator: amber ring and lit centre
 part(1,wall+Vector3(.292,1.360,.134),Vector3(.062,.018,.062),Basis(Vector3.BACK,PI*.5),"1a1e1f",PANEL,0.)
 part(1,wall+Vector3(.292,1.360,.146),Vector3(.036,.012,.036),Basis(Vector3.BACK,PI*.5),"ffbd72",BASIC,.95)
 part(0,wall+Vector3(.292,.955,.140),Vector3(.170,.050,.050),Basis.IDENTITY,"9c9a90",METAL,0.)
 for s in [-1.,1.]:
  part(0,wall+Vector3(s*.962,.968,0),Vector3(.816,1.946,.070),Basis.IDENTITY,pal.panel,PANEL,0.)
  strip(wall+Vector3(s*.552,1.0,.045),Vector3(.016,1.84,.016),"ffe3bc",.92)
  part(0,wall+Vector3(s*.962,.072,0),Vector3(.816,.10,.090),Basis.IDENTITY,pal.trim,METAL,0.)
 # ---- folded crew jump seat on the left of the forward bulkhead
 var cs=origin+Vector3(-1.52,0,-.868)
 part(0,cs+Vector3(0,1.03,0),Vector3(.470,.860,.050),Basis.IDENTITY,"333a3c",PANEL,0.)
 part(0,cs+Vector3(0,1.075,.052),Vector3(.398,.400,.076),Basis.IDENTITY,"252e32",FABRIC,0.)
 part(0,cs+Vector3(0,1.330,.058),Vector3(.340,.120,.078),Basis.IDENTITY,"c7c1b1",FABRIC,0.)
 part(0,cs+Vector3(0,.710,.070),Vector3(.392,.430,.074),Basis.IDENTITY,"222a2e",FABRIC,0.)
 part(0,cs+Vector3(0,.515,.108),Vector3(.360,.040,.050),Basis.IDENTITY,"5a5e5c",METAL,0.)
 for s in [-1.,1.]:
  beam(cs+Vector3(s*.112,1.230,.100),cs+Vector3(s*.028,.900,.112),.038,.012,"c58b4c",FABRIC)
  part(0,cs+Vector3(s*.150,1.430,.035),Vector3(.080,.036,.040),Basis.IDENTITY,"8f8c82",METAL,0.)
 part(0,cs+Vector3(0,.905,.128),Vector3(.070,.036,.018),Basis.IDENTITY,"a9a69b",METAL,0.)
 text3("CREW",cs+Vector3(0,1.435,.040),.048,"e9e2d2",0.,.24).shaded=false

func galley(end):
 var p=origin+Vector3(0,0,end-.713)
 part(0,p+Vector3(0,.99,.235),Vector3(3.28,1.98,.353),Basis.IDENTITY,"353b3d",PANEL,0.)
 # The parked LOD has a buried fin root. Enclose its swept leading
 # edge in a centre overhead locker, clear of both aisle centre lines.
 var reach=[2.78,5.23,1.37,2.44,1.45,1.45,2.78,1.37,2.78][model]
 var bottom=[1.745,1.906,1.90,1.845,1.74,1.75,1.82,1.87,1.86][model]
 var pod=origin+Vector3(0,bottom,end-reach*.5)
 part(0,pod+Vector3(0,.245,0),Vector3(1.315,.49,reach),Basis.IDENTITY,LINER,PANEL,0.)
 var fascia=pod+Vector3(0,.169,-reach*.5-.021)
 part(0,fascia,Vector3(1.211,.298,.052),Basis.IDENTITY,"343a3c",PANEL,0.)
 part(0,fascia-Vector3.BACK*.027,Vector3(1.187,.275,.028),Basis.IDENTITY,SHELL,PANEL,0.)
 part(0,fascia+Vector3(0,-.072,-.052),Vector3(.24,.041,.044),Basis.IDENTITY,pal.trim,METAL,0.)
 for side in [-1.,1.]:
  strip(pod+Vector3(side*.597,-.007,0),Vector3(.038,.016,reach-.19),"ffe6c6",.92)
 part(0,p+Vector3(0,1.93,.021),Vector3(2.63,.243,.88),Basis.IDENTITY,LINER,PANEL,0.)
 strip(p+Vector3(0,1.794,-.312),Vector3(2.50,.021,.074),"ffe7c6",1.06)
 part(0,p+Vector3(0,1.016,-.025),Vector3(3.452,.074,.818),Basis.IDENTITY,"575b59",PANEL,0.)
 part(0,p+Vector3(0,.962,-.424),Vector3(3.447,.050,.035),Basis.IDENTITY,"8d8b81",METAL,0.)
 part(0,p+Vector3(0,1.052,-.428),Vector3(3.300,.008,.012),Basis.IDENTITY,pal.band,METAL,0.)
 panel(p+Vector3(0,1.436,-.057),1.507,flight[2]+"   "+flight[8],flight[5]+"    /    "+flight[1],PI,trim,.435,INK0)
 for s in [-1.,1.]:
  var rack=p+Vector3(s*1.216,1.439,-.112)
  part(0,rack,Vector3(.801,.768,.421),Basis.IDENTITY,"6c6f6c",METAL,0.)
  for j in 2:
   var oven=rack+Vector3((j-.5)*.382,0,-.218)
   part(0,oven,Vector3(.352,.676,.040),Basis.IDENTITY,"a3a59f",METAL,0.)
   part(0,oven+Vector3(0,-.040,-.030),Vector3(.288,.442,.028),Basis.IDENTITY,"1a2022",PANEL,0.)
   for k in 5:part(0,oven+Vector3(0,-.182+.068*k,-.046),Vector3(.232,.010,.012),Basis.IDENTITY,"6c6c65",METAL,0.)
   part(0,oven+Vector3(0,.224,-.044),Vector3(.230,.036,.058),Basis.IDENTITY,"353b3c",METAL,0.)
   part(0,oven+Vector3(.000,.267,-.040),Vector3(.270,.012,.030),Basis.IDENTITY,"8f8f87",METAL,0.)
   part(0,oven+Vector3(.112,.300,-.028),Vector3(.040,.012,.016),Basis.IDENTITY,"a8c7a0",BASIC,.72)
 # beverage carts: brushed steel bodies, recessed fronts, accent labels
 for i in 6:
  var cart=p+Vector3((i-2.5)*.565,0,0)
  block(cart+Vector3(0,.52,0),Vector3(.528,.811,.684),"677680",METAL)
  part(0,cart+Vector3(0,.020,0),Vector3(.500,.050,.650),Basis.IDENTITY,"2a3032",PANEL,0.)
  for side in [-1.,1.]:
   part(0,cart+Vector3(side*.181,.076,-.289),Vector3(.071,.142,.126),Basis.IDENTITY,"252c2e",PANEL,0.)
   part(0,cart+Vector3(.247*side,.534,-.364),Vector3(.022,.782,.056),Basis.IDENTITY,"a3a59f",METAL,0.)
  part(0,cart+Vector3(0,.521,-.351),Vector3(.461,.743,.034),Basis.IDENTITY,"8b8f8d",METAL,0.)
  part(0,cart+Vector3(0,.467,-.371),Vector3(.401,.530,.010),Basis.IDENTITY,"707572",PANEL,0.)
  part(0,cart+Vector3(0,.773,-.377),Vector3(.270,.083,.031),Basis.IDENTITY,"242a2c",PANEL,0.)
  part(0,cart+Vector3(0,.773,-.396),Vector3(.188,.030,.028),Basis.IDENTITY,"b1b1a6",METAL,0.)
  part(0,cart+Vector3(.205,.751,-.398),Vector3(.034,.137,.026),Basis.IDENTITY,"a93c33",METAL,0.)
  part(0,cart+Vector3(0,.505,-.383),Vector3(.387,.084,.013),Basis.IDENTITY,pal.panel,PANEL,0.)
  part(0,cart+Vector3(0,.505,-.393),Vector3(.387,.012,.006),Basis.IDENTITY,pal.band,PANEL,0.)
  text3(flight[1].left(2)+"   /   0"+str(i+1),cart+Vector3(0,.506,-.393),.044,WHITE,PI,.296)

# L1, the stair variant and the airborne view share the same 40-section
# profiles. Only the first few apertures taper with the nose. Do not rebuild
# and re-index hundreds of thousands of vertices each time the player boards.
static var profiles={}
static var bezel:StandardMaterial3D
static var warming={}
static var warm_frame=-1
static func warm_aircraft(bank,kind:int):
 # At most one geometry upload on each call. The first call for a seat
 # loads its .hkm from disk. Library.model() owns that cache.
 var i:int=warming.get(kind,0)
 if i>=12:return true
 if warm_frame==Engine.get_process_frames():return false
 warm_frame=Engine.get_process_frames()
 warming[kind]=i+1
 var narrow=kind in [4,5]
 match i:
  0:bank.model("seat_club" if narrow else "seat_suite")
  1:bank.model("seat_slim" if narrow else "seat_tour")
  2:profile_mesh(kind,true,.0)
  3:profile_mesh(kind,false,5.)
  _:
   var z=(i-2)*PITCH[kind]
   if narrow or z>=4.58:
    warming[kind]=12
   else:profile_mesh(kind,false,z)
 return warming[kind]>=12

static func profile_mesh(kind:int,short_liner:bool,z:float)->ArrayMesh:
 var narrow=kind in [4,5]
 var radius=[.122,.133,.122,.161,.098,.098,.132,.132,.132][kind]
 var half_y=.238 if kind==3 else (.158 if narrow else .193)
 var depth=.047 if narrow else [.569,.728,.407,.466,.047,.047,.41,.19,.63][kind]-.066*maxf(0.,4.58-z)**1.18
 if short_liner:
  depth=.062
  radius=.138
  half_y=.193
 # A remote or airborne profile depends only on cabin width. Keys for
 # contact stands come from the finite per-model pitch table.
 var key=Vector2(-2. if short_liner and narrow else -1. if short_liner else float(kind),depth)
 if profiles.has(key):return profiles[key]
 if not bezel:
  bezel=StandardMaterial3D.new()
  bezel.cull_mode=BaseMaterial3D.CULL_DISABLED
  bezel.vertex_color_use_as_albedo=true
  bezel.roughness=.62
  bezel.metallic_specular=.42
  bezel.emission_enabled=true
  bezel.emission=Color("666c70")
  bezel.emission_energy_multiplier=.22
 var stops=[]
 for shade in ["c9c5b9","c1beb5","b2b3ae","9a9e9c","7e8484","5c6365","434a4d"]:
  stops.append(Color(shade).srgb_to_linear())
 var xa=maxf(.015,depth-.156*half_y-.034)
 var points=PackedVector3Array()
 var normals=PackedVector3Array()
 var colors=PackedColorArray()
 var indices=PackedInt32Array()
 var last=PackedVector3Array()
 for step in 41:
  var angle=TAU*step/40.
  var a=Vector2(cos(angle),sin(angle))
  a=Vector2(signf(a.x)*pow(absf(a.x),.78),signf(a.y)*pow(absf(a.y),.78))
  var near_pt=Vector2(.155,.208)*a
  var far_pt=Vector2(radius+.003,half_y+.003)*a
  var end_x=depth-(.046 if narrow else .156)*far_pt.y
  var r1=near_pt*.985
  var r5=far_pt*1.03
  var contour=PackedVector3Array()
  for data in [[-.031,near_pt*1.17],[.008,r1],
   [lerpf(.02,xa,.26),r1.lerp(r5,.24)],
   [lerpf(.02,xa,.56),r1.lerp(r5,.54)],
   [lerpf(.02,xa,.82),r1.lerp(r5,.80)],
   [end_x-.034,r5],[end_x,far_pt]]:
   contour.append(Vector3(data[0],data[1].y,data[1].x))
  if step>0:
   # Keep both edges of each segment and its original normal. The inboard
   # and outboard faces can share a profile reflected in the lateral axis.
   var base=points.size()
   var normal=Vector3(-.42,-a.y,-a.x).normalized()
   for j in 7:
    points.append(last[j])
    points.append(contour[j])
    for _side in 2:
     normals.append(normal)
     colors.append(stops[j])
    if j<6:
     for index in [0,2,1,1,2,3]:indices.append(base+j*2+index)
  last=contour
 var arrays=[]
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=points
 arrays[Mesh.ARRAY_NORMAL]=normals
 arrays[Mesh.ARRAY_COLOR]=colors
 arrays[Mesh.ARRAY_INDEX]=indices
 var mesh=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 mesh.surface_set_material(0,bezel)
 profiles[key]=mesh
 return mesh

func reveal(s,z,h):
 var mesh=profile_mesh(model,airborne or code=="remote",z)
 if not reveals.has(mesh):reveals[mesh]=[]
 var center=origin+Vector3(s*2.27*shell_widen,h,z)
 reveals[mesh].append(Transform3D(Basis.from_scale(Vector3(s,1.,1.)),center))

func finish_reveals():
 var lining=Node3D.new()
 lining.name="WindowReveals"
 lining.visible=code!="remote"
 add_child(lining)
 for mesh in reveals:
  var poses=reveals[mesh]
  var mm=MultiMesh.new()
  mm.transform_format=MultiMesh.TRANSFORM_3D
  mm.mesh=mesh
  mm.instance_count=poses.size()
  for i in poses.size():mm.set_instance_transform(i,poses[i])
  var group=MultiMeshInstance3D.new()
  group.layers=2
  group.multimesh=mm
  lining.add_child(group)
 reveals.clear()

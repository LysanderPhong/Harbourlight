extends Node3D

# APM guideway. Coordinates are relative to the station or the centre coupling.
const FONT=preload("res://ui/strong.otf")
const WHITE="dad8cd"
const AL="b5c2ca"
const DARK="243541"
const SEAL="101d29"
const BLUE="175560"
const INK="112d42"
const AMBER="ffd043"
const LIGHT="fff4da"
const PLAIN=0
const STEEL=1
const LAMP=2
const PAVING=3
const CAST_GLASS=4
const VINYL=5
const CONCRETE=6
const GLASS=7
const SIDES=[-1,1]
const DOORS=[-21,-15,-9,-3,3,9,15,21]

# Emulate the long banks of fluorescent diffusers in the specular response.
# Keep the material coordinates attached to the train during acceleration.
const FINISH="""
shader_type spatial;
render_mode unshaded;
varying vec3 p;
varying flat vec4 dye;
varying flat float finish;
void vertex(){
 p=INSTANCE_CUSTOM.xyz+mat3(MODEL_MATRIX)*VERTEX;
 finish=INSTANCE_CUSTOM.w;
 dye=COLOR;
}
float hash(vec2 uv){
 vec3 q=fract(vec3(uv.xyx)*vec3(0.1031,0.11369,0.13787));
 q+=dot(q,q.yzx+19.19);
 return fract((q.x+q.y)*q.z);
}
void fragment(){
 vec3 n=normalize(mat3(INV_VIEW_MATRIX)*NORMAL);
 vec3 r=reflect(-normalize(mat3(INV_VIEW_MATRIX)*VIEW),n);
 float fres=pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),4.0);
 float h=clamp(p.y*0.55,0.0,1.0);
 float bay=cos(p.x*1.047198);
 float shade=0.68+0.08*n.y+0.06*n.z+0.035*bay;
 vec3 col=dye.rgb*shade*mix(vec3(0.62,0.69,0.77),vec3(1.06,1.03,0.99),h);
 if(finish>5.5){
  vec2 uv=abs(n.z)>0.5?p.xy:p.xz;
  float spot=max(0.0,cos(p.x*0.523599))*max(0.0,1.0-abs(p.y-2.15)*0.48);
  col=dye.rgb*(0.18+spot*spot*1.45+hash(floor(uv*38.0))*0.08);
 }else if(finish>4.5 || (finish>2.5 && finish<3.5)){
  bool car=finish>4.5;
  vec2 uv=p.xz;
  float aa=max(length(fwidth(uv)),0.0002);
  float grit=hash(floor(uv*215.0))-0.5;
  float line=car?abs(p.z):abs(p.z-5.8);
  col=dye.rgb*(0.79-0.30*smoothstep(car?0.81:3.35,car?1.47:4.2,line));
  col*=1.0+0.33*grit*(1.0-smoothstep(0.004,0.022,aa));
  if(!car){
   vec2 seam=abs(fract(uv/0.95+0.5)-0.5)*0.95;
   float joint=(1.0-smoothstep(0.0,0.003+aa,min(seam.x,seam.y)))*min(1.0,0.005/aa);
   col*=0.98+0.06*hash(floor(uv/0.95))-0.42*joint;
  }
  float rz=p.z+r.z*(car?2.29:3.52)/max(0.01,r.y);
  float dist=car?abs(abs(rz)-0.75):abs(mod(rz-1.31,2.88)-1.44);
  col+=vec3(1.0,0.94,0.84)*(0.068+0.17*fres)*(1.0-smoothstep(0.0,0.27+fwidth(rz),dist));
 }else if(finish>3.5){
  // Cast glass relief, with a layered tide line and rippled vertical flutes.
  float wave=p.y+0.27*sin(p.x*0.68)+0.12*sin(p.x*1.58+p.y*1.67)+0.035*cos(p.x*9.0);
  float flute=sin(62.0*p.x+3.5*sin(wave*4.8+p.x*2.0));
  float crest=pow(max(0.0,cos(wave*9.0+sin(p.x*1.3))),12.0);
  col=mix(dye.rgb,vec3(0.42,0.56,0.57),smoothstep(0.3,3.9,wave));
  col*=0.77+0.14*flute+0.2*sin(wave*3.7)+0.08*cos(p.x*13.0+wave);
  col+=vec3(0.19,0.28,0.30)*(0.32*crest+0.46*fres+0.21*pow(max(flute,0.0),8.0));
 }else if(finish>1.5){
  col=dye.rgb*2.15;
 }else if(finish>0.5){
  float strip=pow(max(0.0,cos(10.0*r.y+1.4*r.z)),13.0);
  col=col*(0.66+0.42*abs(r.z)+0.27*fres)+vec3(0.26,0.25,0.23)*strip;
 }else{
  col+=dye.rgb*0.095*fres;
 }
 float roof=1.-smoothstep(2.72,3.7,p.y);
 float bounce=0.86+0.11*cos(p.x*3.14159)+0.036*cos(p.z*7.);
 float contact=0.69+0.31*smoothstep(0.,0.38,p.y);
 if(finish<1.5)col*=contact*mix(bounce,1.,roof*.52);
 if(finish>2.5&&finish<3.5){
  float across=abs(p.z-5.82);
  col*=.71+.24*smoothstep(.0,1.13,4.13-across);
  float spec=exp(-pow((abs(r.z)-.27)*14.,2.));
  col+=vec3(.066,.061,.051)*spec*(.5+.5*cos(3.14159*p.x));
 }
 if(finish>4.5&&finish<5.5)col*=.91-.36*smoothstep(.46,1.12,abs(p.z));
 // Luminaires reflected in the brushed steel and longitudinal floor.
 vec2 uv0=abs(n.z)>.55?p.xy:(abs(n.x)>.55?p.zy:p.xz);
 float footprint=max(length(fwidth(uv0)),.0001);
 float micro=(hash(floor(uv0*vec2(83.,232.)))-.5)*(1.-smoothstep(.003,.025,footprint));
 float axial=abs(p.z);
 float inside_car=1.-smoothstep(1.55,1.71,axial);
 float along=abs(mod(p.x+3.,6.)-3.);
 float edge_shadow=1.-smoothstep(.0,.47,abs(axial-1.78));
 if(finish<1.5){
  float skirt=1.-smoothstep(.0,.31,p.y);
  float occlusion=(1.-.45*skirt)*(.82+.14*smoothstep(.03,.45,abs(p.y-2.2)));
  float reflected_strip=pow(max(.0,cos(r.y*11.-r.x*2.)),28.);
  col=col*occlusion*(1.+micro*.077)+vec3(.081,.092,.095)*reflected_strip*(finish>.5?1.:.23);
  col+=vec3(.105,.086,.059)*exp(-abs(p.y-2.25)*4.1)*inside_car;
 }
 if((finish>2.5 && finish<3.5)||(finish>4.5 && finish<5.5)){
  float ceiling=mix(3.46,2.28,inside_car);
  vec3 ray_hit=p+r*ceiling/max(.015,r.y);
  float zdist=mix(abs(mod(ray_hit.z-2.75+1.44,2.88)-1.44),abs(abs(ray_hit.z)-.75),inside_car);
  float lines=1.-smoothstep(.041,.31+min(.5,fwidth(zdist)),zdist);
  float panel_hit=1.-smoothstep(.85,1.,abs(mod(ray_hit.x+1.,2.)-1.));
  float base_occlusion=mix(.58*edge_shadow+.44*smoothstep(8.4,10.,p.z),.52*smoothstep(.51,1.26,axial)*(1.-smoothstep(1.46,2.12,along)),inside_car);
  col*=.79-base_occlusion;
  col+=vec3(.23,.211,.179)*lines*(.7+.3*panel_hit)*(.2+.8*fres)*smoothstep(.0,.14,r.y);
  col+=vec3(.016,.043,.064)*(.4+.5*cos(1.0472*p.x))*(1.-smoothstep(.0,2.6,abs(p.z-2.5)));
 }
 ALBEDO=col*vec3(1.,.97,.936);
}
"""
const WINDOW="""
shader_type spatial;
render_mode unshaded,blend_mix;
void fragment(){
 vec3 r=reflect(-normalize(mat3(INV_VIEW_MATRIX)*VIEW),normalize(mat3(INV_VIEW_MATRIX)*NORMAL));
 float fres=pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),3.0);
 float glint=pow(max(0.0,cos(r.y*16.0-1.5)),32.0)*smoothstep(0.05,0.35,r.y);
 ALBEDO=vec3(0.085,0.143,0.153)+vec3(0.65,0.61,0.55)*glint;
 ALPHA=0.074+0.23*fres+0.105*glint;
}
"""
var lcd=[]
var station_lcd=[]
var last_message=""
func service(current,target,arriving,on_board,phase,eastbound):
 var txt=("下一站   "+arriving if on_board else "往    "+target)
 if phase in ["open","stop","exit"]:txt="到達   "+arriving+"    請小心月台空隙"
 if txt==last_message:return
 last_message=txt
 for l in lcd:l.text=txt
 for l in station_lcd:
  l.text=("往  "+target+"     →" if eastbound else "←     往  "+target) if not on_board else "列車運行中   Train in service"
var _stops:Array
var _train:Node3D
var _train_doors:Array[Node3D]=[]
var _platform_doors:Array[Node3D]=[]
var _route_lights:Array[Node3D]=[]
var _active_stop=-1
var _box=BoxMesh.new()
var _tube=CylinderMesh.new()
var _solid:ShaderMaterial
var _window:ShaderMaterial
var _streams=[[],[],[]]
var _tints={}
var _root:Node3D

func _finish(code:String)->ShaderMaterial:
 var mat=ShaderMaterial.new()
 var shader=Shader.new()
 shader.code=code
 mat.shader=shader
 return mat

func _group(parent:Node3D,title:String,x:float=0.0)->Node3D:
 var g=Node3D.new()
 g.name=title
 g.position.x=x
 parent.add_child(g)
 return g

func build(stops:Array,cn:Array,en:Array):
 _stops=stops.duplicate()
 _tube.top_radius=0.5
 _tube.bottom_radius=0.5
 _tube.height=1.0
 _tube.radial_segments=10
 _tube.rings=0
 _solid=_finish(FINISH)
 _window=_finish(WINDOW)
 _train=_group(self,"APM")
 _root=_train
 for at in [-18,-6,6,18]:
  for d in SIDES:
   _b(at,2.024,d*1.329,3.52,.213,.066,SEAL)
   _label("旅客捷運系統",at,2.024,d*1.289,.123,3.29,AMBER,PI if d==1 else .0)
   lcd.append(_root.get_child(-1))
  for j in 7:
   _b(at,2.375,(j-3)*.074,11.64,.034,.024,"536064",STEEL)
  for s in SIDES:
   for j in 10:
    _b(at+(j-4.5)*.407,.227,s*1.343,.015,.247,.022,"202f34")
 for x in [-18,-6,6,18]:
  _car(x)
 for x in [-12,0,12]:
  _bellows(x)
 for s in SIDES:
  _windshield(s)
 _flush()
 for s in SIDES:
  _root=_group(_train,"CarDoors%d"%s)
  _train_doors.append(_root)
  for x in DOORS:
   _leaf(x,s)
  _flush()
 for i in stops.size():
  var station=_group(self,"Platform%d"%i,stops[i])
  _root=station
  _hall(i,cn[i],en[i])
  _flush()
  for s in SIDES:
   _root=_group(station,"Screens%d"%s)
   _platform_doors.append(_root)
   for x in DOORS:
    _screen_leaf(x,s)
   _flush()
  _root=_group(_train,"MapLight%d"%i)
  _route_lights.append(_root)
  for x in DOORS:
   _b(x+(2-i)*0.33,2.29,1.297,0.082,0.058,0.009,AMBER,LAMP)
  _flush()
 _guideway()
 _root=null
 pose(0.0,0.0)

func pose(train_x:float,doors:float):
 _train.position.x=train_x
 var nearest=0
 for i in _stops.size():
  if absf(train_x-_stops[i])<absf(train_x-_stops[nearest]):
   nearest=i
 if nearest!=_active_stop:
  for i in _stops.size():
   _route_lights[i].visible=i==nearest
   _platform_doors[i*2].position.x=0.0
   _platform_doors[i*2+1].position.x=0.0
  _active_stop=nearest
 var travel=clampf(doors,0.0,1.0)*0.914
 for j in 2:
  _train_doors[j].position.x=travel*SIDES[j]
  _platform_doors[nearest*2+j].position.x=travel*SIDES[j]

# Two opaque streams, one translucent. Sliding leaves on each side share
# one transform across all eight apertures, independent of the fixed glazing.
func _b(x:float,y:float,z:float,w:float,h:float,d:float,tint:String,kind:int=PLAIN,rot:Vector3=Vector3.ZERO,round_section:bool=false):
 if not _tints.has(tint):
  _tints[tint]=Color(tint).srgb_to_linear()
 var basis=Basis.from_euler(rot)*Basis.from_scale(Vector3(w,h,d))
 var idx=2 if kind==GLASS else (1 if round_section else 0)
 _streams[idx].append([Transform3D(basis,Vector3(x,y,z)),_tints[tint],Color(x,y,z,kind)])

func _flush(limit:float=155.0):
 for k in 3:
  var entries:Array=_streams[k]
  if entries.is_empty():continue
  var mm=MultiMesh.new()
  mm.transform_format=MultiMesh.TRANSFORM_3D
  mm.use_colors=true
  mm.use_custom_data=true
  mm.mesh=_tube if k==1 else _box
  mm.instance_count=entries.size()
  for i in entries.size():
   mm.set_instance_transform(i,entries[i][0])
   mm.set_instance_color(i,entries[i][1])
   mm.set_instance_custom_data(i,entries[i][2])
  var inst=MultiMeshInstance3D.new()
  inst.multimesh=mm
  inst.material_override=_window if k==2 else _solid
  inst.layers=2
  inst.visibility_range_end=limit
  inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  _root.add_child(inst)
  entries.clear()

func _label(text:String,x:float,y:float,z:float,height:float,width:float,tint:String=WHITE,yaw:float=0.0):
 var l=Label3D.new()
 l.font=FONT
 l.font_size=64
 l.text=text
 l.pixel_size=minf(height/64.0,width/maxf(1.0,FONT.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,64).x))
 l.modulate=Color(tint)
 l.position=Vector3(x,y,z)
 l.rotation.y=yaw
 l.layers=2
 l.double_sided=false
 l.shaded=false
 l.outline_size=0
 l.visibility_range_end=clampf(height*180.0,6.0,52.0)
 l.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 _root.add_child(l)

func _rod(x:float,y:float,z:float,diam:float,length_m:float,rot:Vector3=Vector3.ZERO,tint:String=AL):
 _b(x,y,z,diam,length_m,diam,tint,STEEL,rot,true)

func _car(x:float):
 _b(x,-0.09,0,11.72,0.18,3.0,"505d62",VINYL)
 _b(x,-0.38,0,11.4,0.4,2.66,DARK)
 _b(x,2.51,0,11.72,0.21,2.98,WHITE)
 for j in 12:
  var cx=x+(j-5.5)*.973
  _b(cx,2.398,0.,.956,.026,.719,"ced5d4")
  for side in SIDES:
   _b(cx,2.378,side*.349,.948,.031,.024,"829091",STEEL)
 for k in [-4.,0.,4.]:
  _rod(x+k,2.363,.0,.184,.061,Vector3.ZERO,"91a1a3")
  _rod(x+k,2.326,.0,.102,.032,Vector3.ZERO,SEAL)
  _rod(x+k,2.305,.0,.043,.015,Vector3.ZERO,BLUE)
 for s in SIDES:
  # Recessed ceiling light, HVAC slots and angled coves.
  _b(x,2.355,s*0.75,11.7,0.105,0.36,AL,STEEL)
  _b(x,2.295,s*0.75,11.65,0.02,0.268,LIGHT,LAMP)
  _b(x,2.39,s*1.105,11.7,0.12,0.48,WHITE,PLAIN,Vector3(s*0.17,0,0))
  for j in 4:
   _b(x,2.40,s*(0.415+0.034*j),11.7,0.018,0.017,DARK)
  _b(x,2.303,s*1.412,11.72,0.266,0.176,WHITE)
  _b(x,2.40,s*1.504,11.7,0.105,0.016,BLUE)
  _b(x,0.003,s*1.33,11.7,0.005,0.061,AMBER)
  _b(x,0.003,s*0.77,11.68,0.004,0.032,"9ea5a0")
  # Each glazed wall bay is interrupted by a pair of doorways.
  _bay(x,4.2,s)
  for d in SIDES:
   _bay(x+d*4.88,1.96,s)
  _rod(x,2.045,s*0.81,0.041,11.26,Vector3(0,0,PI/2))
  for j in range(-5,6):
   _rod(x+j,2.18,s*0.81,0.024,0.24)
   _b(x+j,2.291,s*0.75,0.023,0.037,0.31,AL,STEEL)
   if abs(j)!=3:
    _strap(x+j+0.28,s)
    _strap(x+j-0.28,s)
  for offset in [-5.52,-1.79,1.79,5.52]:
   _rod(x+offset,1.028,s*0.81,0.044,2.056)
   _rod(x+offset,0.037,s*0.81,0.105,0.074)
   _rod(x+offset,1.055,s*0.81,0.05,0.21,Vector3.ZERO,BLUE)
  # Compact lateral perches and a luggage rail leave the aisle open.
  _b(x,0.293,s*1.245,2.91,0.245,0.27,DARK)
  _b(x,0.408,s*1.155,3.08,0.075,0.465,AL,STEEL)
  for k in 5:
   var sx=x+(k-2)*0.607
   _b(sx,0.462,s*1.16,0.59,0.082,0.455,"315459",PLAIN,Vector3(s*0.052,0,0))
   _b(sx,0.627,s*1.324,0.59,0.31,0.071,"426467",PLAIN,Vector3(s*0.115,0,0))
   for rib in 6:
    _b(sx+(rib-2.5)*.087,.635,s*1.28,.011,.229,.012,"254d57",PLAIN,Vector3(s*.115,0,0))
   for d in SIDES:
    _b(sx+d*.278,.55,s*1.135,.023,.108,.314,AL,STEEL)
    _rod(sx+d*.278,.606,s*1.135,.033,.322,Vector3(PI/2,0,0),DARK)
   _rod(sx,0.452,s*0.933,0.074,0.59,Vector3(0,0,PI/2),"25494e")
  for d in SIDES:
   _rod(x+d*4.815,0.75,s*1.23,0.053,1.48,Vector3(0,0,PI/2))
   _rod(x+d*1.79,0.772,s*1.076,0.034,0.551,Vector3(PI/2,0,0))
   _b(x+d*1.79,0.505,s*1.08,0.02,0.476,0.5,AL,GLASS)
 for d in SIDES:
  var dx=x+d*3.0
  # Permanently closed doors on the offside.
  for s in SIDES:
   _leaf(dx,s,-1)
  _b(dx,2.286,1.315,1.84,0.206,0.026,INK)
  _b(dx,2.289,1.299,1.356,0.012,0.005,"86c6e4")
  for i in 6:
   _b(dx+(2.5-i)*0.265,2.29,1.296,0.05,0.044,0.005,WHITE)
  _label("海天     二號     東堂     西堂     中場     衛星",dx,2.228,1.289,0.05,1.55,WHITE,PI)
  _b(dx,2.276,-1.313,1.79,0.158,0.036,SEAL)
  _label("請扶好扶手    Hold on to the handrail",dx,2.277,-1.29,0.066,1.7,AMBER)
  _b(dx,0.005,1.46,1.8,0.011,0.199,AL,STEEL)
  for j in 4:
   _b(dx,0.012,1.408+j*0.04,1.79,0.005,0.009,DARK)
  _b(dx+1.11,1.376,1.344,0.178,0.378,0.04,AL,STEEL)
  _b(dx+1.11,1.362,1.321,0.12,0.083,0.028,"bd3436")
  _label("SOS",dx+1.11,1.362,1.304,0.047,0.107,WHITE,PI)
  for j in 5:
   _b(dx+1.11,1.444+j*0.016,1.316,0.114,0.006,0.007,DARK)
 for j in range(-5,6):
  _b(x+j,2.403,0,0.014,0.01,0.78,AL)
  _b(x+j,0.002,0,0.006,0.003,2.53,"536777")

func _strap(x:float,s:int):
 _b(x,1.975,s*0.81,0.044,0.161,0.027,INK)
 _rod(x,2.044,s*0.81,0.062,0.063,Vector3(0,0,PI/2),BLUE)
 for d in SIDES:
  _rod(x,1.857,s*0.81+d*0.038,0.022,0.135,Vector3(-d*0.58,0,0),"2173be")
 _rod(x,1.801,s*0.81,0.025,0.149,Vector3(PI/2,0,0),"2173be")

func _bay(x:float,w:float,s:int):
 _b(x,0.393,s*1.432,w,0.786,0.136,WHITE)
 _b(x,0.394,s*1.508,w,0.606,0.023,BLUE)
 _b(x,0.738,s*1.51,w,0.039,0.024,"51bed9")
 _b(x,0.08,s*1.352,w,0.158,0.033,AL,STEEL)
 _b(x,2.052,s*1.434,w,0.236,0.132,WHITE)
 for d in SIDES:
  _b(x+d*(w/2-0.145),1.36,s*1.433,0.29,1.148,0.134,WHITE)
  _b(x+d*(w/2-0.282),1.36,s*1.427,0.056,1.141,0.144,SEAL)
  _b(x+d*(w/2-0.033),1.077,s*1.436,0.063,2.15,0.161,AL,STEEL)
  _b(x,1.36+d*0.551,s*1.427,w-0.55,0.055,0.144,SEAL)
 _b(x,1.36,s*1.438,w-0.57,1.1,0.013,"97c6d1",GLASS)
 if w>3:
  _b(x,1.36,s*1.445,0.054,1.097,0.101,SEAL)

func _leaf(x:float,d:int,s:int=1):
 var cx=x+0.45*d
 var z=s*1.551
 _b(cx,0.42,z,0.897,0.84,0.053,WHITE)
 _b(cx,0.395,z+s*0.03,0.892,0.608,0.011,BLUE)
 _b(cx,0.74,z+s*0.03,0.892,0.04,0.011,"51bed9")
 _b(cx,0.076,z-s*0.032,0.893,0.138,0.017,AL,STEEL)
 _b(cx,2.038,z,0.897,0.264,0.053,WHITE)
 _b(cx,1.375,z,0.702,1.064,0.011,AL,GLASS)
 for j in SIDES:
  _b(cx+j*0.402,1.373,z,0.094,1.067,0.053,WHITE)
  _b(cx+j*0.347,1.373,z,0.039,1.07,0.061,SEAL)
  _b(cx,1.373+j*0.528,z,0.691,0.044,0.061,SEAL)
  for k in SIDES:
   _b(cx+j*0.313,1.373+k*0.489,z,0.094,0.028,0.058,SEAL,PLAIN,Vector3(0,0,-k*j*PI/4))
 _b(cx-d*0.433,1.08,z,0.034,2.16,0.068,SEAL)
 _b(cx-d*0.401,1.08,z-s*0.029,0.025,2.133,0.01,AMBER)
 _b(cx,1.995,z-s*0.032,0.587,0.073,0.011,"b6343a")
 _label("切勿倚靠車門" if d>0 else "Do not lean on doors",cx,1.995,z-s*0.041,0.045,0.539,WHITE,PI if s>0 else 0.0)

func _bellows(x:float):
 _b(x,-0.041,0,0.28,0.082,2.973,AL,STEEL)
 _b(x,2.346,0,0.28,0.281,2.985,SEAL)
 for s in SIDES:
  _b(x,1.127,s*1.269,0.28,2.257,0.439,SEAL)
  for j in 7:
   var ax=x+(j-3)*0.04
   _rod(ax,1.099,s*1.05,0.041,2.208,Vector3.ZERO,"5a6875")
   _b(ax,0.002,s*0.527,0.011,0.004,1.052,DARK)
   _rod(ax,2.205,s*0.526,0.043,1.052,Vector3(PI/2,0,0),"5a6875")

func _windshield(s:int):
 _b(23.927*s,0.415,0,0.214,0.83,2.976,WHITE)
 _b(23.896*s,2.314,0,0.213,0.539,2.976,SEAL)
 _b(23.948*s,1.44,0,0.021,1.236,2.695,AL,GLASS)
 _b(23.773*s,0.848,0,0.47,0.085,2.879,DARK)
 _rod(23.39*s,1.019,0,0.052,2.697,Vector3(PI/2,0,0))
 for d in SIDES:
  _b(s*23.917,1.44,d*1.36,0.226,1.238,0.259,SEAL)
  _b(s*24.041,0.482,d*1.057,0.041,0.13,0.451,LIGHT,LAMP)
  _rod(23.393*s,0.514,d*1.321,0.051,1.026)
 _label("香港國際機場    Hong Kong International Airport",23.782*s,2.184,0,0.084,2.414,AMBER,-s*PI/2)

func _hall(i:int,cn:String,en:String):
 var enamel=["14607b","116953","785227","843f2e","4b3c78","166358"][i]
 var light=["9be2f8","89e4cf","ffe2a2","ffb79d","dccaff","a7f5d7"][i]
 _b(0,-0.19,5.825,62,0.38,8.35,"999f9d",PAVING)
 _b(0,3.736,5.825,62,0.21,8.35,DARK)
 _b(0,1.806,10.085,62,3.621,0.201,SEAL)
 _b(0,1.796,-2.64,62,3.644,0.19,DARK)
 _b(0,3.715,-0.475,62,0.228,4.499,"54616c")
 for s in SIDES:
  _b(s*31.075,1.835,5.823,0.15,3.67,8.4,AL,STEEL)
  _b(s*31.075,3.306,-0.405,0.15,0.81,4.7,DARK)
  _b(s*31.075,1.451,2.131,0.15,2.905,0.871,DARK)
  _b(s*30.975,1.815,6.12,0.063,2.747,6.636,"32535b",CAST_GLASS)
  _b(s*27.443,1.142,1.714,7.117,2.269,0.035,AL,GLASS)
  for j in 5:
   _b(s*(24.05+1.72*j),1.127,1.711,0.102,2.253,0.139,AL,STEEL)
  for j in 14:
   var x=s*(2.32+j*2.11)
   _b(x,1.817,9.944,2.084,3.616,0.102,["325450","46576c","30555e","48555c","27464f","2b6368"][i],CAST_GLASS)
   _b(x+s*1.042,1.817,9.878,0.023,3.618,0.052,AL,STEEL)
  _b(s*16.133,0.141,9.858,29.697,0.282,0.102,AL,STEEL)
  _b(s*16.133,3.361,9.812,29.697,0.046,0.086,"c2faff",LAMP)
 for j in range(-31,31):
  var x=j+0.5
  _b(x,3.604,5.823,0.987,0.102,8.35,enamel if j%6 in [0,1] else "aab3b2")
  for z in [3.26,5.98,8.94]:
   for rib in 4:
    _b(x,3.528,z+.136*rib,.982,.067,.045,"879695",STEEL)
  if j%4==0:
   _rod(x,3.49,4.81,.198,.09,Vector3.ZERO,"566169")
   _rod(x,3.436,4.81,.138,.028,Vector3.ZERO,SEAL)
  for k in 4:
   _b(x,3.55,4.006+0.043*k,0.911,0.02,0.018,DARK)
 for j in 3:
  var z=2.75+j*2.88
  _b(0,3.54,z,62,0.087,0.513,AL,STEEL)
  _b(0,3.483,z,62,0.034,0.32,DARK)
  for k in range(-15,16):
   _b(k*2,3.459,z,1.973,0.031,0.236,LIGHT,LAMP)
 for z in [2.194,4.286,7.197,9.338]:
  _b(0,3.545,z,61.988,0.032,0.066,DARK)
 for k in [-24.,-12.,12.,24.]:
  for j in 7:
   _b(k+(j-3)*.64,.432,9.227,.62,.091,.517,"385c6c")
   _b(k+(j-3)*.64,.694,9.483,.62,.47,.084,"3d6977",PLAIN,Vector3(-.136,0,0))
   _rod(k+(j-3)*.64,.19,9.245,.068,.384)
  _b(k,.343,9.236,4.48,.081,.178,AL,STEEL)
 _b(0,0.003,2.008,62,0.006,0.114,AMBER)
 _b(0,0.004,2.167,62,0.007,0.067,DARK)
 for j in 4:
  _b(0,0.004,6.238+j*0.064,62,0.009,0.032,"838b8f")
  _b((j-1.5)*0.069,0.005,7.936,0.034,0.011,3.03,"81898f")
 for x in range(-30,31,2):
  _b(x,1.624,-2.521,1.968,3.147,0.092,"436773",STEEL)
 _b(0,1.617,-2.454,62,0.814,0.073,INK)
 _b(0,2.099,-2.452,62,0.043,0.075,"8cd5ff",LAMP)
 for x in [-24,-12,0,12,24]:
  _label(cn,x,1.735,-2.402,0.32,5.359)
  _label(en,x,1.426,-2.402,0.212,5.359)
  if x==0:continue
  _b(x,1.77,9.837,6.74,0.982,0.09,INK)
  _b(x,1.283,9.784,6.732,0.021,0.03,AMBER,LAMP)
  _label(cn,x,1.938,9.776,0.387,6.195,WHITE,PI)
  _label(en,x,1.529,9.776,0.244,6.195,WHITE,PI)
 _b(0,2.445,1.735,62,0.55,0.248,enamel)
 _b(0,2.182,1.867,62,0.037,0.025,["6ed7ee","67d9c8","ffcd52","f5a578","b69cfa","91f3d0"][i],LAMP)
 _b(0,3.144,1.735,62,0.848,0.2,enamel,STEEL)
 for j in 6:
  _b(0,2.878+j*0.065,1.844,62,0.024,0.023,DARK)
 for n in 5:
  var cx=(n-2)*12.
  _b(cx,2.436,1.872,11.78,.425,.042,enamel)
  _label(["01    海天碼頭","02    二號客運大樓","03    東大堂","04    西大堂","05    中場客運廊","06    T2 衛星廊"][i],cx-3.56,2.44,1.901,.226,4.,WHITE)
  for j in 6:
   _b(cx+j*.62-.9,2.44,1.905,.79,.034,.021,light,LAMP)
   var h0=.212 if j==i else .09
   _b(cx+j*.62-.9,2.44,1.922,h0,h0,.026,AMBER if j==i else WHITE,LAMP)
  _label("APM     "+str(i+1)+" / 6",cx+4.37,2.44,1.903,.18,2.5,light)
 for k in DOORS.size():
  _screens(DOORS[k],k)
 var tone=["6ed7ee","67d9c8","ffcd52","f5a578","b69cfa","91f3d0"][i]
 var code=["SKY","T2","T1 E","T1 W","MID","T2 S"][i]
 var areas=["轉乘碼頭  ·  暫未開放","旅客登記  /  301 – 304","登機閘口  1 – 36   /   511 – 525","登機閘口  40 – 71","登機閘口  201 – 230","登機閘口  305 – 352"][i]
 for side in SIDES:
  _b(side*30.9,1.784,6.17,.14,2.68,6.36,INK)
  _b(side*30.82,2.96,6.17,.034,.072,6.22,tone,LAMP)
  _label(code,side*30.809,2.2,6.17,.898,5.86,tone,-side*PI*.5)
  _label(areas,side*30.809,1.18,6.17,.303,5.75,WHITE,-side*PI*.5)
 for j in [-6.,6.,-18.,18.]:
  _b(j,1.87,9.81,5.86,1.9,.082,INK)
  _b(j,2.76,9.75,5.86,.062,.041,tone,LAMP)
  _label(code,j,2.16,9.738,.58,4.77,tone,PI)
  _label(areas,j,1.48,9.738,.219,5.4,WHITE,PI)
 for x in [-18,0,18]:
  _sign(x,cn,en,i)
 for x in [-24,-12,12,24]:
  for d in SIDES:
   _b(x+d*2.16,1.71,9.668,.29,3.45,.43,AL,STEEL)
   _b(x+d*2.16,1.78,9.431,.214,2.83,.037,INK)
   _b(x+d*2.16,1.78,9.402,.049,2.78,.021,LIGHT,LAMP)
  _b(x,2.572,9.62,3.87,.389,.12,SEAL)
  _label("往   一號客運大樓",x,2.575,9.548,.14,3.53,AMBER,PI)
  station_lcd.append(_root.get_child(-1))
  for j in 5:
   var sx=x+(j-2)*.618
   _b(sx,.46,9.31,.593,.062,.516,AL,STEEL)
   _b(sx,.713,9.547,.593,.486,.058,AL,STEEL,Vector3(.115,0,0))
   _b(sx,.716,9.501,.528,.367,.039,"4b6363")
   _b(sx,.492,9.287,.523,.047,.422,"415358")
   _rod(sx,.216,9.33,.082,.432)
  _b(x,.319,9.32,3.03,.066,.091,SEAL)
 for j in 31:
  _b((j-15)*2,3.472,8.593,1.96,.058,.104,"efdfca",LAMP)
 if i>0:_lift()
 else:
  _b(0,1.68,9.74,6.74,1.21,.12,INK)
  _label("碼頭暫未開放",0,1.91,9.66,.287,5.8,AMBER,PI)
  _label("Pier closed    /    Return by APM",0,1.48,9.66,.176,5.8,WHITE,PI)

func _sign(x:float,cn:String,en:String,i:int):
 for s in SIDES:
  _rod(x+s*2.59,3.351,4.675,0.034,0.457)
 _b(x,2.805,4.675,6.027,0.79,0.147,SEAL)
 _b(x,2.805,4.675,5.956,0.738,0.163,INK)
 _b(x-0.61,2.806,4.76,0.012,0.54,0.012,AL)
 _label(["SKY","T2","T1 E","T1 W","MID","T2 S"][i],x-1.741,2.935,4.768,0.244,2.142,["6ed7ee","67d9c8","ffcd52","f5a578","b69cfa","91f3d0"][i])
 _label(["碼頭暫未開放","登機閘 301 – 304","1 – 36   /   511 – 525","40 – 71","201 – 230","305 – 352"][i],x-1.741,2.651,4.768,0.15,2.084)
 _label(cn,x+1.175,2.938,4.768,0.231,3.246)
 _label(en,x+1.175,2.653,4.768,0.165,3.246)
 var color=["6ed7ee","67d9c8","ffcd52","f5a578","b69cfa","91f3d0"][i]
 _b(x,2.457,4.764,5.95,.052,.021,color,LAMP)
 if i==0:
  _label("碼頭暫未開放",x,2.942,4.584,.225,4.5,AMBER,PI)
  _label("Return by APM",x,2.673,4.584,.169,4.5,WHITE,PI)
  return
 _label("升降機往大堂",x-0.35,2.942,4.584,0.228,3.99,AMBER,PI)
 _label("Lift to concourse",x-0.35,2.673,4.584,0.164,3.99,WHITE,PI)
 if x==0:
  _arrow_up(1.994,2.803,4.58)
 else:
  var d=-signf(x)
  var ax=x+2.342*d
  _b(ax,2.804,4.578,0.395,0.073,0.021,AMBER,LAMP)
  for s in SIDES:
   _b(ax+d*0.094,2.804+s*0.085,4.578,0.249,0.073,0.021,AMBER,LAMP,Vector3(0,0,-s*d*PI/4))

func _arrow_up(x:float,y:float,z:float):
 _b(x,y,z,0.077,0.369,0.019,AMBER,LAMP)
 for s in SIDES:
  _b(x+s*0.089,y+0.1,z,0.076,0.262,0.021,AMBER,LAMP,Vector3(0,0,s*PI/4))

func _lift():
 _b(0,1.794,9.8,2.708,3.588,0.379,AL,STEEL)
 _b(0,1.16,9.591,2.02,2.32,0.069,SEAL)
 for s in SIDES:
  _b(s*0.482,1.133,9.557,0.949,2.257,0.052,"a1b1ba",STEEL)
  _b(s*0.998,1.168,9.542,0.101,2.334,0.178,AL,STEEL)
  _b(s*0.94,1.129,9.512,0.014,2.25,0.04,LIGHT,LAMP)
 _b(0,2.42,9.574,0.523,0.17,0.138,SEAL)
 _label("L1",0,2.422,9.496,0.114,0.447,AMBER,PI)
 _b(0,2.974,9.564,2.675,0.69,0.28,INK)
 _arrow_up(0.998,2.974,9.409)
 _label("升降機往大堂",-0.175,3.084,9.415,0.218,1.929,AMBER,PI)
 _label("Lift to concourse",-0.175,2.829,9.415,0.135,1.929,WHITE,PI)
 _b(-1.205,1.186,9.583,0.152,0.478,0.109,DARK)
 _b(-1.205,1.213,9.523,0.077,0.079,0.017,AMBER,LAMP)
 _b(-1.205,1.213,9.51,0.06,0.062,0.019,AL,STEEL)

func _screens(x:float,k:int):
 _label("小心空隙    Mind the gap",x,2.416,1.873,0.103,1.711,AMBER)
 _label("0%d"%(k+1),x-1.157,2.42,1.875,0.19,0.334)
 _b(x,2.553,1.865,0.359,0.037,0.027,"ffd956",LAMP)
 _b(x,0.005,1.798,1.811,0.009,0.293,AL,STEEL)
 for d in SIDES:
  var fx=x+d*1.95
  _b(fx,1.103,1.75,2.1,2.166,0.021,AL,GLASS)
  _b(fx,0.105,1.753,2.098,0.21,0.106,AL,STEEL)
  _b(fx,1.022,1.765,2.1,0.104,0.029,INK)
  _b(fx,1.1,1.77,2.1,0.023,0.029,"99d6e8")
  _b(fx,2.117,1.746,2.1,0.11,0.105,AL,STEEL)
  for dx in [0.94,1.97,2.961]:
   _b(x+d*dx,1.092,1.762,0.078,2.184,0.143,AL,STEEL)
   _b(x+d*dx,1.096,1.833,0.026,2.162,0.017,DARK)
  for j in 6:
   _b(x+d*(1.111+j*0.302),1.131,1.777,0.054,0.021,0.013,WHITE)
  # Keep the centre clear for alighting passengers.
  _b(x+d*1.004,0.007,3.031,0.054,0.01,1.625,BLUE)
  _b(x+d*1.463,0.007,2.251,0.923,0.01,0.068,BLUE)
  _b(x+d*1.899,0.007,3.031,0.054,0.01,1.625,BLUE)
  _b(x+d*1.455,0.007,3.207,0.091,0.01,0.554,BLUE)
  for r in SIDES:
   _b(x+d*1.455+r*0.093,0.007,3.022,0.272,0.01,0.103,BLUE,PLAIN,Vector3(0,-r*PI/4,0))
  for j in 3:
   for n in 6:
    _b(x+d*(1.138+n*0.123),0.009,2.427+j*0.109,0.052,0.017,0.052,"e6bd52",PLAIN,Vector3.ZERO,true)

func _screen_leaf(x:float,s:int):
 var cx=x+s*0.45
 _b(cx,1.087,1.647,0.895,2.155,0.017,AL,GLASS)
 _b(cx,0.071,1.648,0.897,0.134,0.058,AL,STEEL)
 _b(cx,2.136,1.648,0.897,0.068,0.057,AL,STEEL)
 _b(cx,1.023,1.648,0.897,0.105,0.035,INK)
 _b(cx,1.102,1.649,0.897,0.021,0.034,"a4d7ed")
 _b(cx-s*0.431,1.085,1.645,0.038,2.161,0.061,SEAL)
 _b(cx-s*0.397,1.085,1.647,0.029,2.159,0.057,AMBER)
 _b(cx+s*0.43,1.085,1.645,0.04,2.161,0.061,AL,STEEL)
 for j in 3:
  _b(cx+(j-1)*0.211,1.149,1.647,0.054,0.025,0.031,WHITE)

func _guideway():
 var left:float=_stops.front()-103.0
 var right:float=_stops.back()+103.0
 _root=_group(self,"Track")
 _b((left+right)/2,-0.928,0,right-left,0.334,5.401,DARK,CONCRETE)
 for s in SIDES:
  _b((left+right)/2,-0.647,s*0.986,right-left,0.23,0.465,"535960",CONCRETE)
  _b((left+right)/2,-0.52,s*0.986,right-left,0.024,0.324,"343a44")
  _b((left+right)/2,-0.552,s*1.479,right-left,0.124,0.098,AL,STEEL)
  _b(left if s<0 else right,1.15,0,0.195,4.42,5.41,SEAL)
 _flush(right-left)
 for i in _stops.size()+1:
  var a:float=left if i==0 else _stops[i-1]+31
  var b:float=right if i==_stops.size() else _stops[i]-31
  while a<b:
   var span=minf(120.0,b-a)
   _root=_group(self,"Bore%d"%int(a),a)
   _tunnel(span)
   _flush(255.0)
   a+=span

func _tunnel(length_m:float):
 var x=length_m/2
 _b(x,3.058,0,length_m,0.3,5.375,"454e53",CONCRETE)
 for s in SIDES:
  _b(x,1.1,s*2.606,length_m,3.969,0.202,"60717a",CONCRETE)
  _b(x,2.742,s*2.34,length_m,0.141,0.611,"596775",CONCRETE,Vector3(s*PI/4,0,0))
  _b(x,-0.177,s*2.153,length_m,0.157,0.689,"596370",CONCRETE)
  _b(x,0.477,s*2.379,length_m,0.313,0.147,SEAL)
  for k in 3:
   _b(x,0.401+k*0.097,s*2.265,length_m,0.038,0.086,"697e82" if k!=1 else "ce702e",CONCRETE)
  _b(x,1.92,s*2.368,length_m,0.094,0.081,DARK)
  for j in range(0,int(length_m),4):
   _b(j,1.095,s*2.454,0.136,3.57,0.141,"3c464e",CONCRETE)
   _b(j,0.486,s*2.201,0.082,0.531,0.038,"74848d",CONCRETE)
   if j%12==0:
    _b(j,2.142,s*2.304,1.541,0.213,0.202,DARK,CONCRETE)
    _b(j,2.142,s*2.188,1.296,0.123,0.042,"fce8cd" if s<0 else "c9e6ff",LAMP)
   if j%36==12:
    _b(j,1.25,s*2.269,0.944,0.935,0.229,"697a7d",CONCRETE)
    _b(j,1.413,s*2.143,0.23,0.121,0.033,"ffb32e",LAMP)
 for j in range(0,int(length_m),4):
  _b(j,2.866,0,0.147,0.137,4.832,DARK,CONCRETE)

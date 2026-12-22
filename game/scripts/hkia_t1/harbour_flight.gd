extends RefCounted
# harbour_flight.gd - the Hong Kong Harbour scenic return flight.
#
# Motion is a pure function of the flight clock (clock += dt * time_scale), so
# Space skipping and Shift fast-forward can never leave the aircraft between
# profiles.  The profiles below are parameterised per airframe (A359 / B77W /
# A333 / B789 / A20N / A21N / B744 / A343 / A388): taxi -> takeoff roll -> rotation at Vr -> liftoff -> climb ->
# scenic route -> decelerating approach -> flare -> main-gear touchdown ->
# derotation -> reverse/autobrake rollout -> taxi-in.  Main gear is the pitch
# pivot on the ground (lever = measured main-gear arm, metres), and the takeoff
# pitch maxima keep the tail cone clear of the runway for all nine meshes.
#
# Controls: hold Shift = smooth x1 -> x3.5 time acceleration, T cycles 1x/2x/3x,
# Space / Enter / N = next phase (single stage, unchanged), V view, Q return,
# P mute the PA voice (subtitles stay).  The sound stage lives in sound.gd /
# flight_audio.gd / announcements.gd; this file only publishes telemetry.
const Field=preload("res://scripts/flights.gd")
const Cabin=preload("res://scripts/hkia_t1/cabin.gd")
# Main-gear axle arm behind nose datum (m) for a359/b77w/a333/b789/a20n/a21n/b744/a343/a388.
const LEVER=[33.29,37.11,31.55,31.24,17.71,21.97,33.35,32.55,36.85]
# Lowest tail-cone sample (y, z from nose) - used for the tailstrike audits.
const TAIL_Y=[5.11,4.57,4.50,3.46,2.77,1.96,6.02,5.59,6.85]
const TAIL_Z=[57.85,65.05,54.86,53.97,30.50,33.20,66.,58.,65.]
# Takeoff: Vr (m/s), net accel, rotation seconds, max attitude, initial climb rate,
# vertical-speed ramp, climb angle-of-attack.
const TO_VR=[73.0,76.5,70.5,72.5,72.5,74.5,74.6,72.7,74.9]
# Tuned net acceleration at a representative load, not aircraft performance data.
const TO_ACC=[1.33,1.29,1.40,1.37,1.77,1.61,1.28,1.21,1.18]
const TO_ROT=[3.9,4.25,3.95,4.,3.55,3.84,4.44,4.28,4.78]
const RESPONSE=[3.4,3.85,3.5,3.36,2.7,2.88,4.05,3.93,4.32]
const GEAR_TIME=[9.2,10.4,9.,9.6,7.2,7.6,11.4,10.6,12.1]
const TO_PMAX=[0.172,0.142,0.160,0.138,0.160,0.150,.144,.155,.147]
const TO_VS=[9.8,10.2,9.4,10.0,8.8,9.2,9.7,9.25,9.5]
const TO_RAMP=[5.0,4.6,4.8,4.6,4.6,4.8,4.7,4.8,4.6]
const TO_AOA=[0.054,0.045,0.052,0.045,0.052,0.050,.048,.052,.049]
# Landing: Vref, touchdown attitude, derotation seconds, rollout decel (m/s2).
const VREF=[73.0,76.0,70.0,72.5,68.5,71.5,75.3,72.4,76.2]
const TD_PITCH=[0.101,0.092,0.098,0.088,0.098,0.094,.094,.101,.093]
const DEROT=[3.14,3.33,3.05,3.12,2.83,2.95,3.36,3.32,3.59]
const SETTLE=[.31,.38,.32,.34,.25,.28,.34,.35,.39]
const LIFT_ATTITUDE=[.120,.111,.116,.108,.119,.114,.112,.116,.107]
const ROLL_DECEL=[1.69,1.66,1.67,1.74,1.85,1.80,1.62,1.63,1.59]
const TAXI_V=11.5
const TAXI_ACC=9.5
const TAXI_DEC=7.
const TAXI_TO_V=8.5
# Measured local stations from airside.hkm. Roll toward decreasing X.
const THRESHOLD_X=4042.4
const TAKEOFF_START_X=3780.0
const RUNWAY_END_X=144.0
const JOIN_X=-740.
const CRUISE_V=132.0
const TD_X=3650.
const FLARE_H=12.5
const FLARE_X=TD_X+317.
const GLIDE=.052408
const V_LAND=7.5
const TAXI_IN_T=14.0
const SKIP_STOPS=7

var active=false
var g
var t
var jet
var clock=0.
var view=0
var seats
var skyline_ranges={}
func _skyline(on:bool):
 if g.city.region.flight_view==on:return
 g.city.region.set_flight_view(on)
 if on:
  var horizon=[8250.,10500.,13100.][g.city.world_lod]
  for tower in g.city.high_rises.values():
   skyline_ranges[tower]=tower.visibility_range_end
   tower.visibility_range_end=maxf(tower.visibility_range_end,horizon)
 else:
  for tower in skyline_ranges:
   if is_instance_valid(tower):tower.visibility_range_end=skyline_ranges[tower]
  skyline_ranges.clear()
 last=Vector3.INF
const Kai=preload("res://scripts/hkia_t1/kai_tak.gd")
var heritage=false
var outbound_kai
var push_time=0.
var lamps
var model=0
var phase=""
var saved={}
var path=Curve3D.new()
var taxi=Curve3D.new()
var field=Transform3D(Basis(Vector3.UP,Field.ROT),Field.WORLD)
var take=0.
var cruise=0.
var approach=0.
var land=0.
var end=0.
var pass_by=0.
# New public timing anchors (all flight-clock seconds).
var final_at=0.
var rotate_at=0.
var liftoff_at=0.
var gear_down_at=0.
var flap_at=0.
var stow_at=0.
var brake_at=0.
# Telemetry consumed by flight_audio.gd / announcements.gd / tests.
var stage="taxi"
var gs=0.
var vs=0.
var height=0.
var thrust=0.
var rev=0.
var brk=0.
var on_ground=true
var shake=0.
var time_scale=1.
var speed_mode=0
var hold_boost=false
var test_boost=false
var last=Vector3.INF
var dbg={}
var window
var line_mesh
var plane_start
var hidden=[]
var seat_angle=0.
var seat_pitch=0.
var flight_no=""
var dest_cn=""
var dest_en=""
var gate=""
var airline=""
var _taxi_len=0.
var _taxi_d_acc=0.
var _taxi_d_dec=0.
var _taxi_t_cruise=0.
var _route_len=0.
var _route_t_total=0.
var _tab_s=PackedFloat32Array()
var _tab_t=PackedFloat32Array()
var _to_trot=0.
var _to_tlift=0.
var _to_T=0.
var _to_h=0.
var _to_pitch=0.
var _to_y=0.
var _to_vend=0.
var _flare_pitch0=0.
var _flare_y=0.
var _flare_slope=0.
var _flare_v0=0.
var _flare_v1=0.
var _flare_t=0.
var _flare_a=0.
var _flare_a1=0.
var _flare_b=0.
var _flare_c=0.
var _td_pitch=0.
var _v_td=0.
var _v_at06=0.
var _roll_a=0.
var _roll_t=0.
var _stow_dt=0.
var _x_land=0.
var _last_tick_clock=-1e9
var actuators=preload("res://scripts/hkia_t1/airframe_motion.gd").new()
const Sat=preload("res://scripts/hkia_t1/t2_satellite.gd")
const Pier=preload("res://scripts/hkia_t1/t2_airside.gd")
const SPOOL_RAMP=4.4

func local_air(x,y,z):
 return field*Vector3(x,y,z)
func curve(points,c):
 c.clear_points()
 c.bake_interval=4. if c==path else 1.
 for i in points.size():
  var a=points[maxi(i-1,0)]
  var b=points[i]
  var d=points[mini(i+1,points.size()-1)]
  var tan=(d-a).normalized()
  var limit=minf(42.,minf(b.distance_to(a),b.distance_to(d))*.41) if c==taxi else INF
  c.add_point(b,-tan*minf(limit,b.distance_to(a)*.31),tan*minf(limit,b.distance_to(d)*.31))

func _integ_smooth(s:float,T:float)->float:
 if s<=0.:return 0.
 if s<=T:return s*s*s/(T*T)-s*s*s*s/(2.*T*T*T)
 return s-T*.5

func _taxi_d(tm:float)->float:
 if tm<=TAXI_ACC:return .5*(TAXI_V/TAXI_ACC)*tm*tm
 if tm<=TAXI_ACC+_taxi_t_cruise:return _taxi_d_acc+TAXI_V*(tm-TAXI_ACC)
 var u=clampf(tm-TAXI_ACC-_taxi_t_cruise,0.,TAXI_DEC)
 return _taxi_d_acc+TAXI_V*_taxi_t_cruise+TAXI_V*u-.5*((TAXI_V-TAXI_TO_V)/TAXI_DEC)*u*u

func _taxi_v(tm:float)->float:
 if tm<=TAXI_ACC:return TAXI_V*tm/TAXI_ACC
 if tm<=TAXI_ACC+_taxi_t_cruise:return TAXI_V
 var u=clampf(tm-TAXI_ACC-_taxi_t_cruise,0.,TAXI_DEC)
 return TAXI_V-(TAXI_V-TAXI_TO_V)*u/TAXI_DEC

func _route_speed(s:float)->float:
 if s<0.:s=0.
 if s>_route_len:s=_route_len
 var v0=lerpf(_to_vend,CRUISE_V,smoothstep(0.,9000.,s))
 var u=smoothstep(_route_len-15000.,_route_len-900.,s)
 return lerpf(v0,_flare_v0,u)

func _route_time(s:float)->float:
 if _tab_s.is_empty():return 0.
 if s<=0.:return 0.
 if s>=_route_len:return _route_t_total
 var lo=0;var hi=_tab_s.size()-1
 while lo<hi-1:
  var mi=(lo+hi)/2
  if _tab_s[mi]<=s:lo=mi
  else:hi=mi
 var f=clampf((s-_tab_s[lo])/maxf(1e-5,_tab_s[hi]-_tab_s[lo]),0.,1.)
 return lerpf(_tab_t[lo],_tab_t[hi],f)

func _route_s_at(secs:float)->float:
 if _tab_t.is_empty():return 0.
 if secs<=0.:return 0.
 if secs>=_route_t_total:return _route_len
 var lo=0;var hi=_tab_t.size()-1
 while lo<hi-1:
  var mi=(lo+hi)/2
  if _tab_t[mi]<=secs:lo=mi
  else:hi=mi
 var f=clampf((secs-_tab_t[lo])/maxf(1e-5,_tab_t[hi]-_tab_t[lo]),0.,1.)
 return lerpf(_tab_s[lo],_tab_s[hi],f)

# Integrate a smooth thrust rise twice, keeping rotation tied to airspeed.
func roll_distance(u):
 var r=SPOOL_RAMP
 var d=u*u*u*u/(4.*r*r)-u*u*u*u*u/(10.*r*r*r) if u<r else .5*u*u-.5*u*r+.15*r*r
 return TAXI_TO_V*u+TO_ACC[model]*d

func roll_speed(u):
 return TAXI_TO_V+TO_ACC[model]*_integ_smooth(u,SPOOL_RAMP)

func _plan_takeoff():
 var v0=TAXI_TO_V
 var a=TO_ACC[model]
 var rot=TO_ROT[model]
 var t_rot=(TO_VR[model]-v0)/a+SPOOL_RAMP*.5
 var t_lift=t_rot+rot*.66
 var x_lift=TAKEOFF_START_X-roll_distance(t_lift)
 var v_lift=roll_speed(t_lift)
 var a2=a*.5
 var s_end=(-v_lift+sqrt(v_lift*v_lift+2.*a2*(x_lift-RUNWAY_END_X)))/a2
 _to_trot=t_rot
 _to_tlift=t_lift
 _to_T=t_lift+s_end
 _to_h=TO_VS[model]*_integ_smooth(s_end,TO_RAMP[model])
 rotate_at=take+t_rot
 liftoff_at=take+t_lift
 _to_vend=v_lift+a2*s_end
 _to_pitch=atan2(TO_VS[model],_to_vend)+TO_AOA[model]
 _to_y=_to_h+sin(_to_pitch)*LEVER[model]

func _plan_landing():
 var v0=_flare_v0
 var v1=_flare_v1
 _flare_slope=atan(GLIDE)
 var sink0=v0*sin(_flare_slope)
 _flare_a1=sink0*_flare_t/FLARE_H
 var f1=.65*_flare_t/FLARE_H
 _flare_c=f1+_flare_a1-2.
 _flare_b=3.-2.*_flare_a1-f1
 _td_pitch=TD_PITCH[model]
 _v_td=v1
 _v_at06=_v_td-.21
 _roll_a=ROLL_DECEL[model]
 _roll_t=.6+(_v_at06-V_LAND)/_roll_a
 _stow_dt=.6+(_v_at06-30.)/_roll_a
 _x_land=TD_X-(_v_td*.6-.175*.36+_v_at06*(_roll_t-.6)-.5*_roll_a*(_roll_t-.6)*(_roll_t-.6))
 approach=final_at+_flare_t
 land=approach+_roll_t
 end=land+TAXI_IN_T
 if heritage:
  var wheel=Kai.FLARE+FLARE_X-_x_land-LEVER[model]
  end=land+Kai.taxi_length(wheel,LEVER[model])/V_LAND+TAXI_IN_T*.5
 brake_at=approach+.6
 stow_at=approach+_stow_dt

func plan(origin):
 push_time=0.
 if outbound_kai:
  var points=outbound_kai.plan(t.kai_service[15],LEVER[model])
  push_time=outbound_kai.duration
  schedule_departure(points)
  return
 # Track the wing centre, never the nose. The two airport meshes have
 # different piers, so hand over at the first unobstructed marshalling point.
 var grid=FileAccess.get_file_as_bytes("res://world/taxi_clearance.hkd")
 var target=origin*Vector3(0,0,92.)
 var t2=Pier.Pier.FLIGHTS.has(flight_no)
 if t2:target=Vector3(-200.,0.,-480.)
 var cell=Vector2i.ZERO
 var best=INF
 for idx in grid.size():
  if grid[idx]==0:continue
  var cx=idx%350
  var cz=idx/350
  var dist=Vector2(cx*10-500-target.x,cz*10-900-target.z).length_squared()
  if dist<best:
   best=dist
   cell=Vector2i(cx,cz)
 var points=[]
 if t2:
  var z=Pier.bay_z(int(gate)-301)
  for xz in [Vector2(Pier.RUN,z),Vector2(Pier.RUN,-452.),Vector2(-600.,-505.),Vector2(-547.,-529.),Vector2(-288.,-529.),Vector2(-233.,-516.)]:
   points.append(local_air(xz.x,.0,xz.y))
 var satellite=Sat.has_gate(int(gate))
 if satellite:
  var n=int(gate)
  var x=Sat.cx(n)+140.*Sat.side(n)
  var z=Sat.bay(n)
  var route=[Vector2(x,z)]
  if z<0.:
   route.append_array([Vector2(x,-371.),Vector2(x+23.,-422.),Vector2(x+78.,-449.),Vector2(3380.,-449.),Vector2(3440.,-418.),Vector2(3460.,-363.)])
   x=3460.
  route.append_array([Vector2(x,511.),Vector2(x+26.,587.),Vector2(x+99.,615.)])
  for xz in route:points.append(local_air(xz.x,.0,xz.y))
 var prev=0
 for step in (0 if satellite else 500):
  var dir=int(grid[cell.x+cell.y*350])
  if dir!=prev or dir==5:
   points.append(local_air(cell.x*10.-500.,0.,cell.y*10.-900.))
  if dir==5:break
  prev=dir
  cell+=Vector2i((dir-1)%3-1,(dir-1)/3-1)
 # Follow the parallel taxiway, then the end connector. The nose is
 # one model-specific main-gear arm ahead at line-up.
 for xz in [Vector2(2050.,564.),Vector2(2110.,615.),Vector2(3880.,615.),Vector2(3945.,639.),Vector2(3972.,699.),Vector2(3948.,772.),Vector2(3881.,806.31),Vector2(TAKEOFF_START_X+LEVER[model],806.31)]:
  if not satellite or xz.x>2200.:points.append(local_air(xz.x,.0,xz.y))
 schedule_departure(points)

func schedule_departure(points):
 if outbound_kai:outbound_kai.bake(points,taxi)
 else:curve(points,taxi)
 _taxi_len=taxi.get_baked_length()
 _build_track()
 _taxi_d_acc=.5*TAXI_V*TAXI_ACC
 _taxi_d_dec=.5*(TAXI_V+TAXI_TO_V)*TAXI_DEC
 _taxi_t_cruise=maxf(.0,(_taxi_len-_taxi_d_acc-_taxi_d_dec)/TAXI_V)
 take=push_time+TAXI_ACC+_taxi_t_cruise+TAXI_DEC
 _plan_takeoff()
 cruise=take+_to_T
 _build_route()

func _build_route():
 # Fit the glide to the main-wheel datum. The model origin is the nose.
 _flare_pitch0=.102-atan(GLIDE)
 _flare_y=FLARE_H+sin(_flare_pitch0)*LEVER[model]
 _flare_v0=VREF[model]
 _flare_v1=_flare_v0-.8
 _flare_t=2.*(FLARE_X-TD_X)/(_flare_v0+_flare_v1)
 _flare_a=(_flare_v1-_flare_v0)/_flare_t
 var route=[local_air(RUNWAY_END_X,_to_y,806.31),local_air(JOIN_X,_to_y+(RUNWAY_END_X-JOIN_X)*TO_VS[model]/_to_vend,806.31),Vector3(-21500,377,-3430),Vector3(-17600,665,-2160),Vector3(-9800,760,-720),Vector3(-4740,655,25),Vector3(-2380,471,209),Vector3(-800,416,236),Vector3(940,445,170),Vector3(3110,640,-720),Vector3(3810,801,-3000),Vector3(2080,942,-5650),Vector3(-5260,1020,-6830),Vector3(-15700,1080,-7100),Vector3(-24800,880,-4250),local_air(3670.,742.,-1750.),local_air(7340.,550.,-3480.),local_air(9310.,450.,-2960.),local_air(10100.,371.,-1250.),local_air(9540.,308.,219.)]
 for x in [8000.,6650.,5350.,4540.,FLARE_X]:
  route.append(local_air(x,_flare_y+(x-FLARE_X)*GLIDE,806.31))
 if heritage:route=Kai.circuit(route,_flare_y)
 if outbound_kai:route=outbound_kai.route_to_hkg(route,_to_y,TO_VS[model]/_to_vend)
 curve(route,path)
 _route_len=path.get_baked_length()
 # Time table for the varying speed profile (climb accel -> cruise -> decel to Vref).
 _tab_s=PackedFloat32Array()
 _tab_t=PackedFloat32Array()
 var s=.0
 var tt=.0
 var step=20.
 while s<_route_len:
  _tab_s.append(s)
  _tab_t.append(tt)
  var sm=minf(s+step*.5,_route_len)
  tt+=step/_route_speed(sm)
  s+=step
 _tab_s.append(_route_len)
 _tab_t.append(tt)
 _route_t_total=tt
 final_at=cruise+_route_t_total
 _plan_landing()
 var off=clampf(path.get_closest_offset(Vector3(-800,416,236))+392.,0.,_route_len)
 pass_by=cruise+_route_time(off)
 # Flap and gear anchors: first crossings below 640 m / 280 m after the route's
 # highest point. Purely derived from the curve, so skip/boost stay consistent.
 var peak_d=0
 var peak_y=-1e9
 var d=0
 while d<int(_route_len):
  var yy=at(path,d).y
  if yy>peak_y:
   peak_y=yy
   peak_d=d
  d+=80
 var s640=-1.
 var s280=-1.
 d=peak_d
 while d<int(_route_len):
  var ya=at(path,d).y-Field.WORLD.y
  if s640<0. and ya<=640.:s640=float(d)
  if ya<=280.:
   s280=float(d)
   break
  d+=20
 flap_at=cruise+_route_time(s640 if s640>=0. else _route_len-9000.)
 gear_down_at=cruise+_route_time(s280 if s280>=0. else _route_len-3200.)
 if gear_down_at<flap_at+.5:gear_down_at=flap_at+20.

# Integrated trapezoidal pitch rate. Ease the initial stick input, then carry
# positive pitch rate through wheel separation. No pause at the lift boundary.
func _rotation(u:float)->float:
 var duration=_to_tlift-_to_trot
 var ramp=duration*.27
 var elapsed=clampf(u-_to_trot,0.,duration)
 var rate=LIFT_ATTITUDE[model]/(duration-.5*ramp)
 if u<=_to_tlift:return rate*_integ_smooth(elapsed,ramp)
 var t=u-_to_tlift
 var distance=TO_PMAX[model]-LIFT_ATTITUDE[model]
 var span=2.*distance/rate
 if t<span:return LIFT_ATTITUDE[model]+rate*(t-_integ_smooth(t,span))
 return lerpf(TO_PMAX[model],_to_pitch,smoothstep(span,_to_T-_to_tlift,t))

func _takeoff_at(u:float)->Array:
 var a=TO_ACC[model]
 if u<=_to_trot:
  return [TAKEOFF_START_X-roll_distance(u),0.,0.,roll_speed(u),0.,true]
 if u<=_to_tlift:
  return [TAKEOFF_START_X-roll_distance(u),0.,_rotation(u),roll_speed(u),0.,true]
 var s=u-_to_tlift
 var xl=TAKEOFF_START_X-roll_distance(_to_tlift)
 var vl=roll_speed(_to_tlift)
 var a2=a*.5
 var x=xl-(vl*s+.5*a2*s*s)
 var v=vl+a2*s
 var h=TO_VS[model]*_integ_smooth(s,TO_RAMP[model])
 var vv=TO_VS[model]*smoothstep(0.,TO_RAMP[model],s)
 var pitch=_rotation(u)
 return [x,h,pitch,v,vv,false]

func lay_lane():
 if DisplayServer.get_name()=="headless":return
 var mask=Image.create(4864,1800,false,Image.FORMAT_L8)
 var inv=field.affine_inverse()
 # Stamp outer shoulders first, then the centre. Stop short of runway paint.
 for r in [21,18,15]:
  var shade=Color.WHITE*(.15 if r==21 else .27 if r==18 else .49 if r==15 else 1.)
  for j in range(0,int(taxi.get_baked_length()),3):
   var at0=inv*taxi.sample_baked(j,true)
   if at0.z>762.:break
   var x=roundi(at0.x)+768
   var y=roundi(at0.z)+900
   mask.fill_rect(Rect2i(x-r,y-r,r*2,r*2),shade)
 g.bank.mats.ramp.set_shader_parameter("taxi_lane",ImageTexture.create_from_image(mask))
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var mat=StandardMaterial3D.new()
 mat.albedo_color=Color("efb331")
 mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 st.set_material(mat)
 var prev=[]
 for j in range(0,int(taxi.get_baked_length()),2):
  var q=inv*at(taxi,j)
  if q.z>762.:break
  var normal=inv.basis*(at(taxi,j+2)-at(taxi,j-2)).normalized().cross(Vector3.UP)
  var pair=[q+Vector3.UP*.039-normal*.14,q+Vector3.UP*.039+normal*.14]
  if not prev.is_empty():
   for v in [prev[0],prev[1],pair[0],pair[0],prev[1],pair[1]]:
    st.set_normal(Vector3.UP)
    st.add_vertex(v)
  prev=pair
 line_mesh=MeshInstance3D.new()
 line_mesh.mesh=st.commit()
 line_mesh.layers=2
 line_mesh.transform=field
 g.add_child(line_mesh)
 preload("res://scripts/hkia_t1/airfield_lights.gd").new().guidance(line_mesh,g.bank,taxi,inv)

func start(hall):
 if active:return
 t=hall
 g=t.g
 var st=t.stands
 if not st.assigned.has(t.flight_pick):return
 var source=st.assigned[t.flight_pick][1]
 model=st.model_id(t.traveller())
 var f=t.traveller()
 flight_no=str(f[1])
 dest_cn=str(f[2])
 dest_en=str(f[3])
 heritage=f[6]=="KAI"
 outbound_kai=preload("res://scripts/hkia_t1/kai_outbound.gd").new() if f[9]=="KAI" else null
 gate=str(f[4])
 airline=str(f[5])
 plane_start=source.transform
 plan(plane_start)
 if not outbound_kai:lay_lane()
 saved={"hide_hud":g.hide_hud,"far":g.cam.far,"near":g.cam.near,"fov":g.cam.fov,"yaw":g.yaw,"pitch":g.pitch,"first":g.first}
 clock=0.
 view=0
 seats=preload("res://scripts/hkia_t1/seat_view.gd").new()
 seats.boarding(t)
 speed_mode=0
 time_scale=1.
 hold_boost=false
 test_boost=false
 last=Vector3.INF
 _last_tick_clock=-1e9
 shake=0.
 stage="taxi"
 gs=0.;vs=0.;height=0.;thrust=0.;rev=0.;brk=0.;on_ground=true
 phase="滑行至跑道"
 active=true
 g.motion=Vector3.ZERO
 g.release_controls()
 g.avatar.visible=false
 g.shadow.visible=false
 g.explore.room.visible=false
 g.air.mode_inside(false)
 g.city.visible=true
 g.scenery.visible=true
 g.cam.far=24000.
 g.cam.near=.08
 g.city.air_traffic(field.origin if outbound_kai else field*plane_start.origin,g.time,true)
 if outbound_kai:
  g.city.kai_tak.dispatched=f[15]
  source.visible=false
 g.city.airport.reserve(taxi)
 for pair in g.city.airport.planes:
  var obj=pair[0]
  var centre=field*(obj.position+obj.basis.z*32.)
  var pier_jet=String(obj.name).begins_with("T2_")
  var vacate=String(obj.name)=="T2_"+gate if pier_jet else taxi.get_closest_point(centre).distance_to(centre)<78.
  if obj.visible and vacate:
   obj.visible=false
   hidden.append(obj)
 jet=t.b.instance(st.KEYS[model]+"_0",g,Vector3.ZERO,.0,Vector3.ONE,2)
 lamps=preload("res://scripts/hkia_t1/aircraft_lights.gd").attach(jet,model)
 lamps.set_instance_shader_parameter("running",1.)
 preload("res://scripts/hkia_t1/aircraft_lights.gd").cockpit(jet,model,g.bank)
 jet.set_instance_shader_parameter("carrier",float(st.carrier(t.traveller())))
 st.apply_special(t,jet,t.traveller(),true)
 st.repaint(jet,t.traveller())
 jet.set_instance_shader_parameter("gear",1.)
 jet.transform=plane_start if outbound_kai else field*plane_start
 make_frame()
 g.fade_in(.42)
 if seats.previous.is_finite():seats.toggle(self,true)
 g.notice("滑行至跑道    ·    E 客舱 / 机外    WASD 选座    鼠标环视    V 视角    Q 返回",6.5)
 tick(.0)

func make_frame():
 window=MeshInstance3D.new()
 g.cam.add_child(window)
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in 96:
  var p=[]
  for k in [i,i+1]:
   var a=TAU*k/96.
   var v=Vector2(cos(a),sin(a))
   var base=Vector3(.169*signf(v.x)*pow(absf(v.x),.75),.129*signf(v.y)*pow(absf(v.y),.75),0)
   for j in 5:
    p.append(base*[1.,1.025,1.075,1.19,8.][j]+Vector3(0,0,[-.212,-.213,-.206,-.193,-.191][j]))
  for j in 4:
   for n in [0,1,6,0,6,5]:
    st.set_color([Color("101720"),Color("545a60"),Color("aeaaa2"),Color("d6d0c5")][j])
    st.add_vertex(p[n+j])
 var mat=StandardMaterial3D.new()
 mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 mat.vertex_color_use_as_albedo=true
 mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 st.set_material(mat)
 window.mesh=st.commit()
 window.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 window.layers=2

func at(c,d):
 return c.sample_baked(clampf(d,0.,c.get_baked_length()),true)

# Keep painted centreline and traffic reservations intact. Smooth the
# bogie path in local metres so the main wheels cut inside tight turns.
var _track=PackedVector3Array()
var _step=2.
func _build_track():
 var n=ceili(_taxi_len/2.)
 _step=_taxi_len/n
 var inv=field.affine_inverse()
 _track.resize(n+1)
 for i in n+1:_track[i]=inv*at(taxi,i*_step)
 var radius=roundi((9.+LEVER[model]*.32)/_step)
 for pass_id in 3:
  var next=_track.duplicate()
  for i in range(1,n):
   var r=radius
   var centre=_track[i]
   var delta=Vector3.ZERO
   for j in range(i-r,i+r+1):
    if j<0:delta+=2.*_track[0]-_track[-j]-centre
    elif j>n:delta+=2.*_track[n]-_track[2*n-j]-centre
    else:delta+=_track[j]-centre
   next[i]=centre+delta/(2*r+1)
  _track=next
 # The last Bezier has a zero endpoint handle. Ease onto the runway
 # tangent before line-up so even a long nose cannot snap sideways.
 for i in range(maxi(0,n-30),n+1):
  var left=(n-i)*_step
  var straight=Vector3(TAKEOFF_START_X+LEVER[model]+left,0.,806.31)
  if outbound_kai:straight=inv*Kai.at(outbound_kai.START-LEVER[model]-left)
  _track[i]=straight.lerp(_track[i],smoothstep(9.,58.,left))

func _wheel_frame(d):
 var i=clampi(floori(d/_step),0,_track.size()-2)
 var u=clampf(d/_step-i,0.,1.)
 var a=_track[i]
 var b=_track[i+1]-a
 var prev=_track[i-1]-a if i>0 else -b
 var after=_track[i+2]-a if i+2<_track.size() else b*2.
 # Catmull-Rom derivative at the axle, not a secant ahead of the nose.
 var c1=(b-prev)*.5
 var c2=prev+2.*b-after*.5
 var c3=(after-prev-3.*b)*.5
 var vel=c1+u*(2.*c2+3.*u*c3)
 var rear=a+u*(c1+u*(c2+u*c3))
 var k=vel.cross(2.*c2+6.*u*c3).y/maxf(.01,pow(vel.length(),3.))
 return [field*rear,field.basis*vel.normalized(),k]

# Wall-clock playback. Keep distances, acceleration curves and the wheel
# animation in simulation time. Manual time controls override this ramp.
func advance(dt):
 if not active:return
 var rate=1.-smoothstep(liftoff_at,liftoff_at+5.,clock)+smoothstep(approach-7.,approach,clock)
 if clock<take:
  var d=_taxi_d(maxf(0.,clock-push_time))
  var bend=absf(_wheel_frame(d+10.)[2])
  rate*=1.-.86*smoothstep(.004,.021,bend)
 tick(dt,1.+rate)

func tick(dt,base_rate=1.):
 if not active:return
 if seats!=null and seats.seated:seats.motion(dt)
 var held=test_boost or Input.is_physical_key_pressed(KEY_SHIFT)
 hold_boost=held
 var target_scale=3.5 if held else [base_rate,2.,3.][speed_mode]
 if dt<=0.:
  time_scale=target_scale
 else:
  time_scale=lerpf(time_scale,target_scale,1.-exp(-dt*5.2))
  clock+=dt*time_scale
 if clock>=end:
  finish()
  return
 var pos=Vector3.ZERO
 var forward=-field.basis.x
 var pitch=0.
 var bank=0.
 var h=0.
 var gvel=0.
 var vvel=0.
 var grounded=true
 var steering=.0
 var pstage="taxi"
 var pname="滑行至跑道"
 var thrust_t=.22
 var rev_t=0.
 var brk_t=0.
 var shake_t=0.
 if clock<take:
  # Taxi: smooth accel, 13 m/s cruise, brake to 8.5 m/s for the line-up.
  var tm=clampf(clock-push_time,0.,take-push_time)
  var d=clampf(_taxi_d(tm),0.,_taxi_len)
  var frame=outbound_kai.push(clock) if clock<push_time else _wheel_frame(d)
  forward=frame[1]
  pos=frame[0]+forward*LEVER[model]
  var turn=frame[2]*10.
  var axle=LEVER[model]-actuators.Detail.FRONT[model]
  steering=clampf(atan(frame[2]*axle),-.67,.67)
  gvel=_taxi_v(tm)
  if clock<push_time:
   var u=clock/push_time
   gvel=16.5*u*(1.-u)
  bank=clampf(turn*.08,-.006,.006)*clampf(gvel/11.,0.,1.)
  pitch=0.
  h=0.
  grounded=true
  pstage="taxi"
  pname="滑行至跑道" if gvel>9.5 else "进跑道对正"
  if clock<push_time:pname="启德   ·   推出机位"
  thrust_t=.20+.06*clampf(gvel/13.,0.,1.)
  shake_t=.012*clampf(gvel/13.,0.,1.)
 elif clock<cruise:
  var u=clock-take
  var st=_takeoff_at(u)
  var x=float(st[0])
  h=float(st[1])
  pitch=float(st[2])
  gvel=float(st[3])
  vvel=float(st[4])
  grounded=bool(st[5])
  pos=local_air(x,h+sin(maxf(pitch,0.))*LEVER[model],806.31)
  forward=-field.basis.x
  if outbound_kai:
   pos=Kai.at(outbound_kai.START+TAKEOFF_START_X-x,h+sin(maxf(pitch,0.))*LEVER[model])
   forward=Kai.D
  bank=0.
  pstage="takeoff" if grounded else "climb"
  if u<rotate_at-take-.25:pname="起飞滑跑"
  elif u<liftoff_at-take:pname="抬轮"
  elif u<_to_T-1.2:pname="离地爬升"
  else:pname="爬升"
  thrust_t=.26+.74*smoothstep(0.,5.4,u)
  if not grounded:thrust_t=1.0-.16*smoothstep(liftoff_at-take,_to_T,u)

  shake_t=(.016+.037*clampf(gvel/82.,0.,1.))*clampf(u/1.5,0.,1.) if grounded else .008
 elif clock<final_at:
  var secs=clock-cruise
  var d=clampf(_route_s_at(secs),0.,_route_len)
  pos=at(path,d)
  # A centred look-ahead window is deterministic on skips and time scaling.
  # Clamp symmetrically near the joins to keep the nose on the runway axis.
  var speed=_route_speed(d)
  var response=RESPONSE[model]*1.26
  var half_window=response*speed
  var reach=maxf(25.,minf(half_window,minf(d,_route_len-d)))
  var back=at(path,d-reach)
  var ahead=at(path,d+reach)
  var pf=(ahead-back).normalized()
  forward=pf
  var slope=asin(clampf(pf.y,-1.,1.))
  var aa=lerpf(TO_AOA[model],.100,smoothstep(_route_len-11500.,_route_len-120.,d))
  # The Curve3D central-difference tangent bumps right after the low join point;
  # ease from the takeoff attitude into the path's slope (and into the flare
  # attitude at the other end) so pitch rate stays physically small.
  var join=smoothstep(0.,2200.,d)
  var blend_out=smoothstep(_route_len-260.,_route_len,d)
  # looking_at() already tilts the nose along the flight path, so the extra local
  # pitch is the angle of attack; at the joins we compensate the path slope so the
  # total nose-up attitude equals the takeoff/flare attitude exactly.
  pitch=lerpf(_to_pitch-slope,aa,join)
  pitch=lerpf(pitch,_flare_pitch0-slope,blend_out)
  # Infer the turn from two overlapping chords. Roll into a turn before
  # its apex, with a longer response on heavy aircraft. No free-running sway.
  var inbound=(pos-at(path,d-half_window*1.65)).normalized()
  var outbound=(at(path,d+half_window*2.35)-at(path,d+half_window*.70)).normalized()
  # Spatial three-point filter keeps turn entry and release smooth
  # through short curve segments, even at accelerated playback rates.
  var late_in=(at(path,d+half_window*.45)-at(path,d-half_window*1.2)).normalized()
  var late_out=(at(path,d+half_window*2.8)-at(path,d+half_window*1.15)).normalized()
  var early_in=(at(path,d-half_window*.45)-at(path,d-half_window*2.1)).normalized()
  var early_out=(at(path,d+half_window*1.9)-at(path,d+half_window*.25)).normalized()
  var yaw_delta=.5*inbound.cross(outbound).y+.25*(early_in.cross(early_out).y+late_in.cross(late_out).y)
  var accel=yaw_delta*speed/(2.*response)
  var entry=smoothstep(0.,9.,secs)
  var exit=1.-smoothstep(final_at-28.,final_at-8.,clock)
  if heritage:exit=1.-smoothstep(final_at-10.,final_at-3.,clock)
  bank=clampf(atan(accel/9.81),-.405,.405)*entry*exit
  # Small attitude and power correction for lift lost in a bank.
  var extra_load=1./cos(bank)-1.
  pitch+=.094*extra_load
  h=maxf(0.,pos.y-Field.WORLD.y-sin(maxf(pitch,0.))*LEVER[model])
  gvel=_route_speed(d)
  vvel=gvel*sin(slope)
  grounded=false
  pstage="approach" if clock>flap_at else "cruise"
  if clock<pass_by-23.:pname="飞往香港岛"
  elif clock<pass_by+23.:pname="维多利亚港    ·    中环"
  elif clock<flap_at:pname="返航香港国际机场"
  elif clock<final_at-20.:pname="进近    HKG"
  else:pname="最后进近    HKG"
  if heritage and clock>pass_by+23.:
   pname="环港    ·    东九龙与新界" if clock<flap_at else "启德 13    ·    西九龙进近"
   if clock>final_at-30.:pname="棋盘山    ·    右转对正 13 跑道" if clock<final_at-8. else "启德 13    ·    短五边"
  thrust_t=.84+.45*extra_load-.22*smoothstep(cruise,cruise+24.,clock)-.25*smoothstep(flap_at-12.,gear_down_at,clock)
  shake_t=.007 if pstage=="cruise" else .014
 elif clock<approach:
  var tt=clock-final_at
  var u=clampf(tt/_flare_t,0.,1.)
  var el=u*_flare_t
  var x=FLARE_X-_flare_v0*el-.5*_flare_a*el*el
  var ff=_flare_a1*u+_flare_b*u*u+_flare_c*u*u*u
  h=maxf(0.,FLARE_H*(1.-ff))
  # Ease in progressively, then hold the attitude just before the main wheels touch.
  var flare_mix=smoothstep(.15,.976,u)
  pitch=lerpf(_flare_pitch0,_td_pitch,flare_mix)
  pos=local_air(x,h+sin(pitch)*LEVER[model],806.31)
  forward=-field.basis.x
  bank=0.
  gvel=_flare_v0+_flare_a*el
  vvel=-FLARE_H*(_flare_a1+2.*_flare_b*u+3.*_flare_c*u*u)/_flare_t
  grounded=false
  pstage="flare"
  pname="最后进近    ·    拉平"
  thrust_t=.37-.20*smoothstep(.0,.82,u)
  shake_t=.018
 elif clock<land:
  var tt=clock-approach
  var der=DEROT[model]
  # Main trucks settle first. Keep a single main-gear pivot until the nose
  # wheels touch and avoid negative pitch during autobrake.
  pitch=_td_pitch*(1.-smoothstep(SETTLE[model],der,tt))
  h=0.
  grounded=true
  var dd=0.
  if tt<.6:
   gvel=_v_td-.35*tt
   dd=_v_td*tt-.175*tt*tt
  else:
   var to=minf(tt,_roll_t)-.6
   gvel=_v_at06-_roll_a*to
   dd=_v_td*.6-.175*.36+_v_at06*to-.5*_roll_a*to*to
  pos=local_air(TD_X-dd,sin(maxf(pitch,0.))*LEVER[model],806.31)
  forward=-field.basis.x
  bank=0.
  rev_t=smoothstep(.78,2.42,tt)*(1.-smoothstep(_stow_dt-.85,_stow_dt+1.86,tt))
  brk_t=smoothstep(.55,1.3,tt)*(1.-smoothstep(_roll_t-4.,_roll_t,tt))
  grounded=true
  pstage="rollout"
  pname="接地    ·    反推" if tt<maxf(2.8,_stow_dt+.4) else "着陆滑跑"
  thrust_t=.17+.52*rev_t+.07*smoothstep(_roll_t-3.,_roll_t,tt)
  shake_t=.010+.041*clampf(gvel/72.,0.,1.)+.069*exp(-tt*4.)
 else:
  var tt=clock-land
  var tau=clampf(tt,0.,TAXI_IN_T)
  var dec=V_LAND/TAXI_IN_T
  gvel=maxf(0.,V_LAND-dec*tau)
  var dd=V_LAND*tau-.5*dec*tau*tau
  pos=local_air(_x_land-dd,0.,806.31)
  pitch=0.
  h=0.
  forward=-field.basis.x
  bank=0.
  grounded=true
  pstage="taxi_in"
  pname="滑行减速" if tau<TAXI_IN_T-2.4 else ("抵达启德" if heritage else "抵达香港国际机场")
  thrust_t=.24
  brk_t=.10*(1.-smoothstep(0.,6.,tau))
  shake_t=.008*gvel/V_LAND
 if heritage and clock>=final_at:
  var landing_point=field.affine_inverse()*pos
  pos=Kai.at(Kai.FLARE+FLARE_X-landing_point.x,landing_point.y)
  forward=Kai.D.normalized()
  if clock>=land:
   var t0=clampf(clock-end+TAXI_IN_T,.0,TAXI_IN_T)
   var travel=V_LAND*(clock-land-.5*t0*t0/TAXI_IN_T)
   var wheel=Kai.FLARE+FLARE_X-_x_land-LEVER[model]
   var pose0=Kai.taxi_sample(travel,wheel,LEVER[model])
   pos=pose0[0]
   forward=pose0[1]
   gvel=V_LAND*(1.-t0/TAXI_IN_T)
   thrust_t=.24+.092*gvel/V_LAND
   shake_t=.008*gvel/V_LAND
   pname="启德 13  ·  脱离跑道" if travel<Kai.EXIT_S-wheel+132. else "滑行道 A  ·  前往 R14"
   if t0>.0:pname="抵达启德    ·    R14"
 # Slow gust response shared with the control surfaces. Zero attitude
 # correction at both runway contacts, including a direct phase seek.
 if not grounded:
  var free_air=smoothstep(5.,64.,h)/RESPONSE[model]
  var wind_phase=clock*.472+model*.67
  bank+=free_air*(.012*sin(wind_phase)+.0055*sin(wind_phase*2.41+.85))
  pitch+=free_air*(.0031*sin(wind_phase*1.36)+.0016*sin(wind_phase*2.73))
 var basis=Basis.looking_at(forward,Vector3.UP)*Basis(Vector3.RIGHT,pitch)*Basis(Vector3.BACK,bank)
 jet.transform=Transform3D(basis.orthonormalized(),pos)
 # Positive climb precedes retraction. Use the same clock as the gear cues.
 var stroke=GEAR_TIME[model]
 var gv=1.-smoothstep(liftoff_at+2.,liftoff_at+2.+stroke,clock)
 gv+=smoothstep(gear_down_at,gear_down_at+stroke,clock)
 jet.set_instance_shader_parameter("gear",gv)
 # Wing load builds before rotation, unloads on touchdown and damps once.
 var flex=.68*smoothstep(rotate_at-4.5,liftoff_at+.84,clock)
 flex+=.14*smoothstep(liftoff_at,cruise,clock)
 flex-=.22*smoothstep(flap_at,final_at,clock)
 if clock>approach:
  var since=clock-approach
  flex=.6*(1.-smoothstep(.0,.87,since))-.064*sin(5.4*since)*since*exp(-1.52*since)
 jet.set_instance_shader_parameter("aloft",flex)
 var flap=.41*smoothstep(take-18.,take-5.,clock)*(1.-smoothstep(cruise,cruise+24.,clock))
 var stretch=maxf(.1,final_at-flap_at)
 var progress=(clock-flap_at)/stretch
 var landing_flap=.32*smoothstep(.0,.18,progress)+.35*smoothstep(.31,.52,progress)+.33*smoothstep(.64,.91,progress)
 flap+=landing_flap*(1.-smoothstep(land-3.,land+7.,clock))
 jet.set_instance_shader_parameter("high_lift",flap)
 actuators.drive(self,clock-_last_tick_clock,bank,pitch,grounded,thrust_t,rev_t,gvel,gv,flex,h,steering)
 var pp=.31+.69*clampf(thrust_t,.0,1.)
 jet.set_instance_shader_parameter("power",pp)
 stage=pstage
 phase=pname
 gs=gvel
 vs=vvel
 height=maxf(0.,h)
 thrust=clampf(thrust_t,0.,1.2)
 rev=clampf(rev_t,0.,1.)
 brk=clampf(brk_t,0.,1.)
 on_ground=grounded
 shake=shake_t
 _skyline(height>85. or (g.city.region.flight_view and height>38.))
 if last.distance_to(pos)>310.:
  last=pos
  g.city.update_area(pos)
 elif not g.city.region.queue.is_empty():
  # Continue streaming between 310 m updates. Rebuilding the queue without
  # draining it left whole sectors invisible at cruise speed.
  g.city.region.refresh(g.city,pos,false)
 g.city.airport.crossing=field.affine_inverse()*(jet.transform*Vector3(0,0,LEVER[model]))
 g.city.air_traffic(pos,g.time)
 var kmh=roundi(gvel*3.6)
 var extra="地速 %d km/h"%kmh
 if not grounded:extra+="    ·    离地 %d m"%maxi(0,roundi(height))
 t.detail=str(t.traveller()[1])+"    /    "+pname+"    ·    "+extra
 g.avatar.visible=false
 g.shadow.visible=false
 _last_tick_clock=clock

# The outbound leg runs over water. Frame surveyed shorelines across the channel.
# Interpolate camera bearing independently of the aircraft bank or time scale.
func _outbound_weight(x):
 if clock>=pass_by:return .0
 return smoothstep(42.,186.,height)*(1.-smoothstep(-5500.,-2610.,x))

func _outbound_line(x):
 var angle=1.24+.77*smoothstep(-23800.,-21000.,x)
 angle-=1.46*smoothstep(-21000.,-17800.,x)
 angle+=1.39*smoothstep(-17800.,-15200.,x)
 angle-=3.12*smoothstep(-15200.,-10600.,x)
 angle+=1.27*smoothstep(-10500.,-7280.,x)
 var slope=.105+.31*smoothstep(-19800.,-16400.,x)-.28*smoothstep(-15500.,-11800.,x)
 return Vector3(cos(angle),-slope,sin(angle)).normalized()

func _coast_view(eye,side):
 var x=eye.x
 var focus=Vector3(-22250.,67.,-250.)
 if side>0.:
  focus=focus.lerp(Vector3(-16140.,52.,-560.),smoothstep(-20800.,-17900.,x))
  focus=focus.lerp(Vector3(-13250.,53.,4670.),smoothstep(-15700.,-12100.,x))
  focus=focus.lerp(Vector3(-4350.,72.,1640.),smoothstep(-11800.,-7400.,x))
 else:
  focus=Vector3(-20030.,76.,-10310.).lerp(Vector3(-11180.,64.,-6240.),smoothstep(-20400.,-15300.,x))
  focus=focus.lerp(Vector3(-6940.,72.,-6870.),smoothstep(-12600.,-8500.,x))
  focus=focus.lerp(Vector3(-3300.,65.,-2770.),smoothstep(-8100.,-4600.,x))
 var d=focus-eye
 var span=maxf(910.,absf(d.z))
 return Vector3(clampf(d.x/span,-.93,.88),clampf(d.y/span,-.59,-.135),side).normalized()

func camera():
 if seats.seated:
  seats.camera(self)
  return
 var b=jet.basis
 var center=jet.position+b.z*30.
 var coast=_outbound_weight(center.x)
 var port=view==1 or view==2
 window.visible=port
 if port:
  var s=1. if view==1 else -1.
  # Seat-window view sits just outside the skin (widebody half-width ~2.9 m,
  # narrowbody ~1.98 m) so the exterior fuselage never occludes the view.
  var sx=[3.17,3.17,3.17,3.17,2.22,2.22,3.53,3.08,3.85][model]
  # Forward of the wing, with the engines on the aft edge of the window.
  var sz=18.9 if model not in [4,5] else (9.15 if model==4 else 13.45)
  var eye=jet.transform*Vector3(sx*s,Cabin.LEVEL[model]+1.03,sz)
  var line=(b.x*s+b.z*.38-b.y*.41).normalized()
  if coast>0.:line=line.slerp(_coast_view(eye,s),.84*coast)
  if absf(clock-pass_by)<13. and s>0.:
   var target=Vector3(-834.,133.,1190.)
   line=line.slerp((target-eye).normalized(),.54*(1.-smoothstep(5.,13.,absf(clock-pass_by))))
  # A seated passenger looks diagonally across the curved inner reveal.
  window.rotation.y=s*.42
  window.position=Vector3(s*.058,.006,-.043)
  g.cam.fov=75.
  g.cam.global_position=eye
  g.cam.look_at(eye+line*150.,b.y)
 else:
  # Keep a ground-referenced chase rig through rotation and flare. A
  # fuselage-mounted boom pitches the camera down through the runway.
  var launch=smoothstep(take-5.,take+13.,clock)*(1.-smoothstep(liftoff_at+2.,liftoff_at+11.,clock))
  var landing=smoothstep(final_at-21.,final_at-2.,clock)*(1.-smoothstep(stow_at+1.,land+3.,clock))
  var low=maxf(launch,landing)
  var scale0=[1.,1.08,.94,.94,.614,.69,1.055,.967,1.181][model]
  var fast=smoothstep(12.,78.,gs)
  var axis=Basis.looking_at((-b.z*Vector3(1,0,1)).normalized(),Vector3.UP)
  # Let the airframe bank into a turn independently of the chase aircraft.
  var trail=b
  if clock>cruise and clock<final_at:
   var d=_route_s_at(clock-cruise)
   var rear=at(path,d-3.58*gs)
   var tangent=at(path,d+.32*gs)-rear
   var lag=smoothstep(cruise,cruise+6.,clock)*(1.-smoothstep(final_at-12.,final_at,clock))
   if tangent.length_squared()>.1:
    trail=b.slerp(Basis.looking_at(tangent.normalized(),Vector3.UP),lag*.91)
  var main=jet.position+b.z*LEVER[model]
  var ground_arm=Vector3(39.+7.*landing,4.6+1.65*(1.-fast),44.+6.*launch)*scale0
  # Isolate the chase camera from most of the suspension travel.
  var chase=main+axis*ground_arm
  chase.y=lerpf(chase.y,field.origin.y+ground_arm.y,.82*(1.-smoothstep(.0,2.,height)))
  var cruise_arm=Vector3(37.,24.,85.)*lerpf(1.,scale0,smoothstep(take,take+7.,clock))
  g.cam.fov=lerpf(56.,49.+5.*fast,low)
  g.cam.global_position=(center+trail*cruise_arm).lerp(chase,low)
  var look_down=smoothstep(125.,650.,height)*(.42 if clock<pass_by else 1.)
  g.cam.global_position+=Vector3.UP*look_down*32.
  var aim=(center-Vector3.UP*look_down*5.).lerp(main+Vector3.UP*5.55*scale0+axis.z*(2.4*scale0),low)
  if clock<take and (Pier.Pier.FLIGHTS.has(flight_no) or Sat.has_gate(int(gate))):
   var weight=1.-smoothstep(15.,29.,clock)
   var offset=b*Vector3(-54.,24.,20.)
   if Pier.Pier.FLIGHTS.has(flight_no):
    offset=field.basis*Vector3(-20.,41.,-57.)
   var from=g.cam.global_position-center
   g.cam.global_position=center+from.normalized().slerp(offset.normalized(),weight)*lerpf(from.length(),offset.length(),weight)
  if coast>.0:
   var dir=_outbound_line(center.x)
   var old=g.cam.global_position-center
   var orbit=old.normalized().slerp(-dir,coast)
   var dist=lerpf(old.length(),126. if model==8 else 106. if model not in [4,5] else 83.,coast)
   g.cam.global_position=center+orbit*dist
   g.cam.fov=lerpf(g.cam.fov,37.,coast)
   aim=aim.lerp(center,coast)
  if absf(clock-pass_by)<15.:
   var f=1.-smoothstep(5.,15.,absf(clock-pass_by))
   g.cam.global_position=g.cam.global_position.lerp(center-b.x*105.+b.y*29.+b.z*36.,f)
   aim=aim.lerp(Vector3(-834.,180.,1190.),f*.056)
  g.cam.look_at(aim,Vector3.UP)
  if seats.manual:seats.orbit(self,center)
 if seats.cut:
  jet.reset_physics_interpolation()
  g.cam.reset_physics_interpolation()
  seats.cut=false
 # Subtle airframe rumble in the camera: runway roll, touchdown and light cruise buffet.
 if shake>.0001 and jet!=null:
  var amp=shake*(1. if view==0 else .3)
  var tt=clock
  var off=b.x*((sin(tt*37.1)+.55*sin(tt*63.7+1.1))*amp)+b.y*((sin(tt*49.3+.7)+.5*sin(tt*83.1))*amp*.6)+b.z*(sin(tt*29.7+2.1)*amp*.35)
  g.cam.global_position+=off

func _skip_targets():
 if outbound_kai:return [push_time,take,cruise,pass_by-10.,final_at-15.,approach,land,end-.8]
 if heritage:return [take,cruise,pass_by-11.,final_at-50.,final_at-27.,final_at-7.,approach,land,land+108.,end-25.,end-.8]
 return [take,cruise,pass_by-11.,final_at-6.,approach,land,end-.8]

func key(k):
 if not active:return
 if seats.input_key(self,k):return
 if k==KEY_V:
  seats.manual=false
  seats.cut=true
  view=(view+1)%3
  g.notice(["机外跟拍","右舷    ·    中环侧","左舷"][view])
 elif k==KEY_SPACE or k==KEY_ENTER or k==KEY_KP_ENTER or k==KEY_N:
  for next in _skip_targets():
   if next>clock+.5:
    clock=next
    seats.cut=true
    tick(.0)
    g.fade_in(.22)
    g.notice("已跳至  "+phase+"    ·    Shift 按住加速    ·    Space / Enter 跳过",2.0)
    return
  # Final stage: a second skip press after taxi-in ends the flight at once.
  finish()
 elif k==KEY_T:
  speed_mode=(speed_mode+1)%3
  var names=["1.0（地面直线 ×2）","2.0","3.0"]
  g.notice("时间倍速  ×%s    ·    按住 Shift 临时 ×3.5    ·    空格 下一阶段"%names[speed_mode],2.2)
 elif k==KEY_P:
  if g.sound!=null and g.sound.has_method("pa_toggle"):
   var mm=bool(g.sound.pa_toggle())
   g.notice("客舱广播已静音    ·    字幕保留" if mm else "客舱广播已恢复")
 elif k==KEY_Q:finish()

func finish(return_to_hall=true):
 if not active:return
 active=false
 hold_boost=false
 shake=0.
 if g.sound!=null and g.sound.has_method("flight_end"):g.sound.flight_end()
 if is_instance_valid(line_mesh):line_mesh.queue_free()
 g.bank.mats.ramp.set_shader_parameter("taxi_lane",null)
 actuators.reset()
 if outbound_kai:
  var site=g.city.kai_tak
  if site.dispatched>=0:site.jets[site.dispatched].visible=true
  site.dispatched=-1
 g.city.airport.reserve(null)
 g.city.airport.crossing=Vector3.INF
 for obj in hidden:
  if is_instance_valid(obj):obj.visible=true
 hidden.clear()
 for obj in [window,jet]:
  if is_instance_valid(obj):
   obj.visible=false
   obj.queue_free()
 _skyline(false)
 seats=null
 g.cam.far=saved.far
 g.cam.near=saved.near
 g.cam.fov=saved.fov
 g.yaw=saved.yaw
 g.pitch=saved.pitch
 g.first=saved.first
 g.hide_hud=saved.hide_hud
 # A warp/unload will dispose the terminal. Restore shared state, but avoid
 # rebuilding a gate, teleporting to Arrivals or emitting a stale notice.
 if not return_to_hall:return
 var next_pick=t.flight_pick
 if outbound_kai:
  outbound_kai=null
  if clock<land:
   t.return_kai()
   return
  var pair=t.kai_service[15]
  var idx=t.schedule.find_custom(func(row):return row[6]=="KAI" and row.size()>15 and row[15]==pair)
  if idx>=0:next_pick=idx
  t.release_kai()
  g.city.update_area(field.origin,true)
 g.city.visible=false
 g.scenery.visible=false
 g.air.mode_inside(true)
 g.explore.room.visible=true
 g.avatar.visible=not g.first
 t.public_hall.reset_bus()
 t.stands.close(t)
 t.passed=false
 t.ticket=-1
 t.screened=false
 t.choose(next_pick)
 t.land(Vector2(151.,21.6),t.h+t.LOWER,PI*.5)
 if heritage and clock>=land:
  var row=t.schedule[t.flight_pick]
  if row.size()>15:
   g.city.kai_tak.departures.selected=row[15]
   if is_instance_valid(g.city.kai_tak.hall):g.city.kai_tak.hall.refresh()
  g.call_deferred("visit",13)
 else:g.notice("已返回香港国际机场    ·    T1 抵港大堂")

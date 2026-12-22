extends RefCounted

# Drive only the passenger aircraft. Airframe channels are instance uniforms
# so the apron fleet, reflections, seat view and chase view cannot desync.
var shaft=.22
var rotor=.0
var wheel=.0
var nose_wheel=.0
var impulse=Vector2.ZERO
var elevator=.0
var aileron=.0
var rudder=.0
var prev_roll=.0
var prev_pitch=.0
var mist=[]
var spoilers:MeshInstance3D
var contact_patch:MeshInstance3D
var dust:MeshInstance3D
var links:MeshInstance3D
const SPAN=[32.4,32.4,30.15,30.1,17.9,17.9,32.2,30.15,39.9]
const MAIN=[.671,.671,.671,.671,.56,.56,.657,.637,.70]
const NOSE=[.536,.536,.536,.536,.38,.38,.52,.52,.52]
const Detail=preload("res://scripts/hkia_t1/gear_detail.gd")

func reset():
 for node in mist:
  if is_instance_valid(node):node.queue_free()
 mist.clear()
 for mark in [contact_patch,dust,spoilers]:
  if is_instance_valid(mark):mark.queue_free()
 contact_patch=null
 dust=null
 links=null
 shaft=.22
 rotor=.0
 wheel=.0
 nose_wheel=.0
 impulse=Vector2.ZERO
 elevator=.0
 aileron=.0
 rudder=.0
 prev_roll=.0
 prev_pitch=.0

func drive(tr,dt,bank,pitch,ground,thrust,rev,speed,gear,flex,clearance,steering=.0):
 var jet=tr.jet
 var m=tr.model
 var t=tr.clock
 var jump=dt<.0 or dt>.6
 var step=clampf(dt,.0,.25)
 var rate=tr.RESPONSE[m]
 var demand=maxf(thrust,rev*.69)
 var tau=tr.g.sound.flight_audio.SPOOL[m] if tr.g.sound.flight_audio else 1.64
 shaft=demand if jump else lerpf(shaft,demand,1.-exp(-step/(tau if demand>shaft else 1.48*tau)))
 rotor=fposmod(rotor+step*(15.+shaft*95.),TAU)
 var roll_rate=(bank-prev_roll)/dt if not jump and dt>.0001 else .0
 var pitch_rate=(pitch-prev_pitch)/dt if not jump and dt>.0001 else .0
 var lift=smoothstep(tr.liftoff_at-.65,tr.liftoff_at+1.1,t)*(1.-smoothstep(tr.approach,tr.approach+.8,t))
 var pulse=t-tr.approach
 # Two separate damped responses, referenced to wheel contact, not FPS.
 var contact=clampf(pulse,.0,3.)
 var front=clampf(pulse-tr.DEROT[m],.0,2.)
 # Long struts on heavier aircraft settle more slowly. The phase
 # is tied to contact time so frame-rate and skips do not change stroke.
 var response_scale=sqrt(3.46/rate)
 var stroke_time=contact*response_scale
 var sink=sin(stroke_time*6.45)*exp(-stroke_time*3.28)*(.245 if m>=6 else .191)
 var dip=sin(front*8.25*response_scale)*exp(-front*4.3*response_scale)*.104
 # Brake load transfers forward once all axles carry weight. Ease it
 # out at taxi speed. Rotation around the main truck preserves contact.
 var braking=smoothstep(.0,1.12,front)*(1.-smoothstep(tr.land-5.,tr.land,t))
 var transfer=.026*braking*(.55+.45*rev)
 # Weight coming onto the nose is taken OFF the main struts. Account
 # for the overhang forward of the nose axle at the model origin.
 var wheelbase=tr.LEVER[m]-Detail.FRONT[m]
 sink-=transfer*(tr.LEVER[m]/wheelbase-.36)
 dip+=transfer
 var roll=smoothstep(6.,76.,speed)
 var noise=(sin(t*9.55)+.46*sin(t*16.1+.34)+.23*sin(t*26.6))*.55
 var gust=(sin(t*1.22)+.51*sin(t*2.57+.81)+.25*sin(t*4.75))*.57
 var pitch_cmd=clampf(pitch_rate*3.6+.81*pitch+.035*gust*lift,-.19,.29)
 var lateral=clampf(roll_rate*2.46+gust*.022*lift,-.236,.236)
 var yaw_cmd=clampf(-bank*.135-roll_rate*.73+noise*.009*lift,-.138,.138)
 var response=1. if jump else 1.-exp(-step*15./rate)
 elevator=lerpf(elevator,pitch_cmd,response)
 aileron=lerpf(aileron,lateral,response)
 rudder=lerpf(rudder,yaw_cmd,response)
 prev_roll=bank
 prev_pitch=pitch
 var dump=smoothstep(.08,.88,pulse)*(1.-smoothstep(tr.stow_at,tr.land,t))
 var bounce=.023*noise*roll*(1.-lift)+.044*gust*lift+.027*sin(4.3*t)*lift
 var buffet=.0045*shaft*(sin(51.4*t)+.6*sin(77.2*t))+.012*noise*roll
 if is_instance_valid(tr.lamps):tr.lamps.set_instance_shader_parameter("flexion",Vector2(flex+bounce,lateral*.034))
 jet.set_instance_shader_parameter("drive",Vector4(rotor,buffet,bounce,lateral))
 if dump>.001 and not is_instance_valid(spoilers):
  spoilers=preload("res://scripts/hkia_t1/spoiler_panels.gd").mount(jet,m)
 if is_instance_valid(spoilers):
  spoilers.visible=dump>.001
  spoilers.set_instance_shader_parameter("motion",Vector3(dump,flex+bounce,lateral*.034))
 jet.set_instance_shader_parameter("control",Vector4(elevator,rudder,aileron,dump))
 # Main trucks level out as the struts compress. Extend the unloaded oleos
 # after liftoff and spin the wheels down before they disappear into the bays.
 var airborne=1.-smoothstep(tr.approach,tr.approach+.225,t)
 var still=1.-smoothstep(tr.liftoff_at,tr.liftoff_at+3.15,t)
 var nose_up=1.-smoothstep(tr.rotate_at,tr.rotate_at+3.5,t)
 var spin=maxf(still,1.-airborne)
 var nose_spin=maxf(nose_up,smoothstep(.0,.175,front))
 # The hanging bogie is angled in flight. Reduce the trailing axle drop
 # as the remaining physical clearance approaches zero, including on skips.
 var span=[.784,1.568,.784,.784,.0,.0,.784,.784,1.568][m]
 var tilt=.0 if span==.0 else (.157 if m==1 else .111)
 var margin=tilt*span+.182
 var extend=clampf(clearance/(margin+.09),.0,1.)*gear
 var droop=.182*extend
 var arm=tr.LEVER[m]-Detail.FRONT[m]
 var front_clear=maxf(.0,clearance+arm*sin(pitch)-sink)
 var extension=minf(.153,front_clear*.83)*gear
 var level=1.-smoothstep(.72,3.85,clearance)
 var lean=pitch*level-tilt*extend*(1.-smoothstep(.5,1.,1.-gear))
 wheel=fposmod(wheel+speed*step*spin/MAIN[m],TAU)
 nose_wheel=fposmod(nose_wheel+speed*step*nose_spin/NOSE[m],TAU)
 var bogie=Vector4(lean,droop-sink,wheel,spin*smoothstep(1.,26.,speed))
 # Pack two normalized axle loads in the spare fourth channel. Never
 # deform a hanging wheel, even with the gear lock fully extended.
 var main_load=gear*(1.-smoothstep(.0,.16,clearance))*clampf(.74+sink*2.25,.0,1.)
 var front_load=gear*(1.-smoothstep(.0,.13,front_clear))*clampf(.68+dip*3.,.0,1.)
 var loads=round(main_load*255.)*256.+round(front_load*255.)
 var nose=Vector4(extension-sink-dip,nose_wheel,nose_spin*smoothstep(.6,19.,speed),loads)
 jet.set_instance_shader_parameter("steer_angle",steering)
 jet.set_instance_shader_parameter("truck",bogie)
 jet.set_instance_shader_parameter("nose_leg",nose)
 if not is_instance_valid(links):links=Detail.new().make(jet,m)
 links.visible=gear>=.015
 if links.visible:
  links.set_instance_shader_parameter("steer_angle",steering)
  links.set_instance_shader_parameter("gear",gear)
  links.set_instance_shader_parameter("truck",bogie)
  links.set_instance_shader_parameter("nose_leg",nose)
 if absf(sink)>.00001:jet.position.y-=sink
 if absf(dip)>.00001:
  # Pitch about the main axles as the nose damper takes up the load.
  var anchor=jet.transform*Vector3(0,0,tr.LEVER[m])
  jet.basis=jet.basis*Basis(Vector3.RIGHT,-dip/arm)
  jet.position=anchor-jet.basis.z*tr.LEVER[m]
 # A wheel crosses a joint at its actual longitudinal position.
 var main_z=jet.position+jet.basis.z*tr.LEVER[m]
 var nose_z=jet.position+jet.basis.z*Detail.FRONT[m]
 var main_phase=TAU*main_z.x/7.5
 var nose_phase=TAU*nose_z.x/7.5
 var joints=(.0028*noise+.0034*cos(main_phase)+.0019*cos(nose_phase)*front_load)*roll*float(ground)
 impulse=Vector2(joints-.034*sin(contact*10.)*exp(-contact*3.9)-.019*sin(front*13.)*exp(-front*5.),.032*sink-.047*dip)
 if DisplayServer.get_name()!="headless":
  runway_contact(tr,pulse,clearance,front_clear)
 # Wet-air condensation at the flap tips only under positive load.
 var humid=smoothstep(.25,.86,tr.g.air.showers)
 var fog=humid*lift*smoothstep(55.,80.,speed)*(1.-smoothstep(105.,141.,speed))*clampf(flex*1.31,.0,1.)
 if fog>.018 or not mist.is_empty():vortices(tr,fog,flex,noise)

func vortices(tr,density,flex,wobble):
 if mist.is_empty():
  var src=tr.jet.mesh.surface_get_arrays(0)
  var p=src[Mesh.ARRAY_VERTEX]
  var tags=src[Mesh.ARRAY_TEX_UV2]
  var uv=src[Mesh.ARRAY_TEX_UV]
  var closest=INF
  var root=Vector3.ZERO
  for i in p.size():
   if int(tags[i].x+.5)!=3 or p[i].x<.0:continue
   var gap=absf(p[i].x-SPAN[tr.model]*.71)+12.*absf(uv[i].x-1.)
   if gap<closest:
    closest=gap
    root=p[i]
  if closest==INF:return
  for s in [-1.,1.]:
   var tube=CylinderMesh.new()
   tube.radial_segments=8
   tube.rings=12
   tube.height=1.
   tube.top_radius=.05
   tube.bottom_radius=.32
   var node=MeshInstance3D.new()
   node.mesh=tube
   node.layers=2
   node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   var mat=ShaderMaterial.new()
   mat.shader=preload("res://shaders/flap_vapour.gdshader")
   node.material_override=mat
   node.set_meta("tip",Vector3(s*root.x,root.y,root.z))
   tr.jet.add_child(node)
   mist.append(node)
 for node in mist:
  node.visible=density>.018
  if not node.visible:continue
  var p=node.get_meta("tip")
  var length=7.5+9.*density+wobble
  var stroke=Vector3(.21*signf(p.x),-.39,length)
  p.y+=flex*(.44 if tr.model in [4,5] else .92)-.13
  node.transform=Transform3D(Basis(Quaternion(Vector3.UP,-stroke.normalized())).scaled_local(Vector3(1.,stroke.length(),1.)),p+stroke*.5)
  node.material_override.set_shader_parameter("density",density)

# Both overlays are world-space. Contact shadows move with the axles, but
# the brief spin-up haze must stay where the tyres met the runway.
func overlay(tr,shader0):
 var node=MeshInstance3D.new()
 node.layers=2
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var mat=ShaderMaterial.new()
 mat.shader=shader0
 node.material_override=mat
 tr.g.add_child(node)
 return node

func runway_contact(tr,age,h,nose_height):
 var m=tr.model
 var arm=tr.LEVER[m]
 var tf=tr.jet.global_transform
 var level=Basis.looking_at((-tf.basis.z*Vector3(1,0,1)).normalized(),Vector3.UP)
 if not contact_patch:
  contact_patch=overlay(tr,preload("res://shaders/axle_contact.gdshader"))
  var plane=PlaneMesh.new()
  plane.size=Vector2(18.,arm+13.)
  contact_patch.mesh=plane
  var mat=contact_patch.material_override
  var body=1.92 if m==6 else 2.63 if m==8 else .0 if m==7 else -9.
  var station=Detail.STATION[m]+(4.26 if m==5 else .0)
  mat.set_shader_parameter("legs",Vector4(Detail.TRACK[m],station,body,33.04 if m==7 else arm))
  mat.set_shader_parameter("lengths",Vector4(Detail.FRONT[m],.91 if m in [4,5] else 2.8 if m==1 else 2.,arm,1. if m==8 else .0))
 contact_patch.visible=h<2.8
 if contact_patch.visible:
  var mid=tf*Vector3(0,0,arm)-level.z*(arm*.5)
  mid.y=tr.field.origin.y+.054
  contact_patch.global_transform=Transform3D(level,mid)
  contact_patch.set_instance_shader_parameter("gap",Vector2(h,nose_height))
 if age<=.0 or age>=2.25:
  if dust:dust.visible=false
  return
 if not dust:
  dust=overlay(tr,preload("res://shaders/tyre_haze.gdshader"))
  dust.material_override.set_shader_parameter("pattern",tr.g.bank.tex("flow.png"))
  var st=SurfaceTool.new()
  st.begin(Mesh.PRIMITIVE_TRIANGLES)
  for side in [-1.,1.]:
   for j in 11:
    var base=Vector3(Detail.TRACK[m]*side,.0,-j*1.12)
    for v in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
     st.set_uv(v)
     st.set_uv2(Vector2(j*.015,side))
     st.add_vertex(base)
  dust.mesh=st.commit()
  dust.extra_cull_margin=14.
 dust.visible=true
 var anchor=tr.local_air(tr.TD_X+arm,.09,806.31)
 dust.global_transform=Transform3D(level,anchor)
 dust.set_instance_shader_parameter("elapsed",age)

extends RefCounted

# Drive only the passenger aircraft. Airframe channels are instance uniforms
# so the apron fleet, reflections, seat view and chase view cannot desync.
var shaft=.22
var rotor=.0
var wheel=.0
var elevator=.0
var aileron=.0
var rudder=.0
var prev_roll=.0
var prev_pitch=.0
var mist=[]
var links:MeshInstance3D
const SPAN=[32.4,32.4,30.15,30.1,17.9,17.9,32.2,30.15,39.9]
const MAIN=[.67,.67,.67,.67,.56,.56,.66,.64,.70]

func reset():
 for node in mist:
  if is_instance_valid(node):node.queue_free()
 mist.clear()
 links=null
 shaft=.22
 rotor=.0
 wheel=.0
 elevator=.0
 aileron=.0
 rudder=.0
 prev_roll=.0
 prev_pitch=.0

func drive(tr,dt,bank,pitch,ground,thrust,rev,speed,gear,flex):
 var jet=tr.jet
 var m=tr.model
 var t=tr.clock
 var jump=dt<.0 or dt>.6
 var step=clampf(dt,.0,.25)
 var rate=tr.RESPONSE[m]
 var demand=maxf(thrust,rev*.87)
 var tau=tr.g.sound.flight_audio.SPOOL[m] if tr.g.sound.flight_audio else 1.64
 shaft=demand if jump else lerpf(shaft,demand,1.-exp(-step/(tau if demand>shaft else 1.48*tau)))
 rotor=fposmod(rotor+step*(15.+shaft*95.),TAU)
 var roll_rate=(bank-prev_roll)/dt if not jump and dt>.0001 else .0
 var pitch_rate=(pitch-prev_pitch)/dt if not jump and dt>.0001 else .0
 var lift=smoothstep(tr.liftoff_at-.65,tr.liftoff_at+1.1,t)*(1.-smoothstep(tr.approach,tr.approach+.8,t))
 var pulse=t-tr.approach
 var contact=clampf(pulse,0.,1.5)
 var sink=sin(contact*6.1)*exp(-contact*3.25)*(.183 if m>=6 else .126)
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
 jet.set_instance_shader_parameter("drive",Vector4(rotor,buffet,bounce,lateral))
 jet.set_instance_shader_parameter("control",Vector4(elevator,rudder,aileron,dump))
 # Main trucks level out as the struts compress. Extend the unloaded oleos
 # after liftoff and spin the wheels down before they disappear into the bays.
 var settle=smoothstep(-.58,.08,pulse)*(1.-smoothstep(-.22,.11,t-tr.land))
 var truck=(1.-smoothstep(tr.liftoff_at-.01,tr.liftoff_at+1.6,t))+settle
 var droop=.136*smoothstep(.0,.22,tr.height)*gear if not ground else .0
 var accel=roll*(1.-lift)
 var spin=1. if ground else (1.-smoothstep(tr.liftoff_at,tr.liftoff_at+3.,t))
 wheel=fposmod(wheel+speed*step*spin/MAIN[m],TAU)
 var bogie=Vector4(pitch*truck,droop-sink,wheel,accel)
 jet.set_instance_shader_parameter("truck",bogie)
 if not is_instance_valid(links):links=preload("res://scripts/hkia_t1/gear_detail.gd").new().make(jet,m)
 links.visible=gear>=.015
 if links.visible:
  links.set_instance_shader_parameter("gear",gear)
  links.set_instance_shader_parameter("truck",bogie)
 if absf(sink)>.00001:jet.position.y-=sink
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

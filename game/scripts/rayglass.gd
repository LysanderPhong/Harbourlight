extends Node
# Only the primary camera uses these images. Mirror cameras have their own
# non-recursive proxy shader. The conventional reflection is always available.
const City=preload("res://scripts/trace_city.gd")
var driver
var enabled=false
var active=false
var capable=false
var preparing=false
var available=false
var material:ShaderMaterial
var air
var bright:Texture2DRD
var forms:Texture2DRD
var previous=PackedByteArray()
var message=true
var failure=""
var submissions=0
var standby=.0
var unpack_task:int=-1

# Keep rapid on/off comparisons instant. Release the acceleration structure
# after idle time, or before reallocating a disabled effect's scene buffers.
func cooling(dt:float):
 if enabled or not available:return
 standby-=dt
 if standby<=.0:discard_idle()

func discard_idle():
 if available and not enabled and not preparing:shutdown()

func build(parent):
 air=parent
 material=air.bank.mats.facade
 if DisplayServer.get_name()=="headless":return
 if RenderingServer.get_current_rendering_driver_name()!="vulkan":return
 var device=RenderingServer.get_rendering_device()
 capable=device!=null and device.has_feature(RenderingDevice.SUPPORTS_RAYTRACING_PIPELINE) and FileAccess.file_exists(City.SOURCE)
 if OS.get_cmdline_user_args().has("--no-rt"):capable=false

func info()->String:
 if not capable:return "设备不支持"
 if preparing:return "准备中"
 if not enabled:return "关闭"
 if air.quality<1:return "需均衡或高画质"
 if failure!="":return "初始化失败"
 return "开启"

func notify(text:String):
 if not message or not is_instance_valid(air):return
 var g=air.get_parent()
 if g and g.has_method("notice"):g.notice(text,2.66)

func request(on:bool,announce=true):
 message=announce
 if not on:
  standby=12.
  enabled=false
  bind(false)
  notify("楼宇玻璃光追   ·   已关闭")
  return
 if not capable:
  notify("当前驱动不支持 Vulkan 光追，保留环境反射")
  return
 if air.quality==0:
  notify("先按 L 切到均衡或高画质，再开启光追")
  return
 if preparing:
  enabled=true
  return
 enabled=true
 if available:
  previous=PackedByteArray()
  notify("楼宇玻璃光追   ·   已开启")
  return
 failure=""
 preparing=true
 notify("准备光追玻璃，首次开启需载入城市几何")
 if announce:await RenderingServer.frame_post_draw
 if not preparing or not is_inside_tree():return
 if not enabled:
  preparing=false
  return
 var viewport=get_window().size
 if viewport.x<2 or viewport.y<2:viewport=Vector2i(1600,900)
 var aspect=float(viewport.x)/maxf(1.,viewport.y)
 var h=clampi(roundi(viewport.y*(.72 if air.quality==2 else .563)),288,1080 if air.quality==2 else 720)
 h=mini(h,roundi((1920. if air.quality==2 else 1496.)/maxf(aspect,1.)))
 var extent=Vector2i(maxi(1,roundi(h*aspect)),maxi(1,h))
 driver=City.new()
 unpack_task=WorkerThreadPool.add_task(_unpack_worker.bind(driver,extent),false,"Harbourlight: unpack RT city")

 if unpack_task<0:
  preparing=false
  enabled=false
  driver=null
  notify("光追任务未能启动，保留环境反射")

func _unpack_worker(worker,extent:Vector2i):
 var blob=FileAccess.get_file_as_bytes(City.SOURCE)
 var ok=worker.unpack(blob)
 _after_unpack.call_deferred(worker,extent,ok)

func _after_unpack(worker,extent:Vector2i,ok:bool):
 # A stale deferred callback must never join a newer task on the game thread.
 if not preparing or driver!=worker or not is_inside_tree():return
 if unpack_task>=0:
  if not WorkerThreadPool.is_task_completed(unpack_task):
   get_tree().process_frame.connect(_after_unpack.bind(worker,extent,ok),CONNECT_ONE_SHOT)
   return
  WorkerThreadPool.wait_for_task_completion(unpack_task)
  unpack_task=-1
 if not enabled:
  driver=null
  preparing=false
  worker.unpacked_vertices=PackedByteArray()
  worker.unpacked_props=PackedByteArray()
  return
 if not ok:
  _report(false,worker)
  return
 RenderingServer.call_on_render_thread(_prepare.bind(worker,extent))

func _prepare(worker,extent):
 var rd=RenderingServer.get_rendering_device()
 if worker.setup(rd) and worker.screen(extent):
  _report.call_deferred(true,worker)
 else:
  worker.release()
  _report.call_deferred(false,worker)

func _report(ok:bool,worker):
 if not preparing or driver!=worker:
  if ok:RenderingServer.call_on_render_thread(worker.release)
  return
 preparing=false
 if not ok:
  enabled=false
  failure=worker.failure
  driver=null
  notify("光追未能启动，保留环境反射")
  print("RT FALLBACK ",failure)
  return
 bright=Texture2DRD.new()
 forms=Texture2DRD.new()
 bright.texture_rd_rid=worker.returns
 forms.texture_rd_rid=worker.normals
 material.set_shader_parameter("rt_light",bright)
 material.set_shader_parameter("rt_mask",forms)
 available=true
 print("RT CITY READY  ",worker.triangles," triangles   ",worker.size,"  ",worker.building_ms," ms  ",RenderingServer.get_video_adapter_name())
 if enabled:notify("楼宇玻璃光追   ·   已开启")

func bind(on:bool):
 if active!=on:
  active=on
  material.set_shader_parameter("rt_on",on)
 if !on:previous=PackedByteArray()

func update(tf:Transform3D):
 if not enabled or not available or driver==null or air.indoors or air.quality<1:
  if active:bind(false)
  return
 var lens=air.camera
 var sz=get_viewport().get_visible_rect().size
 if sz.x<2. or sz.y<2. or not tf.origin.is_finite():return
 var aspect=sz.x/maxf(1.,sz.y)
 var fov=clampf(lens.fov,8.,155.)
 var direction=air.sun.global_basis.z.normalized()
 var warm=[.08,1.,.36,.04][air.clock_id]
 var packed=City.constants(tf,fov,aspect,direction,air.sun.light_energy,air.night,warm,air.showers,1. if air.clock_id==1 else .0)
 if packed==previous:return
 previous=packed
 var v=tan(deg_to_rad(fov)*.5)
 material.set_shader_parameter("rt_x",tf.basis.x/(v*aspect))
 material.set_shader_parameter("rt_y",tf.basis.y/v)
 material.set_shader_parameter("rt_z",-tf.basis.z)
 material.set_shader_parameter("rt_at",tf.origin)
 RenderingServer.call_on_render_thread(driver.trace.bind(packed))
 bind(true)
 submissions+=1

func shutdown():
 if unpack_task>=0:
  WorkerThreadPool.wait_for_task_completion(unpack_task)
  unpack_task=-1
 preparing=false
 enabled=false
 if not driver:return
 standby=.0
 if active:bind(false)
 available=false
 material.set_shader_parameter("rt_light",null)
 material.set_shader_parameter("rt_mask",null)
 if bright:bright.texture_rd_rid=RID()
 if forms:forms.texture_rd_rid=RID()
 bright=null
 forms=null
 RenderingServer.call_on_render_thread(driver.release)
 driver=null
func _exit_tree():shutdown()


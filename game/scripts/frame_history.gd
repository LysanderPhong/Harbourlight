extends RefCounted

# A bounded local record survives forced quits. No player identity or inputs.
const FILE="user://frame-history.tsv"
var out:FileAccess
var last=0
var peak=0
var checkpoint=0
var gpu=.0
var row=0
var viewport:RID

func begin(vp):
 if DisplayServer.get_name()=="headless":return
 var path=ProjectSettings.globalize_path(FILE)
 if FileAccess.file_exists(FILE):DirAccess.rename_absolute(path,path+".previous")
 out=FileAccess.open(FILE,FileAccess.WRITE)
 if not out:return
 viewport=vp.get_viewport_rid()
 RenderingServer.viewport_set_measure_render_time(viewport,true)
 out.store_line(RenderingServer.get_video_adapter_name())
 out.store_line("ms	fps	peak_ms	physics_ms	main_view_gpu_ms	vram_mb	static_mb	area	car	rt	cap	vsync	scale")
 out.flush()

func tick(g):
 if not out:return
 var now=Time.get_ticks_msec()
 if last:peak=maxi(peak,now-last)
 last=now
 if now<checkpoint:return
 checkpoint=now+5000
 gpu=RenderingServer.viewport_get_measured_render_time_gpu(viewport)
 if row>=1440:
  out.seek(0)
  out.resize(0)
  row=0
  out.store_line("ms	fps	peak_ms	physics_ms	main_view_gpu_ms	vram_mb	static_mb	area	car	rt	cap	vsync	scale")
 var area=g.city.cell(g.player.position.x,g.player.position.z) if g.explore.current<0 else Vector2i(g.explore.current,999)
 out.store_line("%d\t%d\t%d\t%.2f\t%.2f\t%d\t%d\t%s\t%d\t%d\t%d\t%d\t%.3f" % [now,Engine.get_frames_per_second(),peak,Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000.,gpu,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)/1048576,OS.get_static_memory_usage()/1048576,area,int(g.cars.driving),int(g.air.rayglass!=null and g.air.rayglass.active),Engine.max_fps,DisplayServer.window_get_vsync_mode(),g.get_viewport().scaling_3d_scale])
 out.flush()
 row+=1
 peak=0

func finish():
 if out:
  out.store_line("shutdown requested")
  out.close()
  out=null

extends RefCounted
# Photo walks have an explicit return ticket. Until the player accepts the
# current location an autosave still points to the street they came from.
const STREETS={
 20:[-1300.61,1401.59,2.20709],
 21:[-70.98,-3109.1548,-1.385001],
 22:[-2326.0298,1022.865,2.441495]
}
# District, title, blue-hour camera and subject distances along/across site.
const STOPS=[
 [5,"星光大道  ·  斜阳",.0,.0,.0,.0,.0,35.92],
 [5,"维多利亚港  ·  云隙",.0,.0,.0,.0,.0,35.92],
 [20,"德辅道中  ·  雨后的玻璃",6.329,-10.853,1.683,.428,2.45,48.5],
 [20,"德成大厦  ·  大堂",12.18,1.339,1.685,.0,3.49,46.5],
 [21,"西洋菜南街  ·  骑楼下",6.32,-10.48,1.321,.18,2.811,44.2],
 [21,"南风冰室  ·  收市前",6.89,1.521,1.656,.0,2.057,43.],
 [22,"荷李活道  ·  转角",6.32,-8.23,1.544,.0,2.61,46.],
 [0,"维多利亚港  ·  海风",0.,0.,0.,0.,0.,41.36]
]
var start={}
var seafront=preload("res://scripts/sunwalk.gd").new()
var leaning=false
func reset_lens(g):
 if leaning:seafront.clear(g)
 leaning=false
var index=-1
var live=true
func active()->bool:return index>=0
func caption()->String:
 return "%02d / %02d      %s"%[index+1,STOPS.size(),STOPS[index][1]]
func record():
 return start.snapshot.duplicate(true)
func change(g,step:int=1):
 if g.cars.driving or g.explore.current>=0 or g.explore.ride_id>=0:
  g.notice("请先回到街上步行，再按 F2 切换取景点")
  return
 if not active():
  if g.arcade.practice:
   g.notice("请先按 G 结束光靶练习")
   return
  if not g.grounded:
   g.notice("双脚落地后可切换取景点")
   return
  start={"pos":g.player.position,"face":g.yaw,"pitch":g.pitch,"first":g.first,"day":g.air.clock_id,"sky":g.air.weather,"tips":g.tutorial,"snapshot":g.state_data()}
  live=true
  if step<0:index=0
 reset_lens(g)
 index=posmod(index+step,STOPS.size())
 var golden=index<=1
 var preset=1 if golden else 2
 if g.air.weather!=0:g.air.set_weather(0)
 if g.air.clock_id!=preset:g.change_time(preset,false)
 var take=STOPS[index]
 var place=g.arrival[take[0]]
 g.free_cam=false
 g.warp(place[2],place[3],place[4])
 g.tutorial=0.
 g.avatar.visible=false
 g.shadow.visible=false
 var eye=Vector3(-599.4,1.93,553.)
 var target=Vector3(-926.,-84.,1670.)
 if STREETS.has(take[0]):
  var site=STREETS[take[0]]
  var delta=Basis(Vector3.UP,site[2])
  var mid=Vector3(site[0],g.city.ground(site[0],site[1]),site[1])
  eye=mid+delta.z*take[2]+delta.x*take[3]+Vector3.UP*take[4]
  target=mid+delta.x*take[5]+Vector3.UP*take[6]
 g.cam.position=eye
 g.cam.look_at(target,Vector3.UP)
 g.cam.fov=take[7]
 if golden:
  # Do not lean on a section that has been broken during the current walk.
  var centre=seafront.RAIL+Basis(Vector3.UP,seafront.EAST).x*1.42925
  var intact=true
  for k in g.scenery.props.scars.keys():
   if k.z==3 and Vector2(k.x*.01,k.y*.01).distance_to(Vector2(centre.x,centre.z))<1.52:
    intact=false
    break
  if index==0 and intact:
   leaning=true
   seafront.frame(g,true)
   g.scenery.shipping.stage(.55)
  else:
   seafront.seaward(g)
   g.scenery.shipping.stage(6.7)
  eye=g.cam.position
 g.start_photo()
 g.cars.street_lights(eye)
 g.scenery.arrange_lamps(eye)
 g.cam.reset_physics_interpolation()
 g.air.conditions(.2,g.city,take[0]==0 or golden)
 g.air.update_mirror(true)
 g.notice("")
 g.fade_in(.266)
 g.sound.cue("ticket",-5.)
func leave(g,stay=false):
 g.lens_controls.clear(g)
 reset_lens(g)
 var old=start
 var dest=STOPS[index][0]
 index=-1
 start={}
 g.free_cam=false
 g.hide_hud=false
 if stay:
  if g.air.clock_id!=old.day:g.change_time(old.day,false)
  g.visit(dest)
 else:
  if g.air.weather!=old.sky:g.air.set_weather(old.sky)
  if g.air.clock_id!=old.day:g.change_time(old.day,false)
  g.warp(old.pos.x,old.pos.z,old.face)
  g.pitch=old.pitch
  g.first=old.first
  g.tutorial=old.tips
  g.notice("已回到出发点")
 g.update_camera(.016)
 g.scenery.arrange_lamps(g.player.position)
 g.air.update_mirror(true)
func tick(g,dt:float):
 if live:
  if leaning:
   seafront.clock+=dt
   seafront.pose(g.avatar,seafront.clock)
  g.cars.tick(dt,g.player.position)
  g.scenery.tick(dt,g.cam.position)
 elif g.scenery.light_tick<=.0:
  g.cars.street_lights(g.cam.position)
  g.scenery.arrange_lamps(g.cam.position)
  g.scenery.light_tick=.26


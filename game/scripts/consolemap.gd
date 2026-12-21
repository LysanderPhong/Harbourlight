extends Control
# Navigation is rendered by the same offline atlas that drives the HUD.
# Hold references only to a Node, so the map cannot retain a closed world.
const FACE=preload("res://ui/strong.otf")
const TEXT=preload("res://ui/regular.otf")
const FRAME=Vector2(512.,277.)
const WHITE=Color("f1f4ef")
const GREEN=Color("91e4d4")
const AMBER=Color("ffd099")
const DARK=Color("0d1a21")
const PANEL=Color("0a141ef2")
const HOURS=["14:30","18:21","18:54","21:10"]
var world:Node
var mobile:Node
var surface:SubViewport
var here=Vector2.ZERO
var heading=.0
var last_speed=-1000
var interval=.0
var samples=0
var updates=0
var cached_goal=Vector2.INF
var cached_label=""
var cached_air=-1
var armed=false

func install(host:Node):
 mobile=host
 world=host.get_parent()
 surface=SubViewport.new()
 surface.name="Instruments"
 surface.size=Vector2i(FRAME)
 surface.disable_3d=true
 surface.render_target_update_mode=SubViewport.UPDATE_DISABLED
 surface.gui_disable_input=true
 surface.canvas_item_default_texture_filter=Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR
 host.add_child(surface)
 size=FRAME
 surface.add_child(self)
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 host.b.mats.navigator.set_shader_parameter("image",surface.get_texture())
 return self

func tick(dt:float,refresh=false):
 if not world or not is_instance_valid(mobile.actor):return
 interval-=dt
 if not refresh and interval>.0:return
 var at=mobile.actor.position
 if not at.is_finite():return
 var point=Vector2(at.x,at.z)
 var kph=roundi(mobile.speed*3.6)
 interval=.22 if abs(kph)>75 else .153
 var goal=world.point_way
 var label=world.last_district
 var clock_id=clampi(world.air.clock_id,0,3)
 samples+=1
 if not refresh and point.distance_squared_to(here)<.49 and absf(angle_difference(heading,mobile.yaw))<.047 and last_speed==kph and goal==cached_goal and label==cached_label and clock_id==cached_air:return
 here=point
 heading=mobile.yaw
 last_speed=kph
 cached_goal=goal
 cached_label=label
 cached_air=clock_id
 armed=true
 surface.render_target_update_mode=SubViewport.UPDATE_ONCE
 queue_redraw()
 updates+=1

func idle():
 armed=false
 surface.render_target_update_mode=SubViewport.UPDATE_DISABLED

func label(x,y,words,pt=24,col=WHITE,width=-1,heavy=true):
 draw_string(FACE if heavy else TEXT,Vector2(x,y),words,HORIZONTAL_ALIGNMENT_LEFT,width,pt,col)

func _draw():
 if not armed or not here.is_finite() or not is_instance_valid(world) or not is_instance_valid(mobile):return
 var navigating=cached_goal!=Vector2.INF
 var bounds=Rect2(0.,.0,FRAME.x,FRAME.y)
 var center=bounds.get_center()
 var scale_ui=1.42 if abs(last_speed)<62 else .996
 world.atlas.draw_land(self,bounds,here,scale_ui)
 if navigating:world.atlas.draw_line(self,bounds,here,scale_ui,false,here)
 var v=Vector2(-sin(heading),-cos(heading))
 var right=Vector2(-v.y,v.x)
 draw_circle(center,27.,Color("102332bc"),true,-1.,true)
 draw_arc(center,23.,.0,TAU,36,Color("63cabb"),1.9,true)
 var arrow=PackedVector2Array([center+v*21.,center-v*13.-right*14.,center-v*8.,center-v*13.+right*14.])
 draw_colored_polygon(arrow,WHITE)
 draw_line(center,center+v*5.,GREEN,4.,true)
 draw_rect(Rect2(.0,.0,FRAME.x,46.),PANEL)
 draw_line(Vector2(.0,46.),Vector2(FRAME.x,46.),Color("84acb6"),1.3)
 draw_rect(Rect2(.0,222.,FRAME.x,55.),DARK)
 draw_rect(Rect2(18.,14.,5.,18.),GREEN)
 label(36.,32.,cached_label if not cached_label.is_empty() else "香港",25,WHITE,275)
 label(423.,33.,HOURS[cached_air],26)
 label(20.,261.,"R" if last_speed<0 else "D",25,GREEN)
 label(53.,263.,str(abs(last_speed)),34)
 label(129.,260.,"km/h",20,Color("99b9c1"),-1,false)
 label(311.,259.,world.atlas.dist_text() if navigating else "HONG KONG",25,AMBER if navigating else GREEN,194)
 draw_circle(Vector2(474.,83.),23.,Color("0b202ccf"))
 label(465.,92.,"N",23,WHITE)
 draw_line(Vector2(452.,195.),Vector2(452.-50.*scale_ui,195.),WHITE,3.,true)
 label(460.,201.,"50 m",16,WHITE)


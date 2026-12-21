extends Node3D
# The platform train and saloon are staged in their own room, underneath the city.
# No wall-clock input. Pausing a game also pauses the leaves of both doors.
const GAP=4.8
const Transit=preload("res://scripts/transit.gd")
const CYCLE=30.6
var b
var time=0.
var cab:Node3D
var gates:Array=[]
var boards:Array=[]
var coach_doors:Array=[]
var lamp:OmniLight3D
var grips:Array=[]
var crowd:Array=[]
var view=0
var opened=.0
var sound
var air
var station=-1
var last_stage=-1
var speed=.0
var exterior
var exchange
var centre
var hold=[]
var mounts=[]
var max_error=.0
var ticks=.0

func repeat_item(name_id:String,parent:Node3D,transforms:Array):
 var mm=MultiMesh.new()
 mm.transform_format=MultiMesh.TRANSFORM_3D
 mm.mesh=b.model(name_id)
 mm.instance_count=transforms.size()
 for i in transforms.size():mm.set_instance_transform(i,transforms[i])
 var o=MultiMeshInstance3D.new()
 o.multimesh=mm
 parent.add_child(o)
 o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 return o

func printed(art:String,uv:Rect2,size:Vector2,pos:Vector3,yaw:float,cutout=false,parent=null):
 var q=QuadMesh.new()
 q.size=size
 var mat=StandardMaterial3D.new()
 mat.uv1_scale=Vector3(uv.size.x,uv.size.y,1.)
 mat.uv1_offset=Vector3(uv.position.x,uv.position.y,0.)
 mat.albedo_texture=b.tex(art)
 preload("res://scripts/display_finish.gd").printed(mat,mat.albedo_texture,.29)
 mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
 if cutout:
  mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
  mat.alpha_scissor_threshold=.326
  mat.albedo_color=Color("edeceb")
 q.material=mat
 var display=MeshInstance3D.new()
 display.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 display.mesh=q
 display.position=pos
 display.rotation.y=yaw
 if parent==null:add_child(display)
 else:parent.add_child(display)
 return display

var partner
var facing=0
var terrace=false
func station_start(e,id:int,pair=false):
 b=e.b
 station=id
 sound=e.g.sound
 air=e.g.air
 facing=1 if pair else -1
 var book=e.metro.stops[id]
 terrace=book.type in ["open","elevated","airport","resort"]
 rotation.y=-facing*PI*.5
 position.x=facing*1.735
 if pair:
  time=12.914
 else:
  partner=get_script().new()
  e.room.add_child(partner)
  partner.station_start(e,id,true)
 for row in [["yan",-8.26,-2.243,.161],["ho",-6.072,-2.177,.178],["lin",-1.269,-2.162,-.183],["wai",6.016,-2.341,.19],["yan",8.306,-1.826,-.33],["ho",14.947,-2.061,.062],["wai",-15.392,-1.731,.183],["yat",19.818,-2.448,.17]]:
  if pair and row[0] in ["lin","yan","ho"]:continue
  var rider=e.add_passenger(row[0],transform*Vector3(row[1],.015,row[2]),rotation.y+PI+row[3],false)
  var action="article" if row[0] in ["lin","ho"] else "chat" if row[0]=="wai" else "wait"
  rider.journey_read(b,action,.0,rider.phase_offset)

 cab=Node3D.new()
 add_child(cab)
 var positions=[]
 for i in range(-5,6):positions.append(Transform3D(Basis.IDENTITY,Vector3(GAP*i,0.,0.)))
 var neighbours=[]
 for at in positions:
  if absf(at.origin.x)>12.:neighbours.append(at)
 repeat_item("stock",cab,neighbours)
 centre=preload("res://scripts/stationcar.gd").new()
 centre.start(self,e,cab,id)
 assign_line(e,e.metro.service)
 for s in 2:
  gates.append(repeat_item("gateleaf"+str(s),self,positions))
  coach_doors.append(repeat_item("stockleaf"+str(s),cab,neighbours))
 if terrace:
  for gt in gates:gt.scale.y=.647
 b.instance("motorman",cab,Vector3(26.4,.0,.0))
 b.instance("motorman",cab,Vector3(-26.4,.0,.0),PI)
 lamp=OmniLight3D.new()
 lamp.light_color=Color("eafffe")
 lamp.position=Vector3(27.69,.949,1.374)
 lamp.light_energy=2.431
 lamp.omni_range=4.39
 lamp.light_specular=.22
 cab.add_child(lamp)
 for j in [-2,-1,0,1,2]:
  var car_lamp=OmniLight3D.new()
  car_lamp.position=Vector3(GAP*j,2.11,.481)
  car_lamp.light_color=Color("f5fff7")
  car_lamp.light_energy=1.226
  car_lamp.omni_range=3.71
  car_lamp.light_specular=.129
  cab.add_child(car_lamp)
 for row in [["lin",-6.481,-1.267,.182],["ho",2.636,-1.267,-.016],["wai",-1.687,-1.267,.076],["yan",6.529,-1.267,-.09],["wing",7.919,-1.267,.15],["lei",-7.465,1.267,PI-.181],["chi",3.118,1.267,PI+.067],["yat",-2.171,1.267,PI-.059]]:
  var human=e.add_passenger(row[0],Vector3(row[1],.498,row[2]),row[3],true,false,cab)
  human.set_deck(.022,.496)
  human.journey_read(b,["chat","rest","news","sleep","article","rest","chat","shop"][crowd.size()],.022,human.phase_offset)
  crowd.append(human)
 exchange=preload("res://scripts/platformflow.gd").new()
 exchange.start(e,self)
 update_station(.0)

func update_station(dt:float,pose_riders=true):
 var prior=time
 time=fposmod(time+dt,CYCLE)
 var rolling=clampf((4.2-time)/4.2,.0,1.)
 var away=maxf(.0,(time-19.84)/6.8)
 # Smooth departure out of view. Advance the hidden consist to its new approach point.
 cab.position=Vector3(-31.74*rolling*rolling+61.3*away*away,.002,-Transit.DISTANCE)
 cab.visible=time<26.68
 if time>26.72:
  var arrive=(CYCLE-time)/4.2+1.
  cab.position.x=-31.74*arrive*arrive
  cab.visible=cab.position.x>-57.31
 opened=smoothstep(4.743,5.846,time)*(1.-smoothstep(17.711,18.952,time))
 for i in 2:
  var sign_dir=1. if i>0 else -1.
  gates[i].position.x=sign_dir*opened*.773
  coach_doors[i].position.x=sign_dir*opened*.786
 centre.tick(time,opened)
 var led=0 if time<4.26 or time>27. else 1 if time<19.126 else 2
 if is_instance_valid(partner):partner.update_station(dt,pose_riders)
 if (last_stage<0 or time<prior) and time<4.35:sound.cue("rollin",-1.)
 if prior<4.25 and time>=4.25:sound.cue("screenopen",-.64)
 if prior<16.5 and time>=16.5:sound.cue("screenclose",.0)
 if prior<19.8 and time>=19.8:sound.cue("takeoff",-2.)
 last_stage=led
 exchange.tick(time,cab,opened,dt,pose_riders)
 if not pose_riders:return
 for p in crowd:
  p.animate(dt,0.,false,false,0.)

func saloon_start(e):
 b=e.b
 sound=e.g.sound
 air=e.g.air
 for s in [-1.,1.]:
  for k in 3:
   var seats=[]
   for j in range(-17,18):
    if posmod(j,3)!=k:continue
    var pos=Vector3(.0,.0,j*.591)
    var tf=Transform3D(Basis(Vector3.UP,.21*sin(float(j)*11.+s*1.89)),pos)
    seats.append(tf)
   var handles=repeat_item("shuttlegrip0",self,seats)
   handles.position=Vector3(s*.858,2.106,.0)
   grips.append(handles)
   mounts.append(seats)
 exterior=preload("res://scripts/transit.gd").new()
 add_child(exterior)
 exterior.start(e,self)


func traveller(e,key:String,x:float,dir:float,grip:int,signum:float):
 var circle=(0 if x<.0 else 3)+posmod(grip,3)
 var handle=grips[circle]
 var target_z=.591*float(grip)
 var slot=-1
 for k in mounts[circle].size():
  if absf(mounts[circle][k].origin.z-target_z)<.001:slot=k
 assert(slot>=0)
 var anchor=Vector3(x,.026,target_z+sin(dir)*signum*.189)
 var p=e.add_passenger(key,anchor,dir,false)
 p.work("strap",-1,fposmod(target_z,.972))
 p.animate(.016,.0,false,false,.0)
 var mount:Transform3D=mounts[circle][slot]
 mounts[circle].remove_at(slot)
 var mm=handle.multimesh
 mm.instance_count=mounts[circle].size()
 for i in mounts[circle].size():mm.set_instance_transform(i,mounts[circle][i])
 # Alternate strap lengths, choosing the shortest length with elbow
 # clearance for the passenger's shoulder height, reach and natural sway.
 var level=0
 for j in 4:
  var top=handle.to_global(mount.origin)
  var loop_at=top+Vector3.DOWN*(.293+.064*j)
  var residual=p.strap(loop_at+Vector3.UP*.049,signum,Vector2.ZERO,.0)
  level=j
  if residual<.0006:break
 var single=b.instance("shuttlegrip"+str(level),self,handle.position+mount.origin)
 single.basis=mount.basis
 hold.append([p,single,mount.basis,signum,.0,circle,.293+.064*level])
 return p

func sway(e,t:float,accel:float,s:float):
 var dt=t-ticks
 ticks=t
 var swings=[]
 for i in grips.size():
  var r=Vector3(-.112*accel+.034*sin(t*4.96+i*.31)*s,.0,sin(t*4.137+float(i)*.421)*.049*s)
  var swing=Basis.from_euler(r)
  swings.append(swing)
  var mm=grips[i].multimesh
  for k in mounts[i].size():
   var tf:Transform3D=mounts[i][k]
   tf.basis=swing*tf.basis
   mm.set_instance_transform(k,tf)
 var shift=Vector2(.027*s*sin(t*4.06),.077*accel+.019*s*sin(t*5.45))
 for p in e.occupants:
  if p.sitting:p.train_sway(shift*(.526+.335*p.phase_offset))
 for row in hold:
  row[1].basis=swings[row[5]]*row[2]
  var target=row[1].to_global(Vector3.DOWN*row[6])
  var gap=row[0].strap(target,row[3],shift,dt)
  max_error=maxf(max_error,gap)
  row[4]=maxf(row[4],gap)

func set_seat(e):
 if view==0:view=1
 elif view==1:view=2
 else:view=0
 e.cam_az=.0
 e.cam_el=.0
 e.g.cam.reset_physics_interpolation()
 e.g.sound.cue("click",-5.)

func journey(e,u:float,t:float):
 speed=exterior.update(t)
 var s=speed
 opened=exterior.opened
 var accel=cos(clampf((t-exterior.starts)/(exterior.stops-exterior.starts),.0,1.)*PI)*smoothstep(exterior.starts-.26,exterior.starts+.443,t)*(1.-smoothstep(exterior.stops-.313,exterior.stops+.324,t))
 sway(e,t,accel,s)
 var cam:Camera3D=e.g.cam
 var bob=Vector3(.013*sin(t*4.173),.009*cos(t*6.448),.004*sin(t*11.739))*s
 var at=Vector3(-.146+.039*cos(PI*u),1.571,5.348-smoothstep(.0,1.,u)*6.842)
 var point=Vector3(.151,1.388,-9.69)
 var fov=62.6
 if view==1:
  at=Vector3(-1.247,1.274,2.633)
  point=Vector3(1.423,1.327,1.187)
  fov=63.
 elif view==2:
  at=Vector3(.631,1.534,-.135)
  point=Vector3(2.114,1.443,-.536)
  fov=52.317
 cam.position=e.ORIGIN+at+bob
 cam.look_at(e.ORIGIN+point,Vector3.UP)
 cam.rotate_y(e.cam_az)
 cam.rotate_object_local(Vector3.RIGHT,e.cam_el)
 cam.rotate_object_local(Vector3.FORWARD,s*.0045*sin(t*3.63))
 cam.fov=fov
 for l in e.interior_lights:l.light_energy=.671+exterior.stop_lamp*.124+speed*(.031*cos(t*12.17)+.042*sin(t*4.11))
func assign_line(e,idx:int):
 var row=e.metro.lines[idx].items
 var k=row.find(station)
 var point=Vector2(305.+1678.*k/maxf(1.,row.size()-1.),85.) if k>=0 else Vector2(-134.,-134.)
 for key in ["railpulse","diagramlive","trainflash"]:
  var m=b.mats[key]
  m.set_shader_parameter("page",station)
  m.set_shader_parameter("here",point)
  m.set_shader_parameter("there",point)
  m.set_shader_parameter("track",idx)


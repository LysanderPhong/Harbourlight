extends "res://scripts/hkia_t1/gate_display.gd"
# One continuous, wide glass display. The separate gate totem is visible
# down the pier, so this panel can devote its full width to the destination.
const WIDTH=1024
const HEIGHT=352

func setup(parent):
 super.setup(parent)
 view.size=Vector2i(WIDTH*4,HEIGHT*3)
 canvas.size=Vector2(view.size)

func header(code,p,yaw):
 var axis=Basis(Vector3.UP,yaw)
 var center=p+axis*Vector3(.27,.165,.014)
 hall.box(center,Vector3(6.44,2.256,.202),"233440",hall.METAL,yaw)
 hall.box(center+axis.z*.112,Vector3(6.39,2.202,.061),"050a10",hall.PANEL,yaw)
 hall.box(center-axis.z*.154,Vector3(6.13,.13,.136),"536472",hall.METAL,yaw)
 hall.box(center-axis.y*1.124,Vector3(6.41,.032,.224),"97754b",hall.METAL,yaw)
 hall.strip(center+axis*Vector3(3.09,-1.09,.15),Vector3(.045,.009,.008),"5dd7c7",.82,yaw)
 install(code,center+axis.z*.147,yaw,6.28,2.159)
 hall.gate_labels[code]=[]

func update():
 if stamp.size()==panels.size():return
 rows.clear()
 stamp.clear()
 for code in panels:
  var idx=hall.day_picks.get(code,-1)
  if idx<0:continue
  var n=rows.size()
  var row=hall.schedule[idx]
  var airline=row[1].left(2)
  panels[code].set_instance_shader_parameter("tile",float(n))
  rows.append([code,row])
  stamp.append(code)
  if airline in ["CA","CI","CX"] and hall.signs.logos.has(airline):
   var logo=TextureRect.new()
   logo.texture=hall.signs.logos[airline]
   logo.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
   logo.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
   logo.material=hall.signs.reverse
   logo.size=Vector2(212,74)
   logo.position=Vector2((n%4)*WIDTH+38,(n/4)*HEIGHT+8)
   canvas.add_child(logo)
   logos[airline]=logo.texture
 if not rows.is_empty():
  canvas.queue_redraw()
  view.render_target_update_mode=SubViewport.UPDATE_ONCE

func graphic(points,col):
 var p=PackedVector2Array()
 for xy in points:p.append(at+Vector2(xy[0],xy[1]))
 canvas.draw_colored_polygon(p,col)

func harbour(tone):
 # Cut-paper harbour panorama on the right half, clear of all small type.
 var blue=Color("122d47")
 var teal=Color(tone)
 graphic([[355,280],[468,253],[497,232],[540,224],[613,189],[639,198],[704,177],[783,209],[858,191],[934,156],[1024,175],[1024,281]],blue.lerp(teal,.34))
 graphic([[486,281],[574,244],[638,226],[728,236],[813,198],[897,215],[974,199],[1024,184],[1024,281]],blue.lerp(teal,.62))
 var distant=blue.lerp(teal,.21)
 for i in 36:
  var x=509+i*14
  var h=24+(i*173)%35
  canvas.draw_rect(Rect2(at+Vector2(x,280-h),Vector2(12,h)),distant)
 var front=Color("0d253b")
 graphic([[621,280],[621,200],[632,191],[636,170],[640,191],[654,201],[654,280]],front)
 graphic([[746,280],[746,162],[769,143],[769,178],[784,192],[784,280]],front)
 for x in [752,765]:
  rect(x,125,2,44,"0d253b")
 for pts in [[[747,211],[778,247]],[[748,245],[781,208]],[[748,166],[782,208]],[[748,207],[768,180]]]:
  canvas.draw_line(at+Vector2(pts[0][0],pts[0][1]),at+Vector2(pts[1][0],pts[1][1]),teal,1.4,true)
 for x in [885,890,895,900,905,910,915]:
  var h=150-abs(x-900)*1.6
  canvas.draw_rect(Rect2(at+Vector2(x,280-h),Vector2(5,h)),front)
 for i in 23:
  var x=525+i*21
  var h=14+(i*29)%40
  canvas.draw_rect(Rect2(at+Vector2(x,280-h),Vector2(18,h)),front)
 for z in 3:
  rect(606+z*51,265+z*4,143.,1.3,"638fa0")

func paint():
 for i in rows.size():
  at=Vector2((i%4)*WIDTH,(i/4)*HEIGHT)
  var row=rows[i][1]
  var airline=row[1].left(2)
  var tone={"CX":"15928a","CA":"c65c44","KA":"bf534e","CI":"916eae"}.get(airline,"307eae")
  rect(0,0,WIDTH,HEIGHT,"081c31")
  harbour(tone)
  if not logos.has(airline):title(row[5],38,43,216,30,"f0f7fc")
  rect(276,23,2,43,"3d5a6b")
  title(row[1],308,43,222,46)
  title("預定出發   Departure",537,46,247,24,"c0d2e0",false)
  title(row[0],816,42,181,60,"ffd276")
  rect(38,90,948,2,"3b5365")
  title(row[2],35,156,460,92,"ffffff")
  title(row[6],456,157,208,64,"ffcf6b")
  title(row[3],41,233,548,43,"d8e7f2",false)
  rect(0,279,WIDTH,73,"0a393e")
  rect(0,279,WIDTH,2,"388888")
  canvas.draw_circle(at+Vector2(53,316),9.,Color("7cffd0"),true,-1.,true)
  title("正在登機",84,315,175,34)
  title("Now boarding",261,316,332,33,"dbfbf1",false)
  var plane=row[11]
  var model=("Airbus " if plane.begins_with("A") else "Boeing ")+plane
  var w=REGULAR.get_string_size(model,HORIZONTAL_ALIGNMENT_LEFT,-1,28).x
  title(model,980-w,317,w+3,28,"c0eae6",false)

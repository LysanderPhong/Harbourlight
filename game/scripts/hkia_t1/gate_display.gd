extends Node3D

# One shared display texture. Only redraw when the nearby roster changes.
const W=896
const H=400
const SLOTS=12
const STRONG=preload("res://ui/strong.otf")
const REGULAR=preload("res://ui/regular.otf")
const GOLD="ffd161"
const WHITE="f6fbff"
const FAINT="abcadd"
var view:SubViewport
var canvas:Control
var material:ShaderMaterial
var panels={}
var rows=[]
var logos={}
var stamp=[]
var last=Vector3.INF
var picked=-1
var at=Vector2.ZERO
var hall
var previous=""

func setup(parent):
 hall=parent
 view=SubViewport.new()
 view.size=Vector2i(4*W,3*H)
 view.disable_3d=true
 view.render_target_update_mode=SubViewport.UPDATE_DISABLED
 add_child(view)
 canvas=Control.new()
 canvas.size=Vector2(view.size)
 canvas.mouse_filter=Control.MOUSE_FILTER_IGNORE
 canvas.draw.connect(paint)
 view.add_child(canvas)
 material=ShaderMaterial.new()
 material.shader=preload("res://shaders/gate_lcd.gdshader")
 material.set_shader_parameter("atlas",view.get_texture())

func install(code,p,yaw,span,tall):
 var screen=hall.logo_board(p,yaw,span,tall)
 screen.material_override=material
 screen.visibility_range_end=118.
 panels[code]=screen
 last=Vector3.INF

func update():
 var p=hall.local()
 if picked==hall.flight_pick and previous==hall.stands.current and p.distance_squared_to(last)<24.:return
 picked=hall.flight_pick
 previous=hall.stands.current
 last=p
 var near=[]
 for code in panels:
  var d=p.distance_squared_to(panels[code].position)
  if d<124.*124. or code.begins_with("K"):near.append([code,d])
 near.sort_custom(func(a,b):return a[1]<b[1])
 var next=[]
 for j in mini(near.size(),SLOTS):
  var code=near[j][0]
  var idx=picked if hall.schedule[picked][4]==code else hall.day_picks.get(code,-1)
  var kai=idx>=0 and hall.schedule[idx][9]=="KAI"
  next.append([code,idx,kai or picked==idx and idx>=0 and (previous in [code,code+"A",code+"B"] or int(code)>=511)])
 # Distances choose the panels, not their atlas placement. Walking between
 # the same two gates must not invalidate all 12 full-resolution displays.
 next.sort_custom(func(a,b):return a[0]<b[0])
 if next==stamp:return
 for item in stamp:panels[item[0]].set_instance_shader_parameter("tile",-1.)
 stamp=next
 rows.clear()
 for j in stamp.size():
  var item=stamp[j]
  panels[item[0]].set_instance_shader_parameter("tile",float(j))
  var row=hall.schedule[item[1]] if item[1]>=0 else []
  if not row.is_empty():
   var airline=row[1].left(2)
   if not logos.has(airline):
    var path="res://art/checkin/"+airline+".png"
    if airline=="W5":logos[airline]=hall.apron.west_paint.get_shader_parameter("mahan")
    else:logos[airline]=load(path) if ResourceLoader.exists(path) else null
  rows.append([item[0],row,item[2]])
 if not rows.is_empty():
  canvas.queue_redraw()
  view.render_target_update_mode=SubViewport.UPDATE_ONCE

func rect(x,y,w,h,tint):
 canvas.draw_rect(Rect2(at+Vector2(x,y),Vector2(w,h)),Color(tint))

func title(msg,x,y,span,size0,tint=WHITE,bold=true):
 var font=STRONG if bold else REGULAR
 var size=mini(size0,floori(size0*span/maxf(1.,font.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,size0).x)))
 var baseline=roundf(y+(font.get_ascent(size)-font.get_descent(size))*.5)
 canvas.draw_string(font,at+Vector2(x,baseline),msg,HORIZONTAL_ALIGNMENT_LEFT,span,size,Color(tint))

func paint():
 for i in rows.size():
  at=Vector2((i%4)*W,(i/4)*H)
  var row=rows[i][1]
  var ready=rows[i][2]
  rect(0,0,W,H,"06182e")
  rect(0,0,W,94,"13325a")
  rect(0,92,W,3,"5185ac")
  if row.is_empty():
   title("香港國際機場   HONG KONG",32,46,822,37)
   title("暫停登機",32,184,821,83,GOLD)
   title("Gate closed",32,273,820,44,FAINT)
   continue
  var logo=logos.get(row[1].left(2))
  if logo:
   rect(0,0,279,92,"f7fafc")
   var sz=Vector2(logo.get_size())
   var fit=sz*minf(247./sz.x,68./sz.y)
   canvas.draw_texture_rect(logo,Rect2(at+Vector2(139.,46.)-fit*.5,fit),false)
  else:title(row[5],17,46,245,29)
  title(row[1],309,46,251,58)
  title("預定出發",592,30,99,23,FAINT,false)
  title("Departure",592,62,115,21,FAINT,false)
  title(row[0],719,46,169,51,GOLD)
  title(row[2],29,174,593,88)
  title(row[3],33,266,594,49,FAINT,false)
  rect(648,120,2,164,"284862")
  title(row[6],684,180,187,76,GOLD)
  title("目的地   To",690,259,178,28,FAINT,false)
  rect(0,314,W,86,"006955" if ready else "163c61")
  rect(0,314,9,86,"69ffd6" if ready else GOLD)
  title("正在登機" if ready else "候機中",31,356,199,41)
  title("Now boarding" if ready else "Please wait",237,356,328,38,WHITE,false)
  title("登機閘   Gate",607,356,145,24,"d6edf8",false)
  title(rows[i][0],782,356,104,46)

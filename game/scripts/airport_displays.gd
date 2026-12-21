extends Node3D

const STRONG:Font = preload("res://ui/strong.otf")
const REGULAR:Font = preload("res://ui/regular.otf")
const GOLD:Color = Color("#ffda54")
const PALE:Color = Color("#b9d9f5")
const ROWS:int = 8
const INTERVAL:float = 6.0
const ASPECT:float = 2048.0 / 856.0

var _view:SubViewport
var _canvas:Control
var _mesh:QuadMesh
var _schedule:Array = []
var _order:Array = []
var _remaining:Array = []
var assignments={}
var _picked:int = -2
var _page:int = -1
var _pages:int = 1
var _start:float = -1.0

func setup(schedule:Array) -> void:
 _schedule = schedule
 _order = range(schedule.size())
 var keys:Array[String] = []
 for i in range(schedule.size()):
  var t:String = str(schedule[i][0])
  keys.append(("0" if t >= "18:20" else "1") + t + "%06d" % i)
 _order.sort_custom(func(a:int,b:int) -> bool: return keys[a] < keys[b])
 if _view == null:
  _view = SubViewport.new()
  _view.size = Vector2i(2048,856)
  _view.disable_3d = true
  _view.render_target_update_mode = SubViewport.UPDATE_DISABLED
  add_child(_view)
  _canvas = Control.new()
  _canvas.size = Vector2(2048,856)
  _canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
  _canvas.draw.connect(_draw_board)
  _view.add_child(_canvas)
  var mat:StandardMaterial3D = StandardMaterial3D.new()
  mat.albedo_texture = _view.get_texture()
  mat.albedo_color = Color(0.22,0.22,0.22)
  mat.metallic = 0.03
  mat.metallic_specular = 0.18
  mat.roughness = 0.38
  mat.emission_enabled = true
  mat.emission = Color.WHITE
  mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
  mat.emission_texture = _view.get_texture()
  mat.emission_energy_multiplier = 0.88
  mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
  mat.disable_receive_shadows = true
  _mesh = QuadMesh.new()
  _mesh.size = Vector2.ONE
  _mesh.material = mat
 _picked = -2
 _page = -1
 tick(0.0,-1)
 _start = -1.0

func place(at:Vector3,angle:float,width:float,height:float) -> void:
 var screen:MeshInstance3D = MeshInstance3D.new()
 var w:float = minf(width,height * ASPECT)
 screen.mesh = _mesh
 screen.layers = 2
 screen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 screen.position = at
 screen.rotation.y = angle
 screen.scale = Vector3(w,w / ASPECT,1.0)
 add_child(screen)

func roster_changed():
 _picked = -2

func tick(seconds:float,picked:int) -> void:
 if _view == null:
  return
 if picked < 0 or picked >= _schedule.size():
  picked = -1
 if _start < 0.0 or seconds < _start:
  _start = seconds
 if picked != _picked:
  _picked = picked
  _remaining = _order.duplicate()
  if picked >= 0:
   _remaining.erase(picked)
   if assignments.has(picked):
    _remaining=assignments.keys()
    _remaining.erase(picked)
    _remaining.reverse()
  _pages = maxi(1,ceili(float(_remaining.size()) / (ROWS - int(picked >= 0))))
  _page = -1
 var next:int = floori((seconds - _start) / INTERVAL) % _pages
 if next == _page:
  return
 _page = next
 _canvas.queue_redraw()
 _view.render_target_update_mode = SubViewport.UPDATE_ONCE

func _rect(x:float,y:float,w:float,h:float,c:Color) -> void:
 _canvas.draw_rect(Rect2(x,y,w,h),c)

func _text(s:String,x:float,y:float,w:float,size:int,c:Color = Color.WHITE,bold:bool = true,center:bool = false) -> void:
 var font:Font = STRONG if bold else REGULAR
 var length:float = font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
 if length > w:
  size = maxi(16,floori(size * w / length))
 var baseline:float = y + (font.get_ascent(size) - font.get_descent(size)) * 0.5
 _canvas.draw_string(font,Vector2(x,roundf(baseline)),s,HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT,w,size,c)

func _draw_board() -> void:
 _rect(0,0,2048,856,Color("#062b65"))
 _rect(0,0,2048,104,Color("#063879"))
 _canvas.draw_set_transform(Vector2(69,52),-0.42)
 _canvas.draw_colored_polygon(PackedVector2Array([Vector2(39,0),Vector2(32,-5),Vector2(8,-6),Vector2(-9,-34),Vector2(-17,-34),Vector2(-10,-6),Vector2(-29,-5),Vector2(-36,-15),Vector2(-41,-15),Vector2(-38,0),Vector2(-41,15),Vector2(-36,15),Vector2(-29,5),Vector2(-10,6),Vector2(-17,34),Vector2(-9,34),Vector2(8,6),Vector2(32,5)]),GOLD)
 _canvas.draw_set_transform(Vector2.ZERO,0.0)
 _text("離港航班",133,51,244,56)
 _text("Departures",397,53,390,53)
 _text("香港國際機場",839,34,470,33,Color.WHITE,true,true)
 _text("Hong Kong International Airport",784,73,580,27,PALE,false,true)
 _text(("本時段  %d 班" % assignments.size()) if assignments.has(_picked) else "HKG",1425,52,308,36,Color.WHITE,true,true)
 _rect(1761,24,2,56,Color("#497aad"))
 _text("%02d  /  %02d" % [_page + 1,_pages],1790,52,226,36,PALE,true,true)
 _rect(0,104,2048,60,Color("#041e49"))
 _rect(0,164,2048,4,Color("#63b8ec"))
 _text("時間 Time",38,134,190,30,GOLD)
 _text("航班 Flight",245,134,390,30)
 _text("目的地 Destination",650,134,590,30)
 _text("客運大樓 Terminal",1260,134,260,28,Color.WHITE,true,true)
 _text("櫃位 Check-in",1520,134,240,28,Color.WHITE,true,true)
 _text("登機閘 Gate",1760,134,266,30,Color.WHITE,true,true)
 var pinned:int = int(_picked >= 0)
 var first:int = _page * (ROWS - pinned)
 for i in range(ROWS):
  var y:float = 168.0 + i * 86.0
  var focus:bool = i < pinned
  var j:int = first + i - pinned
  _rect(0,y,2048,86,Color("#0757a5") if focus else (Color("#093573") if i % 2 == 0 else Color("#062c65")))
  _rect(0,y + 85,2048,1,Color("#28558a"))
  if not focus and j >= _remaining.size():
   continue
  var idx:int=_picked if focus else _remaining[j]
  var row:Array = _schedule[idx]
  if focus:
   _rect(0,y,12,85,GOLD)
   _rect(0,y + 83,2048,2,Color("#70c6f5"))
  _text(str(row[0]),38,y + 43,193,50,GOLD)
  _text(str(row[1]),245,y + 26,380,41)
  _text(str(row[5]),245,y + 65,380,26,PALE,false)
  _text(str(row[2]),650,y + 25,445,39)
  _text(str(row[3]),650,y + 65,445,28,Color.WHITE,false)
  _text(str(row[8]),1100,y + 43,134,33,PALE,true,true)
  _rect(1248,y + 16,1,54,Color("#3871a8"))
  _text(str(row[9]),1260,y + 43,260,40,Color.WHITE,true,true)
  _text(str(row[7]),1520,y + 43,240,44,Color.WHITE,true,true)
  if focus:
   _rect(1800,y + 10,186,65,GOLD)
  var remote=assignments.has(idx) and str(assignments[idx][0]).begins_with("R")
  var tint=Color("#062654") if focus else Color.WHITE
  _text(str(row[4]),1800,y + (29 if remote else 42),186,40 if remote else 49,tint,true,true)
  if remote:_text("遠機位   "+assignments[idx][0],1800,y+65,186,22,tint,true,true)

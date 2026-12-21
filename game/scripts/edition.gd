extends Control

const REG = preload("res://ui/regular.otf")
const BOLD = preload("res://ui/strong.otf")
const PAPER := Color("#F5F1E8")
const INK := Color("#192E2A")
const MUTED := Color("#53645D")
const RULE := Color("#B7BDB2")
const CORAL := Color("#C65B49")

var _photos:Array = []
var _titles:Array = []
var _places:Array = []
var _selected:int = 0
var _single:bool = false
var _caps := FontVariation.new()

func _init():
 _caps.base_font = BOLD
 _caps.spacing_glyph = 3

func configure(photos:Array,titles:Array,places:Array,selected:int,single:bool):
 _photos = photos
 _titles = titles
 _places = places
 _selected = selected
 _single = single
 queue_redraw()

func _draw():
 draw_rect(Rect2(0,0,1920,1080),PAPER)
 if _photos.is_empty():
  return
 if _single:
  _postcard(_selected)
 else:
  _collection()

func _photo(i:int,frame:Rect2):
 var tex:Texture2D = _photos[i]
 var native := tex.get_size()
 var crop := frame.size / maxf(frame.size.x / native.x,frame.size.y / native.y)
 draw_texture_rect_region(tex,frame,Rect2((native-crop)*0.5,crop))

func _text(s:String,font:Font,px:int,x:float,cy:float,room:float,ink:Color,right:bool=false) -> float:
 var w := font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
 while w > room and px > 1:
  px = maxi(1,mini(px-1,floori(px*room/w)))
  w = font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
 var baseline := cy + (font.get_ascent(px)-font.get_descent(px))*0.5
 var left := x+room-w if right else x
 draw_string(font,Vector2(roundf(left),roundf(baseline)),s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,ink)
 return w

func _stamp(x:float,y:float):
 draw_rect(Rect2(x,y,18,18),CORAL)
 draw_circle(Vector2(x+9,y+7),3.5,PAPER)
 draw_line(Vector2(x+3,y+12.5),Vector2(x+15,y+12.5),PAPER,1.5)
 draw_line(Vector2(x+6,y+15),Vector2(x+12,y+15),PAPER,1.0)

func _brand(x:float,cy:float):
 var w := _text("暮港",BOLD,50,x,cy,110,INK)
 _stamp(x+w+8,cy-21)
 _text("HARBOURLIGHT",_caps,16,x+w+47,cy+2,202,INK)

func _caption(i:int,x:float,cy:float,w:float,large:bool):
 var px := 32 if large else 24
 var offset := 92.0 if large else 70.0
 _text("%02d" % (i+1),_caps,18 if large else 15,x,cy+1,36,INK)
 draw_line(Vector2(x+37,cy+1),Vector2(x+offset-15,cy+1),RULE,1.0)
 var available := w-offset
 var title_w := _text(_titles[i],BOLD,px,x+offset,cy,available*0.59,INK)
 if large:
  _text(_places[i],REG,21,x+offset+title_w+28,cy+3,available-title_w-28,MUTED)
 else:
  _text(_places[i],REG,18,x+offset+title_w+12,cy+2,available-title_w-12,MUTED,true)


func _collection():
 _brand(42,55)
 draw_line(Vector2(420,57),Vector2(1666,57),RULE,1.0)
 _text("HONG KONG",_caps,17,1680,57,198,INK,true)
 for i in range(6):
  var x := 42.0 + (i%3)*618.0
  var y := 112.0 + floorf(i/3.0)*476.0
  _photo(i,Rect2(x,y,600,392))
  _caption(i,x,y+426,600,false)

func _postcard(i:int):
 var tex:Texture2D = _photos[i]
 var ratio := float(tex.get_width()) / float(tex.get_height())
 if ratio < 1.46:
  _vertical(i,ratio)
  return
 var w := roundf(minf(1856.0,928.0*ratio*1.045))
 var h := roundf(minf(928.0,1856.0/ratio))
 var x := roundf((1920.0-w)*0.5)
 var y := roundf((992.0-h)*0.5)
 var cy := y+h+60.0
 _photo(i,Rect2(x,y,w,h))
 _brand(x,cy)
 draw_line(Vector2(x+365,cy-19),Vector2(x+365,cy+19),RULE,1.0)
 _caption(i,x+408,cy,w-630,true)
 _text("HONG KONG",_caps,16,x+w-190,cy+2,190,INK,true)

func _vertical(i:int,ratio:float):
 var w := roundf(1016.0*ratio)
 var panel := minf(480.0,1920.0-w-152.0)
 var x := roundf((1920.0-w-panel-64.0)*0.5)
 var tx := x+w+64.0
 _photo(i,Rect2(x,32,w,1016))
 var mark := _text("暮港",BOLD,60,tx,97,panel-32,INK)
 _stamp(tx+mark+10,72)
 _text("HARBOURLIGHT",_caps,16,tx,157,panel,INK)
 _text("%02d" % (i+1),_caps,19,tx,449,40,INK)
 draw_line(Vector2(tx+48,450),Vector2(tx+112,450),RULE,1.0)
 _text(_titles[i],BOLD,42,tx,525,panel,INK)
 _text(_places[i],REG,23,tx,592,panel,MUTED)
 draw_line(Vector2(tx,965),Vector2(tx+panel,965),RULE,1.0)
 _text("HONG KONG",_caps,17,tx,1008,panel,INK)

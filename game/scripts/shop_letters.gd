extends RefCounted
# Keep a consistent hand within each wordmark. Narrow subsets never fall
# through to the operating system for one Traditional Chinese character.
const PEN=preload("res://ui/lettering/arcade_pen.ttf")
const BRUSH=preload("res://ui/lettering/market_brush.ttf")
const SONG=preload("res://ui/mtr_sung.ttf")
static var pen:FontVariation
static var song:FontVariation

static func supports(font:Font,s:String):
 for i in s.length():
  if not font.has_char(s.unicode_at(i)):return false
 return true

static func literary():
 if song==null:
  song=FontVariation.new()
  song.base_font=SONG
  song.variation_opentype={2003265652:700}
 return song

static func written(value:String):
 if pen==null:
  pen=FontVariation.new()
  pen.base_font=PEN
  pen.variation_embolden=.68
 if supports(PEN,value):return pen
 return literary()

static func street(value:String,height:float,plain:Font):
 if height<.12 or value.is_empty():return plain
 var cjk=false
 for i in value.length():
  var cp=value.unicode_at(i)
  if cp>=0x4e00 and cp<=0x9fff:cjk=true
 if not cjk:return plain
 for guide in ["口","站","→","↑","←","↖","↗","轉乘","通道","步道","巴士","路","指引","中心","的士","方向"]:
  if value.contains(guide):return plain
 var text=value.replace(" ","")
 if text in ["單車","涼茶","雲吞","茶座","花店","車衣","大圍單車修理","新記麵家","河畔茶座","青山餅家","屯門街市","即炒即賣","本地農產","時令瓜果","新界乾貨","粉嶺農墟","大埔墟花舍","海岸書廊","潮汐工房","北區辦館","日出廊","海岸悅讀廊/READINGCOURT","林蔭亭","觀景鏡","裕記餅家","大圍涼茶"] or value.contains("•") or height<.2:
  return written(value)
 if supports(BRUSH,value):return BRUSH
 if text in ["日出康城","將軍澳·海岸廊"]:return literary()
 return written(value)

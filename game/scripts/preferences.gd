extends RefCounted

const LIMITS=[60,90,120,144,165,240,0]
const FILE="user://controls-090.cfg"
var limit=2
var vsync=true
var fps=false
var scaler=0
var muted=false
var gain=.84

func read_number(c,key,fallback_value):
 var value=c.get_value("play",key,fallback_value)
 if typeof(value) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(value)):return value
 return fallback_value

func restore(g):
 muted=g.last_save.get("muted",false)
 if g.test_run:return
 var c=ConfigFile.new()
 if c.load(FILE)!=OK:return
 limit=clampi(int(read_number(c,"limit",2)),0,LIMITS.size()-1)
 vsync=c.get_value("play","vsync",true)==true
 fps=c.get_value("play","fps",false)==true
 gain=clampf(read_number(c,"gain",.84),.0,1.)
 scaler=clampi(int(read_number(c,"scale",0)),0,3)
 g.quality=clampi(int(read_number(c,"quality",g.quality)),0,2)
 g.mouse_factor=clampf(read_number(c,"mouse",g.mouse_factor),.001064,.00532)
 g.pad.deadzone=clampf(read_number(c,"deadzone",.18),.06,.34)
 g.pad.sensitivity=clampf(read_number(c,"stick",1.),.4,2.)
 g.pad.inverted=c.get_value("play","invert",false)==true
 g.camera_zoom=clampf(read_number(c,"follow",4.25),2.16,6.48)
 g.veh_zoom=clampf(read_number(c,"car",7.11),4.3,13.8)
 muted=c.get_value("play","mute",muted)==true
 apply_display()

func apply_display():
 Engine.max_fps=LIMITS[limit]
 if DisplayServer.get_name()!="headless":
  DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)

func save(g):
 if g.test_run or not g.loaded:return
 var c=ConfigFile.new()
 var options={"limit":limit,"vsync":vsync,"fps":fps,"gain":g.sound.master,"scale":g.air.scaler,"quality":g.quality,"mouse":g.mouse_factor,"deadzone":g.pad.deadzone,"stick":g.pad.sensitivity,"invert":g.pad.inverted,"follow":g.camera_zoom,"car":g.veh_zoom,"mute":g.sound.muted}
 for k in options:c.set_value("play",k,options[k])
 if c.save(FILE)!=OK:push_warning("Settings could not be saved")

extends CanvasLayer
# Airport terminal PA + cabin crew announcements, bilingual PA subtitles and the
# in-flight HUD card. Owned by sound.gd and driven from sound.tick(g,dt), so no
# terminal.gd / interface.gd edits are needed.
#
# Pre-rendered Cantonese / Mandarin / English phrases. No network at runtime.
# Keep the legacy assembly for incomplete installs, including airline/destination text.
const REG=preload("res://ui/regular.otf")
const BOLD=preload("res://ui/strong.otf")
const RATE=22050
const PAPER=Color("fff8e9")
const ICE=Color("a4e0d9")
const GOLD=Color("ffc379")
const MUTED=Color("b8c8cb")
const INK=Color("05151d")
const BUS_HALL="HarbourPAHall"
const BUS_CABIN="HarbourPACabin"
const SPEAKERS={
 "terminal":["机场广播","TERMINAL PA"],
 "boarding":["登机广播","BOARDING CALL"],
 "checkin":["值机广播","CHECK-IN"],
 "captain":["机长广播","CAPTAIN"],
 "deck":["驾驶舱广播","FLIGHT DECK"],
 "crew":["乘务长广播","CABIN CREW"],
}
const FIXED_SPEAKER={
 "welcome_term":"terminal","security":"terminal","checkin":"terminal",
 "safety":"crew","thankyou":"crew",
 "taxi":"captain","taxi2":"captain","takeoff":"captain","climb":"captain",
 "scenic":"captain","descent":"captain","landing":"captain",
}
const CUE_LABEL={"welcome":"welcome_cabin","safety":"safety","taxi":"taxi","taxi2":"taxi2","takeoff":"takeoff",
 "climb":"climb","scenic":"scenic","descent":"descent","landing":"landing","thankyou":"thankyou"}

var sound
var g
var panel:Control
var voice:AudioStreamPlayer
var catalog={}
var dest_idx_zh={}
var dest_idx_en={}
var frag_cache={}
var stream_cache={}
var missing={}
var cur={}
var show_t=0.0
var show_dur=0.0
var built=false
var muted=false
var play_log=[]
var last_played={}
var last_finished={}
var play_count=0
var last_ctx="none"
var _g
var _process_ok=true

# terminal state
var term_cd=2.2
var term_step=0
var term_prev_ready=false
var term_prev_ticket=-1
var term_prev_passed=false
var term_prev_flight=""
var term_announced=0

# flight state
var flight_ready=false
var flight_fired={}
var flight_last_clock=-1e9
var flight_suppress=0.0
var flight_wait=0.0
var flight_announced=0
var _cues=[]

func build(owner):
 sound=owner
 if not FileAccess.file_exists("res://audio/pa_catalog.hkd"):
  push_warning("Flight PA catalog missing; subtitles only")
  catalog={}
 else:
  var parsed=JSON.parse_string(FileAccess.get_file_as_string("res://audio/pa_catalog.hkd"))
  if parsed is Dictionary:catalog=parsed
 for i in catalog.get("dest_zh",[]).size():dest_idx_zh[str(catalog["dest_zh"][i])]=i
 for i in catalog.get("dest_en",[]).size():dest_idx_en[str(catalog["dest_en"][i])]=i
 _ensure_bus(BUS_HALL,.59,.63,.132,23.,.091,.17)
 _ensure_bus(BUS_CABIN,.23,.68,.049,8.,.043,.12)
 voice=AudioStreamPlayer.new()
 voice.name="AnnouncementPA"
 voice.volume_db=-6.
 add_child(voice)
 layer=6
 panel=Control.new()
 panel.name="FlightPanel"
 panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
 panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 add_child(panel)
 panel.draw.connect(_draw_panel)
 panel.visible=false
 built=true
 term_cd=2.2

func _ensure_bus(name:String,room:float,damp:float,wet:float,predelay:float,feedback:float,hipass:float):
 var idx=AudioServer.get_bus_index(name)
 if idx<0:
  AudioServer.add_bus()
  idx=AudioServer.bus_count-1
  AudioServer.set_bus_name(idx,name)
  AudioServer.set_bus_send(idx,"Master")
  AudioServer.set_bus_volume_db(idx,0.)
  var rev=AudioEffectReverb.new()
  rev.room_size=room
  rev.damping=damp
  rev.spread=1.
  rev.dry=1.
  rev.wet=wet
  rev.predelay_msec=predelay
  rev.predelay_feedback=feedback
  rev.hipass=hipass
  AudioServer.add_bus_effect(idx,rev)

func shutdown():
 built=false
 _stop_current()
 _stop_voice()
 if panel:panel.visible=false

func _stop_voice():
 if voice!=null:
  voice.stop()
  voice.stream=null

func _stop_current():
 _stop_voice()
 cur={}
 show_t=0.
 show_dur=0.

func stop():
 _stop_current()
 flight_ready=false
 flight_fired.clear()

# --------------------------------------------------------------------------- audio assembly
func _frag(name:String)->PackedByteArray:
 if frag_cache.has(name):return frag_cache[name]
 var b=FileAccess.get_file_as_bytes("res://audio/pa_"+name+".hkd")
 if b.is_empty():
  if not missing.has(name):missing[name]=true
 else:
  frag_cache[name]=b
 return b

func _compose(parts:Array)->AudioStreamWAV:
 var key="|".join(parts)
 if stream_cache.has(key):return stream_cache[key]
 var out=PackedByteArray()
 for tok in parts:
  var t=str(tok)
  if t=="":continue
  if t.begins_with("gap:"):
   var n=int(float(t.substr(4))*RATE)
   var z=PackedByteArray();z.resize(n*2)
   out.append_array(z)
  else:
   out.append_array(_frag(t))
 var w=AudioStreamWAV.new()
 w.format=AudioStreamWAV.FORMAT_16_BITS
 w.mix_rate=RATE
 w.stereo=false
 w.data=out
 if stream_cache.size()>12:stream_cache.clear()
 stream_cache[key]=w
 return w

func _clip_dest(lang:String,text:String)->String:
 if lang=="zh":
  if dest_idx_zh.has(text):return "zh_dest_%03d"%int(dest_idx_zh[text])
 else:
  if dest_idx_en.has(text):return "en_dest_%03d"%int(dest_idx_en[text])
 return ""

func _info(t)->Dictionary:
 var f=t.traveller()
 var no=str(f[1])
 var sp=no.split(" ")
 return {"flight":no,"code":sp[0] if sp.size()>0 else "","digits":sp[1] if sp.size()>1 else "",
  "dest_zh":str(f[2]),"dest_en":str(f[3]),"gate":str(f[4]),"airline":str(f[5])}

func _digits(d:String,lang:String)->Array:
 var out=[]
 for ch in d:
  if ch>="0" and ch<="9":
   out.append(("zh_d%02d" if lang=="zh" else "en_d%02d")%int(ch))
 return out

func _make(id:String,info:Dictionary)->Dictionary:
 if EXTRA_CREW.has(id):
  return {"id":id,"kind":"cabin","speaker":"crew","zh":EXTRA_CREW[id],"en":FIELD_PA[id],"parts":["99_ding","gap:0.04","field_"+id]}
 var digits=str(info.digits)
 var code=str(info.code)
 var dz=str(info.dest_zh)
 var de=str(info.dest_en)
 var gate=str(info.gate)
 var dzh=_digits(digits,"zh")
 var den=_digits(digits,"en")
 var dzc=_clip_dest("zh",dz)
 var dec=_clip_dest("en",de)
 var gzh="zh_gate_"+gate
 var gen="en_gate_"+gate
 var codes:Array=catalog.get("codes",[])
 var codec="en_code_"+code
 var use_code=codes.has(code) and FileAccess.file_exists("res://audio/pa_"+codec+".hkd")
 var cpre=(code+" ") if use_code else ""
 var code_parts=([codec] if use_code else [])
 var zh_parts=[];var en_parts=[];var zh="";var en="";var speaker="terminal";var kind="terminal"
 match id:
  "checkin_call":
   speaker="terminal"
   zh_parts=["zh_to",dzc,"zh_de"]+dzh+["zh_checkin_tail"]
   en_parts=["en_flight"]+code_parts+den+["en_to",dec,"en_checkin_tail"]
   zh="前往%s的%s次航班，现正办理值机手续。请前往离港大堂值机区办理登机手续。"%[dz,digits]
   en="Flight %s%s to %s is now checking in. Please proceed to the departures hall check-in aisles."%[cpre,digits,de]
  "boarding_call":
   speaker="boarding"
   zh_parts=["zh_to",dzc,"zh_de"]+dzh+["zh_boarding_mid",gzh,"zh_boarding_tail"]
   en_parts=["en_flight"]+code_parts+den+["en_to",dec,"en_boarding_mid",gen,"en_boarding_tail"]
   zh="前往%s的%s次航班，现在%s号登机口登机。请各位旅客尽快前往登机口。"%[dz,digits,gate]
   en="Flight %s%s to %s is now boarding at Gate %s. Please proceed to the boarding gate."%[cpre,digits,de,gate]
  "final_call":
   speaker="boarding"
   zh_parts=["zh_to",dzc,"zh_de"]+dzh+["zh_final_mid",gzh]
   en_parts=["en_final_head"]+code_parts+den+["en_to",dec,"en_final_mid",gen]
   zh="前往%s的%s次航班即将截止登机。请尚未登机的旅客尽快前往%s号登机口。"%[dz,digits,gate]
   en="Final call for flight %s%s to %s. Please proceed immediately to Gate %s."%[cpre,digits,de,gate]
  "pass_issued":
   speaker="checkin"
   zh_parts=["zh_pass_head",gzh,"zh_pass_tail"]
   en_parts=["en_pass_head",gen,"en_pass_tail"]
   zh="登机手续已办理完毕。请前往%s号登机口登机。"%gate
   en="Check-in is complete. Please proceed to Gate %s for boarding."%gate
  "welcome_cabin":
   speaker="crew";kind="cabin"
   zh_parts=["zh_welcome_head"]+dzh+["zh_welcome_mid",dzc,"zh_welcome_tail"]
   en_parts=["en_welcome_head"]+code_parts+den+["en_to",dec,"en_welcome_tail"]
   zh="欢迎搭乘%s次航班，本次航班由香港飞往%s。祝您旅途愉快。"%[digits,dz]
   en="Welcome aboard flight %s%s to %s. We wish you a pleasant flight."%[cpre,digits,de]
  _:
   var fx=catalog.get("fixed",{}).get(id,{})
   zh=str(fx.get("zh",""));en=str(fx.get("en",""))
   speaker=str(FIXED_SPEAKER.get(id,"terminal"))
   kind="cabin" if speaker in ["captain","crew"] else "terminal"
   if id=="safety" or id=="thankyou":kind="cabin"
   var chime="chime_cabin" if kind=="cabin" else "chime_terminal"
   var parts=[chime,"gap:0.36","zh_"+id,"gap:0.52","en_"+id]
   return {"id":id,"kind":kind,"speaker":speaker,"zh":zh,"en":en,"parts":parts}
 var clean_zh=[];for p in zh_parts:if str(p)!="":clean_zh.append(p)
 var clean_en=[];for p in en_parts:if str(p)!="":clean_en.append(p)
 var chime0="chime_cabin" if kind=="cabin" else "chime_terminal"
 var parts=[chime0,"gap:0.36"]+clean_zh+["gap:0.52"]+clean_en
 return {"id":id,"kind":kind,"speaker":speaker,"zh":zh,"en":en,"parts":parts}

# Optional local excerpts live outside the PCK. Only known 22.05 kHz mono PCM slots.
func _local_clip(tag:String)->String:
 if not tag in ["99_hk_final_call","99_cn_final_call"]:return tag
 var key="live_"+tag
 if frag_cache.has(key):return key
 var folder=OS.get_executable_path().get_base_dir().path_join("LocalPA")
 if OS.has_feature("editor") and OS.has_environment("HARBOURLIGHT_TEST_PA"):folder=OS.get_environment("HARBOURLIGHT_TEST_PA")
 var path=folder.path_join(tag+".hkd")
 if not FileAccess.file_exists(path):return tag
 var f=FileAccess.open(path,FileAccess.READ)
 if f==null or f.get_length()<11024 or f.get_length()>441000 or f.get_length()%2!=0:return tag
 var data=f.get_buffer(f.get_length())
 if data.size()!=f.get_length():return tag
 frag_cache[key]=data
 return key

# Edited live calls are deliberately independent of route and tail number.
const EXTRA_CREW={
 "exits":"紧急出口上方有标志，过道地板设有指引灯。",
 "service":"乘务员稍后会到座位旁询问您的饮品选择。",
 "collection":"我们将最后一次经过客舱，回收饮料罐和杯子。",
 "stow":"即将着陆，请收好随身行李并系好安全带。"
}
const FIELD_PA={
 "exits":"Look for the signs above emergency exits and the aisle lights that lead to them.",
 "service":"Our crew will be taking your drink orders shortly.",
 "collection":"We will make one last pass through the cabin to collect cups, cans and glasses.",
 "stow":"As we prepare to land, please secure your carry-on items and fasten your seat belt.",
 "landing":"Please stay buckled in your seat until we park at the gate and the seat belt sign goes out.",
 "thankyou":"Before leaving, check the seat pocket, overhead bin and space under your seat for belongings.",
 "takeoff":"Cabin crew, prepare for departure.",
 "safety":"Please remain seated with your seat belt securely fastened whenever the seat belt sign is on.",
 "descent":"We've begun our initial descent. If you haven't already, please do buckle up.",
 "welcome_cabin":"Thank you so much. Enjoy the flight."
}
func playback_parts(ann,info):
 var parts=["99_ding","gap:0.04"]
 if ann.kind=="cabin":
  # Never fall back to a mixed-language playlist, including local CX overrides.
  var id=ann.id
  if FIELD_PA.has(id) and FileAccess.file_exists("res://audio/pa_field_"+id+".hkd"):
   ann.en=FIELD_PA[id]
   if id=="descent":ann.speaker="deck"
   if id=="landing":ann.speaker="crew"
   return parts+["field_"+id]
  for prefix in ["99_en_","en_"]:
   if FileAccess.file_exists("res://audio/pa_"+prefix+id+".hkd"):return parts+[prefix+id]
  return []
 for lang in ["hk","cn","en"]:
  var prefix="99_"+lang+"_"
  var tag=prefix+ann.id
  if not FileAccess.file_exists("res://audio/pa_"+tag+".hkd"):return ann.parts
  # Keep each live call intact. The English section reads the changing flight and gate once.
  var numbered=lang=="en" or not (ann.id in ["boarding_call","final_call"])
  if numbered and ann.id in ["boarding_call","checkin_call","final_call"]:
   parts.append(prefix+"number")
   for d in str(info.digits):
    if d.is_valid_int():parts.append(prefix+"d"+d)
   parts.append("gap:0.19")
  parts.append(_local_clip(tag))
  if numbered and ann.id in ["boarding_call","final_call","pass_issued"]:
   parts.append("gap:0.13")
   parts.append(prefix+"gate")
   for d in str(info.gate):
    if d.is_valid_int():parts.append(prefix+"d"+d)
  if lang!="en":parts.append("gap:0.205")
 return parts

func announce(id:String,info:Dictionary,ctx:String=""):
 _stop_current()
 var ann=_make(id,info)
 ann.parts=playback_parts(ann,info)
 var stream=_compose(ann.parts)
 var dur=0.
 if stream!=null and stream.data.size()>1000 and not muted:
  voice.bus=BUS_HALL if ann.kind=="terminal" else BUS_CABIN
  voice.volume_db=-5.8 if ann.kind=="terminal" else -3.2
  voice.stream=stream
  voice.play()
  dur=stream.get_length()+.28
 else:
  dur=2.8+ann.zh.length()*.23+.5+ann.en.length()*.072
 cur=ann
 cur["ctx"]=ctx
 cur["bus"]=voice.bus
 show_t=0.
 show_dur=maxf(1.4,dur)
 last_played={"id":ann.id,"kind":ann.kind,"zh":ann.zh,"en":ann.en,"dur":show_dur,"msec":Time.get_ticks_msec()}
 play_log.append(last_played)
 if play_log.size()>48:play_log.pop_front()
 play_count+=1

func _finish():
 last_finished=last_played.duplicate()
 last_finished["end_msec"]=Time.get_ticks_msec()
 _stop_current()

func speaking()->bool:
 return (voice!=null and voice.playing and not voice.stream_paused) or (not cur.is_empty() and show_t<show_dur-.05 and not muted)

func toggle_mute()->bool:
 muted=not muted
 if muted:_stop_voice()
 return muted

func debug_play(id:String,t):
 _stop_current()
 announce(id,_info(t),"debug")

# --------------------------------------------------------------------------- scheduler
func tick(g,dt):
 if not built:return
 _g=g
 if g==null:return
 var step=clampf(dt,0.,.125)
 if not cur.is_empty():
  show_t+=step
  if show_t>=show_dur:_finish()
 var flight=false
 if g.has_method("flying_hkg"):flight=g.flying_hkg()
 var interior=null
 if g.explore!=null and int(g.explore.current)==7 and is_instance_valid(g.explore.interior):interior=g.explore.interior
 var terminal=not flight and interior!=null and int(g.explore.ride_id)<0 and interior.has_method("terminal_zone")
 var blocked=(g.panel!="") or bool(g.busy)
 var ctx="flight" if flight else ("terminal" if terminal else "none")
 if ctx!=last_ctx:
  _stop_current()
  _enter_ctx(ctx)
  last_ctx=ctx
 if blocked:
  if not cur.is_empty():_stop_current()
 elif ctx=="flight":
  _tick_flight(g,dt)
 elif ctx=="terminal":
  _tick_terminal(g,interior,dt)
 else:
  if not cur.is_empty():_stop_current()
 var show=(not bool(g.hide_hud)) and (not blocked) and (flight or not cur.is_empty())
 if panel.visible!=show:panel.visible=show
 if show:panel.queue_redraw()

func _enter_ctx(ctx):
 if ctx=="terminal":
  term_cd=2.2;term_step=0;term_prev_ready=false;term_prev_ticket=-1;term_prev_passed=false;term_prev_flight=""
 elif ctx=="flight":
  flight_ready=false;flight_fired.clear();flight_last_clock=-1e9;flight_suppress=0.;flight_wait=0.

func _term_allowed(t)->bool:
 if t==null:return false
 var zone=str(t.terminal_zone())
 if zone=="station" and not t.t2_here():return false
 if zone in ["takeoff","jetway","remote_cabin","remote_door","remote_return","bus_seat","apm"]:return false
 if t.get("stands")!=null and t.stands.cabin!=null:return false
 if t.get("public_hall")!=null and (bool(t.public_hall.riding) or bool(t.public_hall.remote)):return false
 if t.get("apm")!=null and bool(t.apm.active):return false
 return true

func _tick_terminal(g,t,dt):
 if t==null or not _term_allowed(t):
  if not cur.is_empty() and cur.get("ctx","")=="terminal":_stop_current()
  return
 term_cd-=dt
 var info=_info(t)
 var ticket=int(t.ticket)
 var passed=bool(t.passed)
 var arrivals=t.has_method("below") and bool(t.below())
 if not term_prev_ready:
  term_prev_ready=true;term_prev_ticket=ticket;term_prev_passed=passed;term_prev_flight=info.flight
  term_cd=maxf(term_cd,1.9)
 var pending=""
 if not arrivals:
  if term_prev_ticket<0 and ticket>=0:pending="pass_issued"
  elif not term_prev_passed and passed:pending="boarding_call"
  elif term_prev_ticket>=0 and ticket<0:term_step=0
 if info.flight!=term_prev_flight:term_step=0
 term_prev_ticket=ticket;term_prev_passed=passed;term_prev_flight=info.flight
 if not cur.is_empty() and pending=="":return
 if pending!="":
  announce(pending,info,"terminal")
  term_cd=11.5
  term_step=0
  term_announced+=1
  return
 if term_cd>0.:return
 var seq=[]
 if arrivals:seq=["welcome_term","security","security"]
 elif passed:seq=["boarding_call","final_call","security","boarding_call","welcome_term","final_call"]
 elif ticket>=0:seq=["boarding_call","security","welcome_term","boarding_call","final_call"]
 else:seq=["checkin_call","security","checkin_call","welcome_term","checkin_call"]
 var id=seq[term_step%seq.size()]
 term_step+=1
 announce(id,info,"terminal")
 term_cd=maxf(22.,show_dur+10.)
 term_announced+=1

func _build_cues(tr)->Array:
 var take=float(tr.take);var cruise=float(tr.cruise);var ps=float(tr.pass_by)
 var ap=float(tr.approach);var land=float(tr.land);var end=float(tr.end)
 return [
  {"id":"welcome","kind":"welcome_cabin","frm":1.4,"to":9.5},
  {"id":"safety","kind":"safety","frm":15.8,"to":maxf(22.,take-16.)},
  {"id":"exits","kind":"exits","frm":38.,"to":minf(58.,take-49.)},
  {"id":"taxi","kind":"taxi","frm":maxf(22.,take*.40),"to":maxf(28.,take-14.)},
  {"id":"taxi2","kind":"taxi2","frm":maxf(26.,take*.66),"to":maxf(32.,take-20.)},
  {"id":"takeoff","kind":"takeoff","frm":take-6.0*tr.PLAYBACK,"to":take+4.0},
  {"id":"climb","kind":"climb","frm":cruise+1.0,"to":cruise+18.0},
  {"id":"service","kind":"service","frm":cruise+52.,"to":minf(cruise+90.,ps-50.)},
  {"id":"scenic","kind":"scenic","frm":ps-13.0,"to":ps+3.0},
  {"id":"collection","kind":"collection","frm":ap-168.,"to":ap-136.},
  {"id":"stow","kind":"stow","frm":ap-47.,"to":ap-33.},
  {"id":"descent","kind":"descent","frm":ap-99.0,"to":ap-40.0},
  {"id":"landing","kind":"landing","frm":ap+2.4*tr.PLAYBACK,"to":minf(land,ap+18.)},
  {"id":"thankyou","kind":"thankyou","frm":maxf(land-6.,ap+19.),"to":end-1.0},
 ]

func _tick_flight(g,dt):
 var t=g.explore.interior
 if t==null or not t.has_method("terminal_zone"):return
 var tr=t.trip
 if tr==null:return
 if not bool(tr.active):return
 var c=float(tr.clock)
 if not flight_ready:
  flight_ready=true
  flight_fired.clear()
  flight_last_clock=c
  flight_wait=.2
  flight_suppress=0.
  flight_announced=0
  _cues=_build_cues(tr)
 var jump=(c<flight_last_clock-.6) or (c-flight_last_clock>maxf(1.4,dt*tr.time_scale+.35))
 var boosting=bool(tr.get("hold_boost"))
 if jump:
  if not cur.is_empty():_stop_current()
  flight_wait=.18
  # a jump can land inside a different cue window; earlier ones are simply skipped
  flight_suppress=1.5 if boosting else 0.
 flight_last_clock=c
 if not cur.is_empty():return
 flight_wait=maxf(0.,flight_wait-dt)
 if flight_wait>0.:return
 if boosting:return
 var eligible=[]
 for cue in _cues:
  if flight_fired.has(cue.id):continue
  if c>float(cue.to):
   flight_fired[cue.id]=true
   continue
  if c>=float(cue.frm):
   # Leave enough real time for the takeoff call at the faster baseline.
   if cue.id in ["taxi","taxi2"]:
    if tr.take-c<13.*tr.PLAYBACK:continue
    if tr.take>=87. and not flight_fired.has("exits"):continue
   eligible.append(cue)
 if eligible.is_empty():return
 eligible.sort_custom(func(a,b):return float(a.frm)<float(b.frm))
 var pick=eligible.back()
 for r in eligible:
  if r.id!=pick.id:flight_fired[r.id]=true
 flight_fired[pick.id]=true
 announce(pick.kind,_info(t),"cabin")
 flight_wait=1.6
 flight_announced+=1

# --------------------------------------------------------------------------- drawing
func _a(c:Color,alpha:float)->Color:
 return Color(c.r,c.g,c.b,c.a*alpha)

func _is_cjk(s:String)->bool:
 for i in s.length():
  if s.unicode_at(i)>=0x2E80:return true
 return false

func _wrap_once(font,text:String,fs:int,maxw:float)->Array:
 var out=[];var line=""
 if _is_cjk(text):
  for i in text.length():
   var ch=text.substr(i,1)
   if ch=="\n":
    out.append(line);line="";continue
   if ch in "，。、；：！？）》”" and line=="" and not out.is_empty():
    out[out.size()-1]+=ch
    continue
   var test=line+ch
   if font.get_string_size(test,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x>maxw and line!="":
    out.append(line);line=ch
   else:line=test
 else:
  for w in text.split(" "):
   if w=="":continue
   var test=line+(" " if line!="" else "")+w
   if font.get_string_size(test,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x>maxw and line!="":
    out.append(line);line=w
   else:line=test
 if line!="":out.append(line)
 return out

func _layout(font,text:String,base:int,maxw:float,max_lines:int)->Array:
 for f in [1.,.94,.88,.82,.76,.7,.64]:
  var fs=maxi(13,int(round(base*f)))
  var lines=_wrap_once(font,text,fs,maxw)
  if lines.size()<=max_lines:return [lines,fs]
 var fs=maxi(13,int(round(base*.64)))
 return [_wrap_once(font,text,fs,maxw).slice(0,max_lines),fs]

func _draw_panel():
 if not built or panel==null:return
 var w=panel.size.x;var h=panel.size.y
 if w<10. or h<10.:return
 _draw_hud(w,h)
 _draw_subtitle(w,h)

func _draw_hud(w:float,h:float):
 var g=_g
 if g==null or not g.has_method("flying_hkg") or not g.flying_hkg():return
 var t=g.explore.interior
 if t==null:return
 var tr=t.trip
 if tr==null or not bool(tr.active):return
 if tr.seats!=null and tr.seats.plan.active:
  tr.seats.plan.draw(panel,REG,BOLD,tr.seats)
  return
 # Sit below the top-centre notice band (y 41..93) so long notices never collide.
 var x=54.;var y=100.;var cw=minf(620.,w-300.);var ch=156.
 panel.draw_rect(Rect2(x,y,cw,ch),Color("05151de0"))
 panel.draw_rect(Rect2(x,y,4.,ch),GOLD)
 # flight + destination
 var no=str(tr.get("flight_no"));var dz=str(tr.get("dest_cn"));var de=str(tr.get("dest_en"))
 panel.draw_string(BOLD,Vector2(x+24.,y+31.),no+"   ·   "+dz+"  "+de,HORIZONTAL_ALIGNMENT_LEFT,cw-190.,22,PAPER)
 # phase + time scale
 panel.draw_string(BOLD,Vector2(x+24.,y+66.),str(tr.phase),HORIZONTAL_ALIGNMENT_LEFT,cw-180.,28,PAPER)
 var sc=float(tr.get("time_scale"))/tr.PLAYBACK;var hold=bool(tr.get("hold_boost"))
 if sc>1.06:
  var tag=("×%.1f 快进" if hold else "×%.1f 倍速")%sc
  var tw=BOLD.get_string_size(tag,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x
  panel.draw_rect(Rect2(x+cw-24.-tw-20.,y+44.,tw+20.,28.),Color("ffc379"))
  panel.draw_string(BOLD,Vector2(x+cw-24.-tw-10.,y+63.),tag,HORIZONTAL_ALIGNMENT_LEFT,-1,17,INK)
 # speed / altitude / vs
 var gs=float(tr.get("gs"));var agl=float(tr.get("height"));var vs=float(tr.get("vs"))
 var line="地速 %d km/h   ·   离地 %d m"%[roundi(gs*3.6),maxi(0,roundi(agl))]
 if not bool(tr.get("on_ground")):line+="   ·   升降 %+.1f m/s"%vs
 panel.draw_string(REG,Vector2(x+24.,y+93.),line,HORIZONTAL_ALIGNMENT_LEFT,cw-40.,18,ICE)
 # progress
 var total=maxf(1.,float(tr.end));var prog=clampf(float(tr.clock)/total,0.,1.)
 var bx=x+24.;var by=y+108.;var bw=cw-48.
 panel.draw_rect(Rect2(bx,by,bw,4.),Color("2a3c45"))
 panel.draw_rect(Rect2(bx,by,bw*prog,4.),ICE)
 for m in [float(tr.take),float(tr.cruise),float(tr.approach),float(tr.land)]:
  var mx=bx+bw*clampf(m/total,0.,1.)
  panel.draw_rect(Rect2(mx-1.,by-3.,2.,10.),Color("e8f3ee") if m<=float(tr.clock) else Color("6b8387"))
 panel.draw_circle(Vector2(bx+bw*prog,by+2.),4.,GOLD)
 # key hints
 var help="E 客舱   鼠标环视   R 复位   V 视角   T 倍速   空格 跳过   Q 返回   P 静音"
 if tr.seats!=null and tr.seats.seated:
  help=tr.seats.label+"   "+("第三" if tr.seats.third else "第一")+"人称   Tab 座位图   WASD 换座   V 视角   E 机外   R 复位   Q 返回"
 panel.draw_string(REG,Vector2(x+24.,y+138.),help,HORIZONTAL_ALIGNMENT_LEFT,cw-40.,15,MUTED)

func _draw_subtitle(w:float,h:float):
 if cur.is_empty():return
 var elapsed=show_t;var total=maxf(.2,show_dur)
 var alpha=clampf(minf(elapsed/.32,(total-elapsed)/.45),0.,1.)
 if alpha<=.012:return
 var max_total=minf(920.,w-330.)
 var maxw=max_total-68.
 var lz=_layout(BOLD,str(cur.get("zh","")),25,maxw,3)
 var le=_layout(REG,str(cur.get("en","")),19,maxw,3)
 var zl:Array=lz[0];var el:Array=le[0]
 var zs=int(lz[1]);var es=int(le[1])
 if zl.is_empty() and el.is_empty():return
 var zw=0.
 for l in zl:zw=maxf(zw,BOLD.get_string_size(l,HORIZONTAL_ALIGNMENT_LEFT,-1,zs).x)
 var ew=0.
 for l in el:ew=maxf(ew,REG.get_string_size(l,HORIZONTAL_ALIGNMENT_LEFT,-1,es).x)
 var pw=clampf(maxf(zw,ew)+68.,560.,max_total)
 var zlh=float(zs)+10.;var elh=float(es)+8.
 var ph=16.+26.+zl.size()*zlh+(8. if el.size()>0 else 0.)+el.size()*elh+16.
 var x=roundf(w*.5-pw*.5);var y=roundf(h-190.-ph)
 if _g.flying_hkg():
  var seats=_g.explore.interior.trip.seats
  if seats!=null and seats.plan.active:y=h-ph-20.
 # soft backing + accent
 panel.draw_rect(Rect2(x,y,pw,ph),Color(5./255.,21./255.,29./255.,.91*alpha))
 panel.draw_rect(Rect2(x,y,4.,ph),Color(GOLD.r,GOLD.g,GOLD.b,alpha))
 panel.draw_rect(Rect2(x+4.,y,pw-4.,1.),Color(ICE.r,ICE.g,ICE.b,.20*alpha))
 var sp:Array=SPEAKERS.get(str(cur.get("speaker","terminal")),SPEAKERS["terminal"])
 var label=sp[0]+"   ·   "+sp[1]
 panel.draw_string(BOLD,Vector2(x+30.,y+31.),label,HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color(ICE.r,ICE.g,ICE.b,alpha))
 # animated PA level bars (subtle, right aligned on the speaker row)
 var speaking_now=(voice!=null and voice.playing)
 var bars=4
 for i in bars:
  var bh=4.
  if speaking_now:bh=5.+9.*absf(sin(Time.get_ticks_msec()*.0062+float(i)*1.27))
  panel.draw_rect(Rect2(x+pw-24.-(bars-i)*8.,y+25.-bh*.5,4.,bh),Color(GOLD.r,GOLD.g,GOLD.b,.82*alpha))
 if muted:
  panel.draw_string(REG,Vector2(x+pw-106.,y+31.),"广播静音",HORIZONTAL_ALIGNMENT_RIGHT,-1,14,Color(MUTED.r,MUTED.g,MUTED.b,alpha))
 var yy=y+16.+26.+float(zs)+2.
 for l in zl:
  panel.draw_string(BOLD,Vector2(x+30.,yy),l,HORIZONTAL_ALIGNMENT_LEFT,-1,zs,Color(PAPER.r,PAPER.g,PAPER.b,alpha))
  yy+=zlh
 if el.size()>0:
  yy+=6.
  for l in el:
   panel.draw_string(REG,Vector2(x+30.,yy),l,HORIZONTAL_ALIGNMENT_LEFT,-1,es,Color(0.80,0.90,0.91,alpha))
   yy+=elh

# --------------------------------------------------------------------------- QA helpers
func validate_catalog(rows:Array)->Dictionary:
 # Build every dynamic + every fixed announcement for the supplied schedule rows and
 # report tokens whose audio fragment is missing. Also returns the script text so the
 # caller can assert announcements are bilingual and non-empty.
 var out={"checked":0,"missing":{},"empty":[],"fixed_missing":[],"samples":{}}
 var ids=["checkin_call","boarding_call","final_call","pass_issued","welcome_cabin"]
 for id in ids:
  for row in rows:
   var info={"flight":str(row[1]),"code":str(row[1]).split(" ")[0],"digits":str(row[1]).split(" ")[1] if str(row[1]).split(" ").size()>1 else "","dest_zh":str(row[2]),"dest_en":str(row[3]),"gate":str(row[4]),"airline":str(row[5])}
   var ann=_make(id,info)
   out.checked+=1
   if str(ann.zh)=="" or str(ann.en)=="":out.empty.append(id+":"+info.flight)
   for tok in ann.parts:
    var t=str(tok)
    if t=="" or t.begins_with("gap:"):continue
    if _frag(t).is_empty():
     if not out.missing.has(t):out.missing[t]=0
     out.missing[t]+=1
 for key in catalog.get("fixed",{}):
  var ann=_make(key,{"flight":"ZH 9096","code":"ZH","digits":"9096","dest_zh":"無錫","dest_en":"Wuxi","gate":"24","airline":"Shenzhen Airlines"})
  out.checked+=1
  if str(ann.zh)=="" or str(ann.en)=="":
   out.empty.append(key)
   out.fixed_missing.append(key)
  for tok in ann.parts:
   var t=str(tok)
   if t=="" or t.begins_with("gap:"):continue
   if _frag(t).is_empty():
    if not out.missing.has(t):out.missing[t]=0
    out.missing[t]+=1
 for id in ["boarding_call","final_call","checkin_call","pass_issued","welcome_cabin","safety","landing"]:
  out.samples[id]=_make(id,{"flight":"ZH 9096","code":"ZH","digits":"9096","dest_zh":"無錫","dest_en":"Wuxi","gate":"24","airline":"Shenzhen Airlines"})
 return out

func debug_state()->Dictionary:
 return {"ctx":last_ctx,"cur":cur,"show_t":show_t,"show_dur":show_dur,"muted":muted,"plays":play_count,
  "last":last_played,"flight_announced":flight_announced,"term_announced":term_announced,"missing":missing.keys(),"cues":_cues}

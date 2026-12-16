extends RefCounted
const NAMES=["雅致大床房","豪华双床房","维港行政套房"]
const ENGLISH=["DELUXE KING","PREMIER TWIN","HARBOUR SUITE"]
const PLAN=["特大床    ·    阅读角","两张单人床    ·    会客区","独立起居室    ·    景观浴缸"]
const AXES=[-8.1,-.91,8.1]
var reservations={}
var selected=0
var address=""
var floor_open=false
var available=false
var rested=0
func arrive(e):
 floor_open=false
 available=e.current==2 or e.suites.name_key=="hotelcourt" or (e.current==1 and ("酒店" in e.room_name or "賓館" in e.room_name or "旅館" in e.room_name))
 address=str(e.suites.tag) if e.suites.tag>0 else e.room_name
 selected=maxi(0,booked())
func booked():return reservations.get(address,-1)
func front(e):
 selected=maxi(0,booked())
 e.g.open_panel("reception")
func apply(e,i):
 var g=e.g
 if i==5:
  g.close_panel()
  return
 if i==4:
  reservations.erase(address)
  g.close_panel()
  g.sound.cue("chime")
  g.notice("退房完成    欢迎再次入住")
  return
 if i<3:
  selected=i
  reservations[address]=i
 g.close_panel()
 g.sound.cue("chime")
 move(e,true)
func move(e,up):
 var g=e.g
 floor_open=up
 e.make_room(e.current)
 g.motion=Vector3.ZERO
 g.grounded=true
 g.fall=.0
 g.jump_buffer=.0
 if is_instance_valid(e.interior):e.interior.position_player()
 elif e.suites.active():e.suites.position(e)
 else:
  g.player.position=e.ORIGIN+Vector3(.0,.061,4.34)
  g.yaw=.0
  g.pitch=-.071
 g.player.reset_physics_interpolation()
 g.camera_reset=true
 g.fade_in(.53)
 g.notice(("12F    "+("房卡  120"+str(booked()+1)+"    "+NAMES[booked()] if booked()>=0 else "客房参观")+"    靠近房门自动开门") if up else "酒店大堂    F 入住 / 退房",3.4)
func key(e,k):
 match k:
  KEY_ESCAPE,KEY_BACKSPACE:apply(e,5)
  KEY_1,KEY_2,KEY_3:apply(e,k-KEY_1)
  KEY_UP,KEY_LEFT,KEY_W,KEY_A:selected=posmod(selected-1,3)
  KEY_DOWN,KEY_RIGHT,KEY_S,KEY_D:selected=posmod(selected+1,3)
  KEY_ENTER,KEY_KP_ENTER,KEY_F:apply(e,selected)
  KEY_V:apply(e,3)
  KEY_X:
   if booked()>=0:apply(e,4)
func draw(e,u):
 var gold=Color("e9c286")
 var light=Color("fff6dd")
 var mute=Color("a7bfba")
 var s=minf(u.w/1210.,u.h/792.)
 var off=Vector2(u.w-1110.*s,u.h-682.*s)*.5
 u.fill(.0,.0,u.w,u.h,Color("07171899"))
 u.draw_set_transform(off,.0,Vector2.ONE*s)
 u.fill(0,0,1110,682,Color("0a2529f9"))
 u.fill(0,0,1110,4,gold)
 u.txt("G U E S T   S E R V I C E S      /      H O N G   K O N G",52,54,17,gold,u.BOLD)
 u.txt(e.room_name.get_slice(" · ",0)+"    /    入住登记",52,112,35,light,u.BOLD,0,808.)
 u.txt("返回    Esc",947,61,20,mute,u.BOLD)
 u.track(Rect2(off+Vector2(928,32)*s,Vector2(145,60)*s),5,"reception")
 u.txt("持有房卡   120"+str(booked()+1) if booked()>=0 else "本次住宿免费    ·    也可以先上楼参观",52,170,21,mute,u.BOLD)
 for i in 3:
  var x=51.+i*340.
  var on=selected==i or u.hover==i
  var ink=Color("123138") if on else light
  u.fill(x,216,325,264,Color("efd7ac") if on else Color("173a3e"))
  u.txt("12"+["01","02","03"][i],x+23,263,34,ink if on else gold,u.BOLD)
  u.txt(ENGLISH[i],x+23,308,16,ink,u.BOLD)
  u.txt(NAMES[i],x+23,356,27,ink,u.BOLD)
  u.txt(PLAN[i],x+23,395,18,ink if on else mute,u.BOLD)
  u.txt("进入客房层  →" if booked()==i else "换房  →" if booked()>=0 else "入住  →",x+23,448,20,ink if on else gold,u.BOLD)
  u.track(Rect2(off+Vector2(x,216)*s,Vector2(325,264)*s),i,"reception")
 for i in (2 if booked()>=0 else 1):
  var x=54.+i*324.
  u.track(Rect2(off+Vector2(x,518)*s,Vector2(297,64)*s),i+3,"reception")
  u.frame(x,518,297,64,gold if u.hover==i+3 else mute,1.5)
  u.txt("V    参观客房层" if i==0 else "X    办理退房",x+148.,551,21,light,u.BOLD,1)
 u.txt("←  →    选择房型          Enter    确认          1 – 3    快速选择",52,632,20,mute,u.BOLD)
 u.draw_set_transform(Vector2.ZERO,.0,Vector2.ONE)

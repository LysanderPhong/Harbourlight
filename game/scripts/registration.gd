extends RefCounted
const NAMES=["雅致大床房","豪华双床房","维港行政套房"]
const ENGLISH=["DELUXE KING","PREMIER TWIN","HARBOUR SUITE"]
const PLAN=["特大床    ·    阅读角","两张单人床    ·    会客区","独立起居室    ·    景观浴缸"]
const AXES=[-8.1,-.91,8.1]
var reservations={}
var room_floors={}
var floor_number=12
var top_floor=12
var landmark=false
var tower_height=46.
var building_id=0
var selected=0
var address=""
var floor_open=false
var available=false
var rested=0
func arrive(e):
 floor_open=false
 available=e.current==2 or e.suites.name_key=="hotelcourt"
 if not available:return
 building_id=int(e.suites.tag)
 if building_id<=0 and e.building_data.size()>5:building_id=int(e.building_data[5])
 address=str(building_id) if building_id>0 else e.room_name
 landmark=building_id in [120833435,152073879] or e.suites.name_key=="hotelcourt"
 # The map stores roof elevation. Estimate usable storeys above the lobby
 # from the local grade, leaving clearance for the full-height glazing.
 tower_height=46.
 if e.building_data.size()>2:
  var row=e.building_data
  tower_height=maxf(0.,float(row[2])-e.city.ground(row[0],row[1]))
 top_floor=12 if landmark else clampi(1+floori((tower_height-8.51)/3.48),1,99)
 floor_number=clampi(room_floors.get(address,mini(12,top_floor)),1,top_floor)
 selected=maxi(0,booked())
func view_height():
 return 39.54 if landmark else clampf(4.14+(floor_number-1)*3.48,.0,maxf(0.,tower_height-4.37))
func booked():return reservations.get(address,-1)
func room_number(i):return floor_number*100+1+i
func owns(i):return booked()==i and room_floors.get(address,floor_number)==floor_number
func reserve(i):
 reservations[address]=i
 room_floors[address]=floor_number
func change_floor(delta):
 if not landmark:floor_number=clampi(floor_number+delta,1,top_floor)
func layout():
 if landmark:return -1
 var key=building_id if building_id>0 else address.hash()
 return posmod((key^(key>>7))+floor_number,4)
func front(e):
 if booked()>=0:floor_number=room_floors.get(address,floor_number)
 selected=maxi(0,booked())
 e.g.open_panel("reception")
func apply(e,i):
 var g=e.g
 if i in [6,7]:
  change_floor(-1 if i==6 else 1)
  return
 if i==5:
  g.close_panel()
  return
 if i==4:
  reservations.erase(address)
  room_floors.erase(address)
  g.close_panel()
  g.sound.cue("chime")
  g.notice("退房完成    欢迎再次入住")
  return
 if i<3:
  selected=i
  reserve(i)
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
 g.notice((str(floor_number)+"F    "+("房卡  "+str(room_number(booked()))+"    "+NAMES[booked()] if owns(booked()) and booked()>=0 else "客房参观")+"    靠近房门自动开门") if up else "酒店大堂    F 入住 / 退房",3.4)
func key(e,k):
 match k:
  KEY_ESCAPE,KEY_BACKSPACE:apply(e,5)
  KEY_1,KEY_2,KEY_3:apply(e,k-KEY_1)
  KEY_UP,KEY_LEFT,KEY_W,KEY_A:selected=posmod(selected-1,3)
  KEY_DOWN,KEY_RIGHT,KEY_S,KEY_D:selected=posmod(selected+1,3)
  KEY_ENTER,KEY_KP_ENTER,KEY_F:apply(e,selected)
  KEY_PAGEUP,KEY_BRACKETRIGHT:change_floor(1)
  KEY_PAGEDOWN,KEY_BRACKETLEFT:change_floor(-1)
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
 u.txt("持有房卡   "+str(room_floors.get(address,floor_number)*100+booked()+1) if booked()>=0 else "本次住宿免费    ·    也可以先上楼参观",52,170,21,mute,u.BOLD)
 for i in 3:
  var x=51.+i*340.
  var on=selected==i or u.hover==i
  var ink=Color("123138") if on else light
  u.fill(x,216,325,264,Color("efd7ac") if on else Color("173a3e"))
  u.txt(str(room_number(i)),x+23,263,34,ink if on else gold,u.BOLD)
  u.txt(ENGLISH[i],x+23,308,16,ink,u.BOLD)
  u.txt(NAMES[i],x+23,356,27,ink,u.BOLD)
  u.txt(PLAN[i],x+23,395,18,ink if on else mute,u.BOLD)
  u.txt("进入客房层  →" if owns(i) else "换房  →" if booked()>=0 else "入住  →",x+23,448,20,ink if on else gold,u.BOLD)
  u.track(Rect2(off+Vector2(x,216)*s,Vector2(325,264)*s),i,"reception")
 for i in (2 if booked()>=0 else 1):
  var x=54.+i*324.
  u.track(Rect2(off+Vector2(x,518)*s,Vector2(297,64)*s),i+3,"reception")
  u.frame(x,518,297,64,gold if u.hover==i+3 else mute,1.5)
  u.txt("V    参观客房层" if i==0 else "X    办理退房",x+148.,551,21,light,u.BOLD,1)
 if not landmark:
  var name0=["藝廊","環廊","茶邸","書廊"][layout()]
  u.txt("%s    %d / %d F"%[name0,floor_number,top_floor],875,557,22,light,u.BOLD,1)
  if top_floor>1:
   for side in 2:
    var x=706.+side*287.
    var n=6+side
    u.frame(x,518,52,64,gold if u.hover==n else mute,1.)
    u.txt("−" if side==0 else "+",x+26.,555,30,light,u.BOLD,1)
    u.track(Rect2(off+Vector2(x,518)*s,Vector2(52,64)*s),n,"reception")
   u.txt("PgUp / PgDn   切换楼层",877,632,18,gold,u.BOLD,1)
 u.txt("←  →    选择房型          Enter    确认          1 – 3    快速选择",52,632,20,mute,u.BOLD)
 u.draw_set_transform(Vector2.ZERO,.0,Vector2.ONE)

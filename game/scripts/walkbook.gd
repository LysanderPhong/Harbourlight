extends RefCounted
const Edition=preload("res://scripts/edition.gd")
const Shotfile=preload("res://scripts/shotfile.gd")
const TITLES=["海风与落日","云端办公室","午后客房","光的中庭","出发之前","下一班远行"]
const PLACES=["Victoria Harbour","Two IFC","The Peninsula","K11 MUSEA","West Kowloon","HKIA Terminal 1"]
const NAMES=["维多利亚港","国际金融中心二期","半岛酒店","K11 人文购物艺术馆","香港西九龙站","香港国际机场 T1"]
const TASKS=[
 "在中环海滨或星光大道，面朝维港按 F12。也可以按 F2 选海旁机位。",
 "进大堂按 F 叫梯，进入轿厢按 E 选楼层。到办公层或天台按 F12。",
 "在大堂按 F 选房，走进一间客房按 F12。窗边茶几可以摆下午茶。",
 "进入商场，在中庭或上层回廊按 F12。试试把天井和球体一起拍下。",
 "从正门进入离港大堂，在换乘或候车前按 F12，留意屋顶的曲线。",
 "从 B 门走进 T1，在值机大厅或登机口按 F12。玻璃外有停靠的客机。"]
const IDS=[0,25589595,120833435,1044263638,623740603,772085062]
var selected=0
var following=-1
var files=["","","","","",""]
var photos=[null,null,null,null,null,null]
var status=""
var last_print=""
var working=false
var worker=Thread.new()
var offset=Vector2.ZERO
var scale_ui=1.

var history=[[],[],[],[],[],[]]
var cover={}
var pinned=Vector2.INF

func directory(g)->String:
 if g.test_run:return ProjectSettings.globalize_path("user://TestPhotos")
 return ProjectSettings.globalize_path("user://Photos")

func cancel(g):
 following=-1
 if pinned!=Vector2.INF and g.point_way==pinned:
  g.point_way=Vector2.INF
  g.atlas.set_point(Vector2.ZERO,g.point_way)
 pinned=Vector2.INF

func remember(g,i:int):
 var prior=directory(g).path_join("covers.json")
 if FileAccess.file_exists(prior):
  var old=JSON.parse_string(FileAccess.get_file_as_string(prior))
  if old is Dictionary:cover.merge(old)
 cover[str(i)]=files[i].get_file()
 var out=FileAccess.open(directory(g).path_join("covers.json"),FileAccess.WRITE)
 if not out:return false
 out.store_string(JSON.stringify(cover))
 out.flush()
 return out.get_error()==OK

func here(g)->int:
 if not g.started or not g.title_preview.is_empty():return -1
 var e=g.explore
 if e.ride_id==4 and e.suites.tag==IDS[1]:return 1
 if e.ride_id>=0:return -1
 if e.current<0:
  if g.locations.active():return 0 if g.locations.index in [0,1,7] else -1
  var p=Vector2(g.player.position.x,g.player.position.z)
  for i in [0,5]:
   var row=g.arrival[i]
   if p.distance_to(Vector2(row[2],row[3]))<=95.:return 0
  return -1
 if e.suites.tag==IDS[1] and e.suites.upper_floor:return 1
 if e.suites.tag in [IDS[2],152073879] and e.hotel.floor_open and is_instance_valid(e.interior) and e.interior.has_method("room_id") and e.interior.room_id()>=0:return 2
 if e.suites.tag==IDS[3] and not e.exhibit:return 3
 if e.suites.tag==IDS[4] and e.wek_zone=="hall":return 4
 if e.current==7 and is_instance_valid(e.interior) and e.interior.has_method("terminal_zone") and e.interior.terminal_zone() not in ["station","bridge","apm"]:return 5
 return -1

# Keep the block of pixels and the matching pose together. No scene-tree access on this thread.
static func write_image(folder:String,prefix:String,img:Image,pose:Dictionary)->Array:
 if not img or img.is_empty() or DirAccess.make_dir_recursive_absolute(folder)!=OK:return []
 var base=folder.path_join(prefix+Time.get_datetime_string_from_system().replace(":","-"))
 var name=base+"-000"
 var i=0
 while FileAccess.file_exists(name+".png") or FileAccess.file_exists(name+".hkshot"):
  i+=1
  name=base+"-%03d"%i
 var path=name+".png"
 if img.save_png(path)!=OK:return []
 var paired=name+".hkshot"
 return [path,paired if not pose.is_empty() and Shotfile.store(pose,paired) else ""]

func run_job(g,job:Callable):
 if worker.start(job)!=OK:return job.call()
 while worker.is_alive():await g.get_tree().process_frame
 if worker.is_started():return worker.wait_to_finish()
 return []

func finish_writes():
 if worker.is_started():worker.wait_to_finish()

func save_image(g,image:Image,slot:int,pose:Dictionary)->Array:
 var folder=directory(g)
 var prefix="HK-CW%d-"%(slot+1) if slot>=0 else "HK-"
 if pose.is_empty():
  folder=folder.path_join("Prints")
  prefix="Postcard-%d-"%(slot+1) if slot>=0 else "Collection-"
 var result=await run_job(g,write_image.bind(folder,prefix,image,pose))
 if not result.is_empty() and slot>=0 and not pose.is_empty():
  files[slot]=result[0]
  photos[slot]=null
  remember(g,slot)
  if following==slot:cancel(g)
 return result

static func read_image(path:String,small:bool):
 if not FileAccess.file_exists(path):return null
 var bytes=FileAccess.get_file_as_bytes(path)
 var img=Image.new()
 if bytes.is_empty() or img.load_png_from_buffer(bytes)!=OK:return null
 var ratio=maxf(img.get_width()/1200.,img.get_height()/880.)
 if small and ratio>1.:img.resize(maxi(1,roundi(img.get_width()/ratio)),maxi(1,roundi(img.get_height()/ratio)),Image.INTERPOLATE_BILINEAR)
 return img

static func read_shots(folder:String,known:Array)->Array:
 var output=[]
 var records=[[],[],[],[],[],[]]
 var names=DirAccess.get_files_at(folder) if DirAccess.dir_exists_absolute(folder) else PackedStringArray()
 names.sort()
 names.reverse()
 var pref=folder.path_join("covers.json")
 var choice=JSON.parse_string(FileAccess.get_file_as_string(pref)) if FileAccess.file_exists(pref) else {}
 if not choice is Dictionary:choice={}
 for file in names:
  if not file.begins_with("HK-CW") or not file.ends_with(".png") or file.substr(6,1)!="-":continue
  var i=int(file.substr(5,1))-1
  if i>=0 and i<6:records[i].append(folder.path_join(file))
 for i in 6:
  var ordered=records[i].duplicate()
  # Only promote entries enumerated in this folder. Never load a path from the JSON file.
  for path in records[i]:
   if path.get_file()==choice.get(str(i),""):
    ordered.erase(path)
    ordered.push_front(path)
    break
  for path in ordered:
   var img=null
   if known[i]!=path:
    img=read_image(path,true)
    if not img:
     records[i].erase(path)
     continue
   output.append([i,path,img])
   break
 return [records,output]

func change_cover(g,step:int):
 var i=selected
 var records=history[i]
 if records.size()<2:
  status="在同一地点再拍一张，就可以左右切换封面"
  return
 working=true
 var idx=records.find(files[i])
 for k in range(1,records.size()):
  var path=records[posmod(idx+k*step,records.size())]
  var image=await run_job(g,read_image.bind(path,true))
  if g.busy:return
  if not image:continue
  files[i]=path
  photos[i]=ImageTexture.create_from_image(image)
  status="已更换影集照片   ·   原片全部保留" if remember(g,i) else "已切换，无法保存封面选择"
  working=false
  return
 status="其他原片无法读取"
 working=false

func open(g):
 if working:return
 g.open_panel("walkbook")
 working=true
 status="正在整理照片…"
 var known=files.duplicate()
 for i in 6:
  if not photos[i]:known[i]=""
 var results=await run_job(g,read_shots.bind(directory(g),known))
 working=false
 if g.busy:return
 files.fill("")
 history=results[0]
 cover.clear()
 for row in results[1]:
  cover[str(row[0])]=row[1].get_file()
  files[row[0]]=row[1]
  if row[2]:photos[row[0]]=ImageTexture.create_from_image(row[2])
 for i in 6:
  if files[i]=="":photos[i]=null
 status="六张照片已集齐，按 X 导出整本影集" if complete() else ""

func complete()->bool:return not photos.has(null)

func publish(g,single:bool):
 if working:return
 if (single and not photos[selected]) or (not single and not complete()):
  status="先在这个地点按 F12 拍照" if single else "再拍 %d 个地点就能导出整本影集"%photos.count(null)
  return
 if DisplayServer.get_name()=="headless":return
 working=true
 status="正在冲印…"
 var textures=photos.duplicate()
 var index=selected
 if single:
  var image=await run_job(g,read_image.bind(files[index],false))
  if g.busy:return
  if not image or image.is_empty():
   working=false
   status="原片读取失败，重新打开影集后再试"
   return
  textures[index]=ImageTexture.create_from_image(image)
 var vp=SubViewport.new()
 vp.size=Vector2i(1920,1080)
 vp.disable_3d=true
 vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 g.add_child(vp)
 var page=Edition.new()
 vp.add_child(page)
 page.size=Vector2(1920,1080)
 page.configure(textures,TITLES,PLACES,index,single)
 await RenderingServer.frame_post_draw
 await RenderingServer.frame_post_draw
 if g.busy:return
 var result_image=vp.get_texture().get_image()
 vp.queue_free()
 var done=await save_image(g,result_image,index if single else -1,{})
 working=false
 if g.busy:return
 if done.is_empty():
  status="导出失败，请检查磁盘和写入权限"
  return
 last_print=done[0]
 status=("明信片" if single else "六图影集")+"已存入 Prints   ·   按 D 查看"
 g.sound.cue("ticket")

func stop_index(g)->int:
 var stations=g.explore.suites.promenade
 for i in stations.size():
  if int(stations[i][1])==IDS[selected]:return i
 return -1

func target(g)->Vector2:
 var i=stop_index(g)
 if selected==0 or i<0:return Vector2(g.arrival[0][2],g.arrival[0][3])
 var row=g.explore.suites.promenade[i]
 return Vector2(row[4],row[5])

func route(g,travel:bool):
 if following==selected and not travel:
  cancel(g)
  g.close_panel()
  return
 if g.free_cam or g.locations.active() or g.arcade.practice or g.explore.current>=0 or g.explore.ride_id>=0 or (travel and (g.cars.driving or not g.grounded)):
  status="请先回到街上步行，再选择路线或前往入口"
  return
 if selected!=0 and stop_index(g)<0:
  status="未能找到入口"
  return
 following=selected
 pinned=Vector2.INF if travel else target(g)
 if travel:
  if selected==0:g.visit(0)
  else:g.explore.suites.arrive(g,stop_index(g))
 else:
  g.point_way=target(g)
  g.atlas.set_point(Vector2(g.player.position.x,g.player.position.z),g.point_way,true)
  g.close_panel()
  g.notice("已标记   "+NAMES[selected]+"   ·   M 查看地图")

func key(g,k):
 match k:
  KEY_O,KEY_ESCAPE:click(g,711)
  KEY_UP,KEY_W:click(g,700+posmod(selected-1,6))
  KEY_DOWN,KEY_S:click(g,700+(selected+1)%6)
  KEY_ENTER,KEY_KP_ENTER:click(g,706)
  KEY_TAB:click(g,707)
  KEY_F:click(g,708)
  KEY_X,KEY_PAGEDOWN:click(g,709)
  KEY_LEFT:click(g,712)
  KEY_RIGHT:click(g,713)
  KEY_D:click(g,710)

func click(g,n:int):
 if working:return
 match n:
  706:route(g,false)
  707:route(g,true)
  708:publish(g,true)
  709:publish(g,false)
  710:
   var folder=directory(g)
   if DirAccess.make_dir_recursive_absolute(folder)!=OK or OS.shell_open(folder)!=OK:status="无法打开照片文件夹"
  711:g.close_panel()
  712,713:change_cover(g,-1 if n==712 else 1)
  _:
   if n<700 or n>705:return
   selected=n-700
   status=""
   g.sound.cue("click",-8.)

func track_hint(u):
 var g=u.g
 if following<0 or g.free_cam or g.msg_time>0. or g.explore.ride_id>=0 or g.arcade.practice or g.cars.driving:return
 var ready=here(g)==following
 var text="F12   拍摄  ·  "+TITLES[following] if ready else "O    "+NAMES[following]+"   /   "+TITLES[following]
 u.fill(44,41,330,42,Color("071817dc"))
 u.txt(text,60,62,18,u.GOLD if ready else u.PAPER,u.BOLD,0,301.)

func hit(u,r:Rect2,id:int):
 u.track(Rect2(offset+r.position*scale_ui,r.size*scale_ui),id,"walkbook")

func draw(u):
 var g=u.g
 scale_ui=minf(u.w/1600.,u.h/900.)
 offset=(u.size-Vector2(1600,900)*scale_ui)*.5
 var paper=Color("f5f1e8")
 var ink=Color("162f2e")
 var subtle=Color("5e6e65")
 var red=Color("ba4f3c")
 u.fill(0,0,u.w,u.h,Color("081919ed"))
 u.draw_set_transform(offset,0.,Vector2.ONE*scale_ui)
 u.fill(54,42,1492,816,paper)
 u.txt("暮港",101,107,54,ink,u.BOLD)
 u.fill(222,84,12,12,red)
 u.txt("城市影集",254,109,30,ink,u.BOLD)
 u.txt("H O N G   K O N G     /     P H O T O   W A L K",509,109,16,subtle,u.BOLD)
 u.txt("%02d  /  06"%(6-photos.count(null)),1314,108,26,red,u.BOLD,2)
 u.txt("Esc   返回",1499,107,21,red if u.hover==711 else ink,u.BOLD,2)
 hit(u,Rect2(1370,72,140,66),711)
 u.fill(101,158,1398,2,ink)
 for i in 6:
  var y=184+i*89
  var focus=i==selected
  if focus or u.hover==700+i:u.fill(101,y,430,86,ink if focus else Color("e1e4d9"))
  var color=paper if focus else ink
  u.txt("%02d"%(i+1),123,y+43,19,u.GOLD if focus else red,u.BOLD)
  u.txt(TITLES[i],185,y+29,25,color,u.BOLD)
  u.txt(PLACES[i],185,y+60,17,u.ICE if focus else subtle,u.REG)
  if photos[i]:u.txt("已收录",508,y+43,17,color,u.BOLD,2)
  elif following==i:u.txt("跟踪中",508,y+43,17,color,u.BOLD,2)
  u.fill(101,y+87,430,1,Color("c5ccc1"))
  hit(u,Rect2(101,y,430,86),700+i)
 var area=Rect2(579,184,920,433)
 var tex=photos[selected]
 if tex:
  var size=tex.get_size()
  var crop=area.size/maxf(area.size.x/size.x,area.size.y/size.y)
  u.draw_texture_rect_region(tex,area,Rect2((size-crop)*.5,crop))
  var records=history[selected]
  if records.size()>1:
   u.fill(1305,554,173,44,Color("081919ed"))
   u.txt("%02d / %02d"%[1+records.find(files[selected]),records.size()],1392,576,17,paper,u.BOLD,1,80.)
   for j in 2:
    u.txt("←" if j==0 else "→",1330+j*124,575,24,u.GOLD if u.hover==712+j else paper,u.BOLD,1)
    hit(u,Rect2(1305+j*124,554,49,44),712+j)
 else:
  g.atlas.draw_land(u,area,target(g),1.54)
  var pos=area.get_center()
  u.cx(pos.x,pos.y,19.,paper)
  u.cx(pos.x,pos.y,14.,red)
  u.cx(pos.x,pos.y,5.,paper)
  u.fill(pos.x-104,pos.y-80,208,47,ink)
  u.txt(NAMES[selected],pos.x,pos.y-57,19,paper,u.BOLD,1,194.)
 u.txt(NAMES[selected],579,657,26,ink,u.BOLD)
 u.txt("F12   "+("重拍     ← →   挑选照片" if tex else "到达后拍摄"),1499,657,19,red,u.BOLD,2)
 u.txt(TASKS[selected],579,698,21,subtle,u.REG,0,920.)
 u.fill(101,741,1398,1,ink)
 var commands=["Enter    "+("取消跟踪" if following==selected else "标记路线"),"Tab    前往入口","F    导出明信片","X    导出影集","D    照片文件夹"]
 for j in 5:
  var x=101+j*282
  var hot=u.hover==706+j or (j==3 and complete()) or (j==2 and tex and not complete())
  u.fill(x,762,270,52,red if hot else Color("e1e5dc"))
  u.txt(commands[j],x+135,788,21,paper if hot else ink,u.BOLD,1)
  hit(u,Rect2(x,762,270,52),706+j)
 u.txt(status if status!="" else "↑ ↓   选题     ·     在街上步行时可前往入口，进楼后自由取景",101,835,17,red if status!="" else subtle,u.BOLD)
 u.draw_set_transform(Vector2.ZERO,0.,Vector2.ONE)

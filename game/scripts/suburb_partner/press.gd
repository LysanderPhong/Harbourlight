extends RefCounted
# Three local desks commission different two-stop features. Only a verified
# issue id and its next step survive a move or a save. We never capture pixels.
const DESKS={"MOK":"旺角","TST":"尖沙咀","CEN":"中环"}
const NAMES={"TAP":"大埔墟","TUM":"屯门","LHP":"康城","SUN":"欣澳","TKO":"将军澳","TAW":"大围","FAN":"粉岭"}
# Desk, title, picture subject, interview counter, tasting side, printed lead.
const PAGES=[
 ["MOK","花市第一班車","TAP","FAN",0,"花農收檔，果欄剛剛開市。"],
 ["MOK","一籃春色","FAN","TAP",1,"熟客把雛菊夾進果籃。"],
 ["TST","海風寄來的信","LHP","TUM",1,"夜班麵包師收到了海岸明信片。"],
 ["TST","麵包與書","TUM","LHP",0,"麵包袋的背面，也能寫日記。"],
 ["CEN","末班船的茶客","SUN","TAW",0,"渡輪靠岸，茶還留着半盞。"],
 ["CEN","蒸籠旁的冰室","TKO","SUN",1,"包點出爐，冰室送來凍檸茶。"],
 ["CEN","趁熱食","TAW","TKO",0,"街坊趕在開戲前分吃叉燒包。"]
]
const TAG="dispatch"
const STAMP="edition_"
var random=RandomNumberGenerator.new()
var offer=-1
var remaining=.0
var confirm=.0
var published=-1
var show_for=.0
var desk=""
var point=Vector3.ZERO
var heading
var line
var issue
var last=""
var hour=-1
var wet=false

func _init():
 random.randomize()

func restore(data,m):
 for i in PAGES.size():
  var key=STAMP+str(i)
  if typeof(data.get(key))==TYPE_BOOL and data[key]:m[key]=true
 var ticket=data.get(TAG)
 if ticket is String and ticket.length()==2 and ticket.is_valid_int():
  var id=ticket.unicode_at(0)-48
  var step=ticket.unicode_at(1)-48
  if id>=0 and id<PAGES.size() and step>=0 and step<3:m[TAG]=ticket
 reset()

func reset():
 confirm=.0
 remaining=.0
 published=-1
 show_for=.0
 last=""

func leave():
 reset()
 heading=null
 line=null
 issue=null
 desk=""
 offer=-1

func count(m):
 var total=0
 for i in PAGES.size():
  if m.has(STAMP+str(i)):total+=1
 return total

func title(k,at,y,size,tint):
 var label=Label3D.new()
 label.font=k.font
 label.font_size=80
 label.pixel_size=size/80.
 label.outline_size=0
 label.modulate=Color(tint)
 label.double_sided=false
 label.layers=2
 label.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 label.visibility_range_end=28.
 label.transform=at.translated_local(Vector3(0,y,.155))
 k.add_child(label)
 return label

func build(k,g,code,exit_pos,yaw):
 var original=k.frame
 var side=-1.
 # Outside the centre of the exit and separate from the delivery recipient.
 var base=Basis(Vector3.UP,yaw)
 for offset in [Vector3(-2.32,0,.74),Vector3(-2.12,0,-.46),Vector3(-2.68,0,1.7),Vector3(2.9,0,1.87)]:
  var p=exit_pos+base*offset
  var foot=g.city.grounded(p.x,p.z)
  if g.city.in_shell(foot) or not g.city.is_land(p.x,p.z) or absf(foot.y-exit_pos.y)>.48:continue
  side=signf(offset.x)
  k.at(p.x-k.origin.x,p.z-k.origin.y,yaw-side*1.79)
  point=k.global_transform*k.frame.origin
  desk=code
  break
 if desk=="":return
 # Enamel frame, rolled canopy, clipped sheets and a rack of folded copies.
 var accent={"MOK":"ad4332","TST":"20547a","CEN":"177066"}[code]
 for x in [-.478,.478]:
  k.bar(Vector3(x,-.083,0),Vector3(x,1.66,0),.031,"334341")
  k.box(x,.012,0,.112,.061,.49,"2c3433",false,"metal")
 k.block(k.frame.translated_local(Vector3(0,.83,.074)),Vector3(1.031,1.675,.31))
 k.box(0,1.019,0,1.03,1.324,.11,"273635",false,"metal")
 k.box(0,1.496,.074,1.02,.29,.083,accent,false,"newsprint")
 for y in [1.382,1.611]:k.box(0,y,.117,.94,.008,.004,"efcd8b")
 k.box(0,1.683,.042,1.141,.057,.381,accent,false,"metal")
 k.words(0,1.5,.122,"街坊晚報",.172,"fff4d3",0.,27)
 k.box(0,1.004,.092,.965,.659,.09,"d6ccb0",false,"newsprint")
 for x in [-.428,.428]:
  k.box(x,1.313,.148,.074,.061,.018,"4b5051",false,"metal")
  k.box(x,1.322,.161,.046,.009,.009,"c7b797")
 k.box(0,1.126,.144,.85,.009,.009,accent)
 k.box(0,.862,.144,.85,.009,.009,accent)
 heading=title(k,k.frame,1.228,.069,accent)
 line=title(k,k.frame,.995,.107,"263735")
 issue=title(k,k.frame,.771,.068,"534938")
 for i in 4:
  var x=(i-1.5)*.221
  k.box(x,.52,.15,.21,.287,.08,"d7c9a8",false,"newsprint")
  k.box(x,.628,.196,.184,.04,.008,accent)
  k.box(x-.036,.553,.196,.106,.082,.009,["506d6b","ac6f4d","8d8568","69809a"][i])
  for j in 4:k.box(x+.059,.58-j*.02,.196,.057,.006,.008,"524439")
 k.box(0,.419,.214,1.039,.11,.069,accent,false,"metal")
 k.box(0,.344,.104,1.039,.041,.33,"394946",false,"metal")
 k.strip(0,0,1.22,.61,"302b21",.008,"contact")
 k.frame=original
 tick(g,.0)

func rotate_offer(m):
 var pending=[]
 var all=[]
 for i in PAGES.size():
  if PAGES[i][0]!=desk:continue
  all.append(i)
  if not m.has(STAMP+str(i)):pending.append(i)
 var pool=pending if not pending.is_empty() else all
 if pool.size()>1:pool.erase(offer)
 offer=pool[random.randi_range(0,pool.size()-1)]
 remaining=random.randf_range(45.,85.)

func tick(g,dt):
 if desk=="":return
 confirm=maxf(.0,confirm-dt)
 show_for=maxf(.0,show_for-dt)
 remaining-=dt
 var m=g.districts.memory
 var token=m.get(TAG,"")
 if token=="" and (remaining<=.0 or hour!=g.air.clock_id or wet!=(g.air.showers>.01)):
  hour=g.air.clock_id
  wet=g.air.showers>.01
  rotate_offer(m)
 var id=int(token.left(1)) if token!="" else published if show_for>.0 else offer
 var caption="雨中採訪" if wet else ["午間選題","黃昏選題","夜訪","深夜特稿"][maxi(hour,0)]
 if token!="":caption=["取景中","採訪中","待付印"][int(token.right(1))]
 elif show_for>.0:caption="今日頭條"
 var marker=caption+str(id)+str(count(m))
 if last==marker:return
 last=marker
 heading.text=caption+"    第 %02d 期"%(id+1)
 line.text=PAGES[id][1]
 issue.text="已刊  %d / 7    ·    Z"%count(m)

func target(m):
 var token=m.get(TAG,"")
 if token=="":return ""
 var page=PAGES[int(token.left(1))]
 return page[[2,3,0][int(token.right(1))]]

func brief(g):
 var m=g.districts.memory
 if not m.has(TAG):return ""
 var token=m[TAG]
 var page=PAGES[int(token.left(1))]
 var code=target(m)
 match token.right(1):
  "0":return "去"+NAMES[code]+"站外，退几步对准小店取景"
  "1":return "去"+NAMES[code]+"取"+g.districts.Stalls.SITES[code][6+page[4]]+("（右）" if page[4] else "（左）")
 return "回"+DESKS[code]+"站出口报摊交稿"

func near(g):
 if desk!="":
  if point.distance_squared_to(g.player.position)<2.9:return "desk"
  return ""
 var z=g.districts
 if not z.stall or target(z.memory)!=z.active:return ""
 if z.memory[TAG].ends_with("1") and g.player.position.distance_to(z.stall.counter.origin)<15.:return "brief"
 if z.memory[TAG].ends_with("0"):
  var rel=z.stall.counter.affine_inverse()*g.player.position
  if rel.z>2.45 and rel.z<14. and absf(rel.x)<8. and absf(rel.y)<1.6:return "frame"
 return ""

func framed(g):
 var marker=g.districts.stall.counter*Vector3(0,1.39,.15)
 var ray=marker-g.cam.global_position
 # Use one camera transform for both angle and framing. After a station
 # transfer the render server can still be interpolating the previous view.
 var eye=g.cam.global_basis.inverse()*ray
 if eye.length_squared()<=4. or -eye.normalized().z<=.934:return false
 var screen=g.cam.get_viewport().get_visible_rect().size
 if screen.x<=.0 or screen.y<=.0:return false
 var reach=-eye.z*tan(deg_to_rad(g.cam.fov)*.5)
 var scale=screen.y if g.cam.keep_aspect==Camera3D.KEEP_HEIGHT else screen.x
 var extent=screen*(reach/scale)
 return -eye.z>g.cam.near and -eye.z<g.cam.far and absf(eye.x)<extent.x and absf(eye.y)<extent.y

func hint(g,key):
 if key=="desk":tick(g,.0)
 if key=="frame":return "晚报取景  ·  记录摊档" if framed(g) else "晚报取景  ·  将摊档移到画面中央"
 var m=g.districts.memory
 if not m.has(TAG):
  if show_for>.0:return "重看头条  ·  "+PAGES[published][1]
  return "晚报约稿  ·  "+PAGES[offer][1]+"  "+str(count(m))+"/7"
 if target(m)==desk:return "交稿  ·  印刷新一期晚报"
 if confirm>.0:return "再次按下放弃本期采访"
 return "查看采访单  ·  "+brief(g)

func act(g,key):
 var m=g.districts.memory
 if key=="frame":
  if not framed(g):
   g.notice("请面朝店铺，把摊档放进画面中央。",2.)
   return
  m[TAG]=m[TAG].left(1)+"1"
  g.notice("取景完成    "+brief(g),5.)
  return
 tick(g,.0)
 if not m.has(TAG):
  if show_for>.0:
   g.notice(PAGES[published][1]+"    "+PAGES[published][5],4.)
   return
  m[TAG]=str(offer)+"0"
  g.notice("《"+PAGES[offer][1]+"》    "+brief(g),5.)
 elif target(m)==desk:
  published=int(m[TAG].left(1))
  var stamp=STAMP+str(published)
  var repeat=m.has(stamp)
  m[stamp]=true
  m.erase(TAG)
  show_for=8.
  remaining=.0
  g.notice(("再版" if repeat else "刊出")+" %d / 7    "%count(m)+PAGES[published][5],5.)
 elif confirm>.0:
  m.erase(TAG)
  reset()
  g.notice("已退回选题，已刊记录保留。",3.)
 else:
  confirm=2.4
  g.notice(brief(g)+"    再按取消本期",3.)
 tick(g,.0)

func sample(g,shop,choice):
 var m=g.districts.memory
 if target(m)!=shop.code or not m[TAG].ends_with("1"):return
 var page=PAGES[int(m[TAG].left(1))]
 if page[4]!=choice:
  g.notice("样品不符    "+brief(g),4.)
  return
 m[TAG]=m[TAG].left(1)+"2"
 g.notice("采访完成    "+brief(g),5.)

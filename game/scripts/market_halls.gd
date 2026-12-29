extends "res://scripts/galleria.gd"

# Only the occupied storey is built. The shop bays and lift core stay on the
# same grid, but the cross aisles and leased centre of each floor change.
const DISTRICTS=["花園中庭","茶樓與市集","藝文書廊","設計工坊"]
const TRADE=["COURTYARD","TEA MARKET","BOOK GALLERY","DESIGN LAB"]
const PALETTES=[
 ["1c4441","b19860","ded9c7","ece6d2","345345"],
 ["843c2e","b97f4f","ceb193","694232","683124"],
 ["253849","a98051","b6a082","42444a","475667"],
 ["394957","91a3aa","bbc5c7","243239","994421"]]
var level_count=1
var level=0
var destination=0
var programme=0
var first=0
var finishes_by_level=[]
var special_stalls=[]

func number(n:int)->String:return "G" if n==0 else str(n)+"F"
func topic(n:int)->int:return posmod(first+n,4)
func shop_index(k:int,s:float)->int:
 if computers or level_count==1 and width<8.7:return super.shop_index(k,s)
 return posmod(e.suites.tag+int(s>0)*3+k+level*5,8)

const RETAIL=[
 ["巷口皮具","微 風","青 瓷","光映社","葉序","嶺上茶莊","遠山書店","音 域"],
 ["NORD","SEPT","泥 研 所","FILM  36","白 蘭","一盞","閱行誌","黑 膠 室"],
 ["Leather Lab","鹽田","丸 石","映畫館","椿","山 澗","後頁","WAVE"],
 ["造 物","島嶼香室","白土社","LENS","山竹","森 茶","頁 間","STEREO"]]
var custom_hall=false
func brand(idx:int,s:float)->String:
 if not custom_hall:return super.brand(idx,s)
 if s<0. and level==0:return STORES[idx]
 return RETAIL[posmod(level+int(s>0)+first,4)][idx]

# Open concessions share the promenade, while enclosed shop units still
# have their own threshold, cashier and rear shelving.
func open_bay(k:int,s:float,v:Transform3D,w:float,yaw:float,idx:int,shop_name:String)->bool:
 if not custom_hall:return false
 if programme==0 and (s<0 or k%2==0):return false
 if programme==1 and s>0:return false
 if programme==2 and s<0 and k%2==1:return false
 if programme==3 and (k+int(s>0))%3==0:return false
 var dark=programme in [1,2]
 var side=1. if k%2==1 else -1.
 var top="d8ba91" if dark else "ddd9ca"
 var finish="623921" if dark else "556363"
 var wall_tint=fascia if dark else "b5a288"
 box(v*Vector3(0.,2.55,-4.137),Vector3(2.*w,5.1,.20),wall_tint,WOOD,yaw)
 box(v*Vector3(0.,4.918,-1.86),Vector3(2.*w,.182,4.615),top,PANEL,yaw)
 for j in 15:
  var x=(j-7.)*(w-.32)/7.2
  box(v*Vector3(x,2.291,-3.979),Vector3(.08,4.58,.143),finish,WOOD,yaw)
 box(v*Vector3(0,3.439,-3.781),Vector3(1.52*w,.884,.327),fascia,METAL,yaw)
 text3(shop_name,v*Vector3(0,3.469,-3.594),.381,LINEN,yaw,w*1.39)
 strip(v*Vector3(0.,2.907,-3.354),Vector3(1.75*w,.053,.093),LINEN,2.27,yaw)
 for row in 3:
  var h=.741+row*.687
  box(v*Vector3(0.,h,-3.6),Vector3(1.83*w,.061,.629),top,WOOD,yaw)
  for i in 6:
   product(v*Vector3((i-2.5)*w*.293,h+.034,-3.462),yaw,idx,i+row,false)
 var offset=w*.337*side
 var centre=v*Vector3(offset,.487,-1.764)
 block(centre,Vector3(w*.975,.974,1.12),finish,WOOD,yaw)
 box(centre+Vector3.UP*.51,Vector3(w, .057,1.178),top,MARBLE,yaw)
 for i in 4:product(v*Vector3(offset+(i-1.5)*.218*w,1.028,-1.696),yaw,idx,i,true)
 if programme in [1,2]:
  for j in 9:
   var h=4.168-.256*cos(j*.572)
   box(v*Vector3((j-4.)*.217*w,h,-.828),Vector3(.124,.212,2.38),theme_metal,WOOD,yaw)
   rod(v*Vector3((j-4.)*.217*w,h,-.51),v*Vector3((j-4.)*.217*w,4.866,-.51),.02,finish)
 else:
  plant(v*Vector3(-side*w*.69,.0,-1.248),1.94,fascia)
 lamp(v*Vector3(.0,3.777,-1.978),"ffeacb",2.4,6.68)
 return true

func build():
 var tag=e.suites.tag
 var row=e.city.fronts[tag]
 var height=e.building_data[2]-e.city.ground(row[1],row[2])
 title=retail_name(e.building_data)
 computers="電腦" in title
 # Compact computer arcades retain their dense shopfronts.
 if computers or row[9]<890. or row[8]<18.:
  super.build()
  if title.is_empty():title=retail_name(e.building_data)
  return
 custom_hall=true
 first=posmod((tag>>3)+tag,4)
 if tag==1467369753:first=0
 elif "形點" in title:first=3
 elif "街市" in title or "市場" in title:first=1
 level_count=clampi(floori(height/5.1),1,12)
 level=clampi(e.market_level,0,level_count-1)
 destination=(level+1)%level_count
 programme=topic(level)
 finishes_by_level=PALETTES[programme]
 fascia=finishes_by_level[0]
 theme_metal=finishes_by_level[1]
 compact=true
 width=clampf(minf(row[8]*.413,sqrt(row[9])*.315),8.7,[18.8,14.3,13.6,16.2][programme])
 depth=clampf(minf(row[7]*.403,row[9]*.19/width),12.5,42.5-1.65*posmod(tag,6))
 ceiling=clampf(height/level_count-.21,5.1,8.6)
 bays=clampi(floori((depth-3.4)*2./8.4),2,8)
 detail=title+"   /   "+number(level)+"   "+DISTRICTS[programme]
 radius=128.
 deck(.0,Vector4(4.7,4.,5.3,.94),finishes_by_level[2])
 surface.set_shader_parameter("hall",b.tex("museashop_r.png"))
 polish(.0,.21 if programme!=2 else .114)
 box(Vector3(0,-.16,0),Vector3(width*2.,.32,depth*2.),finishes_by_level[2],FLOOR)
 box(Vector3(0,ceiling+.13,0),Vector3(width*2.,.26,depth*2.),finishes_by_level[3],PANEL)
 for s in [-1.,1.]:
  block(Vector3(s*(width+.12),ceiling*.5,0),Vector3(.24,ceiling,depth*2.),fascia,PANEL)
  block(Vector3(0,ceiling*.5,s*(depth+.12)),Vector3(width*2.,ceiling,.24),fascia,WOOD)
  storefronts(s)
  box(Vector3(s*(width-4.18),.002,.0),Vector3(.096,.009,depth*2.),theme_metal,METAL)
  box(Vector3(s*(width-4.04),(ceiling+5.)*.5,.0),Vector3(.19,ceiling-4.99,depth*2.),fascia,WOOD)
  strip(Vector3(s*(width-3.914),4.986,.0),Vector3(.06,.044,depth*1.99),LINEN,1.6)
  for j in range(bays+1):
   var z=lerpf(3.4-depth,depth-3.4,float(j)/bays)
   var p=Vector3(s*(width-4.074),.0,z)
   box(p+Vector3.UP*2.464,Vector3(.469,4.93,.47),theme_metal,METAL)
   strip(p+Vector3(-s*.236,2.448,.0),Vector3(.036,4.83,.037),LINEN,1.67)
  end_wall(s)
 var aisle=width-4.28
 var reach=depth-7.
 var spans=maxi(1,floori(2.*reach/8.45))
 var dz=2.*reach/spans
 var lane=aisle*.62
 for j in spans:
  var z=(j-(spans-1.)*.5)*dz
  var side=1. if j%2==0 else -1.
  if programme==0:
   garden(Vector3(side*maxf(.0,aisle*.62-5.8),.0,z),aisle,j)
  elif programme==1:
   tea(Vector3(side*maxf(.0,aisle*.62-3.96),.0,z),j)
  elif programme==2:
   library_bay(Vector3(side*minf(1.4,aisle*.142),0,z),side,j)
  else:
   workshop(Vector3(.0,.0,z),j)
  for s in [-1.,1.]:
   lamp(Vector3(s*lane,4.16,z),"e6f5ff" if programme==3 else "ffebd0",2.06,10.2)
  lamp(Vector3(.0,3.26,z),LINEN,1.81,7.21)
 canopy(aisle)
 circulate("wan",[Vector3(lane,.025,depth-4.79),Vector3(lane,.025,4.79-depth),Vector3(-lane,.025,4.79-depth),Vector3(-lane,.025,depth-4.79)],.13,1.06,1)
 if aisle>6.5:
  for k in 3:
   var x=lane*(1. if k%2==0 else -1.)
   var z0=depth-5.6
   circulate(["chi","ho","wan"][k],[Vector3(x,.026,z0),Vector3(x,.026,-z0)],.267+.221*k,.77+.09*k)
 start=Vector3(0,.04,depth-3.24)
 tilt=.012
 adapt()

func end_wall(s:float):
 var face=PI if s>0. else .0
 var z=s*(depth-.25)
 var is_lift=s>0. and level_count>1
 box(Vector3(0.,1.713,z),Vector3(3.37,3.426,.24),CHARCOAL,METAL)
 for hand in [-1.,1.]:
  var p=Vector3(hand*.737,1.514,z-.14*s)
  box(p,Vector3(1.44,3.026,.083),"937756" if is_lift else "406570",METAL)
  for j in 6:
   box(p+Vector3(hand*(1.82+.176*j),.013,.074*s),Vector3(.084,3.08,.174),theme_metal,WOOD)
  plant(Vector3(hand*3.5,0,z-s*.85),1.64,fascia)
 strip(Vector3(0,3.08,z-.18*s),Vector3(2.97,.036,.039),LINEN,1.87)
 text3(number(level)+"   /   升降機   LIFTS" if is_lift else title+"    /    EXIT",Vector3(0.,3.759,z-.21*s),.37,LINEN,face,7.04)
 text3(DISTRICTS[programme]+"     "+TRADE[programme],Vector3(.0,4.473,z-.21*s),.294,PAPER,face,6.92)
 if is_lift:
  box(Vector3(1.904,1.53,z-.074),Vector3(.279,.671,.16),BLACK,METAL)
  text3(number(level),Vector3(1.904,1.607,z-.175),.119,JADE,PI,.24)
 lamp(Vector3(.0,4.15,z-2.*s),LINEN,1.98,8.56)

func canopy(aisle:float):
 for hand in [-1.,1.]:
  var n=ceili(aisle/.43) if programme in [1,2] else 5
  for i in n:
   var x=hand*aisle*(i+.5)/n
   var offset=.153+.32*pow(absf(x)/aisle,2.)
   box(Vector3(x,ceiling-offset*.5,0),Vector3(.099,offset,depth*2.),theme_metal,WOOD if programme==1 else METAL)
   if i%4==1:strip(Vector3(x,ceiling-offset,.0),Vector3(.082,.042,depth*1.99),LINEN,1.81)
 for j in range(-floori(depth/4.),floori(depth/4.)+1):
  var y=ceiling-.562
  box(Vector3(0,y,j*4.),Vector3(2.*aisle,.16,.16),theme_metal,METAL)
  if programme==3:strip(Vector3(.0,y-.1,j*4.),Vector3(1.924*aisle,.037,.118),"cfffff",2.24)

func garden(p:Vector3,aisle:float,j:int):
 var r=minf(aisle*.376,3.18)
 var h=minf(ceiling-.96,4.63)
 grove(p,h,"b19e7e",j%3,true)
 for i in 28:
  var angle=i*TAU/28.
  var n=Vector3(sin(angle),0.,cos(angle))
  var q=p+r*n+Vector3.UP*(ceiling-.976+.25*cos(angle*2.))
  box(q,Vector3(r*.232,.249,.077),theme_metal,METAL,angle)
  strip(q-Vector3.UP*.129,Vector3(r*.231,.044,.081),LINEN,2.44,angle)
  if i%7==0:rod(q,Vector3(q.x,ceiling,q.z),.016,theme_metal)
 if aisle>8.:
  for s in [-1.,1.]:
   salon(p+Vector3(s*2.35,0,0),s*PI*.5,3,finishes_by_level[4],UMBER)
   table_low(p+Vector3(s*3.526,0,0),.673,theme_metal)

func tea(p:Vector3,j:int):
 var side=1. if j%2==0 else -1.
 var name0=["春茗茶室","深井手作","山川小食","糖水舖"][j%4]
 special_stalls.append([p,stalls.size()])
 stalls.append({"label":name0,"item":"凍檸茶","centre":p,"half":2.,"sku":5})
 block(p+Vector3.UP*.495,Vector3(2.648,.99,3.81),fascia,WOOD)
 box(p+Vector3.UP*1.022,Vector3(2.78,.112,3.92),"e1c8a2",MARBLE)
 box(p+Vector3.UP*3.361,Vector3(3.26,.632,4.43),finishes_by_level[3],WOOD)
 for s in [-1.,1.]:
  for a in [-1.,1.]:
   rod(p+Vector3(1.22*s,.0,1.792*a),p+Vector3(1.22*s,3.335,1.792*a),.052,theme_metal)
  for a in 4:
   cups(p+Vector3(.76*s,1.081,(a-1.5)*.644),s*PI*.5,a%2==0)
  text3(name0,p+Vector3(1.64*s,3.38,.0),.321,PAPER,s*PI*.5,3.804)
  strip(p+Vector3(1.56*s,3.03,0.),Vector3(.07,.06,4.389),LINEN,2.2)
  for i in [-1,0,1]:
   var q=p+Vector3(1.429*s,2.572,i*1.161)
   rod(q,q+Vector3.UP*.527,.018,UMBER)
   post(q,.205,.484,"eeaa66",PANEL,1.37)
   for k in [-1,1]:post(q+Vector3.UP*k*.241,.209,.041,UMBER,WOOD)
 monitor(p+Vector3(.0,1.082,1.344),.0)
 visitor("chi",p+Vector3(.0,.0,-2.58),PI if side>0 else .0,"host")

func library_bay(p:Vector3,s:float,j:int):
 var l=minf(3.37,(width-4.28)*.321)
 var centre=p+Vector3(0.,.0,-1.66)
 block(centre+Vector3.UP*1.16,Vector3(l*2.,2.32,.467),UMBER,WOOD)
 for k in 4:
  var y=.191+k*.51
  box(centre+Vector3(0.,y,.071),Vector3(l*2.,.046,.62),theme_metal,WOOD)
  for i in floori(l*5.):
   var x=-l+.235+i*.392
   product(centre+Vector3(x,y+.025,.293),.0,6,i+k,false)
 if l>2.1:
  salon(p+Vector3(s*1.48,0,.46),-s*PI*.5,3,finishes_by_level[4],UMBER)
  table_low(p+Vector3(s*.237,.0,.46),.839,theme_metal)
 plant(p+Vector3(-l+.536,0,-.528),1.984,fascia)
 strip(centre+Vector3(0.,2.389,.259),Vector3(l*2.,.047,.15),LINEN,1.784)
 text3(["散文","攝影","遊記","建築"][j%4],centre+Vector3(.0,2.006,-.26),.346,LINEN,PI,2.)

func workshop(p:Vector3,j:int):
 var s=1. if j%2==0 else -1.
 var w=minf((width-4.28)*.38,3.)
 var x=s*w*.64
 var centre=p+Vector3(x,0.,-.63)
 block(centre+Vector3.UP*1.48,Vector3(1.18*w,2.96,.262),finishes_by_level[4],PANEL)
 box(centre+Vector3.UP*1.38,Vector3(w,2.42,.291),"d6c2a6",MARBLE)
 text3(["陶","香","聲","影"][j%4],centre+Vector3(0.,1.91,.158),.852,fascia,.0,1.63)
 strip(centre+Vector3(0.,2.961,.0),Vector3(1.188*w,.039,.284),"d6efff",1.713)
 for i in 3:
  var q=p+Vector3(-x,.0,(i-1.)*1.438)
  var h=.82+.174*i
  hull(q+Vector3.UP*h*.5,Vector3(.997,h,.997))
  post(q+Vector3.UP*h*.5,.531,h,"d2c9b6",MARBLE)
  post(q+Vector3.UP*h,.549,.028,theme_metal,METAL)
  product(q+Vector3.UP*(h+.018),.0,[2,1,7,3][j%4],i,true)
  rod(q+Vector3.UP*3.28,q+Vector3.UP*ceiling,.013,CHARCOAL)
  post(q+Vector3.UP*3.252,.126,.176,BLACK,METAL)
  post(q+Vector3.UP*3.161,.1,.025,WHITE,PANEL,2.43)

func shop_at():
 var p=local()
 for a in special_stalls:
  if absf(p.x-a[0].x)<2.5 and absf(p.z-a[0].z)<2.88:return a[1]
 return super.shop_at()

func stamp_key(n):
 return super.stamp_key(n)+("_"+str(level) if level>0 else "")

func lift_zone()->bool:
 var p=local()
 return level_count>1 and p.z>=depth-4. and absf(p.x)<2.62 and open_shop<0

func label()->String:
 if lift_zone():return "乘电梯到 "+number(destination)+"  "+DISTRICTS[topic(destination)]
 return super.label()

func hints()->String:
 if lift_zone():return "F  切换目的层    ·    E  乘梯    ·    对面出口返回街面"
 if open_shop>=0 or shop_at()>=0 or level_count==1:return super.hints()
 return "入口旁乘梯    ·    靠近店铺按 F    ·    Q  纪念册"

func interact():
 if lift_zone():
  e.change_market_level(destination)
  return
 super.interact()

func use():
 if lift_zone():
  destination=(destination+1)%level_count
  if destination==level:destination=(destination+1)%level_count
  g.sound.cue("click",-6.)
  g.notice(number(destination)+"   "+DISTRICTS[topic(destination)],1.)
  return
 super.use()
